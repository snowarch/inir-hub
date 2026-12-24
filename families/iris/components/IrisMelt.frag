#version 440
// A picture that goes out of focus on its way into the page: sharp where it is looked at, then softer, then only its
// colour, then the page. The blur leads and the colour follows, so no line shows where the picture stops.
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    // Size of the item, px; the longest blur, px; the texture's texels a pixel.
    vec4 size;
    // The way out (a direction), and where it begins and ends along it, 0..1 of the item.
    vec4 leave;
    vec4 ground;
    // The corner it keeps, px.
    float corner;
};
layout(binding = 1) uniform sampler2D source;

void main() {
    vec2 uv = qt_TexCoord0;
    float at = dot(uv - 0.5, leave.xy) / (abs(leave.x) + abs(leave.y)) + 0.5;
    float t = clamp((at - leave.z) / max(0.001, leave.w - leave.z), 0.0, 1.0);
    if (t >= 1.0) { fragColor = vec4(0.0); return; }
    vec3 c;
    float soft = smoothstep(0.0, 0.75, t);
    if (soft <= 0.001) {
        c = texture(source, uv).rgb;
    } else {
        float radius = 0.5 + soft * size.z;
        vec2 span = radius / size.xy;
        float lod = max(0.0, log2(max(1.0, radius * size.w * 0.42)));
        vec3 sum = vec3(0.0);
        float weight = 0.0;
        for (int i = 0; i < 24; i++) {
            float r = sqrt((float(i) + 0.5) / 24.0);
            float a = float(i) * 2.39996323;
            float w = exp(-1.8 * r * r);
            // Mirrored at the edge: a clamped one drags its last row of pixels across the blur.
            vec2 q = clamp(1.0 - abs(mod(uv + r * span * vec2(cos(a), sin(a)), 2.0) - 1.0), 0.002, 0.998);
            sum += w * textureLod(source, q, lod).rgb;
            weight += w;
        }
        c = sum / weight;
    }
    // Each channel at its own pace, the page's strongest first when it is lighter than the picture and last when it is
    // darker: black goes into cream through its brown, never through grey.
    float gone = smoothstep(0.06, 0.94, t);
    vec3 lag = max(ground.r, max(ground.g, ground.b)) - ground.rgb;
    float up = clamp((dot(ground.rgb - c, vec3(0.299, 0.587, 0.114))) * 2.0, -1.0, 1.0);
    c = mix(c, ground.rgb, pow(vec3(gone), 1.0 + up * lag * 6.5));
    float alpha = 1.0 - smoothstep(0.7, 1.0, t);
    c += (fract(52.9829189 * fract(dot(gl_FragCoord.xy, vec2(0.06711056, 0.00583715)))) - 0.5) / 255.0;
    vec2 q = abs(uv - 0.5) * size.xy - size.xy * 0.5 + corner;
    float inside = clamp(0.5 - (length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - corner), 0.0, 1.0);
    fragColor = vec4(clamp(c, 0.0, 1.0) * alpha, alpha) * (inside * qt_Opacity);
}
