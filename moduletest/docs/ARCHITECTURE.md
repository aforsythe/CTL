# ctltest architecture

This document describes how ctltest is built. It's for contributors who
want to fix a bug or add a feature, such as a new kind of expected answer, a
new results format, or a new value type. If you're trying to *use* the framework, read
[`QUICKSTART.md`](./QUICKSTART.md) first.

---

## Top-level shape

```
         +---------------+             +---------------+
         |  ctltest      |             | ctltest_run_  |
         |   (CLI bin)   |             |   one (ctest) |
         +------+--------+             +------+--------+
                |                             |
                |    both link against...     |
                v                             v
           +----------------------------------+
           |          ctltest_core            |
           |   (static lib; all the logic)    |
           +----------------------------------+
                         |
                         +- IlmCtl, IlmCtlSimd, IlmCtlMath   (CTL)
                         +- Imath, Half, Iex, OpenEXR        (image + FP types)
                         +- yaml-cpp                         (PRIVATE)
```

Everything except reading the command line and opening the output file lives
in `ctltest_core`. The two programs are kept small so that they always behave
the same way.

There's also a third binary -- `ctltest_unit` -- that runs C++ unit tests
against `ctltest_core`'s public API. It is registered under the
`ctltest-unit` ctest label (vs `ctltest` for YAML-driven tests).

## Data flow for one test case

```
   YAML file                                Reporter output
       |                                          ^
       v                                          |
 +--------------+                          +--------------+
 | YamlLoader   |   loadSuite()            |  Reporter    |
 |              | --------------+          |  (Console /  |
 +--------------+               |          |   TAP /      |
                                v          |   JUnit)     |
                         +--------------+  +------+-------+
                         |   Suite      |         ^
                         |   TestCase   |         |
                         +------+-------+         |
                                |                 |
                                v                 |
                         +--------------+         |
                         |  Runner      |---------+ CaseResult
                         +--+---------+-+         |
                            |         |           |
               +------------+         +--------+  |
               v                               v  |
       +--------------+                +--------------+
       | InterpRunner |                |   Oracle     |
       |              |                |  (Inline /   |
       |  +----------+|                |   Csv / Exr/ |
       |  | SimdInt- || outputs        |   Snapshot)  |
       |  | erpreter ||--------------> |              |
       |  +----------+|                |   uses       |
       |        ^     |                |  compareTyped|
       |        |     |                +--------------+
       |   Marshal    |
       |  (TypeStorage|
       |   set/get)   |
       +--------------+
```

Every test mode follows the same steps. Only two parts differ: where the inputs
come from (`inputs:` in the YAML, a CSV file, an image, or nothing for
`ctl_native`), and which class compares the answers.

A `table` is not a mode. `YamlLoader` turns each row into an ordinary
`TestCase` with `inputs` and `oracle.inline`, so nothing after it needs to know
about tables. The row's id is `<id>[<row>]`, and `TestCase::tableId` keeps the
id from the YAML so that `--filter <id>` can find every row.

## Library layout (`lib/`)

| Component       | Files                         | Purpose |
|-----------------|-------------------------------|---------|
| Case model      | `CaseModel.{h,cc}`, `Result.{h,cc}` | Pure-data shapes: `Value`, `Tolerance`, `TestCase`, `Suite`, `Diagnostic`, `CaseResult`. |
| YAML files      | `YamlLoader.{h,cc}`           | `Suite loadSuite(path)`. All YAML validation happens here. |
| CSV files       | `CsvTable.{h,cc}`             | Small CSV parser (header + comma + quotes). |
| Snapshot I/O    | `ValueIO.{h,cc}`              | Read/write snapshot YAML files (map of name to Value). |
| Marshal         | `Marshal.{h,cc}`              | Only place that touches CTL FunctionArg layouts. Uses `TypeStorage` exclusively. |
| Interpreter     | `InterpRunner.{h,cc}`, `TestKit.{h,cc}` | Owns one `SimdInterpreter` per test; `TestKit` registers `testkit::*` SimdCFuncs. |
| Comparing       | `Oracle.{h,cc}`, `InlineOracle.{h,cc}`, `CsvOracle.{h,cc}`, `SnapshotOracle.{h,cc}` | `compareTyped`, and one class for each way to give the expected answer. Images use `ImageCompare` instead. |
| Image diff      | `ImageIO.{h,cc}`, `ImageCompare.{h,cc}` | EXR I/O and per-channel diff (image mode). |
| Reporters       | `Reporter.{h,cc}`, `ConsoleReporter.{h,cc}`, `TapReporter.{h,cc}`, `JUnitReporter.{h,cc}` | Streaming `onSuiteBegin` / `onCaseResult` / `onSuiteEnd`. |
| Dispatch        | `Runner.{h,cc}`               | For each `TestCase`: run it, compare the answers, and report the result. |

All files are small and single-purpose by design. If one grows past
~300 lines, that's a signal to split rather than extend.

## Where each concern lives

- **"How is CTL type X marshaled?"** see `Marshal.cc`. Every value kind
  calls `TypeStorage::set` / `get` with a dotted path. Adding a new
  Value kind means adding a case to `fromTypeStorage` / `toTypeStorage`
  and a `Value::make<Kind>` factory in `CaseModel`.
- **"Why does tolerance X apply at path Y?"** see `Oracle.cc`. The
  `resolveAt` helper walks dotted paths into `Tolerance::per_field`.
  `compareFloat` implements the OR semantics over abs/rel/ulp.
- **"What decides whether a snapshot may be written?"** see
  `SnapshotOracle.cc`. `envFlag` reads the two environment variables, and
  `check()` combines them with the test's `writable` setting.
- **"How is the schema validated?"** see `YamlLoader.cc`. `rejectUnknownKeys` reports
  any key that is not on its list, so add new keys there.
- **"Where are testkit::* functions registered?"** see `TestKit.cc`.
  Each new `testkit::expect_*` is about 20 LoC: a SimdCFunc, a
  FunctionType declaration, and a CTL wrapper appended to
  `kTestKitSource`.

## Rules to keep

Contributors should preserve these. If a change seems to require
breaking one, talk to the maintainer first.

1. **Marshal only through `TypeStorage::set/get`.** Raw
   `(float*)arg->data()` casts exist elsewhere in the CTL tree but are
   wrong for struct/array composition. The ctltest boundary is the
   single place where these can never be written.
2. **One `SimdInterpreter` per test case.** Modules load into a
   process-wide symbol table inside the interpreter; cross-case
   collisions are the reason `ctlrender` also keys its
   `InterpreterCache` by file. `InterpRunner` is non-copyable and
   non-movable to make this lifetime obvious.
3. **Report mistakes in the YAML as early as possible.** If a mistake can
   be found from the YAML alone (an unknown key, a block in the wrong mode,
   `ulp:` without `ulp_precision`), `YamlLoader` should report it with its
   line number. Mistakes that need the CTL function, such as a `per_field`
   name that matches no output, are reported when the test runs.
4. **`YamlLoader` combines the limits, not the comparing classes.** By the
   time `compareTyped` is called, the test's `tolerance` has already been
   merged over `defaults.tolerance`. `compareTyped` applies `per_field`.
5. **`Runner.h::runSuite` is the single dispatch point.** Both
   `ctltest_run_one` and `ctltest` drive it; keep it that way so CLI
   and ctest paths can't diverge.
6. **Pure-data types stay pure data.** `Value`, `Tolerance`, `TestCase`,
   `Diagnostic`, `CaseResult` have no behavior methods beyond
   describe/merge/factory. They're safe to copy, compare, and serialize.

## Adding a feature

### A new way to give the expected answer (e.g. `CubeOracle` for .cube LUTs)

1. Add `CubeOracle.{h,cc}` in `lib/`.
2. Inherit from `Oracle`, implement `check(tc, outputs)` returning `OracleVerdict`.
3. Call `compareTyped` on each expected/actual pair; don't roll your
   own tolerance logic.
4. Add `OracleSpec::Kind::Cube` and path field(s) in `CaseModel.h`.
5. Read a `cube:` key in `YamlLoader.cc::parseOracle`. Add it to the list of
   allowed keys, and to the count that checks there is exactly one.
6. Hook dispatch into `Runner.cc`.
7. Add a self-test YAML under `moduletest/tests/selftest/` and list it
   in `tests/manifest.txt`.
8. Describe it in [`YAML_SCHEMA.md`](./YAML_SCHEMA.md) "Giving the expected
   answer": when to use it, an example, and what a failure looks like. Add an
   example that runs to `examples/`, and list it in `tests/manifest.txt`.

### A new reporter (e.g. GitHub Actions annotations)

1. Add `GitHubReporter.{h,cc}` in `lib/`.
2. Inherit from `Reporter`, implement the three hooks.
3. Write to a passed-in `std::ostream&`; don't assume stdout.
4. Extend `cli/main.cc`'s `ReporterKind` enum and CLI flag.
5. Describe it in [`CLI.md`](./CLI.md) under `--reporter`.

### A new `testkit::expect_*` (e.g. `expect_near_f3`)

1. In `TestKit.cc`: add a SimdCFunc, build a FunctionType, call
   `declareSimdCFunc`.
2. Append a CTL wrapper to `kTestKitSource` in the same file.
3. Add an assertion kind to `TestAssertion::Kind`.
4. Teach `Runner.cc::renderAssertions` to format it.
5. Document in [`TESTKIT_API.md`](./TESTKIT_API.md).

### A new `Value::Kind`

Only needed if CTL grows a new leaf type ctltest wants to carry. Touch
points: `Value` factories and describe(), Marshal's TypeStorage
dispatch, `compareTyped`'s kind switch in `Oracle.cc`, and YAML
parsing in `YamlLoader.cc::parseValue`. This is a large change, so file an
issue before starting.

## Build system

### Per-subdirectory breakdown

- `moduletest/CMakeLists.txt` -- yaml-cpp resolution (find_package or
  FetchContent), subdirectory registration, manifest.txt scan, then
  `add_test` calls via `ctltest_add_yaml()`.
- `lib/CMakeLists.txt` -- `ctltest_core` static lib. Publicly bumps
  `cxx_std_17` so downstream binaries inherit C++17 without affecting
  the rest of CTL (which stays on C++11).
- `driver/CMakeLists.txt` -- `ctltest_run_one` internal binary (not
  installed).
- `cli/CMakeLists.txt` -- `ctltest` installed binary.
- `unittest/CMakeLists.txt` -- `ctltest_unit` C++ unit-test binary;
  registers one `ctltest-unit` ctest entry.

### yaml-cpp

`find_package(yaml-cpp CONFIG QUIET)` first; falls back to
FetchContent at tag `yaml-cpp-0.9.0` if not found and
`CTLTEST_FETCH_YAML_CPP=ON` (default). If it can not be fetched, because git is
missing or the option is off, CMake prints a warning, skips `moduletest/`, and
builds the rest of CTL.

Both target names are accepted: `yaml-cpp::yaml-cpp` (newer) and
`yaml-cpp` (older, or fetched).

### C++17 scope

Only `ctltest_core` (and transitively its binaries / the unit test)
compiles at C++17. The rest of CTL stays C++11. The bump is local via
`target_compile_features(ctltest_core PUBLIC cxx_std_17)`. Downstream
consumers who link against `ctltest_core` will inherit C++17 by
propagation.

## ctest integration

Tests under `ctltest`:

- Entries in `moduletest/tests/manifest.txt` get expanded into
  `add_test(NAME "ctltest::<rel>" COMMAND ctltest_run_one <SOURCE>/<rel>)`
  with label `ctltest`.
- No `file(GLOB)` is used on purpose: adding a test adds a line to
  manifest.txt, which reviewers can see.
- The files in `examples/` are listed too, so that they can not go out of date.

Test under `ctltest-unit`:

- `unittest/CMakeLists.txt` registers `ctltest_unit` with
  `WORKING_DIRECTORY` set to its build dir (so its CWD-relative module
  paths resolve) and label `ctltest-unit`.

```
ctest --test-dir build -L '^ctltest$'                # the YAML test files
ctest --test-dir build -L '^ctltest-unit$'           # the C++ unit tests
ctest --test-dir build -L ctltest                    # both
```

## Directory map

```
moduletest/
  CMakeLists.txt
  lib/                   ctltest_core static library
  driver/                ctltest_run_one (internal)
  cli/                   ctltest (installed)
  unittest/              ctltest_unit (C++ unit tests)
  cmake/
    CtlTestDiscover.cmake  ctltest_add_yaml() helper
  tests/
    manifest.txt         one line per registered suite
    fixtures/            tiny CTL modules used by self-tests
    selftest/            YAML test files that check ctltest itself
  examples/              examples to run and copy, one for each way to give
                         the expected answer
  docs/                  everything under this directory
```

The files in `tests/selftest/` are small and quick to run. Each one checks one
feature.

## Testing the framework itself

Three layers:

1. **Core interpreter regression**: `unittest/IlmCtl/testPathParser.cpp`
   guards the `CtlType::childElementV` fix that v1.1 depends on.
   Registered under the existing `IlmCtlTest` binary, not under
   ctltest.
2. **C++ unit tests**: `moduletest/unittest/ctltest_unit.cc` checks
   `ctltest_core`'s public API: values, tolerances, comparing, CSV files,
   loading YAML (including tables), running tests, and passing values to and
   from CTL.
3. **YAML self-tests**: `tests/selftest/*.yaml` run against
   `tests/fixtures/*.ctl`. These check each feature from start to
   finish, so a change that breaks one of them breaks something that people
   rely on.

## Further reading

- [`YAML_SCHEMA.md`](./YAML_SCHEMA.md) -- everything you can write in a test
  file.
- [`CORE_API.md`](./CORE_API.md) -- C++ types for embedders.
- [`TOLERANCE.md`](./TOLERANCE.md) -- the compare semantics in detail.
- [`RELEASE_NOTES.md`](./RELEASE_NOTES.md) -- what shipped when.
