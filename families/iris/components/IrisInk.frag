#version 440
// A glyph as Album prints one: a single ink, deep at its head and let into the page toward its foot, with a hair of light
// where its upper edges catch it. The side that runs off its card leaves by losing focus, never by a cut.
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    // Size and corner of the box, px; the glyph's em in the mask's own share.
    vec4 box;
    // Centre (shares of the box), em in px, turn.
    vec4 pose;
    // Which way it leaves (a direction), and from where to where along it, in ems from the centre.
    vec4 leave;
    vec4 head;
    vec4 foot;
    vec4 ground;
};
layout(binding = 1) uniform sampler2D mask;

float ink(vec2 p, float lod) { return textureLod(mask, p * box.w + 0.5, lod).a; }

void main() {
    vec2 at = qt_TexCoord0 * box.xy;
    vec2 p = (at - pose.xy * box.xy) / pose.z;
    float c = cos(pose.w), s = sin(pose.w);
    p = mat2(c, -s, s, c) * p;
    float gone = smoothstep(leave.z, leave.w, dot(p, leave.xy));
    float texel = 256.0 * box.w / pose.z;
    float a;
    if (gone < 0.004) {
        a = ink(p, max(0.0, log2(texel)));
    } else {
        float radius = 0.17 * gone;
        float lod = max(0.0, log2(max(texel, radius * 256.0 * box.w * 0.4)));
        float sum = 0.0, weight = 0.0;
        for (int i = 0; i < 24; i++) {
            float r = sqrt((float(i) + 0.5) / 24.0);
            float t = float(i) * 2.39996323;
            float w = exp(-1.7 * r * r);
            sum += w * ink(p + r * radius * vec2(cos(t), sin(t)), lod);
            weight += w;
        }
        a = sum / weight;
    }
    float edge = clamp(a - ink(p - vec2(0.0, 1.6 / pose.z), max(0.0, log2(texel))), 0.0, 1.0) * (1.0 - gone);
    vec4 tone = mix(head, foot, smoothstep(-0.42, 0.46, p.y));
    vec3 body = tone.rgb + 0.16 * edge;
    float alpha = a * tone.a * (1.0 - 0.5 * gone);
    vec2 q = abs(at - box.xy * 0.5) - box.xy * 0.5 + box.z;
    float inside = clamp(0.5 - (length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - box.z), 0.0, 1.0);
    vec4 under = vec4(ground.rgb, 1.0) * ground.a;
    vec4 over = vec4(clamp(body, 0.0, 1.0) * alpha, alpha);
    over.rgb += (fract(52.9829189 * fract(dot(gl_FragCoord.xy, vec2(0.06711056, 0.00583715)))) - 0.5) / 255.0 * over.a;
    fragColor = (over + under * (1.0 - over.a)) * inside * qt_Opacity;
}
