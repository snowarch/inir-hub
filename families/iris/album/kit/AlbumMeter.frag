#version 440
// A reading as light on black: a run of fine marks round a centre (kind 0) or columns of dots off a floor (kind 1). What is
// reached burns in the page's hue, hottest where the reading stands, and gives its light to the black round it; what is not
// is barely there. By day the same marks are ink on paper and nothing glows. Up to 32 levels ride in two matrices.
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    // xy: the whole box in pixels, z: the margin its light has round the drawing, w: 1 on paper.
    vec4 box;
    // x: kind, y: marks round (or columns), z: which one runs now (-1 none), w: how far the light reaches, in pixels.
    vec4 spec;
    // Round: centre xy, inner and outer radius. Columns: a dot's radius, the step up, 0, 0.
    vec4 pose;
    // Round: start and sweep (radians, from the top), half a mark's width, every how many a long one (0 none).
    vec4 turn;
    // How far it is, 0..1.
    float value;
    vec4 lead;
    vec4 hot;
    vec4 rest;
    mat4 levelsA;
    mat4 levelsB;
} u;

const float TAU = 6.28318531;
float levelOf(float i) {
    int n = int(i + 0.5);
    return n < 16 ? u.levelsA[n / 4][n % 4] : u.levelsB[(n - 16) / 4][n % 4];
}
// Adds one mark: its body over what is there, its light under it.
void mark(inout vec4 body, inout vec3 air, float d, float on, vec3 tone, float power) {
    float cover = clamp(0.5 - d, 0.0, 1.0);
    // Qt hands a colour over already multiplied by its alpha.
    vec4 own = mix(vec4(u.rest.rgb / max(u.rest.a, 0.001), u.rest.a), vec4(tone * power, 1.0), on);
    body = mix(body, vec4(own.rgb, 1.0) * own.a, cover * step(0.001, own.a));
    if (u.box.w < 0.5) air += tone * power * on * exp(-max(d, 0.0) / max(u.spec.w, 0.5));
}
void main() {
    vec2 p = qt_TexCoord0 * u.box.xy - u.box.z;
    vec4 body = vec4(0.0);
    vec3 air = vec3(0.0);
    float paper = u.box.w;
    if (u.spec.x < 0.5) {
        vec2 q = p - u.pose.xy;
        float r = length(q);
        float full = step(TAU - 0.01, u.turn.y);
        float n = u.spec.y;
        float da = u.turn.y / max(1.0, n - 1.0 + full);
        float a = mod(atan(q.x, -q.y) - u.turn.x + TAU * 2.0, TAU);
        // Past the end of an open arc the nearer end is the one to look at.
        if (full < 0.5 && a > u.turn.y + (TAU - u.turn.y) * 0.5) a -= TAU;
        float at = clamp(floor(a / da + 0.5), 0.0, full > 0.5 ? n : n - 1.0);
        float reach = u.value * n;
        for (int k = -1; k <= 1; k++) {
            float i = at + float(k);
            if (full < 0.5 && (i < 0.0 || i > n - 1.0)) continue;
            float th = a - i * da;
            float own = mod(i + n, n);
            float tall = u.turn.w > 0.5 && mod(own + 0.5, u.turn.w) < 1.0 ? (u.pose.w - u.pose.z) * 0.55 : 0.0;
            vec2 l = vec2(r * cos(th), r * sin(th));
            float d = length(vec2(max(max(u.pose.z - tall - l.x, l.x - u.pose.w), 0.0), l.y)) - u.turn.z;
            float on = clamp(reach - own, 0.0, 1.0);
            float age = clamp((reach - own) / max(reach, 1.0), 0.0, 1.0);
            vec3 tone = mix(u.lead.rgb, u.hot.rgb, (1.0 - paper) * pow(1.0 - age, 5.0) * 0.85);
            mark(body, air, d, on, tone, mix(1.0, mix(0.42, 1.0, pow(1.0 - age, 0.8)), 1.0 - paper));
        }
        air *= 0.34;
    } else {
        vec2 inner = u.box.xy - 2.0 * u.box.z;
        float stepX = inner.x / u.spec.y;
        float rows = max(1.0, floor(inner.y / u.pose.y));
        vec2 cell = floor(vec2(p.x / stepX, (inner.y - p.y) / u.pose.y));
        for (int j = -1; j <= 1; j++) for (int k = -1; k <= 1; k++) {
            vec2 c = cell + vec2(float(k), float(j));
            if (c.x < 0.0 || c.x > u.spec.y - 1.0 || c.y < 0.0 || c.y > rows - 1.0) continue;
            vec2 centre = vec2((c.x + 0.5) * stepX, inner.y - (c.y + 0.5) * u.pose.y);
            float d = length(p - centre) - u.pose.x;
            float level = levelOf(c.x) * rows;
            float on = level < 0.01 ? 0.0 : clamp(level - c.y + (c.y < 0.5 ? 1.0 : 0.0), 0.0, 1.0);
            float now = 1.0 - step(0.5, abs(c.x - u.spec.z));
            float top = clamp((c.y + 1.0) / max(level, 1.0), 0.0, 1.0);
            vec3 tone = mix(u.lead.rgb, u.hot.rgb, max(now, (1.0 - paper) * pow(top, 6.0) * 0.45));
            mark(body, air, d, on, tone, mix(1.0, mix(0.4, 1.0, top), (1.0 - paper) * (1.0 - now * 0.7)));
        }
        air *= 0.1;
    }
    float light = clamp(max(air.r, max(air.g, air.b)), 0.0, 1.0);
    vec4 lit = vec4(min(air, vec3(1.0)), light);
    fragColor = (body + lit * (1.0 - body.a)) * u.qt_Opacity;
}
