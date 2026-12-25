// ============================================================================
// Altspace/MarbleGranite - polished marble and granite for AltspaceVR
// (SideQuest relaunch), Creator SDK 4.0.46, Unity 6000.3.21f1, Universal
// Render Pipeline 17.4.0, standalone Quest assumed. Hand-written URP
// ShaderLab / HLSL. NOT Built-in RP - this file is NOT interchangeable
// with the VRChat Built-in version (Quest/MarbleGranite); a Built-in /
// surface shader renders pink in this SDK.
//
// One shader, two stone families, selected by _StoneType (0 = Marble,
// 1 = Granite):
//  - MARBLE: flowing veins from domain-warped fractal noise (the classic
//    marble method - a ridged fbm field bent by an fbm domain warp).
//    Veins wander, vary in width, fade and sharpen with _VeinContrast.
//    A secondary gold vein layer is gated by _GoldVeinAmount (0 = off).
//    A very subtle large-scale cloud mottle keeps slabs from reading as
//    flat colour. NO cell / Voronoi pattern is used anywhere.
//  - GRANITE: fine crystalline mineral speckle from high-frequency VALUE
//    noise at several scales (quartz / feldspar / mica flecks). The
//    speckle is value noise only - there is NO cellular / Voronoi
//    function in this shader, so no cell pattern can appear. Mica glint
//    is gated by _MicaGlint (0 = off).
//
// Finish (both families): _Roughness runs from honed matte (1) to mirror
// polish (0). In URP the polish reads the environment lighting /
// reflection probes (GlossyEnvironmentReflection), scaled by
// _ProbeAmount, so a baked Reflection Probe in the scene is REQUIRED for
// the polished look - see the page instructions. _NormalStrength is
// deliberately low by default: polished stone is nearly flat, and only a
// faint honed texture is modelled.
//
// Mapping: triplanar world-space by default (_UseTriplanar = 1) for
// countertops, columns, blocks and floors with no UV seams; UV mode
// (_UseTriplanar = 0) for cut slabs and tiles where vein direction
// matters. The noise is evaluated from continuous world/UV coordinates,
// so the pattern never seams in triplanar mode and shows one continuous
// stone field in UV mode. _Scale is in metres: 1 means the pattern is at
// true world scale.
//
// Cost: no textures are sampled except the environment reflection; the
// cost is arithmetic. Every expensive feature is gated by a uniform
// branch - at 0 / off its maths is skipped entirely: gold veins, mica
// glint, mottling and the probe contribution. The family that is not
// selected is skipped by the _StoneType branch. No keyword variants are
// used for the gates. No Scene Color / Scene Depth / opaque texture is
// used, no GrabPass, no stencil tricks. All maths in this file is full
// float precision; no half precision is used anywhere in this shader.
//
// Passes: UniversalForward + ShadowCaster + DepthOnly. Single-pass
// instanced stereo uses the standard URP macros (UNITY_SETUP_INSTANCE_ID,
// UNITY_INITIALIZE_VERTEX_OUTPUT_STEREO, UNITY_SETUP_STEREO_EYE_INDEX_
// POST_VERTEX).
//
// Verification status: NOT compiled in Unity 6000.3.21f1, NOT uploaded
// through the AltspaceVR Creator SDK, NOT frame-time tested on Quest,
// and both-eyes (single-pass instanced stereo) behaviour is NOT
// verified. Check the Console on import and profile in the headset.
// ============================================================================
Shader "Altspace/MarbleGranite"
{
    Properties
    {
        [Header(Stone)]
        _StoneType ("Stone type (0 = Marble, 1 = Granite)", Range(0,1)) = 0
        _BaseColor ("Base colour", Color) = (0.910,0.902,0.882,1)

        [Header(Marble Veins)]
        _VeinColor ("Vein colour", Color) = (0.478,0.510,0.533,1)
        _GoldVeinColor ("Gold vein colour", Color) = (0.788,0.635,0.294,1)
        _VeinScale ("Vein scale (per metre)", Range(0.5,8)) = 2.2
        _VeinContrast ("Vein contrast / sharpness", Range(0,1)) = 0.75
        _VeinTurbulence ("Vein turbulence", Range(0,3)) = 1.4
        _VeinAmount ("Vein amount", Range(0,1)) = 0.85
        _GoldVeinAmount ("Gold vein amount (0 = off)", Range(0,1)) = 0
        _MottleAmount ("Cloud mottling amount", Range(0,1)) = 0.35

        [Header(Granite Speckle)]
        _SpeckleLight ("Speckle colour - light flecks", Color) = (0.851,0.851,0.851,1)
        _SpeckleDark ("Speckle colour - dark flecks", Color) = (0.165,0.165,0.180,1)
        _SpeckleScale ("Speckle scale (per metre)", Range(10,120)) = 55
        _SpeckleAmount ("Speckle amount", Range(0,1)) = 0.85
        _SpeckleContrast ("Speckle contrast", Range(0,1)) = 0.8
        _MicaGlint ("Mica glint amount (0 = off)", Range(0,1)) = 0.35

        [Header(Finish)]
        _Roughness ("Roughness (0 = mirror polish, 1 = honed matte)", Range(0,1)) = 0.18
        _NormalStrength ("Normal strength", Range(0,1)) = 0.25
        _ProbeAmount ("Reflection probe amount", Range(0,1)) = 0.9

        [Header(Projection)]
        [Toggle] _UseTriplanar ("Triplanar (off = UV mode)", Float) = 1
        _TriplanarSharpness ("Triplanar sharpness", Range(1,16)) = 6
        _UVScale ("UV scale (slab size in metres, UV mode)", Range(0.5,20)) = 2
        _Scale ("Pattern scale (1 = true metres)", Range(0.25,4)) = 1

        [Header(Light)]
        _Seed ("Pattern seed", Range(0,100)) = 0
    }
    SubShader
    {
        Tags { "RenderType"="Opaque" "Queue"="Geometry" "RenderPipeline"="UniversalPipeline" }
        LOD 200
        Cull Back
        ZWrite On

        HLSLINCLUDE
        #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Core.hlsl"
        CBUFFER_START(UnityPerMaterial)
            float4 _BaseColor;
            float4 _VeinColor, _GoldVeinColor;
            float _StoneType;
            float _VeinScale, _VeinContrast, _VeinTurbulence, _VeinAmount, _GoldVeinAmount, _MottleAmount;
            float4 _SpeckleLight, _SpeckleDark;
            float _SpeckleScale, _SpeckleAmount, _SpeckleContrast, _MicaGlint;
            float _Roughness, _NormalStrength, _ProbeAmount;
            float _UseTriplanar, _TriplanarSharpness, _UVScale, _Scale;
            float _Seed;
        CBUFFER_END
        ENDHLSL

        Pass
        {
            Name "ForwardLit"
            Tags { "LightMode"="UniversalForward" }
            HLSLPROGRAM
            #pragma vertex vert
            #pragma fragment frag
            #pragma multi_compile_fog
            #pragma multi_compile_instancing
            #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Lighting.hlsl"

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
                float3 worldPos : TEXCOORD0;
                float3 worldNormal : TEXCOORD1;
                float2 uv : TEXCOORD2;
                float fogFactor : TEXCOORD3;
                UNITY_VERTEX_INPUT_INSTANCE_ID
                UNITY_VERTEX_OUTPUT_STEREO
            };

            Varyings vert(Attributes v)
            {
                Varyings o;
                UNITY_SETUP_INSTANCE_ID(v);
                UNITY_TRANSFER_INSTANCE_ID(v, o);
                UNITY_INITIALIZE_VERTEX_OUTPUT_STEREO(o);
                VertexPositionInputs pos = GetVertexPositionInputs(v.positionOS.xyz);
                VertexNormalInputs nrm = GetVertexNormalInputs(v.normalOS);
                o.positionCS = pos.positionCS;
                o.worldPos = pos.positionWS;
                o.worldNormal = nrm.normalWS;
                o.uv = v.uv;
                o.fogFactor = ComputeFogFactor(pos.positionCS.z);
                return o;
            }

            // ---- procedural value noise (no cellular noise anywhere) ----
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
                float a = hash21(i);
                float b = hash21(i + float2(1, 0));
                float c = hash21(i + float2(0, 1));
                float d = hash21(i + float2(1, 1));
                return lerp(lerp(a, b, f.x), lerp(c, d, f.x), f.y);
            }
            float fbm2(float2 p)
            {
                return vnoise(p) * 0.6 + vnoise(p * 2.13 + 17.7) * 0.4;
            }
            float fbm3(float2 p)
            {
                return vnoise(p) * 0.5 + vnoise(p * 2.13 + 17.7) * 0.3 + vnoise(p * 4.41 + 41.3) * 0.2;
            }

            // Marble colour for one projection plane. puv is in metres.
            // Veins: a ridged fbm field whose coordinates are bent by a
            // second fbm field (domain warp), so veins wander, branch in
            // width and fade where the warp stretches them.
            float3 MarbleColor(float2 puv, float seedOff, out float veinH)
            {
                float3 col = _BaseColor.rgb;
                // Very subtle large-scale cloud mottling in the base.
                if (_MottleAmount > 0.001)
                {
                    float mot = fbm2(puv * 0.35 + seedOff * 1.7);
                    float mot2 = fbm2(puv * 0.09 + seedOff * 3.1);
                    col *= 1.0 + ((mot - 0.5) * 0.16 + (mot2 - 0.5) * 0.10) * _MottleAmount;
                }
                veinH = 0.0;
                if (_VeinAmount > 0.001)
                {
                    float2 q = puv * _VeinScale * 0.55;
                    float2 wq = q + _VeinTurbulence * 0.9 * float2(
                        fbm2(q * 0.7 + seedOff),
                        fbm2(q * 0.7 + float2(5.2, 1.3) + seedOff));
                    float r = 1.0 - abs(2.0 * fbm3(wq * 1.15) - 1.0);
                    float vein = pow(r, lerp(6.0, 26.0, _VeinContrast));
                    // A softer, wider wash so veins sit in a faint
                    // stained halo, as in real cut marble.
                    float halo = pow(r, 3.0) * 0.12;
                    // Veins come and go across the slab: large quiet
                    // areas with weaker veining, as in real cut stone.
                    float presence = 0.35 + 0.65 * smoothstep(0.28, 0.72, fbm2(q * 0.4 + seedOff * 1.31));
                    float localAmt = _VeinAmount * presence;
                    col = lerp(col, _VeinColor.rgb, saturate(vein * 1.15 + halo) * localAmt);
                    veinH = vein;
                    // Gold veins: a second, thinner ridged field on a
                    // different warp. Fully gated at 0.
                    if (_GoldVeinAmount > 0.001)
                    {
                        float2 gq = q * 1.2 + _VeinTurbulence * 0.9 * float2(
                            fbm2(q * 0.8 + float2(9.1, 4.7) + seedOff),
                            fbm2(q * 0.8 + float2(2.9, 7.3) + seedOff));
                        float gr = 1.0 - abs(2.0 * fbm3(gq * 1.15 + 7.7) - 1.0);
                        float gold = pow(gr, lerp(30.0, 80.0, _VeinContrast));
                        col = lerp(col, _GoldVeinColor.rgb, gold * _GoldVeinAmount * presence);
                    }
                }
                return col;
            }

            // Granite colour for one projection plane. Crystalline mineral
            // speckle from value noise at several scales - bright quartz /
            // feldspar flecks, dark flecks, and a mid mineral variation.
            // Value noise only: no cells can appear.
            float3 GraniteColor(float2 puv, float seedOff, out float speckH, out float micaMask)
            {
                float3 col = _BaseColor.rgb;
                if (_MottleAmount > 0.001)
                {
                    float mot = fbm2(puv * 0.5 + seedOff * 1.9);
                    col *= 1.0 + (mot - 0.5) * 0.12 * _MottleAmount;
                }
                speckH = 0.0; micaMask = 0.0;
                if (_SpeckleAmount > 0.001)
                {
                    float s = _SpeckleScale;
                    float nBig = vnoise(puv * s * 0.32 + seedOff * 1.3);   // mineral patches
                    float nLight = vnoise(puv * s + seedOff * 2.1);        // light flecks
                    float nDark = vnoise(puv * s * 1.7 + 31.7 + seedOff);  // dark flecks
                    float nFine = vnoise(puv * s * 3.1 + 57.3 + seedOff);  // fine grain
                    col *= 0.92 + 0.16 * nBig;
                    float hi = lerp(0.90, 0.72, _SpeckleContrast);
                    float lo = lerp(0.10, 0.28, _SpeckleContrast);
                    float lightM = smoothstep(hi, hi + 0.08, nLight) * _SpeckleAmount;
                    float darkM = smoothstep(lo, lo - 0.08, nDark) * _SpeckleAmount;
                    col = lerp(col, _SpeckleLight.rgb * (0.85 + 0.30 * nFine), lightM);
                    col = lerp(col, _SpeckleDark.rgb * (0.80 + 0.40 * nFine), darkM);
                    col *= 1.0 + (nFine - 0.5) * 0.14 * _SpeckleAmount;
                    speckH = lightM - darkM;
                }
                if (_MicaGlint > 0.001)
                {
                    float nMica = vnoise(puv * _SpeckleScale * 3.7 + 91.7 + seedOff);
                    micaMask = smoothstep(0.965, 0.995, nMica) * _MicaGlint;
                }
                return col;
            }

            // Combined stone colour + small height value for one plane.
            float3 StoneColor(float2 puv, float seedOff, out float hgt, out float micaMask)
            {
                if (_StoneType > 0.5)
                    return GraniteColor(puv, seedOff, hgt, micaMask);
                float vh; float3 c = MarbleColor(puv, seedOff, vh);
                hgt = vh * 0.15; micaMask = 0.0;
                return c;
            }

            float4 frag(Varyings i) : SV_Target
            {
                UNITY_SETUP_INSTANCE_ID(i);
                UNITY_SETUP_STEREO_EYE_INDEX_POST_VERTEX(i);
                float3 geoN = normalize(i.worldNormal);
                float3 viewDir = normalize(GetWorldSpaceViewDir(i.worldPos));
                float seedOff = _Seed * 7.31;

                // Pattern coordinates in metres.
                float3 wpS = i.worldPos / max(_Scale, 0.001);
                float2 uvM = i.uv * _UVScale / max(_Scale, 0.001);

                // Albedo (+ height + mica) - triplanar blend or one UV tap.
                float3 albedo; float hC = 0.0; float micaM = 0.0;
                if (_UseTriplanar > 0.5)
                {
                    float3 w = pow(abs(geoN), _TriplanarSharpness);
                    w /= max(w.x + w.y + w.z, 1e-4);
                    float3 c = float3(0, 0, 0); float hh = 0.0; float mm = 0.0;
                    if (w.x > 0.01) { float th; float tm; c += StoneColor(wpS.zy, seedOff, th, tm) * w.x; hh += th * w.x; mm += tm * w.x; }
                    if (w.y > 0.01) { float th; float tm; c += StoneColor(wpS.xz, seedOff, th, tm) * w.y; hh += th * w.y; mm += tm * w.y; }
                    if (w.z > 0.01) { float th; float tm; c += StoneColor(wpS.xy, seedOff, th, tm) * w.z; hh += th * w.z; mm += tm * w.z; }
                    albedo = c; hC = hh; micaM = mm;
                }
                else
                {
                    albedo = StoneColor(uvM, seedOff, hC, micaM);
                }

                // Faint honed normal variation from the height field on
                // the dominant projection plane. Low by design: polished
                // stone is nearly flat. Gated by _NormalStrength 0.
                float3 n = geoN;
                if (_NormalStrength > 0.001)
                {
                    float3 an = abs(geoN);
                    int axis = (an.y >= an.x && an.y >= an.z) ? 1 : ((an.x >= an.z) ? 0 : 2);
                    float2 dPuv; float3 t1; float3 t2;
                    if (axis == 1)      { dPuv = wpS.xz; t1 = float3(1, 0, 0); t2 = float3(0, 0, 1); }
                    else if (axis == 0) { dPuv = wpS.zy; t1 = float3(0, 0, 1); t2 = float3(0, 1, 0); }
                    else                { dPuv = wpS.xy; t1 = float3(1, 0, 0); t2 = float3(0, 1, 0); }
                    if (_UseTriplanar < 0.5) { dPuv = uvM; t1 = float3(1, 0, 0); t2 = float3(0, 1, 0); }
                    float e = 0.03; float thX; float tmX; float thY; float tmY;
                    StoneColor(dPuv + float2(e, 0), seedOff, thX, tmX);
                    StoneColor(dPuv + float2(0, e), seedOff, thY, tmY);
                    float3 grad = t1 * (thX - hC) + t2 * (thY - hC);
                    n = normalize(geoN - grad * _NormalStrength * 2.2);
                }

                // Lighting: URP main directional light + SH ambient.
                float4 shadowCoord = TransformWorldToShadowCoord(i.worldPos);
                Light mainLight = GetMainLight(shadowCoord);
                float ndl = saturate(dot(n, mainLight.direction));
                float3 amb = SampleSH(n);
                float3 col = albedo * (mainLight.color * ndl * mainLight.shadowAttenuation + amb);

                // Polished finish: Blinn specular + environment reflection
                // from the scene reflection probes / environment lighting.
                // Both scale with (1 - roughness): at roughness 1 the
                // stone is honed matte and neither term contributes.
                float polish = (1.0 - _Roughness);
                if (polish > 0.001)
                {
                    float3 hv = normalize(mainLight.direction + viewDir);
                    float specPow = lerp(18.0, 220.0, polish);
                    float spec = pow(saturate(dot(n, hv)), specPow) * polish * polish * 0.6;
                    col += mainLight.color * spec * mainLight.shadowAttenuation;
                    if (_ProbeAmount > 0.001)
                    {
                        float3 refl = reflect(-viewDir, n);
                        float3 probe = GlossyEnvironmentReflection(refl, _Roughness, 1.0);
                        float fres = pow(1.0 - saturate(dot(n, viewDir)), 3.0);
                        col += probe * _ProbeAmount * polish * (0.25 + 0.75 * fres)
                             * lerp(0.35, 1.0, polish);
                    }
                }

                // Mica glint: tiny flecks catching the light. Subtle and
                // view-dependent; fully gated by _MicaGlint 0 (the mask
                // is 0) and by the granite family being selected.
                if (micaM > 0.001)
                {
                    float3 hv2 = normalize(mainLight.direction + viewDir);
                    float glint = pow(saturate(dot(n, hv2)), 6.0);
                    col += float3(1.0, 0.98, 0.92) * micaM * glint * 0.8;
                }

                col = MixFog(col, i.fogFactor);
                return float4(col, 1.0);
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
            #pragma vertex ShadowPassVertex
            #pragma fragment ShadowPassFragment
            #pragma multi_compile_instancing
            #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Shadows.hlsl"

            float3 _LightDirection;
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
            Varyings ShadowPassVertex(Attributes v)
            {
                Varyings o;
                UNITY_SETUP_INSTANCE_ID(v);
                UNITY_TRANSFER_INSTANCE_ID(v, o);
                UNITY_INITIALIZE_VERTEX_OUTPUT_STEREO(o);
                float3 positionWS = TransformObjectToWorld(v.positionOS.xyz);
                float3 normalWS = TransformObjectToWorldNormal(v.normalOS);
                o.positionCS = TransformWorldToHClip(ApplyShadowBias(positionWS, normalWS, _LightDirection));
                #if UNITY_REVERSED_Z
                    o.positionCS.z = min(o.positionCS.z, UNITY_NEAR_CLIP_VALUE);
                #else
                    o.positionCS.z = max(o.positionCS.z, UNITY_NEAR_CLIP_VALUE);
                #endif
                return o;
            }
            float4 ShadowPassFragment(Varyings i) : SV_Target
            {
                UNITY_SETUP_INSTANCE_ID(i);
                UNITY_SETUP_STEREO_EYE_INDEX_POST_VERTEX(i);
                return float4(0, 0, 0, 0);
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
            #pragma vertex DepthPassVertex
            #pragma fragment DepthPassFragment
            #pragma multi_compile_instancing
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
            Varyings DepthPassVertex(Attributes v)
            {
                Varyings o;
                UNITY_SETUP_INSTANCE_ID(v);
                UNITY_TRANSFER_INSTANCE_ID(v, o);
                UNITY_INITIALIZE_VERTEX_OUTPUT_STEREO(o);
                o.positionCS = TransformObjectToHClip(v.positionOS.xyz);
                return o;
            }
            float4 DepthPassFragment(Varyings i) : SV_Target
            {
                UNITY_SETUP_INSTANCE_ID(i);
                UNITY_SETUP_STEREO_EYE_INDEX_POST_VERTEX(i);
                return float4(0, 0, 0, 0);
            }
            ENDHLSL
        }
    }
    FallBack Off
}
