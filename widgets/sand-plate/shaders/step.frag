#version 440
// One moment of shaking. A texel is one grain's place: r = a grain is here, g = its colour, b = its size.
// Places swap in pairs, so no grain is ever made or lost.
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix; float qt_Opacity;
    float seeding; float tick; float shake; float blend;
    vec2 cells; vec4 hopA; vec4 hopB; vec4 plateA; vec4 plateB;
    float drawn; float quota; float corner; float fill;
};
layout(binding = 1) uniform sampler2D sand;
layout(binding = 2) uniform sampler2D drawing;
const float PI = 3.14159265;
float hash(vec3 p) { p = fract(p * vec3(.1031, .1030, .0973)); p += dot(p, p.yzx + 33.33); return fract((p.x + p.y) * p.z); }
float mode(vec2 u, vec4 k) {
    u = u * k.w + .5;
    return cos(k.x * PI * u.x) * cos(k.y * PI * u.y) + k.z * cos(k.y * PI * u.x) * cos(k.x * PI * u.y);
}
float still(vec2 c) {                                    // how hard the plate shakes here
    vec2 u = (c + .5 - cells * .5) / sqrt(cells.x * cells.y);
    return abs(mix(mode(u, plateA), mode(u, plateB), blend));
}
vec4 at(vec2 c) { return texture(sand, (c + .5) / cells); }
// How badly a grain wants to leave a place. With a drawing, as many grains as its lines need go there; the rest go to
// the plate's rim, so they leave the drawing clear.
float pull(vec2 c, vec4 v) {
    if (v.r < .5) return 0.;
    if (drawn < .5) return still(c);
    if (v.b < quota) { float d = texture(drawing, (c + .5) / cells).r; return d * d * 1.6; }
    vec2 e = abs(c + .5 - cells * .5) - cells * .5 + corner;
    return abs(length(max(e, 0.)) + min(max(e.x, e.y), 0.) - corner) / sqrt(cells.x * cells.y);
}
vec2 partner(vec2 c, vec4 hop) {
    float s = abs(hop.x) > .5 ? abs(hop.x) : abs(hop.y), v = abs(hop.x) > .5 ? c.x : c.y;
    float side = mod(floor((v + hop.z) / s), 2.) < .5 ? 1. : -1.;
    if ((abs(hop.x) > .5 ? hop.x : hop.y) < 0.) side = side > 0. ? 1. : -1.;
    vec2 d = abs(hop.x) > .5 ? hop.xy * sign(hop.x) : hop.xy * sign(hop.y);
    return c + d * side;
}
bool inside(vec2 c) { return all(greaterThanEqual(c, vec2(0.))) && all(lessThan(c, cells)); }
bool swaps(vec2 a, vec2 b, vec4 va, vec4 vb, float salt) {
    bool ga = va.r > .5, gb = vb.r > .5;
    if (!inside(b) || (!ga && !gb) || (ga && gb && drawn < .5)) return false;
    float before = pull(a, va) + pull(b, vb), after = pull(b, va) + pull(a, vb);
    float p = drawn > .5 ? shake * (after < before ? min(1., .3 + 4. * before) : after < before + 6e-4 && ga != gb ? .4 : (.02 + .14 * shake) * exp((before - after) * 130.))
        : shake * min(1., .10 + 1.1 * before) * (after < before ? 1. : .16 * min(1., before * 1.5));
    return hash(vec3(min(a, b) + max(a, b) * .37, tick + salt)) < p;
}
vec4 once(vec2 c, vec4 hop, float salt) {
    vec2 q = partner(c, hop); vec4 a = at(c), b = at(q);
    return swaps(c, q, a, b, salt) ? b : a;
}
void main() {
    vec2 c = floor(qt_TexCoord0 * cells);
    if (seeding > .5) {
        float r = hash(vec3(c, 7.)), d = (c.x / cells.x * .75 + c.y / cells.y * .65) / 1.4;
        fragColor = r < fill ? vec4(1., clamp(d + (hash(vec3(c, 3.)) - .5) * .35, 0., 1.), hash(vec3(c, 5.)), 1.) : vec4(0., 0., 0., 1.);
        return;
    }
    vec2 q = partner(c, hopB); vec4 a = once(c, hopA, 0.);
    if (!inside(q)) { fragColor = a; return; }
    vec4 b = once(q, hopA, 0.);
    fragColor = swaps(c, q, a, b, 51.) ? b : a;
}
