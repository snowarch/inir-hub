#version 440
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    vec2 box;
    float level;
    float ticks;
    float lead;
    float lift;
    float needle;
    float unit;
    float px;
    vec4 trackColor;
    vec4 tickColor;
    vec4 fillColor;
    vec4 thumbColor;
};

float roundMask(vec2 p, vec2 center, float radius) {
    float d = length(p - center) - radius;
    return 1.0 - smoothstep(-px * 0.5, px * 0.5, d);
}

vec4 over(vec4 back, vec4 front, float mask) {
    return front * mask + back * (1.0 - front.a * mask);
}

void main() {
    vec2 p = qt_TexCoord0 * box;
    float y = box.y * 0.5;
    float end = box.x - lead;
    float at = mix(lead, end, level);
    float gap = (end - lead) / ticks;
    float n = clamp(floor((p.x - lead) / gap + 0.5), 0.0, ticks);
    float x = lead + n * gap;
    float stem = (mod(n, ticks * 0.25) < 0.5 ? 3.3 : 1.8) * unit;
    float mark = roundMask(p, vec2(x, clamp(p.y, y - stem, y + stem)), 0.65 * unit);
    float hasFill = step(0.0001, level);
    vec4 color = mix(tickColor, fillColor * 0.68, hasFill * step(x, at)) * mark;

    float rail = (1.65 + 0.5 * lift) * unit;
    color = over(color, trackColor, roundMask(p, vec2(clamp(p.x, lead, end), y), rail));
    color = over(color, fillColor, roundMask(p, vec2(clamp(p.x, lead, at), y), rail) * hasFill);

    float thumb = roundMask(p, vec2(at, y), (4.2 + 0.9 * lift) * unit) * needle;
    fragColor = over(color, thumbColor, thumb) * qt_Opacity;
}
