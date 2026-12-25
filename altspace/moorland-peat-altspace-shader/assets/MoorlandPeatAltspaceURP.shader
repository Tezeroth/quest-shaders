// Moorland Peat - AltspaceVR / Unity 6000.3.21f1 / URP 17.4.0
// Creator SDK 4.0.46 (13 Dec 2026), standalone Quest assumed, Forward.
// Port of Quest/MoorlandPeat (Unity 2022.3 Built-in RP). Same 32
// properties, ranges, defaults and presets; same tileable 2K texture
// set (albedo / normal / ORM) projected triplanar from world space
// onto static environment geometry (no usable UVs/tangents needed,
// normals required), tufty moor grass over dark wet peat, sphagnum
// moss, heather bloom, tuft merge, clump height, close-up detail,
// wetness/puddle glints, slope peat and far-distance fade. Maths and
// constants unchanged; URP includes/HLSL (see README Deviations).
//
// TEXTURES (assign all three - full import steps in README.md)
//   MoorlandPeat_Albedo_2K.jpg  sRGB ON, Default type
//   MoorlandPeat_Normal_2K.jpg  Texture Type = Normal map (sRGB off)
//   MoorlandPeat_ORM_2K.jpg     sRGB OFF, packed: R = ambient
//                               occlusion, G = roughness, B = grass-
//                               tuft mask (metallic is 0 everywhere -
//                               peat is not metal, so blue carries
//                               the tuft mask)
//   All three byte-identical to the VRChat download's set, 2048x2048:
//   Wrap Mode Repeat, Filter Mode Trilinear, Generate Mip Maps ON,
//   Aniso Level 4-8 recommended (grazing-angle ground). Android tab
//   Max Size 2048 compressed, or 1024 on all three for the ~quarter-
//   memory fallback. One tile covers _TileSize metres (default 20,
//   range 15-60). Quest memory estimate from the VRChat version:
//   ~64 MiB uncompressed with mips in the editor; ASTC-compressed on
//   Quest roughly 4-7.5 MB for all three (8x8 to 6x6 block, mips
//   included), roughly 1-1.9 MB at Max Size 1024. No mandated ASTC
//   block size is documented for AltspaceVR; Android textures
//   <=2048 compressed is the documented rule.
//
// PROJECTION / GEOMETRY
//   _Triplanar ON (default): world-anchored, STATIC environment only
//   (ground mesh, banks, peat hags, paths). On a moving object the
//   pattern swims. Use a ground MESH; putting this custom shader in
//   a Unity Terrain component's material slot is unverified (the
//   Terrain system expects its own splat passes) - export terrain
//   to a mesh. _Triplanar OFF = UV mode (cheaper, sticks to surface,
//   needs clean UVs + tangents); set _UvScale so UV units read as
//   metres.
//
// RENDERING / LIGHTING
//   Opaque, Queue Geometry, Cull Back, ZWrite On (original set no
//   Cull/ZWrite, so Unity defaults applied; explicit here). Inside
//   faces of open geometry will not draw. Lit by main directional
//   only (GetMainLight replaces _WorldSpaceLightPos0/_LightColor0)
//   + SH ambient (SampleSH replaces ShadeSH9; scene ambient, or one
//   baked-probe ambient per renderer with Blend Probes - a whole
//   terrain mesh gets one ambient, there is no lightmap/APV sample
//   in this shader). Additional point/spot lights do not affect it.
//   No shadow receiving (original code sampled no shadow map,
//   matching here); casts shadows (ShadowCaster replaces FallBack
//   "Diffuse" caster) and writes depth for the Windows camera depth
//   texture (DepthOnly). No DepthNormals pass: Windows SSAO/decals
//   get no correct normals (Quest has neither). Reflection: baked
//   probe via GlossyEnvironmentReflection (replaces unity_SpecCube0
//   + DecodeHDR); perceptual roughness is the computed rough value
//   directly (original probe LOD was rough * 6). Place/bake a probe
//   over the moor for wet sheen, Type Baked (realtime probes do not
//   update on Quest), Probe Blending/Box Projection on in the URP
//   assets including Android. Scene fog via MixFog, as original.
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
// COST: 3 texture taps per triplanar axis with weight > 0.01, plus
// 2 blurred taps per axis while _TuftMerge > 0.001 (default 0.45),
// 1 detail tap per axis within the 6-18 m detail fade while
// _DetailAmount > 0.001 (default 0.65), and 1 reflection-probe tap
// while _ReflectionStrength is not 0: flat ground near the camera
// pays 7 taps at defaults including probe (6 beyond 18 m);
// diagonal faces pay per extra axis (13/19 near, 11/16 far).
// _TriplanarSharpness up = fewer blended axes = cheaper. Heather /
// colour-variation noise (8 hashes each) runs only when its amount
// > 0.001; wetness/puddles/clump gated at <= 0.001 likewise, slope
// peat / ambient / specular / reflection at exactly 0. Ground
// filling both eyes is the worst case.
// GATED OPTIONS: there are no gated opt-in Performance toggles in
// this shader and none were added. The gates above are uniform
// branches on the existing sliders (values saved on the material,
// no shader keyword, no compiled variant per setting); turning one
// off changes the look. _Triplanar is the only [Toggle] property
// (default on): a float saved on the material, read as a uniform
// branch, no keyword. Optimisation is output-identical reuse /
// exact-zero early-outs only - camera vector, tuft-bridge mask and
// slope blend computed once; far-fade skipped while its mix is
// exactly 0; triplanar normal-strength blend skipped at strength
// >= 1; slope-peat, ambient, specular and reflection blocks
// skipped at exactly 0 (probe skip also saves its cubemap tap);
// fresnel pow(x,5) written as multiplies. No half precision added
// (float maths, half4 output). No frame-time gain is claimed for
// the optimisation, the gated settings or bake-down.
// BAKE-DOWN: this material is already textured (triplanar or UV
// projection of the tileable set). Baking one look into unique
// textures for a plain URP Lit material is a manual/external step;
// no bake script or bake tool is included (see README route).
// Verification: NOT compiled in Unity 6000.3.21f1, NOT Altspace
// Builder upload-validated, NOT Quest frame-time tested, both-eyes
// stereo and in-headset look unverified.
Shader "Altspace/MoorlandPeat"
{
    Properties
    {
        [Header(Texture set 2K tileable)]
        _AlbedoTex ("Albedo (sRGB)", 2D) = "white" {}
        _NormalTex ("Normal (linear, Normal map type)", 2D) = "bump" {}
        _ORMTex ("ORM packed R=AO G=Rough B=Tuft (linear)", 2D) = "gray" {}
        _TileSize ("Tile size (metres per repeat)", Range(15, 60)) = 20
        [Header(Projection)]
        [Toggle] _Triplanar ("Triplanar (static env, no UVs)", Float) = 1
        _TriplanarSharpness ("Triplanar blend sharpness", Range(1, 16)) = 6
        _UvScale ("UV scale (UV mode only, metres)", Range(0.1, 200)) = 40
        [Header(Grass peat moss)]
        _GrassAmount ("Grass tuft amount", Range(0, 1.6)) = 1
        _TuftMerge ("Tuft merge (blend tufts together)", Range(0, 1)) = 0.45
        _ClumpHeight ("Clump height (raised tufts)", Range(0, 1)) = 0.5
        _DetailAmount ("Close-up detail (anti-blur)", Range(0, 1)) = 0.65
        _GrassTint ("Grass tint", Color) = (1, 1, 1, 1)
        _PeatColor ("Bare peat colour", Color) = (0.16, 0.10, 0.06, 1)
        _SlopePeat ("Peat on steep slopes", Range(0, 1)) = 0.7
        _OverallTint ("Overall tint", Color) = (1, 1, 1, 1)
        [Header(Heather bloom)]
        _HeatherAmount ("Heather bloom amount", Range(0, 1)) = 0.25
        _HeatherColor ("Heather colour", Color) = (0.49, 0.29, 0.48, 1)
        _HeatherScale ("Heather patch scale (per metre)", Range(0.02, 2)) = 0.16
        [Header(Colour variation)]
        _ColourVariation ("Large colour variation", Range(0, 1)) = 0.45
        _VariationScale ("Variation patch scale (per metre)", Range(0.01, 1)) = 0.07
        _Seed ("Pattern seed", Range(0, 50)) = 7
        [Header(Wetness)]
        _Wetness ("Wetness", Range(0, 1)) = 0.45
        _WetDarken ("Wet darkening", Range(0, 1)) = 0.55
        _PuddleAmount ("Puddle glints in hollows", Range(0, 1)) = 0.25
        [Header(PBR response)]
        _NormalStrength ("Normal strength", Range(0, 2.5)) = 1
        _RoughnessScale ("Roughness scale", Range(0.2, 1.6)) = 1
        _ReflectionStrength ("Reflection probe strength", Range(0, 2)) = 0.7
        _Specular ("Sun specular", Range(0, 2)) = 0.6
        _SunIntensity ("Sun intensity", Range(0, 2)) = 1
        _AmbientStrength ("Ambient (SH) strength", Range(0, 2)) = 1
        [Header(Distance fade)]
        _FarFadeDistance ("Far fade distance (metres)", Range(10, 400)) = 90
        _FarColor ("Far moor colour", Color) = (0.36, 0.36, 0.22, 1)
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
            // Reflection-probe variants URP needs to select/blend/
            // box-project baked probes (same set as earlier ports).
            #pragma multi_compile_fragment _ _REFLECTION_PROBE_BLENDING
            #pragma multi_compile_fragment _ _REFLECTION_PROBE_BOX_PROJECTION
            #if UNITY_VERSION >= 60000100
            #pragma multi_compile_fragment _ _REFLECTION_PROBE_ATLAS
            #endif
            #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Core.hlsl"
            // Lighting.hlsl: GetMainLight(), SampleSH(), and (via
            // GlobalIllumination.hlsl) GlossyEnvironmentReflection().
            // No shadow-receive/lightmap keywords: neither is read,
            // matching the original.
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
                float _GrassAmount;
                float _TuftMerge;
                float _ClumpHeight;
                float _DetailAmount;
                float4 _GrassTint;
                float4 _PeatColor;
                float _SlopePeat;
                float4 _OverallTint;
                float _HeatherAmount;
                float4 _HeatherColor;
                float _HeatherScale;
                float _ColourVariation;
                float _VariationScale;
                float _Seed;
                float _Wetness;
                float _WetDarken;
                float _PuddleAmount;
                float _NormalStrength;
                float _RoughnessScale;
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
            float fbm2(float2 p)
            {
                return vnoise(p) * 0.65 + vnoise(p * 2.13 + 17.0) * 0.35;
            }

            // URP normal unpack (original BIRP UnpackNormal):
            // UnpackNormalmapRGorAG handles the platform normal-map
            // packing (RG or AG) and reconstructs Z, so import the
            // normal texture as Texture Type = Normal map.
            float3 MoorUnpackNormal(float2 uv)
            {
                return UnpackNormalmapRGorAG(
                    SAMPLE_TEXTURE2D(_NormalTex, sampler_NormalTex, uv));
            }

            // One axis of the texture set: albedo, ORM, tangent normal.
            void sampleAxis(float2 uv, out float3 alb, out float3 orm,
                            out float3 nrm)
            {
                alb = SAMPLE_TEXTURE2D(_AlbedoTex, sampler_AlbedoTex, uv).rgb;
                orm = SAMPLE_TEXTURE2D(_ORMTex, sampler_ORMTex, uv).rgb;
                nrm = MoorUnpackNormal(uv);
            }

            // Blurred albedo + ORM for tuft merging: mip bias widens
            // the footprint so neighbouring tuft colour bleeds across
            // the peat gaps. Repeat wrap keeps it tileable. Only
            // called when _TuftMerge > 0.001 (gated cost).
            void sampleAxisBlurred(float2 uv, float bias,
                                   out float3 albB, out float3 ormB)
            {
                albB = SAMPLE_TEXTURE2D_BIAS(_AlbedoTex, sampler_AlbedoTex,
                                             uv, bias).rgb;
                ormB = SAMPLE_TEXTURE2D_BIAS(_ORMTex, sampler_ORMTex,
                                             uv, bias).rgb;
            }

            half4 frag(Varyings input) : SV_Target
            {
                UNITY_SETUP_INSTANCE_ID(input);
                UNITY_SETUP_STEREO_EYE_INDEX_POST_VERTEX(input);
                float3 wp = input.positionWS;
                float3 wn = normalize(input.normalWS);
                float3 albedo; float3 orm; float3 n;
                float3 albB = 0; float3 ormB = 0;
                float mergeBias = 3.0 + 3.5 * _TuftMerge;
                // Camera vector computed once, reused for distance
                // and view direction below (identical values).
                float3 toCam = GetCameraPositionWS() - wp;
                float camDist = length(toCam);
                float detailFade = 1.0 - smoothstep(6.0, 18.0, camDist);
                bool useDetail = _DetailAmount > 0.001 && detailFade > 0.001;
                float3 detailWorld = wn;
                float2 detailXY = 0;

                if (_Triplanar > 0.5)
                {
                    float3 w = pow(abs(wn), _TriplanarSharpness);
                    w /= (w.x + w.y + w.z);
                    float2 uvX = wp.zy / _TileSize;
                    float2 uvY = wp.xz / _TileSize;
                    float2 uvZ = wp.xy / _TileSize;
                    albedo = 0; orm = 0;
                    float3 nx = float3(0, 0, 1), ny = float3(0, 0, 1),
                           nz = float3(0, 0, 1);
                    float3 a, o, ab, ob; float3 tn;
                    float3 dnx = float3(0, 0, 1), dny = float3(0, 0, 1),
                           dnz = float3(0, 0, 1);
                    if (w.x > 0.01) { sampleAxis(uvX, a, o, tn); albedo += a * w.x; orm += o * w.x; nx = tn;
                        if (_TuftMerge > 0.001) { sampleAxisBlurred(uvX, mergeBias, ab, ob); albB += ab * w.x; ormB += ob * w.x; }
                        if (useDetail) { dnx = MoorUnpackNormal(wp.zy / 2.0); detailXY += dnx.xy * w.x; } }
                    if (w.y > 0.01) { sampleAxis(uvY, a, o, tn); albedo += a * w.y; orm += o * w.y; ny = tn;
                        if (_TuftMerge > 0.001) { sampleAxisBlurred(uvY, mergeBias, ab, ob); albB += ab * w.y; ormB += ob * w.y; }
                        if (useDetail) { dny = MoorUnpackNormal(wp.xz / 2.0); detailXY += dny.xy * w.y; } }
                    if (w.z > 0.01) { sampleAxis(uvZ, a, o, tn); albedo += a * w.z; orm += o * w.z; nz = tn;
                        if (_TuftMerge > 0.001) { sampleAxisBlurred(uvZ, mergeBias, ab, ob); albB += ab * w.z; ormB += ob * w.z; }
                        if (useDetail) { dnz = MoorUnpackNormal(wp.xy / 2.0); detailXY += dnz.xy * w.z; } }
                    // Whiteout-style triplanar normal blend.
                    float3 nX = float3(nx.xy + wn.zy, abs(nx.z) * wn.x);
                    float3 nY = float3(ny.xy + wn.xz, abs(ny.z) * wn.y);
                    float3 nZ = float3(nz.xy + wn.xy, abs(nz.z) * wn.z);
                    n = normalize(nX.zyx * w.x + nY.xzy * w.y + nZ.xyz * w.z);
                    if (useDetail)
                    {
                        float3 dnX = float3(dnx.xy + wn.zy, abs(dnx.z) * wn.x);
                        float3 dnY = float3(dny.xy + wn.xz, abs(dny.z) * wn.y);
                        float3 dnZ = float3(dnz.xy + wn.xy, abs(dnz.z) * wn.z);
                        detailWorld = normalize(dnX.zyx * w.x + dnY.xzy * w.y
                                              + dnZ.xyz * w.z);
                    }
                }
                else
                {
                    float2 uv = input.uv * (_UvScale / _TileSize);
                    float3 tn;
                    sampleAxis(uv, albedo, orm, tn);
                    if (_TuftMerge > 0.001)
                        sampleAxisBlurred(uv, mergeBias, albB, ormB);
                    if (useDetail)
                    {
                        float3 dn = MoorUnpackNormal(input.uv * (_UvScale / 2.0));
                        detailXY = dn.xy;
                        detailWorld = normalize(input.tangentWS * dn.x
                                              + input.bitangentWS * dn.y
                                              + wn * dn.z);
                    }
                    tn.xy *= _NormalStrength;
                    n = normalize(input.tangentWS * tn.x
                                + input.bitangentWS * tn.y + wn * tn.z);
                }
                // At strength >= 1 the blend is exactly n, already
                // normalised, so skip it (identical output).
                if (_Triplanar > 0.5 && _NormalStrength < 1.0)
                    n = normalize(lerp(wn, n, saturate(_NormalStrength)));

                // Tuft merge: blurred tuft colour across the peat gaps,
                // mask expanded into bridges, rim normals softened.
                // Tuft centres stay sharp. Gated: free at 0.
                if (_TuftMerge > 0.001)
                {
                    float tuftSharp = orm.b;
                    float tuftBlur = ormB.b;
                    float mergeEdge = saturate(abs(tuftBlur - tuftSharp) * 3.0);
                    float mw = min(1.0, _TuftMerge * 1.5) * mergeEdge;
                    albedo = lerp(albedo, albB, mw);
                    orm = lerp(orm, ormB, mw * 0.85);
                    float bridgeMask = smoothstep(0.15, 0.6, tuftBlur);
                    float bridge = bridgeMask
                                 * (1.0 - tuftSharp) * _TuftMerge * 0.55;
                    albedo = lerp(albedo, saturate(albB * 1.15), bridge);
                    orm.b = lerp(orm.b, bridgeMask, _TuftMerge * 0.8);
                    n = normalize(lerp(n, wn, mergeEdge * _TuftMerge * 0.45));
                }

                // Clump height: shading-only raised tufts. No taps.
                if (_ClumpHeight > 0.001)
                {
                    float tuftH = orm.b;
                    float clumpTop = smoothstep(0.55, 1.0, tuftH);
                    n = normalize(wn + (n - wn)
                                  * (1.0 + _ClumpHeight * 1.3 * tuftH));
                    orm.r = pow(orm.r, 1.0 + _ClumpHeight * 0.9);
                    albedo *= 1.0 + _ClumpHeight
                              * (clumpTop * 0.16 - (1.0 - tuftH) * 0.18);
                    orm.g = lerp(orm.g, orm.g * 0.85,
                                 _ClumpHeight * clumpTop);
                }

                // Close-up detail: strand normal at fixed 2 m repeat,
                // distance-faded 6-18 m. Gated.
                if (useDetail)
                {
                    float dw = _DetailAmount * detailFade
                             * (0.4 + 0.6 * orm.b);
                    n = normalize(n + (detailWorld - wn) * dw * 0.75);
                    albedo *= 1.0 + detailXY.x * 0.10 * dw;
                }

                float ao = orm.r;
                float rough = saturate(orm.g * _RoughnessScale);
                float tuft = orm.b;

                // Grass amount: thin tufts to bare peat, or close over.
                float grassMask = saturate(tuft * _GrassAmount);
                albedo = lerp(_PeatColor.rgb, albedo * _GrassTint.rgb,
                              saturate(grassMask / max(tuft, 0.001))
                                  * step(0.001, tuft)
                              + step(tuft, 0.001));
                // Steep faces shed grass and show peat. Blend factor
                // computed once; whole block skipped at exactly 0
                // (both lerps are then identity - identical output).
                if (_SlopePeat != 0.0)
                {
                    float slope = 1.0 - saturate(wn.y);
                    float slopeMix = smoothstep(0.25, 0.75, slope)
                                   * _SlopePeat;
                    albedo = lerp(albedo, _PeatColor.rgb * 1.15, slopeMix);
                    rough = lerp(rough, 0.62, slopeMix);
                }

                // Large colour variation patches (gated).
                if (_ColourVariation > 0.001)
                {
                    float v = fbm2(wp.xz * _VariationScale + _Seed);
                    float3 warm = float3(1.12, 1.0, 0.82);
                    float3 cool = float3(0.86, 0.98, 0.88);
                    albedo = lerp(albedo,
                                  albedo * lerp(cool, warm, v),
                                  _ColourVariation);
                }
                // Heather bloom patches on tufts (gated).
                if (_HeatherAmount > 0.001)
                {
                    float h = fbm2(wp.xz * _HeatherScale + _Seed * 1.7);
                    float hm = smoothstep(0.58, 0.78, h) * tuft
                             * _HeatherAmount;
                    albedo = lerp(albedo, _HeatherColor.rgb, hm * 0.8);
                }

                // Wetness: peat darkens/smooths first, grass last.
                if (_Wetness > 0.001)
                {
                    float wet = _Wetness * (1.0 - tuft * 0.65);
                    albedo *= 1.0 - wet * _WetDarken;
                    rough = lerp(rough, 0.32, wet * 0.8);
                }
                // Puddle glints in lowest hollows (AO-driven, gated).
                // Reversed smoothstep rewritten (undefined in GLSL):
                // 1 - smoothstep(0.18, 0.42, ao) == original
                // smoothstep(0.42, 0.18, ao).
                float puddle = 0;
                if (_PuddleAmount > 0.001 && _Wetness > 0.001)
                {
                    puddle = (1.0 - smoothstep(0.18, 0.42, ao))
                           * _PuddleAmount * _Wetness;
                    albedo *= 1.0 - puddle * 0.5;
                    rough = lerp(rough, 0.07, puddle);
                }

                albedo *= _OverallTint.rgb * ao;

                // Far fade: melt tiling into one moor colour.
                float farMix = smoothstep(_FarFadeDistance * 0.45,
                                          _FarFadeDistance, camDist);
                // Skipped while farMix is exactly 0 (near ground):
                // lerps are identity and n is already normalised.
                if (farMix > 0.0)
                {
                    albedo = lerp(albedo, _FarColor.rgb, farMix * 0.85);
                    rough = lerp(rough, 0.95, farMix);
                    n = normalize(lerp(n, wn, farMix));
                }

                // Lighting: main directional + SH ambient + probe.
                // Guarded zero-sun when no main light (ambient/probe
                // remain), as in earlier ports.
                Light mainLight = GetMainLight();
                float sunLen = length(mainLight.direction);
                float3 L = sunLen > 0.0001
                         ? mainLight.direction / sunLen
                         : float3(0, 1, 0);
                float3 V = normalize(toCam);
                float ndl = saturate(dot(n, L));
                float3 sun = sunLen > 0.0001
                           ? mainLight.color * _SunIntensity
                           : float3(0, 0, 0);
                float3 ambient = _AmbientStrength != 0.0
                               ? SampleSH(n) * _AmbientStrength
                               : float3(0, 0, 0);
                float3 col = albedo * (ambient + sun * ndl);

                // Specular skipped at exactly 0 strength or with no
                // sun (term is then exactly 0 - identical output).
                if (_Specular != 0.0 && sunLen > 0.0001)
                {
                    float3 H = normalize(L + V);
                    float specPow = exp2((1.0 - rough) * 10.0 + 1.0);
                    float spec = pow(saturate(dot(n, H)), specPow)
                               * (1.0 - rough);
                    col += sun * spec * _Specular * (0.25 + puddle);
                }

                // Probe skipped at exactly 0 strength (saves the
                // cubemap tap; term is then exactly 0).
                if (_ReflectionStrength != 0.0)
                {
                    float3 R = reflect(-V, n);
                    // Perceptual roughness = rough (original probe
                    // LOD was rough * 6); occlusion applied outside
                    // as original, so pass 1.0 here.
                    float3 probeCol = GlossyEnvironmentReflection(
                        R, wp, saturate(rough), 1.0);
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
        // caster. Opaque, no alpha test, no displacement.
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
