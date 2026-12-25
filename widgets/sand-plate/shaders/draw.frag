#version 440
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix; float qt_Opacity;
    float corner;
    vec2 cells; vec2 area;
    vec4 plateDark; vec4 plateLit; vec4 sand0; vec4 sand1; vec4 sand2;
};
layout(binding = 1) uniform sampler2D sand;
float hash(vec2 p) { vec3 q = fract(p.xyx * vec3(.1031, .1030, .0973)); q += dot(q, q.yzx + 33.33); return fract((q.x + q.y) * q.z); }
vec4 at(vec2 c) { return any(lessThan(c, vec2(0.))) || any(greaterThanEqual(c, cells)) ? vec4(0.) : texture(sand, (c + .5) / cells); }
float heap(vec2 c) {                                     // how much sand lies around a place
    float s = 0.; for (int y = -1; y <= 1; ++y) for (int x = -1; x <= 1; ++x) s += at(c + vec2(x, y) * 1.0).r; return s / 9.;
}
void main() {
    vec2 px = qt_TexCoord0 * area, g = qt_TexCoord0 * cells, c = floor(g);
    vec2 uv = qt_TexCoord0; float lamp = .22 + .78 * exp(-dot((uv - vec2(.15, .1)) / vec2(.8, 1.), (uv - vec2(.15, .1)) / vec2(.8, 1.)));
    float brush = hash(vec2(floor(px.y * 1.5), 3.)) - .5;
    vec3 col = mix(plateDark.rgb, plateLit.rgb, lamp) * (1. + .07 * brush);
    float here = heap(c), lamps = heap(c + vec2(-3., -2.)), away = heap(c + vec2(3., 2.));
    col *= 1. - .62 * clamp(lamps - here * .35, 0., 1.);  // the pile's shadow, away from the lamp
    float top = -1.; vec3 n = vec3(0.); vec4 grain = vec4(0.);
    for (int y = -1; y <= 1; ++y) for (int x = -1; x <= 1; ++x) {
        vec2 k = c + vec2(x, y); vec4 s = at(k); if (s.r < .5) continue;
        vec2 o = k + .5 + (vec2(fract(s.b * 7.3), fract(s.b * 13.7)) - .5) * .5; float r = .50 + .34 * fract(s.b * 5.1);
        vec2 d = (g - o) / r; float q = 1. - dot(d, d);
        if (q <= 0.) { if (length(g - o - vec2(.45, .35)) < r && top < 0.) col *= .72; continue; }
        float z = sqrt(q) * r + s.b; if (z > top) { top = z; n = vec3(d, sqrt(q)); grain = s; }
    }
    if (top >= 0.) {
        vec3 l = normalize(vec3(-.70, -.45, .55)); float t = grain.g * 2.;
        vec3 paint = t < 1. ? mix(sand0.rgb, sand1.rgb, smoothstep(.25, .75, t)) : mix(sand1.rgb, sand2.rgb, smoothstep(.25, .75, t - 1.));
        float slope = clamp(1. + (away - lamps) * .75, .35, 1.45);  // a heap is bright on the lamp's side
        float lit = max(dot(n, l), 0.), glint = pow(max(dot(n, normalize(l + vec3(0., 0., 1.))), 0.), 30.);
        col = paint * (.82 + .30 * grain.b) * (.34 + 1.0 * lit * slope) * (.74 + .40 * lamp) + glint * .22 * slope;
    }
    vec2 e = abs(px - area * .5) - area * .5 + corner; float edge = length(max(e, 0.)) + min(max(e.x, e.y), 0.) - corner;
    float inside = clamp(.5 - edge / max(fwidth(edge), .001), 0., 1.);
    fragColor = vec4(clamp(col, 0., 1.) * inside, inside) * qt_Opacity;
}
