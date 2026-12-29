# Example tests

Small tests that you can run, copy and change. They all test the short functions
in [`example.ctl`](./example.ctl).

New to `ctltest`? Read [`../docs/QUICKSTART.md`](../docs/QUICKSTART.md) first.

## Which one do I need?

Every test compares what a function gives with the right answer. The main choice
is how you tell `ctltest` what the right answer is.

| I want to... | Look at |
|---|---|
| Check one answer that I know | [`inline.yaml`](./inline.yaml) |
| Try one function with several sets of values | [`table.yaml`](./table.yaml) |
| Use a long list of values from a spreadsheet or a script | [`csv.yaml`](./csv.yaml) |
| Compare a whole image with a reference image | [`exr.yaml`](./exr.yaml) |
| Find out if any of a large set of numbers changes | [`snapshot.yaml`](./snapshot.yaml) |
| Use a loop, check a rule, or look at a value partway through | [`tests_in_ctl.yaml`](./tests_in_ctl.yaml) and [`test_example.ctl`](./test_example.ctl) |

If you are not sure, start with `inline`, then move to a `table` when you want
more values. Most tests need nothing else.

Each file starts by saying when to use it, and when to use another one.

## What each one is for

**`inline`** is for an answer you can type. *A value of 2.5, limited to the range
0 to 1, gives 1.*

**`table`** is for trying many values. *Check a value that is too low, one in
range, and one that is too high.* Each row is its own test, so you can see which
one is wrong.

**`csv`** is for long lists. *I worked out 1000 points of this curve in Python.
Does the CTL give the same ones?*

**`exr`** is for images. *Does my output transform still match the reference
image?*

**`snapshot`** is for finding changes. *I am tidying up this code. Do any of its
1024 numbers change?* It can not tell you that the numbers were right to begin
with, so check them before you save them.

**Tests written in CTL** are for rules. *A brighter input never gives a darker
output.*

## Run them

From this folder:

```
ctltest inline.yaml           # one file
ctltest .                     # all of them
```

If you built CTL yourself and did not install it, `ctltest` is at
`build/moduletest/cli/ctltest`.

## Before you share a test

1. **Did the right answer come from somewhere other than the function you are
   testing?** If you copied it from the function's own output, the test can not
   tell you that the answer was wrong all along.
2. **Does every output have an answer?** If you do not want to check one, name it
   in `ignore_outputs`.
3. **Does the test fail when it should?** Change the expected answer, run it, and
   check that it fails. Then change it back.
4. **Is the limit in `tolerance` sensible?** One that is too large hides
   mistakes. See [`../docs/TOLERANCE.md`](../docs/TOLERANCE.md).

## The files

```
example.ctl            the functions being tested
csv/                   inputs and expected answers for csv.yaml
images/                the input and reference images for exr.yaml
snapshots/             the saved answers for snapshot.yaml
```

The expected answers in `csv/` and `images/` were worked out in Python, not
copied from the CTL.

For everything you can write in a test file, see
[`../docs/YAML_SCHEMA.md`](../docs/YAML_SCHEMA.md).
