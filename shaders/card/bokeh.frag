// Bokeh: soft out-of-focus lights in the accent's hues, drifting gently
// while the timer runs.
void main() {
    vec2 p = pixel();
    vec2 n = p / vec2(w, h);
    vec3 c = mix(base.rgb, mix(color.rgb, color2.rgb, n.y), 0.08);
    float side = min(w, h);
    for (int i = 0; i < 14; i++) {
        float fi = float(i);
        vec2 r = hash22(vec2(fi, 3.7));
        vec2 ctr = r * vec2(w, h) + vec2(sin(time * 0.35 + fi), cos(time * 0.28 + fi * 1.7)) * side * 0.04;
        float rad = mix(0.07, 0.22, hash11(fi * 7.1)) * side;
        float d = length(p - ctr);
        float disc = 1.0 - smoothstep(rad - 1.2, rad + 1.2, d);
        float rim = exp(-pow((d - rad + 1.0) / 1.6, 2.0));
        vec3 bc = mix(color.rgb, color2.rgb, hash11(fi * 3.3));
        bc = mix(bc, vec3(1.0), mix(0.0, 0.35, onLight));
        float a = disc * mix(0.16, 0.2, onLight) + rim * 0.12;
        c = mix(c, bc, a * mix(0.6, 1.0, hash11(fi * 5.9)));
    }
    emit(c);
}
