# What you can write in a test file

This page lists everything you can write in a `ctltest` test file. If you are
new to `ctltest`, start with [`QUICKSTART.md`](./QUICKSTART.md).

- [The top of the file](#the-top-of-the-file)
- [A test](#a-test)
- [Giving the expected answer](#giving-the-expected-answer)
  - [`inline`: write the answer in the test](#inline-write-the-answer-in-the-test)
  - [`table`: many sets of values](#table-many-sets-of-values)
  - [`csv`: values kept in CSV files](#csv-values-kept-in-csv-files)
  - [`exr`: compare a whole image](#exr-compare-a-whole-image)
  - [`snapshot`: check that answers have not changed](#snapshot-check-that-answers-have-not-changed)
  - [Tests written in CTL](#tests-written-in-ctl)
- [How to write values](#how-to-write-values)
- [How close is close enough](#how-close-is-close-enough)
- [File and folder names](#file-and-folder-names)
- [Not supported yet](#not-supported-yet)

A misspelled word in a test file is an error. The message gives the line number
and the words you can use there:

```
load error in my_test.yaml: my_test.yaml:12:5: unknown key 'tolerence' in test; allowed keys: id description ...
```

## The top of the file

```yaml
version: 1
suite: my_tests

modules:
  - my_module             # loads my_module.ctl

module_paths:
  - .                     # look in the same folder as this file

defaults:
  tolerance:
    abs: 1.0e-6

tests:
  - id: ...
```

| Key            | Needed? | What it is |
|----------------|---------|------------|
| `version`      | yes     | Always `1`. |
| `suite`        | no      | A name for this file's tests, shown in the results. |
| `modules`      | yes     | The CTL files to load, in order, without the `.ctl`. |
| `module_paths` | no      | The folders to look in for CTL files. |
| `defaults`     | no      | Settings for every test in the file. Only `tolerance` can go here. |
| `tests`        | yes     | The list of tests. |

## A test

```yaml
- id: clamp_lowers_a_high_value
  description: 2.5 is above the limit of 1, so we get 1.
  function: my_module::clamp_range
  inputs: { x: 2.5, lo: 0.0, hi: 1.0 }
  oracle: { inline: { return: 1.0 } }
```

| Key              | Needed? | What it is |
|------------------|---------|------------|
| `id`             | yes     | The name of the test. Each test in a file needs a different one. |
| `function`       | yes     | The CTL function to call, as `module::function`. |
| `description`    | no      | A note, shown next to the result. |
| `inputs`         | see right | The function's inputs, by name. Leave out an input to use its default value from the CTL. Not used with `table`, or with any `mode` below. |
| `oracle`         | see right | The expected answer. "Oracle" is ctltest's word for where the right answer comes from. Not used with `table` or `mode: ctl_native`. |
| `table`          | no      | Many sets of inputs and expected answers. Takes the place of `inputs` and `oracle`. |
| `mode`           | no      | Where the inputs come from. Leave it out for `inputs` or a `table`. The others are `sweep` (CSV files), `image` (an image) and `ctl_native` (the test is written in CTL). |
| `sweep`          | with `mode: sweep` | Which CSV file to read. |
| `image`          | with `mode: image` | Which image to read. |
| `tolerance`      | no      | How far off an answer may be and still pass. |
| `ignore_outputs` | no      | Outputs you do not want to check, such as `[larger]`. |
| `known_failure`  | no      | Set to `true` for a problem you know about but have not fixed. See below. |
| `returns_name`   | no      | Another name for the return value, to use in place of `return`. |
| `tags`           | no      | Labels for your own use. The results do not show them yet. |

Check the spelling of each name under `inputs`. If the CTL input has a default
value, a misspelled name is not reported, and the test uses the default.

**`known_failure`** lets you keep a test for a problem you have not fixed yet.
While the answer is wrong, the test counts as a pass. When the answer becomes
right, the test reports `UNEXPECTED PASS` and fails, which reminds you to delete
the `known_failure` line.

## Giving the expected answer

There are six ways to tell `ctltest` what the right answer is. Most tests need
only the first two.

| Way | Use it when | You also need |
|-----|-------------|---------------|
| [`inline`](#inline-write-the-answer-in-the-test) | You know the answer, and it is short enough to type. Start here. | |
| [`table`](#table-many-sets-of-values) | You want to try one function with several sets of values. | |
| [`csv`](#csv-values-kept-in-csv-files) | You have a long list of values, or they come from a spreadsheet or a script. | `mode: sweep` |
| [`exr`](#exr-compare-a-whole-image) | The function works on pixels, and you have an image you trust. | `mode: image` |
| [`snapshot`](#snapshot-check-that-answers-have-not-changed) | There are too many numbers to type, and you want to know if any of them change. | |
| [Written in CTL](#tests-written-in-ctl) | You need a loop, or want to check a rule and not exact numbers. | `mode: ctl_native` |

Every one has an example you can run in [`examples/`](../examples/).

Where does the right answer come from? Work it out by hand, in a spreadsheet, or
in another language, or take it from a published document. If you copy it from
the output of the function you are testing, the test can only tell you that the
answer changed, not that it was right. That is what a `snapshot` is for.

### `inline`: write the answer in the test

**Use it when** you know the right answer and it is short enough to type.

**Example:** a value of 2.5 is limited to the range 0 to 1, so you expect 1.

```yaml
- id: clamp_lowers_a_high_value
  function: example::clamp_range
  inputs: { x: 2.5, lo: 0.0, hi: 1.0 }
  oracle:
    inline:
      return: 1.0
```

`return` is the value the function returns. If the function has `output`
parameters, use their names:

```yaml
- id: sort_two_numbers
  function: example::sort_two
  inputs: { a: 5.0, b: 3.0 }
  oracle:
    inline:
      smaller: 3.0
      larger: 5.0
```

Every output needs an answer. If you do not want to check one, name it in
`ignore_outputs`. That way an output is never skipped by accident.

**If it fails,** you see the output's name, what you expected, and what you got:

```
at return: expected 0.9, got 1 [abs=1.000e-01 rel=1.111e-01 ulp=1677722] (tol: test.tolerance)
```

Example to run: [`inline.yaml`](../examples/inline.yaml)

### `table`: many sets of values

**Use it when** you want to try one function with several sets of values, such
as the ends of a range, the middle, and values outside it.

**Example:** check that a function limits values that are too low, leaves values
in range alone, and limits values that are too high.

```yaml
- id: clamp
  function: example::clamp_range
  table:
    inputs:  [x, lo, hi]
    outputs: [return]
    rows:
      #  x     lo   hi   expected
      - [-2.5, 0.0, 1.0, 0.0]
      - [0.42, 0.0, 1.0, 0.42]
      - [2.5,  0.0, 1.0, 1.0]
```

- `inputs` lists the names of the function's inputs.
- `outputs` lists the names of its outputs, or `return`.
- Each row holds the input values, then the expected answers, in that order.

A `table` takes the place of `inputs` and `oracle`, so do not write those in the
same test. It does not use a `mode`.

Each row is its own test. The rows above are named `clamp[0]`, `clamp[1]` and
`clamp[2]`, counting from 0. The results show the inputs of each row:

```
[PASS] clamp[0] -- x: -2.5, lo: 0, hi: 1
[PASS] clamp[1] -- x: 0.42, lo: 0, hi: 1
[PASS] clamp[2] -- x: 2.5, lo: 0, hi: 1
```

To run one row, use `--filter 'clamp[2]'`. To run them all, use
`--filter clamp`.

For more than one output, add a column for each. A struct or an array takes up
one place in the row:

```yaml
- id: scale_color
  function: example::scale_color
  table:
    inputs:  [c, gain]
    outputs: [return]
    rows:
      - [{ r: 0.1, g: 0.2, b: 0.4 }, 2.0, { r: 0.2, g: 0.4, b: 0.8 }]
```

`tolerance`, `ignore_outputs` and `known_failure` apply to every row.

**Use CSV files instead** for hundreds of rows. With a table, `ctltest` loads the
CTL files again for every row. With CSV files, it loads them once.

**If it fails,** you see which row, with its inputs:

```
[FAIL] clamp[1] -- x: 0.42, lo: 0, hi: 1
    at return: expected 0.5, got 0.42 [abs=8.000e-02 rel=1.600e-01 ulp=2684355] (tol: test.tolerance)
```

Example to run: [`table.yaml`](../examples/table.yaml)

### `csv`: values kept in CSV files

**Use it when** you have a long list of values, or they come from a spreadsheet,
a measurement, or a script.

**Example:** you worked out 1000 points of an encoding curve in Python, and want
to check that the CTL gives the same ones.

```yaml
- id: encode_many_values
  mode: sweep                         # read the inputs from a CSV file
  function: example::encode
  sweep:
    inputs: csv/encode_inputs.csv
  oracle:
    csv: csv/encode_expected.csv
```

There are two files. The first line of each one names the columns:

```
encode_inputs.csv      encode_expected.csv

x                      return
0.0                    0.00000000
0.18                   0.45865645
1.0                    1.00000000
```

- The inputs file has a column for each input of the function, including any with
  a default value.
- The expected file has a column for each output, or `return`.
- The first row of one goes with the first row of the other, and so on. Both
  files need the same number of rows.
- Empty lines, and lines that start with `#`, are skipped.

All the rows together count as one test.

A column with the wrong name is an error. To get a warning and carry on, add
`strict: false` under `sweep`.

`csv` always goes with `mode: sweep`. Do not use it without, because then only
the first row of the expected file is checked.

**Use something else** if a function returns a struct. CSV files can not hold
structs or arrays, so use a `table`.

**If it fails,** you see which rows are wrong, counting from 0:

```
at row[1].return: expected 0.0432876, got 0.0562341 [abs=1.295e-02 rel=2.991e-01 ulp=3475307] (tol: test.tolerance)
```

Example to run: [`csv.yaml`](../examples/csv.yaml)

### `exr`: compare a whole image

**Use it when** the function works on pixels, and you have an image you trust.
It could come from another program, an earlier release, or a published reference.

**Example:** run a test chart through your output transform, and check that it
matches the reference image.

```yaml
- id: warm_up_an_image
  mode: image                         # read the inputs from an image
  function: example::warm_pixel
  image:
    input: images/input.exr
    input_channels:  { r: R, g: G, b: B }                 # CTL input: image channel
    output_channels: { R: r_out, G: g_out, B: b_out }     # image channel: CTL output
  oracle:
    exr: images/expected.exr
```

The function runs once for each pixel. The two images need the same size.

| Key under `image`  | Needed? | What it is |
|--------------------|---------|------------|
| `input`            | yes     | The image to read. |
| `input_channels`   | no      | Which image channel goes to which CTL input. Leave it out if the names already match. |
| `output_channels`  | no      | Which CTL output goes to which image channel. Leave it out if the names already match. |
| `ulp_precision`    | with `ulp` | Always `float`. Needed if the test uses a `ulp` limit. |

| Key under `oracle`   | Needed? | What it is |
|----------------------|---------|------------|
| `exr`                | yes     | The reference image. |
| `max_failing_pixels` | no      | How many values may be wrong before the test fails. Use 0 or more. The default is 0. |

`max_failing_pixels` counts values, not whole pixels. A pixel that is wrong in
red, green and blue counts as 3.

`exr` always goes with `mode: image`, and so does `max_failing_pixels`.

**It is a good idea to add** a small table that tests a few single pixels. An
image tells you that something is wrong. A single pixel makes it easier to work
out why.

**If it fails,** you see the channel and the pixel, as `[x,y]`:

```
at B[0,0]: expected 0.5, got 0.6 [abs=1.000e-01 rel=2.000e-01 ulp=1677722] (tol: test.tolerance)
```

Two images also appear next to the reference: `expected.exr.actual.exr` is what
the function gave, and `expected.exr.diff.exr` is the difference.

Example to run: [`exr.yaml`](../examples/exr.yaml)

### `snapshot`: check that answers have not changed

A snapshot is a file of answers saved from an earlier run. The test compares new
answers with the saved ones.

**Use it when** there are too many numbers to type, or when you are about to tidy
up some code and want to know if its answers change.

**Example:** a function builds a table of 1024 numbers. You plotted them once and
the curve looked right. Now you want to know if it ever changes.

```yaml
- id: encode_curve_has_not_changed
  function: example::encode_curve
  oracle:
    snapshot:
      path: snapshots/encode_curve.yaml
      writable: true
```

**Step 1. Save the answers.** The saved file does not exist yet, so ask
`ctltest` to make it:

```
ctltest --update-snapshots --allow-new-snapshots my_test.yaml
```

Look at the saved numbers and check that they are right. Then add the file to
git along with the test.

**Step 2. Run the test as usual.** It passes as long as the answers stay the
same.

```
ctltest my_test.yaml
```

**Step 3. If you change the function on purpose,** save the new answers, then
look at what changed:

```
ctltest --update-snapshots my_test.yaml
git diff snapshots/
```

Always look at the difference. `--update-snapshots` accepts whatever the function
gives, and the test then passes.

`writable: true` lets `--update-snapshots` replace the file. For answers that
should never change, leave it out and use the short form. You then have to edit
or delete the file yourself:

```yaml
  oracle:
    snapshot: snapshots/encode_curve.yaml
```

Keep saved files in a folder named `snapshots`. When you give `ctltest` a folder
to run, it skips folders with that name. Anywhere else, it would try to run the
saved file as a test.

**Use something else** if you know the right answer. A snapshot can not tell you
that the saved answers were right, only that they are different now.

**If it fails,** you see which value changed:

```
at curve[1]: expected 0.206938, got 0.235969 [abs=2.903e-02 rel=1.403e-01 ulp=1948188] (tol: test.tolerance)
```

If the message says `snapshot not yet recorded`, the saved file is missing. Go
back to step 1.

Example to run: [`snapshot.yaml`](../examples/snapshot.yaml)

### Tests written in CTL

**Use it when** you need a loop, you want to check a rule and not exact numbers,
or you want to look at a value partway through a calculation.

**Example:** check that a brighter input never gives a darker output.

```yaml
- id: encode_never_goes_down
  mode: ctl_native                    # the test is written in CTL
  function: test_example::test_encode_never_goes_down
```

The CTL function does the checking, so there is no `inputs` or `oracle`:

```ctl
void
test_encode_never_goes_down()
{
    float previous = example::encode(0.0);
    for (int i = 1; i <= 100; i = i + 1)
    {
        float position = i;
        float current  = example::encode(position / 100.0);
        testkit::expect_true(current >= previous);
        previous = current;
    }
}
```

**Use something else** whenever you can write down the inputs and the answers. A
`table` is shorter, and its messages say more.

See [`TESTKIT_API.md`](./TESTKIT_API.md) for the functions you can call.

Example to run: [`tests_in_ctl.yaml`](../examples/tests_in_ctl.yaml) and
[`test_example.ctl`](../examples/test_example.ctl)

## How to write values

| CTL type                  | How to write it |
|---------------------------|-----------------|
| `float`, `half`           | `0.18` or `1.0e-6` |
| `int`, `unsigned int`     | `42`. Always use a whole number. |
| `bool`                    | `true` or `false` |
| `string`                  | `"hello"` |
| Array, `float[3]`         | `[1.0, 2.0, 3.0]` |
| Array of arrays, `float[2][3]` | `[[1.0, 2.0, 3.0], [4.0, 5.0, 6.0]]` |
| Struct                    | `{ x: 1.0, y: 2.0 }` |

You can put arrays inside structs and structs inside arrays. List every member of
a struct, both in the inputs and in the expected answer.

To use the same block twice, name it with `&` the first time and repeat it with
`*`:

```yaml
tests:
  - id: first
    tolerance: &strict_limit { abs: 1.0e-7 }
    ...
  - id: second
    tolerance: *strict_limit
    ...
```

## How close is close enough

Computers round decimal numbers, so an answer is rarely exact. `tolerance` says
how far off an answer may be and still pass.

```yaml
tolerance:
  abs: 1.0e-6                   # off by no more than 0.000001
  rel: 1.0e-6                   # off by no more than one part in a million
  ulp: 4                        # off by no more than 4 float steps
  per_field:                    # a different limit for one output or member
    return.b: { abs: 1.0e-5 }
    curve[2]: { abs: 1.0e-4 }
  per_channel:                  # images only: a different limit for one channel
    B: { abs: 1.0e-5 }
```

- You can use any of the limits, alone or together. **An answer passes if it
  meets any one of them.**
- A test keeps the limits from `defaults` unless it sets the same one itself. To
  switch one off, set it to zero: `{ abs: 0.0, ulp: 2 }`.
- With no limits at all, the answer has to match exactly.
- Whole numbers, `true`/`false` and text always have to match exactly.

[`TOLERANCE.md`](./TOLERANCE.md) explains how to choose a limit.

## File and folder names

Every file or folder name in a test file starts from the folder that the test
file is in. It does not matter which folder you run `ctltest` from. A name that
starts with `/` is used as it is.

## Not supported yet

- Leaving out some members of a struct.
- Functions with a struct output, in `mode: sweep` or `mode: image`.
- A default value for `ulp_precision`, or any value other than `float`.
