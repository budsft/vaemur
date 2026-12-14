// Stardust: the arc is a stream of twinkling stars drifting toward the head.
float star(vec2 d, float s) {
    float r = length(d);
    float core = exp(-r * r / (s * s));
    float spikes = exp(-abs(d.x) * 3.0 / s) * exp(-abs(d.y) / (s * 3.0))
                 + exp(-abs(d.y) * 3.0 / s) * exp(-abs(d.x) / (s * 3.0));
    return core + spikes * 0.35;
}

void main() {
    Ring g = ring();
    vec4 col = track(g);
    if (g.pr <= 0.0005 || abs(g.u) > 3.0) { fragColor = col * qt_Opacity; return; }

    // A faint river under the stars, brighter toward the head.
    vec4 river = color * (0.25 + 0.45 * g.along);
    col = over(col, baseArc(g, river));

    float light = 0.0;
    for (int layer = 0; layer < 2; layer++) {
        float fl = float(layer);
        float N = 42.0 + fl * 30.0;
        float drift = time * (0.012 + fl * 0.008);
        float x = (g.a - drift) * N;
        float id0 = floor(x);
        for (int k = -1; k <= 1; k++) {
            float id = mod(id0 + float(k), N);
            float h = hash11(id * 1.7 + fl * 13.0);
            float ang = ((id + 0.2 + 0.6 * hash11(id + 4.1 + fl)) / N + drift) * TAU;
            float rad = g.R + (h - 0.5) * thickness * (2.6 - fl);
            vec2 sp = vec2(sin(ang), -cos(ang)) * rad;
            float a = fract(ang / TAU);
            if (g.pr < 0.9995 && a > g.pr) continue;
            float tw = 0.5 + 0.5 * sin(time * (1.5 + 3.0 * h) + h * TAU);
            float size = (0.9 + 1.4 * hash11(id * 3.3 + fl)) * (1.0 - 0.35 * fl);
            light += star(g.p - sp, size) * mix(0.35, 1.0, tw);
        }
    }
    light *= endFade(g);
    vec3 c = mix(mix(color2.rgb, vec3(1.0), 0.55), mix(color.rgb, color2.rgb, 0.5) * 0.8, onLight);
    col = over(col, glowc(c, light * mix(0.5, 1.0, energy) * glowGain()));
    col = over(col, glowc(hotc(color.rgb), exp(-length(g.p - g.head) / thickness) * 0.6));
    fragColor = col * qt_Opacity;
}
