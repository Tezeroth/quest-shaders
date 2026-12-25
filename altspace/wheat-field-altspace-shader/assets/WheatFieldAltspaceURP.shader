// Wheat Field - AltspaceVR / Unity 6000.3.21f1 / URP 17.4.0
// SideQuest Creator SDK 4.0.46, standalone Quest assumed, Forward.
// Port of Quest/Wheat Field (Unity 2022.3 Built-in RP, VRChat).
// Same thin-rectangle wheat stalks in merged sector-chunk meshes
// (one draw call per chunk, sectors behind the camera culled
// whole), built by WheatFieldAltspaceGenerator.cs (editor-only).
// Each stalk is a 5-row strip (10 vertices, 8 triangles): narrow
// stem, wider seed head near the top, pointed tip. The head is
// suggested by the strip width profile plus the head colour
// gradient - no grain geometry, no texture, no alpha test, no
// transparency. Same properties and ranges as the VRChat
// version, with gentler wind defaults/presets (broad, soft
// travelling gusts, like the blade-grass preview at full
// density, instead of harsh zigzag bands); URP includes/HLSL. The downloads are NOT
// interchangeable with the VRChat Built-in version.
//
// No GrabPass, no Scene Color, no Scene Depth / depth texture
// read, no opaque texture, no tessellation, no refraction.
// Opaque, Cull Off, ZWrite On, single UniversalForward pass, no
// ShadowCaster pass (wheat casts no shadows, even if Cast Shadows
// is ticked - leave it Off) and NO realtime shadow receiving -
// cloud shadow + baked tint are the shadow system, as in the
// original. No DepthOnly pass either: the Windows camera depth
// texture will not contain the wheat (SSAO/decals miss it); Quest
// opaque/depth textures are OFF and Quest has neither, and a
// second vertex pass would double the vertex cost this design
// exists to avoid. No Stencil block: does not write passthrough
// stencil bit 128. Safe-level BS/Mobile restriction applies to
// other players' avatars/inventory, not world scene materials.
// Stereo/single-pass instancing macros are in this .shader file,
// in its only pass (multi_compile_instancing,
// UNITY_VERTEX_INPUT_INSTANCE_ID, UNITY_VERTEX_OUTPUT_STEREO,
// UNITY_SETUP_INSTANCE_ID, UNITY_INITIALIZE_VERTEX_OUTPUT_STEREO,
// UNITY_SETUP_STEREO_EYE_INDEX_POST_VERTEX); the Builder
// VR-shaders check reads this file. Missing stereo can render in
// one eye only, and flat Play mode may not reveal it - check in
// the headset, both eyes.
//
// All maths is full float precision (no half), as in the VRChat
// version. Colour, patch tint and lighting are computed once
// per vertex; the cloud shadow is computed per fragment (like
// the blade grass) so its texture flows continuously over the
// heads instead of stepping stalk to stalk, and the fragment
// shader then applies fog. Collapsed stalks (density thinning / distance
// fade) early-out before wind-direction trig, gust, patch, cloud
// or colour maths. Exact-zero guards (output-identical, no half
// precision) skip work whose result is provably unchanged -
// _PatchBlend 0
// skips the patch noise (8 hash21), _CloudDarkness 0 skips the
// cloud noise (8 hash21), _BacklightAmount 0 (and root vertices,
// whose backlight term is exactly 0) skip the view normalise,
// _WindStrength 0 skips gust/bend, _GustAmount 0 skips the gust
// waves (gust is exactly 1), _FlutterAmount 0 skips the flutter
// sin, all three size/height/thickness variations at 0 skip
// their three hashes, _ColourVariation 0 skips the variation
// multiply, and at density 1 inside the fade start the density
// hash is skipped because the keep test is provably 1. At the
// defaults only the density-hash and root-backlight guards
// trigger; the rest save work only when a slider is set to
// exactly zero. No frame-time gain is claimed: Unity compile,
// generator run, Altspace upload, Quest frame time, both-eyes
// stereo and the visual check in Unity/headset are unverified.
// Three features are behind shader keywords (cloud is a local
// fragment feature; patch/backlight are local vertex features). All three toggles default ON (= 1); they
// are not default-off opt-ins. Turning one off in the Inspector
// removes that code from the compiled variant (and removes the
// look) instead of just multiplying by zero; the keyword and
// toggle value are saved in the material:
//   _UseCloudShadow -> _CLOUD_SHADOW_ON  cloud-shadow noise
//   _UsePatches     -> _PATCH_ON         patch colour noise
//   _UseBacklight   -> _BACKLIGHT_ON     sun-through-heads glow
// Wind has NO keyword toggle: _WindStrength, _GustAmount and
// _FlutterAmount are plain uniforms saved as material values;
// at exactly zero their maths is skipped by the guards above,
// but the compiled variant does not change.
//
// CLOUD SYNC: the cloud maths below (hash21, vnoise, the
// 0.65/0.35 two-octave mix, threshold = 1 - coverage, smoothstep
// +/- 0.18) is IDENTICAL to Altspace/Grass Foliage Wind and
// Altspace/Textured Grass Ground. Set the same _CloudScale,
// _CloudSpeed, _CloudDarkness and _CloudCoverage on all three
// materials, keep this shader's _WindDirection equal to the
// blade grass wind direction and the ground's _CloudDirection,
// and keep the ground's _CloudSoftness at 0.18 - then the same
// cloud shadows line up and drift together over ground, blades
// and wheat. Note the wheat has no separate cloud-direction
// property: its cloud drift follows _WindDirection, while
// _CloudDirection belongs to the ground material. Cloud drift
// and gusts run off each client's own clock, so players do not
// see them in the same place at the same moment; that is normal
// for shader wind.
//
// LIGHTING, HONESTLY: main directional light (GetMainLight, no
// shadow coordinate - no shadow receiving, as original; wrap
// term from its height) + SH ambient (SampleSH up-vector
// replaces unity_AmbientSky) + cloud shadow + baked tint in
// vertex colour A. Point/spot lights, lightmaps, APV and
// light/reflection probes do NOT affect the wheat (no such
// variants are compiled - deliberate variant hygiene for
// Quest). Match it to your baked world through the scene
// ambient/environment and the stalk colours, and let the ground
// underneath (its own separate material, e.g.
// Altspace/Textured Grass Ground) carry the baked look. Guarded
// zero-sun if no main light.
//
// Unity 6 / URP performance kept within SDK constraints: CBUFFER
// UnityPerMaterial for SRP Batcher compatibility, local shader
// features so only used keyword combinations compile, no
// additional-light/lightmap/probe keywords, Strip Unused
// Variants left ticked in Setup. No half precision anywhere:
// world-space patch/cloud hashing and the wind bend need float,
// as in the original.
//
// Vertex colour convention (WheatFieldAltspaceGenerator.cs):
//   R = height factor (0 root, 1 tip)
//   G = per-stalk random variation, B = per-stalk phase
//   A = baked light/shadow tint (1 = full light)
// Tangent convention: xyz = stalk right vector, w = signed
// half-width offset already applied to the vertex (used for
// width scaling). Roots sit at local Y = 0 of the generated
// parent: position the parent at ground level. The generator
// builds a flat field; it does not scatter over sloped terrain.
//
// DENSITY: the maximum stalk count is BAKED INTO THE MESH by the
// generator. _WheatDensity only THINS below that maximum live
// (collapsed stalks early-out, saving fill and most vertex
// maths, but they are still submitted - regenerating lower is
// the only way to cut submitted vertices). It can never add
// stalks.
//
// Verification: NOT compiled in Unity 6000.3.21f1, generator NOT
// run, NOT Altspace Builder upload-validated, NOT Quest
// frame-time tested. Test on a standalone Quest, both eyes.
Shader "Altspace/Wheat Field"
{
    Properties
    {
        [Header(Features)]
        [Toggle(_CLOUD_SHADOW_ON)] _UseCloudShadow ("Cloud shadows on (keyword gated)", Float) = 1
        [Toggle(_PATCH_ON)] _UsePatches ("Dry/green patch colours on (keyword gated)", Float) = 1
        [Toggle(_BACKLIGHT_ON)] _UseBacklight ("Head backlight on (keyword gated)", Float) = 1

        [Header(Density)]
        _WheatDensity ("Wheat density (fraction of baked stalks shown, 1 = all)", Range(0, 1)) = 1

        [Header(Stalk colour)]
        _BaseColor ("Stalk base colour", Color) = (0.32, 0.22, 0.08, 1)
        _TipColor ("Stalk tip colour", Color) = (0.78, 0.58, 0.24, 1)
        _HeadColor ("Seed head colour", Color) = (0.85, 0.63, 0.28, 1)
        _ColourVariation ("Per-stalk colour variation", Range(0, 1)) = 0.35
        _GradientCurve ("Base-to-tip gradient curve", Range(0.3, 3)) = 1.2
        _HeadStart ("Head start (height factor where head colour begins)", Range(0.4, 0.95)) = 0.68
        _HeadBlend ("Head blend width (height factor)", Range(0.01, 0.4)) = 0.12
        _HueShift ("Colour shift (sweep all colours)", Range(0, 1)) = 0
        _BacklightAmount ("Head backlight (sun through heads)", Range(0, 2)) = 0.5

        [Header(Patch colours)]
        _PatchDryColor ("Patch dry colour", Color) = (0.82, 0.66, 0.34, 1)
        _PatchGreenColor ("Patch green colour", Color) = (0.35, 0.48, 0.16, 1)
        _PatchScale ("Patch scale (features per metre)", Range(0.005, 0.5)) = 0.045
        _PatchContrast ("Patch contrast", Range(0, 3)) = 1.2
        _PatchBlend ("Patch blend strength", Range(0, 1)) = 0.55
        _PatchBalance ("Patch balance (0 = mostly green, 1 = mostly dry)", Range(0, 1)) = 0.5

        [Header(Wind)]
        _WindDirection ("Wind direction (degrees, 0 = +X, 90 = +Z, match blade grass)", Range(0, 360)) = 35
        _WindStrength ("Wind strength (base metres of tip bend)", Range(0, 1.5)) = 0.22
        _GustSpeed ("Gust speed (m/s travelling across field)", Range(0, 12)) = 2.6
        _GustScale ("Gust scale (waves per metre)", Range(0.01, 1)) = 0.055
        _GustAmount ("Gust amount (0 = steady wind)", Range(0, 1)) = 0.7
        _StalkStiffness ("Stalk stiffness", Range(0, 1)) = 0.45
        _FlutterAmount ("Flutter amount (gentle head sway)", Range(0, 0.2)) = 0.01
        _FlutterSpeed ("Flutter speed", Range(0, 20)) = 4.5

        [Header(Stalk shape and random variation)]
        _StalkHeight ("Stalk height scale", Range(0.2, 3)) = 1
        _StalkWidth ("Stalk width scale", Range(0.2, 3)) = 1
        _HeadWidth ("Seed head width scale", Range(0.2, 3)) = 1
        _SizeVariation ("Random size variation (per stalk)", Range(0, 1)) = 0.25
        _HeightVariation ("Random height variation (per stalk)", Range(0, 1)) = 0.4
        _ThicknessVariation ("Random thickness variation (per stalk)", Range(0, 1)) = 0.4

        [Header(Cloud shadows match blade grass and ground)]
        _CloudScale ("Cloud scale (features per metre, match grass/ground)", Range(0.005, 0.5)) = 0.035
        _CloudSpeed ("Cloud drift speed (m/s, match grass/ground)", Range(0, 10)) = 1.6
        _CloudDarkness ("Cloud shadow darkness (match grass/ground)", Range(0, 0.9)) = 0.45
        _CloudCoverage ("Cloud coverage (match grass/ground)", Range(0, 1)) = 0.5

        [Header(Distance fade)]
        _FadeStart ("Distance fade start (m)", Range(1, 200)) = 40
        _FadeEnd ("Distance fade end (m, stalks gone)", Range(2, 300)) = 60
    }

    SubShader
    {
        Tags { "RenderType"="Opaque" "Queue"="Geometry" "RenderPipeline"="UniversalPipeline" }
        LOD 100
        Cull Off
        ZWrite On

        Pass
        {
            Name "UniversalForward"
            Tags { "LightMode"="UniversalForward" }

            HLSLPROGRAM
            #pragma vertex vert
            #pragma fragment frag
            #pragma target 3.5
            // No additional-light / lightmap / probe keywords: none
            // are read, matching the original. Fog + instancing
            // stay; features are local so only used combinations
            // compile.
            #pragma multi_compile_fog
            #pragma multi_compile_instancing
            #pragma shader_feature_local_fragment _CLOUD_SHADOW_ON
            #pragma shader_feature_local_vertex _PATCH_ON
            #pragma shader_feature_local_vertex _BACKLIGHT_ON
            #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Core.hlsl"
            // Lighting.hlsl: GetMainLight() (no shadow coordinate -
            // this wheat receives no realtime shadows, as original)
            // and SampleSH() ambient. No screen texture is read:
            // opaque/depth textures are OFF on Quest.
            #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Lighting.hlsl"

            CBUFFER_START(UnityPerMaterial)
                float _UseCloudShadow;
                float _UsePatches;
                float _UseBacklight;
                float _WheatDensity;
                float4 _BaseColor;
                float4 _TipColor;
                float4 _HeadColor;
                float _ColourVariation;
                float _GradientCurve;
                float _HeadStart;
                float _HeadBlend;
                float _HueShift;
                float _BacklightAmount;
                float4 _PatchDryColor;
                float4 _PatchGreenColor;
                float _PatchScale;
                float _PatchContrast;
                float _PatchBlend;
                float _PatchBalance;
                float _WindDirection;
                float _WindStrength;
                float _GustSpeed;
                float _GustScale;
                float _GustAmount;
                float _StalkStiffness;
                float _FlutterAmount;
                float _FlutterSpeed;
                float _StalkHeight;
                float _StalkWidth;
                float _HeadWidth;
                float _SizeVariation;
                float _HeightVariation;
                float _ThicknessVariation;
                float _CloudScale;
                float _CloudSpeed;
                float _CloudDarkness;
                float _CloudCoverage;
                float _FadeStart;
                float _FadeEnd;
            CBUFFER_END

            struct Attributes
            {
                float4 positionOS : POSITION;
                // No NORMAL: lighting is up-vector + cloud shadow,
                // generator meshes do not store normals at all.
                float4 tangentOS : TANGENT; // xyz stalk right, w signed half-width
                float4 color : COLOR;       // R height, G/B randoms, A baked tint
                UNITY_VERTEX_INPUT_INSTANCE_ID
            };

            struct Varyings
            {
                float4 positionCS : SV_POSITION;
                float4 col : TEXCOORD0; // rgb vertex colour (pre-cloud), w unused
                float fogFactor : TEXCOORD1;
                float4 cloudXZ : TEXCOORD2; // xy wind-displaced world XZ, zw wind dir
                UNITY_VERTEX_INPUT_INSTANCE_ID
                UNITY_VERTEX_OUTPUT_STEREO
            };

            // Value noise, identical to Altspace/Grass Foliage Wind
            // and Altspace/Textured Grass Ground. Used by the cloud
            // shadow (so the shadows line up across materials) and,
            // at a different scale and offset, by the patch colours.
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

            // Cloud shadow factor in world XZ, scrolling along the
            // wind. Identical maths to the Altspace blade grass and
            // ground shaders (ground _CloudSoftness 0.18 = the
            // +/- 0.18 here), so matching scale/speed/darkness/
            // coverage/direction lines the shadows up across all
            // three. Wheat cloud direction follows _WindDirection;
            // _CloudDirection belongs to the ground material.
            float cloudShadow(float2 worldXZ, float2 windDir)
            {
                float2 p = worldXZ * _CloudScale
                         - windDir * (_Time.y * _CloudSpeed * _CloudScale);
                float n = vnoise(p) * 0.65 + vnoise(p * 2.13 + 17.7) * 0.35;
                float threshold = 1.0 - _CloudCoverage;
                float cover = smoothstep(threshold - 0.18, threshold + 0.18, n);
                return 1.0 - cover * _CloudDarkness;
            }

            float3 hueShift(float3 col, float shift)
            {
                float angle = shift * 6.2831853;
                float3 k = float3(0.57735, 0.57735, 0.57735);
                float cosA = cos(angle);
                return col * cosA + cross(k, col) * sin(angle)
                     + k * dot(k, col) * (1.0 - cosA);
            }

            Varyings vert(Attributes input)
            {
                Varyings output;
                UNITY_SETUP_INSTANCE_ID(input);
                UNITY_TRANSFER_INSTANCE_ID(input, output);
                UNITY_INITIALIZE_VERTEX_OUTPUT_STEREO(output);
                output.col = float4(0, 0, 0, 1);
                output.fogFactor = 0;
                output.cloudXZ = float4(0, 0, 0, 0);

                float heightFactor = saturate(input.color.r);
                float variation = input.color.g;
                float phase = input.color.b * 6.2831853;

                float3 localPos = input.positionOS.xyz;
                float3 worldPos = TransformObjectToWorld(localPos);
                float3 cameraPos = GetCameraPositionWS();
                float camDist = distance(worldPos, cameraPos);
                float fadeT = saturate((camDist - _FadeStart)
                              / max(_FadeEnd - _FadeStart, 0.001));

                // Density thinning + distance fade keep test FIRST:
                // a collapsed stalk early-outs before wind-direction
                // trig, gust, patch, cloud or colour maths. Same
                // hash on all 10 vertices, so the whole stalk goes
                // together. At density 1 inside the fade start the
                // test is provably 1 (hash is in [0,1), fade term
                // RHS >= 0.001 > fadeT = 0), so the hash is skipped.
                float keep = 1.0;
                if (_WheatDensity < 1.0 || fadeT > 0.0)
                {
                    float densityHash = frac(dot(input.color.gb,
                                                 float2(17.13, 29.71)) + 3.7);
                    keep = step(densityHash, _WheatDensity)
                         * step(fadeT, variation * 0.999 + 0.001);
                }
                if (keep < 0.5)
                {
                    output.positionCS = float4(2.0, 2.0, 2.0, 1.0);
                    return output;
                }

                // Wind direction trig only for kept stalks.
                float ang = radians(_WindDirection);
                float2 windDir = float2(cos(ang), sin(ang));
                float2 windPerp = float2(-windDir.y, windDir.x);

                // Per-stalk random size/height/thickness from stable
                // hashes of the stored randoms. 0 = baked size. All
                // three variations at exactly 0 makes every scale
                // exactly 1, so the hashes are skipped.
                float sizeScale = 1.0;
                float heightScale = 1.0;
                float thickScale = 1.0;
                if (_SizeVariation != 0.0 || _HeightVariation != 0.0
                    || _ThicknessVariation != 0.0)
                {
                    float sizeHash = frac(dot(input.color.gb,
                                              float2(41.31, 13.97)) + 9.1);
                    float heightHash = frac(dot(input.color.gb,
                                                float2(23.71, 51.43)) + 5.3);
                    float thickHash = frac(dot(input.color.gb,
                                               float2(59.17, 7.89)) + 1.9);
                    sizeScale = 1.0 + (sizeHash - 0.5) * _SizeVariation;
                    heightScale = sizeScale
                        * (1.0 + (heightHash - 0.5) * 1.2 * _HeightVariation);
                    thickScale = sizeScale
                        * (1.0 + (thickHash - 0.5) * 1.4 * _ThicknessVariation);
                }
                float shrink = 1.0 - fadeT * 0.6;
                // Height scale around the root (roots at local Y = 0),
                // so stalks never stretch through the ground.
                float heightMul = lerp(1.0, shrink, heightFactor)
                                * _StalkHeight * heightScale;
                localPos.y *= heightMul;
                // Width scale from tangent data. Head rows (height
                // factor past _HeadStart) take the extra head-width
                // scale. Stalks also narrow across the distance fade
                // (mip-like: less shimmer/coverage at range).
                float headFactor = smoothstep(_HeadStart,
                                              _HeadStart + _HeadBlend,
                                              heightFactor);
                float widthMul = _StalkWidth * thickScale * shrink
                               * lerp(1.0, _HeadWidth, headFactor);
                localPos += input.tangentOS.xyz
                          * (input.tangentOS.w * (widthMul - 1.0));
                worldPos = TransformObjectToWorld(localPos);

                // Wind displacement. Bend grows smoothly with
                // height factor across the 5 strip rows, so the stalk bends from
                // its base and the head/tip move most; roots
                // (heightFactor 0) do not move at all. The y drop
                // keeps the tip on a bending arc instead of
                // stretching the stalk longer.
                // Exact-zero gates: _WindStrength 0 makes bend
                // exactly 0 (gust waves skipped), _GustAmount 0
                // makes gust exactly 1 (waves skipped, steady bend
                // kept), _FlutterAmount 0 makes flutter exactly 0
                // (its sin skipped). At defaults none trigger.
                if (heightFactor > 0.001
                    && (_WindStrength != 0.0 || _FlutterAmount != 0.0))
                {
                    float bend = 0.0;
                    if (_WindStrength != 0.0)
                    {
                        // Broad, soft gust waves travelling along
                        // the wind, gently meandering across it -
                        // the flowing mass movement of the blade
                        // grass at full density, without the old
                        // high-frequency cross modulation that read
                        // as harsh zigzag bands on sparse stalks.
                        // Two low-frequency waves, smoothstep-shaped
                        // crests, gentle gust contrast (0.55..1.45).
                        float gust = 1.0;
                        if (_GustAmount != 0.0)
                        {
                            float along = dot(worldPos.xz, windDir);
                            float across = dot(worldPos.xz, windPerp);
                            float gustPhase = along * _GustScale
                                - _Time.y * _GustSpeed * _GustScale;
                            float crossPhase = across * _GustScale * 0.7
                                - _Time.y * _GustSpeed * _GustScale * 0.35;
                            float waveA = 0.5 + 0.5
                                * sin(gustPhase * 6.2831853
                                      + 0.6 * sin(crossPhase * 6.2831853));
                            float waveB = 0.5 + 0.5
                                * sin(gustPhase * 2.3247785 - 1.3
                                      + 0.4 * sin(crossPhase * 3.1415927
                                                  + 0.8));
                            float gustWave = waveA * 0.72 + waveB * 0.28;
                            gustWave = gustWave * gustWave
                                     * (3.0 - 2.0 * gustWave);
                            gust = lerp(1.0, 0.55 + 0.9 * gustWave,
                                        _GustAmount);
                        }
                        bend = _WindStrength * gust
                             * lerp(1.0, 0.25, _StalkStiffness)
                             * heightFactor * heightFactor
                             * (0.7 + 0.3 * heightFactor);
                    }
                    // Flutter is a slow, spatially coherent head
                    // sway (mostly along the wind), not a fast
                    // per-stalk shiver.
                    float flutter = 0.0;
                    if (_FlutterAmount != 0.0)
                        flutter = sin(_Time.y * _FlutterSpeed
                                    + phase * 0.35
                                    + dot(worldPos.xz, windDir) * 0.55
                                    + dot(worldPos.xz, windPerp) * 0.35)
                                * _FlutterAmount
                                * heightFactor * heightFactor;
                    worldPos.xz += windDir * bend
                                 + (windDir * 0.55 + windPerp) * flutter;
                    worldPos.y -= bend * bend * 0.35 * heightFactor;
                }

                output.positionCS = TransformWorldToHClip(worldPos);

                // ---- Colour, once per vertex --------------------------
                // Base-to-tip gradient through the curve (cheap
                // polynomial approximation of pow(t, curve)), then
                // the seed-head colour blended in past _HeadStart.
                float bright = 1.0 - (1.0 - heightFactor) * (1.0 - heightFactor);
                float dark = heightFactor * heightFactor * heightFactor;
                float grad = (_GradientCurve < 1.0)
                    ? lerp(bright, heightFactor, _GradientCurve)
                    : lerp(heightFactor, dark, (_GradientCurve - 1.0) * 0.5);
                float3 col = lerp(_BaseColor.rgb, _TipColor.rgb, grad);
                // Head brightens slightly toward the awn tip.
                float3 headCol = _HeadColor.rgb
                               * (0.82 + 0.36 * heightFactor);
                col = lerp(col, headCol, headFactor);

                // Per-stalk variation: some paler/drier, some deeper.
                // Exact-zero gate: at _ColourVariation 0 the
                // multiplier is exactly 1.
                if (_ColourVariation != 0.0)
                {
                    float varAmt = (variation - 0.5) * _ColourVariation;
                    float3 varMul = (1.0 + varAmt * 0.7)
                        * lerp(float3(1, 1, 1), float3(1.18, 1.05, 0.55),
                               saturate(varAmt) * 0.8);
                    col *= varMul;
                }

                #if defined(_PATCH_ON)
                // Exact-zero gate: at _PatchBlend 0 the lerp factor
                // is exactly 0, so the 8-hash patch noise is skipped.
                if (_PatchBlend != 0.0)
                {
                    // Dry/green patches in world XZ. Same value-noise
                    // family as the cloud but a different scale and a
                    // fixed offset, so patches stay put while cloud
                    // shadows drift over them. Patch colour is scaled
                    // by height so the base-to-head gradient survives
                    // the blend instead of flattening to one colour.
                    float2 pp = worldPos.xz * _PatchScale + 31.7;
                    float pn = vnoise(pp) * 0.65
                             + vnoise(pp * 2.13 + 17.7) * 0.35;
                    float pt = saturate((pn - 0.5) * _PatchContrast + 0.5);
                    float dryF = smoothstep(_PatchBalance - 0.25,
                                            _PatchBalance + 0.25, pt);
                    float3 patchCol = lerp(_PatchGreenColor.rgb,
                                           _PatchDryColor.rgb, dryF)
                                    * (0.62 + 0.55 * heightFactor);
                    col = lerp(col, patchCol,
                               _PatchBlend * (0.35 + 0.65 * heightFactor));
                }
                #endif

                // Hue-shift trig skipped entirely at zero (default).
                if (_HueShift > 0.001)
                    col = hueShift(col, _HueShift);

                // Baked light/shadow tint from the generator.
                col *= input.color.a;

                // Main light direction is already normalized;
                // guarded zero-sun (no main light = ambient + cloud
                // only, as original). No per-fragment normalize.
                Light mainLight = GetMainLight();
                float sunLen = length(mainLight.direction);
                bool hasSun = sunLen > 0.0001;
                float3 lightDir = hasSun
                    ? mainLight.direction / sunLen : float3(0, 1, 0);
                float3 lightCol = hasSun
                    ? mainLight.color : float3(0, 0, 0);
                float ndl = saturate((lightDir.y + 0.65) / 1.65);
                float3 lighting = SampleSH(float3(0, 1, 0))
                                + lightCol * ndl;

                #if defined(_BACKLIGHT_ON)
                    // Backlight: heads glow looking toward the sun.
                    // Exact-zero gates: _BacklightAmount 0, and root
                    // vertices (heightFactor 0, term exactly 0), skip
                    // the view-vector normalise.
                    if (_BacklightAmount != 0.0 && heightFactor > 0.0)
                    {
                        float3 viewDir = normalize(cameraPos - worldPos);
                        float backDot = saturate(dot(viewDir, -lightDir));
                        float back = backDot * backDot * backDot;
                        col += _HeadColor.rgb * back * _BacklightAmount
                             * 0.35 * heightFactor * heightFactor;
                    }
                #endif

                output.col = float4(col * lighting, 1.0);
                // Cloud shadow is per fragment (see frag): pass the
                // wind-displaced world XZ and wind direction across.
                output.cloudXZ = float4(worldPos.xz, windDir);
                output.fogFactor = ComputeFogFactor(output.positionCS.z);
                return output;
            }

            float4 frag(Varyings input) : SV_Target
            {
                UNITY_SETUP_INSTANCE_ID(input);
                UNITY_SETUP_STEREO_EYE_INDEX_POST_VERTEX(input);
                // Cloud shadow per fragment, like the blade grass:
                // the same identical cloud maths, but evaluated at
                // every pixel so the shadow texture flows smoothly
                // over the heads instead of stepping stalk to stalk
                // (per-vertex sampling read as a static cloud).
                // Exact-zero gate: at _CloudDarkness 0 the factor is
                // exactly 1, so the 8-hash cloud noise is skipped.
                float cloud = 1.0;
                #if defined(_CLOUD_SHADOW_ON)
                    if (_CloudDarkness != 0.0)
                        cloud = cloudShadow(input.cloudXZ.xy,
                                            input.cloudXZ.zw);
                #endif
                float3 col = MixFog(input.col.rgb * cloud,
                                    input.fogFactor);
                return float4(col, 1.0);
            }
            ENDHLSL
        }
    }
    // No FallBack shader: the usual "Diffuse" fallback needs normals
    // and UVs these meshes deliberately do not store. If this shader
    // fails to compile you get pink wheat and a Console error naming
    // the line - fix that, do not rely on a fallback hiding it.
    FallBack Off
}
