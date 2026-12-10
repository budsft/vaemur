#version 440
// A conic shimmer that sweeps around the ring band.
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    vec4 colorA;     // premultiplied
    vec4 colorB;     // premultiplied
    float angle;     // sweep head, 0..1 turns
    float intensity; // 0..1
    float thickness; // px, band width
    float size;      // px
};

const float TAU = 6.28318530718;

void main() {
    vec2 p = (qt_TexCoord0 - 0.5) * size;
    float r = length(p);
    float R = size * 0.5 - thickness * 0.5 - 1.0;
    // A soft band, wider than the ring so the light spills a little.
    float band = exp(-pow((r - R) / (thickness * 1.1), 2.0));
    float a = atan(p.x, -p.y) / TAU;
    if (a < 0.0) a += 1.0;
    float behind = fract(angle - a);           // 0 at the head, growing behind it
    float tail = exp(-behind * 3.2);
    float shimmer = 0.75 + 0.25 * sin(a * TAU * 6.0 + angle * TAU * 3.0);
    vec4 c = mix(colorB, colorA, tail);
    fragColor = c * band * tail * shimmer * intensity * qt_Opacity;
}
