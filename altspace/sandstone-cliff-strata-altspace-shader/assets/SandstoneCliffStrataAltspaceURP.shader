// ============================================================================
// Altspace/SandstoneCliffStrata - layered sedimentary sandstone / cliff
// strata for AltspaceVR (SideQuest relaunch), Creator SDK 4.0.46,
// Unity 6000.3.21f1, Universal Render Pipeline 17.4.0, standalone Quest
// assumed. Hand-written URP ShaderLab/HLSL - NOT Built-in RP: a BIRP /
// surface shader renders pink in this SDK, and this file is NOT
// interchangeable with the VRChat Built-in version
// (Quest/SandstoneCliffStrata, Unity 2022.3.22f1 / BIRP / SDK 3.10.6).
//
// Fully procedural: no texture slots. Horizontal strata bands are computed
// from world-space height (Y, in metres): each band takes one of four palette
// colours, bands bend with a low-frequency warp and a tilt, boundaries are
// roughened by jitter, softer bands recess and harder bands protrude
// (differential erosion driving the lighting normal and the parallax offset),
// fine value-noise grain gives the sandstone tooth (no cellular / Voronoi
// pattern anywhere), dust settles on upward faces and ledges, and dark
// desert-varnish streaks run down steep faces.
//
// Projection: triplanar from world space by default (_UseTriplanar = 1), so
// the material works on cliff meshes, canyon walls and blocks with no UVs
// and no seams. Scale is in metres. Triplanar is world-anchored: STATIC
// geometry only - on a moving object the pattern would swim. UV mode
// (_UseTriplanar = 0) evaluates the pattern once from the mesh UVs; set
// _UVScale so UV units read as metres. Strata always follow world Y in both
// modes, so bands stay horizontal in UV mode too.
//
// Editing geometry: because the triplanar pattern is anchored to world
// space, raising, sculpting or extending a cliff mesh in Unity does NOT
// break the mapping - there are no UVs to break. The bands stay at the same
// world heights while the mesh moves through them; after a large height
// change, re-check that the band thickness still suits the mesh. In UV mode
// the pattern follows the UVs, so re-unwrapping changes the grain/dust
// placement (the strata bands themselves still follow world Y).
//
// Lighting: URP Forward - one main directional light, spherical-harmonic /
// light-probe ambient, a reflection-probe contribution gated by
// _ProbeAmount, plus up to 4 additional lights per object (diffuse only).
// No Scene Color / Scene Depth / opaque texture use, no GrabPass, no
// stencil tricks.
//
// Parallax: the same 3-step offset march as the Built-in version - it is
// plain maths on the dominant projection plane, so URP needs no change and
// there is no platform fallback difference. _ParallaxAmount 0 skips it.
//
// Cost: no textures are sampled; the cost is arithmetic. Value noise is
// evaluated per triplanar axis carrying weight (axes under 0.01 weight are
// skipped, so a flat top pays for one axis). Every expensive feature is
// gated by a uniform branch - at 0 / off its maths is skipped entirely:
// grain, boundary jitter detail, erosion relief, parallax, dust, varnish,
// mottling and the reflection probe. No keyword variants are used for the
// gates. All maths is full float precision; no half / fixed precision is
// used anywhere in this shader. Passes: UniversalForward + ShadowCaster +
// DepthOnly.
//
// Verification status: NOT compiled in Unity 6000.3.21f1, NOT uploaded to
// AltspaceVR, NOT frame-time tested on Quest, and both-eyes (single-pass
// instanced stereo) behaviour is NOT verified. Check the Console on import
// and profile in the headset.
// ============================================================================
Shader "Altspace/SandstoneCliffStrata"
{
    Properties
    {
        [Header(Band Colours)]
        _BandColorA ("Band colour A - buff", Color) = (0.780,0.620,0.420,1)
        _BandColorB ("Band colour B - ochre", Color) = (0.660,0.450,0.260,1)
        _BandColorC ("Band colour C - rust red", Color) = (0.560,0.290,0.190,1)
        _BandColorD ("Band colour D - pale grey-pink", Color) = (0.760,0.640,0.550,1)
        _DustColor ("Dust colour", Color) = (0.840,0.720,0.550,1)

        [Header(Strata)]
        _StrataScale ("Strata scale (bands per metre)", Range(0.2,4)) = 1.1
        _BandContrast ("Band contrast", Range(0,1)) = 0.65
        _ColorVariation ("Colour variation", Range(0,1)) = 0.55
        _WarpAmount ("Warp amount", Range(0,1)) = 0.45
        _StrataTilt ("Strata tilt (degrees)", Range(-15,15)) = 2
        _BoundaryJitter ("Boundary jitter", Range(0,1)) = 0.5

        [Header(Grain And Relief)]
        _GrainAmount ("Grain amount", Range(0,1)) = 0.6
        _GrainScale ("Grain scale (per metre)", Range(2,60)) = 28
        _ErosionAmount ("Erosion / relief amount", Range(0,1)) = 0.6
        _NormalStrength ("Normal strength", Range(0,2)) = 1
        _ParallaxAmount ("Parallax amount", Range(0,1)) = 0.35

        [Header(Slope Dressing)]
        _DustAmount ("Dust amount", Range(0,1)) = 0.45
        _VarnishStreaks ("Varnish streaks", Range(0,1)) = 0.35
        _MottleAmount ("Large-scale mottling", Range(0,1)) = 0.4
        _Roughness ("Roughness", Range(0,1)) = 0.92

        [Header(Projection)]
        [Toggle] _UseTriplanar ("Triplanar (off = UV mode)", Float) = 1
        _TriplanarSharpness ("Triplanar sharpness", Range(1,16)) = 6
        _UVScale ("UV scale (UV mode only)", Range(1,100)) = 20

        [Header(Light)]
        _ProbeAmount ("Reflection probe amount", Range(0,1)) = 0.15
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
            float4 _BandColorA, _BandColorB, _BandColorC, _BandColorD, _DustColor;
            float _StrataScale, _BandContrast, _ColorVariation, _WarpAmount, _StrataTilt, _BoundaryJitter;
            float _GrainAmount, _GrainScale, _ErosionAmount, _NormalStrength, _ParallaxAmount;
            float _DustAmount, _VarnishStreaks, _MottleAmount, _Roughness;
            float _UseTriplanar, _TriplanarSharpness, _UVScale;
            float _ProbeAmount, _Seed;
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
            #pragma multi_compile _ _MAIN_LIGHT_SHADOWS _MAIN_LIGHT_SHADOWS_CASCADE _MAIN_LIGHT_SHADOWS_SCREEN
            #pragma multi_compile _ _ADDITIONAL_LIGHTS_VERTEX _ADDITIONAL_LIGHTS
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
            float hash1(float n)
            {
                return frac(sin(n * 127.1) * 43758.5453123);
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
                return vnoise(p) * 0.667 + vnoise(p * 2.13 + 17.7) * 0.333;
            }

            // Strata coordinate for a world position: world Y bent by the
            // low-frequency warp and the tilt, in band units.
            float StrataCoord(float3 wp, float seedOff)
            {
                float warp = 0.0;
                if (_WarpAmount > 0.001)
                {
                    warp = (fbm2(wp.xz * 0.12 + wp.y * 0.07 + seedOff) - 0.5) * 2.8 * _WarpAmount;
                }
                float tiltOff = (wp.x * 0.8 + wp.z * 0.2) * (_StrataTilt * 0.0174533);
                return (wp.y + warp + tiltOff) * _StrataScale;
            }

            // Height field (roughly -0.09..0.09) for one projection plane:
            // differential erosion from the band index (soft bands recess,
            // hard bands stand proud), a recessed crease at each boundary,
            // plus fine grain. puv is the plane coordinate in metres.
            float HeightPlane(float2 puv, float3 wp, float seedOff)
            {
                float s = StrataCoord(wp, seedOff);
                if (_BoundaryJitter > 0.001)
                {
                    s += (vnoise(puv * 2.2 + s * 1.7 + seedOff) - 0.5) * _BoundaryJitter * 0.5;
                }
                float band = floor(s);
                float f = frac(s);
                float h = 0.0;
                if (_ErosionAmount > 0.001)
                {
                    float hardness = hash1(band * 3.71 + 11.3);
                    h += (hardness - 0.5) * 0.11 * _ErosionAmount;
                    float edge = smoothstep(0.0, 0.12, f) * smoothstep(1.0, 0.88, f);
                    h -= (1.0 - edge) * 0.035 * _ErosionAmount;
                }
                if (_GrainAmount > 0.001)
                {
                    h += (vnoise(puv * _GrainScale + seedOff * 1.3) - 0.5) * 0.018 * _GrainAmount;
                }
                return h;
            }

            // Full strata colour for one projection plane.
            float3 PlaneColor(float2 puv, float3 wp, float seedOff)
            {
                float s = StrataCoord(wp, seedOff);
                if (_BoundaryJitter > 0.001)
                {
                    s += (vnoise(puv * 2.2 + s * 1.7 + seedOff) - 0.5) * _BoundaryJitter * 0.5;
                }
                float band = floor(s);
                float f = frac(s);
                float br = hash1(band * 12.9898 + 4.7);

                float idx = band - 4.0 * floor(band / 4.0);
                float3 bandCol = _BandColorA.rgb;
                if (idx > 2.5) bandCol = _BandColorD.rgb;
                else if (idx > 1.5) bandCol = _BandColorC.rgb;
                else if (idx > 0.5) bandCol = _BandColorB.rgb;

                // Band contrast: pull every band toward the palette average
                // as contrast falls, so 0 reads as near-uniform rock.
                float3 avg = (_BandColorA.rgb + _BandColorB.rgb + _BandColorC.rgb + _BandColorD.rgb) * 0.25;
                float3 col = lerp(avg, bandCol, 0.30 + 0.70 * _BandContrast);

                // Per-band tint and variation along the band's length.
                if (_ColorVariation > 0.001)
                {
                    col *= lerp(1.0, 0.84 + 0.32 * br, _ColorVariation);
                    float along = vnoise(puv * 0.9 + band * 17.31 + seedOff);
                    col *= 1.0 + (along - 0.5) * 0.38 * _ColorVariation;
                }

                // Darker, slightly recessed crease right at each boundary.
                float edge = smoothstep(0.0, 0.12, f) * smoothstep(1.0, 0.88, f);
                col *= 0.84 + 0.16 * edge;

                // Fine sandstone grain (value noise only - never cellular).
                if (_GrainAmount > 0.001)
                {
                    float g1 = vnoise(puv * _GrainScale + seedOff * 1.3);
                    float g2 = vnoise(puv * _GrainScale * 2.7 + 31.7 + seedOff);
                    col *= 1.0 + ((g1 - 0.5) * 0.20 + (g2 - 0.5) * 0.10) * _GrainAmount;
                }

                // Large-scale mottling so no two metres look identical.
                if (_MottleAmount > 0.001)
                {
                    float mot = fbm2(puv * 0.045 + seedOff * 2.1);
                    col *= 1.0 + (mot - 0.5) * 0.30 * _MottleAmount;
                }
                return col;
            }

            float4 frag(Varyings i) : SV_Target
            {
                UNITY_SETUP_INSTANCE_ID(i);
                UNITY_SETUP_STEREO_EYE_INDEX_POST_VERTEX(i);
                float3 geoN = normalize(i.worldNormal);
                float3 viewDir = normalize(GetWorldSpaceViewDir(i.worldPos));
                float seedOff = _Seed * 7.31;

                // Dominant projection plane (for height, normal and POM).
                float3 an = abs(geoN);
                int axis = (an.y >= an.x && an.y >= an.z) ? 1 : ((an.x >= an.z) ? 0 : 2);
                float2 dPuv; float3 t1; float3 t2;
                if (axis == 1)      { dPuv = i.worldPos.xz; t1 = float3(1, 0, 0); t2 = float3(0, 0, 1); }
                else if (axis == 0) { dPuv = i.worldPos.zy; t1 = float3(0, 0, 1); t2 = float3(0, 1, 0); }
                else                { dPuv = i.worldPos.xy; t1 = float3(1, 0, 0); t2 = float3(0, 1, 0); }

                // Parallax (POM-style offset on the dominant plane, 3 steps):
                // shift the sampling position against the view direction by
                // the height field, so proud bands occlude recessed ones at
                // grazing angles. Gated: _ParallaxAmount 0 skips it fully.
                // Identical to the Built-in version - URP needs no change.
                float3 wpS = i.worldPos;
                float2 puvS = dPuv;
                if (_ParallaxAmount > 0.001)
                {
                    float2 vOff = float2(dot(viewDir, t1), dot(viewDir, t2));
                    float maxOff = _ParallaxAmount * 0.07;
                    float hC = HeightPlane(puvS, wpS, seedOff);
                    [unroll] for (int k = 0; k < 3; k++)
                    {
                        float2 off = vOff * (hC * 6.0) * maxOff;
                        puvS = dPuv - off;
                        wpS = i.worldPos - (t1 * off.x + t2 * off.y);
                        hC = HeightPlane(puvS, wpS, seedOff);
                    }
                }

                // Albedo: triplanar blend of the plane evaluations, or a
                // single UV evaluation. Strata follow world Y either way.
                float3 albedo;
                if (_UseTriplanar > 0.5)
                {
                    float3 w = pow(abs(geoN), _TriplanarSharpness);
                    w /= max(w.x + w.y + w.z, 1e-4);
                    float3 c = float3(0, 0, 0);
                    if (w.x > 0.01) c += PlaneColor(wpS.zy, wpS, seedOff) * w.x;
                    if (w.y > 0.01) c += PlaneColor(wpS.xz, wpS, seedOff) * w.y;
                    if (w.z > 0.01) c += PlaneColor(wpS.xy, wpS, seedOff) * w.z;
                    albedo = c;
                }
                else
                {
                    albedo = PlaneColor(i.uv * _UVScale, wpS, seedOff);
                }

                // Detail normal from the height-field gradient on the
                // dominant plane. Gated by erosion / grain via the height
                // field itself and by _NormalStrength 0.
                float3 n = geoN;
                float heightC = HeightPlane(puvS, wpS, seedOff);
                if (_NormalStrength > 0.001 && (_ErosionAmount > 0.001 || _GrainAmount > 0.001))
                {
                    float e = 0.22;
                    float hX = HeightPlane(puvS + float2(e, 0), wpS + t1 * e, seedOff);
                    float hY = HeightPlane(puvS + float2(0, e), wpS + t2 * e, seedOff);
                    float3 grad = t1 * (hX - heightC) + t2 * (hY - heightC);
                    n = normalize(geoN - grad * _NormalStrength * 14.0);
                }
                float ao = 0.82 + 0.18 * saturate(heightC * 6.0 + 0.5);

                // Dust: loose sand settles on upward faces and ledges.
                if (_DustAmount > 0.001)
                {
                    float dustN = 0.65 + 0.35 * vnoise(dPuv * 1.35 + seedOff * 3.7);
                    float dustM = smoothstep(0.45, 0.82, geoN.y) * dustN * _DustAmount;
                    float gD = vnoise(puvS * _GrainScale * 0.5 + seedOff);
                    albedo = lerp(albedo, _DustColor.rgb * (0.90 + 0.20 * gD), dustM * 0.85);
                    ao = lerp(ao, 1.0, dustM * 0.4);
                }

                // Desert varnish: dark streaks running down steep faces.
                if (_VarnishStreaks > 0.001)
                {
                    float streak = vnoise(float2((i.worldPos.x + i.worldPos.z) * 2.6, i.worldPos.y * 0.22) + seedOff);
                    float steep = 1.0 - smoothstep(0.30, 0.75, geoN.y);
                    float varnM = smoothstep(0.55, 0.85, streak) * steep * _VarnishStreaks;
                    albedo = lerp(albedo, float3(0.145, 0.105, 0.075), varnM * 0.55);
                }

                // Lighting: URP Forward - main directional light + SH /
                // light-probe ambient + reflection probe. Sandstone is
                // matte: the specular term is scaled by (1 - roughness)
                // squared, so at the default roughness of 0.92 there is
                // effectively no sheen.
                float4 shadowCoord = TransformWorldToShadowCoord(i.worldPos);
                Light mainLight = GetMainLight(shadowCoord);
                float ndl = saturate(dot(n, mainLight.direction));
                float3 amb = SampleSH(n);
                float3 col = albedo * (mainLight.color * ndl * mainLight.shadowAttenuation + amb) * ao;

                // Additional lights: diffuse only, capped at 4 per object
                // (Quest standalone Forward budget for this material).
                #if defined(_ADDITIONAL_LIGHTS)
                    uint addCount = GetAdditionalLightsCount();
                    uint addMax = min(addCount, 4u);
                    for (uint li = 0; li < addMax; li++)
                    {
                        Light addLight = GetAdditionalLight(li, i.worldPos);
                        float andl = saturate(dot(n, addLight.direction));
                        col += albedo * addLight.color * (andl * addLight.distanceAttenuation * addLight.shadowAttenuation) * ao;
                    }
                #endif

                float specAmt = (1.0 - _Roughness) * (1.0 - _Roughness);
                if (specAmt > 0.001)
                {
                    float3 hv = normalize(mainLight.direction + viewDir);
                    float spec = pow(saturate(dot(n, hv)), 24.0) * specAmt * 0.25;
                    col += mainLight.color * spec * mainLight.shadowAttenuation;
                }
                if (_ProbeAmount > 0.001)
                {
                    float3 refl = reflect(-viewDir, n);
                    float3 probe = GlossyEnvironmentReflection(refl, _Roughness, 1.0);
                    float fres = pow(1.0 - saturate(dot(n, viewDir)), 3.0);
                    col += probe * albedo * _ProbeAmount * (0.20 + 0.80 * fres) * (1.0 - _Roughness);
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
                return 0;
            }
            ENDHLSL
        }
    }
    FallBack Off
}
