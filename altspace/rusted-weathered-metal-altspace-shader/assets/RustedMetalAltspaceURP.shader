// Rusted Weathered Metal - AltspaceVR / Unity 6000.3.21f1 / URP 17.4.0
// Creator SDK 4.0.46 (13 Dec 2026), standalone Quest assumed, Forward.
// Port of Quest/RustedMetal (Unity 2022.3 Built-in RP surface shader).
// Same 42 properties, ranges, defaults, 23 preset PBR sets, five
// patterns (none, plate+rivets, corrugated 76mm, diamond tread, panel
// seams), smart masks (curvature edge, up-facing pooling, gravity
// streaks, cavity), derivative relief + gated POM. Fully procedural:
// NO textures, zero texture memory. Maths/constants unchanged.
// Editor scripts: RustedMetalAltspaceShaderGUI.cs (preset dropdown)
// and RustedMetalAltspaceBakeWindow.cs (tileable bake, _BakeMode/
// _BakePeriod), editor-only; C# does not run in published worlds.
//
// PROJECTION / GEOMETRY (1 unit = 1 m)
//   Triplanar (default, _Projection 0): world metres, no UVs/tangents,
//   pattern per contributing axis (an axis is skipped when
//   pow(abs(normal component), _BlendSharpness) < 0.004; at the
//   default sharpness 6 that is a component below about 0.40). UV (1): one
//   evaluation, pattern sticks to moving objects, needs clean unwrap.
//   World-anchored triplanar swims on moving meshes. Duplicate the
//   material per pattern/piece type. Keep metalwork within ~200 m of
//   origin (world-space hashing precision). Relief/POM shading-only.
//
// RENDERING / LIGHTING
//   Opaque, Queue Geometry, Cull Back, ZWrite On explicit. Main
//   directional RECEIVING its shadow (GetMainLight(shadowCoord);
//   hard, one cascade, 1024 on Quest; no _SCREEN variant - Windows
//   screen-space shadows fall back unshadowed) + additional Forward
//   lights (Quest max 4/object, no lamp shadows; Windows Forward+
//   lamps NOT looped, use Forward) + SampleSH ambient (no
//   lightmap/APV sample - stated deviation) + baked reflection
//   probe (GlossyEnvironmentReflection; Type Baked, realtime probes
//   frozen on Quest; Probe Blending/Box Projection on incl.
//   Android). Metallic honoured: diffuse scaled by (1-metallic),
//   F0 tinted by albedo - polished gold/silver live by the probe.
//   Occlusion on indirect. ShadowCaster + DepthOnly explicit
//   (replace FallBack "Diffuse"); no DepthNormals. MixFog.
//   _BakeMode>0 unlit bake channels (1 albedo, 2 normal, 3 height,
//   4 mask R=rough G=metal B=AO; smart masks excluded); 0 in worlds.
//
// UNITY 6 / URP PERFORMANCE FEATURES
//   All 42 properties in one UnityPerMaterial CBUFFER in Properties
//   order = SRP Batcher compatible; half4 output; [loop] POM march
//   (already in original); probe atlas/blending/box-projection
//   variants; explicit ShadowCaster/DepthOnly; multi_compile_
//   instancing. No custom keywords beyond URP light/probe/fog.
//
// NO GrabPass, NO Scene Color, NO Scene Depth / depth texture read,
// NO opaque texture (OFF on Quest in AltspaceVR; never needed).
// No Stencil block: does not write passthrough stencil bit 128.
// Safe BS/Mobile restriction = other players' avatars/inventory,
// not world materials. Stereo macros in this file, every pass
// (Builder VR-shaders check reads it). Centre camera position, so
// POM/specular agree in both eyes. Curvature mask uses fwidth of
// the interpolated normal - same in both eyes by construction.
//
// COST: zero texture taps. One evalPlane ~82 hash/pixel at defaults
// before the 2026-12-17 exact-zero/early-out pass (macro fbm 12,
// rust fbm 12 + fbm2 8, paint fbm 12 + chip fbm2 8, pitting 3x3
// cells 18, scratches fbm2 8, grain vnoise 4; salt fbm2 8 gated
// off at default; vnoise=4, fbm=12, fbm2=8). That pass is output-
// identical for valid inputs: scratch breaks fbm2 skipped where
// the scratch line mask is exactly 0 (most pixels, so the 8 hash
// usually do not run); POM reuses the previous height instead of
// re-evaluating heightField for the interpolation endpoint (one
// fewer ~12-hash eval per march that takes a step); triplanar AA
// reuses one fwidth(wp); per-light f0/shininess/diffuse hoisted;
// back-facing lights, fully-metallic SH and roughness-1 probe
// samples early-out at exact zero; macro/paint/grain/streak/crust
// noise gated at exact-zero settings; rivet distances skipped
// where the halo is exactly 0. No property, default, precision
// or keyword change; no half precision added. Triplanar 2-3 axes
// ~164/246 before scratch early-out; UV one plane ~82. POM gated
// (steps 0 / faded / head-on <0.5mm skips); 8 steps worst ~9
// heightField evals ~108 hash (fbm crust per step) before colour
// when a step is taken. Plus probe + shadow samples.
// Invocation counts, not frame times; no frame-time gain claimed.
// If an earlier build is used as a baseline, compare the same
// scene and view; no frame-time gain is claimed here.
// GATED OPTIONS: no separate Performance property and no custom
// keyword. POM (_POMSteps <= 0.5), Pitting/Scratches/Salt
// (<= 0.01), Paint coverage 0, Grain 0, Streaks 0 and Relief 0
// skip the work named in the code by uniform branch; the values
// are saved in the material. Defaults are POM 8, Pitting 0.55,
// Scratches 0.3, Salt 0. Changing them changes the look.
// BAKE: _BakeMode 1-4 with _BakePeriod > 0 is Editor-window use.
// Edge/streak inputs are 0 and the up-facing input is fixed at
// 0.25. Noise frequencies snap to the period, but pitting cell
// jitter and plate/tread tone hashes are not period-wrapped, so
// check tile seams when those features are active. Bake run,
// Unity compile, Altspace upload and Quest frame time unverified.
// Verification: NOT compiled in Unity 6000.3.21f1, NOT Altspace
// Builder upload-validated, NOT Quest frame-time tested.
Shader "Altspace/RustedMetal"
{
    Properties
    {
        [Header(Preset PBR set - needs Editor folder)]
        [Enum(Custom,0,Rusty Farm Gate,1,Black Cast Iron,2,Corten Weathering Steel,3,Galvanized Corrugated Sheet,4,Ship Hull Plate,5,Old Car Enamel Red,6,Industrial Grey Beam,7,Bare Mill-Scale Steel,8,Copper Verdigris,9,Bronze Tarnished,10,White Enamel, Rust Bleed,11,Riveted Water Tank,12,Diamond Tread Walkway,13,Railway Iron,14,Farm Machinery Red,15,Blue Barrel Drum,16,Forge / Burnt Iron,17,Seaside Railing,18,Bronze Polished,19,Gold Tarnished,20,Gold Polished,21,Silver Tarnished,22,Silver Polished,23)]
        _Preset ("Preset (applies set, then tweak freely)", Float) = 1
        [Header(Paint layer)]
        _PaintColor ("Paint colour", Color) = (0.0331, 0.0844, 0.0497, 1)
        _PaintCover ("Paint coverage", Range(0, 1)) = 0.72
        _PaintRoughness ("Paint roughness", Range(0.05, 1)) = 0.5
        _PaintFade ("Paint fade / chalking", Range(0, 1)) = 0.35
        _Flaking ("Paint flaking / chips", Range(0, 1)) = 0.6
        [Header(Base metal)]
        _MetalColor ("Metal colour", Color) = (0.1845, 0.2016, 0.2159, 1)
        _MetalRoughness ("Metal roughness", Range(0.05, 1)) = 0.42
        _Metallic ("Metallic (bare metal)", Range(0, 1)) = 1
        [Header(Rust / corrosion)]
        _RustAmount ("Rust amount", Range(0, 1)) = 0.55
        _RustScale ("Rust scale", Range(0.2, 4)) = 1
        _RustDark ("Rust dark (old centre)", Color) = (0.0497, 0.0137, 0.0044, 1)
        _RustBright ("Rust bright (fresh edge)", Color) = (0.3916, 0.0931, 0.0176, 1)
        _EdgeRust ("Edge / curvature rust", Range(0, 1)) = 0.65
        _UpRust ("Up-facing pooling rust", Range(0, 1)) = 0.45
        _Streaks ("Gravity rust streaks", Range(0, 1)) = 0.5
        _Pitting ("Pitting", Range(0, 1)) = 0.55
        [Header(Wear and dirt)]
        _EdgeWear ("Edge wear (bright metal)", Range(0, 1)) = 0.45
        _Scratches ("Scratches", Range(0, 1)) = 0.3
        _Grime ("Grime", Range(0, 1)) = 0.3
        _Dust ("Dust (up-facing)", Range(0, 1)) = 0.25
        _Salt ("Salt / white corrosion", Range(0, 1)) = 0
        _Wet ("Wet (darken + sheen)", Range(0, 1)) = 0
        [Header(Pattern)]
        [Enum(None,0,Plate and Rivets,1,Corrugated,2,Diamond Tread,3,Panel Seams,4)] _Pattern ("Pattern", Float) = 0
        _PlateSize ("Plate size (m)", Range(0.15, 2)) = 0.6
        _RivetSize ("Rivet radius (m)", Range(0.005, 0.06)) = 0.016
        _SeamDepth ("Seam / profile depth", Range(0, 1)) = 0.7
        [Header(Projection)]
        [Enum(Triplanar,0,UV,1)] _Projection ("Projection", Float) = 0
        _PatternScale ("Pattern scale (x, smaller = bigger features)", Range(0.25, 4)) = 1
        _BlendSharpness ("Triplanar blend sharpness", Range(1, 16)) = 6
        _UVScale ("UV scale X (m per UV unit)", Range(0.1, 20)) = 2
        _UVScaleY ("UV scale Y (m per UV unit)", Range(0.1, 20)) = 2
        _Rotation ("Projection rotation (deg)", Range(-90, 90)) = 0
        _Seed ("Variation seed", Range(0, 100)) = 7
        _AntiRepeat ("Anti-repeat macro variation", Range(0, 1)) = 0.5
        [Header(Relief and POM - Quest gate)]
        _Relief ("Relief strength (normal)", Range(0, 2)) = 1
        _Grain ("Surface grain", Range(0, 1)) = 0.5
        _POMDepth ("POM depth (m)", Range(0, 0.05)) = 0.012
        _POMSteps ("POM steps (0 = off)", Range(0, 24)) = 8
        _POMFadeDistance ("POM fade distance (m)", Range(2, 60)) = 20
        [Header(Bake - used by Editor bake window)]
        [HideInInspector] _BakeMode ("Bake Mode", Float) = 0
        [HideInInspector] _BakePeriod ("Bake Period (m)", Float) = 0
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
            #pragma multi_compile _ _MAIN_LIGHT_SHADOWS _MAIN_LIGHT_SHADOWS_CASCADE
            #pragma multi_compile _ _ADDITIONAL_LIGHTS
            #pragma multi_compile_fragment _ _REFLECTION_PROBE_BLENDING
            #pragma multi_compile_fragment _ _REFLECTION_PROBE_BOX_PROJECTION
            #if UNITY_VERSION >= 60000100
            #pragma multi_compile_fragment _ _REFLECTION_PROBE_ATLAS
            #endif
            #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Core.hlsl"
            #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Lighting.hlsl"

            CBUFFER_START(UnityPerMaterial)
                float _Preset;
                float4 _PaintColor;
                float _PaintCover;
                float _PaintRoughness;
                float _PaintFade;
                float _Flaking;
                float4 _MetalColor;
                float _MetalRoughness;
                float _Metallic;
                float _RustAmount;
                float _RustScale;
                float4 _RustDark;
                float4 _RustBright;
                float _EdgeRust;
                float _UpRust;
                float _Streaks;
                float _Pitting;
                float _EdgeWear;
                float _Scratches;
                float _Grime;
                float _Dust;
                float _Salt;
                float _Wet;
                float _Pattern;
                float _PlateSize;
                float _RivetSize;
                float _SeamDepth;
                float _Projection;
                float _PatternScale;
                float _BlendSharpness;
                float _UVScale;
                float _UVScaleY;
                float _Rotation;
                float _Seed;
                float _AntiRepeat;
                float _Relief;
                float _Grain;
                float _POMDepth;
                float _POMSteps;
                float _POMFadeDistance;
                float _BakeMode;
                float _BakePeriod;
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

float hash21(float2 p){p=frac(p*float2(123.34,456.21));p+=dot(p,p+45.32);return frac(p.x*p.y);}
// Value noise with optional cell period (per > 0 wraps cell indices, used
// by the bake window so baked textures tile; per = 0 is plain noise).
float vnoise(float2 p,float per){float2 i=floor(p),f=frac(p);f=f*f*(3.0-2.0*f);
 if(per>0.5) i=i-per*floor(i/per);
 float2 i1=i+1.0; if(per>0.5) i1=i1-per*floor(i1/per);
 float a=hash21(i),b=hash21(float2(i1.x,i.y)),c=hash21(float2(i.x,i1.y)),d=hash21(i1);
 return lerp(lerp(a,b,f.x),lerp(c,d,f.x),f.y);}
float fbm(float2 p,float per){return vnoise(p,per)*0.55+vnoise(p*2.0+13.7,per*2.0)*0.30+vnoise(p*4.0+7.3,per*4.0)*0.15;}
float fbm2(float2 p,float per){return vnoise(p,per)*0.65+vnoise(p*2.0+9.1,per*2.0)*0.35;}
// Bake helpers: snap a noise frequency so a whole number of cells fits the
// bake period, making that layer tile exactly.
float freqAdj(float f){ if(_BakePeriod>0.001) return max(1.0,round(f*_BakePeriod))/_BakePeriod; return f; }
float perFor(float f){ if(_BakePeriod>0.001) return max(1.0,round(f*_BakePeriod)); return 0.0; }
float2 rot2cs(float2 p,float2 cs){return float2(cs.x*p.x-cs.y*p.y,cs.y*p.x+cs.x*p.y);}

struct Pat { float h; float seam; float rivet; float halo; float crest; float tone; };
// Pattern heightfield + cavity/crest masks in pattern metres.
Pat patternField(float2 q, int pat)
{
    Pat r; r.h = 0.0; r.seam = 0.0; r.rivet = 0.0; r.halo = 0.0; r.crest = 0.0; r.tone = 0.5;
    if (pat == 1 || pat == 4)
    {
        float2 cell = q / _PlateSize;
        float2 f = frac(cell);
        float dEdge = min(min(f.x, 1.0 - f.x), min(f.y, 1.0 - f.y)) * _PlateSize;
        r.seam = smoothstep(0.014, 0.002, dEdge);
        r.h -= r.seam * 0.55 * _SeamDepth;
        r.tone = hash21(floor(cell) + _Seed * 3.17);
        if (pat == 1)
        {
            float spacing = _PlateSize * 0.25;
            float inset = clamp(_PlateSize * 0.09, 0.03, 0.09);
            // Exact-zero early-out: every rivet centre lies on one of
            // the four inset lines, so the nearest-centre distance is
            // at least the distance to the nearest line. Beyond the
            // halo radius rivet and halo are both exactly 0.
            float2 lc = f * _PlateSize;
            float lineDist = min(min(abs(lc.y - inset),
                                     abs(lc.y - (_PlateSize - inset))),
                                 min(abs(lc.x - inset),
                                     abs(lc.x - (_PlateSize - inset))));
            if (lineDist < _RivetSize * 3.4)
            {
                float2 base = floor(cell) * _PlateSize;
                float2 c1 = float2(round(q.x / spacing) * spacing, base.y + inset);
                float2 c2 = float2(round(q.x / spacing) * spacing, base.y + _PlateSize - inset);
                float2 c3 = float2(base.x + inset, round(q.y / spacing) * spacing);
                float2 c4 = float2(base.x + _PlateSize - inset, round(q.y / spacing) * spacing);
                float d = min(min(length(q - c1), length(q - c2)),
                              min(length(q - c3), length(q - c4)));
                r.rivet = smoothstep(_RivetSize, _RivetSize * 0.45, d);
                r.h += r.rivet * 0.6;
                r.halo = smoothstep(_RivetSize * 3.4, _RivetSize * 1.15, d) * (1.0 - r.rivet);
                r.crest = r.rivet;
            }
        }
    }
    else if (pat == 2)
    {
        // Corrugated sheet: standard 76 mm pitch.
        float ph = sin(q.x * 82.67);
        r.h += ph * 0.48 * _SeamDepth;
        r.crest = smoothstep(0.55, 0.95, ph);
        r.seam = smoothstep(-0.55, -0.95, ph); // trough = cavity
    }
    else if (pat == 3)
    {
        // Diamond tread: alternating diagonal bars, cell = plate/4 so the
        // bake period (whole plates) always contains whole tread cells.
        float s = _PlateSize * 0.25;
        float2 g = q / s;
        float2 id = floor(g);
        float2 f = frac(g) - 0.5;
        float parity = frac((id.x + id.y) * 0.5) * 2.0; // 0 or 1
        float ang = lerp(0.7854, -0.7854, parity);
        float2 uv = rot2cs(f, float2(cos(ang), sin(ang)));
        float2 dd = max(abs(uv) - float2(0.30, 0.055), 0.0);
        float bar = smoothstep(0.10, 0.015, length(dd));
        r.h += bar * 0.55 * _SeamDepth;
        r.crest = bar;
        r.tone = hash21(id + _Seed * 1.31);
    }
    return r;
}

// Pitted corrosion: jittered cell points, dark pits where points land.
float pitMask(float2 p)
{
    float2 id = floor(p);
    float best = 8.0;
    for (int j = -1; j <= 1; j++)
    for (int i = -1; i <= 1; i++)
    {
        float2 c = id + float2(i, j);
        float2 pt = c + float2(hash21(c + 11.3), hash21(c + 27.9));
        best = min(best, length(p - pt));
    }
    return smoothstep(0.34, 0.07, best);
}

// Thin scratch lines revealing bright metal, broken up along their length.
float scratchMask(float2 p, float macro)
{
    float rows = freqAdj(90.0);
    float y = p.y * rows + macro * 7.0;
    float f = abs(frac(y) - 0.5);
    float line = smoothstep(0.482, 0.5, f);
    // Exact-zero early-out: off the line the product is 0 whatever
    // the breaks noise says, so its fbm2 (8 hash) usually skips.
    if (line <= 0.0) return 0.0;
    float breaks = smoothstep(0.42, 0.72, fbm2(p * freqAdj(2.5) + 41.7, perFor(2.5)));
    return line * breaks;
}

struct Surf { float3 albedo; float height; float roughness; float metallic; float occlusion; };

// One material evaluation in pattern metres q. edgeF/upF/streakM are the
// world-space smart masks (computed once in surf, shared by triplanar
// planes); aa fades fine detail out at distance.
Surf evalPlane(float2 q, float edgeF, float upF, float streakM, float aa, int pat)
{
    float2 sp = q + _Seed * 17.31;
    // Exact-zero gate: macro only feeds anti-repeat tone, scratch
    // wobble, grime and dust; with all four off it cannot reach
    // the output, so its fbm (12 hash) skips.
    float macro = 0.5;
    if (_AntiRepeat != 0.0 || _Grime != 0.0 || _Dust != 0.0
        || _Scratches > 0.01)
        macro = fbm(sp * freqAdj(0.35), perFor(0.35));
    Pat pf = patternField(q, pat);

    // --- rust field ---
    float rustN = fbm(sp * freqAdj(2.6 * _RustScale), perFor(2.6 * _RustScale));
    float rustFine = fbm2(sp * freqAdj(14.0 * _RustScale) + 31.7, perFor(14.0 * _RustScale));
    float rustField = rustN * 0.72 + rustFine * 0.28;
    float rustThresh = 1.08 - _RustAmount * 0.95;
    float rustMask = smoothstep(rustThresh, rustThresh + 0.22,
        rustField + edgeF * _EdgeRust * 0.27
                  + upF * _UpRust * 0.24 * (0.4 + 0.6 * rustN)
                  + pf.seam * 0.22 * _RustAmount
                  + pf.halo * 0.30 * _RustAmount);
    rustMask = saturate(rustMask + streakM * (0.35 + 0.65 * rustFine));

    // --- paint field ---
    // Exact-zero gate: at _PaintCover <= 0 the paint threshold is
    // >= 1.02 while the field cannot exceed 1, so paintMask is
    // exactly 0 and paintN cannot reach the output (chipN still
    // runs: rust colour uses it).
    float paintN = 0.0;
    if (_PaintCover > 0.0)
        paintN = fbm(sp * freqAdj(3.4) + 57.3, perFor(3.4));
    float chipN = fbm2(sp * freqAdj(26.0) + 91.2, perFor(26.0));
    float paintField = paintN * 0.62 + chipN * 0.38;
    float paintThresh = 1.02 - _PaintCover * 1.12;
    float paintMask = smoothstep(paintThresh, paintThresh + 0.16,
        paintField - _Flaking * 0.20 * smoothstep(0.55, 0.82, chipN) * aa);
    paintMask *= 1.0 - edgeF * _EdgeWear * 0.85;
    paintMask *= 1.0 - pf.crest * _EdgeWear * 0.45;
    paintMask *= 1.0 - rustMask * 0.78;

    // --- detail masks (uniform-gated) ---
    float pit = 0.0;
    if (_Pitting > 0.01)
        pit = pitMask(sp * freqAdj(38.0 * _RustScale)) * _Pitting
              * (0.25 + 0.75 * rustMask) * aa;
    float scratch = 0.0;
    if (_Scratches > 0.01)
        scratch = scratchMask(sp, macro) * _Scratches * aa;
    float saltM = 0.0;
    if (_Salt > 0.01)
        saltM = smoothstep(0.60, 0.85, fbm2(sp * freqAdj(9.0) + 123.4, perFor(9.0))) * _Salt;
    // Exact-zero gate: grainN only enters multiplied by _Grain.
    float grainN = 0.5;
    if (_Grain != 0.0)
        grainN = vnoise(sp * freqAdj(160.0), perFor(160.0));

    // --- colours ---
    float toneVar = lerp(1.0, 0.80 + 0.40 * macro, _AntiRepeat)
                  * lerp(1.0, 0.90 + 0.20 * pf.tone, step(0.5, float(pat)) * 0.7);
    float3 metalCol = _MetalColor.rgb * toneVar * (0.88 + 0.24 * grainN * _Grain);
    float rustAge = saturate(rustFine * 0.85 + (rustField - rustThresh) * 1.1);
    float3 rustCol = lerp(_RustDark.rgb, _RustBright.rgb, rustAge)
                   * (0.75 + 0.5 * chipN) * toneVar;
    float3 paintPale = lerp(_PaintColor.rgb, float3(0.55, 0.55, 0.52),
                            0.45);
    float3 paintCol = lerp(_PaintColor.rgb, paintPale,
                           _PaintFade * (0.35 + 0.65 * paintN))
                    * (0.85 + 0.30 * paintN) * toneVar;
    float3 brightMetal = metalCol * 1.45 + 0.06;

    float3 albedo = metalCol;
    albedo = lerp(albedo, rustCol, rustMask);
    albedo = lerp(albedo, paintCol, paintMask * (1.0 - rustMask * 0.85));
    // Streaks run over paint too.
    albedo = lerp(albedo, rustCol * 0.92, streakM * 0.55 * (1.0 - rustMask));
    float wearM = saturate(edgeF * _EdgeWear + pf.crest * _EdgeWear * 0.55)
                * (1.0 - rustMask * 0.85);
    albedo = lerp(albedo, brightMetal, wearM * 0.8);
    albedo = lerp(albedo, brightMetal, scratch * (1.0 - rustMask * 0.6));
    albedo = lerp(albedo, float3(0.62, 0.63, 0.60), saltM * 0.8);
    float grimeM = _Grime * smoothstep(0.52, 0.85, 1.0 - macro)
                 * (0.45 + 0.55 * (1.0 - upF));
    albedo *= 1.0 - grimeM * 0.55;
    float dustM = _Dust * upF * smoothstep(0.38, 0.75, macro);
    albedo = lerp(albedo, float3(0.42, 0.38, 0.32), dustM * 0.7);
    albedo *= 1.0 - pit * 0.45;
    albedo *= 1.0 - _Wet * 0.35;

    float roughness = _MetalRoughness;
    roughness = lerp(roughness, _PaintRoughness, paintMask);
    roughness = lerp(roughness, 0.96, rustMask);
    roughness = lerp(roughness, 0.22, saturate(wearM + scratch) * 0.85);
    roughness = saturate(roughness + saltM * 0.25 + dustM * 0.3 + pit * 0.2);
    roughness *= 1.0 - _Wet * 0.55;

    float metallic = _Metallic * (1.0 - paintMask) * (1.0 - rustMask)
                   * (1.0 - saltM);
    metallic = saturate(metallic + _Metallic * saturate(wearM + scratch));

    float occlusion = saturate(1.0 - pf.seam * 0.45 * _SeamDepth
                                 - pit * 0.5 - rustMask * 0.16
                                 - grimeM * 0.25 - pf.halo * 0.15);

    float height = 0.55 + pf.h * 0.5
                 + rustMask * (0.08 + 0.18 * rustFine)
                 - pit * 0.24 + paintMask * 0.05
                 + (grainN - 0.5) * 0.10 * _Grain * aa;

    Surf s;
    s.albedo = albedo;
    s.height = height;
    s.roughness = roughness;
    s.metallic = metallic;
    s.occlusion = occlusion;
    return s;
}

// Cheap height for the POM march: pattern + coarse rust crust only.
float heightField(float2 q, int pat)
{
    Pat pf = patternField(q, pat);
    // Exact-zero gate: crust only enters multiplied by _RustAmount.
    float crust = 0.0;
    if (_RustAmount != 0.0)
        crust = fbm(q * freqAdj(2.6 * _RustScale) + _Seed * 17.31,
                    perFor(2.6 * _RustScale));
    return 0.55 + pf.h * 0.5 + crust * 0.16 * _RustAmount;
}

float2 pomMarch(float2 p, float2 marchDir, float depth, float steps, int pat)
{
    float layerH = 1.0 / steps;
    float curLayer = 0.0;
    float2 delta = marchDir * depth / steps;
    float2 curP = p;
    float curH = heightField(curP, pat);
    // Reuse: prevP below is the point curH held before the last
    // step, so cache that height instead of re-evaluating
    // heightField there (identical value, one fewer evaluation
    // per march that takes a step).
    float prevH = 0.0;
    bool stepped = false;
    [loop]
    for (int i = 0; i < 24; i++)
    {
        if (curLayer >= curH || i >= (int)steps) break;
        prevH = curH;
        stepped = true;
        curP -= delta;
        curH = heightField(curP, pat);
        curLayer += layerH;
    }
    float2 prevP = curP + delta;
    float afterH = curH - curLayer;
    float beforeH = (stepped ? prevH : heightField(prevP, pat))
                  - curLayer + layerH;
    float w = afterH / max(afterH - beforeH, 0.0001);
    return lerp(curP, prevP, saturate(w)) - p;
}

float3 perturbNormal(float3 wp, float3 n, float height, float strength)
{
    // Exact-zero early-out: at strength 0 the result is n itself
    // (the old code returned normalize(abs(det) * n) = n for any
    // non-degenerate fragment; degenerate det = 0 was undefined).
    if (strength == 0.0) return n;
    float3 dpx = ddx(wp), dpy = ddy(wp);
    float dhx = ddx(height), dhy = ddy(height);
    float3 r1 = cross(dpy, n), r2 = cross(n, dpx);
    float det = dot(dpx, r1);
    float3 grad = sign(det) * (dhx * r1 + dhy * r2);
    return normalize(abs(det) * n - strength * grad);
}

            // diffuse/f0/shininess depend only on the surface, so
            // they are computed once in frag and passed in instead
            // of being rebuilt per light (identical expressions).
            float3 shadeLight(float3 diffuse, float3 f0, float shininess,
                              float3 n, float3 v, float roughness,
                              Light light)
            {
                float ndlRaw = dot(n, light.direction);
                // Exact-zero early-out: the old code multiplied the
                // whole term by saturate(ndlRaw), which is 0 here.
                if (ndlRaw <= 0.0) return float3(0.0, 0.0, 0.0);
                float ndl = saturate(ndlRaw);
                float3 h = normalize(light.direction + v);
                float ndh = saturate(dot(n, h));
                float vdh = saturate(dot(v, h));
                float3 fres = f0 + (1.0 - f0) * pow(1.0 - vdh, 5.0);
                float3 spec = pow(ndh, shininess) * fres * (1.0 - roughness);
                float3 atten = light.color * light.distanceAttenuation
                             * light.shadowAttenuation;
                return atten * ndl * (diffuse + spec);
            }

            half4 frag(Varyings input) : SV_Target
            {
                UNITY_SETUP_INSTANCE_ID(input);
                UNITY_SETUP_STEREO_EYE_INDEX_POST_VERTEX(input);

            float3 wp = input.positionWS;
            float3 n = normalize(input.normalWS);
            int pat = (int)floor(_Pattern + 0.5);
            float rotRad = radians(_Rotation);
            float2 rotCS = float2(cos(rotRad), sin(rotRad));

            // Bake modes (Editor window): output unlit via Emission.
            // 1 albedo, 2 tangent normal, 3 height, 4 mask (rough, metal,
            // AO). World smart masks (edge/streak/up) are excluded — they
            // belong to the placed object, not the tileable base material.
            if (_BakeMode > 0.5)
            {
                float2 bp = float2(input.uv.x * _UVScale,
                                   input.uv.y * _UVScaleY);
                if (_BakeMode < 1.5)
                {
                    return half4(evalPlane(bp, 0.0, 0.25, 0.0, 1.0, pat).albedo, 1.0);
                }
                else if (_BakeMode < 2.5)
                {
                    float e = max(_BakePeriod, 0.1) / 512.0;
                    float h0 = evalPlane(bp, 0.0, 0.25, 0.0, 1.0, pat).height;
                    float hx = evalPlane(bp + float2(e, 0), 0.0, 0.25, 0.0, 1.0, pat).height;
                    float hy = evalPlane(bp + float2(0, e), 0.0, 0.25, 0.0, 1.0, pat).height;
                    float str = 0.02 * _Relief;
                    return half4(normalize(float3(-(hx - h0) * str / e,
                                                  -(hy - h0) * str / e, 1.0)) * 0.5 + 0.5, 1.0);
                }
                else if (_BakeMode < 3.5)
                {
                    return half4(evalPlane(bp, 0.0, 0.25, 0.0, 1.0, pat).height.xxx, 1.0);
                }
                else
                {
                    Surf bs = evalPlane(bp, 0.0, 0.25, 0.0, 1.0, pat);
                    return half4(bs.roughness, bs.metallic, bs.occlusion, 1.0);
                }
            }

            // --- world-space smart masks ---
            // Curvature estimate: normal change per metre of surface.
            float curv = length(fwidth(n)) / max(length(fwidth(wp)), 0.00001);
            float edgeF = smoothstep(2.0, 30.0, curv);
            float upF = saturate(n.y);
            // Exact-zero gate: streakM is multiplied by _Streaks
            // and by (1 - |n.y|), so the vnoise (4 hash) skips
            // when streaks are off or the face is exactly up/down.
            float streakM = 0.0;
            if (_Streaks != 0.0 && abs(n.y) < 1.0)
            {
                float horiz = (abs(n.x) * wp.z + abs(n.z) * wp.x)
                            / max(abs(n.x) + abs(n.z), 0.001);
                float streakN = vnoise(float2(horiz * 26.0, wp.y * 1.25), 0.0);
                streakM = _Streaks * (1.0 - abs(n.y))
                        * smoothstep(0.58, 0.86, streakN)
                        * (0.30 + 0.70 * _RustAmount) * 0.75;
            }

            float3 camVec = GetCameraPositionWS() - wp;
            float camDist = length(camVec);
            float3 viewDir = camVec / max(camDist, 0.0001);
            int proj = (int)floor(_Projection + 0.5);

            // --- POM over the pattern/rust heightfield, gated for Quest ---
            // Steps 0 / depth faded out skips the march (uniform branch);
            // near head-on views whose max offset is under 0.5 mm skip it
            // per fragment. UV marches in pattern space; triplanar marches
            // the dominant plane and offsets world position.
            float pomDepth = _POMDepth * saturate(1.0 - camDist / max(_POMFadeDistance, 0.01));
            float2 pUV = rot2cs(float2(input.uv.x * _UVScale,
                                       input.uv.y * _UVScaleY)
                                * _PatternScale, rotCS);
            if (_POMSteps > 0.5 && pomDepth > 0.0004)
            {
                float3 axisU, axisV;
                float2 planeP;
                if (proj == 1)
                {
                    axisU = float3(1, 0, 0); axisV = float3(0, 1, 0);
                    planeP = pUV;
                }
                else
                {
                    float3 an = abs(n);
                    if (an.x >= an.y && an.x >= an.z) { axisU = float3(0,0,1); axisV = float3(0,1,0); }
                    else if (an.y >= an.z)            { axisU = float3(1,0,0); axisV = float3(0,0,-1); }
                    else                              { axisU = float3(1,0,0); axisV = float3(0,1,0); }
                    planeP = rot2cs(float2(dot(wp, axisU), dot(wp, axisV))
                                    * _PatternScale, rotCS);
                }
                float2 viewP = rot2cs(float2(dot(viewDir, axisU),
                                             dot(viewDir, axisV)), rotCS);
                float viewN = max(abs(dot(viewDir, n)), 0.18);
                float2 marchDir = viewP / viewN;
                if (dot(marchDir, marchDir) * pomDepth * pomDepth > 2.5e-7)
                {
                    float steps = clamp(floor(_POMSteps + 0.5), 1.0, 24.0);
                    float2 off = pomMarch(planeP, marchDir,
                                          pomDepth * _PatternScale, steps, pat);
                    if (proj == 1)
                    {
                        pUV = planeP + off;
                    }
                    else
                    {
                        float2 offW = rot2cs(off, float2(rotCS.x, -rotCS.y))
                                    / max(_PatternScale, 0.001);
                        wp += axisU * offW.x + axisV * offW.y;
                    }
                }
            }

            Surf s;
            if (proj == 0)
            {
                // Triplanar in world metres: no UVs or tangents needed.
                // Axes under 0.4% weight are skipped entirely.
                float3 w = pow(abs(n), _BlendSharpness);
                w *= step(0.004, w);
                w /= max(w.x + w.y + w.z, 0.0001);
                // fwidth is componentwise, so one fwidth(wp) gives
                // the same three plane footprints as before.
                float3 fwWp = fwidth(wp);
                float aaX = saturate(1.0 - length(float2(fwWp.z, fwWp.y)) * 220.0);
                float aaY = saturate(1.0 - length(float2(fwWp.x, fwWp.z)) * 220.0);
                float aaZ = saturate(1.0 - length(float2(fwWp.x, fwWp.y)) * 220.0);
                Surf sx; sx.albedo = 0; sx.height = 0; sx.roughness = 0; sx.metallic = 0; sx.occlusion = 0;
                Surf sy = sx, sz = sx;
                if (w.x > 0.0) sx = evalPlane(rot2cs(float2(wp.z * sign(n.x), wp.y) * _PatternScale, rotCS), edgeF, upF, streakM, aaX, pat);
                if (w.y > 0.0) sy = evalPlane(rot2cs(float2(wp.x, -wp.z * sign(n.y)) * _PatternScale, rotCS), edgeF, upF, streakM, aaY, pat);
                if (w.z > 0.0) sz = evalPlane(rot2cs(float2(wp.x * sign(n.z), wp.y) * _PatternScale, rotCS), edgeF, upF, streakM, aaZ, pat);
                s.albedo = sx.albedo * w.x + sy.albedo * w.y + sz.albedo * w.z;
                s.height = sx.height * w.x + sy.height * w.y + sz.height * w.z;
                s.roughness = sx.roughness * w.x + sy.roughness * w.y + sz.roughness * w.z;
                s.metallic = sx.metallic * w.x + sy.metallic * w.y + sz.metallic * w.z;
                s.occlusion = sx.occlusion * w.x + sy.occlusion * w.y + sz.occlusion * w.z;
            }
            else
            {
                float aa = saturate(1.0 - length(fwidth(pUV)) * 220.0);
                s = evalPlane(pUV, edgeF, upF, streakM, aa, pat);
            }

            float3 pn = perturbNormal(input.positionWS, n, s.height, 0.02 * _Relief);
            // Exact-zero gates: at metallic 1 the SH term is
            // multiplied by (1 - metallic) = 0; at roughness 1 the
            // probe term is multiplied by (1 - roughness) = 0.
            float3 col = float3(0.0, 0.0, 0.0);
            if (s.metallic < 1.0)
                col = s.albedo * (1.0 - s.metallic) * SampleSH(pn) * s.occlusion;
            float3 diffuse = s.albedo * (1.0 - s.metallic);
            float3 f0 = lerp(float3(0.04, 0.04, 0.04), s.albedo, s.metallic);
            float shininess = exp2((1.0 - s.roughness) * 10.0 + 1.0);
            Light mainLight = GetMainLight(input.shadowCoord);
            if (length(mainLight.direction) > 0.0001)
                col += shadeLight(diffuse, f0, shininess, pn, viewDir, s.roughness, mainLight);
            #if defined(_ADDITIONAL_LIGHTS)
            uint pixelLightCount = GetAdditionalLightsCount();
            for (uint lightIndex = 0; lightIndex < pixelLightCount; lightIndex++)
            {
                Light additionalLight = GetAdditionalLight(lightIndex, input.positionWS, half4(1, 1, 1, 1));
                col += shadeLight(diffuse, f0, shininess, pn, viewDir, s.roughness, additionalLight);
            }
            #endif
            if (s.roughness < 1.0)
            {
                float3 probeCol = GlossyEnvironmentReflection(reflect(-viewDir, pn), input.positionWS, s.roughness, s.occlusion);
                float fresEnv = 0.04 + 0.96 * pow(1.0 - saturate(dot(pn, viewDir)), 5.0);
                float3 envWeight = lerp(float3(fresEnv, fresEnv, fresEnv), s.albedo, s.metallic) * (1.0 - s.roughness);
                col += probeCol * envWeight;
            }
            col = MixFog(col, input.fogFactor);
            return half4(col, 1.0);
            }
            ENDHLSL
        }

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
    CustomEditor "RustedMetalAltspaceShaderGUI"
    FallBack Off
}
