// Electric: crackling filaments of lightning race along the arc, with
// sparks spitting from its head.
void main() {
    Ring g = ring();
    vec4 col = track(g);
    if (g.pr <= 0.0005 || abs(g.u) > 4.0) { fragColor = col * qt_Opacity; return; }

    col = over(col, baseArc(g, color * 0.55));

    // The pattern jumps ~14 times a second: lightning, not smoke.
    float tick = floor(time * 14.0);
    float flicker = mix(0.7, 1.0, hash11(tick)) ;
    float mask = alongMask(g, 0.012);

    float core = 0.0, halo = 0.0;
    for (int k = 0; k < 3; k++) {
        float fk = float(k);
        float per = 22.0 + fk * 10.0;
        float n = pfbm(vec2(g.a * per - time * (1.3 + fk * 0.7), fk * 9.1 + tick * 0.61), per) - 0.5;
        float off = n * thickness * (2.4 + fk * 0.9) * energy;
        float d = abs(g.r - (g.R + off));
        float w = 0.55 + 0.2 * fk;
        core += exp(-d * d / (w * w)) * (1.0 - 0.25 * fk);
        halo += exp(-d / (thickness * 0.75)) * 0.45;
    }

    // Sparks: a few hot points flung from the head, new ones each step.
    float sparks = 0.0;
    for (int j = 0; j < 6; j++) {
        float fj = float(j);
        float ang = hash11(tick * 3.1 + fj) * TAU;
        float dist = (0.4 + hash11(tick * 7.7 + fj * 1.3) * 2.2) * thickness;
        vec2 sp = g.head + vec2(cos(ang), sin(ang)) * dist;
        float d = length(g.p - sp);
        sparks += exp(-d * d / 1.6) * step(0.35, hash11(tick + fj * 5.3));
    }
    float headGlow = exp(-length(g.p - g.head) / (thickness * 1.1)) * 0.8;

    vec3 hot = hotc(mix(color.rgb, color2.rgb, 0.3));
    vec3 glow = mix(color.rgb, color2.rgb, 0.5);
    float e = flicker * mix(0.35, 1.0, energy) * glowGain();
    col = over(col, glowc(glow, halo * mask * e));
    col = over(col, glowc(hot, core * mask * e));
    col = over(col, glowc(mix(hot, glow, 0.3), (sparks * energy + headGlow) * e));
    fragColor = col * qt_Opacity;
}
