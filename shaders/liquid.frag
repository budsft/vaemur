#version 440
// A disc filled with wavy liquid up to `level`.
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    vec4 color;    // premultiplied
    float level;   // 0..1 fill height
    float phase;   // wave phase, radians
    float size;    // px
};

void main() {
    vec2 uv = qt_TexCoord0;
    vec2 p = (uv - 0.5) * size;
    float disc = 1.0 - smoothstep(-0.75, 0.75, length(p) - size * 0.5 + 1.0);
    float y = 1.0 - uv.y;
    float wave = 0.025 * sin(uv.x * 9.0 + phase) + 0.015 * sin(uv.x * 17.0 - phase * 1.7);
    float surface = level + wave * (1.0 - abs(level - 0.5) * 1.2);
    float fill = 1.0 - smoothstep(surface - 0.006, surface + 0.006, y);
    // Lighter crest along the surface line.
    float crest = exp(-pow((y - surface) * size * 0.25, 2.0)) * 0.35;
    float depth = 0.55 + 0.45 * (1.0 - y);
    vec4 c = color * (fill * depth) + color * crest * step(0.001, level);
    fragColor = c * disc * qt_Opacity;
}
