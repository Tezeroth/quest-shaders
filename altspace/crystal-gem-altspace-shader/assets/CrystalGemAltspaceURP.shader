// Crystal & Gem - AltspaceVR / Unity 6000.3.21f1 / URP 17.4.0
// Creator SDK 4.0.46 (13 Dec 2026), standalone Quest assumed, Forward.
// Ported from the VRChat Crystal & Gem shader (Quest Shader #18,
// Unity 2022.3 Built-in RP). Shader menu name in this file:
// Altspace/Crystal Gem.
// Same faceted crystal/gem maths, properties, ranges, defaults and
// presets; URP includes/HLSL syntax. The first 23 property lines
// are identical to the VRChat original; the next two are renamed/
// repurposed (see below), and three opt-in Performance toggles
// (default off, Inspector-only) were added by the 17 Dec 2026
// optimisation pass - 28 properties in total, defaults unchanged. Facets come from geometry (screen-space
// derivative normals) - use chunky faceted shards or cut-gem meshes,
// flat faces, no smooth high-poly mesh. Procedural micro-normal
// (derivative bump mapping of a noise height field) gives frosty/
// snowy surface roughness with no normal-map texture, no UVs, no
// tangents; frost + micro-normal cling to facet edges/rims
// (noise-broken edge mask), weighted toward top/tip and bottom/base
// edges, thinner on facet centres, snowy bits on upward faces,
// pattern randomised per placed object. Interior is faked with
// three parallax noise layers - no real refraction, no textures,
// no GrabPass, no Scene Color, no Scene Depth / depth texture read,
// no opaque texture, no runtime scripts.
//
// NO LIGHT VOLUMES IN ALTSPACE - FALLBACK STATED PLAINLY
// VRC Light Volumes (red.sim.lightvolumes) is a VRChat package. It
// does not exist in AltspaceVR, cannot be installed there, and this
// shader does not include it. The VRChat "Use Light Volumes" toggle
// and "Light Volume Strength" are replaced here by "Use Ambient
// Tint" / "Ambient Tint Strength". Ambient always comes from scene
// SH (SampleSH(N)) - exactly what the VRChat version used with
// Light Volumes OFF (the default), so the default/preset look is
// unchanged. Fallback for room tint: set the crystal renderer's
// Light Probes to Blend Probes and bake Light Probe Groups over
// each room; Unity then feeds the baked probe at the object's
// position into the SH coefficients, so each placed crystal picks
// up its room's baked ambient. What you lose versus Light Volumes:
// tint is per object (probe at the renderer position), not sampled
// per fragment across the crystal, and it only updates when probes
// are rebaked. Ambient Tint Strength (toggle on) multiplies that
// ambient: 1 = unchanged, 0 = no ambient, 2 = double. There is no
// package to install either way; on/off both compile.
//
// TWO PASSES, KEPT FROM THE ORIGINAL
// Pass 1 CrystalDepth: ColorMask 0, ZWrite On, ZTest LEqual - lays
// down the front-most surface depth. Pass 2 CrystalGem: Blend
// SrcAlpha OneMinusSrcAlpha, ZWrite Off, ZTest Equal - shades only
// that front surface, so rear shards / inner back faces can never
// draw over the front, whatever order triangles arrive in. Both
// passes are UniversalForward (two-pass precedent: Hologram port
// #14). Trade-offs, unchanged: a rear shard is NOT visible through
// a front one (parallax interior fakes the depth); other
// transparent objects that must show through the crystal need a
// render queue of 2999 or less so they draw first, and transparents
// behind the crystal at queue 3000+ depth-test against its front
// surface. Two draw calls per renderer - merge clusters into one
// mesh / one material. No ShadowCaster/DepthOnly pass added
// (transparent original had neither; FallBack "Transparent/Diffuse"
// dropped for FallBack Off): crystals cast no shadow - leave Cast
// Shadows Off - and on Windows the depth texture has no crystal
// (SSAO/decals miss it; Quest has neither). No scene fog applied,
// as the original. No Stencil block: does not write passthrough
// stencil bit 128. Safe-level BS/Mobile restriction applies to
// other players' avatars/inventory, not world scene materials.
// Stereo macros are in this .shader file, in both passes (Builder
// VR-shaders check reads it).
//
// LIGHTING, HONESTLY: main directional light only (URP GetMainLight
// replaces Built-in _WorldSpaceLightPos0 / _LightColor0) for facet
// glints + wrapped diffuse, plus SH ambient above and the original
// procedural environment reflection (not a probe). Additional
// point/spot lights do not affect it, it receives no shadows and
// samples no lightmap, matching the original. One directional light
// is enough; use Emission for cave glow instead of point lights.
//
// COST (audited from code 17 Dec 2026, invocation counts only -
// no frame-time gain is claimed; if you have an earlier copy,
// compare in the same scene/coverage/headset, both eyes, with
// matching toggle states before judging any difference):
// no texture samples at all, so this is ALU/hash bound, not
// bandwidth bound. One noise3 = 8 hash31 evaluations, one fbm =
// 16. Default Emerald: frost fbm 16 + surfHeight 32 (fbm 16 +
// ridged noise 8 + grain noise 8) + three interior fbm layers 48
// = ~96 noise-hash evaluations/pixel, plus 1 glint hash when
// Sparkle is on and frost has not killed the glint. Polished
// diamond ~48, heaviest shipped preset ~112, Banding AND Opal
// both on ~128 (each adds one fbm). Other per-pixel work: facet
// normal + edge-line + perturbNormal screen-space derivatives
// and several normalises, rim pow(2.2) under edge cling, body
// pow(1.4), variable-power specular pow (26-240), dispersion
// shared log2/exp2 + hueShift sincos/matrix, opal hueShift when
// on, SampleSH(N) per pixel (N is micro-perturbed, so it cannot
// be hoisted to the vertex stage without changing the look),
// procedural env reflection, wrapped diffuse. Five interpolated
// varyings (world/local pos, two packed colour/seed, light dir).
// Vertex work is trivial (hue shifts, seed hash, pulse sine -
// skipped exactly when Pulse is 0). Two UniversalForward draws
// per renderer (depth pre-pass + ZTest Equal colour, Cull Back,
// stereo instancing macros in both passes, so draws are not
// doubled per eye but fragment coverage is paid in both eyes).
// No ShadowCaster/DepthOnly/motion-vector pass exists, so URP
// shadow/depth renders skip this shader; no additional lights,
// shadow sampling, lightmap or fog is read. The depth pre-pass
// + ZTest Equal + no discard/depth write in the colour pass
// means occluded fragments can be depth-rejected before colour
// shading (hardware early-depth, driver dependent, unmeasured);
// the front surface still shades once per covered pixel per eye
// with alpha blending. Uniform feature gates are coherent (whole
// draw takes one path); the per-pixel frost grain/glint branches
// and the frost-veiled interior branch can diverge across a
// quad. Ambient is SampleSH scene/probe SH replacing removed
// Light Volumes (above); the optional tint multiply is trivial,
// and tint strength exactly 0 now skips SampleSH entirely.
// Exact-zero/reuse optimisations only at defaults (output
// unchanged): frost fbm skipped when Frost is exactly 0 and edge
// cling is off, frost/upward maths skipped at Frost exactly 0,
// interior base coordinate hoisted out of the layer loop,
// vein/cloud vs core terms computed only when Inclusions /
// Emission respectively are above 0, grazing term computed once
// and reused by opal/fresnel/alpha, pulse sine skipped at Pulse
// exactly 0. No half precision added and no precision converted;
// existing half/float split is preserved as shipped.
// OPT-IN PERFORMANCE TOGGLES (all default OFF, Inspector-only,
// quality-changing, for background crystals first; preview does
// not show them): Single Interior Layer - one parallax fbm layer
// instead of three (saves 32 hash evaluations/pixel; interior
// flatter, vein/cloud/core rescaled to roughly match mean/max
// brightness, less depth variation). Simple Frost Height -
// surfHeight is a single fbm instead of fbm+ridged+grain (saves
// 16 hash evaluations/pixel; less crystalline grain detail in
// frost/micro-normal). Fast Sparkle - skips frost-grain and hard
// facet glint chains + glint hash, keeps the main specular pow
// (less sparkle). All three on at Emerald settings: ~48 hash
// evaluations/pixel instead of ~96, by invocation count only.
// Each toggle is a shader_feature_local keyword, so only
// combinations your materials use compile (four local toggles
// including ambient tint = up to 16 combinations before
// instancing variants; keep Strip Unused Variants on). No
// existing property was converted between uniform and keyword,
// so saved materials keep their values. The 4 toggles default
// off and are Inspector-only; ticking one saves the keyword
// choice on that material asset. If frame time still suffers, set Frost / Surface
// Normal Strength to 0 on background crystals first (gates the
// whole frost/surface noise block), merge clusters, reduce
// coverage. Do not line a whole cave with crystal at hero size.
// Verification: NOT compiled in Unity 6000.3.21f1, NOT Altspace
// Builder upload-validated, NOT Quest frame-time tested.
Shader "Altspace/Crystal Gem"
{
    Properties
    {
        [Header(Colour)]
        _Color ("Base Colour", Color) = (0.07, 0.72, 0.42, 1)
        _DeepColor ("Deep Colour", Color) = (0.016, 0.36, 0.21, 1)
        _ColourShift ("Colour Shift", Range(0, 1)) = 0
        [Header(Body)]
        _Clarity ("Clarity", Range(0, 1)) = 0.8
        _Absorption ("Absorption", Range(0, 2)) = 1.0
        _Opacity ("Opacity", Range(0, 1)) = 0.82
        _Banding ("Banding", Range(0, 1)) = 0
        _OpalAmount ("Opal Play-of-Colour", Range(0, 1)) = 0
        [Header(Surface)]
        _Frost ("Frost", Range(0, 1)) = 0.15
        _FrostScale ("Frost Scale", Range(0.5, 8)) = 3
        _SurfaceNormalStrength ("Surface Normal Strength", Range(0, 2)) = 0.55
        _SurfaceNormalScale ("Surface Normal Scale", Range(1, 16)) = 6
        _FrostEdgeCling ("Frost Edge Cling", Range(0, 1)) = 0.45
        _EnvIntensity ("Environment Intensity", Range(0, 2)) = 1
        _FresnelStrength ("Fresnel Strength", Range(0, 2)) = 1
        _FresnelPower ("Fresnel Power", Range(0.5, 6)) = 2.6
        [Header(Interior)]
        _ParallaxDepth ("Parallax Depth", Range(0, 1)) = 0.45
        _InclusionAmount ("Inclusions", Range(0, 1)) = 0.55
        _InclusionScale ("Inclusion Scale", Range(0.3, 6)) = 2.2
        _Sparkle ("Sparkle", Range(0, 2)) = 0.9
        _Dispersion ("Dispersion", Range(0, 1)) = 0.35
        [Header(Glow)]
        _EmissionStrength ("Emission", Range(0, 2)) = 0.18
        _PulseAmount ("Pulse", Range(0, 1)) = 0
        [Header(Ambient tint fallback)]
        [Toggle(_CRYSTAL_AMBIENT_TINT)] _UseAmbientTint ("Use Ambient Tint (scene SH ambient; replaces VRChat Light Volumes)", Float) = 0
        _AmbientTintStrength ("Ambient Tint Strength", Range(0, 2)) = 1
        [Header(Performance opt in cheaper quality changes)]
        [Toggle(_CRYSTAL_PERF_SINGLE_INTERIOR)] _UsePerfSingleInterior ("Performance: Single Interior Layer (cheaper, flatter interior)", Float) = 0
        [Toggle(_CRYSTAL_PERF_SIMPLE_FROST)] _UsePerfSimpleFrost ("Performance: Simple Frost Height (cheaper, less grain detail)", Float) = 0
        [Toggle(_CRYSTAL_PERF_FAST_SPARKLE)] _UsePerfFastSparkle ("Performance: Fast Sparkle (cheaper, no frost grain or hard glint)", Float) = 0
    }

    SubShader
    {
        Tags { "RenderType" = "Transparent" "Queue" = "Transparent" "RenderPipeline" = "UniversalPipeline" }
        LOD 100

        HLSLINCLUDE
            #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Core.hlsl"
            // Lighting.hlsl: GetMainLight() for the directional light,
            // SampleSH() for scene/probe ambient. No screen texture is
            // read: opaque/depth textures are OFF on Quest. No Light
            // Volumes include exists in AltspaceVR (see header).
            #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Lighting.hlsl"

            CBUFFER_START(UnityPerMaterial)
                float4 _Color;
                float4 _DeepColor;
                float _ColourShift;
                float _Clarity;
                float _Absorption;
                float _Opacity;
                float _Banding;
                float _OpalAmount;
                float _Frost;
                float _FrostScale;
                float _SurfaceNormalStrength;
                float _SurfaceNormalScale;
                float _FrostEdgeCling;
                float _EnvIntensity;
                float _FresnelStrength;
                float _FresnelPower;
                float _ParallaxDepth;
                float _InclusionAmount;
                float _InclusionScale;
                float _Sparkle;
                float _Dispersion;
                float _EmissionStrength;
                float _PulseAmount;
                float _UseAmbientTint;
                float _AmbientTintStrength;
                float _UsePerfSingleInterior;
                float _UsePerfSimpleFrost;
                float _UsePerfFastSparkle;
            CBUFFER_END

            struct Attributes
            {
                float4 positionOS : POSITION;
                UNITY_VERTEX_INPUT_INSTANCE_ID
            };

            struct VaryingsDepth
            {
                float4 positionCS : SV_POSITION;
                UNITY_VERTEX_INPUT_INSTANCE_ID
                UNITY_VERTEX_OUTPUT_STEREO
            };

            struct Varyings
            {
                float4 positionCS : SV_POSITION;
                float3 worldPos : TEXCOORD0;
                float3 localPos : TEXCOORD1;
                // Packed per-object constants computed in the vertex stage:
                half4 baseColPulse : TEXCOORD2; // rgb = hue-shifted base colour, w = emission pulse
                half4 deepColSeed : TEXCOORD3;  // rgb = hue-shifted deep colour, w = per-object frost seed
                half3 lightDir : TEXCOORD4;     // normalised main light direction
                UNITY_VERTEX_INPUT_INSTANCE_ID
                UNITY_VERTEX_OUTPUT_STEREO
            };

            half hash31(float3 p)
            {
                p = frac(p * 0.3183099 + float3(0.1, 0.17, 0.13));
                p *= 17.0;
                return frac(p.x * p.y * p.z * (p.x + p.y + p.z));
            }

            half3 hueShift(half3 c, half s)
            {
                if (s < 0.001) return c;
                half a = s * 6.28318;
                half sa, ca;
                sincos(a, sa, ca);
                half3x3 m = half3x3(
                    0.299 + 0.701*ca + 0.168*sa, 0.587 - 0.587*ca + 0.330*sa, 0.114 - 0.114*ca - 0.5*sa,
                    0.299 - 0.299*ca - 0.328*sa, 0.587 + 0.413*ca + 0.035*sa, 0.114 - 0.114*ca + 0.292*sa,
                    0.299 - 0.3*ca + 1.25*sa,     0.587 - 0.588*ca - 1.05*sa,  0.114 + 0.886*ca - 0.203*sa);
                return saturate(mul(m, c));
            }

            Varyings vert(Attributes v)
            {
                Varyings o;
                UNITY_SETUP_INSTANCE_ID(v);
                UNITY_TRANSFER_INSTANCE_ID(v, o);
                UNITY_INITIALIZE_VERTEX_OUTPUT_STEREO(o);
                o.positionCS = TransformObjectToHClip(v.positionOS.xyz);
                o.worldPos = TransformObjectToWorld(v.positionOS.xyz);
                o.localPos = v.positionOS.xyz;
                // Constants for the whole draw - vertex stage, not per pixel.
                // Pulse exactly 0 = pulse factor exactly 1; skip the sine.
                half pulse = 1.0;
                if (_PulseAmount != 0.0)
                    pulse = 1.0 + _PulseAmount * 0.45 * sin(_Time.y * 1.6);
                o.baseColPulse = half4(hueShift(_Color.rgb, _ColourShift), pulse);
                // Seed from the object's world origin so duplicated clusters do not
                // all wear the identical frost pattern.
                float3 objOrigin = TransformObjectToWorld(float3(0, 0, 0));
                o.deepColSeed = half4(hueShift(_DeepColor.rgb, _ColourShift),
                                      hash31(objOrigin * 3.7));
                o.lightDir = half3(normalize(GetMainLight().direction));
                return o;
            }

            half noise3(float3 p)
            {
                float3 i = floor(p);
                float3 f = frac(p);
                f = f * f * (3.0 - 2.0 * f);
                return lerp(
                    lerp(lerp(hash31(i), hash31(i + float3(1,0,0)), f.x),
                         lerp(hash31(i + float3(0,1,0)), hash31(i + float3(1,1,0)), f.x), f.y),
                    lerp(lerp(hash31(i + float3(0,0,1)), hash31(i + float3(1,0,1)), f.x),
                         lerp(hash31(i + float3(0,1,1)), hash31(i + float3(1,1,1)), f.x), f.y), f.z);
            }

            half fbm(float3 p)
            {
                return noise3(p) * 0.65 + noise3(p * 2.13) * 0.35;
            }

            // Procedural micro-normal height: multi-scale noise + ridged crystalline
            // grain. Randomised per placed object by the caller (seed offset).
            half surfHeight(float3 p)
            {
                #if defined(_CRYSTAL_PERF_SIMPLE_FROST)
                    // Opt-in cheaper height: one fbm (16 hash evaluations
                    // instead of 32), less ridged/grain detail.
                    return fbm(p);
                #else
                    half n = fbm(p);
                    half r = 1.0 - abs(noise3(p * 2.71 + 13.1) * 2.0 - 1.0);
                    half g = noise3(p * 5.3 + 27.7);
                    return n * 0.55 + r * r * 0.3 + g * 0.15;
                #endif
            }

            // Derivative bump mapping (Mikkelsen): perturbs the facet normal by the
            // height field's screen-space gradient. No UVs/tangents/texture needed.
            half3 perturbNormal(half3 N, float3 pos, half h, half strength)
            {
                float3 dpx = ddx(pos), dpy = ddy(pos);
                half dhx = ddx(h), dhy = ddy(h);
                float3 r1 = cross(dpy, float3(N)), r2 = cross(float3(N), dpx);
                half det = dot(dpx, r1);
                float3 grad = sign(det) * (dhx * r1 + dhy * r2);
                return half3(normalize(abs(det) * float3(N) - strength * grad));
            }

            half4 frag(Varyings i) : SV_Target
            {
                UNITY_SETUP_INSTANCE_ID(i);
                UNITY_SETUP_STEREO_EYE_INDEX_POST_VERTEX(i);
                half3 V = half3(normalize(GetCameraPositionWS() - i.worldPos));
                // Facet normal from derivatives: one crisp normal per flat face.
                half3 facetN = half3(normalize(cross(ddx(i.worldPos), ddy(i.worldPos))));
                if (dot(facetN, V) < 0) facetN = -facetN;
                half ndvFacet = saturate(dot(facetN, V));
                half3 L = i.lightDir;
                half3 lightCol = half3(GetMainLight().color);
                half3 baseCol = half3(i.baseColPulse.rgb);
                half3 deepCol = half3(i.deepColSeed.rgb);

                // Frost + micro-normal, clinging to edges. Gated on the uniforms:
                // a polished preset (Frost 0, Surface Normal Strength 0) pays no
                // frost/surface noise at all. Edge mask = grazing rim (fresnel) +
                // true facet-edge detection (facet normal discontinuity between
                // neighbouring pixels), broken up by noise so frost patches, thins
                // and gaps irregularly instead of a uniform rim band.
                half frost = 0;
                half height = 0.5;
                half effNormal = 0;
                half3 N = facetN;
                if (_Frost > 0.001 || _SurfaceNormalStrength > 0.001)
                {
                    half seed = i.deepColSeed.w;
                    // Frost exactly 0 with edge cling off: frostN/breakup
                    // feed nothing (frost and upward terms are exactly 0,
                    // distribution stays 1), so skip the frost fbm.
                    half frostN = 0;
                    if (_Frost > 0.0 || _FrostEdgeCling > 0.001)
                        frostN = fbm(i.localPos * _FrostScale + seed * 7.0);
                    height = surfHeight(i.localPos * _SurfaceNormalScale + seed * 19.7);
                    half breakup = smoothstep(0.18, 0.88, frostN * 0.55 + height * 0.65);
                    half distribution = 1.0;
                    half normalDist = 1.0;
                    if (_FrostEdgeCling > 0.001)
                    {
                        half rim = pow(1.0 - ndvFacet, 2.2);
                        half edgeLine = saturate((length(ddx(facetN)) + length(ddy(facetN))) * 1.4);
                        // Top/bottom focus: tip/crown and base-facing edges (slanted
                        // facets, |facetN.y| high) gather more frost; mid-height
                        // vertical side edges (|facetN.y| ~ 0) less. Orientation-based:
                        // no mesh height/origin needed, same on stalagmites,
                        // stalactites and cut gems.
                        half tbWeight = lerp(0.35, 1.35, smoothstep(0.05, 0.75, abs(facetN.y)));
                        half edgeMask = saturate(max(rim * 1.25, edgeLine) * (0.3 + 0.95 * breakup) * tbWeight);
                        distribution = lerp(1.0, lerp(0.22, 2.3, edgeMask), _FrostEdgeCling);
                        normalDist = lerp(1.0, lerp(0.25, 2.0, edgeMask), _FrostEdgeCling);
                    }
                    if (_Frost > 0.0)
                    {
                        frost = saturate(_Frost * (0.55 + 0.9 * frostN) * (0.75 + 0.5 * height) * distribution);
                        // Snowy bits settle on upward facets, noise-broken.
                        half upward = smoothstep(0.3, 0.85, facetN.y);
                        frost = saturate(frost + _Frost * upward * breakup * 0.35 * (1.0 - _FrostEdgeCling * 0.5));
                    }
                    // Micro-normal on the surface, over the parallax interior: tied
                    // to Frost, concentrated by the same edge mask.
                    effNormal = _SurfaceNormalStrength * (0.2 + 0.8 * saturate(_Frost * 1.6)) * normalDist;
                    if (effNormal > 0.001)
                        N = perturbNormal(facetN, i.worldPos, height, effNormal * 0.18);
                }
                half ndv = saturate(dot(N, V));

                // Banding through the body (local Y; rotate the mesh to re-aim
                // bands). Gated: Banding 0 pays no banding noise.
                half3 base = baseCol;
                if (_Banding > 0.001)
                {
                    half band = 0.5 + 0.5 * sin(i.localPos.y * 7.0 + fbm(i.localPos * 1.6) * 4.0);
                    base = lerp(baseCol, deepCol, band * _Banding);
                }

                // Parallax interior: three layers sliding behind the surface.
                // View direction in object space so clusters can be rotated freely.
                // Gated: skipped when nothing would show it (no inclusions and no
                // emission core, or clarity/frost veil it completely).
                half veins = 0, cloud = 0, core = 0;
                half interiorVis = _Clarity * (1.0 - frost * 0.75);
                if (interiorVis > 0.001 && (_InclusionAmount > 0.001 || _EmissionStrength > 0.001))
                {
                    half3 vObj = half3(normalize(TransformWorldToObjectDir(float3(V), false)));
                    half2 par = vObj.xz / max(abs(vObj.y) + 0.35, 0.35);
                    float3 q0 = i.localPos * _InclusionScale; // hoisted, same value each layer
                    #if defined(_CRYSTAL_PERF_SINGLE_INTERIOR)
                        const int layers = 1; // opt-in cheaper: one fbm, flatter interior
                    #else
                        const int layers = 3;
                    #endif
                    [unroll]
                    for (int k = 0; k < layers; k++)
                    {
                        half d = (k + 1) / 3.0;
                        float3 q = q0;
                        q.xz -= par * _ParallaxDepth * d * 0.55;
                        q.y -= vObj.y * _ParallaxDepth * d * 0.2;
                        q += k * 3.7;
                        half n = fbm(q);
                        if (_InclusionAmount > 0.0)
                        {
                            half vein = 1.0 - abs(n * 2.0 - 1.0);
                            half vein2 = vein * vein;
                            veins += vein2 * vein2 * vein2 * (1.0 - d * 0.45); // vein^6
                            cloud += n * (1.0 - d * 0.4);
                        }
                        if (_EmissionStrength > 0.0)
                            core += n * n * n * d; // n^3
                    }
                    #if defined(_CRYSTAL_PERF_SINGLE_INTERIOR)
                        // Rescaled to roughly match the three-layer mean/max.
                        veins = saturate(veins * 1.78);
                        cloud /= 0.867;
                        core /= 0.3;
                    #else
                        veins = saturate(veins * 0.72);
                        cloud /= 2.2;
                        core /= 1.8;
                    #endif
                }

                // Body: absorption deepens colour toward the thick centre
                half thick = pow(ndv, 1.4) * _Absorption;
                half3 col = lerp(base, deepCol, saturate(thick * 0.75));
                col = lerp(col, deepCol * 0.55, cloud * _InclusionAmount * 0.55 * interiorVis);
                col += base * veins * _InclusionAmount * 0.85 * interiorVis;
                col += veins * veins * veins * _InclusionAmount * 0.35 * interiorVis;

                half graze = 1.0 - ndv; // reused by opal, fresnel and alpha
                // Opal play-of-colour (gated on its uniform)
                if (_OpalAmount > 0.001)
                {
                    half patchN = fbm(i.localPos * 2.4);
                    half3 oc = hueShift(half3(0.9, 0.45, 0.2), frac(patchN * 1.7 + ndv * 0.6));
                    col = lerp(col, oc, _OpalAmount * smoothstep(0.35, 0.75, patchN) * (0.35 + 0.65 * graze));
                }

                // Ambient fallback (no Light Volumes in AltspaceVR):
                // scene SH ambient via SampleSH(N) - the same ambient
                // the VRChat version used with Light Volumes OFF, so
                // the default look is unchanged. With the renderer's
                // Light Probes set to Blend Probes, Unity feeds the
                // baked probe at the object's position into the SH
                // coefficients, so each placed crystal picks up its
                // room's baked ambient (per object, not per fragment
                // like Light Volumes). Optional Ambient tint strength
                // multiplies that ambient (1 = unchanged, 0 = none,
                // 2 = double); it does not replace it with a spatial
                // volume sample, because no such system exists here.
                half3 ambient;
                #if defined(_CRYSTAL_AMBIENT_TINT)
                    // Tint strength exactly 0 = ambient exactly 0; skip SampleSH.
                    if (_AmbientTintStrength == 0.0)
                        ambient = half3(0, 0, 0);
                    else
                        ambient = half3(SampleSH(float3(N))) * _AmbientTintStrength;
                #else
                    ambient = half3(SampleSH(float3(N)));
                #endif
                col *= 0.55 + ambient;

                // Fresnel + chromatic dispersion on grazing edges. Dispersion 0
                // skips the rainbow hue-shift trig entirely; with dispersion the
                // three channel pows share one log2/exp2.
                half fr = 0;
                if (_FresnelStrength > 0.001)
                {
                    if (_Dispersion > 0.001)
                    {
                        half lg = log2(max(graze, 0.0001)) * _FresnelPower;
                        half3 frCol = half3(exp2(lg * half3(1.0 - _Dispersion * 0.45, 1.0,
                                                               1.0 + _Dispersion * 0.45)))
                                       * _FresnelStrength;
                        fr = frCol.g;
                        half3 rainbow = hueShift(half3(1.0, 0.25, 0.1), frac(graze * 1.4 + 0.55));
                        col += lerp(frCol * half3(0.85, 0.95, 1.0), rainbow * fr, _Dispersion * 0.65)
                               * (0.35 + 0.65 * _Clarity);
                    }
                    else
                    {
                        fr = pow(graze, _FresnelPower) * _FresnelStrength;
                        col += fr * half3(0.85, 0.95, 1.0) * (0.35 + 0.65 * _Clarity);
                    }
                }

                // Procedural environment reflection (not a probe), gated on its uniform
                if (_EnvIntensity > 0.001)
                {
                    half3 R = reflect(-V, N);
                    half3 env = lerp(half3(0.05, 0.07, 0.09), half3(0.55, 0.68, 0.8),
                                      smoothstep(-0.4, 0.9, R.y));
                    half rl = saturate(dot(R, L));
                    half rl2 = rl * rl, rl4 = rl2 * rl2, rl8 = rl4 * rl4, rl16 = rl8 * rl8;
                    env += half3(1.0, 0.92, 0.8) * (rl16 * rl8) * 0.8; // rl^24
                    col += env * _EnvIntensity * (0.12 + fr * 0.75) * (1.0 - frost * 0.55);
                }

                // Facet glint from the main directional light; frost broadens it.
                // Whole block gated on Sparkle; grain only under frost, hard glint
                // only where frost has not already killed it.
                if (_Sparkle > 0.001)
                {
                    half3 H = normalize(L + V);
                    half ndh = saturate(dot(N, H));
                    half specPow = lerp(240.0, 26.0, saturate(frost + effNormal * 0.22));
                    half spec = pow(ndh, specPow);
                    col += lightCol * spec * _Sparkle * (1.4 - frost * 0.7);
                    #if !defined(_CRYSTAL_PERF_FAST_SPARKLE)
                    if (frost > 0.001)
                    {
                        // Frost grains catching the light individually. ndh^90 by
                        // multiply chain: 64+16+8+2.
                        half g2 = ndh * ndh, g4 = g2 * g2, g8 = g4 * g4;
                        half g16 = g8 * g8, g32 = g16 * g16, g64 = g32 * g32;
                        half grain = g64 * g16 * g8 * g2 * smoothstep(0.62, 0.9, height);
                        col += lightCol * grain * frost * _Sparkle * 0.45;
                    }
                    if (frost < 0.999)
                    {
                        // Hard facet glint. fdh^600 by multiply chain: 512+64+16+8.
                        half fdh = saturate(dot(facetN, H));
                        half f2 = fdh * fdh, f4 = f2 * f2, f8 = f4 * f4, f16 = f8 * f8;
                        half f32 = f16 * f16, f64 = f32 * f32, f128 = f64 * f64;
                        half f256 = f128 * f128, f512 = f256 * f256;
                        half glint = f512 * f64 * f16 * f8
                                   * step(0.55, hash31(floor(float3(facetN) * 14.0)));
                        col += lightCol * glint * _Sparkle * 2.2 * (1.0 - frost);
                    }
                    #endif
                }

                // Wrapped diffuse so shadow facets are not dead black
                half wrap = 0.35 + 0.65 * saturate(dot(N, L) * 0.5 + 0.5);
                col *= lerp(1.0, wrap, 0.55);

                // Frost scattering veil
                col = lerp(col, half3(0.92, 0.96, 1.0) * (0.35 + 0.65 * wrap), frost * 0.55);
                col = lerp(col, base * 1.15, frost * 0.18);

                // Inner glow (pulse sine computed in the vertex stage), gated
                if (_EmissionStrength > 0.001)
                {
                    col += base * _EmissionStrength * i.baseColPulse.w * (0.35 + core * 1.1) * interiorVis;
                    col += base * _EmissionStrength * 0.25;
                }

                half alpha = saturate(_Opacity + frost * 0.25 + graze * 0.18 * _FresnelStrength);
                alpha = lerp(alpha, 1.0, (1.0 - _Clarity) * 0.55);
                return half4(col, alpha);
            }

        ENDHLSL

        // Pass 1: depth only. Lays down the front-most surface depth so
        // the colour pass can shade exactly that surface and nothing
        // behind it.
        Pass
        {
            Name "CrystalDepth"
            Tags { "LightMode" = "UniversalForward" }
            ColorMask 0
            ZWrite On
            ZTest LEqual
            Cull Back

            HLSLPROGRAM
            #pragma vertex vertDepth
            #pragma fragment fragDepth
            #pragma target 3.5
            #pragma multi_compile_instancing

            VaryingsDepth vertDepth(Attributes input)
            {
                VaryingsDepth output;
                UNITY_SETUP_INSTANCE_ID(input);
                UNITY_TRANSFER_INSTANCE_ID(input, output);
                UNITY_INITIALIZE_VERTEX_OUTPUT_STEREO(output);
                output.positionCS = TransformObjectToHClip(input.positionOS.xyz);
                return output;
            }

            half4 fragDepth(VaryingsDepth input) : SV_Target
            {
                UNITY_SETUP_INSTANCE_ID(input);
                UNITY_SETUP_STEREO_EYE_INDEX_POST_VERTEX(input);
                return half4(0, 0, 0, 0);
            }
            ENDHLSL
        }

        // Pass 2: colour, only where depth equals the pre-pass surface.
        Pass
        {
            Name "CrystalGem"
            Tags { "LightMode" = "UniversalForward" }
            Blend SrcAlpha OneMinusSrcAlpha
            ZWrite Off
            ZTest Equal
            Cull Back

            HLSLPROGRAM
            #pragma vertex vert
            #pragma fragment frag
            #pragma target 3.5
            // No fog/lightmap/shadow/additional-light keywords: none are
            // read, matching the original. Instancing stays; the ambient
            // tint and Performance toggles are local features so only
            // used combinations compile. No Light Volumes keyword here.
            #pragma multi_compile_instancing
            #pragma shader_feature_local _CRYSTAL_AMBIENT_TINT
            #pragma shader_feature_local _CRYSTAL_PERF_SINGLE_INTERIOR
            #pragma shader_feature_local _CRYSTAL_PERF_SIMPLE_FROST
            #pragma shader_feature_local _CRYSTAL_PERF_FAST_SPARKLE
            ENDHLSL
        }
    }
    FallBack Off
}
