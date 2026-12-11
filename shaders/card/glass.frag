// Glass: a pane of frosted glass catching the light: a sheen from the top
// corner, the accent glowing up from below, a bright rim.
void main() {
    vec2 p = pixel();
    vec2 n = p / vec2(w, h);
    vec3 c = base.rgb;

    float glow = exp(-length((n - vec2(0.85, 1.08)) * vec2(1.1, 1.5)) * 2.4);
    c = mix(c, mix(color.rgb, color2.rgb, 0.45), glow * mix(0.4, 0.42, onLight));
    // A cooler wash from the top left, like light through the pane.
    c = mix(c, mix(color2.rgb, vec3(0.6, 0.8, 1.0), 0.5), exp(-length(n * vec2(1.0, 1.4)) * 2.6) * mix(0.15, 0.2, onLight));

    float diag = n.x * 0.8 + n.y * 0.55;
    float sheen = smoothstep(0.55, 0.05, diag) * 0.5 + exp(-pow((diag - 0.68) * 10.0, 2.0)) * 0.18;
    c = mix(c, vec3(1.0), sheen * mix(0.22, 0.55, onLight));

    c += (hash21(floor(p)) - 0.5) * 0.03;                           // frost

    float d = roundedBox(p - vec2(w, h) * 0.5, vec2(w, h) * 0.5, radius);
    c = mix(c, vec3(1.0), exp(d / 1.5) * mix(0.18, 0.5, 1.0 - n.y) * mix(0.6, 1.0, onLight));
    emit(c);
}
