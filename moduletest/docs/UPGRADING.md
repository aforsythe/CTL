# Moving to a newer ctltest

What you may need to change in your tests, newest first. For everything that is
new in each version, see [`RELEASE_NOTES.md`](./RELEASE_NOTES.md).

## v1.1 to the next version

**New:** a [`table`](./YAML_SCHEMA.md#table-many-sets-of-values) lets one test
list many sets of values. If you have several tests that call the same function
with different numbers, you can turn them into one table. You do not have to.

**Some mistakes that used to be ignored are now errors.** The tests may have been
passing without checking what you thought they did. Fix the line in the message:

| Message | What to do |
|---------|------------|
| `unknown key '...'` | A word is misspelled, or is in the wrong place. The message lists the words you can use. If you kept a block at the top of the file only to reuse it with `*`, move it to the first test that uses it. |
| `duplicate test id '...'` | Two tests have the same `id`. Rename one. |
| `a 'sweep' block needs 'mode: sweep'` | Add the `mode`, or delete the block. The same goes for `image`. |
| `... has no input named '...'` | The name of an input is misspelled. The message lists the inputs that the function has. |
| `expected a whole number ...` | An `int` or `unsigned int` can not hold this value, because it has a fraction or is too large or too small. It used to be changed to fit. |
| `expected a number, true or false` | There is text where a number should be, such as `0,5` or a misspelled `true`. An empty cell in a CSV file counts as text too. It used to be passed in as 0. |
| `an 'exr' oracle needs 'mode: image'` | Add the `mode`, and an `image` block. |
| `expected one data row (use 'mode: sweep' ...)` | Only the first row of this CSV file was being checked. Add `mode: sweep`, or delete the other rows. |
| `image mode with ulp: tolerance requires image.ulp_precision` | Add `ulp_precision: float` under `image`. This is now also checked when `ulp` is only under `per_channel` or `per_field`. |
| `per_field key does not resolve` | With CSV files, a name under `per_field` does not match any output. |
| `no test id matches '...'` | The name after `--filter` is misspelled. This used to report success. |

**An expected answer with a fraction no longer matches a whole number.** A test
that expected `3.7` used to pass when an `int` function returned 3.

**`--filter` now runs only the tests that match.** It used to run them all and
hide the others, so a hidden test that failed still made the run fail.

**`per_field` now works in every row of a CSV test,** and `per_channel` limits in
a test are no longer lost when the file also has `defaults`. A test that was
using the wrong limit may start to fail or pass.

## v1.0 to v1.1

Nothing to change. Inputs and expected answers can now have arrays inside
structs, structs inside arrays, and arrays of arrays. If you had split these up
to get around the old limit, you can put them back together.

`ctest` has a new label, `ctltest-unit`, for the tests of ctltest's own C++ code.

## v0.x to v1.0

Some settings that had no effect are now errors, such as a `per_field` limit on a
whole number, or a `per_field` name that does not match any output. Fix the line
in the message.

## v0.4 to v0.5

You can now use a
[`snapshot`](./YAML_SCHEMA.md#snapshot-check-that-answers-have-not-changed) to
check that answers have not changed.

## v0.3 to v0.4

There is now a `ctltest` program. If a script runs `ctltest_run_one`, it still
works, but `ctltest` can also write its results in formats that other tools read.

## v0.2 to v0.3

You can now compare whole images, with `mode: image`.

## v0.1 to v0.2

You can now keep values in CSV files, with `mode: sweep`.
