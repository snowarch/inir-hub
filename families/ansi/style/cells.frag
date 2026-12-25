#version 440
// A picture written in character cells: half blocks, braille, letters or shades, in its own colours, in the terminal's
// sixteen, or in one ink. `resolve` clears it back into the real picture, cell by cell, from `eye` outwards.
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float kind;       // 0 picture, 1 half blocks, 2 braille, 3 letters, 4 shades
    float colours;    // 0 its own, 1 the sixteen, 2 one ink
    float resolve;    // 0..1
    vec2 box;
    vec2 cell;
    vec2 eye;         // where it clears from, 0..1
    vec2 crop;        // the part of the source shown
    vec4 back;
    vec4 ink;
    vec4 c1; vec4 c2; vec4 c3; vec4 c4; vec4 c5; vec4 c6; vec4 c7; vec4 c8;
    float see;        // 1 leaves what the source leaves clear
};
layout(binding = 1) uniform sampler2D source;

float luma(vec3 c) { return dot(c, vec3(0.299, 0.587, 0.114)); }
float hash(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
vec3 look(vec2 px) {
    vec2 uv = clamp(px / box, 0.0, 1.0);
    return texture(source, (uv - 0.5) * crop + 0.5).rgb;
}
vec4 whole4(vec2 from, vec2 size) {
    vec4 sum = vec4(0.0);
    for (int y = 0; y < 3; y++)
        for (int x = 0; x < 3; x++) {
            vec2 uv = clamp((from + size * (vec2(x, y) + 0.5) / 3.0) / box, 0.0, 1.0);
            sum += texture(source, (uv - 0.5) * crop + 0.5);
        }
    return sum / 9.0;
}
vec3 area(vec2 from, vec2 size) {
    return (look(from + size * vec2(0.25, 0.25)) + look(from + size * vec2(0.75, 0.25))
        + look(from + size * vec2(0.25, 0.75)) + look(from + size * vec2(0.75, 0.75))) * 0.25;
}
float bayer(vec2 p) {
    vec2 a = mod(p, 4.0);
    float x = a.x, y = a.y;
    float v = mod(floor(x) + floor(y) * 2.0 + floor(x * 0.5) * 3.0 + floor(y * 0.5) * 5.0, 16.0);
    return (v + 0.5) / 16.0;
}
vec3 nearest(vec3 c) {
    vec3 pick = back.rgb;
    float best = distance(c, back.rgb);
    vec4 all[8] = vec4[8](c1, c2, c3, c4, c5, c6, c7, c8);
    for (int i = 0; i < 8; i++) {
        float d = distance(c, all[i].rgb);
        if (d < best) { best = d; pick = all[i].rgb; }
    }
    return pick;
}
vec3 tone(vec3 c, vec2 at) {
    if (colours < 0.5) return c;
    if (colours < 1.5) return nearest(c + (bayer(at) - 0.5) * 0.22);
    float l = luma(c);
    return mix(back.rgb, ink.rgb, clamp(l * 1.15, 0.0, 1.0));
}
// Letters of five by five dots, packed in an int, by how much ink they carry.
float letter(int n, vec2 p) {
    p = floor(p * vec2(-5.0, 5.0) + vec2(5.0, 0.0));
    if (p.x < 0.0 || p.x > 4.0 || p.y < 0.0 || p.y > 4.0) return 0.0;
    int b = int(p.x) + 5 * int(p.y);
    return float((n >> b) & 1);
}

void main() {
    vec2 px = qt_TexCoord0 * box;
    vec2 at = floor(px / cell);
    vec2 from = at * cell;
    vec2 in_ = (px - from) / cell;
    vec3 real = look(px);
    vec3 col = real;
    bool light = luma(back.rgb) > 0.5;

    if (see > 0.5) {
        bool halves = kind > 0.5 && kind < 1.5;
        vec2 size = halves ? vec2(cell.x, cell.y * 0.5) : cell;
        vec2 unit = halves ? vec2(at.x, at.y * 2.0 + step(0.5, in_.y)) : at;
        vec4 s = whole4(unit * size, size);
        vec3 own = s.a > 0.01 ? s.rgb / s.a : back.rgb;
        vec3 mark = colours > 1.5 ? ink.rgb : colours > 0.5 ? nearest(own) : own;
        // Half blocks are on or off: an icon in cells has no half-lit edge.
        float cover = halves ? step(0.4, s.a) : s.a;
        if (kind > 1.5 && kind < 2.5) {
            vec2 grid = vec2(2.0, 4.0);
            vec2 dot_ = floor(in_ * grid);
            vec2 part = cell / grid;
            float a = whole4(from + dot_ * part, part).a;
            cover = a > 0.4 ? clamp(min(part.x, part.y) * 0.42 - length(px - (from + (dot_ + 0.5) * part)) + 0.5, 0.0, 1.0) : 0.0;
        } else if (kind > 2.5 && kind < 3.5) {
            float l = s.a * mix(0.5, 1.0, luma(own));
            int n = l > 0.8 ? 11512810 : l > 0.62 ? 13199452 : l > 0.46 ? 15252014 : l > 0.32 ? 15255086 : l > 0.18 ? 332772 : l > 0.06 ? 4096 : 0;
            cover = letter(n, (in_ - vec2(0.08, 0.2)) / vec2(0.84, 0.6));
        } else if (kind > 3.5) {
            vec2 q = floor(px / max(1.0, floor(cell.x / 8.0)));
            float m = mod(q.x + q.y, 2.0);
            cover = s.a > 0.8 ? 1.0 : s.a > 0.5 ? (m < 0.5 || mod(q.x, 2.0) < 0.5 ? 1.0 : 0.0) : s.a > 0.25 ? m : 0.0;
        } else if (kind < 0.5) {
            s = texture(source, (qt_TexCoord0 - 0.5) * crop + 0.5);
            fragColor = s * qt_Opacity;
            return;
        }
        vec4 cells = vec4(mark * cover, cover);
        vec4 sharp = texture(source, (qt_TexCoord0 - 0.5) * crop + 0.5);
        float far = length((at + 0.5) * cell / box - eye);
        float turn = resolve > 0.0 ? step(0.5, clamp((resolve * 2.2 - far) * 1.6 + (hash(at) - 0.5) * 0.5, 0.0, 1.0)) : 0.0;
        fragColor = mix(cells, sharp, turn) * qt_Opacity;
        return;
    }

    if (kind > 0.5 && kind < 1.5) {
        vec2 size = vec2(cell.x, cell.y * 0.5);
        vec2 half_ = vec2(at.x, at.y * 2.0 + step(0.5, in_.y));
        col = tone(area(half_ * size, size), half_);
    } else if (kind < 2.5 && kind > 1.5) {
        vec2 grid = vec2(2.0, 4.0);
        vec2 dot_ = floor(in_ * grid);
        vec2 size = cell / grid;
        vec3 here = look(from + (dot_ + 0.5) * size);
        vec3 whole = area(from, cell);
        float l = luma(here);
        float need = 0.12 + 0.76 * bayer(at * grid + dot_);
        bool lit = light ? l < 1.0 - need * 0.9 : l > need * 0.9;
        float r = min(size.x, size.y) * 0.42;
        float d = length(px - (from + (dot_ + 0.5) * size));
        vec3 mark = tone(light ? whole * 0.75 : min(whole * 1.35 + 0.05, 1.0), at);
        col = mix(back.rgb, mark, lit ? clamp(r - d + 0.5, 0.0, 1.0) : 0.0);
    } else if (kind > 2.5 && kind < 3.5) {
        vec3 whole = area(from, cell);
        float l = light ? 1.0 - luma(whole) : luma(whole);
        l = clamp(l * 1.12 + (hash(at) - 0.5) * 0.04, 0.0, 1.0);
        int n = 0;
        if (l > 0.10) n = 4096;      // .
        if (l > 0.20) n = 65600;     // :
        if (l > 0.30) n = 332772;    // *
        if (l > 0.42) n = 15255086;  // o
        if (l > 0.54) n = 23385164;  // &
        if (l > 0.66) n = 15252014;  // 8
        if (l > 0.78) n = 13199452;  // @
        if (l > 0.90) n = 11512810;  // #
        vec2 q = (in_ - vec2(0.08, 0.2)) / vec2(0.84, 0.6);
        vec3 mark = tone(light ? whole * 0.7 : min(whole * 1.4 + 0.06, 1.0), at);
        col = mix(back.rgb, mark, letter(n, q));
        if (colours < 0.5) col = mix(col, whole, 0.16);
    } else if (kind > 3.5) {
        vec3 whole = area(from, cell);
        float l = light ? 1.0 - luma(whole) : luma(whole);
        float step_ = floor(l * 4.99);
        vec2 q = floor(px / max(1.0, floor(cell.x / 8.0)));
        float m = mod(q.x + q.y, 2.0);
        float on = step_ < 0.5 ? 0.0 : step_ < 1.5 ? (m < 0.5 && mod(q.x, 2.0) < 0.5 ? 1.0 : 0.0) : step_ < 2.5 ? m : step_ < 3.5 ? (m < 0.5 || mod(q.x, 2.0) < 0.5 ? 1.0 : 0.0) : 1.0;
        col = mix(back.rgb, tone(light ? whole * 0.8 : min(whole * 1.25 + 0.04, 1.0), at), on);
    }

    if (resolve > 0.0) {
        float far = length((at + 0.5) * cell / box - eye);
        float turn = clamp((resolve * 2.2 - far) * 1.6 + (hash(at) - 0.5) * 0.5, 0.0, 1.0);
        col = mix(col, real, step(0.5, turn));
    }
    fragColor = vec4(col, 1.0) * qt_Opacity;
}
