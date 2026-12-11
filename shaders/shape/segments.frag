// Segments: sixty lights around the dial, going dark one by one; the one
// about to go pulses. Every fifth is a little bigger.
void main() {
    vec2 p = P();
    vec4 col = vec4(0.0);
    float lv = clamp(level, 0.0, 1.0);
    float R = 0.86;

    float a = atan(p.x, -p.y) / TAU;
    if (a < 0.0) a += 1.0;
    float i = mod(floor(a * 60.0 + 0.5), 60.0);
    float ca = i / 60.0 * TAU;
    vec2 c = vec2(sin(ca), -cos(ca)) * R;
    bool major = mod(i, 5.0) < 0.5;
    float r = major ? 0.05 : 0.034;
    float d = length(p - c) - r;

    float on = step(i + 0.5, lv * 60.0 + 0.5) * step(0.0005, lv);
    float last = step(abs(i - (ceil(lv * 60.0) - 1.0)), 0.5) * on;
    float pulse = 1.0 - last * (0.45 - 0.45 * sin(time * 5.0)) * energy;

    vec3 lit = mix(color.rgb, color2.rgb, a) * pulse;
    col = over(col, glowc(lit, exp(-max(d, 0.0) * 30.0) * 0.5 * on));
    col = over(col, paint(on > 0.5 ? lit : ink.rgb, fill(d) * (on > 0.5 ? 1.0 : 0.14)));
    fragColor = col * qt_Opacity;
}
