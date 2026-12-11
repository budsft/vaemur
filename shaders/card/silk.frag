// Silk: a soft mesh of the accent's hues, folded like silk. It drifts
// slowly while the timer runs.
void main() {
    vec2 n = pixel() / vec2(w, h);
    float t = time * 0.09;
    vec2 q = n + (vec2(fbm(n * 2.0 + t), fbm(n * 2.0 + 4.0 - t)) - 0.5) * 0.35;

    vec3 c3 = mix(color2.rgb, vec3(1.0, 0.72, 0.55), 0.45);
    vec3 c4 = mix(color.rgb, vec3(0.45, 0.75, 1.0), 0.4);
    vec2 p1 = vec2(0.15 + 0.12 * sin(t * 1.3), 0.2 + 0.1 * cos(t * 1.1));
    vec2 p2 = vec2(0.9 + 0.08 * cos(t * 0.9), 0.3 + 0.12 * sin(t * 1.4));
    vec2 p3 = vec2(0.25 + 0.1 * cos(t * 1.2), 0.95);
    vec2 p4 = vec2(0.85, 0.85 + 0.1 * sin(t));
    float w1 = 1.0 / pow(dot(q - p1, q - p1) + 0.02, 1.6);
    float w2 = 1.0 / pow(dot(q - p2, q - p2) + 0.02, 1.6);
    float w3 = 1.0 / pow(dot(q - p3, q - p3) + 0.02, 1.6);
    float w4 = 1.0 / pow(dot(q - p4, q - p4) + 0.02, 1.6);
    vec3 c = (color.rgb * w1 + color2.rgb * w2 + c3 * w3 + c4 * w4) / (w1 + w2 + w3 + w4);

    // Folds catching light.
    float fold = sin((q.x * 1.3 + q.y + fbm(q * 3.0 + t) * 0.7) * 18.0);
    c += fold * 0.035;
    c = mix(c * 0.55 + base.rgb * 0.25, mix(c, vec3(1.0), 0.58), onLight);
    emit(c);
}
