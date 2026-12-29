#version 440
// A notification that comes apart, or together: `a` goes from 1 (nothing left) to 0 (whole). See NoteShader.qml.
// Built with: qsb --glsl "100 es,120,150" --hlsl 50 --msl 12 -o note.frag.qsb note.frag
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float a;
    float mode;
    float side;
    vec4 hue;
    vec2 size;      // with the margin around the card
    float margin;
    float grain;    // smaller in the previews
};
layout(binding = 1) uniform sampler2D source;

float rand(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
float noise(vec2 p) {
    vec2 i = floor(p), f = fract(p);
    f = f * f * (3.0 - 2.0 * f);
    return mix(mix(rand(i), rand(i + vec2(1, 0)), f.x), mix(rand(i + vec2(0, 1)), rand(i + vec2(1, 1)), f.x), f.y);
}
vec4 at(vec2 p) {
    vec2 uv = p / size;
    if (uv.x < 0.0 || uv.y < 0.0 || uv.x > 1.0 || uv.y > 1.0) return vec4(0.0);
    return texture(source, uv);
}

void main() {
    vec2 p = qt_TexCoord0 * size;
    vec2 card = size - 2.0 * margin;
    vec2 in01 = (p - margin) / card;                          // 0 to 1 inside the card
    vec4 c = vec4(0.0);
    if (mode < 0.5) {                                         // burn
        float n = 0.65 * noise(p / (26.0 * grain)) + 0.35 * noise(p / (9.0 * grain));
        float d = 0.75 * n + 0.25 * clamp(in01.y, 0.0, 1.0) - (a * 1.24 - 0.14);
        c = at(p) * step(0.0, d);
        float heat = (1.0 - smoothstep(0.0, 0.13, d)) * step(0.001, a);
        vec3 fire = mix(vec3(1.0, 0.28, 0.05), vec3(1.0, 0.9, 0.45), 1.0 - smoothstep(0.0, 0.05, d));
        c.rgb = mix(c.rgb, fire * c.a, heat);
    } else if (mode < 1.5) {                                  // pixels
        float b = max(1.0, (1.0 + 26.0 * a) * grain);
        vec2 cell = floor(p / b);
        c = a < 0.02 ? at(p) : at((cell + 0.5) * b);
        c *= step(a * 1.1 - 0.05, rand(floor(p / (12.0 * grain))));
    } else if (mode < 2.5) {                                  // sand, blown from the side
        vec2 g = floor(p / (2.0 * grain)) * 2.0 * grain;
        float along = side > 0.0 ? in01.x : 1.0 - in01.x;
        float gone = clamp(a * 2.0 - (1.0 - clamp(along, 0.0, 1.0)) + 0.35 * (noise(p / (20.0 * grain)) - 0.5) * step(0.001, a), 0.0, 1.0);
        vec2 blown = vec2(side * 60.0, -34.0 * rand(g)) * gone * gone * grain;
        c = at(p - blown) * step(gone, rand(g + 3.0) * 0.98 + 0.01);
    } else if (mode < 3.5) {                                  // liquid
        vec2 q = p;
        q.x += sin(p.y / (13.0 * grain) + a * 16.0) * 26.0 * a * grain;
        q.y += sin(p.x / (34.0 * grain) + a * 11.0) * 16.0 * a * grain;
        c = at(q) * (1.0 - smoothstep(0.55, 1.0, a));
    } else if (mode < 4.5) {                                  // mosaic, each tile turning
        float b = 30.0 * grain;
        vec2 cell = floor(p / b), mid = (cell + 0.5) * b;
        float l = clamp(a * 1.7 - 0.7 * rand(cell), 0.0, 1.0);
        float k = l * 1.6, s = max(0.001, 1.0 - l);
        vec2 o = mat2(cos(k), sin(k), -sin(k), cos(k)) * (p - mid) / s;
        c = max(abs(o.x), abs(o.y)) <= b * 0.5 + 0.01 ? at(mid + o) : vec4(0.0);
        if (l >= 1.0) c = vec4(0.0);
    } else {                                                  // laser, that draws it from top to bottom
        float line = mix(size.y + 8.0, -8.0, a), d = line - p.y;
        c = at(p) * step(0.0, d);
        c.rgb = mix(c.rgb, hue.rgb * c.a, 0.8 * (1.0 - smoothstep(0.0, 26.0 * grain, d)) * step(0.0, d));
        float inside = step(0.0, in01.x) * step(in01.x, 1.0) * step(0.0, in01.y) * step(in01.y, 1.0);
        float beam = exp(-abs(d) / (2.2 * grain)) * inside * step(0.001, a) * step(a, 0.999);
        c = max(c, vec4(mix(hue.rgb, vec3(1.0), 0.5) * beam, beam));
    }
    fragColor = c * qt_Opacity;
}
