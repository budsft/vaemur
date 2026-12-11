// Moon: a cratered moon wanes from full to new as the time runs out, with
// a soft glow and a faint earthshine on its dark side.
float craters(vec2 q) {
    float v = 0.0;
    for (int L = 0; L < 2; L++) {
        float s = L == 0 ? 3.0 : 6.5;
        vec2 g = q * s + float(L) * 4.3;
        vec2 id = floor(g);
        for (int i = -1; i <= 1; i++)
        for (int j = -1; j <= 1; j++) {
            vec2 cell = id + vec2(i, j);
            vec2 r = hash22(cell + float(L) * 9.0);
            if (r.x < 0.45) continue;
            vec2 c = cell + 0.2 + 0.6 * hash22(cell * 1.7);
            float rad = 0.18 + 0.22 * r.y;
            float d = length(g - c) / rad;
            v += (smoothstep(1.0, 0.7, d) * -0.18 + smoothstep(0.75, 1.0, d) * smoothstep(1.15, 1.0, d) * 0.12)
                 * (L == 0 ? 1.0 : 0.6);
        }
    }
    return v;
}

void main() {
    vec2 p = P();
    float r = 0.8;
    float d = length(p);
    vec4 col = vec4(0.0);
    float lv = clamp(level, 0.0, 1.0);

    // Glow, stronger the more of the moon is lit, breathing while running.
    float breathe = 0.85 + 0.15 * sin(time * 1.3) * energy;
    vec3 glowCol = mix(color.rgb, vec3(1.0), 0.55);
    col = over(col, glowc(glowCol, exp(-max(d - r, 0.0) * 7.0) * 0.35 * lv * breathe * step(r, d) * roundFade()));

    if (d < r + px()) {
        vec2 q = p / r;
        float z = sqrt(max(0.0, 1.0 - dot(q, q)));
        vec3 n = vec3(q, z);
        float maria = fbm(q * 2.2 + 3.0);
        vec3 albedo = mix(vec3(0.86, 0.86, 0.9), mix(color.rgb, vec3(1.0), 0.65), 0.3);
        // Darker seas, and crater floors and rims.
        albedo *= 1.12 - 0.3 * smoothstep(0.35, 0.75, maria) + craters(q);

        // Full at the start, new at the end: the light swings behind it.
        float phi = (1.0 - lv) * PI;
        vec3 L = vec3(sin(phi), -0.15 * sin(phi), cos(phi));
        float lit = smoothstep(-0.04, 0.08, dot(n, L));
        // Earthshine: a dim moon on a dark theme, a soft grey one on a light theme.
        vec3 darkSide = mix(mix(albedo * 0.14, ink.rgb * 0.1 + vec3(0.06, 0.07, 0.1), 0.4),
                            albedo * 0.55, onLight);
        vec3 c = mix(darkSide, albedo * (0.6 + 0.4 * z), lit);
        col = over(col, paint(c, fill(d - r)));
    }
    fragColor = col * qt_Opacity * boxFade();
}
