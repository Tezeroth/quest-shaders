// Brick - AltspaceVR / Unity 6000.3.21f1 / URP 17.4.0
// Creator SDK 4.0.46 (13 Dec 2026), standalone Quest assumed, Forward.
// Port of Quest/Brick (Unity 2022.3 Built-in RP surface shader).
// Same 38 properties, ranges, defaults and 17 preset PBR sets
// (Editor/BrickAltspaceShaderGUI.cs preset dropdown, editor-only);
// five bonds (Stretcher/Flemish/English/Stack/Herringbone),
// per-brick variation, mortar recess with normal relief + gated
// parallax occlusion mapping (POM), paint, weathering (moss, soot,
// efflorescence, rain streaks, damp, dry patches). Fully
// procedural: NO textures, zero texture memory. Maths and
// constants unchanged; URP includes/HLSL (see README Deviations).
// No Voronoi anywhere: layout is closed-form bond maths, detail is
// value noise / fbm, exactly as the original.
//
// PROJECTION / GEOMETRY
//   _Triplanar ON (default): world-anchored, STATIC architecture
//   only (walls, columns, steps, sculpted masses); brick size is
//   true metres from world space, no UVs or tangents needed. On a
//   moving object the pattern swims. _Triplanar OFF = UV mode
//   (cheaper, sticks to surface, needs clean unwrap; _UVScale =
//   pattern metres per UV unit; tangents still not required -
//   relief is screen-space derivative bump). Keep brickwork
//   within ~200 m of the world origin: world-space hashing loses
//   precision far out. Relief/POM are shading-only: silhouettes
//   do not move, no displacement.
//
// RENDERING / LIGHTING
//   Opaque, Queue Geometry, Cull Back, ZWrite On (original set no
//   Cull/ZWrite, so Unity defaults applied; explicit here).
//   Inside faces of open geometry will not draw. Lit by main
//   directional RECEIVING its shadow (GetMainLight(shadowCoord);
//   hard shadows on Quest, one cascade, 1024 map; no
//   _MAIN_LIGHT_SHADOWS_SCREEN variant - if a Windows project
//   enables screen-space shadows this material falls back to
//   unshadowed rather than failing) + additional point/spot/
//   directional lights in Forward (GetAdditionalLight loop,
//   _ADDITIONAL_LIGHTS; Quest max 4 extra lights per object, no
//   additional-light shadows - only the main directional casts
//   on Quest; Windows Forward+ additional lights are NOT looped
//   by this shader, use Forward there for lamp response) + SH
//   ambient (SampleSH; scene ambient, or one baked-probe ambient
//   per renderer - no lightmap/APV sample in this shader, a
//   stated deviation from the Built-in surface original) + baked
//   reflection probe (GlossyEnvironmentReflection, perceptual
//   roughness = computed roughness). Metallic 0, smoothness =
//   1 - roughness, mortar occlusion on indirect light, as the
//   original SurfaceOutputStandard values. Casts shadows
//   (ShadowCaster replaces FallBack "Diffuse" caster) and writes
//   depth for the Windows camera depth texture (DepthOnly). No
//   DepthNormals pass: Windows SSAO/decals get no correct
//   normals (Quest has neither). Place/bake a reflection probe
//   over glazed/wet brick, Type Baked (realtime probes do not
//   update on Quest), Probe Blending/Box Projection on in URP
//   assets including Android. Scene fog via MixFog, as original.
//
// NO GrabPass, NO Scene Color, NO Scene Depth / depth texture
// read, NO opaque texture: opaque/depth screen textures are OFF
// on Quest in AltspaceVR and this shader never needed them. No
// Stencil block: does not write passthrough stencil bit 128.
// Safe-level BS/Mobile restriction applies to other players'
// avatars/inventory, not world scene materials. Stereo macros
// are in this .shader file, in every pass (Builder VR-shaders
// check reads it). Camera position is shared/centre, so POM and
// specular agree in both eyes.
//
// COST: zero texture taps. Optimisation pass 17 Dec 2026
// (output-identical reuse / exact-zero skips only; no half
// precision added, existing precision preserved, no property,
// range, default or preset changed; no frame-time gain claimed
// - baseline headset test still pending, see page Performance
// dropdown for earlier-file size/hash). World-anchored
// weathering fields (two patch fbm, streaks, damp/dry masks,
// soot factor) are computed once per fragment and shared by
// every triplanar axis instead of once per axis; mortar speckle
// is skipped where the mortar mask is exactly 0 (brick face) and
// the brick stack where it is exactly 1 (joint centre); POM
// reuses the previous layer height instead of re-evaluating the
// layout at prevUV. Fragment maths at defaults: ~51 hash per
// blended axis (wobble 8, per-brick 3, mottling fbm 12, grain 4,
// grain-height fbm 12, pitting 4, mortar speckle 8 only where
// mortar shows) + 28 hash once (two patch fbm 24, streaks 4);
// vnoise = 4 hash, fbm = 12 hash. Flat wall usually pays one
// axis (~79 hash before the mortar-face skip, ~71 on the face;
// axes under 0.4% weight skipped); diagonal/curved faces pay
// 2-3 axes (~130 / ~181 hash before that skip). UV mode pays
// one axis. POM march is once on the dominant plane, gated:
// steps 0 / faded depth / head-on under 0.5 mm offset skips it;
// at default 8 steps worst case ~9 layoutHeight evaluations
// (~72 hash with wobble on) before the colour stack. Optional
// layers at 0 are uniform-gated and never evaluated. Plus one
// reflection-probe sample (skipped only at roughness exactly 1,
// where its term is exactly 0) and one shadow-map sample.
// Invocation counts, not measured frame times. Brick filling
// both eyes at a grazing angle (POM active) is worst case.
// Verification: NOT compiled in Unity 6000.3.21f1, NOT Altspace
// Builder upload-validated, NOT Quest frame-time tested.
Shader "Altspace/Brick"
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
        _BaseColor ("Base Colour", Color) = (0.49, 0.21, 0.13, 1)
        _VarColor ("Variation Colour", Color) = (0.55, 0.25, 0.14, 1)
        _PerBrickVariation ("Per-Brick Variation", Range(0, 1)) = 0.55
        _Mottling ("Within-Brick Mottling", Range(0, 1)) = 0.45
        [Header(Mortar)]
        _MortarColor ("Mortar Colour", Color) = (0.62, 0.58, 0.50, 1)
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
        _PaintColor ("Paint Colour", Color) = (0.85, 0.84, 0.80, 1)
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
        Tags { "RenderType"="Opaque" "Queue"="Geometry" "RenderPipeline"="UniversalPipeline" }
        LOD 300
        Cull Back
        ZWrite On

        Pass
        {
            Name "UniversalForward"
            Tags { "LightMode"="UniversalForward" }

            HLSLPROGRAM
            #pragma vertex vert
            #pragma fragment frag
            #pragma target 3.5
            #pragma multi_compile_instancing
            #pragma multi_compile_fog
            // Main-light shadow receiving, as the original surface
            // shader. No _MAIN_LIGHT_SHADOWS_SCREEN variant
            // (screen-space shadows are a Windows renderer
            // feature; Quest Forward does not use them) and no
            // soft-shadow keyword (Quest shadows are hard).
            #pragma multi_compile _ _MAIN_LIGHT_SHADOWS _MAIN_LIGHT_SHADOWS_CASCADE
            // Additional point/spot/directional lights in Forward
            // (Quest: max 4 extra per object). No
            // _ADDITIONAL_LIGHT_SHADOWS: only the main
            // directional casts shadows on Quest.
            #pragma multi_compile _ _ADDITIONAL_LIGHTS
            // Reflection-probe variants URP needs to select/blend/
            // box-project baked probes (same set as earlier ports).
            #pragma multi_compile_fragment _ _REFLECTION_PROBE_BLENDING
            #pragma multi_compile_fragment _ _REFLECTION_PROBE_BOX_PROJECTION
            #if UNITY_VERSION >= 60000100
            #pragma multi_compile_fragment _ _REFLECTION_PROBE_ATLAS
            #endif
            #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Core.hlsl"
            // Lighting.hlsl: GetMainLight(shadowCoord),
            // GetAdditionalLight(), SampleSH(), and (via
            // GlobalIllumination.hlsl)
            // GlossyEnvironmentReflection(). No lightmap/APV
            // keywords: neither is sampled (stated deviation).
            #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Lighting.hlsl"

            CBUFFER_START(UnityPerMaterial)
                float _Preset;
                float _Bond;
                float _BrickLength;
                float _BrickHeight;
                float _MortarWidth;
                float _Rotation;
                float _Seed;
                float4 _BaseColor;
                float4 _VarColor;
                float _PerBrickVariation;
                float _Mottling;
                float4 _MortarColor;
                float _MortarRecess;
                float _MortarRoughness;
                float _Roughness;
                float _Glaze;
                float _Relief;
                float _EdgeRound;
                float _Grain;
                float _Pitting;
                float _Wobble;
                float4 _PaintColor;
                float _PaintAmount;
                float _PaintWear;
                float _Moss;
                float _Soot;
                float _Efflorescence;
                float _Streaks;
                float _Damp;
                float _Dry;
                float _PatchScale;
                float _Triplanar;
                float _BlendSharpness;
                float _UVScale;
                float _AntiRepeat;
                float _POMDepth;
                float _POMSteps;
                float _POMFadeDistance;
            CBUFFER_END

            struct Attributes
            {
                float4 positionOS : POSITION;
                float3 normalOS : NORMAL;
                float2 uv : TEXCOORD0;
                UNITY_VERTEX_INPUT_INSTANCE_ID
            };

            struct Varyings
            {
                float4 positionCS : SV_POSITION;
                float3 positionWS : TEXCOORD0;
                float3 normalWS : TEXCOORD1;
                float2 uv : TEXCOORD2;
                float fogFactor : TEXCOORD3;
                float4 shadowCoord : TEXCOORD4;
                UNITY_VERTEX_INPUT_INSTANCE_ID
                UNITY_VERTEX_OUTPUT_STEREO
            };

            Varyings vert(Attributes input)
            {
                Varyings output;
                UNITY_SETUP_INSTANCE_ID(input);
                UNITY_TRANSFER_INSTANCE_ID(input, output);
                UNITY_INITIALIZE_VERTEX_OUTPUT_STEREO(output);
                output.positionWS = TransformObjectToWorld(input.positionOS.xyz);
                output.positionCS = TransformWorldToHClip(output.positionWS);
                output.normalWS = TransformObjectToWorldNormal(input.normalOS);
                output.uv = input.uv;
                output.fogFactor = ComputeFogFactor(output.positionCS.z);
                output.shadowCoord = TransformWorldToShadowCoord(output.positionWS);
                return output;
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

            // World-anchored weathering fields: functions of wp only,
            // so identical for every triplanar axis. Computed once per
            // fragment in frag and shared (optimisation pass); formulas
            // and gates unchanged from the per-axis version.
            struct Patch
            {
                float n;          // anti-repeat / efflorescence field
                float m;          // moss / soot / damp field
                float sootFactor; // 1 - saturate(soot+streaks) * 0.72
                float dryM;       // dry-patch mask (0 = layer off/absent)
                float dampM;      // damp mask (0 = layer off/absent)
            };
            Patch computePatch(float3 wp)
            {
                Patch pt;
                pt.n = 0.5; pt.m = 0.5;
                if (_AntiRepeat > 0.001 || _Efflorescence > 0.001)
                    pt.n = fbm(float2(wp.x + wp.z, wp.y) * 0.55 * _PatchScale + _Seed);
                if (_Moss > 0.001 || _Soot > 0.001 || _Damp > 0.001)
                    pt.m = fbm(float2(wp.z - wp.x, wp.y * 1.3) * 0.8 * _PatchScale + 13.1);
                float sootM = _Soot * (0.45 + 0.55 * pt.m);
                if (_Streaks > 0.001)
                    sootM += _Streaks * smoothstep(0.55, 0.9,
                             vnoise(float2((wp.x + wp.z) * 7.0, wp.y * 0.55))) * 0.5;
                pt.sootFactor = 1.0 - saturate(sootM) * 0.72;
                pt.dryM = 0.0;
                if (_Dry > 0.001)
                    pt.dryM = _Dry * smoothstep(0.52, 0.85,
                                 fbm(float2(wp.x - wp.z, wp.y) * 0.7 * _PatchScale + 31.7));
                pt.dampM = 0.0;
                if (_Damp > 0.001)
                    pt.dampM = _Damp * saturate(smoothstep(0.45, 0.8, pt.m) * 0.7
                                  + (1.0 - smoothstep(0.15, 2.4, wp.y)) * 0.55);
                return pt;
            }

            // aa (distance fade for fine detail) is computed by the caller,
            // unconditionally: no derivatives inside shadeProj, so skipping a
            // triplanar axis under a non-uniform branch stays well-defined.
            // Every optional layer is uniform-gated: at amount 0 its noise is
            // never evaluated (the branch is the same for every fragment).
            Surf shadeProj(float2 p, float upness, float aa, Patch pt)
            {
                Layout l = brickLayout(p);
                float bevel = 0.0015 + _EdgeRound * 0.012;
                float prof = smoothstep(-bevel, bevel, l.edge);
                float mortar = 1.0 - prof;
                // Per-brick hashes only where a consumer is switched on
                // (uniform gates; at defaults all three are computed).
                float h1 = 0.0, h2 = 0.0, h3 = 0.0;
                if (_PerBrickVariation > 0.0 || _Mottling > 0.001)
                    h1 = hash21(l.id + _Seed * 17.31);
                if (_PerBrickVariation > 0.0 || _Grain > 0.001)
                    h2 = hash21(l.id + 43.7 + _Seed * 9.13);
                if (_PerBrickVariation > 0.0 || _Pitting > 0.001)
                    h3 = hash21(l.id + 91.3 + _Seed * 3.71);
                // Brick stack skipped where mortar mask is exactly 1
                // (joint centre: lerp(brick, mort, 1) == mort) and mortar
                // speckle skipped where it is exactly 0 (brick face:
                // lerp(brick, mort, 0) == brick). Exact-zero skips only;
                // no derivatives in here, so the branch is well-defined.
                float3 alb;
                if (mortar < 1.0)
                {
                    // brick colour: per-brick mix + value/hue jitter + mottling
                    float3 brick = lerp(_BaseColor.rgb, _VarColor.rgb, h1 * _PerBrickVariation);
                    brick *= 0.82 + 0.36 * h2 * _PerBrickVariation + (1.0 - _PerBrickVariation) * 0.18;
                    brick = lerp(brick, brick * float3(1.08, 0.94, 0.88), (h3 - 0.5) * _PerBrickVariation);
                    if (_Mottling > 0.001)
                        brick *= 1.0 + (fbm(p * 26.0 + h1 * 40.0) - 0.5) * 0.55 * _Mottling * aa;
                    if (_Grain > 0.001)
                        brick *= 1.0 + (vnoise(p * 320.0) - 0.5) * 0.28 * _Grain * aa;
                    alb = brick;
                    if (mortar > 0.0)
                    {
                        // mortar: sandy speckle
                        float3 mort = _MortarColor.rgb * (0.82 + 0.36 * vnoise(p * 90.0));
                        mort *= 0.9 + 0.2 * vnoise(p * 380.0);
                        alb = lerp(brick, mort, mortar);
                    }
                }
                else
                {
                    float3 mort = _MortarColor.rgb * (0.82 + 0.36 * vnoise(p * 90.0));
                    mort *= 0.9 + 0.2 * vnoise(p * 380.0);
                    alb = mort;
                }
                float rough = lerp(_Roughness, _MortarRoughness, mortar);
                if (_Glaze > 0.0) rough *= 1.0 - _Glaze * 0.75 * (1.0 - mortar);
                // height: recess + face unevenness + grain + pitting
                float height = lerp(1.0 - _MortarRecess, 1.0, prof);
                if (_Grain > 0.001 && mortar < 1.0)
                    height += (fbm(p * 34.0 + h2 * 20.0) - 0.5) * 0.10 * _Grain * aa * (1.0 - mortar);
                if (_Pitting > 0.001)
                {
                    float pit = smoothstep(0.78, 0.95, vnoise(p * 150.0 + h3 * 30.0));
                    height -= pit * 0.35 * _Pitting * (1.0 - mortar);
                    alb *= 1.0 - pit * 0.25 * _Pitting;
                }
                // weathering patches (macro, anti-repeat): fields shared
                // across axes via pt (see computePatch)
                float patchN = pt.n, patchM = pt.m;
                if (_AntiRepeat > 0.001)
                    alb *= 1.0 + (patchN - 0.5) * 0.36 * _AntiRepeat;
                // moss: patches, prefers mortar and up-facing
                if (_Moss > 0.001)
                {
                    float mossM = smoothstep(0.55, 0.8, patchM + mortar * 0.18 + upness * 0.12) * _Moss;
                    float3 mossCol = lerp(float3(0.10, 0.16, 0.05), float3(0.24, 0.34, 0.12), vnoise(p * 120.0));
                    alb = lerp(alb, mossCol, mossM * 0.85);
                    rough = lerp(rough, 1.0, mossM);
                    height += mossM * 0.05;
                }
                // efflorescence: pale salt, stronger in mortar
                if (_Efflorescence > 0.001)
                {
                    float salt = smoothstep(0.62, 0.85, patchN + mortar * 0.15) * _Efflorescence;
                    alb = lerp(alb, float3(0.82, 0.82, 0.78), salt * 0.7);
                }
                // soot + rain streaks (vertical, world-anchored): factor
                // precomputed once in computePatch
                alb *= pt.sootFactor;
                // water damage / damp: darkens, saturates, wets (lower roughness),
                // strongest low on the wall where damp rises. Mask shared
                // via pt; mask exactly 0 = identity, skipped.
                if (pt.dampM > 0.0)
                {
                    alb = lerp(alb, pow(alb, 1.35) * 0.55, pt.dampM);
                    rough *= 1.0 - pt.dampM * 0.45;
                }
                // dry patches: pale, dusty, roughness back up (mask via pt)
                if (pt.dryM > 0.0)
                {
                    alb = lerp(alb, alb * 1.28 + float3(0.07, 0.06, 0.045), pt.dryM * 0.75);
                    rough = lerp(rough, 1.0, pt.dryM * 0.6);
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
                if (strength == 0.0) return n; // Relief 0: exact identity
                float3 dpx = ddx(wp), dpy = ddy(wp);
                float dhx = ddx(height), dhy = ddy(height);
                float3 r1 = cross(dpy, n), r2 = cross(n, dpx);
                float det = dot(dpx, r1);
                float3 grad = sign(det) * (dhx * r1 + dhy * r2);
                return normalize(abs(det) * n - strength * grad);
            }

            // One light's diffuse + dielectric specular. Metallic
            // is 0 (original), so F0 = 0.04; smoothness =
            // 1 - roughness (original SurfaceOutputStandard).
            float3 shadeLight(float3 albedo, float3 n, float3 v,
                              float roughness, Light light)
            {
                float3 l = light.direction;
                float ndl = saturate(dot(n, l));
                if (ndl <= 0.0) return float3(0, 0, 0);
                float spec = 0.0;
                if (roughness < 1.0) // at roughness 1 the term is exactly 0
                {
                    float3 h = normalize(l + v);
                    float ndh = saturate(dot(n, h));
                    float vdh = saturate(dot(v, h));
                    float fres = 0.04 + 0.96 * pow(1.0 - vdh, 5.0);
                    float shininess = exp2((1.0 - roughness) * 10.0 + 1.0);
                    spec = pow(ndh, shininess) * fres
                         * (1.0 - roughness);
                }
                float3 atten = light.color * light.distanceAttenuation
                             * light.shadowAttenuation;
                return atten * ndl * (albedo + spec);
            }

            half4 frag(Varyings input) : SV_Target
            {
                UNITY_SETUP_INSTANCE_ID(input);
                UNITY_SETUP_STEREO_EYE_INDEX_POST_VERTEX(input);
                float3 wp = input.positionWS;
                float3 n = normalize(input.normalWS);
                float3 camVec = GetCameraPositionWS() - wp;
                float camDist = length(camVec);
                float3 viewDir = camVec / max(camDist, 0.0001);
                float2 rotCS = float2(1.0, 0.0); // _Rotation 0 exactly
                if (_Rotation != 0.0)
                {
                    float rotRad = radians(_Rotation);
                    rotCS = float2(cos(rotRad), sin(rotRad));
                }

                // --- Parallax occlusion mapping on the dominant
                // projection plane --- Gated three ways for Quest:
                // steps = 0 or depth faded to ~0 skips the march
                // (uniform branch), and a near head-on view whose
                // max parallax offset is under 0.5 mm skips it
                // per fragment. Maths unchanged from original.
                float pomDepth = _POMDepth * saturate(1.0 - camDist / max(_POMFadeDistance, 0.01));
                float2 pomUV = input.uv * _UVScale;
                if (_POMSteps > 0.5 && pomDepth > 0.0004)
                {
                    float3 an = abs(n);
                    float3 axisU, axisV;
                    if (an.x >= an.y && an.x >= an.z) { axisU = float3(0, 0, 1); axisV = float3(0, 1, 0); }
                    else if (an.y >= an.z)            { axisU = float3(1, 0, 0); axisV = float3(0, 0, 1); }
                    else                              { axisU = float3(1, 0, 0); axisV = float3(0, 1, 0); }
                    float2 planeUV = _Triplanar > 0.5
                        ? rot2cs(float2(dot(wp, axisU), dot(wp, axisV)), rotCS)
                        : input.uv * _UVScale;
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
                        float prevH = 0.0;
                        bool havePrevH = false;
                        [loop]
                        for (int i = 0; i < 24; i++)
                        {
                            if (i >= (int)steps) break;
                            if (curLayer <= curH) break;
                            prevH = curH; havePrevH = true;
                            curUV -= delta;
                            curLayer -= layerH;
                            curH = layoutHeight(curUV);
                        }
                        // linear interpolation between last two layers.
                        // prevUV is the previous march position, whose
                        // height was already evaluated (reuse, identical
                        // value); only a first-step break never evaluated it.
                        float2 prevUV = curUV + delta;
                        float after = curH - curLayer;
                        float before = (havePrevH ? prevH : layoutHeight(prevUV))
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

                Patch pt = computePatch(wp);
                Surf s;
                if (_Triplanar > 0.5)
                {
                    float3 w = pow(abs(n), _BlendSharpness);
                    w /= max(w.x + w.y + w.z, 0.0001);
                    // Skip axes contributing under 0.4%: on a flat
                    // wall this drops two of the three projections
                    // entirely. Renormalised so the blend does not
                    // darken. aa per axis is computed before the
                    // branches (rotation preserves fwidth length).
                    w *= step(0.004, w);
                    w /= max(w.x + w.y + w.z, 0.0001);
                    float3 fw = fwidth(wp); // componentwise: same values
                    float aaX = saturate(1.0 - length(fw.zy) * 160.0) * 0.88 + 0.12;
                    float aaY = saturate(1.0 - length(fw.xz) * 160.0) * 0.88 + 0.12;
                    float aaZ = saturate(1.0 - length(fw.xy) * 160.0) * 0.88 + 0.12;
                    Surf sx; sx.albedo = 0; sx.height = 0; sx.roughness = 0; sx.mortar = 0;
                    Surf sy = sx, sz = sx;
                    if (w.x > 0.0) sx = shadeProj(rot2cs(wp.zy, rotCS), 0.0, aaX, pt);
                    if (w.y > 0.0) sy = shadeProj(rot2cs(wp.xz, rotCS), saturate(n.y), aaY, pt);
                    if (w.z > 0.0) sz = shadeProj(rot2cs(wp.xy, rotCS), 0.0, aaZ, pt);
                    s.albedo = sx.albedo * w.x + sy.albedo * w.y + sz.albedo * w.z;
                    s.height = sx.height * w.x + sy.height * w.y + sz.height * w.z;
                    s.roughness = sx.roughness * w.x + sy.roughness * w.y + sz.roughness * w.z;
                    s.mortar = sx.mortar * w.x + sy.mortar * w.y + sz.mortar * w.z;
                }
                else
                {
                    float aa = saturate(1.0 - length(fwidth(pomUV)) * 160.0) * 0.88 + 0.12;
                    s = shadeProj(pomUV, saturate(n.y), aa, pt);
                }

                // Perturbed world normal directly (original
                // expressed it in a tangent frame for the surface
                // shader; same vector, no tangents needed).
                float3 pn = perturbNormal(input.positionWS, n, s.height, _Relief * 0.06);
                float occlusion = 1.0 - s.mortar * _MortarRecess * 0.35;

                // Lighting: main directional (shadow-receiving) +
                // additional Forward lights + SH ambient + baked
                // reflection probe. Occlusion on indirect only,
                // as Standard. Guarded zero-sun when no main
                // light (ambient/probe/additional remain).
                float3 col = s.albedo * SampleSH(pn) * occlusion;
                Light mainLight = GetMainLight(input.shadowCoord);
                if (length(mainLight.direction) > 0.0001)
                    col += shadeLight(s.albedo, pn, viewDir,
                                      s.roughness, mainLight);
                #if defined(_ADDITIONAL_LIGHTS)
                uint pixelLightCount = GetAdditionalLightsCount();
                for (uint lightIndex = 0; lightIndex < pixelLightCount; lightIndex++)
                {
                    Light additionalLight = GetAdditionalLight(
                        lightIndex, input.positionWS, half4(1, 1, 1, 1));
                    col += shadeLight(s.albedo, pn, viewDir,
                                      s.roughness, additionalLight);
                }
                #endif
                if (s.roughness < 1.0) // at roughness 1 the term is exactly 0
                {
                    float3 reflDir = reflect(-viewDir, pn);
                    float3 probeCol = GlossyEnvironmentReflection(
                        reflDir, input.positionWS, s.roughness, occlusion);
                    float fresEnv = 0.04 + 0.96 * pow(
                        1.0 - saturate(dot(pn, viewDir)), 5.0);
                    col += probeCol * fresEnv * (1.0 - s.roughness);
                }

                col = MixFog(col, input.fogFactor);
                return half4(col, 1.0);
            }

            ENDHLSL
        }

        // Shadow casting, replacing original FallBack "Diffuse"
        // caster. Opaque, no alpha test, no displacement (relief/
        // POM are shading-only, so cast shadow matches silhouette
        // in both versions).
        Pass
        {
            Name "ShadowCaster"
            Tags { "LightMode"="ShadowCaster" }
            ZWrite On
            ZTest LEqual
            ColorMask 0
            Cull Back

            HLSLPROGRAM
            #pragma vertex vert
            #pragma fragment frag
            #pragma target 3.5
            #pragma multi_compile_instancing
            #pragma multi_compile_vertex _ _CASTING_PUNCTUAL_LIGHT_SHADOW
            #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Core.hlsl"
            #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Shadows.hlsl"

            struct Attributes
            {
                float4 positionOS : POSITION;
                float3 normalOS : NORMAL;
                UNITY_VERTEX_INPUT_INSTANCE_ID
            };

            struct Varyings
            {
                float4 positionCS : SV_POSITION;
                UNITY_VERTEX_INPUT_INSTANCE_ID
                UNITY_VERTEX_OUTPUT_STEREO
            };

            Varyings vert(Attributes input)
            {
                Varyings output;
                UNITY_SETUP_INSTANCE_ID(input);
                UNITY_TRANSFER_INSTANCE_ID(input, output);
                UNITY_INITIALIZE_VERTEX_OUTPUT_STEREO(output);
                float3 positionWS = TransformObjectToWorld(input.positionOS.xyz);
                float3 normalWS = TransformObjectToWorldNormal(input.normalOS);
                output.positionCS = GetShadowPositionHClip(positionWS, normalWS);
                return output;
            }

            half4 frag(Varyings input) : SV_Target
            {
                UNITY_SETUP_INSTANCE_ID(input);
                UNITY_SETUP_STEREO_EYE_INDEX_POST_VERTEX(input);
                return 0;
            }
            ENDHLSL
        }

        // Camera depth texture on Windows (Quest opaque/depth
        // OFF, so unused there). This shader never reads the
        // depth texture.
        Pass
        {
            Name "DepthOnly"
            Tags { "LightMode"="DepthOnly" }
            ZWrite On
            ColorMask R
            Cull Back

            HLSLPROGRAM
            #pragma vertex vert
            #pragma fragment frag
            #pragma target 3.5
            #pragma multi_compile_instancing
            #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Core.hlsl"

            struct Attributes
            {
                float4 positionOS : POSITION;
                UNITY_VERTEX_INPUT_INSTANCE_ID
            };

            struct Varyings
            {
                float4 positionCS : SV_POSITION;
                UNITY_VERTEX_INPUT_INSTANCE_ID
                UNITY_VERTEX_OUTPUT_STEREO
            };

            Varyings vert(Attributes input)
            {
                Varyings output;
                UNITY_SETUP_INSTANCE_ID(input);
                UNITY_TRANSFER_INSTANCE_ID(input, output);
                UNITY_INITIALIZE_VERTEX_OUTPUT_STEREO(output);
                output.positionCS = TransformObjectToHClip(input.positionOS.xyz);
                return output;
            }

            half4 frag(Varyings input) : SV_Target
            {
                UNITY_SETUP_INSTANCE_ID(input);
                UNITY_SETUP_STEREO_EYE_INDEX_POST_VERTEX(input);
                return 0;
            }
            ENDHLSL
        }
    }
    CustomEditor "BrickAltspaceShaderGUI"
    FallBack Off
}
