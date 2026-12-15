// Fire: flames licking up from the foot of the card, embers drifting off
// them. The fire burns down with the time left. Natural fire colors, warmed
// toward the accent when there is one.
float flames(vec2 q, float t) {
    // Rising, swaying noise: big tongues, then finer licks.
    q.x += (noise(vec2(q.x * 1.5, q.y * 1.2 - t * 0.9)) - 0.5) * 0.35 * smoothstep(0.0, 0.8, q.y);
    // Ridged, so the tongues come to points.
    float a = 1.0 - abs(noise(vec2(q.x * 4.2, q.y * 1.5 - t * 1.4)) * 2.0 - 1.0);
    float b = 1.0 - abs(noise(vec2(q.x * 9.0 + 3.0, q.y * 3.2 - t * 2.3)) * 2.0 - 1.0);
    float c = noise(vec2(q.x * 20.0, q.y * 7.5 - t * 3.6));
    return a * 0.56 + b * 0.3 + c * 0.14;
}

void main() {
    vec2 p = pixel();
    float unit = min(w, h);
    // Up from the foot, in card units; wide rows get low, wide flames.
    vec2 q = vec2(p.x / unit, (h - p.y) / h);
    float t = time * 0.8;

    float sat = max(color.r, max(color.g, color.b)) - min(color.r, min(color.g, color.b));
    float own = smoothstep(0.08, 0.4, sat) * 0.45;       // how much accent
    vec3 deep = mix(vec3(0.55, 0.07, 0.02), color.rgb * 0.6, own);
    vec3 mid = mix(vec3(1.0, 0.36, 0.05), color.rgb, own);
    vec3 hot = mix(vec3(1.0, 0.78, 0.3), mix(color.rgb, vec3(1.0), 0.6), own);

    vec3 c = mix(vec3(0.075, 0.035, 0.03), vec3(0.03, 0.02, 0.03), q.y);
    float tall = 0.2 + 0.42 * clamp(level, 0.0, 1.0);    // burns down
    // Breathing glow on the back wall.
    float flick = 0.85 + 0.15 * noise(vec2(t * 2.5, 4.0));
    c += deep * exp(-q.y / (tall * 0.9)) * 0.85 * flick;

    // A card gets finer flames than its width alone would give.
    float card = 1.0 - smoothstep(2.0, 3.5, w / h);
    float n = flames(vec2(q.x * (1.0 + 0.9 * card), q.y * (1.0 + 0.5 * card)), t);
    // Heat falls off with height; noise carves the tongues.
    float lift = 0.75 + 0.5 * noise(vec2(q.x * 3.4, t * 0.5));
    float heat = n * 1.45 - 0.05 - q.y / (tall * lift);
    c = mix(c, deep * 1.25, smoothstep(0.02, 0.3, heat) * 0.85);
    c = mix(c, mid, smoothstep(0.26, 0.62, heat) * 0.92);
    c = mix(c, hot, smoothstep(0.66, 1.2, heat) * 0.9);

    // Embers, rising and swaying, winking out on the way up.
    for (int i = 0; i < 14; i++) {
        float f = float(i);
        float life = fract(hash11(f + 1.3) + time * (0.07 + 0.08 * hash11(f + 9.1)));
        float turn = floor(hash11(f + 1.3) + time * (0.07 + 0.08 * hash11(f + 9.1)));
        vec2 at = vec2(hash11(f * 3.7 + turn) + 0.05 * sin(life * 9.0 + f), 1.0 - life * (0.55 + 0.45 * level)) * vec2(w, h);
        float d = length(p - at);
        float s = unit * (0.004 + 0.004 * hash11(f + 5.0));
        float bright = (1.0 - life) * smoothstep(0.0, 0.1, life) * (0.6 + 0.4 * sin(time * 7.0 + f * 2.0));
        c += (hot * exp(-d * d / (s * s)) + mid * exp(-d / (s * 3.0)) * 0.35) * bright;
    }
    // The dial's face stays dark enough to read against.
    c = mix(c, c * 0.35, dialLens(0.93) * 0.8);
    emit(c * (1.0 - 0.6 * rowText()));
}
