// Meadow: tall grass bending in gusts of wind, with seeds carried along. By
// day on a light theme, in moonlight on a dark one.

// How far the wind bends things at x (card units): gusts rolling across.
float wind(float x) {
    float gust = noise(vec2(x * 0.9 - time * 0.55, 3.0)) * noise(vec2(x * 0.35 - time * 0.3, 8.0));
    return 0.1 + gust * 1.6 + 0.07 * sin(time * 1.9 - x * 5.0);
}

void main() {
    vec2 p = pixel();
    float unit = min(w, h);
    vec2 q = vec2(p.x / unit, (h - p.y) / unit);
    float H = h / unit;
    float sat = max(color.r, max(color.g, color.b)) - min(color.r, min(color.g, color.b));
    float own = smoothstep(0.08, 0.4, sat);

    float n = q.y / H;
    vec3 day = mix(vec3(0.97, 0.96, 0.86), vec3(0.74, 0.88, 0.95), smoothstep(0.25, 1.0, n));
    vec3 night = mix(vec3(0.13, 0.24, 0.28), vec3(0.035, 0.07, 0.13), smoothstep(0.2, 1.0, n));
    vec3 c = mix(night, day, onLight);
    c = mix(c, mix(color.rgb, c, 0.5), own * 0.22);
    // Thin streaks of cloud, drawn out by the wind.
    float streak = fbm(vec2(q.x * 1.3 - time * 0.04, q.y * 6.0));
    c = mix(c, mix(vec3(0.26, 0.36, 0.44), vec3(1.0), onLight), smoothstep(0.5, 0.85, streak) * 0.4 * smoothstep(0.3, 0.7, n));

    vec3 tip = mix(mix(vec3(0.34, 0.58, 0.45), vec3(0.64, 0.78, 0.36), onLight), color.rgb, own * 0.4);
    vec3 root = mix(mix(vec3(0.02, 0.08, 0.08), vec3(0.28, 0.50, 0.24), onLight), color.rgb * mix(0.2, 0.6, onLight), own * 0.35);

    float scale = min(H, 1.0);
    // Back to front; each blade is found by undoing the bend at its height.
    for (int L = 0; L < 5; L++) {
        float f = float(L) / 4.0;
        float tall = mix(0.40, 0.24, f) * scale;
        float gap = mix(0.016, 0.034, f);
        float rise = clamp(q.y / tall, 0.0, 1.0);
        float bend = wind(q.x + f * 0.7) * rise * rise * tall * 0.55;
        float gx = (q.x - bend) / gap + f * 31.0;
        vec3 shade = mix(root, tip, rise) * mix(mix(0.6, 1.0, onLight), 1.0, 1.0 - f * 0.35);
        shade = mix(shade, c, (1.0 - f) * 0.35);          // haze at the back
        for (int k = -1; k <= 1; k++) {
            float id = floor(gx) + float(k);
            float r = hash11(id + f * 91.0);
            float top = tall * (0.5 + 0.5 * r);
            float up = q.y / top;
            float x = gx - id - 0.5 - (hash11(id * 1.7 + f) - 0.5) * 0.9 - (r - 0.5) * up * up * 1.6;
            float half_ = 0.42 * (1.0 - up * up);
            float aa = 1.2 / (gap * unit);
            float blade = (1.0 - smoothstep(half_ - aa, half_ + aa, abs(x))) * step(up, 1.0);
            c = mix(c, shade * (0.85 + 0.3 * r), blade);
        }
    }

    // Seeds on the wind.
    for (int i = 0; i < 10; i++) {
        float f = float(i);
        float go = hash11(f + 1.0) + time * (0.035 + 0.04 * hash11(f + 6.0));
        float turn = floor(go);
        vec2 at = vec2(fract(go) * 1.2 - 0.1,
                       0.15 + 0.6 * hash11(f * 2.3 + turn) + 0.04 * sin(time * 0.9 + f * 3.0)) * vec2(w, h);
        vec2 d = (p - at) / unit;
        float s = 0.006 + 0.005 * hash11(f + 12.0);
        float fluff = exp(-dot(d, d) / (s * s)) + 0.35 * exp(-dot(d, d) / (s * s * 7.0));
        c = mix(c, mix(vec3(0.85, 0.95, 0.95), vec3(1.0), onLight), clamp(fluff, 0.0, 1.0) * 0.8);
    }
    c = mix(c, mix(c * 0.55, mix(c, vec3(1.0), 0.6), onLight), dialLens(0.95) * 0.6);
    emit(c);
}
