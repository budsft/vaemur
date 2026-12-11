// Flame: the ring burns, ragged tongues of fire licking outward and cooling
// from a hot core to the accent's shifted hue at their tips.
void main() {
    Ring g = ring();
    vec4 col = track(g);
    if (g.pr <= 0.0005 || g.u > 4.5 || g.u < -1.0) { fragColor = col * qt_Opacity; return; }

    float t = time;   // never scale time: the clock itself holds still when paused
    float uo = g.u + 0.5;                       // 0 at the ring's inner edge
    float per = 48.0;
    // Turbulence rising outward, warped by a slower layer.
    float n = pfbm(vec2(g.a * per, uo * 2.2 - t * 3.0), per);
    float n2 = pfbm(vec2(g.a * per * 0.5 + n * 1.5, uo * 1.1 - t * 1.6), per * 0.5);
    float height = (1.6 + 2.2 * n2) * mix(0.5, 1.0, energy);
    float f = 1.0 - uo / height;                // 1 at the base, 0 at the tips
    f -= (n - 0.5) * 1.2;                       // ragged tongues with gaps
    f *= alongMask(g, 0.04);
    float flame = smoothstep(0.0, 0.25, f) * smoothstep(-0.1, 0.2, uo);

    vec3 c = mix(color2.rgb, color.rgb, smoothstep(0.15, 0.5, f));
    c = mix(c, hotc(color.rgb), smoothstep(0.6, 1.0, f));
    float a = flame * (0.3 + 0.6 * smoothstep(0.05, 0.75, f));
    col = over(col, vec4(c * a, a));

    // The ring itself stays crisp in the fire.
    col = over(col, baseArc(g, color));
    float embers = exp(-length(g.p - g.head) / (thickness * 1.2)) * 0.55 * energy;
    col = over(col, glowc(hotc(color.rgb), embers));
    fragColor = col * qt_Opacity;
}
