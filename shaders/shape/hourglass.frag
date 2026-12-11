// Hourglass: sand drains from the top bulb, pours through the neck in a
// glittering stream, and piles up below.
float halfWidth(float y) {
    // 0 at the neck, 1 at the caps; the bulbs are round.
    float t = clamp(abs(y) / 0.76, 0.0, 1.0);
    float k = (t - 0.56) / 0.5;
    return 0.05 + 0.4 * sqrt(max(0.0, 1.0 - k * k)) + 0.03 * smoothstep(0.0, 0.2, t);
}

void main() {
    vec2 p = P();
    float a = px();
    vec4 col = vec4(0.0);
    vec3 wood = mix(ink.rgb, color.rgb, 0.35) * mix(1.0, 0.75, onLight);
    vec3 sandCol = mix(color.rgb, vec3(0.97, 0.83, 0.55), 0.4);

    float hw = halfWidth(p.y);
    float inGlass = abs(p.y) < 0.76 ? fill(abs(p.x) - hw) : 0.0;

    // Glass: a faint tint and a highlight.
    col = over(col, paint(mix(vec3(1.0), color.rgb, 0.2), inGlass * mix(0.08, 0.14, onLight)));

    // Sand above the neck: fills up from the neck, its surface dipping
    // where it drains.
    float lv = clamp(level, 0.0, 1.0);
    float topH = 0.7 * pow(lv, 0.75);
    float surf = -topH + 0.05 * (1.0 - pow(p.x / max(hw, 0.01), 2.0)) * energy * step(0.02, lv);
    float topSand = step(p.y, 0.0) * fill(surf - p.y) * step(0.001, lv);

    // The pile below: a soft cone that grows as the top empties.
    float pileH = 0.68 * pow(1.0 - lv, 0.85);
    float pileTop = 0.74 - pileH * (1.0 - 0.62 * pow(abs(p.x) / 0.42, 1.3));
    float bottomSand = step(0.0, p.y) * fill(pileTop - p.y);

    float grain = (hash21(floor(p * size * 0.35)) - 0.5) * 0.08;
    col = over(col, paint(sandCol * (1.0 + grain), (topSand + bottomSand) * inGlass));

    // The stream, flickering with falling grains while running.
    if (lv > 0.002 && lv < 0.999) {
        float streamTop = 0.0, streamEnd = 0.74 - pileH;
        float inStream = step(streamTop, p.y) * step(p.y, streamEnd);
        float sparkle = 0.6 + 0.4 * step(0.5, fract(p.y * 18.0 - time * 3.5));
        col = over(col, paint(sandCol, fill(abs(p.x) - 0.014) * inStream * sparkle * mix(0.7, 1.0, energy)));
    }

    // Glass outline and highlight streak.
    float edge = abs(p.y) < 0.78 ? fill(abs(abs(p.x) - hw) - a * 0.6) : 0.0;
    col = over(col, paint(ink.rgb, edge * 0.45));
    float streak = fill(abs(p.x + hw * 0.62) - a * 1.2) * smoothstep(0.7, 0.3, abs(p.y + 0.35)) * step(p.y, 0.0);
    col = over(col, paint(vec3(1.0), streak * 0.45));

    // Frame: caps and posts.
    float caps = min(roundedBox(p - vec2(0.0, -0.84), vec2(0.54, 0.055), 0.04),
                     roundedBox(p - vec2(0.0, 0.84), vec2(0.54, 0.055), 0.04));
    float posts = roundedBox(vec2(abs(p.x) - 0.5, p.y), vec2(0.024, 0.8), 0.02);
    col = over(col, paint(wood, fill(posts)));
    col = over(col, paint(wood * 1.1, fill(caps)));
    fragColor = col * qt_Opacity;
}
