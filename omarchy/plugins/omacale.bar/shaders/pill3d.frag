#version 440
// Physically inspired 3D capsule / pill SDF fragment shader for Omacale top bar.
// Renders:
//   - Smooth super-elliptical dome heightfield + analytic 3D normals (perfect 360° endcaps)
//   - Machined chamfered outer bevel ring with subtle recessed crystal seating groove
//   - True downward 3D side-wall extrusion skirt (anodized thickness lip)
//   - Studio overhead-left key light (Blinn-Phong / GGX-style tight specular + broad sheen)
//   - Wrap-around Schlick Fresnel glass edge reflection + cool/warm chromatic rim kiss
//   - Lower secondary bounce reflection + grounded contact AO
//   - Unclipped dual-layer analytical SDF cast shadow inside a padded quad
//   - Subtle triangular dither to eliminate 8-bit gradient banding
//
// All alpha values are premultiplied for Qt Quick ShaderEffect.

layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;

layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;

    vec2 res;          // full shader item size in px (includes pad on all sides)
    vec2 pillSize;     // visible pill face size in px (w, h)
    vec2 pillCenter;   // center of pill face in item px

    float radius;      // corner radius in px
    float bevelWidth;  // outer machined chamfer width in px
    float extrudePx;   // downward 3D wall extrusion thickness in px
    float bodyAlpha;   // face opacity (1.0 on light-theme dark bar, calibrated alpha on dark)

    float shadowAlpha; // outer drop shadow peak alpha (kept <= 0.21 on dark themes for HyprGlass mask)
    float shadowBlur;  // outer drop shadow softness in px
    float shadowOffY;  // outer drop shadow vertical offset in px
    float isKeycap;    // 0.0 = bar island, 1.0 = tactile active workspace keycap

    vec4 colTop;       // face upper crown color (rgb)
    vec4 colMid;       // face mid velvet color (rgb)
    vec4 colBot;       // face lower belly color (rgb)

    vec4 colRim;       // machined bevel / Fresnel accent tint (rgb)
    vec4 colSpec;      // key specular tint (rgb)
    vec4 colBounce;    // lower reflected bounce color (rgb)
    vec4 colWall;      // anodized 3D side-wall skirt color (rgb)
    vec4 colShadow;    // cast shadow color (rgb)

    float rimStrength; // bevel/fresnel brightness multiplier
    float specPower;   // tight crystal highlight sharpness
    float pad0;
    float pad1;
} ubuf;

// Signed distance to rounded rectangle centered at origin with half-size b and radius r
float sdRoundBox(vec2 p, vec2 b, float r) {
    vec2 q = abs(p) - b + r;
    return length(max(q, vec2(0.0))) + min(max(q.x, q.y), 0.0) - r;
}

// Smooth analytic gradient (outward 2D normal) of rounded rectangle SDF
vec2 sdRoundBoxGrad(vec2 p, vec2 b, float r, float eps) {
    vec2 e = vec2(eps, 0.0);
    float dx = sdRoundBox(p + e.xy, b, r) - sdRoundBox(p - e.xy, b, r);
    float dy = sdRoundBox(p + e.yx, b, r) - sdRoundBox(p - e.yx, b, r);
    vec2 g = vec2(dx, dy);
    float len = length(g);
    return len > 1e-5 ? (g / len) : vec2(0.0, -1.0);
}

// Interleaved gradient noise for banding-free smooth gradients
float dither(vec2 p) {
    float n = fract(52.9829189 * fract(dot(p, vec2(0.06711056, 0.00583715))));
    return (n - 0.5) * (1.0 / 255.0);
}

// Subtle 1D brushed anisotropic micro-texture for machined bevel realism
float brushed(vec2 p) {
    float h = fract(sin(dot(vec2(floor(p.y * 1.5), 1.37), vec2(12.9898, 78.233))) * 43758.5453);
    return (h - 0.5) * 0.035;
}

// GGX-inspired tight specular highlight approximation
float specGGX(vec3 N, vec3 L, vec3 V, float rough) {
    vec3 H = normalize(L + V);
    float NoH = max(dot(N, H), 0.0);
    float a = rough * rough;
    float a2 = a * a;
    float d = NoH * NoH * (a2 - 1.0) + 1.0;
    float D = a2 / max(3.14159265 * d * d, 1e-4);
    float NoL = max(dot(N, L), 0.0);
    return min(D * NoL * 0.25, 3.0);
}

void main() {
    vec2 pos = qt_TexCoord0 * ubuf.res;
    vec2 b = max(ubuf.pillSize * 0.5, vec2(2.0));
    float r = clamp(ubuf.radius, 1.0, min(b.x, b.y));
    float maxDepth = min(b.x, b.y);
    float bevelW = clamp(ubuf.bevelWidth, 1.2, max(1.5, maxDepth * 0.38));

    vec2 p = pos - ubuf.pillCenter;
    float sd = sdRoundBox(p, b, r);

    // 3D extruded lower side-wall shifted slightly downward so pill has real thickness
    vec2 pWall = p - vec2(0.0, ubuf.extrudePx);
    float sdWall = sdRoundBox(pWall, b, r);

    // Anti-aliasing width (1px crisp edge)
    float aa = 0.85;
    float faceMask = smoothstep(aa * 0.6, -aa * 0.6, sd);
    float wallMask = smoothstep(aa * 0.6, -aa * 0.6, sdWall);

    // ── 1. Analytical Dual-Layer Cast Shadow (strictly unclipped in padded quad)
    vec2 pSh = p - vec2(0.0, ubuf.shadowOffY + ubuf.extrudePx * 0.45);
    float sdSh = sdRoundBox(pSh, b, r);
    float blurW = max(2.0, ubuf.shadowBlur);
    // Soft elevated key shadow
    float shSoft = (1.0 - smoothstep(-1.5, blurW, sdSh)) * ubuf.shadowAlpha;
    // Tight contact AO hugging just under the extruded lower lip
    float shAO = (1.0 - smoothstep(-1.0, max(2.5, blurW * 0.32), sdWall)) * (ubuf.shadowAlpha * 0.72);
    float outShadowA = clamp(max(shSoft, shAO * 0.92), 0.0, ubuf.shadowAlpha);
    // Smooth fade to exact zero near quad perimeter so no hard cutoff is ever possible
    float edgeDist = min(min(pos.x, ubuf.res.x - pos.x), min(pos.y, ubuf.res.y - pos.y));
    outShadowA *= smoothstep(0.0, 3.0, edgeDist);

    vec3 outRgb = ubuf.colShadow.rgb * outShadowA;
    float outA = outShadowA;

    // ── 2. Extruded 3D Side-Wall Skirt (visible beneath faceMask)
    if (wallMask > 0.001 && ubuf.extrudePx > 0.01) {
        vec2 gW = sdRoundBoxGrad(pWall, b, r, 0.5);
        // Wrap lighting strictly around the visible extruded vertical skirt edge
        // (smoothly fades to zero deep inside so translucent pills never show an SDF X-seam).
        float skirtBand = smoothstep(-max(3.0, ubuf.extrudePx + 1.5), -0.5, sdWall);
        float sideWrap = abs(gW.x) * skirtBand;
        float bottomCenter = clamp(gW.y, 0.0, 1.0) * skirtBand;
        float depthFrac = clamp(-sdWall / max(ubuf.extrudePx, 1.0), 0.0, 1.0);

        vec3 wallRgb = ubuf.colWall.rgb;
        // Grazing specular along the sides of the machined skirt
        wallRgb += ubuf.colRim.rgb * (0.28 * sideWrap * ubuf.rimStrength);
        // Subtle lower-lip bounce hairline right along the bottom edge of the skirt
        float lipBounce = smoothstep(0.85, 0.0, depthFrac) * bottomCenter;
        wallRgb += ubuf.colBounce.rgb * (0.30 * lipBounce);
        // Darken contact line directly beneath the upper crystal lip
        wallRgb *= mix(0.68, 1.08, smoothstep(0.0, 0.6, sideWrap) * 0.6 + (1.0 - bottomCenter) * 0.4);
        wallRgb += brushed(pos) * 0.5;
        wallRgb = clamp(wallRgb, vec3(0.0), vec3(1.0));

        // Only draw the extruded skirt where it actually peeks out from under the face
        // (plus a tiny overlap under the AA lip so there is never a 1px seam).
        float wallVis = mix(1.0, 1.0 - faceMask, 0.96);
        float wallA = wallMask * wallVis * clamp(
            ubuf.bodyAlpha + 0.16 * smoothstep(0.45, 0.90, ubuf.bodyAlpha),
            0.0, 1.0
        );
        // Source-over premultiplied blend
        outRgb = wallRgb * wallA + outRgb * (1.0 - wallA);
        outA = wallA + outA * (1.0 - wallA);
    }

    // ── 3. Main 3D Pill Face (Machined Bevel + Domed Smoked Crystal)
    if (faceMask > 0.001) {
        float depth = max(0.0, -sd);
        // Crisp exact SDF normal for outer machined chamfer bevel.
        vec2 g = sdRoundBoxGrad(p, b, r, 0.45);
        float vNorm = clamp((p.y + b.y) / (2.0 * b.y), 0.0, 1.0); // 0 top .. 1 bottom
        float hNorm = clamp((p.x + b.x) / (2.0 * b.x), 0.0, 1.0); // 0 left .. 1 right

        // Two-zone 3D heightfield slope:
        // Zone A: outer machined chamfer bezel (0 .. bevelW)
        // Zone B: smooth convex domed crystal face (bevelW .. maxDepth)
        float bevelT = clamp(depth / bevelW, 0.0, 1.0);
        float isBevel = 1.0 - smoothstep(bevelW - 0.75, bevelW + 0.65, depth);

        // Recessed seating groove where glass crystal drops slightly inside machined bezel
        float grooveDist = abs(depth - bevelW);
        float keycapGroove = mix(0.30, 0.55, smoothstep(0.7, 1.8, ubuf.extrudePx));
        float groove = (1.0 - smoothstep(0.0, 1.05, grooveDist)) * (ubuf.isKeycap > 0.5 ? keycapGroove : 0.78);

        // Analytic 3D normal N
        // On bevel: steep curved chamfer (45°–68° tilt outward along exact rounded-box normal g)
        float bevelAngle = mix(1.08, 0.24, smoothstep(0.0, 1.0, bevelT));
        // On inner dome: true ellipsoidal cushion curvature (zero SDF medial-axis "X"
        // or triangular crease on square keycaps or rounded endcaps!).
        vec2 domeUV = p / max(b, vec2(1.0));
        vec2 domeSlopeVec = domeUV * (ubuf.isKeycap > 0.5 ? 0.34 : 0.20)
            + vec2(0.0, (vNorm - 0.5) * 2.0 * (ubuf.isKeycap > 0.5 ? 0.14 : 0.12));
        vec2 bevelSlopeVec = g * bevelAngle;
        vec2 slopeVec = mix(domeSlopeVec, bevelSlopeVec, isBevel);
        vec3 N = normalize(vec3(slopeVec.x, slopeVec.y, 1.0));
        vec3 V = vec3(0.0, 0.0, 1.0);

        // Studio lighting rig:
        //   L1 = overhead-slightly-left softbox key light (primary sculptural highlight)
        //   L2 = sharp grazing rim/top crest light
        //   L3 = lower warm/accent bounce light reflecting up from desktop
        vec3 L1 = normalize(vec3(-0.20, -0.78, 0.59));
        vec3 L2 = normalize(vec3(0.32, -0.68, 0.66));
        vec3 L3 = normalize(vec3(0.10, 0.90, 0.42));

        // Base 3-stop sculpted body gradient + subtle convex radial pillow brightness
        vec3 baseCol = vNorm < 0.46
            ? mix(ubuf.colTop.rgb, ubuf.colMid.rgb, smoothstep(0.0, 0.46, vNorm))
            : mix(ubuf.colMid.rgb, ubuf.colBot.rgb, smoothstep(0.46, 1.0, vNorm));

        // Soft center dome fullness (darker slightly at far left/right corners)
        float centerGlow = 1.0 - 0.22 * pow(abs(hNorm - 0.5) * 2.0, 2.2);
        baseCol *= mix(0.90, 1.06, centerGlow);

        // Diffuse shading from overhead key light (subtle velvet roll-off)
        float diff = clamp(dot(N, L1), 0.0, 1.0);
        float topWrap = clamp(dot(N, normalize(vec3(0.0, -0.65, 0.76))), 0.0, 1.0);
        vec3 col = baseCol * (0.76 + 0.34 * diff + 0.12 * topWrap);

        // Brushed metallic tone on the outer chamfered bezel
        vec3 bevelBase = mix(ubuf.colWall.rgb, ubuf.colRim.rgb, 0.38 + 0.30 * topWrap) * (0.95 + brushed(pos));
        // Upper chamfer catches sky/key light strongly; lower chamfer grounds richly
        float bevelLight = smoothstep(-0.35, 0.85, -g.y) * 0.82 + abs(g.x) * 0.34;
        bevelBase *= (0.42 + 0.95 * bevelLight);
        bevelBase += ubuf.colSpec.rgb * (specGGX(N, L1, V, 0.28) * 0.34 * ubuf.rimStrength);
        // Subtle inner edge chamfer catchlight right next to the seating groove
        float innerBevelCatch = smoothstep(bevelW - 1.2, bevelW - 0.15, depth) * (1.0 - smoothstep(bevelW - 0.15, bevelW + 0.25, depth));
        bevelBase += ubuf.colSpec.rgb * (innerBevelCatch * smoothstep(-0.2, 0.9, -g.y) * 0.22);

        col = mix(col, bevelBase, isBevel);

        // Deep micro-groove shadow right where crystal seats into the bezel
        col *= (1.0 - groove * (ubuf.isKeycap > 0.5 ? 0.42 : 0.50));

        // ── Studio Softbox Reflection Band on Convex Glass Crown (true dome sheen!)
        float crownBand = smoothstep(0.46, 0.0, vNorm) * (1.0 - isBevel * 0.65);
        // Soft curved horizontal taper mimicking a curved studio light reflection across the pill
        float crownHorizon = smoothstep(0.0, 0.18, hNorm) * smoothstep(1.0, 0.82, hNorm);
        float softbox = pow(crownBand, 1.85) * mix(0.65, 1.0, crownHorizon);
        // Crisp curved meniscus highlight along the upper inner lip right inside the bezel
        float upperArc = smoothstep(bevelW + 1.2, bevelW + 0.1, depth) * smoothstep(bevelW - 0.8, bevelW + 0.1, depth);
        float upperLit = pow(max(0.0, -g.y), 1.35);
        float meniscus = upperArc * upperLit;

        col += ubuf.colSpec.rgb * (softbox * (ubuf.isKeycap > 0.5 ? 0.14 : 0.12) * ubuf.rimStrength);
        col += ubuf.colSpec.rgb * (meniscus * (ubuf.isKeycap > 0.5 ? 0.38 : 0.42) * ubuf.rimStrength);

        // True GGX specular highlights wrapping cleanly around 360° rounded shoulders!
        float ggx1 = specGGX(N, L1, V, ubuf.isKeycap > 0.5 ? 0.28 : 0.30);
        float ggx2 = specGGX(N, L2, V, 0.40);
        col += ubuf.colSpec.rgb * (ggx1 * (ubuf.isKeycap > 0.5 ? 0.15 : 0.18) * ubuf.rimStrength);
        col += mix(ubuf.colSpec.rgb, ubuf.colRim.rgb, 0.45) * (ggx2 * 0.07 * ubuf.rimStrength);

        // Schlick Fresnel grazing glass rim (smooth Cartesian falloff — zero bowtie/X seams!)
        float NoV = clamp(dot(N, V), 0.0, 1.0);
        float fresnel = pow(1.0 - NoV, 3.0);
        float rimBand = smoothstep(bevelW + 5.0, bevelW, depth);
        float fresnelTop = fresnel * smoothstep(0.62, 0.05, vNorm);
        float fresnelSide = fresnel * smoothstep(0.45, 0.98, abs(hNorm - 0.5) * 2.0) * rimBand;
        col += ubuf.colSpec.rgb * (fresnelTop * 0.28 * ubuf.rimStrength);
        col += ubuf.colRim.rgb * (fresnelSide * 0.24 * ubuf.rimStrength);

        // Subtle opposite lower bounce reflection (gives hovering glass physical environment coupling)
        float lowerBounce = smoothstep(0.55, 1.0, vNorm) * smoothstep(bevelW + 4.0, bevelW, depth);
        float lowerArc = smoothstep(bevelW + 1.4, bevelW + 0.15, depth) * smoothstep(bevelW - 0.5, bevelW + 0.15, depth) * pow(max(0.0, g.y), 1.4);
        col += ubuf.colBounce.rgb * (lowerBounce * 0.18 + lowerArc * 0.34);

        // Grounded lower inner contact vignette inside the crystal belly
        float bellyShade = smoothstep(0.62, 1.0, vNorm) * (1.0 - isBevel);
        col *= (1.0 - bellyShade * (ubuf.isKeycap > 0.5 ? 0.30 : 0.26));

        // Ultra-subtle outer rim crispness (dark micro-chamfer edge on very bottom 1px)
        float outerLip = (1.0 - smoothstep(0.0, 1.1, depth)) * max(0.0, g.y);
        col *= (1.0 - outerLip * 0.32);

        // Eliminate 8-bit banding
        col += dither(pos);
        col = clamp(col, vec3(0.0), vec3(1.0));

        // Higher opacity on machined bevel edge for crisp rims, scaled gently on
        // low-relief translucent mini-pills so they never look like harsh rings.
        float islandBevelA = max(ubuf.bodyAlpha, 0.94);
        float keycapBevelA = clamp(ubuf.bodyAlpha + mix(0.14, 0.28, smoothstep(0.30, 0.85, ubuf.bodyAlpha)), 0.0, 0.98);
        float bevelA = ubuf.isKeycap > 0.5 ? keycapBevelA : islandBevelA;
        float faceA = faceMask * mix(ubuf.bodyAlpha, bevelA, isBevel * 0.85);
        outRgb = col * faceA + outRgb * (1.0 - faceA);
        outA = faceA + outA * (1.0 - faceA);
    }

    fragColor = vec4(outRgb, outA) * ubuf.qt_Opacity;
}
