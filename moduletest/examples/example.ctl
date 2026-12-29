// The functions that the example tests call.
// Each one is short, so you can check the expected answers by hand.

namespace example
{

struct Color
{
    float r;
    float g;
    float b;
};

// Keep x between lo and hi.
float
clamp_range(float x, float lo, float hi)
{
    if (x < lo)
        return lo;
    if (x > hi)
        return hi;
    return x;
}

// Two outputs instead of a return value.
void
sort_two(float a, float b, output float smaller, output float larger)
{
    if (a < b)
    {
        smaller = a;
        larger  = b;
    }
    else
    {
        smaller = b;
        larger  = a;
    }
}

// A struct goes in and a struct comes back.
Color
scale_color(Color c, float gain)
{
    Color result;
    result.r = c.r * gain;
    result.g = c.g * gain;
    result.b = c.b * gain;
    return result;
}

// Turn 0.0 to 1.0 into 0 to 255. This has a mistake on purpose: it drops the
// fraction when it should round to the nearest whole number.
int
to_8bit(float x)
{
    int code = x * 255.0;
    return code;
}

// Linear light to a display value, and back.
float
encode(float x)
{
    return pow(x, 1.0 / 2.2);
}

float
decode(float x)
{
    return pow(x, 2.2);
}

// Make one pixel warmer: more red, less blue.
void
warm_pixel(float r, float g, float b,
           output float r_out, output float g_out, output float b_out)
{
    r_out = r * 1.25;
    g_out = g;
    b_out = b * 0.5;
}

// 33 points along the encode curve, from 0 to 1.
void
encode_curve(output float curve[33])
{
    for (int i = 0; i < 33; i = i + 1)
    {
        float position = i;
        curve[i] = encode(position / 32.0);
    }
}

} // namespace example
