// Concrete Brutalist - AltspaceVR / Unity 6000.3.21f1 / URP 17.4.0
// Creator SDK 4.0.46 (13 Dec 2026), standalone Quest assumed, Forward.
// Port of Quest/ConcreteBrutalist (Unity 2022.3 Built-in RP). Same 43
// properties, ranges, defaults and 14 presets; same tileable 2K texture
// set (albedo / normal / ORM) projected triplanar from world space
// onto static environment geometry (no usable UVs/tangents needed,
// normals required), with gated procedural variation layers:
// board-formed, exposed aggregate, bush-hammered, rough cast,
// weathered/stained, mossy, cracked, spalled, polished / dark basalt /
// white / wet (tint + PBR presets), formwork tie holes, grime streaks,
// optional panel joints, anti-repeat breakup, blowhole pitting and
// close-up detail. Maths and constants unchanged; URP includes/HLSL
// (see README Deviations). No Voronoi pattern is forced on you: the
// three voronoi layers (aggregate, bush-hammered, cracked) are gated
// amounts, 0 = off and free, exactly as the original.
//
// TEXTURES (assign all three - full import steps in README.md)
//   ConcreteBrutalist_Albedo_2K.jpg  sRGB ON, Default type
//   ConcreteBrutalist_Normal_2K.jpg  Texture Type = Normal map
//   ConcreteBrutalist_ORM_2K.jpg     sRGB OFF, packed: R = ambient
//       occlusion, G = roughness, B = height mask (metallic is 0 -
//       concrete is not metal, so blue carries the height the moss /
//       wetness logic needs)
//   All three byte-identical to the VRChat download's set, 2048x2048:
//   Wrap Mode Repeat, Filter Mode Trilinear, Generate Mip Maps ON,
//   Aniso Level 4-8. Android tab Max Size 2048 compressed, or 1024 on
//   all three for the ~quarter-memory fallback. One tile covers
//   _TileSize metres (default 6, range 0.5-30, ~341 px/m at default).
//   Base set is hole-free; pitting is procedural (_PittingAmount
//   default 0.35, Smooth Poured 0). Quest memory estimate from the
//   VRChat version: ~64 MiB uncompressed with mips in the editor;
//   ASTC-compressed on Quest roughly 4-7.5 MB for all three, roughly
//   1-1.9 MB at Max Size 1024. No mandated ASTC block size is
//   documented for AltspaceVR; Android textures <=2048 compressed is
//   the documented rule.
//
// PROJECTION / GEOMETRY
//   _Triplanar ON (default): world-anchored, STATIC environment only
//   (walls, columns, steps, sculpted masses). On a moving object the
//   pattern swims. _Triplanar OFF = UV mode (cheaper, sticks to
//   surface, needs clean UVs + tangents; _UvScale = metres per UV
//   unit). Board rows, tie holes and grime streaks align to world Y
//   on side faces in triplanar mode; in UV mode they follow the UVs
//   (V = up). _ProjectionRotation rotates triplanar axes around
//   world Y (gated, free at 0, no effect in UV mode). Procedural
//   relief is derivative bump shading: silhouettes do not move, no
//   displacement.
//
// RENDERING / LIGHTING
//   Opaque, Queue Geometry, Cull Back, ZWrite On (original set no
//   Cull/ZWrite, so Unity defaults applied; explicit here). Inside
//   faces of open geometry will not draw. Lit by main directional
//   only, RECEIVING its shadow (GetMainLight(shadowCoord) replaces
//   _WorldSpaceLightPos0/_LightColor0/UNITY_SHADOW_ATTENUATION;
//   hard shadows on Quest, one cascade, 1024 map; no
//   _MAIN_LIGHT_SHADOWS_SCREEN variant - if a Windows project enables
//   screen-space shadows this material falls back to unshadowed
//   rather than failing) + SH ambient (SampleSH replaces ShadeSH9;
//   scene ambient, or one baked-probe ambient per renderer - no
//   lightmap/APV sample in this shader) + baked reflection probe
//   (GlossyEnvironmentReflection replaces unity_SpecCube0 +
//   DecodeHDR; perceptual roughness is the computed rough value
//   directly, original probe LOD was rough * 6). Additional
//   point/spot lights do not affect it. Casts shadows (ShadowCaster
//   replaces FallBack "Diffuse" caster) and writes depth for the
//   Windows camera depth texture (DepthOnly). No DepthNormals pass:
//   Windows SSAO/decals get no correct normals (Quest has neither).
//   Place/bake a probe over the concrete for polished/wet, Type
//   Baked (realtime probes do not update on Quest), Probe
//   Blending/Box Projection on in URP assets including Android.
//   Scene fog via MixFog, as original.
//
// NO GrabPass, NO Scene Color, NO Scene Depth / depth texture read,
// NO opaque texture: opaque/depth screen textures are OFF on Quest
// in AltspaceVR and this shader never needed them. No Stencil
// block: does not write passthrough stencil bit 128. Safe-level
// BS/Mobile restriction applies to other players' avatars/
// inventory, not world scene materials. Stereo macros are in this
// .shader file, in every pass (Builder VR-shaders check reads it).
// Camera position is shared/centre, so specular/Fresnel agree in
// both eyes.
//
// COST: 3 texture taps per triplanar axis with weight >= 0.01, plus
// 1 anti-repeat albedo tap per axis while _AntiRepeat > 0 (default
// 0.65) and 1 detail normal tap per axis within the 4-14 m fade
// while _DetailAmount > 0 (default 0.35): flat wall near camera
// pays 5 taps at defaults, 3 with anti-repeat+detail off; diagonal/
// curved faces pay per extra axis (two axes 10, three axes 15 at
// defaults, before probe + shadow samples). Variation layers run
// per blended axis and are gated (amount 0 = skipped, free);
// voronoi layers (aggregate / bush-hammered / cracked, 9-cell
// search each) are the expensive ones - one at a time on
// screen-filling Quest surfaces. _TriplanarSharpness up = fewer
// blended axes = cheaper. Concrete filling both eyes is worst case.
// OPTIMISATION PASS (17 Dec 2026): output-identical exact-zero /
// early-out / reuse only - camera position fetched once; triplanar
// weights at the default sharpness 6 by multiplication instead of
// pow(); Normal Strength 1 (default, after the existing saturate
// clamp) skips the identity lerp+renormalise; far fade skipped
// inside 45% of Far Fade Distance where its mix is exactly 0;
// Fresnel ^5 by multiplication; sun/shadow, specular, SH ambient
// and reflection-probe work skipped only when their strength is
// exactly 0; ORM/moss accumulation skipped when wetness/moss are
// off (their only readers); detail-normal rotation skipped when
// detail is off. No property, range, default, preset or texture
// changed; no half precision added and existing precision kept;
// no toggle converted to a keyword, so saved materials keep
// working. Cheaper quality-changing options stay the existing
// opt-in knobs (UV mode, Anti-repeat 0, Detail 0, sharpness up,
// one voronoi layer, 1K textures) - see README Performance.
// No frame-time gain is claimed: without a before/after Quest
// measurement of the same scene, no gain can be stated. There is
// no single-axis toggle and no cheap-noise toggle in this shader;
// the gated amounts above are uniform branches (amount <= 0.001
// skips the layer), not shader keywords, so saved materials keep
// their values. No bake script or bake tool is included: baking
// a finished look down to unique UV maps is a manual/external
// step (see README Bake-down route).
// Verification: NOT compiled in Unity 6000.3.21f1, NOT Altspace
// Builder upload-validated, NOT Quest frame-time tested.
Shader "Altspace/ConcreteBrutalist"
{
    Properties
    {
        [Header(Texture set 2K tileable)]
        _AlbedoTex ("Albedo (sRGB)", 2D) = "white" {}
        _NormalTex ("Normal (linear, Normal map type)", 2D) = "bump" {}
        _ORMTex ("ORM packed R=AO G=Rough B=Height (linear)", 2D) = "gray" {}
        _TileSize ("Tile size (metres per repeat)", Range(0.5, 30)) = 6
        [Header(Projection)]
        [Toggle] _Triplanar ("Triplanar (static env, no UVs)", Float) = 1
        _TriplanarSharpness ("Triplanar blend sharpness", Range(1, 16)) = 6
        _UvScale ("UV scale (UV mode only, metres)", Range(0.1, 200)) = 10
        _ProjectionRotation ("Projection rotation (degrees, triplanar)", Range(-180, 180)) = 0
        _AntiRepeat ("Anti-repeat breakup", Range(0, 1)) = 0.65
        [Header(Base concrete)]
        _Tint ("Tint", Color) = (1, 1, 1, 1)
        _ColourVariation ("Large colour variation", Range(0, 1)) = 0.4
        _VariationScale ("Variation patch scale (per metre)", Range(0.01, 1)) = 0.12
        _Seed ("Pattern seed", Range(0, 50)) = 7
        _DetailAmount ("Close-up detail (anti-blur)", Range(0, 1)) = 0.35
        _PittingAmount ("Blowhole pitting amount", Range(0, 1)) = 0.35
        [Header(Variations mix freely 0 = off and free)]
        _BoardAmount ("Board-formed amount", Range(0, 1)) = 0
        _BoardWidth ("Board width (metres)", Range(0.08, 0.6)) = 0.22
        _AggregateAmount ("Exposed aggregate amount", Range(0, 1)) = 0
        _AggregateScale ("Aggregate stones (per metre)", Range(4, 40)) = 14
        _BushHammerAmount ("Bush-hammered amount", Range(0, 1)) = 0
        _RoughCastAmount ("Rough cast amount", Range(0, 1)) = 0
        _StainAmount ("Weathered / stained amount", Range(0, 1)) = 0
        _PatchScale ("Weathered patch size (metres)", Range(0.5, 12)) = 4
        _GrimeStreaks ("Grime rain streaks", Range(0, 1)) = 0
        _MossAmount ("Moss amount", Range(0, 1)) = 0
        _MossColor ("Moss colour", Color) = (0.23, 0.38, 0.14, 1)
        _CrackAmount ("Cracked amount", Range(0, 1)) = 0
        _SpallAmount ("Spalled amount", Range(0, 1)) = 0
        _TieHoles ("Formwork tie holes", Range(0, 1)) = 0
        _TieSpacing ("Tie hole spacing (metres)", Range(0.3, 2.5)) = 1.2
        _PanelJoints ("Panel joints (optional)", Range(0, 1)) = 0
        _PanelSpacing ("Panel spacing (metres)", Range(0.5, 6)) = 2.4
        [Header(Wetness)]
        _Wetness ("Wetness", Range(0, 1)) = 0
        _WetDarken ("Wet darkening", Range(0, 1)) = 0.55
        [Header(PBR response)]
        _NormalStrength ("Normal strength", Range(0, 2.5)) = 1
        _RoughnessScale ("Roughness scale", Range(0.2, 1.6)) = 1
        _AoStrength ("AO strength", Range(0, 2)) = 1
        _ReflectionStrength ("Reflection probe strength", Range(0, 2)) = 0.7
        _Specular ("Sun specular", Range(0, 2)) = 0.6
        _SunIntensity ("Sun intensity", Range(0, 2)) = 1
        _AmbientStrength ("Ambient (SH) strength", Range(0, 2)) = 1
        [Header(Distance fade)]
        _FarFadeDistance ("Far fade distance (metres)", Range(10, 400)) = 120
        _FarColor ("Far concrete colour", Color) = (0.55, 0.55, 0.53, 1)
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
            // Main-light shadow receiving, as the original's
            // UNITY_SHADOW_ATTENUATION. No _MAIN_LIGHT_SHADOWS_SCREEN
            // variant (screen-space shadows are a Windows renderer
            // feature; Quest Forward does not use them) and no
            // soft-shadow keyword (Quest shadows are hard).
            #pragma multi_compile _ _MAIN_LIGHT_SHADOWS _MAIN_LIGHT_SHADOWS_CASCADE
            // Reflection-probe variants URP needs to select/blend/
            // box-project baked probes (same set as earlier ports).
            #pragma multi_compile_fragment _ _REFLECTION_PROBE_BLENDING
            #pragma multi_compile_fragment _ _REFLECTION_PROBE_BOX_PROJECTION
            #if UNITY_VERSION >= 60000100
            #pragma multi_compile_fragment _ _REFLECTION_PROBE_ATLAS
            #endif
            #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Core.hlsl"
            // Lighting.hlsl: GetMainLight(shadowCoord), SampleSH(),
            // and (via GlobalIllumination.hlsl)
            // GlossyEnvironmentReflection(). No additional-light or
            // lightmap/APV keywords: neither is read, matching the
            // original.
            #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Lighting.hlsl"

            // Texture slots stay outside the CBUFFER.
            TEXTURE2D(_AlbedoTex); SAMPLER(sampler_AlbedoTex);
            TEXTURE2D(_NormalTex); SAMPLER(sampler_NormalTex);
            TEXTURE2D(_ORMTex);    SAMPLER(sampler_ORMTex);

            CBUFFER_START(UnityPerMaterial)
                float _TileSize;
                float _Triplanar;
                float _TriplanarSharpness;
                float _UvScale;
                float _ProjectionRotation;
                float _AntiRepeat;
                float4 _Tint;
                float _ColourVariation;
                float _VariationScale;
                float _Seed;
                float _DetailAmount;
                float _PittingAmount;
                float _BoardAmount;
                float _BoardWidth;
                float _AggregateAmount;
                float _AggregateScale;
                float _BushHammerAmount;
                float _RoughCastAmount;
                float _StainAmount;
                float _PatchScale;
                float _GrimeStreaks;
                float _MossAmount;
                float4 _MossColor;
                float _CrackAmount;
                float _SpallAmount;
                float _TieHoles;
                float _TieSpacing;
                float _PanelJoints;
                float _PanelSpacing;
                float _Wetness;
                float _WetDarken;
                float _NormalStrength;
                float _RoughnessScale;
                float _AoStrength;
                float _ReflectionStrength;
                float _Specular;
                float _SunIntensity;
                float _AmbientStrength;
                float _FarFadeDistance;
                float4 _FarColor;
            CBUFFER_END

            struct Attributes
            {
                float4 positionOS : POSITION;
                float3 normalOS : NORMAL;
                float4 tangentOS : TANGENT;
                float2 uv : TEXCOORD0;
                UNITY_VERTEX_INPUT_INSTANCE_ID
            };

            struct Varyings
            {
                float4 positionCS : SV_POSITION;
                float3 positionWS : TEXCOORD0;
                float3 normalWS : TEXCOORD1;
                float2 uv : TEXCOORD2;
                float3 tangentWS : TEXCOORD3;
                float3 bitangentWS : TEXCOORD4;
                float fogFactor : TEXCOORD5;
                float4 shadowCoord : TEXCOORD6;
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
                output.tangentWS = TransformObjectToWorldDir(input.tangentOS.xyz);
                // Original bitangent formula kept (no negative-scale
                // handedness flip): UV mode on negatively scaled
                // meshes may mirror normal detail, as in VRChat.
                output.bitangentWS = cross(output.normalWS, output.tangentWS)
                                   * input.tangentOS.w;
                output.uv = input.uv;
                output.fogFactor = ComputeFogFactor(output.positionCS.z);
                output.shadowCoord = TransformWorldToShadowCoord(output.positionWS);
                return output;
            }

            // URP normal unpack (original BIRP UnpackNormal):
            // UnpackNormalmapRGorAG handles the platform normal-map
            // packing (RG or AG) and reconstructs Z, so import the
            // normal texture as Texture Type = Normal map.
            float3 ConcreteUnpackNormal(float2 uv)
            {
                return UnpackNormalmapRGorAG(
                    SAMPLE_TEXTURE2D(_NormalTex, sampler_NormalTex, uv));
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
            float fbm2(float2 p)
            {
                return vnoise(p) * 0.65 + vnoise(p * 2.13 + 17.0) * 0.35;
            }
            // Voronoi: x = F1, y = F2, z = cell hash.
            float3 voronoi(float2 p)
            {
                float2 ip = floor(p), fp = frac(p);
                float f1 = 8.0, f2 = 8.0, id = 0.0;
                for (int j = -1; j <= 1; j++)
                for (int i = -1; i <= 1; i++)
                {
                    float2 g = float2(i, j);
                    float2 cell = ip + g;
                    float2 o = float2(hash21(cell), hash21(cell + 19.19));
                    float2 r = g + o - fp;
                    float d = dot(r, r);
                    if (d < f1) { f2 = f1; f1 = d; id = hash21(cell + 7.7); }
                    else if (d < f2) { f2 = d; }
                }
                return float3(sqrt(f1), sqrt(f2), id);
            }

            // Procedural variation layers for one projection plane.
            // p = plane coords in metres, vert = 1 on side faces (board rows,
            // tie holes, streaks live there), 0 on top faces.
            // Modifies albedo / rough / ao in place; returns shading height
            // (metres, small) and writes the moss mask for global blending.
            float patternPlane(float2 p, float vert,
                              inout float3 albedo, inout float rough,
                              inout float ao, out float mossMask)
            {
                float h = 0.0;
                mossMask = 0.0;
                float2 sp = p + _Seed * 3.71;

                // Sparse blowhole pitting: ~1.3 holes/m2 at full
                // amount, jittered grid (no voronoi loop). 0 = none;
                // Smooth Poured / Polished presets set it to 0.
                if (_PittingAmount > 0.001)
                {
                    float cell = 0.55;
                    float2 id = floor(sp / cell);
                    float on = step(0.62, hash21(id + 5.3));
                    float2 centre = (id + 0.25 + 0.5 * float2(
                        hash21(id + 3.1), hash21(id + 9.7))) * cell;
                    float rad = lerp(0.008, 0.030, hash21(id + 7.9));
                    float hole = (1.0 - smoothstep(rad * 0.55, rad,
                        length(sp - centre))) * on * _PittingAmount;
                    albedo *= 1.0 - hole * 0.38;
                    h -= hole * 0.004;
                    ao *= 1.0 - hole * 0.30;
                }

                if (_BoardAmount > 0.001 && vert > 0.001)
                {
                    float amt = _BoardAmount * vert;
                    float row = floor(p.y / _BoardWidth);
                    float f = frac(p.y / _BoardWidth);
                    float dGroove = min(f, 1.0 - f) * _BoardWidth;
                    float groove = 1.0 - smoothstep(0.0, 0.014, dGroove);
                    float grain = vnoise(float2(p.x * 2.2, p.y * 110.0));
                    float grain2 = vnoise(float2(p.x * 0.7 + row * 13.1, p.y * 34.0));
                    float plank = hash21(float2(row, _Seed));
                    albedo *= 1.0 - amt * (groove * 0.5
                        + (grain - 0.5) * 0.20 + (grain2 - 0.5) * 0.14
                        + (plank - 0.5) * 0.13);
                    h -= groove * 0.007 * amt;
                    rough = saturate(rough + amt * 0.04);
                }
                if (_AggregateAmount > 0.001)
                {
                    float3 v = voronoi(sp * _AggregateScale);
                    float edge = smoothstep(0.015, 0.11, v.y - v.x);
                    float3 pebble = lerp(float3(0.36, 0.33, 0.30),
                                        float3(0.78, 0.73, 0.66), v.z);
                    pebble = lerp(pebble, float3(0.55, 0.42, 0.33),
                                  step(0.78, v.z) * 0.7);
                    pebble = lerp(pebble, float3(0.22, 0.22, 0.24),
                                  step(v.z, 0.16) * 0.8);
                    pebble *= 0.85 + 0.3 * vnoise(sp * _AggregateScale * 3.0);
                    float3 matrix = albedo * 0.72;
                    albedo = lerp(albedo, lerp(matrix, pebble, edge),
                                  _AggregateAmount);
                    h += (edge - 0.45) * 0.005 * _AggregateAmount;
                    rough = lerp(rough, lerp(0.95, 0.55, edge),
                                 _AggregateAmount * 0.8);
                    ao *= 1.0 - (1.0 - edge) * 0.35 * _AggregateAmount;
                }
                if (_BushHammerAmount > 0.001)
                {
                    float3 v = voronoi(sp * 34.0);
                    float pit = 1.0 - smoothstep(0.05, 0.36, v.x); // reversed smoothstep rewritten identically
                    float chip = vnoise(sp * 120.0);
                    albedo *= 1.0 - _BushHammerAmount
                        * (pit * 0.27 + (chip - 0.5) * 0.18);
                    h -= pit * 0.0035 * _BushHammerAmount;
                    rough = saturate(rough + _BushHammerAmount * 0.05);
                    ao *= 1.0 - pit * 0.3 * _BushHammerAmount;
                }
                if (_RoughCastAmount > 0.001)
                {
                    float coarse = fbm2(sp * 16.0);
                    float finer = vnoise(sp * 90.0);
                    albedo *= 1.0 + _RoughCastAmount
                        * ((coarse - 0.5) * 0.30 + (finer - 0.5) * 0.16);
                    h += (coarse - 0.5) * 0.009 * _RoughCastAmount;
                    rough = saturate(rough + _RoughCastAmount * 0.04);
                }
                if (_StainAmount > 0.001)
                {
                    // _PatchScale = metres per weathered patch
                    // (default 4, larger = broader damp patches).
                    float pf = 2.0 / max(_PatchScale, 0.1);
                    float blotch = fbm2(sp * 0.55 * pf);
                    float damp = smoothstep(0.52, 0.85, blotch);
                    float salt = smoothstep(0.72, 0.92,
                                           fbm2(sp * 1.4 * pf + 31.0));
                    albedo = lerp(albedo, albedo * float3(0.62, 0.58, 0.52),
                                  damp * _StainAmount);
                    albedo = lerp(albedo, float3(0.88, 0.87, 0.83),
                                  salt * _StainAmount * 0.55);
                    rough = lerp(rough, 0.98, damp * _StainAmount * 0.6);
                }
                if (_GrimeStreaks > 0.001 && vert > 0.001)
                {
                    float n = vnoise(float2(sp.x * 13.0, p.y * 0.32))
                           * vnoise(float2(sp.x * 3.2, p.y * 0.10));
                    float streak = smoothstep(0.16, 0.42, n)
                                * _GrimeStreaks * vert;
                    albedo *= 1.0 - streak * 0.42;
                    rough = lerp(rough, 0.45, streak * 0.5);
                }
                if (_CrackAmount > 0.001)
                {
                    float3 v = voronoi(sp * 1.55);
                    float mask = smoothstep(0.42, 0.72, fbm2(sp * 0.75));
                    float crack = (1.0 - smoothstep(0.0, 0.030, v.y - v.x))
                               * mask * _CrackAmount;
                    albedo *= 1.0 - crack * 0.58;
                    h -= crack * 0.005;
                    ao *= 1.0 - crack * 0.4;
                }
                if (_SpallAmount > 0.001)
                {
                    float spPatch = smoothstep(0.60, 0.70, fbm2(sp * 2.1 + 53.0))
                               * _SpallAmount;
                    float grit = vnoise(sp * 70.0);
                    float3 inner = float3(0.42, 0.38, 0.34)
                                * (0.75 + 0.5 * grit);
                    albedo = lerp(albedo, inner, spPatch * 0.9);
                    h -= spPatch * 0.007;
                    rough = lerp(rough, 1.0, spPatch);
                    ao *= 1.0 - spPatch * 0.25;
                }
                if (_TieHoles > 0.001 && vert > 0.001)
                {
                    float2 g = p / _TieSpacing;
                    float2 local = (frac(g) - 0.5) * _TieSpacing;
                    float d = length(local);
                    float hole = (1.0 - smoothstep(0.019, 0.029, d))
                              * _TieHoles * vert;
                    float rim = smoothstep(0.029, 0.044, d)
                             * (1.0 - smoothstep(0.044, 0.075, d))
                             * _TieHoles * vert;
                    float drip = (1.0 - smoothstep(0.008, 0.045, abs(local.x)))
                        * (1.0 - smoothstep(-0.35, 0.02, local.y)) // reversed smoothstep rewritten identically
                        * step(local.y, 0.0) * _TieHoles * vert;
                    albedo *= 1.0 - hole * 0.64 - rim * 0.15 - drip * 0.24;
                    h -= hole * 0.012;
                    ao *= 1.0 - hole * 0.5;
                }
                if (_PanelJoints > 0.001)
                {
                    float2 g = p / _PanelSpacing;
                    float2 f = frac(g);
                    float2 dEdge = min(f, 1.0 - f) * _PanelSpacing;
                    float groove = 1.0 - smoothstep(0.0, 0.016,
                                        min(dEdge.x, dEdge.y));
                    groove *= _PanelJoints;
                    albedo *= 1.0 - groove * 0.55;
                    h -= groove * 0.008;
                    ao *= 1.0 - groove * 0.35;
                }
                if (_MossAmount > 0.001)
                {
                    float n = fbm2(sp * 1.7) * 0.72
                           + vnoise(sp * 9.0) * 0.28;
                    mossMask = smoothstep(0.54, 0.74, n) * _MossAmount;
                }
                return h;
            }

            void sampleAxis(float2 uv, out float3 alb, out float3 orm,
                            out float3 nrm)
            {
                alb = SAMPLE_TEXTURE2D(_AlbedoTex, sampler_AlbedoTex, uv).rgb;
                orm = SAMPLE_TEXTURE2D(_ORMTex, sampler_ORMTex, uv).rgb;
                nrm = ConcreteUnpackNormal(uv);
            }

            // Anti-repeat breakup: blend the albedo with a rotated,
            // rescaled second sample in large soft patches (world-
            // anchored, never tiles), so the repeat does not read
            // even at a large Tile Size. +1 albedo tap per axis
            // while on; 0 = off and free. Albedo only - relief
            // (normal/ORM) stays single-sample, it repeats far
            // less visibly than colour.
            float3 antiBlend(float2 plane, float3 a)
            {
                if (_AntiRepeat < 0.001) return a;
                float2x2 rot = float2x2(0.80, 0.60, -0.60, 0.80);
                float2 uv2 = mul(rot, plane * 0.371) / _TileSize
                           + float2(0.37, 0.71) + _Seed * 0.013;
                float m = smoothstep(0.32, 0.68,
                    fbm2(plane * 0.16 + _Seed * 1.7)) * _AntiRepeat;
                return lerp(a, SAMPLE_TEXTURE2D(_AlbedoTex, sampler_AlbedoTex, uv2).rgb, m * 0.85);
            }

            // Screen-space-derivative bump from procedural height.
            float3 perturbNormal(float3 n, float3 pos, float h)
            {
                float3 dpx = ddx(pos), dpy = ddy(pos);
                float dhx = ddx(h), dhy = ddy(h);
                float3 r1 = cross(dpy, n), r2 = cross(n, dpx);
                float det = dot(dpx, r1);
                float3 grad = sign(det) * (dhx * r1 + dhy * r2);
                return normalize(abs(det) * n - grad);
            }

            half4 frag(Varyings input) : SV_Target
            {
                UNITY_SETUP_INSTANCE_ID(input);
                UNITY_SETUP_STEREO_EYE_INDEX_POST_VERTEX(input);
                float3 wp = input.positionWS;
                float3 wn = normalize(input.normalWS);
                float3 camPos = GetCameraPositionWS();
                float camDist = distance(wp, camPos);
                float detailFade = 1.0 - smoothstep(4.0, 14.0, camDist);
                bool useDetail = _DetailAmount > 0.001 && detailFade > 0.001;

                float3 albedo = 0; float3 orm = 0; float3 n = wn;
                float rough = 0.0; float ao = 1.0; float mossMask = 0.0;
                float procH = 0.0;
                float3 detailWorld = wn;

                if (_Triplanar > 0.5)
                {
                    // Optional projection rotation around world Y (gated:
                    // free at 0). rp/rn are position/normal in projection
                    // space; normals are rotated back before lighting.
                    float3 rp = wp; float3 rn = wn;
                    float pc = 1.0, ps = 0.0;
                    if (abs(_ProjectionRotation) > 0.001)
                    {
                        float a = _ProjectionRotation * 0.01745329252;
                        pc = cos(a); ps = sin(a);
                        rp = float3(pc * wp.x - ps * wp.z, wp.y,
                                    ps * wp.x + pc * wp.z);
                        rn = normalize(float3(pc * wn.x - ps * wn.z, wn.y,
                                             ps * wn.x + pc * wn.z));
                    }
                    // Default sharpness 6 by multiplication (same
                    // maths as pow, no exp/log); any other value
                    // takes the original pow path unchanged.
                    float3 w;
                    if (_TriplanarSharpness == 6.0)
                    {
                        float3 a6 = abs(rn);
                        float3 a3 = a6 * a6 * a6;
                        w = a3 * a3;
                    }
                    else
                        w = pow(abs(rn), _TriplanarSharpness);
                    w /= (w.x + w.y + w.z);
                    float3 nx = float3(0, 0, 1), ny = float3(0, 0, 1),
                          nz = float3(0, 0, 1);
                    float3 dnx = float3(0, 0, 1), dny = float3(0, 0, 1),
                          dnz = float3(0, 0, 1);
                    // X plane (side), Y plane (top), Z plane (side).
                    if (w.x > 0.01)
                    {
                        float3 a, o, tn; float mm;
                        sampleAxis(rp.zy / _TileSize, a, o, tn); nx = tn;
                        float r = saturate(o.g * _RoughnessScale);
                        float aoA = o.r;
                        a = antiBlend(rp.zy, a);
                        float hh = patternPlane(rp.zy, 1.0, a, r, aoA, mm);
                        albedo += a * w.x;
                        // orm is read only by wetness, mossMask
                        // only by moss: skip both accumulations
                        // when those layers are off (exact zero).
                        if (_Wetness > 0.001) orm += o * w.x;
                        rough += r * w.x;
                        ao = lerp(ao, aoA, w.x);
                        if (_MossAmount > 0.001) mossMask += mm * w.x;
                        procH += hh * w.x;
                        if (useDetail)
                            dnx = ConcreteUnpackNormal(rp.zy / 1.8);
                    }
                    if (w.y > 0.01)
                    {
                        float3 a, o, tn; float mm;
                        sampleAxis(rp.xz / _TileSize, a, o, tn); ny = tn;
                        float r = saturate(o.g * _RoughnessScale);
                        float aoA = o.r;
                        a = antiBlend(rp.xz, a);
                        float hh = patternPlane(rp.xz, 0.0, a, r, aoA, mm);
                        albedo += a * w.y;
                        // orm is read only by wetness, mossMask
                        // only by moss: skip both accumulations
                        // when those layers are off (exact zero).
                        if (_Wetness > 0.001) orm += o * w.y;
                        rough += r * w.y;
                        ao = lerp(ao, aoA, w.y);
                        if (_MossAmount > 0.001) mossMask += mm * w.y;
                        procH += hh * w.y;
                        if (useDetail)
                            dny = ConcreteUnpackNormal(rp.xz / 1.8);
                    }
                    if (w.z > 0.01)
                    {
                        float3 a, o, tn; float mm;
                        sampleAxis(rp.xy / _TileSize, a, o, tn); nz = tn;
                        float r = saturate(o.g * _RoughnessScale);
                        float aoA = o.r;
                        a = antiBlend(rp.xy, a);
                        float hh = patternPlane(rp.xy, 1.0, a, r, aoA, mm);
                        albedo += a * w.z;
                        // orm is read only by wetness, mossMask
                        // only by moss: skip both accumulations
                        // when those layers are off (exact zero).
                        if (_Wetness > 0.001) orm += o * w.z;
                        rough += r * w.z;
                        ao = lerp(ao, aoA, w.z);
                        if (_MossAmount > 0.001) mossMask += mm * w.z;
                        procH += hh * w.z;
                        if (useDetail)
                            dnz = ConcreteUnpackNormal(rp.xy / 1.8);
                    }
                    // Whiteout-style triplanar normal blend.
                    float3 nX = float3(nx.xy + rn.zy, abs(nx.z) * rn.x);
                    float3 nY = float3(ny.xy + rn.xz, abs(ny.z) * rn.y);
                    float3 nZ = float3(nz.xy + rn.xy, abs(nz.z) * rn.z);
                    n = normalize(nX.zyx * w.x + nY.xzy * w.y + nZ.xyz * w.z);
                    // Clamp preserved: strength >= 1 acts as 1.
                    // At exactly 1 the lerp is the identity and n
                    // is already normalised, so skip both.
                    float nsClamped = saturate(_NormalStrength);
                    if (nsClamped < 1.0)
                        n = normalize(lerp(rn, n, nsClamped));
                    if (useDetail)
                    {
                        float3 dnX = float3(dnx.xy + rn.zy, abs(dnx.z) * rn.x);
                        float3 dnY = float3(dny.xy + rn.xz, abs(dny.z) * rn.y);
                        float3 dnZ = float3(dnz.xy + rn.xy, abs(dnz.z) * rn.z);
                        detailWorld = normalize(dnX.zyx * w.x
                                              + dnY.xzy * w.y
                                              + dnZ.xyz * w.z);
                    }
                    if (abs(_ProjectionRotation) > 0.001)
                    {
                        n = normalize(float3(pc * n.x + ps * n.z, n.y,
                                            -ps * n.x + pc * n.z));
                        // detailWorld is read only under useDetail.
                        if (useDetail)
                            detailWorld = normalize(float3(
                                pc * detailWorld.x + ps * detailWorld.z,
                                detailWorld.y,
                                -ps * detailWorld.x + pc * detailWorld.z));
                    }
                }
                else
                {
                    float2 uv = input.uv * (_UvScale / _TileSize);
                    float3 tn; float mm;
                    sampleAxis(uv, albedo, orm, tn);
                    rough = saturate(orm.g * _RoughnessScale);
                    ao = orm.r;
                    float2 p = input.uv * _UvScale;
                    albedo = antiBlend(p, albedo);
                    procH = patternPlane(p, 1.0, albedo, rough, ao, mm);
                    mossMask = mm;
                    tn.xy *= _NormalStrength;
                    n = normalize(input.tangentWS * tn.x
                                + input.bitangentWS * tn.y + wn * tn.z);
                    if (useDetail)
                    {
                        float3 dn = ConcreteUnpackNormal(input.uv * (_UvScale / 1.8));
                        detailWorld = normalize(input.tangentWS * dn.x
                            + input.bitangentWS * dn.y + wn * dn.z);
                    }
                }

                if (useDetail)
                    n = normalize(n + (detailWorld - wn)
                                  * _DetailAmount * detailFade * 0.5);
                if (abs(procH) > 0.00001)
                    n = perturbNormal(n, wp, procH);

                albedo *= _Tint.rgb;

                // Large colour variation (gated).
                if (_ColourVariation > 0.001)
                {
                    float v = (fbm2(wp.xy * _VariationScale + _Seed)
                            + fbm2(wp.zy * _VariationScale + _Seed)) * 0.5;
                    float3 warm = float3(1.10, 1.0, 0.86);
                    float3 cool = float3(0.90, 0.97, 1.06);
                    albedo = lerp(albedo,
                                  albedo * lerp(cool, warm, v),
                                  _ColourVariation);
                }

                // Macro breakup (part of Anti-repeat): two world-
                // anchored scales of brightness/roughness drift
                // that never tile, breaking up large facades.
                if (_AntiRepeat > 0.001)
                {
                    float macro = (fbm2(wp.xz * 0.045 + _Seed * 2.3)
                                + fbm2(wp.xy * 0.045 + _Seed)) * 0.5;
                    float macro2 = fbm2(wp.zy * 0.21 + _Seed * 0.7);
                    albedo *= 1.0 + ((macro - 0.5) * 0.16
                        + (macro2 - 0.5) * 0.07) * _AntiRepeat;
                    rough = saturate(rough
                        + (macro2 - 0.5) * 0.08 * _AntiRepeat);
                }

                // Moss: strongest on up-facing and in crevices (low AO),
                // still present low on walls, never on undersides.
                if (_MossAmount > 0.001)
                {
                    float up = saturate(0.30 + 0.70 * wn.y);
                    float m = saturate(mossMask * up
                             * (0.55 + 0.65 * (1.0 - ao)));
                    float detail = 0.65 + 0.7 * vnoise(
                        (wp.xz + wp.xy) * 26.0 + _Seed);
                    albedo = lerp(albedo, _MossColor.rgb * detail, m);
                    rough = lerp(rough, 1.0, m);
                }

                // Wet concrete: darkens everywhere, pools (smooths) most
                // on up-facing low spots (height mask in ORM blue).
                float wet = 0.0;
                if (_Wetness > 0.001)
                {
                    float up = saturate(wn.y);
                    float low = 1.0 - orm.b;
                    wet = _Wetness * saturate(0.55 + 0.45 * up);
                    albedo *= 1.0 - wet * _WetDarken;
                    float pool = _Wetness * up * smoothstep(0.45, 0.85, low);
                    rough = lerp(rough, 0.16, saturate(wet * 0.75 + pool));
                }

                if (_AoStrength != 0.0)
                {
                    ao = saturate(lerp(1.0, ao, _AoStrength));
                    albedo *= ao;
                }
                else
                    ao = 1.0; // exact: lerp(1, ao, 0) = 1

                // Far fade: melt tiling into one concrete colour.
                // Inside 45% of the distance the mix is exactly
                // 0, so skip the three identity lerps and the
                // renormalise of the already-unit normal.
                if (camDist > _FarFadeDistance * 0.45)
                {
                    float farMix = smoothstep(_FarFadeDistance * 0.45,
                                             _FarFadeDistance, camDist);
                    albedo = lerp(albedo, _FarColor.rgb, farMix * 0.85);
                    rough = lerp(rough, 0.95, farMix);
                    n = normalize(lerp(n, wn, farMix));
                }

                // Lighting: main directional (shadow-receiving, as
                // original UNITY_SHADOW_ATTENUATION) + SH ambient +
                // baked reflection probe. Guarded zero-sun when no
                // main light (ambient/probe remain).
                // Exact-zero gates: each block below is skipped
                // only when its strength is exactly 0, where its
                // contribution was exactly 0. At defaults (Sun 1,
                // Specular 0.6, Ambient 1, Reflection 0.7) every
                // block runs with the original maths.
                float3 L = float3(0, 1, 0);
                float3 sun = float3(0, 0, 0);
                float ndl = 0.0;
                if (_SunIntensity != 0.0)
                {
                    Light mainLight = GetMainLight(input.shadowCoord);
                    float sunLen = length(mainLight.direction);
                    L = sunLen > 0.0001
                      ? mainLight.direction / sunLen
                      : float3(0, 1, 0);
                    ndl = saturate(dot(n, L));
                    sun = sunLen > 0.0001
                        ? mainLight.color * _SunIntensity
                          * mainLight.shadowAttenuation
                        : float3(0, 0, 0);
                }
                float3 V = normalize(camPos - wp);
                float3 ambient = float3(0, 0, 0);
                if (_AmbientStrength != 0.0)
                    ambient = SampleSH(n) * _AmbientStrength;
                float3 col = albedo * (ambient + sun * ndl);

                if (_Specular != 0.0 && _SunIntensity != 0.0)
                {
                    float3 H = normalize(L + V);
                    float specPow = exp2((1.0 - rough) * 10.0 + 1.0);
                    float spec = pow(saturate(dot(n, H)), specPow)
                               * (1.0 - rough);
                    col += sun * spec * _Specular * (0.3 + wet);
                }

                if (_ReflectionStrength != 0.0)
                {
                    float3 R = reflect(-V, n);
                    // Perceptual roughness = rough (original probe
                    // LOD was rough * 6); occlusion applied
                    // outside as original, so pass 1.0 here.
                    float3 probeCol = GlossyEnvironmentReflection(
                        R, wp, saturate(rough), 1.0);
                    // Fresnel ^5 by multiplication (same maths).
                    float fresBase = 1.0 - saturate(dot(n, V));
                    float fres2 = fresBase * fresBase;
                    float fres = fres2 * fres2 * fresBase;
                    col += probeCol * _ReflectionStrength * (1.0 - rough)
                         * (0.04 + 0.96 * fres) * ao;
                }

                col = MixFog(col, input.fogFactor);
                return half4(col, 1.0);
            }

            ENDHLSL
        }

        // Shadow casting, replacing original FallBack "Diffuse"
        // caster. Opaque, no alpha test, no displacement (procedural
        // relief is shading-only, so cast shadow matches silhouette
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

        // Camera depth texture on Windows (Quest opaque/depth OFF,
        // so unused there). This shader never reads the depth
        // texture.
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
    FallBack Off
}
