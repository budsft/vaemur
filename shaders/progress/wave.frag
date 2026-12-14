// Wave: the arc is liquid, its surface rolling with waves that run along it.
void main() {
    Ring g = ring();
    vec4 col = track(g);
    if (g.pr <= 0.0005 || abs(g.u) > 2.5) { fragColor = col * qt_Opacity; return; }

    float t = time;   // never scale time: the clock itself holds still when paused
    float A = g.a * TAU;
    // Waves as tall as the band is wide, so a thin band never folds over.
    float outerOff = (0.32 * sin(A * 9.0 - t * 2.2) + 0.18 * sin(A * 15.0 + t * 1.5)) * band;
    float innerOff = (0.22 * sin(A * 11.0 + t * 1.8) + 0.12 * sin(A * 6.0 - t * 1.1)) * band;
    float outerR = g.R + g.ht * 1.15 + outerOff;
    float innerR = g.R - g.ht * 1.0 + innerOff;

    float inside = smoothstep(innerR - 0.8, innerR + 0.8, g.r) * (1.0 - smoothstep(outerR - 0.8, outerR + 0.8, g.r));
    // Shape the ends like the plain arc's.
    float ends = g.pr >= 0.9995 ? 1.0 : (1.0 - smoothstep(-0.75, 0.75, arcDist(g, g.ht * 1.6)));
    inside *= ends * endFade(g);

    float depth = clamp((g.r - innerR) / max(outerR - innerR, 1.0), 0.0, 1.0);
    vec3 c = mix(color.rgb * 0.7, color2.rgb, depth);
    // A glint riding the crest.
    float crest = exp(-pow((outerR - g.r) / 1.3, 2.0)) * (0.5 + 0.5 * sin(A * 9.0 - t * 2.2));
    c = mix(c, hotc(color2.rgb), crest * 0.6);
    col = over(col, vec4(c, 1.0) * inside);

    // A soft glow outside the band only.
    float outside = g.r - outerR;
    float glow = outside > 0.0 ? exp(-outside / (thickness * 0.6)) * 0.25 * alongMask(g, 0.01) : 0.0;
    col = over(col, glowc(color2.rgb, glow * mix(0.4, 1.0, energy)));
    fragColor = col * qt_Opacity;
}
