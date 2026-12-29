# Your first test

This page takes you from nothing to a working test in about five minutes. You
need to know a little CTL. You do not need to have used a testing tool before.

A test calls one of your CTL functions with values you pick, then checks that
the answer is the one you expect. You write it once, in a small text file, and
run it whenever you change your code.

## 1. Make two files

```
my_project/
  mymodule.ctl
  tests/
    mymodule_test.yaml
```

`mymodule.ctl` is the code to test:

```ctl
namespace mymodule
{

float
scale(float x, float k)
{
    return x * k;
}

} // namespace mymodule
```

`tests/mymodule_test.yaml` is the test:

```yaml
version: 1
suite: mymodule

modules:
  - mymodule              # loads mymodule.ctl

module_paths:
  - ..                    # the folder it is in, starting from this file

defaults:
  tolerance:
    abs: 1.0e-6           # how far off an answer may be and still pass

tests:
  - id: scale_by_two
    function: mymodule::scale
    inputs: { x: 1.5, k: 2.0 }
    oracle: { inline: { return: 3.0 } }
```

The last four lines say: call `scale` with `x = 1.5` and `k = 2.0`, and expect to
get back `3.0`.

`oracle` is ctltest's word for "where the right answer comes from", and `inline`
means that it is written right there. `return` is the value the function
returns.

Indentation matters in these files. Use spaces, not tabs, and line everything up
as shown.

## 2. Run it

```
ctltest tests/mymodule_test.yaml
```

You should see:

```
ctltest: mymodule -- 1 case
  [PASS] scale_by_two  (255 us)

summary: 1/1 passed
```

If you built CTL yourself and did not install it, `ctltest` is at
`build/moduletest/cli/ctltest`.

## 3. Make it fail

Change `return: 3.0` to `return: 3.1` and run it again:

```
ctltest: mymodule -- 1 case
  [FAIL] scale_by_two  (248 us)
      at return: expected 3.1, got 3 [abs=1.000e-01 rel=3.226e-02 ulp=419430] (tol: test.tolerance)

summary: 0/1 passed, 1 failed
```

This tells you which value was wrong, what the test expected, and what the
function gave. `abs=1.000e-01` is the size of the error, 0.1.

Change it back to `3.0`.

## 4. Try more values

To try the same function with several sets of values, use a table. Each row lists
the inputs, then the expected answer:

```yaml
  - id: scale
    function: mymodule::scale
    table:
      inputs:  [x, k]
      outputs: [return]
      rows:
        - [1.5,  2.0, 3.0]
        - [1.5,  0.0, 0.0]
        - [-1.0, 4.0, -4.0]
```

Each row is its own test, and the results show its inputs:

```
  [PASS] scale[0] -- x: 1.5, k: 2  (280 us)
  [PASS] scale[1] -- x: 1.5, k: 0  (141 us)
  [PASS] scale[2] -- x: -1, k: 4  (118 us)
```

## Where to go next

| I want to... | Read |
|---|---|
| See the other ways to give the right answer, and when to use each one | [Giving the expected answer](./YAML_SCHEMA.md#giving-the-expected-answer) |
| Copy a working example | [`examples/`](../examples/) |
| Choose how close is close enough | [`TOLERANCE.md`](./TOLERANCE.md) |
| Write a test in CTL, with a loop | [`TESTKIT_API.md`](./TESTKIT_API.md) |
| Run some of the tests, or save the results to a file | [`CLI.md`](./CLI.md) |
| Look up everything you can write in a test file | [`YAML_SCHEMA.md`](./YAML_SCHEMA.md) |

## Adding a test to CTL itself

If your test belongs to the CTL project, add its name to
`moduletest/tests/manifest.txt`. It then runs with the rest of CTL's tests:

```
cmake -S . -B build
cmake --build build
ctest --test-dir build -L ctltest
```
