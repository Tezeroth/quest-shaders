// BrickQuest.shader — Quest/Unity 2022.3 Built-in RP procedural brickwork.
// Triplanar world-space projection (no UVs or tangents needed), five bonds,
// per-brick variation, mortar recess with normal relief + gated parallax
// occlusion mapping (POM). NOT a URP/HDRP drop-in.
// Quest standalone audit (2026-12-15): target 3.0 (ES3.0-safe, no ES3.1
// requirement), no custom keywords/multi_compile (bond, triplanar, preset are
// float uniforms, so no variant explosion), no dynamic array indexing,
// weathering/paint/mottling/grain/pitting layers uniform-gated so a layer at
// 0 costs nothing, triplanar axes under 0.4% weight skipped, POM march
// uniform-gated and slope-gated. Optimisation pass (2026-12-17): only
// output-identical reuse/early-outs — world-anchored weathering fields are
// computed once per fragment instead of once per triplanar axis, mortar
// speckle is skipped where the mortar factor is exactly 0, the POM march
// reuses the previous height sample instead of re-evaluating it, and flat
// (zero-recess) mortar skips the march. No properties, defaults, presets or
// precision changed; no half precision added. Accuracy pass (2026-12-17):
// fresh-material colour defaults aligned to the Red preset hex values in
// the Editor GUI/README/preview (#7E3520, #9C4C30, #9E9480, #E8E4DA).
// Unity compile and Quest frame
// time are NOT verified — check the Console on import and profile in headset.
Shader "Quest/Brick"
{
    Properties
    {
        [Header(Preset PBR set - needs Editor folder)]
        [Enum(Custom,0,Red,1,Staffordshire Blue,2,London Stock,3,Engineering,4,Reclaimed,5,White Painted,6,Black,7,Handmade,8,Tumbled,9,Glazed,10,Weathered Mossy,11,Soot,12,Accrington Nori,13,Ruabon Red,14,Cheshire Handmade,15,Red Rubber,16,Gault Buff,17)]
        _Preset ("Preset (applies set, then tweak freely)", Float) = 1
        [Header(Bond and size)]
        [Enum(Stretcher,0,Flemish,1,English,2,Stack,3,Herringbone,4)] _Bond ("Bond", Float) = 0
        _BrickLength ("Brick Length (m)", Range(0.1, 0.4)) = 0.215
        _BrickHeight ("Brick Height (m)", Range(0.03, 0.15)) = 0.065
        _MortarWidth ("Mortar Width (m)", Range(0, 0.03)) = 0.01
        _Rotation ("Projection Rotation (deg)", Range(-90, 90)) = 0
        _Seed ("Variation Seed", Range(0, 100)) = 7
        [Header(Brick colour)]
        _BaseColor ("Base Colour", Color) = (0.494, 0.208, 0.125, 1)
        _VarColor ("Variation Colour", Color) = (0.612, 0.298, 0.188, 1)
        _PerBrickVariation ("Per-Brick Variation", Range(0, 1)) = 0.55
        _Mottling ("Within-Brick Mottling", Range(0, 1)) = 0.45
        [Header(Mortar)]
        _MortarColor ("Mortar Colour", Color) = (0.620, 0.580, 0.502, 1)
        _MortarRecess ("Mortar Recess", Range(0, 1)) = 0.65
        _MortarRoughness ("Mortar Roughness", Range(0, 1)) = 0.95
        [Header(Surface)]
        _Roughness ("Brick Roughness", Range(0, 1)) = 0.82
        _Glaze ("Glaze / Sheen", Range(0, 1)) = 0
        _Relief ("Relief Strength (normal)", Range(0, 2)) = 1
        _EdgeRound ("Edge Rounding", Range(0, 1)) = 0.35
        _Grain ("Surface Grain", Range(0, 1)) = 0.5
        _Pitting ("Pitting / Blowholes", Range(0, 1)) = 0.15
        _Wobble ("Handmade Wobble", Range(0, 1)) = 0.1
        [Header(Paint)]
        _PaintColor ("Paint Colour", Color) = (0.910, 0.894, 0.855, 1)
        _PaintAmount ("Paint Amount", Range(0, 1)) = 0
        _PaintWear ("Paint Wear", Range(0, 1)) = 0.5
        [Header(Weathering)]
        _Moss ("Moss", Range(0, 1)) = 0
        _Soot ("Soot / Grime", Range(0, 1)) = 0.08
        _Efflorescence ("Efflorescence (salt)", Range(0, 1)) = 0.05
        _Streaks ("Rain Streaks", Range(0, 1)) = 0.15
        _Damp ("Water Damage / Damp", Range(0, 1)) = 0
        _Dry ("Dry Patches", Range(0, 1)) = 0
        _PatchScale ("Weathering Patch Scale", Range(0.2, 3)) = 1
        [Header(Projection)]
        [Toggle] _Triplanar ("Triplanar (off = UV)", Float) = 1
        _BlendSharpness ("Triplanar Blend Sharpness", Range(1, 16)) = 6
        _UVScale ("UV Scale (UV mode, pattern metres per UV unit)", Range(0.1, 20)) = 1
        _AntiRepeat ("Anti-Repeat Macro Variation", Range(0, 1)) = 0.6
        [Header(Parallax occlusion mortar depth)]
        _POMDepth ("POM Depth (m)", Range(0, 0.04)) = 0.012
        _POMSteps ("POM Steps (0 = off, Quest-safe gate)", Range(0, 24)) = 8
        _POMFadeDistance ("POM Fade Distance (m)", Range(2, 60)) = 25
    }
    SubShader
    {
        Tags { "RenderType" = "Opaque" }
        LOD 300
        CGPROGRAM
        // No fullforwardshadows: directional shadows are received in the base
        // pass and the material casts via ShadowCaster; point/spot shadow
        // variants are dead weight on Quest standalone.
        #pragma surface surf Standard vertex:vert
        // Target 3.0, not 3.5: everything here (derivatives, dynamic loop) is
        // ES3.0-safe, and 3.5 can demand ES3.1 and silently fall back to
        // Diffuse on an ES3.0-only path.
        #pragma target 3.0

        float _Bond, _BrickLength, _BrickHeight, _MortarWidth, _Rotation, _Seed;
        float4 _BaseColor, _VarColor, _MortarColor, _PaintColor;
        float _PerBrickVariation, _Mottling, _MortarRecess, _MortarRoughness;
        float _Roughness, _Glaze, _Relief, _EdgeRound, _Grain, _Pitting, _Wobble;
        float _PaintAmount, _PaintWear, _Moss, _Soot, _Efflorescence, _Streaks, _Damp, _Dry, _PatchScale;
        float _Triplanar, _BlendSharpness, _UVScale, _AntiRepeat;
        float _POMDepth, _POMSteps, _POMFadeDistance;

        struct Input
        {
            float3 worldPos;
            float3 worldNormal;
            float2 uv_MainTex;
            INTERNAL_DATA
        };

        // Build our own tangent frame from the normal so meshes need no tangents.
        void vert(inout appdata_full v, out Input o)
        {
            UNITY_INITIALIZE_OUTPUT(Input, o);
            float3 n = normalize(v.normal);
            float3 t = abs(n.y) < 0.9 ? normalize(cross(float3(0, 1, 0), n))
                                      : normalize(cross(float3(1, 0, 0), n));
            v.tangent = float4(t, 1.0);
        }

        float hash21(float2 p)
        {
            p = frac(p * float2(123.34, 456.21));
            p += dot(p, p + 45.32);
            return frac(p.x * p.y);
        }
        float vnoise(float2 p)
        {
            float2 i = floor(p), f = frac(p);
            f = f * f * (3.0 - 2.0 * f);
            float a = hash21(i), b = hash21(i + float2(1, 0));
            float c = hash21(i + float2(0, 1)), d = hash21(i + float2(1, 1));
            return lerp(lerp(a, b, f.x), lerp(c, d, f.x), f.y);
        }
        float fbm(float2 p)
        {
            return vnoise(p) * 0.6 + vnoise(p * 2.13 + 7.7) * 0.28 + vnoise(p * 4.41 + 3.1) * 0.12;
        }
        // Rotation with precomputed cos/sin (computed once per fragment in
        // surf, not once per projection / POM call).
        float2 rot2cs(float2 p, float2 cs)
        {
            return float2(cs.x * p.x - cs.y * p.y, cs.y * p.x + cs.x * p.y);
        }

        struct Layout
        {
            float2 id;     // brick identity (for per-brick variation)
            float2 local;  // 0..1 across the brick face
            float edge;    // metres to nearest mortar joint (negative in mortar)
            float2 size;   // brick face size in metres
        };

        // Herringbone uses 2:1 units (length = 2*(height+mortar)-mortar),
        // the standard herringbone unit, laid at 45 degrees.
        Layout brickLayout(float2 p)
        {
            Layout L;
            float len = _BrickLength, hgt = _BrickHeight, m = _MortarWidth;
            float depth = max((len - m) * 0.5, 0.01); // header face width
            // handmade wobble: warp the pattern space slightly
            if (_Wobble > 0.001)
            {
                float2 w = float2(vnoise(p * 9.0 + _Seed), vnoise(p * 9.0 + 31.7 + _Seed)) - 0.5;
                p += w * _Wobble * 0.012;
            }
            int bond = (int)floor(_Bond + 0.5);
            if (bond == 4)
            {
                // 45-degree rotation with constant cos/sin.
                float2 q = float2(0.70710678 * (p.x - p.y), 0.70710678 * (p.x + p.y));
                float unit = hgt + m;
                float2 cell = floor(q / unit);
                float2 f = frac(q / unit);
                float2 cm = float2(fmod(cell.x, 4.0), fmod(cell.y, 4.0));
                if (cm.x < 0) cm.x += 4.0;
                if (cm.y < 0) cm.y += 4.0;
                // Domino herringbone, closed form: the 4x4 pattern depends
                // only on d = (cx - cy) mod 4. No local array and no dynamic
                // indexing (a compile/perf risk on some Adreno drivers).
                float d = fmod(cm.x - cm.y, 4.0);
                if (d < 0) d += 4.0;
                float orient = (d < 0.5 || d > 2.5) ? 1.0 : 0.0; // 0=H, 1=V
                float along = d > 1.5 ? 1.0 : 0.0;
                float2 oOff = float2(abs(d - 2.0) < 0.5 ? -1.0 : 0.0,
                                     d > 2.5 ? -1.0 : 0.0);
                float alongPos = (along + (orient < 0.5 ? f.x : f.y)) * unit;
                float acrossPos = (orient < 0.5 ? f.y : f.x) * unit;
                float bl = 2.0 * unit - m;
                float lx = alongPos - m * 0.5;
                float ly = acrossPos - m * 0.5;
                L.edge = min(min(lx, bl - lx), min(ly, hgt - ly));
                L.local = float2(lx / bl, ly / hgt);
                L.size = float2(bl, hgt);
                L.id = cell + oOff + float2(orient * 57.0, 0.0);
                return L;
            }
            float rowH = hgt + m;
            float row = floor(p.y / rowH);
            float fy = p.y - row * rowH;
            float parity = fmod(row, 2.0); if (parity < 0) parity += 2.0;
            float seg, offset = 0, brickW = len, start = 0, sub = 0;
            if (bond == 0) { seg = len + m; offset = parity * seg * 0.5; }              // stretcher
            else if (bond == 3) { seg = len + m; }                                     // stack
            else if (bond == 2) {                                                      // English
                if (parity < 0.5) { seg = len + m; brickW = len; }
                else { seg = depth + m; brickW = depth; offset = (len - depth) * 0.5; }
            } else { seg = len + depth + 2.0 * m; offset = parity * seg * 0.5; }      // Flemish
            float x = p.x + offset;
            float col = floor(x / seg);
            float fx = x - col * seg;
            if (bond == 1)
            {
                if (fx < len + m) { brickW = len; start = 0; sub = 0; }
                else { brickW = depth; start = len + m; sub = 1; }
            }
            float lx = fx - start - m * 0.5;
            float ly = fy - m * 0.5;
            L.edge = min(min(lx, brickW - lx), min(ly, hgt - ly));
            L.local = float2(lx / brickW, ly / hgt);
            L.size = float2(brickW, hgt);
            L.id = float2(col * 2.0 + sub, row);
            return L;
        }

        // Height field: 1 = brick face, lower in recessed mortar.
        float layoutHeight(float2 p)
        {
            Layout l = brickLayout(p);
            float bevel = 0.0015 + _EdgeRound * 0.012;
            float prof = smoothstep(-bevel, bevel, l.edge);
            return lerp(1.0 - _MortarRecess, 1.0, prof);
        }

        struct Surf
        {
            float3 albedo;
            float height;
            float roughness;
            float mortar;
        };

        // World-anchored weathering fields. These depend only on world
        // position, so in triplanar mode they are identical for every axis:
        // compute once per fragment and pass in, instead of re-evaluating
        // two fbm patch fields (6 value-noise calls), the rain-streak noise
        // and the dry-patch fbm inside every shadeProj call. Values and
        // gates are exactly as before, so the output is identical.
        struct WorldFields
        {
            float patchN;
            float patchM;
            float sootFactor; // albedo multiplier from soot + streaks
            float dryNoise;
        };
        WorldFields worldFields(float3 wp)
        {
            WorldFields f;
            f.patchN = 0.5; f.patchM = 0.5; f.sootFactor = 1.0; f.dryNoise = 0.0;
            if (_AntiRepeat > 0.001 || _Efflorescence > 0.001)
                f.patchN = fbm(float2(wp.x + wp.z, wp.y) * 0.55 * _PatchScale + _Seed);
            if (_Moss > 0.001 || _Soot > 0.001 || _Damp > 0.001)
                f.patchM = fbm(float2(wp.z - wp.x, wp.y * 1.3) * 0.8 * _PatchScale + 13.1);
            // Exact-zero early-out: with soot 0 and streaks gated off the
            // multiplier was exactly 1. The soot gate stays != 0 (not the
            // 0.001 layer gate) because soot itself was never 0.001-gated.
            if (_Soot != 0.0 || _Streaks > 0.001)
            {
                float sootM = _Soot * (0.45 + 0.55 * f.patchM);
                if (_Streaks > 0.001)
                    sootM += _Streaks * smoothstep(0.55, 0.9,
                             vnoise(float2((wp.x + wp.z) * 7.0, wp.y * 0.55))) * 0.5;
                f.sootFactor = 1.0 - saturate(sootM) * 0.72;
            }
            if (_Dry > 0.001)
                f.dryNoise = fbm(float2(wp.x - wp.z, wp.y) * 0.7 * _PatchScale + 31.7);
            return f;
        }

        // aa (distance fade for fine detail) is computed by the caller,
        // unconditionally: no derivatives inside shadeProj, so skipping a
        // triplanar axis under a non-uniform branch stays well-defined.
        // Every optional layer is uniform-gated: at amount 0 its noise is
        // never evaluated (the branch is the same for every fragment).
        Surf shadeProj(float2 p, float3 wp, float upness, float aa, WorldFields wf)
        {
            Layout l = brickLayout(p);
            float bevel = 0.0015 + _EdgeRound * 0.012;
            float prof = smoothstep(-bevel, bevel, l.edge);
            float mortar = 1.0 - prof;
            float h1 = hash21(l.id + _Seed * 17.31);
            float h2 = hash21(l.id + 43.7 + _Seed * 9.13);
            float h3 = hash21(l.id + 91.3 + _Seed * 3.71);
            // brick colour: per-brick mix + value/hue jitter + mottling
            float3 brick = lerp(_BaseColor.rgb, _VarColor.rgb, h1 * _PerBrickVariation);
            brick *= 0.82 + 0.36 * h2 * _PerBrickVariation + (1.0 - _PerBrickVariation) * 0.18;
            brick = lerp(brick, brick * float3(1.08, 0.94, 0.88), (h3 - 0.5) * _PerBrickVariation);
            if (_Mottling > 0.001)
                brick *= 1.0 + (fbm(p * 26.0 + h1 * 40.0) - 0.5) * 0.55 * _Mottling * aa;
            if (_Grain > 0.001)
                brick *= 1.0 + (vnoise(p * 320.0) - 0.5) * 0.28 * _Grain * aa;
            // mortar: sandy speckle. Skipped where mortar is exactly 0
            // (brick-face interior): lerp(brick, mort, 0) never reads it,
            // so the output is identical.
            float3 mort = _MortarColor.rgb;
            if (mortar > 0.0)
            {
                mort *= 0.82 + 0.36 * vnoise(p * 90.0);
                mort *= 0.9 + 0.2 * vnoise(p * 380.0);
            }
            float3 alb = lerp(brick, mort, mortar);
            float rough = lerp(_Roughness, _MortarRoughness, mortar);
            if (_Glaze != 0.0) // exact-zero: factor would be exactly 1
                rough *= 1.0 - _Glaze * 0.75 * (1.0 - mortar);
            // height: recess + face unevenness + grain + pitting
            float height = lerp(1.0 - _MortarRecess, 1.0, prof);
            if (_Grain > 0.001)
                height += (fbm(p * 34.0 + h2 * 20.0) - 0.5) * 0.10 * _Grain * aa * (1.0 - mortar);
            if (_Pitting > 0.001)
            {
                float pit = smoothstep(0.78, 0.95, vnoise(p * 150.0 + h3 * 30.0));
                height -= pit * 0.35 * _Pitting * (1.0 - mortar);
                alb *= 1.0 - pit * 0.25 * _Pitting;
            }
            // weathering patches (macro, anti-repeat): patch fields arrive
            // precomputed in wf (see worldFields) — same values, once.
            if (_AntiRepeat > 0.001)
                alb *= 1.0 + (wf.patchN - 0.5) * 0.36 * _AntiRepeat;
            // moss: patches, prefers mortar and up-facing
            if (_Moss > 0.001)
            {
                float mossM = smoothstep(0.55, 0.8, wf.patchM + mortar * 0.18 + upness * 0.12) * _Moss;
                float3 mossCol = lerp(float3(0.10, 0.16, 0.05), float3(0.24, 0.34, 0.12), vnoise(p * 120.0));
                alb = lerp(alb, mossCol, mossM * 0.85);
                rough = lerp(rough, 1.0, mossM);
                height += mossM * 0.05;
            }
            // efflorescence: pale salt, stronger in mortar
            if (_Efflorescence > 0.001)
            {
                float salt = smoothstep(0.62, 0.85, wf.patchN + mortar * 0.15) * _Efflorescence;
                alb = lerp(alb, float3(0.82, 0.82, 0.78), salt * 0.7);
            }
            // soot + rain streaks (vertical, world-anchored): factor
            // precomputed in wf, identical for every projection axis.
            alb *= wf.sootFactor;
            // water damage / damp: darkens, saturates, wets (lower roughness),
            // strongest low on the wall where damp rises
            if (_Damp > 0.001)
            {
                float dampM = _Damp * saturate(smoothstep(0.45, 0.8, wf.patchM) * 0.7
                              + smoothstep(2.4, 0.15, wp.y) * 0.55);
                alb = lerp(alb, pow(alb, 1.35) * 0.55, dampM);
                rough *= 1.0 - dampM * 0.45;
            }
            // dry patches: pale, dusty, roughness back up
            if (_Dry > 0.001)
            {
                float dryM = _Dry * smoothstep(0.52, 0.85, wf.dryNoise);
                alb = lerp(alb, alb * 1.28 + float3(0.07, 0.06, 0.045), dryM * 0.75);
                rough = lerp(rough, 1.0, dryM * 0.6);
            }
            // paint: covers brick and mortar, worn at edges and patches
            if (_PaintAmount > 0.001)
            {
                float wear = _PaintWear * (0.6 * smoothstep(0.5, 0.85, fbm(p * 14.0 + 5.0))
                             + 0.7 * (1.0 - smoothstep(0.0, 0.012, l.edge)));
                float paintM = saturate(_PaintAmount * (1.0 - wear));
                float3 paint = _PaintColor.rgb * (0.92 + 0.16 * vnoise(p * 200.0));
                alb = lerp(alb, paint, paintM);
                rough = lerp(rough, 0.55, paintM * 0.7);
                height += paintM * 0.03;
            }
            Surf s;
            s.albedo = alb; s.height = height; s.roughness = saturate(rough); s.mortar = mortar;
            return s;
        }

        // Screen-space bump: perturb world normal from height gradient.
        float3 perturbNormal(float3 wp, float3 n, float height, float strength)
        {
            float3 dpx = ddx(wp), dpy = ddy(wp);
            float dhx = ddx(height), dhy = ddy(height);
            float3 r1 = cross(dpy, n), r2 = cross(n, dpx);
            float det = dot(dpx, r1);
            float3 grad = sign(det) * (dhx * r1 + dhy * r2);
            return normalize(abs(det) * n - strength * grad);
        }

        void surf(Input IN, inout SurfaceOutputStandard o)
        {
            float3 wp = IN.worldPos;
            float3 n = normalize(IN.worldNormal);
            float3 camVec = _WorldSpaceCameraPos - wp;
            float camDist = length(camVec);
            float3 viewDir = camVec / max(camDist, 0.0001);
            float rotRad = radians(_Rotation);
            float2 rotCS = float2(cos(rotRad), sin(rotRad));

            // --- Parallax occlusion mapping on the dominant projection plane ---
            // Gated for Quest: steps = 0, depth faded to ~0, or zero mortar
            // recess (flat heightfield — the march would return the start
            // point exactly) skips the march (uniform branch), and a near
            // head-on view whose max parallax offset is under 0.5 mm skips
            // it per fragment.
            float pomDepth = _POMDepth * saturate(1.0 - camDist / max(_POMFadeDistance, 0.01));
            float2 pomUV = IN.uv_MainTex * _UVScale;
            if (_POMSteps > 0.5 && pomDepth > 0.0004 && _MortarRecess > 0.0)
            {
                float3 an = abs(n);
                float3 axisU, axisV;
                if (an.x >= an.y && an.x >= an.z) { axisU = float3(0, 0, 1); axisV = float3(0, 1, 0); }
                else if (an.y >= an.z)            { axisU = float3(1, 0, 0); axisV = float3(0, 0, 1); }
                else                              { axisU = float3(1, 0, 0); axisV = float3(0, 1, 0); }
                float2 planeUV = _Triplanar > 0.5
                    ? rot2cs(float2(dot(wp, axisU), dot(wp, axisV)), rotCS)
                    : IN.uv_MainTex * _UVScale;
                float2 viewUV = float2(dot(viewDir, axisU), dot(viewDir, axisV));
                if (_Triplanar > 0.5) viewUV = rot2cs(viewUV, rotCS);
                float viewN = max(abs(dot(viewDir, n)), 0.18);
                float2 marchDir = viewUV / viewN; // tangent slope
                if (dot(marchDir, marchDir) * pomDepth * pomDepth > 2.5e-7)
                {
                    float steps = clamp(floor(_POMSteps + 0.5), 1.0, 24.0);
                    float layerH = 1.0 / steps;
                    float2 delta = marchDir * pomDepth / steps;
                    float2 curUV = planeUV;
                    float curLayer = 1.0;
                    float curH = layoutHeight(curUV);
                    // Height at prevUV (one step back), kept from the march:
                    // layoutHeight is deterministic, so reusing the sampled
                    // value is identical to re-evaluating it. -1 = not yet
                    // sampled (march broke before its first step); heights
                    // are in [0, 1], so the sentinel cannot collide.
                    float prevH = -1.0;
                    [loop]
                    for (int i = 0; i < 24; i++)
                    {
                        if (i >= (int)steps) break;
                        if (curLayer <= curH) break;
                        prevH = curH;
                        curUV -= delta;
                        curLayer -= layerH;
                        curH = layoutHeight(curUV);
                    }
                    // linear interpolation between last two layers
                    float2 prevUV = curUV + delta;
                    float after = curH - curLayer;
                    float before = (prevH >= 0.0 ? prevH : layoutHeight(prevUV))
                                   - (curLayer + layerH);
                    float t = after / max(after - before, 0.0001);
                    float2 finalUV = lerp(curUV, prevUV, saturate(t));
                    float2 off = finalUV - planeUV;
                    if (_Triplanar > 0.5)
                    {
                        float2 offW = rot2cs(off, float2(rotCS.x, -rotCS.y));
                        wp += axisU * offW.x + axisV * offW.y;
                    }
                    else
                    {
                        pomUV = finalUV; // UV mode: shade at the occluded UV point
                    }
                }
            }

            Surf s;
            if (_Triplanar > 0.5)
            {
                float3 w = pow(abs(n), _BlendSharpness);
                w /= max(w.x + w.y + w.z, 0.0001);
                // Skip axes contributing under 0.4%: on a flat wall this drops
                // two of the three projections entirely. Renormalised so the
                // blend does not darken. aa per axis is computed before the
                // branches (rotation preserves fwidth length).
                w *= step(0.004, w);
                w /= max(w.x + w.y + w.z, 0.0001);
                float aaX = saturate(1.0 - length(fwidth(wp.zy)) * 160.0) * 0.88 + 0.12;
                float aaY = saturate(1.0 - length(fwidth(wp.xz)) * 160.0) * 0.88 + 0.12;
                float aaZ = saturate(1.0 - length(fwidth(wp.xy)) * 160.0) * 0.88 + 0.12;
                WorldFields wf = worldFields(wp); // once, shared by all axes
                Surf sx; sx.albedo = 0; sx.height = 0; sx.roughness = 0; sx.mortar = 0;
                Surf sy = sx, sz = sx;
                if (w.x > 0.0) sx = shadeProj(rot2cs(wp.zy, rotCS), wp, 0.0, aaX, wf);
                if (w.y > 0.0) sy = shadeProj(rot2cs(wp.xz, rotCS), wp, saturate(n.y), aaY, wf);
                if (w.z > 0.0) sz = shadeProj(rot2cs(wp.xy, rotCS), wp, 0.0, aaZ, wf);
                s.albedo = sx.albedo * w.x + sy.albedo * w.y + sz.albedo * w.z;
                s.height = sx.height * w.x + sy.height * w.y + sz.height * w.z;
                s.roughness = sx.roughness * w.x + sy.roughness * w.y + sz.roughness * w.z;
                s.mortar = sx.mortar * w.x + sy.mortar * w.y + sz.mortar * w.z;
            }
            else
            {
                float aa = saturate(1.0 - length(fwidth(pomUV)) * 160.0) * 0.88 + 0.12;
                s = shadeProj(pomUV, wp, saturate(n.y), aa, worldFields(wp));
            }

            float3 pn = perturbNormal(IN.worldPos, n, s.height, _Relief * 0.06);
            // express perturbed world normal in the tangent frame built in vert()
            float3 t = abs(n.y) < 0.9 ? normalize(cross(float3(0, 1, 0), n))
                                      : normalize(cross(float3(1, 0, 0), n));
            float3 b = cross(n, t);
            o.Normal = normalize(float3(dot(pn, t), dot(pn, b), dot(pn, n)));
            o.Albedo = s.albedo;
            o.Metallic = 0.0;
            o.Smoothness = 1.0 - s.roughness;
            o.Occlusion = 1.0 - s.mortar * _MortarRecess * 0.35;
            o.Alpha = 1.0;
        }
        ENDCG
    }
    CustomEditor "BrickShaderGUI"
    FallBack "Diffuse"
}
