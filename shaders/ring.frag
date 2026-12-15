#version 440
// Progress ring: a track plus a clockwise arc from 12 o'clock, its ends
// flat, slightly rounded or round, analytically anti-aliased. One quad, no
// tessellation.
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    vec4 color;       // premultiplied
    vec4 trackColor;  // premultiplied
    float progress;   // 0..1 of the circle filled
    float thickness;  // px
    float size;       // px (item is square)
    float glow;       // 0..1 soft halo around the arc head
    float capRound;   // ends: 0 flat, 1 round (half the thickness), between
                      // for rounded corners
    float capFade;    // 1: the arc fades out toward both ends
    float tube;       // 1: lit like a neon tube, hot along its middle
    float onLight;    // 1 on a light background
};

const float TAU = 6.28318530718;

void main() {
    vec2 p = (qt_TexCoord0 - 0.5) * size;
    float r = length(p);
    float R = size * 0.5 - thickness * 0.5 - 1.0;
    float half_t = thickness * 0.5;
    float band = abs(r - R) - half_t;

    vec4 col = trackColor * (1.0 - smoothstep(-0.75, 0.75, band));

    float pr = clamp(progress, 0.0, 1.0);
    if (pr > 0.0005) {
        float a = atan(p.x, -p.y) / TAU;
        if (a < 0.0) a += 1.0;
        float ea = pr * TAU;
        vec2 e = vec2(sin(ea), -cos(ea)) * R;
        float d = band;
        float fade = 1.0;
        if (pr < 0.9995) {
            // Distance to the nearer end's radial line, each line taken
            // only on its own side of the dial: the start at 12 o'clock,
            // the head along its direction.
            const float FAR = 1e5;
            float ds = p.y < 0.0 ? abs(p.x) : FAR;
            float dh = dot(p, e) > 0.0 ? abs(dot(p, vec2(cos(ea), sin(ea)))) : FAR;
            float rc = clamp(capRound, 0.0, 1.0) * half_t;
            // Signed distance past the ends (negative within the arc). Each
            // end reaches out by its corner radius, so a round end sits
            // where the old round cap did, centered on the end.
            float along = (a <= pr ? -min(ds, dh) : min(ds, dh)) - rc;
            // The band cut by the ends, its corners rounded by rc.
            vec2 q = vec2(band, along) + rc;
            d = min(max(q.x, q.y), 0.0) + length(max(q, 0.0)) - rc;
            // Fading ends dissolve over two and a half ring widths.
            if (capFade > 0.0)
                fade = smoothstep(0.0, thickness * 2.5, min(ds, dh) * (a <= pr ? 1.0 : -1.0));
        }
        float arc = (1.0 - smoothstep(-0.75, 0.75, d)) * fade;
        vec4 lit = color;
        if (tube > 0.0) {
            float u = band / half_t + 1.0; // 0 on the center line, 1 at the edge
            float core = exp(-u * u * 3.2) * tube;
            // A colorless tube on a light card would look hollow.
            float sat = max(color.r, max(color.g, color.b)) - min(color.r, min(color.g, color.b));
            core *= mix(1.0, smoothstep(0.0, 0.3, sat), onLight);
            lit.rgb = mix(lit.rgb, mix(vec3(1.0), color.rgb, 0.12), core * mix(0.85, 0.6, onLight));
            lit.rgb *= 1.0 - 0.12 * tube * smoothstep(0.55, 1.0, u);
        }
        col = col * (1.0 - arc) + lit * arc;
        if (glow > 0.0) {
            // On the arc's end; a flat end would cut through a halo
            // centered on the head, leaving half of it on the track.
            float ha = ea - (1.0 - clamp(capRound, 0.0, 1.0)) * half_t / R;
            float h = length(p - vec2(sin(ha), -cos(ha)) * R);
            float halo = exp(-h * h / (thickness * thickness * 2.5)) * glow * 0.55
                       * (1.0 - smoothstep(0.9, 0.99, pr));
            col += color * halo * (1.0 - col.a);
        }
    }
    fragColor = col * qt_Opacity;
}
