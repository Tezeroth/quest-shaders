// Textured Grass Ground — AltspaceVR only (standalone Quest assumed)
// SideQuest Creator SDK 4.0.46, Unity 6000.3.21f1, URP 17.4.0, Forward.
// Port of Quest/Textured Grass Ground (Unity 2022.3.22f1, Built-in RP,
// VRChat Worlds SDK 3.10.6). Same properties, ranges, presets and
// the same three 1K textures, and the same defaults except
// _NormalStrength, raised from 1 to 1.6 so the normal-map blade
// relief reads more clearly; rewritten as hand-written URP HLSL.
// Downloads are NOT interchangeable with the VRChat Built-in version:
// the Built-in file renders pink in URP, this file does not work in
// Built-in.
//
// Triplanar grass ground: detailed 1K albedo + normal + packed
// Height/Roughness/AO (R=Height, G=Roughness, B=AO — NOT an ORM map;
// metalness is always 0), procedural colour patches (three grass zones
// plus dry and dirt), optional parallax occlusion (POM) on the top
// projection, anti-repeat blend, and moving cloud shadows built into
// this shader (no second cloud-shadow object or pass to add).
//
// Cloud shadows are intended to match the Altspace Grass & Foliage
// Wind blade shader: match _CloudScale, _CloudSpeed, _CloudCoverage
// and _CloudDarkness, set _CloudDirection to the blade shader's wind
// direction, and keep _CloudSoftness at 0.18. The blade shader file
// was not re-audited alongside this one, so the direction/sign
// convention is unverified - check alignment in the headset and
// flip the direction by 180 degrees if the shadows drift opposite
// ways. Each player's own clock drives the drift.
//
// STEREO: this is a hand-written URP shader, so the stereo /
// single-pass instancing macros are written out in every pass:
// multi_compile_instancing, UNITY_VERTEX_INPUT_INSTANCE_ID,
// UNITY_VERTEX_OUTPUT_STEREO, UNITY_SETUP_INSTANCE_ID,
// UNITY_INITIALIZE_VERTEX_OUTPUT_STEREO and
// UNITY_SETUP_STEREO_EYE_INDEX_POST_VERTEX. Without them a shader can
// render in one eye only, and flat-screen Play mode may not reveal
// it — check both eyes in the headset.
//
// No Scene Color, no Scene Depth / depth texture read, no opaque
// texture, no refraction, no GrabPass, no stencil block (does not
// write passthrough stencil bit 128), no tessellation, no alpha test,
// no transparency. Opaque, Cull Back, ZWrite On: one UniversalForward
// pass plus ShadowCaster and DepthOnly. Quest opaque/depth screen
// textures are OFF; this shader never reads them.
//
// LIGHTING: main directional light with realtime shadows
// (GetMainLight with shadow coordinate) + additional lights loop
// (Quest max 4) + SH ambient (SampleSH) + faint reflection-probe
// term (GlossyEnvironmentReflection, heavily blurred on matte grass).
// The surface is evaluated ONCE and reused for every light — the
// VRChat Built-in original re-evaluated the whole surface per
// ForwardAdd light, so lamp-lit ground is cheaper here. No lightmap
// or APV sample: match baked worlds via scene ambient/environment,
// Overall tint and the zone colours. (Deliberate difference from the
// VRChat version, whose Standard surface shader took lightmaps.)
//
// UNITY 6 / URP PERFORMANCE KEPT IN, within SDK constraints: SRP
// Batcher CBUFFER (every non-texture property, in Properties order,
// identical in all three passes; textures are TEXTURE2D/SAMPLER with
// no _ST, so Inspector tiling/offset is ignored — Tile size is the
// tiling control), GPU instancing, target 3.5, one surface evaluation
// for all lights, keyword-gated expensive features (below). Surface
// maths stays full float precision — no half precision anywhere;
// world-space patch/cloud hashing needs the precision.
//
// Expensive features are behind shader keywords, so turning a toggle
// off removes the code from the compiled variant instead of just
// multiplying by zero:
//   _POM_ON            parallax occlusion stepping (top projection)
//   _ANTI_REPEAT_ON    second rotated albedo sample on top
//   _CLOUD_SHADOW_ON   procedural cloud-shadow noise
//
// PERFORMANCE PASS (Altspace only; no frame-time gain claimed, Quest
// frame time unverified): exact-zero uniform gates skip patch noise
// at _PatchColorStrength 0, dry noise below _DryAmount 0.001, dirt
// noise below _DirtAmount 0.001, anti-repeat at _AntiRepeat 0 and
// cloud noise at _CloudDarkness 0; a back-facing light and a fully
// rough (roughness exactly 1) probe term early-out. Those are
// output-identical and save nothing at the defaults. The one
// quality-changing option is opt-in and OFF by default:
//   _PERF_SKIP_AXES    skip triplanar axes whose normalised weight
//                      is below 0.001 and renormalise the rest. On flat
//                      ground that drops the two side projections
//                      (6 of the 9 triplanar taps; anti-repeat is
//                      also skipped when the top axis is dropped).
//                      Look change: slope blend boundaries and the
//                      normal blend shift very slightly where an
//                      axis crosses the threshold. Because the
//                      branch is per-pixel, the kept axes are
//                      sampled with SAMPLE_TEXTURE2D_GRAD using
//                      gradients computed before the branch, so mip
//                      selection stays correct in URP — implicit
//                      derivatives inside divergent flow would be
//                      undefined. Existing toggles were NOT
//                      keyword-converted or renamed, so saved
//                      materials keep working; _PerfSkipAxes is a
//                      new property appended after the original 36
//                      (37 properties in total). It is a keyword
//                      toggle stored on the material: a material
//                      saved before this property existed loads
//                      with it off. The exact-zero gates above are
//                      uniform branches, not keywords - their code
//                      stays compiled and is only skipped at those
//                      exact values.
//
// Unity compile, Altspace Builder upload and Quest frame time are
// unverified; test in Unity 6000.3.21f1, through the Creator SDK
// Builder, and on a standalone Quest before relying on it.

Shader "Altspace/Textured Grass Ground"
{
    Properties
    {
        [Header(Textures)]
        _AlbedoTex ("Albedo (1K, sRGB ON, Repeat)", 2D) = "white" {}
        _NormalTex ("Normal (1K, Texture Type Normal map, sRGB OFF)", 2D) = "bump" {}
        _PackedTex ("Packed Height/Rough/AO (1K, sRGB OFF, Repeat) R=Height G=Roughness B=AO", 2D) = "white" {}

        [Header(Tiling and triplanar)]
        _TileSize ("Tile size (metres covered by one texture tile)", Range(0.5, 12)) = 3
        _TriplanarSharpness ("Triplanar blend sharpness (higher = harder switch on slopes)", Range(1, 16)) = 6

        [Header(Grass colour patches)]
        _Tint ("Overall tint (multiplies everything)", Color) = (1, 1, 1, 1)
        _GrassColorA ("Grass colour A - main zone", Color) = (0.205, 0.381, 0.102, 1)
        _GrassColorB ("Grass colour B - light zone", Color) = (0.332, 0.509, 0.133, 1)
        _GrassColorC ("Grass colour C - deep zone", Color) = (0.084, 0.212, 0.063, 1)
        _PatchColorStrength ("Patch colour strength (0 = texture colour only, 1 = zone colours only)", Range(0, 1)) = 0.65
        _PatchScale ("Patch scale (patch features per metre, lower = bigger patches)", Range(0.01, 1)) = 0.08
        _PatchContrast ("Patch contrast (how strongly zones separate)", Range(0, 1)) = 0.55
        _PatchBlend ("Patch blend softness (edge width between zones)", Range(0.01, 0.5)) = 0.18

        [Header(Dry and dirt patches)]
        _DryColor ("Dry grass colour", Color) = (0.451, 0.352, 0.112, 1)
        _DryAmount ("Dry patch amount", Range(0, 1)) = 0.25
        _DryScale ("Dry patch scale (features per metre)", Range(0.01, 1)) = 0.15
        _DirtColor ("Dirt colour (soil showing through)", Color) = (0.156, 0.093, 0.040, 1)
        _DirtAmount ("Dirt amount", Range(0, 1)) = 0.30
        _DirtScale ("Dirt patch scale (features per metre)", Range(0.01, 1)) = 0.06
        _DirtHeightBias ("Dirt in low spots (dirt favours low height areas)", Range(0, 1)) = 0.5

        [Header(Surface detail)]
        _NormalStrength ("Normal strength (surface bumpiness - higher = more prevalent relief)", Range(0, 2)) = 1.6
        [Toggle(_POM_ON)] _UsePOM ("Parallax occlusion POM (top face only, costs per step)", Float) = 1
        _POMDepth ("POM depth (metres of apparent relief)", Range(0, 0.08)) = 0.03
        _POMSteps ("POM steps (more = smoother relief, more cost)", Range(4, 24)) = 12
        _RoughnessScale ("Roughness scale (higher = more matte)", Range(0.5, 1.5)) = 1
        _AOStrength ("Ambient occlusion strength (darkening in the detail)", Range(0, 1)) = 0.7
        [Toggle(_ANTI_REPEAT_ON)] _UseAntiRepeat ("Anti repeat blend (second rotated sample, hides tiling)", Float) = 1
        _AntiRepeat ("Anti repeat amount", Range(0, 1)) = 0.6
        _DetailFadeDistance ("Detail fade distance in metres (normal and POM fade out, anti shimmer)", Range(5, 80)) = 35

        [Header(Cloud shadows built into this shader)]
        [Toggle(_CLOUD_SHADOW_ON)] _UseCloudShadow ("Cloud shadows on", Float) = 1
        _CloudScale ("Cloud scale (features per metre, match blade grass)", Range(0.005, 0.5)) = 0.035
        _CloudSpeed ("Cloud drift speed (m/s, match blade grass)", Range(0, 10)) = 1.6
        _CloudDarkness ("Cloud shadow darkness (match blade grass)", Range(0, 0.9)) = 0.45
        _CloudCoverage ("Cloud coverage (match blade grass)", Range(0, 1)) = 0.5
        _CloudDirection ("Cloud drift direction degrees (0 = +X, 90 = +Z, match blade wind)", Range(0, 360)) = 35
        _CloudSoftness ("Cloud edge softness (0.18 matches blade grass exactly)", Range(0.02, 0.5)) = 0.18

        [Header(Performance opt in)]
        [Toggle(_PERF_SKIP_AXES)] _PerfSkipAxes ("Performance skip near zero triplanar axes (opt in, slight slope blend change)", Float) = 0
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
            #pragma multi_compile _ _MAIN_LIGHT_SHADOWS _MAIN_LIGHT_SHADOWS_CASCADE
            #pragma multi_compile _ _ADDITIONAL_LIGHTS
            #pragma multi_compile_fragment _ _REFLECTION_PROBE_BLENDING
            #pragma multi_compile_fragment _ _REFLECTION_PROBE_BOX_PROJECTION
            #if UNITY_VERSION >= 60000100
            #pragma multi_compile_fragment _ _REFLECTION_PROBE_ATLAS
            #endif
            #pragma shader_feature_local _POM_ON
            #pragma shader_feature_local _ANTI_REPEAT_ON
            #pragma shader_feature_local _CLOUD_SHADOW_ON
            #pragma shader_feature_local _PERF_SKIP_AXES
            #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Core.hlsl"
            #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Lighting.hlsl"

            TEXTURE2D(_AlbedoTex); SAMPLER(sampler_AlbedoTex);
            TEXTURE2D(_NormalTex); SAMPLER(sampler_NormalTex);
            TEXTURE2D(_PackedTex); SAMPLER(sampler_PackedTex);

            // SRP Batcher: every non-texture property, in Properties
            // order, identical in all three passes. Texture _ST is
            // deliberately absent: Inspector tiling/offset is ignored,
            // Tile size is the tiling control (as in the original).
            CBUFFER_START(UnityPerMaterial)
                float _TileSize;
                float _TriplanarSharpness;
                float4 _Tint;
                float4 _GrassColorA;
                float4 _GrassColorB;
                float4 _GrassColorC;
                float _PatchColorStrength;
                float _PatchScale;
                float _PatchContrast;
                float _PatchBlend;
                float4 _DryColor;
                float _DryAmount;
                float _DryScale;
                float4 _DirtColor;
                float _DirtAmount;
                float _DirtScale;
                float _DirtHeightBias;
                float _NormalStrength;
                float _UsePOM;
                float _POMDepth;
                float _POMSteps;
                float _RoughnessScale;
                float _AOStrength;
                float _UseAntiRepeat;
                float _AntiRepeat;
                float _DetailFadeDistance;
                float _UseCloudShadow;
                float _CloudScale;
                float _CloudSpeed;
                float _CloudDarkness;
                float _CloudCoverage;
                float _CloudDirection;
                float _CloudSoftness;
                float _PerfSkipAxes;
            CBUFFER_END

            struct Attributes
            {
                float4 positionOS : POSITION;
                float3 normalOS : NORMAL;
                UNITY_VERTEX_INPUT_INSTANCE_ID
            };

            struct Varyings
            {
                float4 positionCS : SV_POSITION;
                float3 positionWS : TEXCOORD0;
                float3 normalWS : TEXCOORD1;
                float fogFactor : TEXCOORD2;
                float4 shadowCoord : TEXCOORD3;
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
                output.fogFactor = ComputeFogFactor(output.positionCS.z);
                output.shadowCoord = TransformWorldToShadowCoord(output.positionWS);
                return output;
            }

            // Same hash and value noise as Altspace Grass & Foliage
            // Wind, so the cloud shadows match the blade grass when
            // settings match. (Identical to the VRChat original.)
            float hash21(float2 p)
            {
                p = frac(p * float2(123.34, 456.21));
                p += dot(p, p + 45.32);
                return frac(p.x * p.y);
            }

            float vnoise(float2 p)
            {
                float2 i = floor(p);
                float2 f = frac(p);
                float2 u = f * f * (3.0 - 2.0 * f);
                float a = hash21(i);
                float b = hash21(i + float2(1.0, 0.0));
                float c = hash21(i + float2(0.0, 1.0));
                float d = hash21(i + float2(1.0, 1.0));
                return lerp(lerp(a, b, u.x), lerp(c, d, u.x), u.y);
            }

            float fbm2(float2 p)
            {
                return vnoise(p) * 0.65 + vnoise(p * 2.13 + 17.7) * 0.35;
            }

            float fbm3(float2 p)
            {
                return vnoise(p) * 0.55 + vnoise(p * 2.17 + 31.4) * 0.30
                     + vnoise(p * 4.31 + 57.9) * 0.15;
            }

            // URP normal unpack (the Built-in original used
            // UnpackNormal): UnpackNormalmapRGorAG handles the
            // platform normal-map channel layout.
            float3 unpackNormalAt(float2 uv)
            {
                return UnpackNormalmapRGorAG(
                    SAMPLE_TEXTURE2D(_NormalTex, sampler_NormalTex, uv));
            }

            // Matte GGX specular, same terms as the other Altspace
            // ports: grass and soil are rough, so this is a soft
            // sheen at grazing angles, never a sharp shine.
            float3 specGGX(float3 n, float3 l, float3 v, float rough)
            {
                float3 h = normalize(l + v);
                float ndl = saturate(dot(n, l));
                float ndv = saturate(dot(n, v));
                float ndh = saturate(dot(n, h));
                float vdh = saturate(dot(v, h));
                float a = max(rough * rough, 0.02);
                float a2 = a * a;
                float denom = ndh * ndh * (a2 - 1.0) + 1.0;
                float D = a2 / max(3.14159265 * denom * denom, 0.0001);
                float k = a * 0.5;
                float G = (ndl / (ndl * (1.0 - k) + k))
                        * (ndv / (ndv * (1.0 - k) + k));
                float F = 0.04 + 0.96 * pow(1.0 - vdh, 5.0);
                return ((D * G * F / max(4.0 * ndl * ndv, 0.001)) * ndl).xxx;
            }

            float3 shadeLight(float3 albedo, float rough, float3 n,
                              float3 viewDir, Light light)
            {
                // Exact early-out: at ndl 0 the diffuse term and the
                // GGX term (which multiplies by ndl) are both 0.
                float ndl = saturate(dot(n, light.direction));
                if (ndl <= 0.0)
                    return float3(0.0, 0.0, 0.0);
                float3 atten = light.color
                             * light.distanceAttenuation
                             * light.shadowAttenuation;
                float3 col = albedo * atten * ndl;
                col += atten * specGGX(n, light.direction, viewDir, rough);
                return col;
            }

            float4 frag(Varyings input) : SV_Target
            {
                UNITY_SETUP_INSTANCE_ID(input);
                UNITY_SETUP_STEREO_EYE_INDEX_POST_VERTEX(input);

                float3 wPos = input.positionWS;
                float3 wNormal = normalize(input.normalWS);
                float3 camVec = GetCameraPositionWS() - wPos;
                float camDist = length(camVec);
                float3 viewDir = camVec / max(camDist, 0.0001);

                // Detail (normal + POM) fades with distance:
                // anti-shimmer. Same curve as the original.
                float detailFade = saturate(1.0 - camDist / _DetailFadeDistance);
                detailFade = detailFade * detailFade * (3.0 - 2.0 * detailFade);

                float invTile = 1.0 / max(_TileSize, 0.01);
                float2 uvTop = wPos.xz * invTile;
                float2 uvSideX = wPos.zy * invTile;
                float2 uvSideZ = wPos.xy * invTile;

                // Parallax occlusion on the top projection only.
                // Gated by keyword: toggle off and this code is not
                // compiled at all.
                #if defined(_POM_ON)
                {
                    float pomFade = detailFade * saturate(abs(wNormal.y));
                    if (pomFade > 0.001 && _POMDepth > 0.0001)
                    {
                        float2 viewXZ = viewDir.xz / max(abs(viewDir.y), 0.15);
                        float2 maxOffset = viewXZ * (_POMDepth * invTile) * pomFade;
                        int steps = (int)clamp(_POMSteps, 4.0, 24.0);
                        float layerDepth = 1.0 / (float)steps;
                        float2 deltaUV = maxOffset / (float)steps;
                        float2 curUV = uvTop;
                        float curLayer = 0.0;
                        float curHeight = 1.0 - SAMPLE_TEXTURE2D_LOD(
                            _PackedTex, sampler_PackedTex, curUV, 0).r;
                        [loop]
                        for (int i = 0; i < 24; i++)
                        {
                            if (i >= steps || curLayer >= curHeight) break;
                            curUV -= deltaUV;
                            curLayer += layerDepth;
                            curHeight = 1.0 - SAMPLE_TEXTURE2D_LOD(
                                _PackedTex, sampler_PackedTex, curUV, 0).r;
                        }
                        uvTop = curUV;
                    }
                }
                #endif

                // Triplanar weights from the world normal.
                float3 weights = pow(abs(wNormal), _TriplanarSharpness);
                weights /= max(weights.x + weights.y + weights.z, 0.0001);

                float3 albedoX = float3(0.0, 0.0, 0.0);
                float3 albedoY = float3(0.0, 0.0, 0.0);
                float3 albedoZ = float3(0.0, 0.0, 0.0);
                float3 packedX = float3(0.0, 0.0, 0.0);
                float3 packedY = float3(0.0, 0.0, 0.0);
                float3 packedZ = float3(0.0, 0.0, 0.0);
                float3 nX = float3(0.0, 0.0, 0.0);
                float3 nY = float3(0.0, 0.0, 0.0);
                float3 nZ = float3(0.0, 0.0, 0.0);

                #if defined(_PERF_SKIP_AXES)
                {
                    // Opt-in, default off. Gradients are taken here,
                    // in uniform flow before any per-pixel branch,
                    // and the kept axes use explicit-gradient
                    // sampling, so mip selection is the same as the
                    // implicit-derivative path. Axes at weight
                    // below 0.001 are dropped and the rest renormalised
                    // (the largest weight is always >= 1/3, so at
                    // least one axis is always kept).
                    float2 gradSideXx = ddx(uvSideX);
                    float2 gradSideXy = ddy(uvSideX);
                    float2 gradTopX = ddx(uvTop);
                    float2 gradTopY = ddy(uvTop);
                    float2 gradSideZx = ddx(uvSideZ);
                    float2 gradSideZy = ddy(uvSideZ);
                    #if defined(_ANTI_REPEAT_ON)
                    float2 rotUV = float2(uvTop.x * 0.80 - uvTop.y * 0.60,
                                          uvTop.x * 0.60 + uvTop.y * 0.80) * 0.37 + 0.413;
                    float2 gradRotX = ddx(rotUV);
                    float2 gradRotY = ddy(rotUV);
                    #endif
                    weights *= step(0.001, weights);
                    weights /= max(weights.x + weights.y + weights.z, 0.0001);
                    if (weights.x > 0.0)
                    {
                        albedoX = SAMPLE_TEXTURE2D_GRAD(_AlbedoTex, sampler_AlbedoTex, uvSideX, gradSideXx, gradSideXy).rgb;
                        packedX = SAMPLE_TEXTURE2D_GRAD(_PackedTex, sampler_PackedTex, uvSideX, gradSideXx, gradSideXy).rgb;
                        nX = UnpackNormalmapRGorAG(SAMPLE_TEXTURE2D_GRAD(_NormalTex, sampler_NormalTex, uvSideX, gradSideXx, gradSideXy));
                    }
                    if (weights.y > 0.0)
                    {
                        albedoY = SAMPLE_TEXTURE2D_GRAD(_AlbedoTex, sampler_AlbedoTex, uvTop, gradTopX, gradTopY).rgb;
                        packedY = SAMPLE_TEXTURE2D_GRAD(_PackedTex, sampler_PackedTex, uvTop, gradTopX, gradTopY).rgb;
                        nY = UnpackNormalmapRGorAG(SAMPLE_TEXTURE2D_GRAD(_NormalTex, sampler_NormalTex, uvTop, gradTopX, gradTopY));
                        #if defined(_ANTI_REPEAT_ON)
                        if (_AntiRepeat > 0.0)
                        {
                            float3 albedoY2 = SAMPLE_TEXTURE2D_GRAD(_AlbedoTex, sampler_AlbedoTex, rotUV, gradRotX, gradRotY).rgb;
                            float blendNoise = fbm2(wPos.xz * 0.045 + 91.2);
                            float blendAmt = smoothstep(0.35, 0.65, blendNoise) * _AntiRepeat;
                            albedoY = lerp(albedoY, albedoY2, blendAmt);
                        }
                        #endif
                    }
                    if (weights.z > 0.0)
                    {
                        albedoZ = SAMPLE_TEXTURE2D_GRAD(_AlbedoTex, sampler_AlbedoTex, uvSideZ, gradSideZx, gradSideZy).rgb;
                        packedZ = SAMPLE_TEXTURE2D_GRAD(_PackedTex, sampler_PackedTex, uvSideZ, gradSideZx, gradSideZy).rgb;
                        nZ = UnpackNormalmapRGorAG(SAMPLE_TEXTURE2D_GRAD(_NormalTex, sampler_NormalTex, uvSideZ, gradSideZx, gradSideZy));
                    }
                }
                #else
                {
                    albedoX = SAMPLE_TEXTURE2D(_AlbedoTex, sampler_AlbedoTex, uvSideX).rgb;
                    albedoY = SAMPLE_TEXTURE2D(_AlbedoTex, sampler_AlbedoTex, uvTop).rgb;
                    albedoZ = SAMPLE_TEXTURE2D(_AlbedoTex, sampler_AlbedoTex, uvSideZ).rgb;

                    #if defined(_ANTI_REPEAT_ON)
                    // Exact-zero gate: at _AntiRepeat 0 the blend
                    // amount is 0 and albedoY is unchanged. The
                    // branch condition is a material uniform, so
                    // control flow is uniform and the implicit
                    // derivatives of the sample stay valid.
                    if (_AntiRepeat > 0.0)
                    {
                        // Second top sample, rotated and at a
                        // different scale, blended by a large soft
                        // noise so the tile repeat stops reading as
                        // a grid.
                        float2 rotUV = float2(uvTop.x * 0.80 - uvTop.y * 0.60,
                                              uvTop.x * 0.60 + uvTop.y * 0.80) * 0.37 + 0.413;
                        float3 albedoY2 = SAMPLE_TEXTURE2D(_AlbedoTex, sampler_AlbedoTex, rotUV).rgb;
                        float blendNoise = fbm2(wPos.xz * 0.045 + 91.2);
                        float blendAmt = smoothstep(0.35, 0.65, blendNoise) * _AntiRepeat;
                        albedoY = lerp(albedoY, albedoY2, blendAmt);
                    }
                    #endif

                    packedX = SAMPLE_TEXTURE2D(_PackedTex, sampler_PackedTex, uvSideX).rgb;
                    packedY = SAMPLE_TEXTURE2D(_PackedTex, sampler_PackedTex, uvTop).rgb;
                    packedZ = SAMPLE_TEXTURE2D(_PackedTex, sampler_PackedTex, uvSideZ).rgb;
                    nX = unpackNormalAt(uvSideX);
                    nY = unpackNormalAt(uvTop);
                    nZ = unpackNormalAt(uvSideZ);
                }
                #endif

                float3 albedo = albedoX * weights.x + albedoY * weights.y + albedoZ * weights.z;
                float3 packed = packedX * weights.x + packedY * weights.y + packedZ * weights.z;
                float height = packed.r;
                float roughness = saturate(packed.g * _RoughnessScale);
                float ao = lerp(1.0, packed.b, _AOStrength);

                // Triplanar normal (whiteout blend), faded with
                // distance. Same blend as the original. (nX/nY/nZ
                // were sampled with the albedo/packed axes above; a
                // skipped axis stays zero and its weight is zero.)
                float nScale = _NormalStrength * detailFade;
                nX.xy *= nScale; nY.xy *= nScale; nZ.xy *= nScale;
                nX = float3(nX.xy + wNormal.zy, abs(nX.z) * wNormal.x);
                nY = float3(nY.xy + wNormal.xz, abs(nY.z) * wNormal.y);
                nZ = float3(nZ.xy + wNormal.xy, abs(nZ.z) * wNormal.z);
                float3 worldN = normalize(nX.zyx * weights.x + nY.xzy * weights.y + nZ.xyz * weights.z);

                // ---- Procedural colour patches (world XZ, so they
                // stay put on slopes and do not swim with the tile).
                // Identical maths to the VRChat original. ----
                // Keep the texture's fine detail, take hue from zones.
                float detail = dot(albedo, float3(0.299, 0.587, 0.114)) / 0.22;
                float3 col = albedo;
                // Exact-zero gate: at strength 0 the lerp returns
                // albedo unchanged, so both fbm3 fields are skipped.
                if (_PatchColorStrength > 0.0)
                {
                    float patchN1 = fbm3(wPos.xz * _PatchScale);
                    float patchN2 = fbm3(wPos.xz * _PatchScale * 0.61 + 47.3);
                    float contrast = lerp(0.5, 2.2, _PatchContrast);
                    float zoneAB = smoothstep(0.5 - _PatchBlend, 0.5 + _PatchBlend,
                                              (patchN1 - 0.5) * contrast + 0.5);
                    float zoneC = smoothstep(0.58 - _PatchBlend, 0.58 + _PatchBlend,
                                             (patchN2 - 0.5) * contrast + 0.5);
                    float3 zoneColor = lerp(_GrassColorA.rgb, _GrassColorB.rgb, zoneAB);
                    zoneColor = lerp(zoneColor, _GrassColorC.rgb, zoneC * 0.85);
                    col = lerp(albedo, zoneColor * detail, _PatchColorStrength);
                }

                // Dry patches: separate noise, straw colour, rougher.
                // Exact-zero gate: below _DryAmount 0.001 the
                // step() factor makes dryMask exactly 0.
                if (_DryAmount >= 0.001)
                {
                    float dryN = fbm3(wPos.xz * _DryScale + 113.7);
                    float dryMask = smoothstep(1.0 - _DryAmount - _PatchBlend,
                                               1.0 - _DryAmount + _PatchBlend, dryN)
                                  * step(0.001, _DryAmount);
                    float3 dryCol = _DryColor.rgb * (0.55 + detail * 0.65);
                    col = lerp(col, dryCol, dryMask * 0.85);
                    roughness = lerp(roughness, 1.0, dryMask * 0.5);
                }

                // Dirt showing through: its own noise, favouring low
                // spots in the height map, flatter normal where bare.
                // Exact-zero gate: below _DirtAmount 0.001 the
                // step() factor makes dirtMask exactly 0, so the
                // colour, normal and roughness lerps are no-ops.
                if (_DirtAmount >= 0.001)
                {
                    float dirtN = fbm3(wPos.xz * _DirtScale + 211.9);
                    float dirtField = dirtN + (0.5 - height) * _DirtHeightBias * 0.35;
                    float dirtMask = smoothstep(1.0 - _DirtAmount - _PatchBlend,
                                                1.0 - _DirtAmount + _PatchBlend, dirtField)
                                   * step(0.001, _DirtAmount);
                    float3 dirtCol = _DirtColor.rgb * (0.45 + height * 0.9)
                                   * (0.85 + 0.3 * fbm2(wPos.xz * 2.7));
                    col = lerp(col, dirtCol, dirtMask);
                    worldN = normalize(lerp(worldN, wNormal, dirtMask * 0.55));
                    roughness = lerp(roughness, 0.96, dirtMask * 0.6);
                }

                col *= _Tint.rgb * ao;

                // ---- Cloud shadows, built into this shader. Same
                // formula as Altspace Grass & Foliage Wind: match the
                // settings and the direction to the blade wind and
                // they drift together. Multiplies the albedo before
                // lighting, as in the original, so sun, lamps and
                // ambient all dim under a cloud. ----
                #if defined(_CLOUD_SHADOW_ON)
                // Exact-zero gate: at darkness 0 the multiply is 1.
                if (_CloudDarkness > 0.0)
                {
                    float ang = radians(_CloudDirection);
                    float2 cloudDir = float2(cos(ang), sin(ang));
                    float2 p = wPos.xz * _CloudScale
                             - cloudDir * (_Time.y * _CloudSpeed * _CloudScale);
                    float n = fbm2(p);
                    float threshold = 1.0 - _CloudCoverage;
                    float cover = smoothstep(threshold - _CloudSoftness,
                                             threshold + _CloudSoftness, n);
                    col *= 1.0 - cover * _CloudDarkness;
                }
                #endif

                // ---- Lighting: surface evaluated once, reused for
                // every light. SH ambient (no lightmap/APV sample),
                // main light with realtime shadows, additional
                // lights, faint blurred probe term. ----
                float3 lit = col * SampleSH(worldN);
                Light mainLight = GetMainLight(input.shadowCoord);
                if (length(mainLight.direction) > 0.0001)
                    lit += shadeLight(col, roughness, worldN, viewDir, mainLight);
                #if defined(_ADDITIONAL_LIGHTS)
                uint pixelLightCount = GetAdditionalLightsCount();
                for (uint lightIndex = 0; lightIndex < pixelLightCount; lightIndex++)
                {
                    Light additionalLight = GetAdditionalLight(
                        lightIndex, wPos, float4(1, 1, 1, 1));
                    lit += shadeLight(col, roughness, worldN, viewDir, additionalLight);
                }
                #endif

                // Exact early-out: at roughness exactly 1 the
                // (1 - roughness)^2 factor makes the probe term 0.
                // The probe sample uses an explicit roughness LOD,
                // so branching around it needs no derivatives.
                if (roughness < 1.0)
                {
                    float fres = 0.04 + 0.96 * pow(
                        1.0 - saturate(dot(worldN, viewDir)), 5.0);
                    float3 reflDir = reflect(-viewDir, worldN);
                    float3 probe = GlossyEnvironmentReflection(
                        reflDir, wPos, max(roughness, 0.8), ao);
                    lit += probe * fres * (1.0 - roughness) * (1.0 - roughness) * 0.10;
                }

                lit = MixFog(lit, input.fogFactor);
                return float4(lit, 1.0);
            }
            ENDHLSL
        }

        // Shadow casting: the ground casts and receives realtime
        // shadows like any opaque URP surface.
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

            CBUFFER_START(UnityPerMaterial)
                float _TileSize;
                float _TriplanarSharpness;
                float4 _Tint;
                float4 _GrassColorA;
                float4 _GrassColorB;
                float4 _GrassColorC;
                float _PatchColorStrength;
                float _PatchScale;
                float _PatchContrast;
                float _PatchBlend;
                float4 _DryColor;
                float _DryAmount;
                float _DryScale;
                float4 _DirtColor;
                float _DirtAmount;
                float _DirtScale;
                float _DirtHeightBias;
                float _NormalStrength;
                float _UsePOM;
                float _POMDepth;
                float _POMSteps;
                float _RoughnessScale;
                float _AOStrength;
                float _UseAntiRepeat;
                float _AntiRepeat;
                float _DetailFadeDistance;
                float _UseCloudShadow;
                float _CloudScale;
                float _CloudSpeed;
                float _CloudDarkness;
                float _CloudCoverage;
                float _CloudDirection;
                float _CloudSoftness;
                float _PerfSkipAxes;
            CBUFFER_END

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

            float4 frag(Varyings input) : SV_Target
            {
                UNITY_SETUP_INSTANCE_ID(input);
                UNITY_SETUP_STEREO_EYE_INDEX_POST_VERTEX(input);
                return 0;
            }
            ENDHLSL
        }

        // Camera depth texture on Windows (Quest opaque/depth OFF,
        // unused there). This pass writes depth; the shader never
        // reads the depth texture.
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

            CBUFFER_START(UnityPerMaterial)
                float _TileSize;
                float _TriplanarSharpness;
                float4 _Tint;
                float4 _GrassColorA;
                float4 _GrassColorB;
                float4 _GrassColorC;
                float _PatchColorStrength;
                float _PatchScale;
                float _PatchContrast;
                float _PatchBlend;
                float4 _DryColor;
                float _DryAmount;
                float _DryScale;
                float4 _DirtColor;
                float _DirtAmount;
                float _DirtScale;
                float _DirtHeightBias;
                float _NormalStrength;
                float _UsePOM;
                float _POMDepth;
                float _POMSteps;
                float _RoughnessScale;
                float _AOStrength;
                float _UseAntiRepeat;
                float _AntiRepeat;
                float _DetailFadeDistance;
                float _UseCloudShadow;
                float _CloudScale;
                float _CloudSpeed;
                float _CloudDarkness;
                float _CloudCoverage;
                float _CloudDirection;
                float _CloudSoftness;
                float _PerfSkipAxes;
            CBUFFER_END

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
                float3 positionWS = TransformObjectToWorld(input.positionOS.xyz);
                output.positionCS = TransformWorldToHClip(positionWS);
                return output;
            }

            float4 frag(Varyings input) : SV_Target
            {
                UNITY_SETUP_INSTANCE_ID(input);
                UNITY_SETUP_STEREO_EYE_INDEX_POST_VERTEX(input);
                return input.positionCS.z;
            }
            ENDHLSL
        }
    }
    FallBack "Hidden/Universal Render Pipeline/FallbackError"
}
