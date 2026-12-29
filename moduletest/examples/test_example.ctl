// Tests written in CTL. tests_in_ctl.yaml lists which of these to run.
//
// Each test is a function with no parameters that returns void. It calls these
// to do the checking:
//
//   testkit::expect_near_f(got, expected, limit)   the two are this close
//   testkit::expect_true(condition)                the condition holds

ctlversion 1;

import "testkit";          // comes with ctltest
import "example";

namespace test_example
{

// Encoding and then decoding should give the same value back.
void
test_encode_then_decode()
{
    for (int i = 0; i <= 20; i = i + 1)
    {
        float position = i;
        float x        = position / 20.0;
        testkit::expect_near_f(example::decode(example::encode(x)), x, 1e-5);
    }
}

// A brighter input should never give a darker output.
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

} // namespace test_example
