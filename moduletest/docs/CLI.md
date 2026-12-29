# Running `ctltest`

```
ctltest [options] <file or folder> [<file or folder> ...]
```

Give it a test file to run, or a folder to run every `.yaml` and `.yml` file in
it, including the folders inside. Folders named `snapshots` are skipped, because
they hold saved answers and not tests.

```
ctltest tests/hue.yaml                    # one file
ctltest tests/                            # every test in a folder
ctltest --filter clamp tests/             # one test, by name
ctltest --filter 'clamp*' tests/          # every test whose name starts with "clamp"
ctltest --reporter junit --output results.xml tests/    # save the results to a file
```

## Reading the results

```
ctltest: mymodule -- 1 case
  [FAIL] scale_by_two  (248 us)
      at return: expected 3.1, got 3 [abs=1.000e-01 rel=3.226e-02 ulp=419430] (tol: test.tolerance)

summary: 0/1 passed, 1 failed
```

| Part | What it means |
|------|---------------|
| `at return` | Which value is wrong. It can also be an output's name, a struct member (`return.b`), a place in an array (`curve[2]`), a row in a CSV file (`row[3].return`), or a channel and pixel (`R[4,0]`). Counting starts at 0. |
| `expected`, `got` | The answer in your test, and the answer from the function. |
| `abs=` | The size of the error. |
| `rel=` | The error as a fraction of the expected answer. |
| `ulp=` | The error in float steps. A step is the gap to the next number a float can store. |
| `tol:` | Which limit was used. See [`TOLERANCE.md`](./TOLERANCE.md). |

Each test ends in one of these ways:

| Result | What it means |
|--------|---------------|
| `PASS` | The answer is right. Also shown for a test marked `known_failure` while the answer is still wrong. |
| `FAIL` | The answer is wrong. |
| `ERROR` | The function could not be run. For example, its name is misspelled, or an input is missing, misspelled, or has a value it can not hold. |
| `UNEXPECTED PASS` | A test marked `known_failure` now gives the right answer. Delete the `known_failure` line. |

A mistake in the test file itself is shown as `load error`, with the line number.
None of the tests in that file run, but the other files still do.

## Options

### `--filter NAME`

Run only the tests whose `id` matches. `*` stands for any text, and `?` for any
one character. Put quotes around a name that has `*`, `?` or `[` in it, so that
your shell leaves it alone.

```
ctltest --filter 'hue_*' tests/           # names that start with "hue_"
ctltest --filter clamp tests/             # the test named "clamp", or every row if it is a table
ctltest --filter 'clamp[2]' tests/        # one row of the "clamp" table
```

If no test has that name, `ctltest` says so and does not report success.

### `--update-snapshots` and `--allow-new-snapshots`

Save new answers for a [`snapshot`](./YAML_SCHEMA.md#snapshot-check-that-answers-have-not-changed)
test. Only tests that say `writable: true` are changed.

```
ctltest --update-snapshots --allow-new-snapshots tests/curve.yaml     # the first time
ctltest --update-snapshots tests/curve.yaml                           # after a change you meant to make
git diff                                                              # always look at what changed
```

- `--update-snapshots` replaces the saved answers for each test that does not
  match, and the test then passes.
- `--allow-new-snapshots`, used together with it, also saves answers for tests
  that have none yet. It is separate so that a missing file is not filled in
  without anyone noticing.
- `--update-snapshots=force` does the same as `--update-snapshots`.

### `--reporter console`, `tap` or `junit`

How to write the results.

- `console` is the normal output, for people to read.
- `tap` is the Test Anything Protocol, a plain text format that other tools can
  read.
- `junit` is an XML format that Jenkins, GitLab and many other tools can show.

### `--output FILE`

Write the results to a file and not to the screen. It replaces the file if there
is one. Load errors still go to the screen.

### `--no-color`

Leave out the color codes. Use this when you save normal output to a file.

### `-h` or `--help`

Show the list of options.

## Exit code

For scripts, and for tools that run the tests for you:

| Code | What it means |
|------|---------------|
| `0`  | Every test passed. |
| `1`  | At least one test did not pass, or a test file could not be loaded. |
| `2`  | The command was wrong: an unknown option, no test files found, an output file that could not be written, or a `--filter` that matches no test. |

## Environment variables

You can set these in place of the two snapshot options:

| Variable                       | Same as |
|--------------------------------|---------|
| `CTL_TEST_UPDATE_SNAPSHOTS=1`    | `--update-snapshots` |
| `CTL_TEST_ALLOW_NEW_SNAPSHOTS=1` | `--allow-new-snapshots` |

## Running with CTL's own tests

When you build CTL, each test file named in `moduletest/tests/manifest.txt` also
runs as part of CTL's tests:

```
ctest --test-dir build -L '^ctltest$'       # the test files
ctest --test-dir build -L '^ctltest-unit$'  # the tests of ctltest's own C++ code
ctest --test-dir build -L ctltest           # both
```

## Limits

- Tests run one at a time.
- There is no time limit, so a CTL function that never ends stops the run.
