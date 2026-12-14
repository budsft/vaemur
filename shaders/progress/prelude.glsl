#version 440
// Animated progress style (see qml/ProgressFx.qml). The item is the dial
// grown by `pad` on every side, so effects can reach past the ring. Shared
// prelude: uniforms, tileable noise, ring geometry.
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    vec4 color;       // accent, premultiplied
    vec4 color2;      // hue-shifted accent, premultiplied
    vec4 trackColor;  // premultiplied
    float progress;   // 0..1 of the circle filled
    float thickness;  // effect size, px: a ring width at Thick
    float band;       // the ring's own width, px (thinner when set so)
    float size;       // item size, px (square)
    float pad;        // px around the dial
    float time;       // seconds
    float energy;     // 1 running, lower when paused or idle
    float onLight;    // 1 on a light background, 0 on a dark one
    float capRound;   // ends: 0 flat, 1 round, between for rounded corners
    float capFade;    // 1: the arc fades out toward both ends
};

const float TAU = 6.28318530718;

float hash11(float x) { return fract(sin(x * 127.1) * 43758.5453); }
float hash21(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }

// Value noise that repeats every `per` along x, so a pattern laid out by
// angle (a * per) has no seam at 12 o'clock.
float pnoise(vec2 p, float per) {
    vec2 i = floor(p);
    vec2 f = fract(p);
    vec2 u = f * f * (3.0 - 2.0 * f);
    float x0 = mod(i.x, per), x1 = mod(i.x + 1.0, per);
    float a = hash21(vec2(x0, i.y)), b = hash21(vec2(x1, i.y));
    float c = hash21(vec2(x0, i.y + 1.0)), d = hash21(vec2(x1, i.y + 1.0));
    return mix(mix(a, b, u.x), mix(c, d, u.x), u.y);
}

float pfbm(vec2 p, float per) {
    float v = 0.0, amp = 0.5;
    for (int i = 0; i < 4; i++) {
        v += amp * pnoise(p, per);
        p = p * 2.0 + vec2(0.0, 3.17);
        per *= 2.0;
        amp *= 0.5;
    }
    return v;
}

// The "hottest" tone of an effect: near-white light on a dark background;
// on a light one, white would vanish, so a deep, saturated tone instead.
vec3 hotc(vec3 c) { return mix(mix(vec3(1.0), c, 0.3), c * 0.88, onLight); }
// Glow strength reads weaker over a light background; boost it there.
float glowGain() { return mix(1.0, 1.35, onLight); }

// "Over" for premultiplied colors.
vec4 over(vec4 dst, vec4 src) { return src + dst * (1.0 - src.a); }
// A glow of color c and strength k, as premultiplied.
vec4 glowc(vec3 c, float k) { k = clamp(k, 0.0, 1.0); return vec4(c * k, k); }

struct Ring {
    vec2 p;      // px from the center
    float r;     // px from the center
    float R;     // ring radius, px
    float ht;    // half thickness, px
    float a;     // 0..1 clockwise from 12 o'clock
    float pr;    // progress, clamped
    float u;     // (r - R) / thickness: 0 on the ring's center line
    float along; // a / pr: 0 at the start, 1 at the head
    vec2 head;   // px
};

Ring ring() {
    Ring g;
    g.p = (qt_TexCoord0 - 0.5) * size;
    g.r = length(g.p);
    g.R = size * 0.5 - pad - band * 0.5 - 1.0;
    g.ht = band * 0.5;
    g.a = atan(g.p.x, -g.p.y) / TAU;
    if (g.a < 0.0) g.a += 1.0;
    g.pr = clamp(progress, 0.0, 1.0);
    g.u = (g.r - g.R) / thickness;
    g.along = g.a / max(g.pr, 1e-4);
    float ea = g.pr * TAU;
    g.head = vec2(sin(ea), -cos(ea)) * g.R;
    return g;
}

// Signed distance (px) past the nearer end of the arc, along it: negative
// within the arc. Measured to the ends' radial lines, each taken only on
// its own side of the dial (the start at 12 o'clock, the head along its
// direction). Large far from both ends and for a full ring.
float endAlong(Ring g) {
    const float FAR = 1e5;
    if (g.pr >= 0.9995) return -FAR;
    float ea = g.pr * TAU;
    float ds = g.p.y < 0.0 ? abs(g.p.x) : FAR;
    float dh = dot(g.p, g.head) > 0.0 ? abs(dot(g.p, vec2(cos(ea), sin(ea)))) : FAR;
    return g.a <= g.pr ? -min(ds, dh) : min(ds, dh);
}

// Signed distance (px) to the progress arc grown to half width w. Its
// ends are flat, round or between (capRound); each reaches past its end
// line by its corner radius, so a round end is centered on the end.
float arcDist(Ring g, float w) {
    float band = abs(g.r - g.R) - w;
    if (g.pr >= 0.9995) return band;
    float rc = clamp(capRound, 0.0, 1.0) * w;
    vec2 q = vec2(band, endAlong(g) - rc) + rc;
    return min(max(q.x, q.y), 0.0) + length(max(q, 0.0)) - rc;
}

// With fading ends (capFade), 1 within the arc and 0 at its ends, over two
// and a half ring widths; otherwise 1.
float endFade(Ring g) {
    if (capFade <= 0.0 || g.pr >= 0.9995) return 1.0;
    return smoothstep(0.0, thickness * 2.5, -endAlong(g));
}

// For effects around the arc: 1 within it, fading over `soft` (a fraction
// of a turn) up to where the arc's own ends reach.
float alongMask(Ring g, float soft) {
    if (g.pr >= 0.9995) return 1.0;
    float s = max(soft * TAU * g.R, 1.0);
    float reach = clamp(capRound, 0.0, 1.0) * g.ht;
    return (1.0 - smoothstep(-s, 0.0, endAlong(g) - reach)) * endFade(g);
}

vec4 track(Ring g) {
    return trackColor * (1.0 - smoothstep(-0.75, 0.75, abs(g.r - g.R) - g.ht));
}

// The plain arc, as premultiplied coverage of color c.
vec4 baseArc(Ring g, vec4 c) {
    if (g.pr <= 0.0005) return vec4(0.0);
    return c * (1.0 - smoothstep(-0.75, 0.75, arcDist(g, g.ht))) * endFade(g);
}
