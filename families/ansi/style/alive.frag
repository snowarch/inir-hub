#version 440
// What moves in the wallpaper's cells: letters that rain, a swell, stars, or the sound as the height of every column; and
// the real picture under the pointer. It reads the cells already written, so a step costs two reads a pixel.
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float kind;       // 1 rain, 2 swell, 3 stars, 4 sound
    float amount;     // 0..1, how far in it is
    float time;
    float lens;       // pixels around the pointer, 0 for none
    vec2 box;
    vec2 cell;
    vec2 eye;         // the pointer, in pixels
    vec4 back;
    vec4 ink;
    vec4 s0; vec4 s1; vec4 s2; vec4 s3; vec4 s4; vec4 s5; vec4 s6; vec4 s7;
};
layout(binding = 1) uniform sampler2D cells;
layout(binding = 2) uniform sampler2D real;

float luma(vec3 c) { return dot(c, vec3(0.299, 0.587, 0.114)); }
float hash(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
vec3 lift(vec3 c) { return min(c * pow(max(luma(c), 0.03), -0.5) + 0.04, 1.0); }
// A letter of five by five dots, each of them whole pixels and twice as tall as wide.
float letter(int n, vec2 in_) {
    float unit = max(1.0, floor(cell.x / 6.0));
    vec2 size = vec2(unit, min(unit * 2.0, floor(cell.y / 6.0)));
    vec2 p = floor((in_ * cell - floor((cell - size * 5.0) * 0.5)) / size);
    if (p.x < 0.0 || p.x > 4.0 || p.y < 0.0 || p.y > 4.0) return 0.0;
    return float((n >> (4 - int(p.x) + 5 * int(p.y))) & 1);
}
float level(float x) {
    vec4 all[8] = vec4[8](s0, s1, s2, s3, s4, s5, s6, s7);
    float at = clamp(x, 0.0, 1.0) * 31.0;
    int a = int(at), b = min(a + 1, 31);
    return mix(all[a / 4][a % 4], all[b / 4][b % 4], fract(at));
}

void main() {
    vec2 px = qt_TexCoord0 * box;
    vec2 at = floor(px / cell);
    vec2 in_ = px / cell - at;
    vec2 middle = (at + 0.5) * cell;
    vec2 grid = ceil(box / cell);
    vec3 col = texture(cells, qt_TexCoord0).rgb;
    bool paper = luma(back.rgb) > 0.5;

    if (amount > 0.0) {
        vec3 whole = (texture(cells, (middle - vec2(0.0, cell.y * 0.25)) / box).rgb + texture(cells, (middle + vec2(0.0, cell.y * 0.25)) / box).rgb) * 0.5;
        if (kind < 1.5) {
            float lane = hash(vec2(at.x, 3.0));
            float length_ = mix(7.0, 24.0, hash(vec2(at.x, 7.0)));
            float span = grid.y + length_ + lane * 40.0;
            float behind = mod(floor(time * mix(5.0, 14.0, hash(vec2(at.x, 11.0))) + lane * span) - at.y, span);
            if (hash(vec2(at.x, 19.0)) < 0.55 && behind < length_) {
                float trail = 1.0 - behind / length_;
                int all[16] = int[16](8550478, 19208287, 4278244, 7612392, 12650165, 5214692, 12680255, 4271082, 32573888, 32043164, 15252014, 15521390, 14815620, 33044542, 18157905, 4347332);
                float mark = letter(all[int(hash(at + floor(time * 2.0 + hash(at) * 9.0) * 0.37) * 15.99)], in_);
                vec3 tint = paper ? mix(whole * 0.35, ink.rgb, 0.6) : mix(lift(whole), ink.rgb, 0.5);
                if (behind < 1.0) tint = paper ? ink.rgb * 0.5 : mix(ink.rgb, vec3(1.0), 0.6);
                col = mix(col, back.rgb, 0.45 * trail * amount);
                col = mix(col, tint, mark * pow(trail, 0.7) * amount);
            }
        } else {
        // On the picture itself: a dark cell is lit and a bright one is inked, whatever the theme.
        paper = luma(whole) > 0.55;
        vec3 ink = (luma(ink.rgb) < luma(back.rgb)) == paper ? ink.rgb : back.rgb;
        if (kind < 2.5) {
            float h = (sin(at.x * 0.06 + time * 0.9) + sin(at.y * 0.15 - time * 0.7) + sin(at.x * 0.035 + at.y * 0.1 + time * 0.5)) / 3.0;
            h = floor(h * 4.0 + 0.5) / 4.0 * amount;
            col = clamp(col * (1.0 + 0.55 * h) + (paper ? -0.05 : 0.09) * max(h, 0.0) * (paper ? vec3(1.0) : ink), 0.0, 1.0);
        } else if (kind < 3.5) {
            float seed = hash(at * 1.7 + 0.5);
            if (seed > 0.982) {
                float beat = pow(max(0.0, sin(time * mix(0.5, 1.5, hash(at + 9.0)) + hash(at + 3.0) * 6.283)), 3.0);
                int n = seed > 0.996 && beat > 0.6 ? 4357252 : seed > 0.989 && beat > 0.35 ? 145536 : 4096;
                vec3 tint = paper ? ink * 0.6 : mix(lift(whole), vec3(1.0), 0.55);
                col = mix(col, tint, letter(n, in_) * beat * amount);
            }
        } else {
            float up = grid.y - at.y;
            float tall = level((at.x + 0.5) / grid.x) * grid.y * 0.62;
            if (up <= tall) {
                float share = up / max(tall, 1.0);
                vec3 lit = paper ? col * 0.62 + ink * 0.12 : min(col * 1.55 + ink * 0.16, 1.0);
                if (up > tall - 1.0) lit = mix(lit, ink, 0.7);
                col = mix(col, lit, (0.45 + 0.55 * share) * amount);
            }
        }
        }
    }
    if (lens > 1.0 && distance(middle, eye) / lens + (hash(at) - 0.5) * 0.4 < 1.0) col = texture(real, qt_TexCoord0).rgb;
    fragColor = vec4(col, 1.0) * qt_Opacity;
}
