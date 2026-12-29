# Tests written in CTL

Most tests list some inputs and the right answers in a YAML file. Sometimes that
is not enough. You can write a test in CTL when you want to:

- use a loop
- check a rule and not exact numbers, such as "it never goes down"
- look at a value partway through a calculation

If you can write down the inputs and the answers, an `inline` test is shorter, and its
messages say more. See
[Giving the expected answer](./YAML_SCHEMA.md#giving-the-expected-answer).

There is a complete example in [`test_example.ctl`](../examples/test_example.ctl)
and [`tests_in_ctl.yaml`](../examples/tests_in_ctl.yaml).

## Write one

You need two files. The first is a CTL file with the tests in it:

```ctl
// test_mymodule.ctl
ctlversion 1;

import "testkit";          // comes with ctltest
import "mymodule";         // the code to test

namespace test_mymodule
{

// Doubling k should double the answer.
void
test_scale_doubles()
{
    for (int i = 0; i <= 10; i = i + 1)
    {
        float k = i;
        testkit::expect_near_f(mymodule::scale(1.5, 2.0 * k),
                               2.0 * mymodule::scale(1.5, k), 1e-6);
    }
}

} // namespace test_mymodule
```

Each test is a function that takes no inputs and returns `void`.

The second is a YAML file that lists which functions to run:

```yaml
# ctl_tests.yaml
version: 1
suite: tests_in_ctl

modules:
  - test_mymodule

module_paths:
  - .

tests:
  - id: scale_doubles
    mode: ctl_native        # the test is written in CTL
    function: test_mymodule::test_scale_doubles
```

There is no `inputs` or `oracle`, because the CTL code does the checking.

**Add an entry here for every new test.** `ctltest` runs only the functions you
list. It does not look for others.

Starting the names with `test_` is a good habit, but you do not have to.

## The functions you can call

### `testkit::expect_near_f(got, expected, limit)`

Checks that two numbers are close. It passes if they differ by no more than
`limit`.

```ctl
testkit::expect_near_f(mymodule::scale(1.5, 2.0), 3.0, 1e-6);
```

### `testkit::expect_true(condition)`

Checks that something is true.

```ctl
testkit::expect_true(current >= previous);
```

These are the only two for now. To compare three numbers, call `expect_near_f`
three times. The `tolerance` in the YAML file is not used here, so give each
check its own limit.

## If it fails

```
[FAIL] encode_then_decode
    at assertion[1]: expected 0.05, got 0.0641784 [abs=1.418e-02 rel=0.000e+00 ulp=0] (tol: test.ctl_native.testkit)
```

`assertion[1]` is the second check that ran, counting from 0. In a loop, that is
the second time around. The `rel` and `ulp` numbers are not worked out for these
tests, so they are always 0.

- All the checks run, even after one fails.
- A test that does not call either function fails, because it checked nothing.
- If the CTL code stops with an error, such as reading past the end of an array,
  the test fails and shows the error.

## Good to know

- To share code between tests, put it in a function of its own. You can call the
  `testkit` functions from there too.
- The code runs one value at a time. To check that a function works on many
  values at once, as it does on an image, use `mode: sweep` or `mode: image`.
