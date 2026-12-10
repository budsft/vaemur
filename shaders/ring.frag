#version 440
// Progress ring: a track plus a clockwise arc from 12 o'clock with round
// caps, analytically anti-aliased. One quad, no tessellation.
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
        vec2 s = vec2(0.0, -R);
        vec2 e = vec2(sin(ea), -cos(ea)) * R;
        float caps = min(length(p - s), length(p - e)) - half_t;
        float d = (a <= pr || pr >= 0.9995) ? min(band, caps) : caps;
        float arc = 1.0 - smoothstep(-0.75, 0.75, d);
        col = col * (1.0 - arc) + color * arc;
        if (glow > 0.0) {
            float h = length(p - e);
            float halo = exp(-h * h / (thickness * thickness * 2.5)) * glow * 0.55
                       * (1.0 - smoothstep(0.9, 0.99, pr));
            col += color * halo * (1.0 - col.a);
        }
    }
    fragColor = col * qt_Opacity;
}
