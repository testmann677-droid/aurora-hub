#version 440

// Liquid glass panel (GlassPanel.qml). Draws the panel body, drifting light/dark patches,
// a soft round light sweep, directional rim and inner gloss in one pass.
// Colours are sRGB 0..1 (passed as numeric vector4d from QML), output is premultiplied sRGB.

layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;

layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    vec4 uSize;    // xy = panel width/height (logical px), z = corner radius, w = 0
    vec4 uFill;    // rgb = top fill (sRGB), a = top alpha
    vec4 uFill2;   // rgb = bottom fill (sRGB), a = bottom alpha
    vec4 uBorder;  // rgb = rim colour (sRGB), a = rim peak alpha
    vec4 uAccent;  // rgb = accent colour (sRGB), a = accent weight 0..1
    vec4 uTime;    // x = seconds (wraps at 7200), y = highlight on/off, zw = 0
    vec4 uParams;  // x = liquid 0..1, y = sweep enabled 0/1, z = 0, w = seed 0..1
};

void main() {
    vec2 res = max(uSize.xy, vec2(1.0));
    vec2 vt = qt_TexCoord0;   // 0..1, y down

    // ---------- Rounded-rectangle mask (anti-aliased, pixel space) ----------
    float rad = clamp(uSize.z, 0.0, min(res.x, res.y) * 0.5);
    vec2 px = vt * res;
    vec2 hs = res * 0.5;
    vec2 q = abs(px - hs) - (hs - vec2(rad));
    float dist = length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - rad;   // negative inside
    float mask = clamp(0.5 - dist, 0.0, 1.0);
    if (mask <= 0.001) {
        fragColor = vec4(0.0);
        return;
    }

    float liquid = clamp(uParams.x, 0.0, 1.0);
    float sweepOn = step(0.5, uParams.y);
    float seed = fract(uParams.w);
    float t = uTime.x;
    float highlight = clamp(uTime.y, 0.0, 1.0);

    float aTop = clamp(uFill.a, 0.0, 1.0);
    float aBot = clamp(uFill2.a, 0.0, 1.0);

    // ---------- Liquid body: four vertical bands (not a single ramp) ----------
    float topBand = 1.0 - smoothstep(0.0, 0.16, vt.y);
    float belly = smoothstep(0.16, 0.46, vt.y) * (1.0 - smoothstep(0.46, 0.80, vt.y));
    float lower = smoothstep(0.46, 0.80, vt.y);
    float refl = smoothstep(0.80, 0.97, vt.y) * (1.0 - smoothstep(0.985, 1.0, vt.y));
    float bottomWeight = clamp(aBot * 6.0 + 0.25, 0.0, 1.0);

    vec3 col = mix(uFill.rgb, uFill2.rgb, smoothstep(0.05, 0.85, vt.y));
    col *= 0.94 + 0.06 * (1.0 - lower);                 // lower belly darker
    col -= vec3(0.010) * lower;
    col = mix(col, vec3(1.0), 0.08 * highlight * topBand);   // top catches light
    col += vec3(0.10) * refl * bottomWeight;            // bottom inner lip
    col = max(col, vec3(0.0));

    float a = mix(aTop, aBot, smoothstep(0.0, 1.0, vt.y));
    a *= 1.0 - 0.28 * belly;                            // belly dips in density
    a *= 1.0 + 0.18 * topBand * highlight;              // top band holds light
    a += 0.10 * refl * bottomWeight;                    // bottom lip coverage
    a = clamp(a, 0.0, 1.0);

    // Work in premultiplied colour from here on.
    vec3 prem = col * a;

    // ---------- Drifting lighter and darker patches ----------
    // Coordinates are corrected by panel aspect so the blobs stay round on wide bars.
    float pAsp = res.x / max(res.y, 1.0);

    vec2 d1 = vt - vec2(0.26 + 0.12 * sin(t * 0.031 + seed * 6.2831),
                        0.22 + 0.07 * sin(t * 0.024 + seed * 3.7));
    d1.x *= pAsp;
    float kLight = exp(-dot(d1, d1) * 3.2) * liquid;    // large soft light pool

    vec2 d2 = vt - vec2(0.74 + 0.14 * sin(t * 0.0276 + seed * 4.1 + 1.3),
                        0.62 + 0.08 * sin(t * 0.029 + seed * 5.3 + 0.6));
    d2.x *= pAsp;
    float kDark = exp(-dot(d2, d2) * 2.2) * liquid;     // larger dark cloud

    vec2 d3 = vt - vec2(0.58 + 0.10 * sin(t * 0.019 + seed * 2.9 + 2.4),
                        0.86 + 0.05 * sin(t * 0.033 + seed * 3.1 + 4.2));
    d3.x *= pAsp;
    float kAcc = exp(-dot(d3, d3) * 4.2) * liquid;      // accent breath near the bottom

    float lightAdd = kLight * 0.046;
    prem += vec3(1.0) * lightAdd;
    a += lightAdd * (1.0 - a);

    // Dark patch subtracts premultiplied light so it reads on light and dark fills alike.
    prem -= vec3(0.33) * (kDark * 0.085);
    prem = max(prem, vec3(0.0));

    float accAdd = kAcc * 0.055 * clamp(uAccent.a, 0.0, 1.0);
    prem += uAccent.rgb * accAdd;
    a += accAdd * 0.25;

    // ---------- Soft round light sweep (a clean pool, not a line) ----------
    float sweepAmt = 0.0;
    if (sweepOn > 0.5) {
        // One slow orbit around the panel; period 13..19 s, phase set by seed.
        float T = mix(19.0, 13.0, seed);
        float ph = t / T * 6.2831853 + seed * 6.2831853;
        vec2 c = vec2(0.5 + 0.30 * cos(ph), 0.5 + 0.28 * sin(ph));
        vec2 dd = vt - c;
        dd.x *= pAsp;
        float r2 = dot(dd, dd);
        float core = exp(-r2 / (2.0 * 0.14 * 0.14));
        float soft = exp(-r2 / (2.0 * 0.30 * 0.30));
        // Fade the pool out near the panel edges so it never clips hard.
        float edgeFade = smoothstep(0.0, 0.18, vt.x) * smoothstep(0.0, 0.18, 1.0 - vt.x)
                       * smoothstep(0.0, 0.24, vt.y) * smoothstep(0.0, 0.24, 1.0 - vt.y);
        sweepAmt = (core * 0.68 + soft * 0.32) * 0.080 * edgeFade;
    }
    vec3 sweepCol = mix(vec3(1.0), uAccent.rgb, 0.10);
    prem += sweepCol * sweepAmt;
    a += sweepAmt * (1.0 - a) * 0.55;

    // ---------- Soft top-left inner gloss ----------
    vec2 gd = vt - vec2(0.10, 0.0);
    gd.x *= 3.2;
    float gloss = exp(-14.0 * dot(gd, gd)) * highlight;
    prem += vec3(1.0) * 0.035 * gloss;

    // ---------- Directional 1 px rim (brighter top/left, dimmer bottom) ----------
    vec2 e = px - hs;
    vec2 inner = abs(e) - (hs - vec2(rad));
    vec2 nrmRaw;
    if (inner.x > 0.0 || inner.y > 0.0) {
        nrmRaw = sign(e) * max(inner, vec2(0.0));
    } else if (inner.x > inner.y) {
        nrmRaw = vec2(sign(e.x), 0.0);
    } else {
        nrmRaw = vec2(0.0, sign(e.y));
    }
    float nlen = length(nrmRaw);
    vec2 nrm = nlen > 1e-4 ? nrmRaw / nlen : vec2(0.0, -1.0);

    float directional = 0.42 + 0.58 * clamp(0.5 - 0.5 * nrm.y, 0.0, 1.0)
                        + 0.12 * clamp(-nrm.x, 0.0, 1.0);
    directional = clamp(directional, 0.0, 1.15);

    float rim = 1.0 - smoothstep(0.0, 1.35, abs(dist));
    rim *= rim;
    float rimA = clamp(uBorder.a * rim * directional * 1.5, 0.0, 0.60);
    prem = prem * (1.0 - rimA) + uBorder.rgb * rimA;
    a = a * (1.0 - rimA) + rimA;

    // ---------- Finish ----------
    a = clamp(a, 0.0, 1.0);
    prem = max(prem, vec3(0.0));
    fragColor = vec4(prem, a) * mask * qt_Opacity;
}
