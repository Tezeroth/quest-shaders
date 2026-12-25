// TileFloorAltspaceURP.shader - Altspace/TileFloor
// AltspaceVR / Unity 6000.3.21f1 / URP 17.4.0
// Creator SDK 4.0.46 (13 Dec 2026), standalone Quest assumed, Forward.
// Port of Quest/TileFloor (Unity 2022.3.22f1, Built-in RP, VRChat
// Worlds SDK 3.10.6). Same 30 properties (names, labels, ranges,
// defaults), 6 layouts, 13 materials, 24 presets (Editor/
// TileFloorAltspaceShaderGUI.cs preset dropdown, editor-only),
// triplanar (world metres) / UV projection, bevelled grout with
// derivative normal relief and gated parallax occlusion mapping
// (POM, 8 steps), per-tile variation, wear, dirt, wetness/puddles.
// Fully procedural: NO textures, zero texture memory. Layout,
// material, height, POM and pattern maths/constants are verbatim
// from the VRChat original; pipeline, lighting calls and passes
// are URP (see README Deviations). The original header said
// "20-preset" / 12 materials in places; the shipped original
// actually has 24 presets and 13 materials - corrected here.
//
// PROJECTION / GEOMETRY
//   Triplanar (default): world-anchored, STATIC architecture only
//   (floors, steps, plinths, coves); Tile Size is true metres, no
//   UVs or tangents needed. On a moving object the pattern swims.
//   UV mode sticks to the surface and needs a clean unwrap;
//   UV Scale = tiles across UV 0..1. UV-mode POM assumes an
//   up-facing floor (view slope from viewDir.xz / viewDir.y, as
//   the original). Keep floors within ~200 m of the world origin:
//   world-space hashing loses precision far out. Relief/POM are
//   shading-only: silhouettes do not move, no displacement.
//
// RENDERING / LIGHTING
//   Opaque, Queue Geometry, Cull Back, ZWrite On (original set no
//   Cull/ZWrite, so Unity defaults applied; explicit here).
//   Inside faces of open geometry will not draw. Lit by main
//   directional RECEIVING its shadow (GetMainLight(shadowCoord);
//   hard shadows on Quest, one cascade, 1024 map; no
//   _MAIN_LIGHT_SHADOWS_SCREEN variant - a Windows project with
//   screen-space shadows falls back to unshadowed rather than
//   failing) + additional point/spot/directional lights in
//   Forward (GetAdditionalLight loop, _ADDITIONAL_LIGHTS; Quest
//   max 4 extra lights per object, no additional-light shadows;
//   Windows Forward+ additional lights are NOT looped by this
//   shader, use Forward there for lamp response). Additional
//   lights reuse the one pattern evaluation (with POM); the
//   Built-in original re-evaluated the pattern without POM per
//   ForwardAdd light - same pattern, cheaper, lamp specular now
//   follows the POM-shifted grout. Ambient is SH
//   (SampleSH; scene ambient or one baked-probe ambient per
//   renderer - NO lightmap/APV sample in this port, a stated
//   deviation: the original sampled lightmaps). Reflection is
//   the baked probe via GlossyEnvironmentReflection with the
//   original fresnel/roughness amount formula. Direct specular
//   keeps the original Blinn term. Casts shadows (ShadowCaster
//   replaces FallBack "Diffuse" caster) and writes depth for the
//   Windows camera depth texture (DepthOnly). No DepthNormals
//   pass: Windows SSAO/decals get no correct normals (Quest has
//   neither). Place/bake a reflection probe over polished/wet
//   tile, Type Baked (realtime probes do not update on Quest),
//   Probe Blending/Box Projection on in URP assets including
//   Android. Scene fog via MixFog, as original.
//
// NO GrabPass, NO Scene Color, NO Scene Depth / depth texture
// read, NO opaque texture: opaque/depth screen textures are OFF
// on Quest in AltspaceVR and this shader never needed them. No
// Stencil block: does not write passthrough stencil bit 128.
// Safe-level BS/Mobile restriction applies to other players'
// avatars/inventory, not world scene materials. Stereo macros
// are in this .shader file, in every pass (Builder VR-shaders
// check reads it). Camera position is shared/centre
// (GetCameraPositionWS), so POM and specular agree in both eyes.
//
// UNITY 6 / URP PERFORMANCE KEPT IN
//   SRP Batcher CBUFFER (all 30 properties, Properties order),
//   GPU instancing, target 3.5, [loop] POM march, uniform gates
//   (layout/material/projection/POM/Wetness: untaken sides cost
//   no execution on Adreno, only instruction cache), triplanar
//   axes under 1% weight skipped, detail/relief distance fades,
//   half4 output. Pattern maths stays float: world-space
//   triplanar hashing needs the precision. No keywords for
//   layout/material (6 x 13 = 78+ variants); slim export
//   (Editor/TileFloorAltspaceSlimExport.cs) removes unused
//   layouts/materials by preprocessor instead, bake-down
//   (Editor/TileFloorAltspaceBakeWindow.cs) removes the
//   procedural cost entirely. See README Cost / limits.
// Optimisation pass 17 Dec 2026: output-identical exact-zero /
// reuse gates only (see README Performance). No new properties,
// no keyword conversion, no half precision added; existing
// precision preserved (pattern maths float, half4 output).
// Verification: NOT compiled in Unity 6000.3.21f1, NOT Altspace
// Builder upload-validated, NOT Quest frame-time tested.
Shader "Altspace/TileFloor"
{
    Properties
    {
        [Header(Preset)]
        // Handled by Editor/TileFloorAltspaceShaderGUI.cs (24 named presets).
        // Without the Editor folder this is just a number; README.md lists
        // every preset's values so nothing is locked behind the GUI.
        _Preset ("Preset (GUI)", Float) = 0

        [Header(Layout)]
        [Enum(Square,0,Running bond,1,Diamond,2,Hexagon,3,Octagon and dot,4,Plank,5)]
        _Layout ("Layout", Float) = 0
        [Enum(Plain glaze,0,Marble,1,Ceramic crackle,2,Terrazzo,3,Slate,4,Concrete,5,Encaustic motif,6,Wood grain,7,Travertine,8,Speckled vinyl,9,Porcelain,10,Granite,11,Pool glass mosaic,12)]
        _MaterialType ("Material", Float) = 0
        _TileSize ("Tile Size (m)", Range(0.05, 1.5)) = 0.3
        _CheckerMix ("Checker Mix (A/B tiles)", Range(0, 1)) = 1
        _Rotation ("Pattern Rotation (deg)", Range(-180, 180)) = 0
        _Seed ("Seed", Range(0, 100)) = 7

        [Header(Colours)]
        _ColorA ("Colour A", Color) = (0.09, 0.09, 0.10, 1)
        _ColorB ("Colour B", Color) = (0.91, 0.90, 0.87, 1)
        _GroutColor ("Grout Colour", Color) = (0.54, 0.53, 0.50, 1)
        _PerTileVariation ("Per-Tile Variation", Range(0, 1)) = 0.35

        [Header(Grout Bevel and Relief)]
        _GroutWidth ("Grout Width (fraction of tile)", Range(0, 0.3)) = 0.035
        _Bevel ("Edge Bevel", Range(0, 1)) = 0.5
        _GroutDepth ("Grout Recess Depth", Range(0, 1)) = 0.6
        _NormalStrength ("Normal Relief Strength", Range(0, 2)) = 1
        [Toggle] _POM ("Parallax Grout (POM)", Float) = 1
        _POMDepth ("POM Depth", Range(0, 1)) = 0.5
        _POMFade ("POM Fade Distance (m)", Range(1, 30)) = 8

        [Header(Surface)]
        _Roughness ("Tile Roughness", Range(0.03, 1)) = 0.35
        _GroutRoughness ("Grout Roughness", Range(0.03, 1)) = 0.9
        _DetailScale ("Detail Scale", Range(0.2, 4)) = 1
        _DetailStrength ("Detail Strength (veins/chips/crackle)", Range(0, 1)) = 0.8
        _Wear ("Wear (edges and scratches)", Range(0, 1)) = 0.25
        _Dirt ("Dirt (grout and patches)", Range(0, 1)) = 0.2
        _Wetness ("Wetness (darken + sheen + puddles)", Range(0, 1)) = 0

        [Header(Projection)]
        [Enum(Triplanar,0,UV,1)] _Projection ("Projection", Float) = 0
        _UVScale ("UV Scale (tiles across UV 0..1)", Range(0.1, 40)) = 4
        _TriplanarSharpness ("Triplanar Blend Sharpness", Range(1, 16)) = 6
        [HideInInspector] _BakeMode ("Bake Mode", Float) = 0
        [HideInInspector] _BakeTiles ("Bake Tiles Across", Float) = 4
    }
    SubShader
    {
        Tags { "RenderType"="Opaque" "Queue"="Geometry" "RenderPipeline"="UniversalPipeline" }
        LOD 200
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
            // Main-light shadow receiving, as the original. No
            // _MAIN_LIGHT_SHADOWS_SCREEN variant (Windows-only
            // renderer feature; Quest Forward does not use it)
            // and no soft-shadow keyword (Quest shadows hard).
            #pragma multi_compile _ _MAIN_LIGHT_SHADOWS _MAIN_LIGHT_SHADOWS_CASCADE
            // Additional lights in Forward (Quest: max 4 extra
            // per object). No _ADDITIONAL_LIGHT_SHADOWS: only
            // the main directional casts shadows on Quest.
            #pragma multi_compile _ _ADDITIONAL_LIGHTS
            // Reflection-probe variants URP needs to select/
            // blend/box-project baked probes.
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
            // TILE_SLIM_DEFINES_ANCHOR (slim exporter inserts
            // TILE_SLIM_LAYOUT / TILE_SLIM_MATERIAL /
            // TILE_SLIM_NO_POM defines after this line)

            CBUFFER_START(UnityPerMaterial)
                float _Preset;
                float _Layout;
                float _MaterialType;
                float _TileSize;
                float _CheckerMix;
                float _Rotation;
                float _Seed;
                float4 _ColorA;
                float4 _ColorB;
                float4 _GroutColor;
                float _PerTileVariation;
                float _GroutWidth;
                float _Bevel;
                float _GroutDepth;
                float _NormalStrength;
                float _POM;
                float _POMDepth;
                float _POMFade;
                float _Roughness;
                float _GroutRoughness;
                float _DetailScale;
                float _DetailStrength;
                float _Wear;
                float _Dirt;
                float _Wetness;
                float _Projection;
                float _UVScale;
                float _TriplanarSharpness;
                float _BakeMode;
                float _BakeTiles;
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

        // ---- hash / noise -------------------------------------------------
        float hash12(float2 p)
        {
            float3 p3 = frac(float3(p.xyx) * 0.1031);
            p3 += dot(p3, p3.yzx + 33.33);
            return frac((p3.x + p3.y) * p3.z);
        }
        float vnoise(float2 p)
        {
            float2 i = floor(p), f = frac(p);
            f = f * f * (3.0 - 2.0 * f);
            float a = hash12(i), b = hash12(i + float2(1, 0));
            float c = hash12(i + float2(0, 1)), d = hash12(i + float2(1, 1));
            return lerp(lerp(a, b, f.x), lerp(c, d, f.x), f.y);
        }
        float fbm(float2 p)
        {
            float v = 0.0, a = 0.5;
            for (int k = 0; k < 3; k++)
            {
                v += a * vnoise(p);
                p = mul(float2x2(1.6, 1.2, -1.2, 1.6), p);
                a *= 0.5;
            }
            return v; // ~0..0.875
        }
        // Voronoi: returns F1 distance, F2 distance, cell id hash.
        float3 voronoi(float2 p)
        {
            float2 ip = floor(p), fp = frac(p);
            float f1 = 8.0, f2 = 8.0;
            float2 bestG = float2(0, 0);
            for (int j = -1; j <= 1; j++)
            for (int i = -1; i <= 1; i++)
            {
                float2 g = float2(i, j);
                float2 o = float2(hash12(ip + g), hash12(ip + g + 19.19));
                float2 r = g + o - fp;
                float d = dot(r, r);
                if (d < f1) { f2 = f1; f1 = d; bestG = g; }
                else if (d < f2) { f2 = d; }
            }
            // Cell-id hash once, for the winning cell only (was once
            // per improvement, up to 9x; same input, same value).
            float id = hash12(ip + bestG + 7.7);
            return float3(sqrt(f1), sqrt(f2), id);
        }

        // ---- layout -------------------------------------------------------
        // p is in tile units. Outputs tile id, local 0..1 coords, signed
        // distance to the tile edge (tile units, >0 inside the tile) and
        // checker parity (0 = A tile, 1 = B tile).
        // needParity false skips the hexagon parity hash where parity
        // is never read (height/POM steps; shading with Checker Mix 0
        // and a non-Encaustic material). Parity then stays 0.
        void layoutInfo(float2 p, bool needParity, out float2 id,
                        out float2 local, out float edge, out float parity)
        {
            int lay = (int)round(_Layout);
            id = floor(p); local = frac(p); parity = 0.0;
#if !defined(TILE_SLIM_LAYOUT) || TILE_SLIM_LAYOUT == 1
            if (lay == 1)        // Running bond (2:1 bricks, half offset)
            {
                float2 q = float2(p.x, p.y * 2.0);
                float row = floor(q.y);
                q.x += 0.5 * fmod(abs(row), 2.0);
                id = float2(floor(q.x), row);
                local = frac(q);
                edge = min(min(local.x, 1.0 - local.x),
                           min(local.y, 1.0 - local.y) * 0.5);
                parity = fmod(abs(id.x + row), 2.0);
            }
#endif
#if !defined(TILE_SLIM_LAYOUT) || TILE_SLIM_LAYOUT == 5
            if (lay == 5)   // Plank (3:1, staggered rows)
            {
                float2 q = float2(p.x / 3.0, p.y * 2.0);
                float row = floor(q.y);
                q.x += frac(row * 0.381966);
                id = float2(floor(q.x), row);
                local = frac(q);
                edge = min(min(local.x, 1.0 - local.x) * 3.0,
                           min(local.y, 1.0 - local.y) * 0.5);
                parity = fmod(abs(id.x + row), 2.0);
            }
#endif
#if !defined(TILE_SLIM_LAYOUT) || TILE_SLIM_LAYOUT == 2
            if (lay == 2)   // Diamond (square grid rotated 45 deg)
            {
                float2 q = float2(p.x - p.y, p.x + p.y) * 0.70710678;
                id = floor(q); local = frac(q);
                edge = min(min(local.x, 1.0 - local.x),
                           min(local.y, 1.0 - local.y));
                parity = fmod(abs(id.x + id.y), 2.0);
            }
#endif
#if !defined(TILE_SLIM_LAYOUT) || TILE_SLIM_LAYOUT == 3
            if (lay == 3)   // Hexagon
            {
                float2 r = float2(1.0, 1.7320508);
                float2 h = r * 0.5;
                float2 a = fmod(p, r) - h;
                float2 b = fmod(p - h, r) - h;
                // fmod keeps sign in HLSL; wrap to centred cells:
                a = a - r * floor(a / r + 0.5);
                b = b - r * floor(b / r + 0.5);
                float2 gv = (dot(a, a) < dot(b, b)) ? a : b;
                id = floor((p - gv) * 2.0);
                local = gv + 0.5;
                float2 ag = abs(gv);
                edge = 0.5 - max(dot(ag, float2(0.8660254, 0.5)), ag.x);
                parity = needParity ? step(0.5, hash12(id + _Seed)) : 0.0;
            }
#endif
#if !defined(TILE_SLIM_LAYOUT) || TILE_SLIM_LAYOUT == 4
            if (lay == 4)   // Octagon & dot
            {
                id = floor(p); local = frac(p);
                float2 q = abs(local - 0.5);
                float oct = max(max(q.x, q.y), (q.x + q.y) * 0.70710678);
                float dOct = 0.455 - oct;              // inside octagon
                float dDot = min(q.x, q.y) - 0.405;    // inside corner dot
                edge = max(dOct, dDot);
                parity = (dDot > dOct) ? 1.0 : 0.0;    // dot = B tile
            }
#endif
#if !defined(TILE_SLIM_LAYOUT) || TILE_SLIM_LAYOUT == 0
            if (lay == 0)        // Square grid
            {
                id = floor(p); local = frac(p);
                edge = min(min(local.x, 1.0 - local.x),
                           min(local.y, 1.0 - local.y));
                parity = fmod(abs(id.x + id.y), 2.0);
            }
#endif
        }

        // Analytic height: 1 on tile face, recessed in grout, bevelled edge.
        // Split so shading can reuse its layout result instead of
        // re-running layoutInfo for the same point (identical maths).
        float heightFromLayout(float edge, float2 id)
        {
            float gh = _GroutWidth * 0.5;
            float bw = 0.02 + _Bevel * 0.16;
            float t = saturate((edge - gh) / bw);
            float h = t * t * (3.0 - 2.0 * t);
            h = lerp(1.0 - _GroutDepth, 1.0, pow(h, 0.75));
            // Slight per-tile height jitter so big floors are not dead
            // flat. Exact-zero gate: the term is multiplied by
            // _PerTileVariation and step(gh, edge), so it is exactly 0
            // when either is 0 (grout interior / variation off).
            if (_PerTileVariation != 0.0 && edge >= gh)
                h += (hash12(id + _Seed * 3.1) - 0.5) * 0.05
                     * _PerTileVariation;
            return h;
        }
        float heightAt(float2 p)
        {
            float2 id, local; float edge, parity;
            layoutInfo(p, false, id, local, edge, parity);
            return heightFromLayout(edge, id);
        }

        // Gated POM: ray-march the analytic height field (cheap: layout
        // distance only, no material detail), then shade once at the hit.
        // viewT is the view direction projected into the pattern plane,
        // divided by its normal component, length-capped for grazing angles.
        float2 parallax(float2 p, float2 viewT, float fade)
        {
#ifdef TILE_SLIM_NO_POM
            return p;
#else
            if (_POM < 0.5 || fade <= 0.001 || _POMDepth <= 0.001) return p;
            // Exact-zero gates: zero view offset marches in place and
            // returns p; Grout Depth 0 with Per-Tile Variation 0 makes
            // height identically 1, so the march breaks at once and
            // the interpolation weight is 0, returning p.
            if (dot(viewT, viewT) == 0.0) return p;
            if (_GroutDepth == 0.0 && _PerTileVariation == 0.0) return p;
#endif
            float depth = _POMDepth * 0.09 * fade;   // in tile units
            float2 delta = viewT * depth / 8.0;
            float layer = 1.0 / 8.0;
            float curDepth = 0.0;
            float2 cur = p;
            float curH = 1.0 - heightAt(cur);
            [loop] for (int k = 0; k < 8; k++)
            {
                if (curDepth >= curH) break;
                cur -= delta;
                curDepth += layer;
                curH = 1.0 - heightAt(cur);
            }
            // One linear interpolation step between the last two samples.
            float2 prev = cur + delta;
            float after = curH - curDepth;
            float before = (1.0 - heightAt(prev)) - (curDepth - layer);
            float w = after / max(after - before, 1e-5);
            return lerp(cur, prev, saturate(w));
        }

        // ---- material detail ----------------------------------------------
        // Returns albedo; writes roughness and micro-height.
        float3 materialAlbedo(float2 p, float2 id, float2 local, float parity,
                              float detailFade, out float rough,
                              out float microH)
        {
            int mtype = (int)round(_MaterialType);
            float ds = _DetailScale;
            float str = _DetailStrength * detailFade;
            float2 sp = p + _Seed * 13.73;
            // Checker: swap A/B on alternate tiles, by _CheckerMix amount.
            // Exact-zero gate: Checker Mix 0 makes swap exactly 0.
            float3 colA = _ColorA.rgb;
            float3 colB = _ColorB.rgb;
            if (_CheckerMix != 0.0)
            {
                float swap = parity * _CheckerMix;
                colA = lerp(_ColorA.rgb, _ColorB.rgb, swap);
                colB = lerp(_ColorB.rgb, _ColorA.rgb, swap);
            }
            float3 alb = colA;
            rough = _Roughness;
            microH = 0.0;

#if !defined(TILE_SLIM_MATERIAL) || TILE_SLIM_MATERIAL == 1
            if (mtype == 1)           // Marble: warped fbm veins
            {
                float warp = fbm(sp * 1.4 * ds);
                float veinField = fbm(sp * 2.6 * ds + warp * 3.5);
                float vein = pow(saturate(1.0 - abs(veinField * 2.0 - 1.14)), 7.0);
                float vein2 = pow(saturate(1.0 - abs(fbm(sp * 6.0 * ds + 4.7) * 2.0 - 1.1)), 12.0);
                float cloud = fbm(sp * 0.9 * ds + 9.1);
                alb = colA * (0.92 + cloud * 0.16);
                alb = lerp(alb, colB, saturate(vein * 1.2 + vein2 * 0.7) * str);
                microH = vein * 0.15;
            }
#endif
#if !defined(TILE_SLIM_MATERIAL) || TILE_SLIM_MATERIAL == 2
            if (mtype == 2)      // Ceramic: mottle + crackle glaze
            {
                float mot = fbm(sp * 3.0 * ds);
                alb = colA * (0.90 + mot * 0.20);
                alb = lerp(alb, colB, smoothstep(0.55, 0.85, fbm(sp * 1.2 * ds + 3.3)) * 0.35 * str);
                float3 v = voronoi(sp * 14.0 * ds);
                float crack = 1.0 - smoothstep(0.0, 0.06, v.y - v.x);
                alb *= 1.0 - crack * 0.22 * str;
                rough = _Roughness * (0.8 + mot * 0.5);
                microH = crack * 0.2;
            }
#endif
#if !defined(TILE_SLIM_MATERIAL) || TILE_SLIM_MATERIAL == 3
            if (mtype == 3)      // Terrazzo: stone chips in cement
            {
                float3 v = voronoi(sp * 9.0 * ds);
                float3 v2 = voronoi(sp * 23.0 * ds + 31.0);
                float chip = smoothstep(0.42, 0.30, v.x);
                float chip2 = smoothstep(0.40, 0.28, v2.x);
                float3 chipCol = lerp(colB, float3(0.55, 0.42, 0.34),
                                      step(0.66, v.z));
                chipCol = lerp(chipCol, float3(0.30, 0.31, 0.34),
                               step(v.z, 0.33));
                chipCol *= 0.75 + v.z * 0.5;
                alb = colA * (0.94 + fbm(sp * 5.0 * ds) * 0.12);
                alb = lerp(alb, chipCol, chip * str);
                alb = lerp(alb, colB * (0.6 + v2.z * 0.7), chip2 * 0.8 * str);
                rough = _Roughness * (0.85 + chip * 0.3);
                microH = chip * 0.1;
            }
#endif
#if !defined(TILE_SLIM_MATERIAL) || TILE_SLIM_MATERIAL == 4
            if (mtype == 4)      // Slate: stretched layered noise
            {
                float lay = fbm(float2(sp.x * 1.5, sp.y * 7.0) * ds);
                float lay2 = fbm(sp * 6.0 * ds);
                alb = lerp(colA, colB, saturate(lay * 1.3 - 0.15));
                alb *= 0.85 + lay2 * 0.3;
                rough = saturate(_Roughness * (0.9 + lay2 * 0.25));
                microH = lay * 0.6 * str;
            }
#endif
#if !defined(TILE_SLIM_MATERIAL) || TILE_SLIM_MATERIAL == 5
            if (mtype == 5)      // Concrete: fbm, pits, speckle
            {
                float mot = fbm(sp * 2.2 * ds);
                float pit = smoothstep(0.72, 0.85, vnoise(sp * 26.0 * ds));
                float spk = hash12(floor(sp * 90.0 * ds));
                alb = lerp(colA, colB, mot * 0.8);
                alb *= 0.88 + mot * 0.24;
                alb *= 1.0 - pit * 0.35 * str;
                alb *= 0.96 + step(0.92, spk) * 0.10 * detailFade;
                rough = saturate(_Roughness * (0.9 + mot * 0.2));
                microH = pit * 0.5;
            }
#endif
#if !defined(TILE_SLIM_MATERIAL) || TILE_SLIM_MATERIAL == 6
            if (mtype == 6)      // Encaustic: two-tone motif per tile
            {
                float2 l = local - 0.5;
                // Rotate motif 90 deg on alternate tiles for the classic
                // interlocking Victorian pattern.
                if (parity > 0.5) l = float2(-l.y, l.x);
                float r = length(l);
                float diamond = abs(l.x) + abs(l.y);
                float motif = smoothstep(0.34, 0.32, diamond);
                float ring = smoothstep(0.035, 0.02, abs(r - 0.30));
                float centre = smoothstep(0.13, 0.11, r);
                float corner = smoothstep(0.20, 0.18,
                    length(abs(l) - float2(0.5, 0.5)));
                float petal = smoothstep(0.16, 0.14,
                    length(float2(abs(l.x), abs(l.y)) - float2(0.28, 0.0)));
                alb = colA * (0.94 + fbm(sp * 4.0) * 0.12);
                alb = lerp(alb, colB, saturate(motif * 0.85 + corner) * str);
                alb = lerp(alb, colA, saturate(ring + centre * 0.0) * str);
                alb = lerp(alb, colB, saturate(centre + petal * 0.7) * str);
                rough = _Roughness;
                microH = motif * 0.08;
            }
#endif
#if !defined(TILE_SLIM_MATERIAL) || TILE_SLIM_MATERIAL == 7
            if (mtype == 7)      // Wood grain (planks / wood-look tile)
            {
                float tone = hash12(id + _Seed);
                float grain = fbm(float2(sp.x * 1.2, sp.y * 14.0) * ds
                                  + tone * 7.0);
                float lines = pow(saturate(1.0 - abs(grain * 2.0 - 1.0)), 3.0);
                alb = lerp(colA, colB, saturate(grain * 1.4 - 0.2));
                alb *= 0.82 + tone * 0.36;
                alb *= 1.0 - lines * 0.18 * str;
                rough = _Roughness * (0.85 + grain * 0.3);
                microH = lines * 0.2;
            }
#endif
#if !defined(TILE_SLIM_MATERIAL) || TILE_SLIM_MATERIAL == 8
            if (mtype == 8)      // Travertine: bands + elongated pits
            {
                float band = sin((sp.y * 9.0 + fbm(sp * 1.5 * ds) * 4.0)
                                 * ds * 3.14159);
                float pit = smoothstep(0.68, 0.82,
                    vnoise(float2(sp.x * 6.0, sp.y * 30.0) * ds));
                alb = lerp(colA, colB, 0.5 + band * 0.28);
                alb *= 0.92 + fbm(sp * 3.0 * ds) * 0.16;
                alb *= 1.0 - pit * 0.30 * str;
                microH = pit * 0.6;
            }
#endif
#if !defined(TILE_SLIM_MATERIAL) || TILE_SLIM_MATERIAL == 9
            if (mtype == 9)      // Speckled vinyl / cork
            {
                float cloud = fbm(sp * 1.6 * ds);
                float spk1 = hash12(floor(sp * 70.0 * ds));
                float spk2 = hash12(floor(sp * 70.0 * ds) + 41.0);
                alb = lerp(colA, colB, cloud * 0.55);
                alb = lerp(alb, colB * 1.15, step(0.88, spk1) * detailFade);
                alb = lerp(alb, colA * 0.55, step(0.90, spk2) * detailFade);
                rough = _Roughness;
            }
#endif
#if !defined(TILE_SLIM_MATERIAL) || TILE_SLIM_MATERIAL == 10
            if (mtype == 10)     // Porcelain: near-plain, faint cloud
            {
                float cloud = fbm(sp * 1.1 * ds);
                alb = colA * (0.96 + cloud * 0.08);
                alb = lerp(alb, colB, smoothstep(0.6, 0.9, cloud) * 0.18 * str);
            }
#endif
#if !defined(TILE_SLIM_MATERIAL) || TILE_SLIM_MATERIAL == 11
            if (mtype == 11)     // Granite: crystal voronoi + speckle
            {
                float3 v = voronoi(sp * 16.0 * ds);
                float spk = hash12(floor(sp * 110.0 * ds));
                alb = lerp(colA, colB, v.z);
                alb *= 0.8 + v.z * 0.45;
                alb = lerp(alb, float3(0.05, 0.05, 0.06),
                           step(0.93, spk) * detailFade);
                alb = lerp(alb, float3(0.95, 0.95, 0.96),
                           step(spk, 0.06) * detailFade);
                rough = _Roughness * (0.8 + v.z * 0.4);
                microH = v.z * 0.15;
            }
#endif
#if !defined(TILE_SLIM_MATERIAL) || TILE_SLIM_MATERIAL == 12
            if (mtype == 12)          // Pool glass mosaic: glossy aqua chips
            {
                float3 v = voronoi(sp * 6.0 * ds);
                float chipTone = hash12(id * 3.7 + _Seed);
                alb = lerp(colA, colB, chipTone);
                alb = lerp(alb, colB * 1.2, smoothstep(0.5, 0.9, v.z) * 0.5);
                alb *= 0.82 + vnoise(sp * 20.0 * ds) * 0.36;
                // Glassy sparkle flecks, faded with footprint.
                float spk = hash12(floor(sp * 130.0 * ds));
                alb += step(0.97, spk) * 0.35 * detailFade;
                rough = _Roughness * (0.6 + chipTone * 0.5);
                microH = chipTone * 0.2;
            }
#endif
#if !defined(TILE_SLIM_MATERIAL) || TILE_SLIM_MATERIAL == 0
            if (mtype == 0)           // Plain glaze
            {
                float mot = fbm(sp * 2.5 * ds);
                alb = colA * (0.94 + mot * 0.12);
                rough = _Roughness * (0.85 + mot * 0.3);
            }
#endif
            return alb;
        }

        struct TileSample
        {
            float3 albedo;
            float rough;
            float height;
        };

        // Full pattern evaluation at pattern-plane coords p (tile units).
        // viewT feeds POM; pomFade gates it by distance.
        // needHeight false (Normal Relief 0, or beyond the relief
        // fade, or albedo-only bake) skips the shading height: the
        // height then feeds nothing, so the look is unchanged.
        TileSample samplePattern(float2 p, float2 viewT, float pomFade,
                                 bool needHeight)
        {
            p = parallax(p, viewT, pomFade);
            float2 id, local; float edge, parity;
            bool needParity = _CheckerMix != 0.0
                || (int)round(_MaterialType) == 6; // Encaustic motif
            layoutInfo(p, needParity, id, local, edge, parity);

            // Anti-shimmer: pixel footprint in tile units.
            float footprint = max(length(float2(ddx(p.x), ddy(p.x))),
                                  length(float2(ddx(p.y), ddy(p.y))));
            float detailFade = saturate(1.0 - footprint * 6.0);
            float aa = max(footprint * 0.7, 0.0015);

            float rough, microH;
            float3 alb = materialAlbedo(p, id, local, parity, detailFade,
                                        rough, microH);

            // Per-tile tint variation. Exact-zero gate: both uses are
            // multiplied by _PerTileVariation; tv = 0.5 makes the
            // (tv - 0.5) factor exactly 0.
            float tv = _PerTileVariation != 0.0
                ? hash12(id + _Seed * 1.37) : 0.5;
            alb *= 1.0 + (tv - 0.5) * 0.36 * _PerTileVariation;
            alb = lerp(alb, alb * float3(1.04, 0.99, 0.92),
                       (tv - 0.5) * _PerTileVariation);

            // Grout mask with derivative anti-aliasing.
            float gh = _GroutWidth * 0.5;
            float grout = 1.0 - smoothstep(gh - aa, gh + aa, edge);

            // Dirt: patches + grime concentrated in grout. Exact-zero
            // gates: Dirt 0 multiplies every dirtPatch use by 0, and
            // where the grout mask is exactly 0 the grout colour is
            // lerped in by 0, so its speckle noise feeds nothing.
            float dirtPatch = _Dirt != 0.0 ? fbm(p * 0.35 + _Seed) : 0.0;
            float3 groutCol = float3(0, 0, 0);
            if (grout > 0.0)
            {
                groutCol = _GroutColor.rgb
                    * (0.85 + vnoise(p * 18.0) * 0.3);
                groutCol *= 1.0 - _Dirt * (0.35 + dirtPatch * 0.45);
            }
            alb *= 1.0 - _Dirt * smoothstep(0.45, 0.85, dirtPatch) * 0.35;

            // Wear: pale worn edges + fine scratches.
            float edgeWear = smoothstep(gh + 0.10, gh + 0.01, edge)
                             * (1.0 - grout);
            // Exact-zero gate: scratch is multiplied by _Wear and
            // detailFade below, so it is exactly 0 if either is 0.
            float scratch = (_Wear != 0.0 && detailFade > 0.0)
                ? pow(saturate(1.0 - abs(
                    vnoise(float2(p.x * 2.0, p.y * 60.0)) * 2.0 - 1.0)), 8.0)
                : 0.0;
            alb = lerp(alb, alb * 1.25 + 0.06,
                       edgeWear * _Wear * 0.7);
            alb *= 1.0 + scratch * _Wear * 0.12 * detailFade;
            rough = saturate(rough + edgeWear * _Wear * 0.25);

            alb = lerp(alb, groutCol, grout);
            rough = lerp(rough, _GroutRoughness, grout);

            // Wetness: darken, drop roughness, puddle mask goes mirror-smooth.
            if (_Wetness > 0.001)
            {
                float puddle = smoothstep(0.55, 0.75,
                    fbm(p * 0.5 + _Seed * 2.0)) * _Wetness;
                alb *= 1.0 - _Wetness * 0.28 - puddle * 0.15;
                rough = lerp(rough, rough * 0.25, _Wetness * 0.8);
                rough = lerp(rough, 0.05, puddle);
            }

            TileSample s;
            s.albedo = alb;
            s.rough = saturate(rough);
            float h = needHeight ? heightFromLayout(edge, id) : 0.0;
            s.height = h + microH * 0.04 * (1.0 - grout) * detailFade;
            // Grout AO baked into albedo slightly (real AO comes from
            // lightmaps/probes; this keeps recesses reading in flat light).
            s.albedo *= lerp(1.0, 0.82, grout * _GroutDepth);
            return s;
        }

        // Derivative bump: perturb world normal by procedural height.
        float3 perturbNormal(float3 n, float3 pos, float h, float strength)
        {
            float3 dpx = ddx(pos), dpy = ddy(pos);
            float dhx = ddx(h), dhy = ddy(h);
            float3 r1 = cross(dpy, n), r2 = cross(n, dpx);
            float det = dot(dpx, r1);
            float3 grad = sign(det) * (dhx * r1 + dhy * r2);
            return normalize(abs(det) * n - grad * strength);
        }

        float2 rotate2(float2 p, float deg)
        {
            if (deg == 0.0) return p; // exact: cos 0 = 1, sin 0 = 0
            float a = deg * 0.01745329252;
            float c = cos(a), s = sin(a);
            return float2(c * p.x - s * p.y, s * p.x + c * p.y);
        }
        float2 capViewT(float2 t)
        {
            float l = length(t);
            return t * min(1.0, 2.5 / max(l, 1e-4));
        }

            // One light, original formula: diffuse + Blinn spec
            // pow(ndh, shininess) * (1-rough) * 0.6, both x ndl.
            // Attenuation = light colour x distance x shadow
            // (URP Light fields replace _LightColor0/atten).
            float3 shadeLight(float3 albedo, float3 n, float3 v,
                              float rough, Light light)
            {
                float3 lightDir = light.direction;
                float ndl = saturate(dot(n, lightDir));
                if (ndl <= 0.0) return float3(0, 0, 0);
                float3 atten = light.color
                             * light.distanceAttenuation
                             * light.shadowAttenuation;
                // Exact-zero gate: fully shadowed / out-of-range /
                // black lights contribute exactly 0; skip spec maths.
                if (dot(atten, atten) == 0.0) return float3(0, 0, 0);
                float3 halfDir = normalize(lightDir + v);
                float shininess = exp2(10.0 * (1.0 - rough) + 1.0);
                float spec = pow(saturate(dot(n, halfDir)), shininess)
                             * (1.0 - rough) * 0.6;
                return atten * ndl * (albedo + spec);
            }

            half4 frag(Varyings input) : SV_Target
            {
                UNITY_SETUP_INSTANCE_ID(input);
                UNITY_SETUP_STEREO_EYE_INDEX_POST_VERTEX(input);
            // Bake-down route (Editor/TileFloorAltspaceBakeWindow.cs): render the
            // pattern flat, unrotated, in UV space to Albedo/Normal/Mask
            // PNGs (ignores Projection/Rotation/POM; layout repeat is
            // seamless only for Square/Running bond/Octagon and dot),
            // then use a plain URP Lit material at zero procedural cost.
            if (_BakeMode > 0.5)
            {
                float2 bp = input.uv * _BakeTiles;
                if (_BakeMode > 1.5 && _BakeMode < 2.5)
                {
                    // Normal bake reads height only; the full pattern
                    // sample it used to compute and discard is skipped
                    // (editor bake path only, output identical).
                    float e = 0.01;
                    float hx = heightAt(bp + float2(e, 0)) - heightAt(bp - float2(e, 0));
                    float hy = heightAt(bp + float2(0, e)) - heightAt(bp - float2(0, e));
                    float3 tn = normalize(float3(-hx * _NormalStrength * 2.0,
                                                 -hy * _NormalStrength * 2.0, 1.0));
                    return float4(tn * 0.5 + 0.5, 1.0);
                }
                // Albedo bake needs no height; mask bake does.
                TileSample bs = samplePattern(bp, float2(0, 0), 0.0,
                                              _BakeMode >= 2.5);
                if (_BakeMode < 1.5) return float4(bs.albedo, 1.0);
                return float4(bs.rough, 0.0, bs.height, 1.0);
            }
            float3 camVec = GetCameraPositionWS() - input.positionWS;
            float camDist = length(camVec);
            float3 viewDir = camVec / max(camDist, 0.0001);
            float3 wp = input.positionWS;
            float3 wn = normalize(input.normalWS);
            float pomFade = 1.0 - smoothstep(_POMFade * 0.6, _POMFade, camDist);
            // Normal relief, fading with distance so it cannot shimmer.
            float reliefFade = 1.0 - smoothstep(6.0, 18.0, camDist);
            bool needHeight = _NormalStrength != 0.0 && reliefFade > 0.0;

            TileSample s;
            if (_Projection > 0.5)  // UV
            {
                float2 p = rotate2(input.uv * _UVScale, _Rotation);
                float2 viewT = capViewT(viewDir.xz / max(viewDir.y, 0.2));
                s = samplePattern(p, viewT, pomFade, needHeight);
            }
            else                    // Triplanar, world metres
            {
                float3 w = pow(abs(wn), _TriplanarSharpness);
                w /= (w.x + w.y + w.z);
                s.albedo = 0; s.rough = 0; s.height = 0;
                if (w.x > 0.01)
                {
                    float2 p = rotate2(wp.zy / _TileSize, _Rotation);
                    float2 vt = capViewT(viewDir.zy / max(abs(viewDir.x), 0.2)
                                         * sign(viewDir.x));
                    TileSample a = samplePattern(p, vt, pomFade, needHeight);
                    s.albedo += a.albedo * w.x; s.rough += a.rough * w.x;
                    s.height += a.height * w.x;
                }
                if (w.y > 0.01)
                {
                    float2 p = rotate2(wp.xz / _TileSize, _Rotation);
                    float2 vt = capViewT(viewDir.xz / max(abs(viewDir.y), 0.2)
                                         * sign(viewDir.y));
                    TileSample a = samplePattern(p, vt, pomFade, needHeight);
                    s.albedo += a.albedo * w.y; s.rough += a.rough * w.y;
                    s.height += a.height * w.y;
                }
                if (w.z > 0.01)
                {
                    float2 p = rotate2(wp.xy / _TileSize, _Rotation);
                    float2 vt = capViewT(viewDir.xy / max(abs(viewDir.z), 0.2)
                                         * sign(viewDir.z));
                    TileSample a = samplePattern(p, vt, pomFade, needHeight);
                    s.albedo += a.albedo * w.z; s.rough += a.rough * w.z;
                    s.height += a.height * w.z;
                }
            }

            // Exact-zero gate: relief strength 0 (Normal Relief 0 or
            // beyond the 18 m fade) leaves the geometric normal.
            float3 n = wn;
            if (needHeight)
                n = perturbNormal(wn, wp,
                    s.height * _GroutDepth * 0.05,
                    _NormalStrength * reliefFade);

            // Lighting: main directional (shadow-receiving) +
            // additional Forward lights + SH ambient + baked
            // reflection probe. Guarded zero-sun when no main
            // light (ambient/probe/additional remain).
            float3 col = s.albedo * SampleSH(n);
            Light mainLight = GetMainLight(input.shadowCoord);
            if (length(mainLight.direction) > 0.0001)
                col += shadeLight(s.albedo, n, viewDir, s.rough,
                                  mainLight);
            #if defined(_ADDITIONAL_LIGHTS)
            uint pixelLightCount = GetAdditionalLightsCount();
            for (uint lightIndex = 0; lightIndex < pixelLightCount; lightIndex++)
            {
                Light additionalLight = GetAdditionalLight(
                    lightIndex, input.positionWS, half4(1, 1, 1, 1));
                col += shadeLight(s.albedo, n, viewDir, s.rough,
                                  additionalLight);
            }
            #endif
            float fresnel = pow(1.0 - saturate(dot(n, viewDir)), 5.0);
            float reflAmt = lerp(0.04, 1.0, fresnel) * (1.0 - s.rough)
                            * (1.0 - s.rough);
            // Exact-zero gate: roughness 1 makes reflAmt exactly 0,
            // so the probe sample would be multiplied away.
            if (reflAmt > 0.0)
            {
                float3 reflDir = reflect(-viewDir, n);
                float3 probe = GlossyEnvironmentReflection(
                    reflDir, input.positionWS, s.rough, 1.0);
                col += probe * reflAmt;
            }

            col = MixFog(col, input.fogFactor);
            return half4(col, 1.0);
            }

            ENDHLSL
        }

        // Shadow casting, replacing original FallBack "Diffuse"
        // caster. Opaque, no alpha test, no displacement
        // (relief/POM are shading-only, so cast shadow matches
        // silhouette in both versions).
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
    CustomEditor "TileFloorAltspaceShaderGUI"
    FallBack Off
}
