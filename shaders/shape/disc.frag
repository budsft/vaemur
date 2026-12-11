// Disc: a solid wedge of color shrinking clockwise on a ticked face, like a
// classic kitchen time-timer.
// Distance from p to the ray from the center along unit direction u.
float rayDist(vec2 p, vec2 u) {
    float t = dot(p, u);
    return t > 0.0 ? abs(p.x * u.y - p.y * u.x) : length(p);
}

void main() {
    vec2 p = P();
    vec4 col = vec4(0.0);
    float lv = clamp(level, 0.0, 1.0);
    float d = length(p);

    // Face.
    col = over(col, paint(mix(ink.rgb, color.rgb, 0.1), fill(d - 0.95) * 0.05));
    col = over(col, paint(ink.rgb, fill(abs(d - 0.95) - px() * 0.7) * 0.22));

    // Ticks.
    float a = atan(p.x, -p.y) / TAU;
    if (a < 0.0) a += 1.0;
    float i = floor(a * 60.0 + 0.5);
    float ta = i / 60.0 * TAU;
    vec2 dir = vec2(sin(ta), -cos(ta));
    bool major = mod(i, 5.0) < 0.5;
    float tick = capsule(p, dir * (major ? 0.76 : 0.82), dir * 0.88, major ? 0.016 : 0.008);
    col = over(col, paint(ink.rgb, fill(tick) * (major ? 0.55 : 0.3)));

    // The wedge: from 12 o'clock clockwise over the time left.
    if (lv > 0.0005) {
        float R = 0.7;
        float ea = lv * TAU;
        float inside = lv >= 0.9995 ? 1.0 : step(a, lv);
        // Soft straight edges: distance to the two radial lines.
        vec2 e = vec2(sin(ea), -cos(ea));
        float d0 = rayDist(p, vec2(0.0, -1.0));
        float d1 = rayDist(p, e);
        float edge = lv >= 0.9995 ? 1.0 : smoothstep(0.0, px() * 1.5, min(d0, d1));
        vec3 wc = mix(color.rgb, color2.rgb, 0.25 * d / R);
        col = over(col, paint(wc, fill(d - R) * inside * edge));
    }
    // The knob.
    col = over(col, paint(mix(ink.rgb, color.rgb, 0.25), fill(d - 0.11)));
    col = over(col, paint(vec3(1.0), fill(length(p - vec2(-0.03, -0.03)) - 0.035) * 0.35));
    fragColor = col * qt_Opacity;
}
