#version 440

layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;

layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    vec4 uMeta;   // x: time (s), y: mode (0 tame, 1 vivid, 2 fade, 3 plain, 4 waves), z: light strength, w: motion
    vec4 uLight;  // xy: cursor in 0..1 (y down), zw: size in logical px
    vec4 uShape;  // x: corner radius px, y: reserved, z: motion speed, w: reserved
    vec4 uTint;   // rgb: contour line colour in sRGB 0..1, a: 1
};

float hash21(vec2 p) {
    p = fract(p * vec2(234.34, 435.345));
    p += dot(p, p + 34.23);
    return fract(p.x * p.y);
}

float vnoise(vec2 p) {
    vec2 i = floor(p);
    vec2 f = fract(p);
    vec2 u = f * f * (3.0 - 2.0 * f);
    float a = hash21(i);
    float b = hash21(i + vec2(1.0, 0.0));
    float c = hash21(i + vec2(0.0, 1.0));
    float d = hash21(i + vec2(1.0, 1.0));
    return mix(mix(a, b, u.x), mix(c, d, u.x), u.y);
}

// Three octaves are enough for the soft fields and cost less than four.
float fbm(vec2 p) {
    float v = 0.0;
    float a = 0.52;
    mat2 m = mat2(1.62, 1.18, -1.18, 1.62);
    for (int i = 0; i < 3; i++) {
        v += a * vnoise(p);
        p = m * p + vec2(11.7, 5.3);
        a *= 0.5;
    }
    return v;
}

float denorm(float v) {
    return clamp(v / 0.83, 0.0, 1.0);
}

// Wild field: the original busy double-warped topography.
float topo(vec2 p, vec2 drift) {
    vec2 q = vec2(fbm(p + drift), fbm(p + vec2(5.2, 1.3) - drift * 0.8));
    vec2 r = vec2(fbm(p + 2.2 * q + vec2(1.7, 9.2) + drift * 0.6),
                  fbm(p + 2.2 * q + vec2(8.3, 2.8) - drift * 0.5));
    return denorm(fbm(p + 2.4 * r));
}

// Tame field: one gentle domain warp, broad smooth shapes.
float tameField(vec2 q, vec2 drift) {
    vec2 w = vec2(fbm(q * 0.70 + drift * 0.60),
                  fbm(q * 0.70 + vec2(5.2, 1.3) - drift * 0.50));
    return denorm(fbm(q * 0.78 + 0.85 * w + vec2(1.7, 9.2) + drift * 0.40));
}

// Soft round gradient patch: bright core that falls off smoothly to zero at r = 1.
float softPatch(vec2 p, vec2 c, float rx, float ry) {
    vec2 d = (p - c) / vec2(max(rx, 0.001), max(ry, 0.001));
    float s = 1.0 - smoothstep(0.0, 1.0, length(d));
    return s * s;
}

void main() {
    vec2 uv = qt_TexCoord0;
    vec2 res = max(uLight.zw, vec2(1.0));
    float aspect = res.x / res.y;
    float speed = clamp(uShape.z, 0.05, 4.0);
    float t = uMeta.x * clamp(uMeta.w, 0.0, 1.0) * speed;
    int mode = int(uMeta.y + 0.5);
    float lightOn = clamp(uMeta.z, 0.0, 1.0);
    vec3 tint = max(uTint.rgb, vec3(0.0));

    vec2 cuv = (uv - 0.5) * vec2(aspect, 1.0);
    vec2 p = cuv * 2.2;

    // ——— Cursor: a clean round light pool. It never bends or moves the field. ———
    vec2 lp = (uLight.xy - 0.5) * vec2(aspect, 1.0) * 2.2;
    vec2 d = p - lp;
    float r2 = dot(d, d);
    float core = exp(-r2 / (2.0 * 0.40 * 0.40));
    float halo = exp(-r2 / (2.0 * 1.05 * 1.05));
    float pool = core + 0.32 * halo;

    vec3 hot = mix(tint, vec3(0.94, 0.94, 0.94), 0.55);
    float e = lightOn * pool;

    vec3 col;

    if (mode == 0) {
        // ——— Tame — calm, wide contours on a neutral charcoal field ———
        vec2 drift = vec2(t * 0.012, -t * 0.008);
        float h = clamp(tameField(p, drift), 0.0, 1.0);

        // 5-6 soft contour bands across the visible elevation range.
        float k = (h - 0.30) * 14.0;
        float g = abs(fract(k + 0.5) - 0.5);
        float line = 1.0 - smoothstep(0.0, max(0.036, fwidth(k) * 1.1), g);
        float elev = smoothstep(0.32, 0.72, h);

        col = mix(vec3(0.034, 0.034, 0.034), vec3(0.055, 0.055, 0.055), elev * 0.70);
        col += tint * 0.010 * elev;
        col += vec3(0.008, 0.008, 0.008) * (0.35 + 0.65 * fbm(cuv * 0.8 + vec2(3.1, 1.7) + t * 0.005));

        // Contours stay visible without hover; the pointer adds a soft lift.
        col += tint * line * (0.150 + 0.110 * elev);

        col += tint * e * 0.055;
        col += tint * line * e * (0.34 * core + 0.10 * halo);
        col += hot * core * lightOn * 0.028;
    } else if (mode == 1) {
        // ——— Wild — the original busy look, in the chosen colour ———
        float h = topo(p, vec2(t * 0.016, -t * 0.011));
        float k = h * 8.0;
        float g = abs(fract(k + 0.5) - 0.5);
        float line = 1.0 - smoothstep(0.0, max(0.040, fwidth(k) * 1.1), g);

        float k2 = h * 23.0;
        float g2 = abs(fract(k2 + 0.5) - 0.5);
        float micro = 1.0 - smoothstep(0.0, max(0.085, fwidth(k2) * 1.1), g2);

        float elev = smoothstep(0.24, 0.80, h);
        col = mix(vec3(0.034, 0.034, 0.034), vec3(0.052, 0.052, 0.052), elev * 0.70);
        col += vec3(0.008, 0.008, 0.008) * (0.35 + 0.65 * fbm(cuv * 0.9 + vec2(3.1, 1.7) + t * 0.004));

        col += tint * (line * (0.140 + 0.080 * elev));
        col += tint * micro * (0.024 + 0.018 * elev);

        col += tint * e * 0.075;
        col += tint * line * e * 0.32;
        col += tint * micro * e * 0.14;
        col += hot * core * lightOn * 0.028;
    } else if (mode == 2) {
        // ——— Fade — black, dark grey, lighter dark grey and grey patches that drift slowly ———
        col = vec3(0.014, 0.014, 0.014);

        vec2 c1 = vec2(-0.20 + 0.22 * sin(t * 0.026 + 0.4), -0.05 + 0.18 * cos(t * 0.021 + 1.1));
        vec2 c2 = vec2(0.34 + 0.24 * cos(t * 0.019 + 2.2), 0.02 + 0.16 * sin(t * 0.027 + 0.3));
        vec2 c3 = vec2(-0.30 + 0.20 * sin(t * 0.017 + 4.0), 0.22 + 0.14 * cos(t * 0.024 + 2.6));
        vec2 c4 = vec2(0.30 * cos(t * 0.022 + 5.1), 0.10 + 0.20 * sin(t * 0.018 + 3.4));
        vec2 c5 = vec2(0.10 + 0.28 * sin(t * 0.015 + 1.9), -0.24 + 0.14 * cos(t * 0.025 + 4.7));

        // Separate soft patches add up: black ground with dark grey, lighter dark grey
        // and grey pools, each drifting on its own slow path. Kept dark overall:
        // the base, the dark spots and the light spots are all dimmer than before.
        col = vec3(0.006, 0.006, 0.006);
        col += vec3(0.055, 0.055, 0.055) * softPatch(cuv, c1, 0.78, 0.62);
        col += vec3(0.090, 0.090, 0.090) * softPatch(cuv, c2, 0.64, 0.54);
        col += vec3(0.045, 0.045, 0.045) * softPatch(cuv, c3, 0.72, 0.58);
        col += vec3(0.130, 0.130, 0.130) * softPatch(cuv, c4, 0.48, 0.42);
        col += vec3(0.070, 0.070, 0.070) * softPatch(cuv, c5, 0.66, 0.54);

        col += tint * e * 0.065;
        col += hot * core * lightOn * 0.030;
    } else if (mode == 4) {
        // ——— Waves — broad flowing ridges from black to silver, like a clean wallpaper ———
        float flow = t * 0.018;
        float wave = 0.64 * uv.x + 0.36 * uv.y
                   + 0.115 * sin(uv.y * 2.0 + uv.x * 1.1 + flow * 1.0)
                   + 0.055 * sin(uv.x * 2.6 - uv.y * 1.4 - flow * 0.85)
                   + 0.020 * sin((uv.x + uv.y) * 4.0 + flow * 0.55);
        float bands = 7.0;
        float wb = wave * bands;
        float idx = floor(wb);
        float f = fract(wb);

        // Tone ramp: top-left bands are near black, bottom-right bands are light grey.
        float ramp = clamp((idx + 0.5) / (bands - 0.5), 0.0, 1.0);
        vec3 base = mix(vec3(0.010), vec3(0.470), pow(ramp, 1.75));

        // Soft gradient inside the band: lit lower body, shaded near the ridge above.
        float body = smoothstep(0.0, 0.55, f) * (1.0 - 0.12 * smoothstep(0.70, 1.0, f));
        col = base * (0.82 + 0.18 * body);

        // Clean soft shadow under each ridge edge and a very quiet crest light.
        float edge = smoothstep(0.0, 0.16, f);
        col *= 0.80 + 0.20 * edge;
        float crest = 1.0 - smoothstep(0.0, 0.036, abs(f - 0.970));
        col += vec3(0.014) * crest * ramp;

        col += tint * e * 0.055;
        col += hot * core * lightOn * 0.024;
    } else {
        // ——— Plain — quiet near-black with a soft vertical falloff ———
        col = vec3(0.041, 0.041, 0.041);
        col += vec3(0.011, 0.011, 0.011) * (0.5 + 0.5 * smoothstep(-0.5, 0.5, -cuv.y));

        col += tint * e * 0.075;
        col += hot * core * lightOn * 0.026;
    }

    // Vignette and film grain keep the ground deep and prevent banding.
    col *= 1.0 - 0.22 * smoothstep(0.42, 1.06, length(cuv * vec2(1.0, 1.08)));
    float grain = hash21(floor(uv * res) + vec2(3.7, 9.1)) - 0.5;
    col += grain * 0.006;

    // Rounded window corners in the shader.
    float rad = clamp(uShape.x, 0.0, min(res.x, res.y) * 0.5);
    vec2 px = uv * res;
    vec2 hs = res * 0.5;
    vec2 q = abs(px - hs) - (hs - vec2(rad));
    float dist = length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - rad;
    float alpha = clamp(0.5 - dist, 0.0, 1.0);

    vec3 outc = max(col, vec3(0.0));
    fragColor = vec4(outc * alpha, alpha) * qt_Opacity;
}
