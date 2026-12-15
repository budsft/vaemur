// Forest: ridges of pines fading into mist, light falling between them, and
// fireflies. The mist drifts and the fireflies wander while the timer runs.

// Coverage of a ridge of pines at q (x in card units, y 0..1 from the
// foot): the ground, and two interleaved rows of trees standing on it. `hu`
// is the card's height in those units.
float pines(vec2 q, float seed, float size, float base, float hu, float aa) {
    float cover = 0.0;
    float ground = base + 0.06 * sin(q.x * 2.1 + seed * 3.0);
    cover = 1.0 - smoothstep(-aa, aa, (q.y - ground - 0.02 * noise(vec2(q.x * 9.0, seed))) * hu);
    for (int k = 0; k < 2; k++) {
        float gx = q.x / size + float(k) * 0.5 + seed * 7.3;
        for (int j = -1; j <= 1; j++) {
            float cell = floor(gx) + float(j);
            float r = hash11(cell + float(k) * 57.0 + seed * 13.0);
            if (r < 0.18) continue;                                   // a clearing
            float trunk = (cell + 0.5 + (hash11(cell * 1.9 + seed) - 0.5) * 0.5 - gx) * size;
            float dx = abs(trunk);
            float tall = size * (1.9 + 1.9 * r);
            float foot = base + 0.06 * sin((q.x + trunk) * 2.1 + seed * 3.0) - 0.02;
            float v = 1.0 - (q.y - foot) * hu / tall;                 // 0 tip, 1 foot
            if (v < -0.05) continue;
            // Boughs: each tier flares toward its foot, drooping outward.
            float tier = fract(v * (5.0 + 3.0 * r) - dx / size * 0.9);
            float wide = size * 0.52 * (0.04 + 0.96 * clamp(v, 0.0, 1.0)) * (0.5 + 0.5 * tier);
            wide *= 0.9 + 0.2 * noise(vec2(q.y * hu * 90.0 / (size * 10.0), cell));
            cover = max(cover, (1.0 - smoothstep(wide - aa, wide + aa, dx)) * step(0.0, v));
        }
    }
    return cover;
}

void main() {
    vec2 p = pixel();
    float unit = min(w, h);
    vec2 q = vec2(p.x / unit, 1.0 - p.y / h);
    float t = time;
    float sat = max(color.r, max(color.g, color.b)) - min(color.r, min(color.g, color.b));
    float own = smoothstep(0.08, 0.4, sat);

    vec3 sky = mix(vec3(0.38, 0.56, 0.50), vec3(0.11, 0.25, 0.26), smoothstep(0.35, 1.0, q.y));
    vec3 mist = mix(vec3(0.50, 0.66, 0.57), color.rgb, 0.22 * own);
    vec3 dark = mix(vec3(0.015, 0.06, 0.05), color.rgb * 0.07, 0.4 * own);
    vec3 c = mix(sky, mist, 0.25);

    // A low sun behind the trees.
    vec2 sun = vec2(0.74 * w / unit, 0.80);
    float ds = length((q - sun) * vec2(1.0, h / unit));
    vec3 glow = mix(vec3(1.0, 0.90, 0.64), mix(color.rgb, vec3(1.0), 0.5), 0.3 * own);
    c += glow * (exp(-ds * 3.2) * 0.42 + exp(-ds * 14.0) * 0.25);

    float hu = h / unit;
    float aa = 0.8 / unit;
    for (int L = 0; L < 4; L++) {
        float f = float(L);
        float in_ = pines(vec2(q.x + f * 1.37, q.y), f + 1.0, mix(0.075, 0.26, f / 3.0), mix(0.40, -0.10, f / 3.0), hu, aa);
        vec3 tree = mix(mix(mist, dark, 0.38), dark, f / 3.0);
        // Mist pooling at each ridge's feet.
        float bank = fbm(vec2(q.x * 2.2 - t * 0.02 * (1.0 + f * 0.6) + f * 9.0, q.y * 4.0));
        float low = smoothstep(0.34, 0.0, q.y - mix(0.22, -0.16, f / 3.0));
        tree = mix(tree, mist * 0.75, low * bank * mix(0.85, 0.35, f / 3.0));
        c = mix(c, tree, in_);
    }

    // Shafts of light leaning down from the sun.
    vec2 ray = q - sun;
    float ang = atan(ray.x, -ray.y);
    float shafts = noise(vec2(ang * 9.0 + t * 0.03, 2.0)) * noise(vec2(ang * 21.0 - t * 0.04, 7.0));
    c += glow * shafts * exp(-ds * 1.5) * 0.35 * smoothstep(0.0, 0.2, sun.y - q.y);

    for (int i = 0; i < 9; i++) {
        float f = float(i);
        vec2 at = vec2(hash11(f + 2.0) + 0.06 * sin(t * (0.25 + 0.2 * hash11(f)) + f * 2.0),
                       0.56 + 0.4 * hash11(f + 21.0) + 0.03 * sin(t * 0.43 + f * 5.0)) * vec2(w, h);
        float d = length(p - at) / unit;
        float wink = smoothstep(-0.2, 0.9, sin(t * (0.8 + 0.7 * hash11(f + 8.0)) + f * 4.1));
        c += vec3(0.95, 1.0, 0.5) * (exp(-d * d * 60000.0) + exp(-d * 55.0) * 0.3) * wink;
    }
    c *= 1.0 - 0.45 * smoothstep(0.55, 1.0, q.y);       // the name reads on dark
    c = mix(c, c * 0.38, dialLens(0.95) * 0.75);
    emit(c * (1.0 - 0.5 * rowText()));
}
