// Breath: an orb to breathe with. In a breathing routine it grows as you
// breathe in, holds, and shrinks as you breathe out; otherwise it breathes
// on its own, slowly. Faint circles mark its smallest and largest size.
void main() {
    vec2 p = P();
    float d = length(p);
    vec4 col = vec4(0.0);

    float s = guided > 0.5 ? clamp(level, 0.0, 1.0) : 0.5 - 0.5 * cos(time * TAU / 10.0);
    float rMin = 0.36, rMax = 0.86;
    float R = mix(rMin, rMax, s);

    // Guides for the smallest and largest breath.
    col = over(col, paint(ink.rgb, fill(abs(d - rMax) - px() * 0.6) * 0.16));
    col = over(col, paint(ink.rgb, fill(abs(d - rMin) - px() * 0.6) * 0.1));

    // A soft halo, fuller the bigger the breath.
    col = over(col, glowc(mix(color.rgb, color2.rgb, 0.5), exp(-max(d - R, 0.0) * 6.0) * (0.18 + 0.25 * s) * step(R, d) * roundFade()));

    // The orb: light at its heart, the accent at its edge, gently alive.
    float swirl = fbm(p * 2.2 + vec2(time * 0.12, -time * 0.09)) - 0.5;
    vec3 heart = mix(color.rgb, vec3(1.0), mix(0.35, 0.55, onLight));
    vec3 c = mix(heart, mix(color.rgb, color2.rgb, 0.35), smoothstep(0.0, R, d * (1.0 + swirl * 0.25)));
    col = over(col, paint(c, fill(d - R) * 0.94));

    // A ripple drifting out from the orb.
    float ph = fract(time * 0.22);
    float rr = R + ph * 0.3;
    col = over(col, glowc(color2.rgb, exp(-pow((d - rr) / 0.025, 2.0)) * (1.0 - ph) * 0.35 * mix(0.4, 1.0, energy) * roundFade()));
    fragColor = col * qt_Opacity * boxFade();
}
