// Night sky: a deep sky with a nebula in the accent's hues and stars that
// twinkle while the timer runs, with now and then a shooting star.
void main() {
    vec2 p = pixel();
    vec2 n = p / vec2(w, h);
    vec3 top = mix(vec3(0.02, 0.03, 0.09), color.rgb * 0.18, 0.3);
    vec3 bottom = mix(vec3(0.07, 0.04, 0.15), color2.rgb * 0.35, 0.45);
    vec3 c = mix(top, bottom, n.y);

    vec2 u = uv();
    float neb = fbm(u * 1.8 + vec2(time * 0.015, 0.0));
    float cloud = smoothstep(0.42, 0.85, neb) * (0.55 + 0.45 * fbm(u * 5.0 - time * 0.02));
    c += mix(color.rgb, color2.rgb, neb) * cloud * 0.4;

    for (int L = 0; L < 2; L++) {
        float cs = L == 0 ? 10.0 : 22.0;
        vec2 g = p / cs;
        vec2 id = floor(g);
        vec2 r = hash22(id + float(L) * 17.0);
        if (r.x > (L == 0 ? 0.7 : 0.55)) {
            vec2 sp = 0.2 + 0.6 * hash22(id * 1.3 + 7.0);
            float d = length((fract(g) - sp) * cs);
            float tw = 0.55 + 0.45 * sin(time * (1.0 + 3.0 * r.y) + r.x * TAU);
            float size = L == 0 ? 0.6 : 1.05;
            c += vec3(0.95, 0.95, 1.0) * exp(-d * d / (size * size)) * tw * (L == 0 ? 0.7 : 1.0);
            if (L == 1) c += vec3(0.8, 0.85, 1.0) * exp(-d / 3.0) * 0.07 * tw;
        }
    }

    // A shooting star every ~9 s, while running.
    float cycle = floor(time / 9.0);
    float ph = fract(time / 9.0) * 9.0;
    if (energy > 0.5 && ph < 0.6) {
        vec2 start = vec2(0.15 + 0.5 * hash11(cycle), 0.08 + 0.25 * hash11(cycle + 3.0)) * vec2(w, h);
        vec2 dir = normalize(vec2(1.0, 0.45));
        vec2 headPos = start + dir * ph * w * 1.2;
        vec2 rel = p - headPos;
        float along = dot(rel, -dir);
        float across = abs(dot(rel, vec2(-dir.y, dir.x)));
        float trail = step(0.0, along) * exp(-along / (w * 0.12)) * exp(-across * across / 0.8);
        c += vec3(1.0) * trail * (1.0 - ph / 0.6);
    }
    c = mix(c, c * 0.6, dialLens(0.95) * 0.6);
    emit(c);
}
