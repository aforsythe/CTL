# How close is close enough

Computers round decimal numbers, so an answer is rarely exact. `tolerance` says
how far off an answer may be and still pass.

```yaml
tolerance:
  abs: 1.0e-6
```

If you are not sure what to use, start with `abs: 1.0e-6`. Allow more only if a
test fails and you understand why.

## The three limits

| Write | It means | Good for |
|-------|----------|----------|
| `abs: 1.0e-6` | Off by no more than 0.000001 | Most tests, where values are around 0 to 1 |
| `rel: 1.0e-6` | Off by no more than one part in a million of the expected answer | Large numbers, such as 1000 nits |
| `ulp: 4` | Off by no more than 4 float steps | Answers that should be almost exact |

A float step (its full name is "unit in the last place") is the gap between one
number and the next one that a float can store. The gap grows with the number.
Just above 1.0 it is about 0.00000012.

## Any one limit is enough

An answer passes if it meets **any one** of the limits you set. Adding a limit
can only make a test easier to pass, never harder.

```yaml
tolerance:
  abs: 1.0e-6
  rel: 1.0e-6
```

This pair is useful when a function gives both small and large answers. `abs`
takes care of answers near zero, and `rel` takes care of large ones.

## Limits from `defaults`

A test keeps the limits from `defaults` unless it sets the same one itself:

```yaml
defaults:
  tolerance:
    abs: 1.0e-6
    rel: 1.0e-6

tests:
  - id: less_exact
    tolerance:
      abs: 1.0e-3          # used in place of 1.0e-6
                           # rel is still 1.0e-6
```

So if you write only `ulp: 2`, the test still has `abs: 1.0e-6` from `defaults`,
and passes if it meets either one. To use `ulp` alone, switch the others off by
setting them to zero:

```yaml
    tolerance: { abs: 0.0, rel: 0.0, ulp: 2 }
```

## A different limit for one value

`per_field` gives one output, struct member or array place its own limit:

```yaml
tolerance:
  abs: 1.0e-6
  per_field:
    return.L: { abs: 0.5 }          # a member of the struct it returns
    curve[2]: { abs: 1.0e-4 }       # the third number in an array
    q[0].x:   { abs: 1.0e-4 }       # a member of a struct in an array
```

Counting starts at 0. The same rules apply: a limit you do not mention stays as
it was.

- In a `table`, it applies to every row.
- With CSV files, it applies to that output in every row. Write `return`, not
  `row[3].return`.
- If the name does not match any output, the test fails and says
  `per_field key does not resolve`.

For images, use `per_channel` with the channel's name:

```yaml
tolerance:
  abs: 1.0e-6
  per_channel:
    B: { abs: 1.0e-5 }
```

## What has to match exactly

- Whole numbers, `true`/`false` and text. A `per_field` limit on one of these is
  an error, and `tolerance` does not affect them.
- Everything, if no limit is set at all.

## Half precision

A `half` has far fewer digits than a `float`. Before comparing, `ctltest` rounds
your expected answer to the nearest half, because that is the best the function
can do. You can write `0.1` and it will match a half that holds 0.1 as closely
as a half can.

Use `abs` for half values, and allow more than you would for a float.
`abs: 5.0e-4` is a good start for values from 0 to 1.

`ulp` is not useful here, because it counts float steps. One step between two
halves is thousands of float steps.

In the results, a half is shown with its stored bits, such as
`0.0999756 (half 0x2e66)`.

## Images

- To use `ulp` in an image test, add `ulp_precision: float` under `image`.
- `max_failing_pixels` lets a few values be wrong. It counts values, not whole
  pixels: one that is wrong in red, green and blue counts as 3. Use 0 or more.
  The default is 0.

## Choosing a limit

1. Start small, with `abs: 1.0e-6` for a float.
2. If the test fails, read the numbers in brackets. They show how far off the
   answer is, measured all three ways:
   ```
   at return: expected 0.45866, got 0.458656 [abs=3.540e-06 rel=7.718e-06 ulp=119]
   ```
3. Work out why. In this one, the expected answer was typed with too few digits,
   and writing `0.45865645` fixes it. `pow`, `exp` and `log` can also give
   slightly different answers on Mac, Linux and Windows, usually by a few float
   steps. An error much larger than that is more likely to be a mistake.
4. Set the limit a little above what you saw, not far above. A limit that is too
   large hides mistakes.

## Which limit was used

The end of each message says where the limit came from:

| Text | Where the limit came from |
|------|---------------------------|
| `test.tolerance` | The test, or `defaults` |
| `test.tolerance.per_field[return.b]` | The `per_field` line for `return.b` |
| `image.per_channel` | The `per_channel` line for that channel |
