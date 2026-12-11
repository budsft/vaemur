// Candle: it burns down as the time runs out, its flame flickering; when
// the time is up it goes out, leaving a wisp of smoke.
void main() {
    vec2 p = P();
    vec4 col = vec4(0.0);
    float lv = clamp(level, 0.0, 1.0);
    vec3 wax = mix(color.rgb, vec3(1.0), mix(0.45, 0.6, onLight));
    vec3 metal = mix(ink.rgb, color.rgb, 0.3) * mix(1.0, 0.8, onLight);

    float base = 0.74;
    float top = base - (0.12 + 1.05 * lv);
    float hw = 0.2;

    // The glow first, behind everything.
    float lit = step(0.004, lv) * (1.0 - done);
    float flick = 0.9 + 0.1 * sin(time * 9.0) * energy + 0.08 * (noise(vec2(time * 4.0, 1.0)) - 0.5) * energy;
    vec2 fc = vec2(0.0, top - 0.2);
    col = over(col, glowc(mix(vec3(1.0, 0.75, 0.4), color.rgb, 0.35), exp(-length(p - fc) * 2.6) * 0.45 * lit * flick * roundFade()));

    // Body with soft side shading, a melted rim, and drips.
    float body = roundedBox(p - vec2(0.0, (top + base) * 0.5), vec2(hw, (base - top) * 0.5), 0.035);
    float shade = 1.0 - pow(clamp(abs(p.x) / hw, 0.0, 1.0), 3.0) * 0.35;
    col = over(col, paint(wax * shade, fill(body)));
    for (int i = 0; i < 3; i++) {
        float fi = float(i);
        float x = -0.13 + fi * 0.12 + 0.02 * hash11(fi);
        float len = 0.08 + 0.16 * hash11(fi + 4.0);
        float drip = capsule(p, vec2(x, top + 0.02), vec2(x, top + len), 0.025 + 0.01 * hash11(fi + 2.0));
        col = over(col, paint(wax * 1.04, fill(drip)));
    }
    col = over(col, paint(mix(wax, vec3(1.0), 0.35), fill(roundedBox(p - vec2(0.0, top + 0.012), vec2(hw - 0.025, 0.014), 0.014))));

    // Holder.
    col = over(col, paint(metal, fill(roundedBox(p - vec2(0.0, base + 0.06), vec2(0.42, 0.05), 0.05))));
    col = over(col, paint(metal * 0.85, fill(roundedBox(p - vec2(0.0, base + 0.015), vec2(0.26, 0.03), 0.02))));

    // Wick.
    col = over(col, paint(ink.rgb * 0.6, fill(capsule(p, vec2(0.0, top), vec2(0.004, top - 0.07), 0.012))));

    if (lit > 0.5) {
        // A teardrop flame that sways and breathes.
        float sway = (sin(time * 6.0) * 0.018 + (noise(vec2(time * 3.0, 7.0)) - 0.5) * 0.04) * energy;
        vec2 q = p - vec2(sway * (1.0 - (p.y - fc.y)), fc.y);
        q.y /= 1.0 + 0.08 * flick;
        float tear = length(vec2(q.x * (1.6 + q.y * 2.2), q.y * 0.62)) - 0.11;
        float flame = fill(tear);
        float core = fill(length(vec2(q.x * 2.4, (q.y - 0.05) * 0.9)) - 0.05);
        vec3 outer = mix(vec3(1.0, 0.55, 0.15), color.rgb, 0.3);
        vec3 mid = vec3(1.0, 0.85, 0.35);
        col = over(col, paint(outer, flame * 0.85));
        col = over(col, paint(mid, fill(tear + 0.035) * 0.9));
        col = over(col, paint(vec3(1.0, 0.98, 0.9), core));
    } else if (done > 0.5) {
        // A thin curl of smoke.
        float y = p.y - (top - 0.1);
        float x = sin(y * 9.0 + 1.0) * 0.05 * (-y);
        float smoke = fill(abs(p.x - x) - 0.012) * step(y, 0.0) * step(-0.55, y) * (1.0 + y / 0.55);
        col = over(col, paint(ink.rgb, smoke * 0.3));
    }
    fragColor = col * qt_Opacity * boxFade();
}
