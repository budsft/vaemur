// Tide: the card holds water that drains as the time runs down. Waves roll
// on its surface and bubbles rise while the timer runs.
void main() {
    vec2 p = pixel();
    vec3 c = base.rgb;
    float t = time;

    float surface = h * (1.0 - clamp(level, 0.0, 1.0) * 0.94);
    float amp = mix(1.2, 4.5, energy);
    float x = p.x / w * TAU;
    float back = surface - 3.0 + sin(x * 1.2 - t * 1.1 + 1.7) * amp * 0.8;
    float front = surface + sin(x * 1.5 + t * 1.6) * amp + sin(x * 3.1 - t * 2.3) * amp * 0.4;

    // Pale water on a light theme; deep, darker water on a dark one, so
    // light text stays readable over it.
    vec3 deep = mix(mix(color.rgb, color2.rgb, 0.45), vec3(1.0), mix(0.0, 0.25, onLight)) * mix(0.42, 1.0, onLight);
    vec3 shallow = mix(color.rgb * mix(0.62, 1.0, onLight), vec3(1.0), mix(0.0, 0.65, onLight));
    float backWater = smoothstep(back - 0.8, back + 0.8, p.y);
    c = mix(c, mix(base.rgb, shallow, 0.5), backWater * 0.45);

    float water = smoothstep(front - 0.8, front + 0.8, p.y);
    float depth = clamp((p.y - front) / max(h - front, 1.0), 0.0, 1.0);
    c = mix(c, mix(shallow, deep, depth), water * mix(0.45, 0.68, depth));
    c = mix(c, vec3(1.0), exp(-pow((p.y - front) / 1.2, 2.0)) * 0.45);  // crest

    // Bubbles in two layers, only under water.
    for (int i = 0; i < 2; i++) {
        float s = 16.0 + float(i) * 10.0;
        vec2 g = vec2(p.x, p.y + t * (16.0 + float(i) * 10.0)) / s;
        vec2 id = floor(g);
        vec2 r = hash22(id + float(i) * 31.0);
        if (r.x > 0.7) {
            vec2 f = fract(g) - 0.5 - (r - 0.5) * 0.5;
            float rad = 0.07 + 0.09 * r.y;
            float ring = exp(-pow((length(f) - rad) * s / 0.9, 2.0));
            c = mix(c, vec3(1.0), ring * 0.5 * smoothstep(front + 6.0, front + 14.0, p.y));
        }
    }
    emit(c);
}
