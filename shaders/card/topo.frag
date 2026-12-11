// Topography: contour lines of an imagined landscape, every fifth one an
// index line, drawn in the accent's ink. Still and calm.
float heightAt(vec2 u) { return fbm(u * 2.1 + vec2(1.3, 0.7)) + 0.25 * fbm(u * 5.0 + 9.0); }

void main() {
    // A fixed scale, so short rows get the same terrain as cards.
    vec2 u = pixel() / 210.0;
    float e = 1.0 / 210.0;
    float h0 = heightAt(u);
    vec2 grad = vec2(heightAt(u + vec2(e, 0.0)) - h0, heightAt(u + vec2(0.0, e)) - h0);
    float k = 16.0;
    float v = h0 * k;
    float distPx = (0.5 - abs(fract(v) - 0.5)) / max(length(grad) * k, 1e-4);
    float line = 1.0 - smoothstep(0.35, 1.05, distPx);
    float index = step(abs(mod(floor(v + 0.5), 5.0)), 0.5);

    vec3 ink = mix(color.rgb, base.rgb, mix(0.25, 0.1, onLight));
    vec3 c = base.rgb;
    c = mix(c, mix(base.rgb, color2.rgb, 0.5), (h0 - 0.45) * 0.18);   // faint relief
    c = mix(c, ink, line * mix(0.22, 0.5, index));
    emit(c);
}
