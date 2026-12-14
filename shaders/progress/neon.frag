// Neon: a buzzing tube with data pulses streaming toward the head, and
// chromatic ghosts drifting beside it. Cyberpunk.
void main() {
    Ring g = ring();
    vec4 col = track(g);
    if (g.pr <= 0.0005 || abs(g.u) > 3.5) { fragColor = col * qt_Opacity; return; }

    float inArc = 1.0 - smoothstep(-0.75, 0.75, arcDist(g, g.ht * 0.55));
    // Distance to the tube's center line, round past its ends, so the tube
    // and its glow close off like a real tube instead of being cut by angle.
    float d = max(arcDist(g, 0.0), 0.0);
    float fade = endFade(g);
    inArc *= fade;
    // 0 at either end of the arc (and outside it), 1 from four ring widths
    // in, along the arc.
    float inside = g.pr >= 0.9995 ? 1.0 : smoothstep(0.0, thickness * 4.0,
        min(g.a, g.pr - g.a) * TAU * g.R);

    // Data packets flowing along the tube.
    float per = 12.0;
    float s = fract(g.a * per - time * 0.9);
    float pulse = smoothstep(0.0, 0.05, s) * (1.0 - smoothstep(0.05, 0.4, s));
    // The wide glow follows a softer pulse: a sharp front there spreads
    // into hard-edged wedges around the ring.
    float swell = smoothstep(0.0, 0.3, s) * (1.0 - smoothstep(0.3, 0.75, s));
    // A rare stutter, like a failing tube.
    float buzz = 1.0 - 0.45 * step(0.96, hash11(floor(time * 9.0)));

    float tube = exp(-d * d / (g.ht * g.ht * 0.35)) * fade;
    float glow = exp(-max(d - g.ht * 0.4, 0.0) / (thickness * 0.85)) * fade;

    vec3 hot = hotc(color.rgb);
    float e = buzz * mix(0.45, 1.0, energy) * glowGain();
    col = over(col, glowc(color.rgb, glow * (0.45 + 0.4 * swell) * e));
    col = over(col, vec4(color.rgb, 1.0) * inArc * 0.9);
    col = over(col, glowc(hot, (tube * (0.55 + 0.6 * pulse)) * e));

    // Ghost rings in the shifted hue, swaying, fading out toward the ends.
    for (int k = 0; k < 2; k++) {
        float sgn = k == 0 ? 1.0 : -1.0;
        float off = sgn * (g.ht + thickness * (0.65 + 0.25 * sin(g.a * TAU * 3.0 + time * 1.7 * sgn)));
        float gd = abs(g.r - (g.R + off));
        float ghost = exp(-gd * gd / 1.2) * 0.55 + exp(-gd / thickness) * 0.12;
        col = over(col, glowc(k == 0 ? color2.rgb : mix(color2.rgb, vec3(1.0, 0.2, 0.8), 0.5),
                              ghost * inside * e * (0.6 + 0.4 * pulse)));
    }
    fragColor = col * qt_Opacity;
}
