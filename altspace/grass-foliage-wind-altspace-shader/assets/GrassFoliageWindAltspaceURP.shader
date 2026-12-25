// Grass & Foliage Wind - AltspaceVR / Unity 6000.3.21f1 / URP 17.4.0
// Creator SDK 4.0.46 (13 Dec 2026), standalone Quest assumed, Forward.
// Port of Quest/Grass Foliage Wind (Unity 2022.3 Built-in RP). Same
// untextured grass blades, ONE TRIANGLE EACH (3 vertices: root pair +
// tip), in merged sector/cell chunk meshes (one draw call per chunk,
// sectors behind the camera culled whole), all motion in the vertex
// shader, drifting cloud shadows projected in world XZ. Same 32
// original properties, ranges, defaults, modes and presets; URP
// includes/HLSL. Optimisation pass 17 Dec 2026: exact-zero
// early-outs and reuse only at defaults (output unchanged), plus
// ONE opt-in Performance toggle _PerfCheapCloud (default off,
// 33rd property) dropping the second procedural-cloud octave.
// No precision change: no half precision added, existing
// float/half declarations preserved exactly.
// Companion editor generator: GrassAltspacePatchGenerator.cs (menu
// Tools > Altspace Grass > Grass Patch Generator). It runs only in
// the editor; C# does not run in published Altspace worlds - the
// generated mesh assets, material and scene objects are what upload.
//
// No GrabPass, no Scene Color, no Scene Depth / depth texture read,
// no opaque texture, no tessellation, no alpha test, no
// transparency. Opaque, Cull Off, ZWrite On, single UniversalForward
// pass, no ShadowCaster pass (grass casts no shadows, even if Cast
// Shadows is ticked - leave it Off) and NO realtime shadow receiving
// - cloud shadow + baked per-blade tint are the shadow system, as in
// the original. No DepthOnly pass either: the Windows camera depth
// texture will not contain the grass (SSAO/decals miss it); Quest
// opaque/depth textures are OFF and Quest has neither, and a second
// vertex pass would double the vertex cost this design exists to
// avoid. No Stencil block: does not write passthrough stencil bit
// 128. Safe-level BS/Mobile restriction applies to other players'
// avatars/inventory, not world scene materials. Stereo macros are in
// this .shader file (Builder VR-shaders check reads it).
//
// QUEST COST SHAPE: grass inverts the usual mobile rule. Fragment
// cost per blade is tiny (few pixels, no texture in grass mode), but
// vertex count is 3x blade count and every vertex runs twice (two
// eyes). So the VERTEX shader does the colour work once per vertex
// and the FRAGMENT shader almost nothing: root/tip colours
// (gradient endpoints, per-blade variation, hue shift, lighting,
// cloud shadow, backlight) are computed in the vertex shader, passed
// as two packed half4 varyings, and the fragment shader only mixes
// them through the gradient curve. Collapsed blades (density
// thinning / distance fade) early-out before gust/cloud/colour
// maths. Gusts are analytic sine waves (no noise hash), roots skip
// gust/flutter, hue trig skipped at zero, no per-fragment normalize,
// noise, derivative or discard.
//
// LIGHTING, HONESTLY: main directional (GetMainLight, no shadow
// coordinate - no shadow receiving, as original) + SH ambient
// (SampleSH up-vector replaces unity_AmbientSky) + cloud shadow +
// baked tint in vertex colour A. Point/spot lights do NOT affect
// this grass. Lightmaps, APV and light/reflection probes do NOT
// either (no such variants compiled - deliberate variant hygiene).
// Match it to your baked world via scene ambient/environment and
// Root/Tip colours, and let the generator bake slope tint per blade
// (vertex colour A). Guarded zero-sun if no main light.
//
// VARIANT HYGIENE: no additional-light/lightmap/probe keywords.
// Mode toggles are shader_feature_local so only used combinations
// compile. Fog + instancing variants stay. CBUFFER UnityPerMaterial
// (31 properties in Properties order; _MainTex/_CloudTex are
// TEXTURE2D/SAMPLER with no _ST - Inspector tiling/offset ignored,
// as original) for SRP Batcher compatibility.
//
// Vertex colour convention (GrassAltspacePatchGenerator.cs):
//   R = height factor (0 root, 1 tip) / foliage sway weight
//   G = per-blade random variation, B = per-blade phase
//   A = baked light/shadow tint (1 = full light)
// Mesh-scattered grass (Route E) also writes uv.x = root height;
// tick "Mesh-scattered grass" for that route only. No vertex
// colours? Tick "Use UV.y as height" (lose variation/density hash).
//
// DENSITY: maximum blade count is BAKED INTO THE MESH by the
// generator. _GrassDensity only THINS below that live (collapsed
// blades early-out, saving fill and most vertex maths, but still
// submitted - regenerating lower is the only way to cut submitted
// vertices). It can never add blades.
//
// WIND/CLOUD SYNC: gusts/cloud drift run off each client's own
// clock, so players do NOT see them in the same place at the same
// moment. Normal for shader wind; do not build gameplay on it.
// Verification: NOT compiled in Unity 6000.3.21f1, NOT Altspace
// Builder upload-validated, NOT Quest frame-time tested.
Shader "Altspace/Grass Foliage Wind"
{
    Properties
    {
        [Header(Mode)]
        [Toggle(_FOLIAGE_MODE)] _FoliageMode ("Foliage sway mode (existing leaf/bush mesh)", Float) = 0
        [Toggle(_USE_UV_HEIGHT)] _UseUVHeight ("Use UV.y as height (no vertex colours)", Float) = 0
        [Toggle(_MESH_SCATTER)] _MeshScatterMode ("Mesh-scattered grass (generator Route E only)", Float) = 0
        _MainTex ("Foliage texture (foliage mode only, optional)", 2D) = "white" {}

        [Header(Grass density)]
        _GrassDensity ("Grass density (fraction of baked blades shown, 1 = all)", Range(0, 1)) = 1

        [Header(Colour)]
        _RootColor ("Root colour", Color) = (0.05, 0.14, 0.03, 1)
        _TipColor ("Tip colour", Color) = (0.35, 0.62, 0.16, 1)
        _ColourVariation ("Per-blade colour variation", Range(0, 1)) = 0.35
        _GradientCurve ("Root-to-tip gradient curve", Range(0.3, 3)) = 1.4
        _HueShift ("Colour shift (sweep all colours)", Range(0, 1)) = 0
        _BacklightAmount ("Tip backlight (sun through blades)", Range(0, 2)) = 0.6

        [Header(Wind)]
        _WindDirection ("Wind direction (degrees, 0 = +X, 90 = +Z)", Range(0, 360)) = 35
        _WindStrength ("Wind strength (base metres of tip bend)", Range(0, 1.5)) = 0.35
        _GustSpeed ("Gust speed (m/s travelling across field)", Range(0, 12)) = 3.5
        _GustScale ("Gust scale (waves per metre)", Range(0.01, 1)) = 0.08
        _GustAmount ("Gust amount (0 = steady wind)", Range(0, 1)) = 0.75
        _BladeStiffness ("Blade stiffness", Range(0, 1)) = 0.35
        _FlutterAmount ("Flutter amount (per-blade shiver)", Range(0, 0.2)) = 0.03
        _FlutterSpeed ("Flutter speed", Range(0, 20)) = 7

        [Header(Blade shape and random variation)]
        _BladeHeight ("Blade height scale", Range(0.2, 3)) = 1
        _BladeWidth ("Blade width scale", Range(0.2, 3)) = 1
        _SizeVariation ("Random size variation (per blade)", Range(0, 1)) = 0.3
        _HeightVariation ("Random height variation (per blade)", Range(0, 1)) = 0.55
        _ThicknessVariation ("Random thickness variation (per blade)", Range(0, 1)) = 0.55

        [Header(Cloud shadows)]
        [KeywordEnum(Procedural, Texture)] _CloudSource ("Cloud source", Float) = 0
        _CloudTex ("Cloud texture (world XZ, trilinear, Repeat, sRGB OFF)", 2D) = "white" {}
        _CloudScale ("Cloud scale (features per metre)", Range(0.005, 0.5)) = 0.035
        _CloudSpeed ("Cloud drift speed (m/s)", Range(0, 10)) = 1.6
        _CloudDarkness ("Cloud shadow darkness", Range(0, 0.9)) = 0.45
        _CloudCoverage ("Cloud coverage", Range(0, 1)) = 0.5

        [Header(Distance fade)]
        _FadeStart ("Distance fade start (m)", Range(1, 200)) = 40
        _FadeEnd ("Distance fade end (m, blades gone)", Range(2, 300)) = 60

        [Header(Performance opt in)]
        [Toggle(_PERF_CHEAP_CLOUD)] _PerfCheapCloud ("Performance: single-octave cloud shadow (opt-in, changes cloud look)", Float) = 0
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
            // stay; modes are local features so only used
            // combinations compile.
            #pragma multi_compile_fog
            #pragma multi_compile_instancing
            #pragma shader_feature_local _FOLIAGE_MODE
            #pragma shader_feature_local_vertex _USE_UV_HEIGHT
            #pragma shader_feature_local_vertex _MESH_SCATTER
            #pragma shader_feature_local_vertex _CLOUDSOURCE_PROCEDURAL _CLOUDSOURCE_TEXTURE
            #pragma shader_feature_local_vertex _PERF_CHEAP_CLOUD
            #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Core.hlsl"
            // Lighting.hlsl: GetMainLight() (no shadow coordinate -
            // this grass receives no realtime shadows, as original)
            // and SampleSH() ambient. No screen texture is read:
            // opaque/depth textures are OFF on Quest.
            #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Lighting.hlsl"

            TEXTURE2D(_MainTex);  SAMPLER(sampler_MainTex);
            TEXTURE2D(_CloudTex); SAMPLER(sampler_CloudTex);

            CBUFFER_START(UnityPerMaterial)
                float _FoliageMode;
                float _UseUVHeight;
                float _MeshScatterMode;
                float _GrassDensity;
                float4 _RootColor;
                float4 _TipColor;
                float _ColourVariation;
                float _GradientCurve;
                float _HueShift;
                float _BacklightAmount;
                float _WindDirection;
                float _WindStrength;
                float _GustSpeed;
                float _GustScale;
                float _GustAmount;
                float _BladeStiffness;
                float _FlutterAmount;
                float _FlutterSpeed;
                float _BladeHeight;
                float _BladeWidth;
                float _SizeVariation;
                float _HeightVariation;
                float _ThicknessVariation;
                float _CloudSource;
                float _CloudScale;
                float _CloudSpeed;
                float _CloudDarkness;
                float _CloudCoverage;
                float _FadeStart;
                float _FadeEnd;
                float _PerfCheapCloud;
            CBUFFER_END
            // Texture _ST deliberately not in CBUFFER: original
            // ignored Inspector tiling/offset, so does this port.

            struct Attributes
            {
                float4 positionOS : POSITION;
                // No NORMAL: lighting is up-vector + cloud shadow,
                // generator meshes do not store normals at all.
                float4 tangentOS : TANGENT; // xyz blade right, w signed half-width
                float4 color : COLOR;       // R height, G/B randoms, A baked tint
                float2 uv : TEXCOORD0;      // foliage/UV-height; Route E uv.x root height
                UNITY_VERTEX_INPUT_INSTANCE_ID
            };

            struct Varyings
            {
                float4 positionCS : SV_POSITION;
                half4 rootCol : TEXCOORD0; // rgb root colour, w height factor
                half4 tipCol : TEXCOORD1;  // rgb tip colour, w unused
                float2 uv : TEXCOORD2;
                float fogFactor : TEXCOORD3;
                UNITY_VERTEX_INPUT_INSTANCE_ID
                UNITY_VERTEX_OUTPUT_STEREO
            };

            // Value noise for procedural cloud only (vertex stage).
            // Gusts are analytic - no hash.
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

            // Cloud shadow in world XZ, scrolling along wind.
            // Texture source: camera-distance mip (vertex shaders
            // have no derivatives), trilinear between mips. Import
            // Wrap Repeat, Mip Maps ON, Filter Trilinear, sRGB OFF.
            half cloudShadow(float2 worldXZ, float2 windDir, float camDist)
            {
                float2 p = worldXZ * _CloudScale
                         - windDir * (_Time.y * _CloudSpeed * _CloudScale);
                float n;
                #if defined(_CLOUDSOURCE_TEXTURE)
                    float lod = clamp(log2(max(camDist, 1.0) * 0.12), 0.0, 6.0);
                    n = SAMPLE_TEXTURE2D_LOD(_CloudTex, sampler_CloudTex, p, lod).r;
                #else
                    #if defined(_PERF_CHEAP_CLOUD)
                        // Opt-in only (default off): one octave,
                        // 4 hashes instead of 8 per vertex. Cloud
                        // pattern/coverage look changes.
                        n = vnoise(p);
                    #else
                        n = vnoise(p) * 0.65 + vnoise(p * 2.13 + 17.7) * 0.35;
                    #endif
                #endif
                float threshold = 1.0 - _CloudCoverage;
                float cover = smoothstep(threshold - 0.18, threshold + 0.18, n);
                return (half)(1.0 - cover * _CloudDarkness);
            }

            half3 hueShift(half3 col, half shift)
            {
                half angle = shift * 6.2831853;
                half3 k = half3(0.57735, 0.57735, 0.57735);
                half cosA = cos(angle);
                return col * cosA + cross(k, col) * sin(angle)
                     + k * dot(k, col) * (1.0 - cosA);
            }

            Varyings vert(Attributes input)
            {
                Varyings output;
                UNITY_SETUP_INSTANCE_ID(input);
                UNITY_TRANSFER_INSTANCE_ID(input, output);
                UNITY_INITIALIZE_VERTEX_OUTPUT_STEREO(output);
                output.rootCol = half4(0, 0, 0, 0);
                output.tipCol = half4(0, 0, 0, 0);
                output.uv = input.uv;
                output.fogFactor = 0;

                #if defined(_USE_UV_HEIGHT)
                    float heightFactor = saturate(input.uv.y);
                #else
                    float heightFactor = saturate(input.color.r);
                #endif
                float variation = input.color.g;
                // phase and windDir are computed AFTER the density/
                // fade early-out below, so collapsed blades do not
                // pay the wind-direction cos/sin. Same values.

                float3 localPos = input.positionOS.xyz;
                float3 worldPos = TransformObjectToWorld(localPos);
                float3 cameraPos = GetCameraPositionWS();
                float camDist = distance(worldPos, cameraPos);
                float fadeT = saturate((camDist - _FadeStart)
                              / max(_FadeEnd - _FadeStart, 0.001));

                #if !defined(_FOLIAGE_MODE)
                    // Density + distance keep test FIRST: collapsed
                    // blade early-outs before gust/cloud/colour.
                    // Same hash on all 3 vertices: whole blade goes.
                    float densityHash = frac(dot(input.color.gb,
                                                 float2(17.13, 29.71)) + 3.7);
                    float keep = step(densityHash, _GrassDensity)
                               * step(fadeT, variation * 0.999 + 0.001);
                    if (keep < 0.5)
                    {
                        output.positionCS = float4(2.0, 2.0, 2.0, 1.0);
                        return output;
                    }

                    // Exact-zero gates: at variation 0 each scale
                    // factor below is exactly its no-hash value, so
                    // skipping the hash changes nothing.
                    float sizeScale = 1.0;
                    if (_SizeVariation != 0.0)
                    {
                        float sizeHash = frac(dot(input.color.gb,
                                                  float2(41.31, 13.97)) + 9.1);
                        sizeScale = 1.0 + (sizeHash - 0.5) * _SizeVariation;
                    }
                    float heightScale = sizeScale;
                    if (_HeightVariation != 0.0)
                    {
                        float heightHash = frac(dot(input.color.gb,
                                                    float2(23.71, 51.43)) + 5.3);
                        heightScale = sizeScale
                            * (1.0 + (heightHash - 0.5) * 1.2 * _HeightVariation);
                    }
                    float thickScale = sizeScale;
                    if (_ThicknessVariation != 0.0)
                    {
                        float thickHash = frac(dot(input.color.gb,
                                                   float2(59.17, 7.89)) + 1.9);
                        thickScale = sizeScale
                            * (1.0 + (thickHash - 0.5) * 1.4 * _ThicknessVariation);
                    }
                    float shrink = 1.0 - fadeT * 0.6;
                    float heightMul = lerp(1.0, shrink, heightFactor)
                                    * _BladeHeight * heightScale;
                    #if defined(_MESH_SCATTER)
                        localPos.y = input.uv.x
                                   + (localPos.y - input.uv.x) * heightMul;
                    #else
                        localPos.y *= heightMul; // roots at local Y = 0
                    #endif
                    // Width from tangent data (generator meshes).
                    // FBX tangents w = +/-1 must not be treated as
                    // width. Blades narrow across distance fade.
                    float widthData = step(abs(input.tangentOS.w), 0.5);
                    localPos += input.tangentOS.xyz
                              * (input.tangentOS.w * widthData
                              * (_BladeWidth * thickScale * shrink - 1.0));
                    worldPos = TransformObjectToWorld(localPos);
                #endif

                float ang = radians(_WindDirection);
                float2 windDir = float2(cos(ang), sin(ang));
                float2 windPerp = float2(-windDir.y, windDir.x);

                // Wind. Roots skip gust/flutter - only tip moves,
                // straight triangle pivots from root (tip sway).
                // Exact-zero gates: WindStrength 0 makes bend
                // exactly 0 (gust waves skipped), FlutterAmount 0
                // makes flutter exactly 0 (its sin skipped),
                // GustAmount 0 makes gust exactly 1 (waves
                // skipped). At defaults none of these trigger.
                if (heightFactor > 0.001
                    && (_WindStrength != 0.0 || _FlutterAmount != 0.0))
                {
                    float bend = 0.0;
                    if (_WindStrength != 0.0)
                    {
                        float gust = 1.0;
                        if (_GustAmount != 0.0)
                        {
                            float gustPhase = dot(worldPos.xz, windDir) * _GustScale
                                            - _Time.y * _GustSpeed * _GustScale;
                            float crossPhase = dot(worldPos.xz, windPerp)
                                             * _GustScale * 3.1
                                             - _Time.y * _GustSpeed * _GustScale * 2.0;
                            float gustWave = 0.5 + 0.5 * sin(gustPhase * 6.2831853
                                             + 1.7 * sin(crossPhase * 6.2831853));
                            gust = lerp(1.0, 0.25 + 1.75 * gustWave,
                                        _GustAmount);
                        }
                        bend = _WindStrength * gust
                             * lerp(1.0, 0.25, _BladeStiffness)
                             * heightFactor * heightFactor;
                    }
                    float flutter = 0.0;
                    if (_FlutterAmount != 0.0)
                    {
                        float phase = input.color.b * 6.2831853;
                        flutter = sin(_Time.y * _FlutterSpeed + phase
                                      + worldPos.x * 1.7 + worldPos.z * 1.3)
                                  * _FlutterAmount * heightFactor;
                    }
                    worldPos.xz += windDir * bend + windPerp * flutter;
                    worldPos.y -= bend * bend * 0.35 * heightFactor;
                }

                output.positionCS = TransformWorldToHClip(worldPos);

                // Colour, once per vertex. Main light direction is
                // already normalized; guarded zero-sun (no main
                // light = ambient + cloud only, as original).
                Light mainLight = GetMainLight();
                float sunLen = length(mainLight.direction);
                float3 lightDir = sunLen > 0.0001
                    ? mainLight.direction / sunLen : float3(0, 1, 0);
                float3 lightCol = sunLen > 0.0001
                    ? mainLight.color : float3(0, 0, 0);
                float ndl = saturate((lightDir.y + 0.65) / 1.65);
                half3 lighting = (half3)SampleSH(float3(0, 1, 0))
                               + (half3)lightCol * (half)ndl;
                // Exact-zero gate: CloudDarkness 0 makes the cloud
                // factor exactly 1, so the noise/texture work is
                // skipped entirely. Default 0.45 is unaffected.
                half cloud = (_CloudDarkness == 0.0)
                    ? (half)1.0
                    : cloudShadow(worldPos.xz, windDir, camDist);

                #if defined(_FOLIAGE_MODE)
                    half3 rootCol = (half3)_TipColor.rgb * 0.55;
                    half3 tipCol = (half3)_TipColor.rgb * 1.15;
                #else
                    half3 rootCol = (half3)_RootColor.rgb;
                    half3 tipCol = (half3)_TipColor.rgb;
                    // Exact-zero gate: ColourVariation 0 makes
                    // varMul exactly 1, so it is skipped.
                    if (_ColourVariation != 0.0)
                    {
                        half varAmt = (half)(variation - 0.5)
                                    * (half)_ColourVariation;
                        half3 varMul = (1.0 + varAmt * 0.7)
                            * lerp(half3(1, 1, 1), half3(1.18, 1.05, 0.55),
                                   saturate(varAmt) * 0.8);
                        rootCol *= varMul;
                        tipCol *= varMul;
                    }
                    if (_HueShift > 0.001)
                    {
                        rootCol = hueShift(rootCol, (half)_HueShift);
                        tipCol = hueShift(tipCol, (half)_HueShift);
                    }
                    half tint = (half)input.color.a;
                    rootCol *= tint;
                    tipCol *= tint;
                #endif

                // Backlight: tips glow looking toward sun.
                // Exact-zero gate: BacklightAmount 0 adds exactly
                // 0, so the per-vertex normalize is skipped.
                if (_BacklightAmount != 0.0)
                {
                    float3 viewDir = normalize(cameraPos - worldPos);
                    half backDot = saturate((half)dot(viewDir, -lightDir));
                    half back = backDot * backDot * backDot;
                    tipCol += (half3)_TipColor.rgb * back
                            * (half)_BacklightAmount * 0.35;
                }

                output.rootCol = half4(rootCol * lighting * cloud,
                                       (half)heightFactor);
                output.tipCol = half4(tipCol * lighting * cloud, 0);
                output.fogFactor = ComputeFogFactor(output.positionCS.z);
                return output;
            }

            half4 frag(Varyings input) : SV_Target
            {
                UNITY_SETUP_INSTANCE_ID(input);
                UNITY_SETUP_STEREO_EYE_INDEX_POST_VERTEX(input);
                // Almost nothing here by design: mix vertex colours
                // through gradient curve, apply fog.
                half hf = saturate(input.rootCol.w);
                #if defined(_FOLIAGE_MODE)
                    half3 col = SAMPLE_TEXTURE2D(_MainTex, sampler_MainTex,
                                                 input.uv).rgb
                              * lerp(input.rootCol.rgb, input.tipCol.rgb, hf);
                #else
                    half grad;
                    if (_GradientCurve < 1.0)
                    {
                        half bright = 1.0 - (1.0 - hf) * (1.0 - hf);
                        grad = lerp(bright, hf, (half)_GradientCurve);
                    }
                    else
                    {
                        half dark = hf * hf * hf;
                        grad = lerp(hf, dark,
                                    ((half)_GradientCurve - 1.0) * 0.5);
                    }
                    half3 col = lerp(input.rootCol.rgb, input.tipCol.rgb, grad);
                #endif
                col = MixFog(col, input.fogFactor);
                return half4(col, 1.0);
            }
            ENDHLSL
        }
    }
    // No FallBack: Diffuse needs normals/UVs these meshes do not
    // store. Compile failure = pink grass + Console line; fix that.
    FallBack Off
}
