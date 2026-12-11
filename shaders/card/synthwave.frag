// Synthwave: a striped sun sinks behind a neon grid that rolls toward you
// while the timer runs. Cyberpunk.
void main() {
    vec2 p = pixel();
    vec2 n = p / vec2(w, h);
    float horizon = 0.64;

    vec3 sky = mix(vec3(0.06, 0.02, 0.14), vec3(0.42, 0.07, 0.42), smoothstep(0.0, horizon, n.y));
    sky = mix(sky, vec3(0.98, 0.38, 0.38), smoothstep(horizon - 0.2, horizon, n.y) * 0.55);
    vec3 c = mix(sky, sky * 0.6 + color.rgb * 0.4, 0.3);

    // The sun, cut by stripes that thicken toward the horizon and slide down.
    vec2 sc = vec2(w * 0.5, h * (horizon - 0.02));
    float r = min(w, h) * 0.3;
    vec2 d = p - sc;
    float sun = 1.0 - smoothstep(r - 1.0, r + 1.0, length(d));
    float k = d.y / r;
    if (k > -0.15) {
        float band = fract(k * 7.0 - time * 0.35 * energy);
        sun *= step(smoothstep(-0.15, 1.0, k) * 0.75, band);
    }
    vec3 sunCol = mix(vec3(1.0, 0.86, 0.35), vec3(1.0, 0.25, 0.6), smoothstep(-1.0, 1.0, k));
    c = mix(c, sunCol, sun);
    c += vec3(1.0, 0.3, 0.55) * exp(-max(length(d) - r, 0.0) / (r * 0.35)) * 0.25 * step(n.y, horizon);

    if (n.y > horizon) {
        float gy = (n.y - horizon) / (1.0 - horizon);           // 0 at the horizon
        vec3 ground = mix(vec3(0.12, 0.02, 0.17), vec3(0.03, 0.0, 0.06), gy);
        float z = 1.0 / max(gy, 0.004);
        vec3 neon = mix(color.rgb, vec3(1.0, 0.25, 0.85), 0.55);
        // Lines running away from the viewer.
        float xw = (n.x - 0.5) * z * 1.4;
        float dx = abs(fract(xw + 0.5) - 0.5) / (z * 1.4) * w;
        float vline = 1.0 - smoothstep(0.4, 1.4, dx);
        // Lines across, rolling toward the viewer.
        float zw = z * 0.6 + time * 1.2 * energy;
        float dz = abs(fract(zw + 0.5) - 0.5) / 0.6 * gy * gy * (1.0 - horizon) * h;
        float hline = (1.0 - smoothstep(0.4, 1.4, dz)) * smoothstep(0.0, 0.12, gy);
        c = ground + neon * max(vline * smoothstep(0.0, 0.1, gy), hline) * 0.9;
        c += neon * exp(-gy * 10.0) * 0.35;
    }
    // The dial is dark glass over the scene, so its time reads clearly.
    c = mix(c, c * 0.3 + vec3(0.03, 0.0, 0.06), dialLens(0.97) * 0.8);
    emit(c);
}
