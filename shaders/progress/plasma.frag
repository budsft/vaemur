// Plasma: a band of molten, swirling energy that flows toward the head.
void main() {
    Ring g = ring();
    vec4 col = track(g);
    if (g.pr <= 0.0005 || abs(g.u) > 3.0) { fragColor = col * qt_Opacity; return; }

    float w = g.ht * 1.4;
    float d = arcDist(g, w);
    float fill = (1.0 - smoothstep(-1.0, 1.0, d)) * endFade(g);

    float per = 14.0;
    vec2 q = vec2(g.a * per - time * 0.9, g.u * 1.3);
    float n1 = pfbm(q + vec2(0.0, time * 0.35), per);
    float n2 = pfbm(q + vec2(n1 * 3.0, -time * 0.25 + n1), per);
    float v = smoothstep(0.25, 0.85, n2);

    vec3 c = mix(color.rgb * 0.55, color2.rgb, v);
    c += vec3(pow(v, 5.0)) * 0.9;                       // white-hot ridges
    float edge = 1.0 - pow(clamp(abs(g.r - g.R) / w, 0.0, 1.0), 4.0);
    vec4 band = vec4(c, 1.0) * fill * mix(0.75, 1.0, edge);
    col = over(col, band);

    float outer = exp(-max(d, 0.0) / (thickness * 0.7)) * (0.25 + 0.35 * v) * alongMask(g, 0.01);
    col = over(col, glowc(mix(color.rgb, color2.rgb, 0.5), outer * (1.0 - fill) * mix(0.4, 1.0, energy)));
    fragColor = col * qt_Opacity;
}
