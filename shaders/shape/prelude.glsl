#version 440
// Progress shape (see qml/ShapeFx.qml): a picture of the time left, drawn
// in a square. Shared prelude: uniforms, noise, shape helpers.
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    vec4 color;      // accent, premultiplied
    vec4 color2;     // hue-shifted accent
    vec4 ink;        // the theme's text color, opaque
    float size;      // px (square)
    float level;     // time left, 0..1
    float time;      // seconds; holds still while paused
    float energy;    // 1 while running
    float onLight;   // 1 on a light background
    float done;      // 1 once finished
    float guided;    // 1 when `level` follows a breathing routine (Breath)
};

const float PI = 3.14159265359;
const float TAU = 6.28318530718;

float hash11(float x) { return fract(sin(x * 127.1) * 43758.5453); }
float hash21(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
vec2 hash22(vec2 p) {
    return fract(sin(vec2(dot(p, vec2(127.1, 311.7)), dot(p, vec2(269.5, 183.3)))) * 43758.5453);
}
float noise(vec2 p) {
    vec2 i = floor(p), f = fract(p);
    vec2 u = f * f * (3.0 - 2.0 * f);
    return mix(mix(hash21(i), hash21(i + vec2(1, 0)), u.x),
               mix(hash21(i + vec2(0, 1)), hash21(i + vec2(1, 1)), u.x), u.y);
}
float fbm(vec2 p) {
    float v = 0.0, a = 0.5;
    for (int i = 0; i < 4; i++) { v += a * noise(p); p = p * 2.03 + vec2(3.1, 1.7); a *= 0.5; }
    return v;
}

float roundedBox(vec2 p, vec2 b, float r) {
    vec2 q = abs(p) - b + r;
    return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r;
}
float capsule(vec2 p, vec2 a, vec2 b, float r) {
    vec2 pa = p - a, ba = b - a;
    float h = clamp(dot(pa, ba) / dot(ba, ba), 0.0, 1.0);
    return length(pa - ba * h) - r;
}
float smin(float a, float b, float k) {
    float h = clamp(0.5 + 0.5 * (b - a) / k, 0.0, 1.0);
    return mix(b, a, h) - k * h * (1.0 - h);
}

vec4 over(vec4 dst, vec4 src) { return src + dst * (1.0 - src.a); }
vec4 glowc(vec3 c, float k) { k = clamp(k, 0.0, 1.0); return vec4(c * k, k); }

// Coordinates: -1..1 across the square, y pointing down.
vec2 P() { return (qt_TexCoord0 - 0.5) * 2.0; }
// About one pixel in those units, for anti-aliasing.
float px() { return 2.0 / size; }
// Coverage of a shape whose signed distance is d.
float fill(float d) { float a = px(); return 1.0 - smoothstep(-a, a, d); }
// Glows fade out in a circle well inside the square, so they never show its
// edges.
float roundFade() { return 1.0 - smoothstep(0.8, 0.99, length(P())); }
// And everything fades just inside the square, as a last guard.
float boxFade() {
    vec2 p = abs(P());
    return 1.0 - smoothstep(0.93, 1.0, max(p.x, p.y));
}
// A paint of color c where coverage is k.
vec4 paint(vec3 c, float k) { return vec4(c, 1.0) * clamp(k, 0.0, 1.0); }
