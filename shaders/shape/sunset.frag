// Sunset: the sun crosses the sky as the time runs: bright day, a golden
// dusk, and night with stars when it is up. Hills in front.
vec3 sky3(vec3 a, vec3 b, vec3 c, float t) {
    return t < 0.6 ? mix(a, b, t / 0.6) : mix(b, c, (t - 0.6) / 0.4);
}

void main() {
    vec2 p = P();
    float R = 0.94;
    float d = length(p);
    float prog = 1.0 - clamp(level, 0.0, 1.0);

    vec3 top = sky3(vec3(0.38, 0.64, 0.98), vec3(0.3, 0.2, 0.55), vec3(0.03, 0.04, 0.12), prog);
    vec3 low = sky3(vec3(0.78, 0.9, 1.0), vec3(1.0, 0.56, 0.34), vec3(0.12, 0.08, 0.26), prog);
    vec3 c = mix(top, low, smoothstep(-0.9, 0.5, p.y));
    c = mix(c, c * 0.7 + color.rgb * 0.3, 0.22);

    // The sun on its arc, warming as it sets.
    float ang = mix(2.25, 0.12, prog);
    vec2 sun = vec2(0.0, 0.55) + vec2(cos(ang), -sin(ang)) * 0.92;
    vec3 sunCol = mix(vec3(1.0, 0.97, 0.82), vec3(1.0, 0.45, 0.2), smoothstep(0.3, 0.95, prog));
    float sd = length(p - sun);
    c += sunCol * exp(-sd * 4.0) * 0.35;
    c = mix(c, sunCol, fill(sd - 0.13));

    // Stars come out at night.
    float night = smoothstep(0.75, 0.98, prog);
    vec2 g = p * 9.0;
    vec2 id = floor(g);
    vec2 r = hash22(id);
    if (r.x > 0.8) {
        float sdist = length(fract(g) - 0.5 - (r - 0.5) * 0.6);
        float tw = 0.6 + 0.4 * sin(time * (1.0 + 2.0 * r.y) + r.x * TAU);
        c += vec3(1.0) * exp(-sdist * sdist * 900.0) * night * tw;
    }

    // Hills, darkening with the light.
    float shade = mix(1.0, 0.25, prog);
    float h1 = 0.42 + 0.07 * sin(p.x * 3.0 + 1.2) + 0.04 * sin(p.x * 7.3);
    float h2 = 0.6 + 0.06 * sin(p.x * 2.4 - 0.7) + 0.03 * sin(p.x * 9.0 + 2.0);
    vec3 far = mix(color.rgb, vec3(0.3, 0.45, 0.35), 0.5) * 0.75 * shade;
    vec3 near = mix(color.rgb, vec3(0.15, 0.3, 0.22), 0.6) * 0.55 * shade;
    c = mix(c, far, fill(h1 - p.y));
    c = mix(c, near, fill(h2 - p.y));

    vec4 col = paint(c, fill(d - R));
    col = over(col, paint(ink.rgb, fill(abs(d - R) - px() * 0.6) * 0.18));
    fragColor = col * qt_Opacity;
}
