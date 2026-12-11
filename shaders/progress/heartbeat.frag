// Heartbeat: a pulse of light runs along the arc on every beat, and the
// head throbs, sending out a ripple.
void main() {
    Ring g = ring();
    vec4 col = track(g);
    if (g.pr <= 0.0005 || abs(g.u) > 4.0) { fragColor = col * qt_Opacity; return; }

    float period = 1.3;
    float ph = fract(time / period);
    // lub-dub
    float beat = exp(-pow(ph * 12.0 - 1.0, 2.0)) + 0.6 * exp(-pow(ph * 12.0 - 3.2, 2.0));
    beat *= energy;

    float wave = exp(-pow((g.along - ph * 1.25) * 6.0, 2.0)) * energy;
    vec4 arc = baseArc(g, color * (0.72 + 0.28 * wave));
    col = over(col, arc);

    float d = arcDist(g, g.ht);
    float outer = exp(-max(d, 0.0) / (thickness * 0.8)) * (0.12 + 0.55 * wave) * alongMask(g, 0.01);
    col = over(col, glowc(mix(color.rgb, color2.rgb, 0.4), outer * (1.0 - arc.a)));

    float hd = length(g.p - g.head);
    float throb = exp(-hd / (thickness * (0.9 + 1.2 * beat))) * (0.35 + 0.65 * beat);
    float rr = ph * thickness * 5.0;
    float ripple = exp(-pow((hd - rr) / (thickness * 0.35), 2.0)) * (1.0 - ph) * 0.7 * energy;
    vec3 hot = hotc(color.rgb);
    col = over(col, glowc(hot, throb * glowGain()));
    col = over(col, glowc(color2.rgb, ripple * glowGain()));
    fragColor = col * qt_Opacity;
}
