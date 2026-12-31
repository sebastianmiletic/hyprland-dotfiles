#version 440

layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;

layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float t;
    float sw;
    float sh;
    float radius;
    float gain;
    float palette;
    float customR;
    float customG;
    float customB;
};

const int PALETTE_CYAN = 0;
const int PALETTE_GOLD = 1;
const int PALETTE_WHITE = 2;
const int PALETTE_ROSE = 3;
const int PALETTE_VIOLET = 4;

float hash12(vec2 p) {
    vec3 p3 = fract(vec3(p.xyx) * 0.1031);
    p3 += dot(p3, p3.yzx + 33.33);
    return fract((p3.x + p3.y) * p3.z);
}

float sdRoundBox(vec2 p, vec2 b, float r) {
    vec2 q = abs(p) - b + r;
    return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r;
}

void main() {
    vec2 res = vec2(sw, sh);
    vec2 p = qt_TexCoord0 * res;
    vec2 rel = p - res * 0.5;

    // Signed distance to a rounded rectangle matching the screen edge.
    float d = sdRoundBox(rel, res * 0.5 - 1.0, radius);
    float e = -d;
    float inside = smoothstep(-0.75, 0.75, e);
    e = max(e, 0.0);

    float T = t;

    // Direction around the screen -> even flow along every edge.
    vec2 ndc = rel / (res * 0.5);
    float th = atan(ndc.y, ndc.x);

    // Living light: bright blobs, dim stretches and quick glints travel around the rim.
    float lobe = 0.5 + 0.5 * sin(th * 3.0 - T * 1.05 + 0.60 * sin(th * 2.0 + T * 0.50));
    float glint = 0.5 + 0.5 * sin(th * 7.0 + T * 1.55 + 1.30 * sin(th * 4.0 - T * 0.75));
    float counter = 0.5 + 0.5 * sin(th * 2.0 + T * 0.42 + 2.30);
    float energy = 0.28 + 0.56 * pow(lobe, 1.25) + 0.11 * glint + 0.08 * counter;
    energy = clamp(energy, 0.0, 1.05);

    float breathe = 0.92 + 0.08 * sin(T * 1.85 + 0.4);

    // Contained glow: tight halo only, nothing bleeds toward the middle of the screen.
    float sigmaH = 4.0 + 8.0 * energy;     // ~5..12 logical px
    float sigmaW = 11.0 + 17.0 * energy;   // ~16..28 logical px

    float core = exp(-pow((e - 1.5) / 2.1, 2.0)) * (0.34 + 0.66 * energy);
    float halo = exp(-e / sigmaH) * (0.26 + 0.74 * energy);
    float wide = exp(-e / sigmaW) * (0.34 + 0.66 * energy);

    // Faint liquid grain in the bloom
    float grain = 0.93 + 0.07 * sin(p.x * 0.085 + T * 2.6 + sin(p.y * 0.11 - T * 1.9) * 1.2);

    int pidx = int(palette + 0.5);
    vec3 deep, mid, hot, frost;
    if (pidx == 5) {
        vec3 baseCol = clamp(vec3(customR, customG, customB), 0.0, 1.0);
        float lum = max(baseCol.r, max(baseCol.g, baseCol.b));
        if (lum < 0.02) baseCol = vec3(0.85, 0.88, 0.92);
        deep  = baseCol * 0.40;
        mid   = baseCol * 0.84;
        hot   = mix(baseCol, vec3(1.0), 0.46);
        frost = mix(baseCol, vec3(1.0), 0.86);
    } else if (pidx == PALETTE_GOLD) {
        deep  = vec3(0.56, 0.27, 0.03);
        mid   = vec3(0.94, 0.66, 0.18);
        hot   = vec3(0.99, 0.84, 0.50);
        frost = vec3(1.00, 0.96, 0.88);
    } else if (pidx == PALETTE_WHITE) {
        deep  = vec3(0.50, 0.54, 0.60);
        mid   = vec3(0.80, 0.84, 0.89);
        hot   = vec3(0.92, 0.94, 0.97);
        frost = vec3(1.00, 1.00, 1.00);
    } else if (pidx == PALETTE_ROSE) {
        deep  = vec3(0.52, 0.08, 0.30);
        mid   = vec3(0.92, 0.34, 0.58);
        hot   = vec3(0.98, 0.64, 0.78);
        frost = vec3(1.00, 0.94, 0.96);
    } else if (pidx == PALETTE_VIOLET) {
        deep  = vec3(0.20, 0.09, 0.58);
        mid   = vec3(0.48, 0.36, 0.88);
        hot   = vec3(0.70, 0.62, 0.98);
        frost = vec3(0.94, 0.92, 1.00);
    } else {
        deep  = vec3(0.02, 0.26, 0.80);
        mid   = vec3(0.06, 0.72, 0.92);
        hot   = vec3(0.40, 0.92, 0.98);
        frost = vec3(0.90, 0.99, 1.00);
    }

    float hi = smoothstep(0.30, 1.00, energy);
    vec3 wideCol = mix(deep, mid, 0.24 + 0.66 * hi);
    vec3 haloCol = mix(deep, mid, 0.36 + 0.64 * hi);
    haloCol = mix(haloCol, hot, 0.55 * smoothstep(0.70, 1.04, energy));
    vec3 coreCol = mix(haloCol, frost, 0.22 + 0.76 * hi);

    vec3 col = vec3(0.0);
    col += wideCol * wide * 0.30 * grain;
    col += haloCol * halo * 0.54;
    col += coreCol * core * 1.00;

    col *= breathe * gain * 0.88;

    // Soften the palette a touch so it reads as light rather than neon pigment.
    col = mix(col, vec3(max(max(col.r, col.g), col.b)) * vec3(1.0, 0.98, 1.0), 0.06);

    // Premultiplied output, clamped so rgb never exceeds alpha.
    float alpha = clamp(max(max(col.r, col.g), col.b), 0.0, 1.0);
    col = min(col, vec3(alpha));

    // Tiny dither against 8-bit banding in the soft gradients.
    float dither = (hash12(p + vec2(floor(T * 30.0) * 13.0, 0.0)) - 0.5) * (1.6 / 255.0);
    col = max(col + dither * inside, 0.0);

    fragColor = vec4(col, alpha) * inside * qt_Opacity;
}
