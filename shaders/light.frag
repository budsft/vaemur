#version 440
// Ring light (see qml/RingLight.qml): the light a timer's ring, or shape,
// casts on the card it sits on, as a neon tube would on a glossy panel: a
// soft pool around the lit arc, a mirror image fading off below it, and the
// card's edges catching the light. It is summed over the arc itself, so it
// runs low with the time.
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    vec4 color;      // at the arc's head, premultiplied
    vec4 color2;     // at its start: the hue turned a little
    float w;         // px
    float h;         // px
    float radius;    // the card's corners, px
    float cx;        // the ring's center on the card, px
    float cy;
    float arcR;         // the ring's radius, px
    float band;      // the ring's width, px
    float progress;  // 0..1 of it lit
    float strength;  // 0..1
    float tube;      // 1: a close halo too, for a ring with none of its own
    float mirrored;  // 1: with a mirror image below
    float panel;     // 1 on a card; 0 in the open, where there are no edges
                     // to catch light and it fades out before the bounds
    float onLight;   // 1 on a light background
};

const float TAU = 6.28318530718;
const int N = 40;

float hash21(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }

float roundedBox(vec2 p, vec2 b, float r) {
    vec2 q = abs(p) - b + r;
    return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r;
}

// Distance from p (from the ring's center) to the lit arc's center line,
// and how far along the arc that is (0 start, 1 head).
vec2 arcAt(vec2 p, float pr) {
    float a = atan(p.x, -p.y) / TAU;
    if (a < 0.0) a += 1.0;
    if (a <= pr) return vec2(abs(length(p) - arcR), a / pr);
    float ea = pr * TAU;
    float ds = length(p - vec2(0.0, -arcR));
    float dh = length(p - vec2(sin(ea), -cos(ea)) * arcR);
    return ds < dh ? vec2(ds, 0.0) : vec2(dh, 1.0);
}

void main() {
    float pr = clamp(progress, 0.0, 1.0);
    vec2 px = qt_TexCoord0 * vec2(w, h);
    float edge = roundedBox(px - vec2(w, h) * 0.5, vec2(w, h) * 0.5, radius);
    float mask = 1.0 - smoothstep(-0.75, 0.75, edge);
    if (pr < 0.001 || mask <= 0.0) { fragColor = vec4(0.0); return; }
    vec2 p = px - vec2(cx, cy);

    // The pool: light from points along the arc, a little above the card.
    float z = max(arcR * 0.2, 4.0);
    vec4 sum = vec4(0.0);
    for (int i = 0; i < N; i++) {
        float s = (float(i) + 0.5) / float(N);
        float a = s * pr * TAU;
        vec2 d = p - vec2(sin(a), -cos(a)) * arcR;
        float e = z * z / (dot(d, d) + z * z);
        sum += vec4(mix(color2.rgb, color.rgb, s), 1.0) * e;
    }
    sum *= pr / float(N);
    vec3 tint = sum.rgb / max(sum.a, 1e-5);
    float k = sum.a * 2.3;

    // The close halo of the tube.
    vec2 at = arcAt(p, pr);
    float near = max(at.x - band * 0.5, 0.0);
    float halo = exp(-near / max(band * 0.9, 2.0)) * 0.5 * tube;

    // The mirror image, squashed and blurring as it leaves the ring's foot.
    float depth = p.y - arcR - band * 1.6;
    float mirror = 0.0;
    vec2 m = vec2(0.0);
    if (depth > 0.0 && mirrored > 0.5) {
        m = arcAt(vec2(p.x, arcR - depth * 1.5), pr);
        float blur = band * 0.6 + depth * 0.28;
        mirror = exp(-m.x * m.x / (blur * blur)) * 0.34 * exp(-depth / (arcR * 0.35))
               * smoothstep(0.0, arcR * 0.16, depth);
    }

    // Edges near the light catch it.
    float rim = panel * (exp(edge / 1.1) * 4.5 + exp(edge / 9.0) * 0.6) * sum.a;

    float total = k + rim;
    vec3 c = tint * total + mix(color2.rgb, color.rgb, at.y) * halo + mix(color2.rgb, color.rgb, m.y) * mirror;
    float amount = total + halo + mirror;
    vec3 hue = c / max(amount, 1e-5);
    amount *= strength;
    if (panel < 0.5) {
        vec2 b = min(px, vec2(w, h) - px);
        amount *= smoothstep(0.0, arcR * 0.45, min(b.x, b.y));
    }
    // A colorless light on a light card would read as soot.
    float sat = max(color.r, max(color.g, color.b)) - min(color.r, min(color.g, color.b));
    amount *= mix(1.0, mix(0.4, 1.0, smoothstep(0.05, 0.3, sat)), onLight);
    amount = 1.0 - exp(-amount);                       // never clips
    amount += (hash21(px) - 0.5) / 160.0 * step(0.002, amount); // no banding
    amount = max(amount, 0.0);
    // Light adds up on a dark card; on a light one it can only tint.
    fragColor = vec4(hue * amount, amount * mix(0.25, 1.0, onLight)) * mask * qt_Opacity;
}
