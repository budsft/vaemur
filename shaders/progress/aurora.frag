// Northern lights: soft curtains of light rise from the arc and drift.
void main() {
    Ring g = ring();
    vec4 col = track(g);
    if (g.pr <= 0.0005 || g.u > 4.5 || g.u < -1.0) { fragColor = col * qt_Opacity; return; }

    col = over(col, baseArc(g, color * 0.7));

    float per = 18.0;
    float curtain = smoothstep(0.25, 0.7, pfbm(vec2(g.a * per + time * 0.12, time * 0.18), per));
    float height = 1.8 + 2.4 * pfbm(vec2(g.a * per * 0.5 + 7.0, time * 0.22), per * 0.5);
    float uo = (g.r - g.R + g.ht * 0.4) / thickness;
    float rise = smoothstep(-0.25, 0.25, uo) * (1.0 - smoothstep(0.0, height, uo));
    float rays = 0.45 + 0.55 * pnoise(vec2(g.a * per * 9.0 - time * 0.6, uo * 0.4), per * 9.0);
    // Brightest just above the ring, like real aurora above a horizon.
    rays *= 0.7 + 0.6 * exp(-uo * 1.2);
    float v = curtain * rise * rays * alongMask(g, 0.03);

    vec3 c = mix(color.rgb, color2.rgb, clamp(uo / height, 0.0, 1.0));
    c = mix(c, hotc(color.rgb), 0.25 * (1.0 - clamp(uo, 0.0, 1.0)));
    col = over(col, glowc(c, v * 1.25 * mix(0.5, 1.0, energy) * glowGain()));
    fragColor = col * qt_Opacity;
}
