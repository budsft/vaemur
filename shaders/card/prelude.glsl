#version 440
// Card look (see qml/CardFx.qml): fills a timer card's rounded rectangle.
// Shared prelude: uniforms, noise, the rounded mask.
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    vec4 color;      // accent, premultiplied
    vec4 color2;     // hue-shifted accent
    vec4 base;       // the plain card's fill over the window (opaque)
    float w;         // px
    float h;         // px
    float radius;    // px
    float time;      // seconds
    float energy;    // 1 while the timer runs
    float level;     // time left, 0..1
    float onLight;   // 1 on a light theme
    float dialX;     // the dial's center and radius on the card, px
    float dialY;
    float dialR;
};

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
    for (int i = 0; i < 5; i++) { v += a * noise(p); p = p * 2.02 + vec2(3.1, 1.7); a *= 0.5; }
    return v;
}

float roundedBox(vec2 p, vec2 b, float r) {
    vec2 q = abs(p) - b + r;
    return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r;
}

vec4 over(vec4 dst, vec4 src) { return src + dst * (1.0 - src.a); }

// Pixel position (px from the top-left), and the card's coverage there.
vec2 pixel() { return qt_TexCoord0 * vec2(w, h); }
float cardMask() {
    vec2 p = pixel() - vec2(w, h) * 0.5;
    return 1.0 - smoothstep(-0.75, 0.75, roundedBox(p, vec2(w, h) * 0.5, radius));
}
// Coordinates in units of the card's shorter side (aspect kept).
vec2 uv() { return pixel() / min(w, h); }

// 1 inside the dial's circle (soft edge), 0 outside.
float dialLens(float grow) {
    return 1.0 - smoothstep(dialR * grow - 1.5, dialR * grow + 1.5, length(pixel() - vec2(dialX, dialY)));
}

// For busy dark looks: in a compact row (much wider than high), the part
// the name and subtitle sit on, 0..1.
float rowText() {
    return smoothstep(2.0, 3.5, w / h) * (1.0 - smoothstep(0.3, 0.62, qt_TexCoord0.x));
}

// Output: an opaque card color, cut to the rounded shape.
void emit(vec3 c) { fragColor = vec4(c, 1.0) * cardMask() * qt_Opacity; }
