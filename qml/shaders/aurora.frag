#version 440

layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;

layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    vec4 uMeta;   // x: time (s), y: mode (0 topo, 1 fade, 2 plain), z: light strength, w: motion
    vec4 uLight;  // xy: cursor in 0..1 (y down), zw: size in logical px
    vec4 uShape;  // x: corner radius in logical px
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

float fbm(vec2 p) {
    float v = 0.0;
    float a = 0.52;
    mat2 m = mat2(1.62, 1.18, -1.18, 1.62);
    for (int i = 0; i < 4; i++) {
        v += a * vnoise(p);
        p = m * p + vec2(11.7, 5.3);
        a *= 0.5;
    }
    return v;
}

float topo(vec2 p, vec2 drift) {
    vec2 q = vec2(fbm(p + drift), fbm(p + vec2(5.2, 1.3) - drift * 0.8));
    vec2 r = vec2(fbm(p + 2.2 * q + vec2(1.7, 9.2) + drift * 0.6),
                  fbm(p + 2.2 * q + vec2(8.3, 2.8) - drift * 0.5));
    return fbm(p + 2.4 * r);
}

void main() {
    vec2 uv = qt_TexCoord0;
    vec2 res = max(uLight.zw, vec2(1.0));
    float aspect = res.x / res.y;
    float time = uMeta.x;
    int mode = int(uMeta.y + 0.5);
    float lightOn = clamp(uMeta.z, 0.0, 1.0);
    float motion = clamp(uMeta.w, 0.0, 1.0);
    float t = time * motion;

    vec2 cuv = (uv - 0.5) * vec2(aspect, 1.0);
    vec2 p = cuv * 2.2;

    // Cursor light — a soft pool that follows the pointer.
    vec2 lp = (uLight.xy - 0.5) * vec2(aspect, 1.0) * 2.2;
    float ld = length(p - lp);
    float core = exp(-ld * ld / (2.0 * 0.42 * 0.42));
    float halo = exp(-ld * ld / (2.0 * 0.98 * 0.98));
    float e = lightOn * (core + 0.30 * halo);

    vec3 col;

    if (mode == 0) {
        // Topography — contour lines on a dim charcoal field.
        float h = topo(p, vec2(t * 0.016, -t * 0.011));
        float k = h * 8.0;
        float g = abs(fract(k + 0.5) - 0.5);
        float line = 1.0 - smoothstep(0.0, 0.040, g);

        float k2 = h * 23.0;
        float g2 = abs(fract(k2 + 0.5) - 0.5);
        float micro = 1.0 - smoothstep(0.0, 0.085, g2);

        float elev = smoothstep(0.24, 0.80, h);
        col = mix(vec3(0.028, 0.029, 0.035), vec3(0.044, 0.044, 0.056), elev * 0.70);
        col += vec3(0.009, 0.008, 0.016) * (0.35 + 0.65 * fbm(cuv * 0.9 + vec2(3.1, 1.7) + t * 0.004));

        vec3 lineCol = vec3(0.67, 0.65, 0.80);
        col += lineCol * (line * (0.030 + 0.042 * elev));
        col += lineCol * micro * (0.007 + 0.010 * elev);

        // Light lifts the field and brightens the contours below the pointer.
        col += vec3(0.040, 0.036, 0.064) * e;
        col += lineCol * line * e * 0.34;
        col += lineCol * micro * e * 0.16;
        col += vec3(0.32, 0.26, 0.52) * core * lightOn * 0.028;
    } else if (mode == 1) {
        // Fade — slow, random pools of dark grey gradient.
        col = vec3(0.034, 0.035, 0.042);
        vec2 c1 = vec2(0.34 * sin(t * 0.043 + 0.6), 0.27 * cos(t * 0.036 + 1.4));
        vec2 c2 = vec2(0.42 * cos(t * 0.031 + 2.2) + 0.16, 0.30 * sin(t * 0.045 + 0.2));
        vec2 c3 = vec2(0.37 * sin(t * 0.026 + 4.0) - 0.22, 0.26 * cos(t * 0.039 + 2.9));
        vec2 c4 = vec2(0.31 * cos(t * 0.049 + 5.1) - 0.06, 0.30 * sin(t * 0.029 + 3.7) + 0.10);
        float b1 = exp(-dot(cuv - c1, cuv - c1) / (2.0 * 0.34 * 0.34));
        float b2 = exp(-dot(cuv - c2, cuv - c2) / (2.0 * 0.40 * 0.40));
        float b3 = exp(-dot(cuv - c3, cuv - c3) / (2.0 * 0.26 * 0.26));
        float b4 = exp(-dot(cuv - c4, cuv - c4) / (2.0 * 0.22 * 0.22));
        col += vec3(0.050, 0.052, 0.064) * b1;
        col += vec3(0.060, 0.058, 0.076) * b2;
        col += vec3(0.033, 0.035, 0.047) * b3;
        col += vec3(0.041, 0.036, 0.056) * b4;
        col += vec3(0.028, 0.028, 0.038) * fbm(cuv * 1.3 + vec2(t * 0.014, 0.0)) * 0.5;
        col += vec3(0.060, 0.054, 0.090) * e * 0.85;
        col += vec3(0.30, 0.25, 0.50) * core * lightOn * 0.035;
    } else {
        // Plain — quiet near-black with a soft vertical falloff.
        col = vec3(0.039, 0.040, 0.046);
        col += vec3(0.011, 0.011, 0.015) * (0.5 + 0.5 * smoothstep(-0.5, 0.5, -cuv.y));
        col += vec3(0.052, 0.047, 0.078) * e * 0.72;
    }

    // Vignette and film grain keep the ground deep and prevent banding.
    col *= 1.0 - 0.24 * smoothstep(0.42, 1.06, length(cuv * vec2(1.0, 1.08)));
    float grain = hash21(floor(uv * res) + vec2(3.7, 9.1)) - 0.5;
    col += grain * 0.007;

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
