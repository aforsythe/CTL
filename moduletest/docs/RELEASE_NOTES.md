# ctltest release notes

`ctltest` tests CTL functions. You write a test in a YAML file: which function
to call, with which values, and what the right answer is. `ctltest` runs it and
reports the result.

This page lists what is new in each version, newest first. If you only want to
know what to change in your own tests, see [`UPGRADING.md`](./UPGRADING.md).

---

## Next version (not released yet)

### New

- **Tables.** One test can list many sets of inputs and expected answers, one set
  per row, without a CSV file:

  ```yaml
  - id: clamp
    function: example::clamp_range
    table:
      inputs:  [x, lo, hi]
      outputs: [return]
      rows:
        - [-2.5, 0.0, 1.0, 0.0]
        - [2.5,  0.0, 1.0, 1.0]
  ```

  Each row is its own test, named `clamp[0]`, `clamp[1]` and so on. See
  [`table`](./YAML_SCHEMA.md#table-many-sets-of-values).
- **Examples that run.** [`examples/`](../examples/) now has one small test file
  for each way to give the expected answer. They run with CTL's own tests.
- **Rewritten guides,** including
  [when to use each way of giving the expected answer](./YAML_SCHEMA.md#giving-the-expected-answer).

### Mistakes that are now reported

These used to be ignored, so a test could pass without checking what its author
meant:

- An unknown key, a `sweep` or `image` block without the matching `mode`, and two
  tests with the same `id`.
- An input that the function does not have, under `inputs` or `input_channels`. It
  was ignored if the real input has a default value.
- A value that an input can not hold. `3.7` was cut down to 3 for an `int`, and
  text, such as a misspelled `true`, was passed in as 0.
- An expected answer of `3.7` when an `int` function returns 3. This used to pass.
- A CSV file with several rows in a test without `mode: sweep`. Only the first row
  was checked.
- `exr` without `mode: image`. This could crash.
- A `--filter` that matches no test.
- A `per_field` name that matches no output, in a CSV test.
- `ulp` without `ulp_precision` in an image test, when the `ulp` is only under
  `per_channel` or `per_field`.

### Fixed

- `--filter` runs only the tests that match. It used to run them all and hide the
  others, so a hidden failure still made the run fail.
- `per_field` works in every row of a CSV test. It used to have no effect.
- `per_field` works on `half` values. It used to be reported as an error.
- `per_channel` limits in a test are kept when the file has `defaults`. They used
  to be lost.

---

## v1.1 -- nested aggregates end-to-end

v1.1 is the first release in which ctltest marshals the full CTL type
system at every boundary -- no more flat-type restriction, no more dropping
per-field tolerances at array-of-struct leaves. The release is driven by a
single fix in the interpreter's path parser, plus the library changes that
fall out of it.

### Highlights

- **Nested aggregates fully supported in YAML inputs and expected answers.** Inputs
  and expected outputs can now be arbitrarily nested composites: `float[M][N]`,
  `struct Foo { float v[K]; int n; }`, `Point q[K]`, and combinations thereof.
  The v1.0 load-time rejection of non-flat types has been removed.
- **Per-field tolerances address nested leaves correctly.** Dotted/bracketed
  paths in `per_field` (e.g. `return.v[2]`, `q[0].x`) now resolve through
  multi-segment paths into struct members and array cells. In v1.0 the
  interpreter's path parser silently stopped after the first segment, which
  is why the flat-type restriction existed.
- **C++ unit test binary.** A new `ctltest_unit` binary checks
  ctltest_core's public API -- Value, Tolerance::merge,
  compareTyped, validateTolerancePaths, CsvTable, YamlLoader, and six
  Marshal round-trip suites (scalar, flat array, struct, nested array,
  struct-with-array, array-of-struct). Registered under a new `ctltest-unit`
  ctest label, distinct from the `ctltest` label used by the YAML
  self-tests.
- **Path-parser test in the core interpreter.** A new
  `unittest/IlmCtl/testPathParser.cpp` test in the core `IlmCtlTest` binary
  exercises the fixed parser with matrix, struct-with-array, and
  array-of-struct fixtures. Uses an explicit `CHECK`/`abort()` macro so the
  test is effective in both Debug and Release builds (under `NDEBUG`,
  `assert()` compiles out).
- **Documentation set.** Seven reference docs now ship under `docs/`:
  - [`QUICKSTART.md`](./QUICKSTART.md) -- five-minute first test.
  - [`YAML_SCHEMA.md`](./YAML_SCHEMA.md) -- everything you can write in a test
    file.
  - [`CLI.md`](./CLI.md) -- `ctltest` flags, env vars, exit codes,
    interaction with ctest.
  - [`TESTKIT_API.md`](./TESTKIT_API.md) -- tests written in CTL.
  - [`CORE_API.md`](./CORE_API.md) -- C++ `ctltest_core` API for
    downstream embedders.
  - [`ARCHITECTURE.md`](./ARCHITECTURE.md) -- contributor-facing
    component map, rules to keep, and how to add a feature.
  - [`TOLERANCE.md`](./TOLERANCE.md) -- merge order, pass-if-any
    semantics, half rounding, ULP precision, image-mode extras.

### Interpreter fix -- `Ctl::Type::childElementV`

v1.0's flat-type restriction was a workaround for an off-by-one in
`lib/IlmCtl/CtlType.cpp` when parsing slash-separated paths. Given
`"i/j"`, the parser extracted the leaf `"j"` but passed `"i/j"` (minus one
character: `"i/"` becomes `"i"` after a stray adjustment) as the head segment,
producing a malformed recursion that drove `CtlExc::_explain` into stack
overflow on certain inputs.

The fix (one character) lets the parser consume every segment in the path.
With it, `TypeStorage::set("m/1/2", ...)` on a `float[M][N]` argument now
reaches the correct leaf, and by extension struct members and nested
composites all work. No behavior change for any caller using single-segment
paths, which was every existing in-tree caller other than ctltest.

### Marshal changes

- `Marshal::join` now uses `/` as the separator so joined paths are valid
  arguments for `TypeStorage::set/get` directly. v1.0 used `.` for human
  readability and paid for it with the flat-type restriction.
- `validateFlatType` is gone. Load-time rejection of nested types was a
  workaround for the parser bug; with the fix in place the check would
  reject valid tests.

### Upgrading from v1.0

**No breaking changes for valid v1.0 tests.** The flat-type restriction was
the only place v1.0 rejected input that v1.1 accepts, and v1.0 would have
emitted a clear load-time error (`"only flat types supported"`) for any
test that now works under v1.1. If your suite passed on v1.0, it passes on
v1.1.

If you had workarounds for the flat-type restriction -- flattening a
`float[3][3]` into `float[9]` and reshaping inside the CTL function, say,
or splitting a struct into N scalar outputs -- you can now author the
natural shape directly:

```yaml
# v1.0 workaround
inputs:
  m_flat: [1, 2, 3, 4, 5, 6, 7, 8, 9]
oracle:
  inline:
    out_flat: [1, 4, 7, 2, 5, 8, 3, 6, 9]

# v1.1 native
inputs:
  m: [[1,2,3], [4,5,6], [7,8,9]]
oracle:
  inline:
    out: [[1,4,7], [2,5,8], [3,6,9]]
```

Per-field tolerances can now address cells inside nested shapes:

```yaml
# v1.0: only flat per_field keys worked reliably
tolerance:
  abs: 1.0e-5
  per_field:
    "return.x": { abs: 5.0e-4 }

# v1.1: any leaf addressable via the compareTyped path syntax
tolerance:
  abs: 1.0e-5
  per_field:
    "return.v[2]": { abs: 5.0e-4 }
    "q[0].x":      { abs: 1.0e-4 }
```

### Verification

Run everything under the `ctltest` and `ctltest-unit` labels:

```sh
cmake -S . -B build -DCTL_BUILD_TESTS=ON -DCTL_BUILD_MODULETEST=ON
cmake --build build -j
ctest --test-dir build -L 'ctltest|ctltest-unit' --output-on-failure
```

This runs the YAML self-tests and the C++ unit tests. The IlmCtl path-parser test is part of
`IlmCtlTest` which is exercised by `ctest -L ctl` in the interpreter tier.

---

## v1.0 -- more mistakes reported

v1.0 added no new modes. It reports more mistakes in test files, with clearer
messages.

### Highlights

- A `per_field` limit on a whole number, a bool or a string is an error. These
  always have to match exactly.
- A `per_field` name that matches no output is an error. Both are reported when
  the test runs, because they depend on what the function returns.
- Half values: authored expected values are rounded to nearest-even once
  on load; diagnostics render both the authored decimal and the rounded
  16-bit pattern, so that small differences are visible.
- CSV columns that do not match the function are an error, unless the test says
  `strict: false`.
- Known-failure (`known_failure: true`) inverts the verdict; a passing
  known-failure test emits `UNEXPECTED PASS` and fails, preventing silent
  regressions.

### Constraints (lifted in v1.1)

- Inputs and expected answers were restricted to "flat" types: scalars, fixed arrays
  of scalars, and flat structs whose members are all scalars. Any nested
  combination was rejected at load time with an explanatory diagnostic.
  This has been lifted in v1.1; see above.

---

## v0.5 -- snapshots and tests written in CTL

### Highlights

- **Snapshots** -- save the answers from one run, then check that they do not
  change. A saved file is written only when the command says
  `--update-snapshots` (or `CTL_TEST_UPDATE_SNAPSHOTS=1` is set) and the test
  says `writable: true`. If there is no saved file yet, the command also needs
  `--allow-new-snapshots`. Without it the test fails, so a missing file is never
  mistaken for a pass.

- **Tests written in CTL** -- for tests that need a loop, check a rule, or look at
  a value partway through a calculation. A test is a CTL function with no
  parameters that returns `void` and calls `testkit::expect_near_f` or
  `testkit::expect_true`. A YAML file lists the ones to run. The results do not
  depend on reading printed text.

- CLI walker skips `snapshots/` subdirectories so `ctltest path/to/suite/`
  doesn't recurse into the side files snapshot tests produce.

---

## v0.4 -- CLI and structured output

### Highlights

- **`ctltest` CLI** -- standalone binary installed alongside `ctlrender`.
  Walks directories of YAML suites, filters by glob, selects a reporter at
  flag time. Thin wrapper around `ctltest_core::Runner` -- 100% of its
  execution path is shared with the in-tree `ctltest_run_one` driver.
- **TAP v14 reporter** -- standard streaming format for CI integration.
- **JUnit XML reporter** -- consumed by Jenkins, GitLab, GitHub Actions.
  Each CTL test becomes a `<testcase>`, each diagnostic a `<failure>`
  entry with structured `expected`/`got`/`abs_err`/`rel_err`/`ulp_err`
  fields.
- `--filter`, `--output`, `--reporter` flags. `--update-snapshots[=force]`
  reserved for v0.5.

### Usage

```sh
# Run one suite, human output:
ctltest tests/selftest/scalar_roundtrip.yaml

# CI: run a directory, emit TAP to stdout:
ctltest --reporter tap tests/

# CI: run a directory, emit JUnit XML to a file:
ctltest --reporter junit --output results.xml tests/
```

---

## v0.3 -- image conformance

### Highlights

- **Image mode** -- reference-EXR conformance tests. Source EXR channels
  are passed to CTL inputs (using `input_channels`, or by matching names), the function runs per-pixel with batching up
  to `SimdInterpreter::maxSamples()` lanes, and the resulting image is
  compared with the reference EXR.
- **Per-channel tolerance** -- `per_channel: { R: {...}, G: {...} }`.
- **`max_failing_pixels`** -- how many values may be wrong before the test
  fails. It counts each channel of a pixel separately. Use 0 or more.
- If the test fails, `<reference>.actual.exr` and `<reference>.diff.exr` are
  written next to the reference image.
- `ImageIO` ships a minimal EXR read path copied from `ctlrender` -- the
  full refactor of `ctlrender/exr_file.{cc,hh}` into a shared module is
  deferred.

### ULP-in-image-mode quirk

When a `ulp:` tolerance is set in image mode, the author must specify
`ulp_precision: float` (v1.0 default) explicitly. `half` and `native` are
reserved for a later release. Mixing `ulp:` with half channels without an
explicit `ulp_precision` is a load-time error.

---

## v0.2 -- values in CSV files

### Highlights

- **`mode: sweep`** -- one YAML test reads its values from the rows of a CSV.
  The runner batches rows into `maxSamples()`-lane varying calls, so 1000 rows
  need only a few CTL calls.
- **`CsvTable` / `CsvOracle`** -- the CSV reader supports comma-separated
  fields, double-quoted fields with `""` escapes, CRLF/LF line endings,
  and `#` comment lines. Column shape is strict by default (extra/missing
  columns fail load) with an opt-out `strict: false` that downgrades to
  warning.
- **Expected answers in a CSV** -- one file holds the inputs (`sweep.inputs`) and
  another holds the expected answers (`oracle.csv`). Column names match the CTL
  outputs, or `return`.

### Varying-dispatch caveats

- CTL parameters are uniform by default. In `mode: sweep` the runner
  promotes every input and output arg to varying via `setVarying(true)`
  before binding. The public `FunctionArg::setVarying()` docs call this
  "undefined" for outputs, but the Simd backend resizes its internal
  register correctly and `CtlSimdFunctionCall` reconciles the flag after
  the call. This is the same pattern used in the interpreter's own test
  binary.

---

## v0.1 -- foundation

Initial release. Enough framework to obsolete the prior community
`ctlrender`-stdout-grep approach for scalar and fixed-array tests.

### Highlights

- **`moduletest/lib/ctltest_core`** static library with CaseModel, Result,
  YamlLoader, CsvTable, Marshal, InterpRunner, Oracle, InlineOracle,
  Reporter, ConsoleReporter, Runner.
- **`ctltest_run_one`** ctest driver binary. Not installed; invoked only
  by ctest entries generated from `moduletest/tests/manifest.txt` via
  `ctltest_add_yaml()`. 100% of its execution path shared with the v0.4+
  CLI.
- **YAML schema v1**: `version:`, `suite:`, `modules:`, `module_paths:`,
  `defaults.tolerance:`, `tests:` array with `id`, `description`,
  `function`, `inputs`, `oracle.inline`, `tolerance`, `returns_name`,
  `ignore_outputs`, `tags`, `known_failure`.
- **Type coverage (v0.1)**: bool, int, uint, half, float, string; fixed
  arrays of scalars; flat structs. Varying-struct-output rejected at load
  time.
- **CMake integration**: `option(CTL_BUILD_MODULETEST ON)` turns the
  subdirectory on or off; yaml-cpp pulled via `find_package(CONFIG QUIET)` with
  `FetchContent` fallback, mirroring the sleef precedent. C++17 scoped to
  `ctltest_core` via `target_compile_features(... PUBLIC cxx_std_17)`;
  the rest of the project stays on C++11.

---

## Known limitations (as of v1.1)

- **Struct partial-default binding** -- `FunctionArg::hasDefaultValue()` is
  per-arg, not per-field. Struct literals in YAML must be complete;
  partial-struct `defaults: inherit` semantics are deferred.
- **Struct outputs** do not work in `mode: sweep` or `mode: image`. The test
  fails with "not yet supported". Numbers and arrays work in every mode.
- **`ulp_precision`** has to be `float`.
- **EXR read path** -- ImageIO copies the ~100 LOC read path from
  `ctlrender/exr_file`. Unifying both into one module is deferred to a
  later release that touches `ctlrender`.
- **Python bindings** -- out of scope for v1.x.

## Directory layout reference

```
moduletest/
  CMakeLists.txt       # reads tests/manifest.txt, adds lib/driver/cli/unittest
  lib/                 # ctltest_core static library
  driver/              # ctltest_run_one (ctest entry)
  cli/                 # ctltest (installed alongside ctlrender)
  cmake/               # CtlTestDiscover.cmake with ctltest_add_yaml()
  unittest/            # C++ unit tests for ctltest_core (ctltest-unit label)
  tests/
    manifest.txt       # git-tracked list of YAML paths for ctest
    selftest/          # framework self-tests
    fixtures/          # minimal CTL modules + EXRs for self-tests
  examples/            # copy-paste-editable authoring examples
  docs/
    RELEASE_NOTES.md   # this document
```

## Further reading

- `moduletest/examples/README.md` -- which kind of test to use, and when.
- `moduletest/examples/` -- one example that runs for each way to give the
  expected answer.
