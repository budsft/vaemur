// Potion: a round flask of glowing liquid whose level falls with the time
// left; its surface sloshes and bubbles rise while running.
void main() {
    vec2 p = P();
    vec4 col = vec4(0.0);
    float lv = clamp(level, 0.0, 1.0);

    vec2 bc = vec2(0.0, 0.26);
    float br = 0.58;
    float bulb = length(p - bc) - br;
    float neck = roundedBox(p - vec2(0.0, -0.46), vec2(0.13, 0.32), 0.02);
    float glass = smin(bulb, neck, 0.1);
    float inside = fill(glass + 0.035);

    // Liquid: full fills the bulb, empty is the bottom.
    float wave = (sin(p.x * 9.0 + time * 2.4) * 0.022 + sin(p.x * 5.0 - time * 1.6) * 0.016) * mix(0.3, 1.0, energy);
    float surface = mix(0.8, -0.26, lv) + wave * step(0.01, lv);
    float liquid = fill(surface - p.y) * inside * step(0.003, lv);
    float depth = clamp((p.y - surface) / 0.9, 0.0, 1.0);
    vec3 lc = mix(mix(color2.rgb, vec3(1.0), 0.25), color.rgb * 0.85, depth);
    col = over(col, glowc(mix(color.rgb, color2.rgb, 0.5), exp(-max(glass, 0.0) * 9.0) * 0.25 * lv * roundFade()));
    col = over(col, paint(mix(vec3(1.0), color.rgb, 0.15), inside * mix(0.08, 0.12, onLight)));
    col = over(col, paint(lc, liquid));
    col = over(col, paint(vec3(1.0), fill(abs(p.y - surface) - 0.012) * inside * 0.45 * step(0.01, lv)));

    // Bubbles.
    for (int i = 0; i < 2; i++) {
        float s = 7.0 + float(i) * 4.0;
        vec2 g = vec2(p.x, p.y + time * (0.35 + 0.2 * float(i))) * s;
        vec2 id = floor(g);
        vec2 r = hash22(id + float(i) * 13.0);
        if (r.x > 0.62) {
            vec2 f = fract(g) - 0.5 - (r - 0.5) * 0.4;
            float ring = fill(abs(length(f) - (0.08 + 0.08 * r.y)) - 0.03);
            col = over(col, paint(vec3(1.0), ring * liquid * 0.55 * smoothstep(0.0, 0.08, p.y - surface)));
        }
    }

    // Glass outline, highlight, cork.
    col = over(col, paint(ink.rgb, fill(abs(glass) - px() * 0.8) * 0.5));
    float streak = fill(abs(length(p - bc) - br * 0.78) - 0.018) * step(p.x, -0.15) * step(p.y, bc.y + 0.05) * step(bc.y - 0.5, p.y);
    col = over(col, paint(vec3(1.0), streak * 0.5));
    vec3 cork = mix(vec3(0.62, 0.44, 0.3), color.rgb, 0.15);
    col = over(col, paint(cork, fill(roundedBox(p - vec2(0.0, -0.82), vec2(0.11, 0.08), 0.03))));
    fragColor = col * qt_Opacity * boxFade();
}
