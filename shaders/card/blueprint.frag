// Blueprint: a technical drawing in white ink on deep blue paper, a dashed
// construction circle around the dial slowly turning while the timer runs.
float gridLine(float v, float step_) {
    return 1.0 - smoothstep(0.35, 1.15, abs(fract(v / step_ + 0.5) - 0.5) * step_);
}

void main() {
    vec2 p = pixel();
    vec3 paper = mix(vec3(0.05, 0.16, 0.34), color.rgb * 0.3 + vec3(0.02, 0.08, 0.2), 0.3);
    vec3 c = paper + (fbm(p / 70.0) - 0.5) * 0.05;
    vec3 ink = vec3(0.78, 0.9, 1.0);

    float minor = max(gridLine(p.x, 12.0), gridLine(p.y, 12.0));
    float major = max(gridLine(p.x, 60.0), gridLine(p.y, 60.0));
    c = mix(c, ink, minor * 0.09 + major * 0.2);

    vec2 ctr = vec2(dialX, dialY);
    vec2 d = p - ctr;
    float rr = length(d);
    float R = dialR * 1.18;
    float ang = atan(d.y, d.x) / TAU;
    float dash = step(0.45, fract(ang * 56.0 + time * 0.03 * energy));
    c = mix(c, ink, (1.0 - smoothstep(0.35, 1.1, abs(rr - R))) * dash * 0.45);
    // Ticks at the quarters, a crosshair's ends.
    float tick = (1.0 - smoothstep(0.35, 1.1, min(abs(d.x), abs(d.y)))) * step(R + 3.0, rr) * step(rr, R + 11.0);
    c = mix(c, ink, tick * 0.6);
    // A dimension line along the bottom.
    float dim = (1.0 - smoothstep(0.35, 1.1, abs(p.y - (h - 14.0)))) * step(w * 0.12, p.x) * step(p.x, w * 0.88);
    float stops = (1.0 - smoothstep(0.35, 1.1, min(abs(p.x - w * 0.12), abs(p.x - w * 0.88)))) * step(abs(p.y - (h - 14.0)), 4.0);
    c = mix(c, ink, max(dim, stops) * 0.35 * step(110.0, h));   // cards, not rows
    emit(c);
}
