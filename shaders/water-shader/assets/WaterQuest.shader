// ============================================================================
// Quest/Water - body-of-water surface shader for VRChat standalone Quest,
// Unity 2022.3 Built-in RP. Reflection-probe cubemap, no GrabPass, no depth
// texture. Shore factor: vertex colour R = depth (0 shore, 1 deep),
// G = foam mask; or UV.y if _UseUVShore is on (UV.y 0 = shore, 1 = deep,
// foam mask forced to 1 in that mode).
//
// AI IMPLEMENTATION NOTES (for an AI assistant working in the Unity project)
// ----------------------------------------------------------------------------
// This shader is ONLY the water surface. It has no physics, no audio and no
// underwater post effect. If the user asks for those, add them as separate
// pieces; do not try to put them in this shader:
//
// 1. UNDERWATER VISION (head under surface -> blue/green murky view)
//    - Detect submersion in Udon: compare the local player's head tracking
//      position (VRCPlayerApi.GetTrackingData(VRCPlayerApi.TrackingDataType.Head))
//      Y against the water surface world Y each frame, or use a trigger
//      volume covering the water body. Head-Y comparison is more robust.
//    - Apply the tint with a fullscreen quad parented to the head/camera at
//      near-plane distance with a simple transparent blue-green material
//      (depth test off, render queue very late), OR a fog change to dense
//      blue-green fog while submerged if the current Udon exposure allows
//      changing fog settings - check before relying on it. The quad gives
//      a flat tint and needs no fog access.
//      Do NOT use GrabPass, depth texture or post-processing stack -
//      not available/safe for VRChat Quest worlds.
//    - Fade the tint/fog density in over ~0.2s to avoid a hard pop, and
//      restore the original fog settings exactly on exit.
//    - Also consider: surface seen from below should still render
//      (this shader is Cull Off, so it does).
//
// 2. CAUSTICS ON THE BOTTOM (pool/lake bed)
//    - Caustics belong on the BED material, not this surface shader.
//      Add a second cheap shader (or a triplanar-ish world-XZ projected
//      additive pass) on the bed geometry: two scrolling voronoi/noise
//      layers multiplied, sharpened with pow(), added as emissive.
//      Match _CausticScale/_CausticSpeed direction to this surface so the
//      bed pattern moves consistently with the waves above.
//    - Keep it one extra pass, no textures required. Measure on Quest
//      before changing precision anywhere; do not blanket-convert.
//
// 3. MUFFLED AUDIO UNDERWATER
//    - A shader cannot affect audio. In Udon, on submersion toggle an
//      AudioLowPassFilter (cutoff ~500-800 Hz) on the relevant AudioSources
//      or an AudioMixer snapshot with lowpass + slight volume drop, and
//      restore on exit. VRChat: check current Udon exposure of audio
//      filters/mixers before promising; if not exposed, use per-source
//      volume/pitch changes only, or a separate muffled ambient loop
//      crossfaded in while submerged.
//    - Trigger from the same submersion check as (1) so sight and sound
//      change together.
//
// 4. WADING / SWIMMING PHYSICS
//    - Separate again: trigger volume + Udon to change player walk speed /
//      gravity (VRCPlayerApi.SetWalkSpeed, SetGravityStrength) while inside,
//      restore on exit. Splash particles optional, keep counts tiny on Quest.
//
// SETUP SUMMARY (full guide on the download page; this file is the
// only download - no README is bundled)
// - Geometry: subdivided plane over the water (vertex waves need vertices):
//   0.5-1 m grid near shore/players, 2-4 m far, 1-2 m for Open sea swell.
//   A Unity Plane scaled up to cover a large lake will be coarser than
//   this; use a subdivided mesh sized to the area. Keep plane only as
//   large as visible water (transparent overdraw). Pivot anywhere; waves
//   and detail are computed from world XZ, shore factor is the contract
//   that matters (above).
// - Reflection probe: centred over water, 1-2 m above surface, box covering
//   area, baked (Quest-safe). Renderer Reflection Probes setting must let
//   the probe affect the mesh. Without a probe affecting the mesh,
//   unity_SpecCube0 falls back to the scene default reflection; or use
//   _UseCustomCube. Sun glints read _WorldSpaceLightPos0, i.e. they assume
//   a directional light is the main light.
// - Material Queue Transparent, ZWrite Off, Cull Off (set in shader).
// - Quest cost: transparent overdraw over bed + fragment detail; limit
//   water screen coverage, do not stack multiple water planes.
// - Troubleshooting: no shore foam = vertex colours unpainted (white =
//   deep everywhere); flat waves = mesh not subdivided; wrong reflection
//   = probe unbaked/not affecting mesh; tiling = detail scale too large
//   for the preset (higher _DetailScale = finer, more repetitive detail)
//   (Open sea detail 0.22 / wave 0.30 / height 0.9 m).
//
// PERFORMANCE (optimisation pass; default look/behaviour unchanged by
// design, baseline test on Quest still pending - if the default look
// differs from before this pass, treat this pass as the suspect)
// - Output-identical early-outs: foam noise is skipped where it must
//   contribute 0 (deep water with no crest foam, Shore foam 0, or foam
//   mask 0); caustics skipped in deep water / at 0; detail skipped when
//   Detail chop or Detail normal strength is 0; sparkle noise skipped
//   when Sparkle is 0; glints skipped when Sun glint is 0; the cubemap
//   sample skipped when Reflection strength is 0; the flow offset
//   skipped when Flow strength is 0; vertex waves skipped
//   when Wave height is 0. pow(x,64) and pow(x,3) became multiplies
//   (same maths, floating-point rounding may differ in the last bits).
//   Branches are on uniforms or the interpolated shore factor; whether
//   Adreno predicates or truly skips them is a frame-time measurement,
//   not a claim made here.
// - Opt-in only, both default OFF (keyword-gated, code excluded at
//   compile time): _CheapDetail drops the two finest detail layers
//   (5 -> 3); _SkipSparkleNoise replaces the sparkle noise with the
//   constant 0.5, which makes the glint factor exactly 1 (no animated
//   breakup; average brightness may differ slightly from the noise). Two shader_feature_local toggles
//   = up to 4 variant combinations (plus fog variants); unused
//   shader_feature variants are stripped from the build, so only
//   combinations actually used by materials in the build are kept.
// - No existing precision was changed and nothing was demoted to
//   half/fixed in this pass; the new early-out locals use half only
//   where the value they replace already was half. Changing precision
//   is instance-specific and opt-in only, never blanket.
// - Existing toggles (_UseCustomCube, _UseUVShore) were NOT converted
//   to keywords: existing materials would not have the keyword set
//   until re-toggled in the Inspector, which would silently change
//   their behaviour. They stay uniform branches.
//
// Verification status: NOT compiled in Unity 2022.3, NOT frame-time tested
// on Quest 3 at time of writing. Check console on import.
// ============================================================================
Shader "Quest/Water"
{
    Properties
    {
        [Header(Waves)]
        _WaveHeight ("Wave height (m)", Range(0,1.5)) = 0.12
        _WaveScale ("Wave scale", Range(0.12,3)) = 0.62
        _WaveSpeed ("Wave speed", Range(0,2)) = 1
        _WindDir ("Wind direction (XY)", Vector) = (1,0.35,0,0)
        _Chop ("Detail chop", Range(0,2)) = 0.7
        _DetailScale ("Detail scale", Range(0.08,4)) = 0.85
        [Header(Flow)]
        _FlowDir ("Flow direction (XY)", Vector) = (1,0,0,0)
        _FlowStrength ("Flow strength", Range(0,2)) = 0
        [Header(Colour and depth)]
        _ShallowColor ("Shallow colour", Color) = (0.16,0.55,0.55,1)
        _DeepColor ("Deep colour", Color) = (0.015,0.13,0.22,1)
        _Clarity ("Clarity (lower = clearer)", Range(0,1)) = 0.55
        _DepthRange ("Depth range", Range(0.2,3)) = 1
        [Header(Reflection and sun)]
        _ReflectionStrength ("Reflection strength", Range(0,2)) = 1
        _Roughness ("Reflection roughness", Range(0,1)) = 0.12
        _SunGlint ("Sun glint", Range(0,4)) = 1.6
        [Toggle] _UseCustomCube ("Use custom cubemap", Float) = 0
        _EnvCube ("Custom cubemap (optional)", Cube) = "" {}
        [Header(Foam and caustics)]
        _FoamAmount ("Shore foam", Range(0,2)) = 1
        _FoamWidth ("Foam width", Range(0.02,0.6)) = 0.16
        _CrestFoam ("Crest foam (sea)", Range(0,1)) = 0
        _Caustics ("Shallow caustic fake", Range(0,1)) = 0.35
        [Header(Shore factor source)]
        [Toggle] _UseUVShore ("Use UV.y as shore factor (else vertex colour)", Float) = 0
        [Header(Extra look controls)]
        _Opacity ("Overall opacity", Range(0,1)) = 1
        _WaveSteepness ("Wave steepness (pinch)", Range(0,1.5)) = 0.55
        _DetailStrength ("Detail normal strength", Range(0,2)) = 1
        _DetailScroll ("Detail scroll speed", Range(0,3)) = 1
        _FresnelPower ("Fresnel power", Range(1,8)) = 5
        _FresnelStrength ("Fresnel strength", Range(0,2)) = 1
        _Distortion ("Reflection distortion", Range(0,2)) = 1
        _SunPower ("Sun glint power", Range(30,1500)) = 720
        _SunColor ("Sun colour", Color) = (1,0.88,0.66,1)
        _Sparkle ("Sparkle", Range(0,2)) = 1
        _FoamSpeed ("Foam speed", Range(0,3)) = 1
        _FoamColor ("Foam colour", Color) = (0.96,0.98,0.99,1)
        _FoamThreshold ("Foam threshold", Range(0,1)) = 0.42
        _EdgeSoftness ("Foam edge softness", Range(0.01,0.6)) = 0.36
        _ShoreFade ("Shore alpha fade", Range(0,1)) = 0.25
        _CausticScale ("Caustic scale", Range(0.3,4)) = 0.8
        _CausticSpeed ("Caustic speed", Range(0,3)) = 1
        _Murkiness ("Murkiness", Range(0,1)) = 0.25
        _Absorption ("Absorption", Range(0,2)) = 1
        [Header(Performance opt in)]
        [Toggle(_WATER_CHEAP_DETAIL)] _CheapDetail ("Cheap detail - 3 layers (opt-in)", Float) = 0
        [Toggle(_WATER_SKIP_SPARKLE_NOISE)] _SkipSparkleNoise ("Skip sparkle noise (opt-in)", Float) = 0
    }
    SubShader
    {
        Tags { "RenderType"="Transparent" "Queue"="Transparent" }
        LOD 100
        Blend SrcAlpha OneMinusSrcAlpha
        ZWrite Off
        Cull Off

        Pass
        {
            CGPROGRAM
            #pragma vertex vert
            #pragma fragment frag
            #pragma target 3.0
            #pragma multi_compile_fog
            #pragma shader_feature_local _WATER_CHEAP_DETAIL
            #pragma shader_feature_local _WATER_SKIP_SPARKLE_NOISE
            #include "UnityCG.cginc"

            half _WaveHeight,_WaveScale,_WaveSpeed,_Chop,_DetailScale;
            half _FlowStrength,_Clarity,_DepthRange,_ReflectionStrength,_Roughness,_SunGlint;
            half _FoamAmount,_FoamWidth,_CrestFoam,_Caustics,_UseCustomCube,_UseUVShore;
            half _Opacity,_WaveSteepness,_DetailStrength,_DetailScroll,_FresnelPower,_FresnelStrength;
            half _Distortion,_SunPower,_Sparkle,_FoamSpeed,_FoamThreshold,_EdgeSoftness,_ShoreFade;
            half _CausticScale,_CausticSpeed,_Murkiness,_Absorption;
            float4 _WindDir,_FlowDir;
            fixed4 _ShallowColor,_DeepColor,_SunColor,_FoamColor;
            samplerCUBE _EnvCube;

            struct appdata
            {
                float4 vertex : POSITION;
                float2 uv : TEXCOORD0;
                float4 color : COLOR;
            };
            struct v2f
            {
                float4 pos : SV_POSITION;
                float3 worldPos : TEXCOORD0;
                half3 normal : TEXCOORD1;
                half4 shore : TEXCOORD2; // x depth factor, y foam mask, z crest, w uv.y
                UNITY_FOG_COORDS(3)
            };

            // Low-frequency domain warp: bends crests/noise cells so nothing
            // tiles in straight repeating rows. Irrational frequency ratios.
            float2 warpField(float2 p, float t)
            {
                return float2(
                    sin(dot(p, float2(0.23,0.41)) + t*0.21) + 0.6*sin(dot(p, float2(-0.53,0.17)) - t*0.13),
                    sin(dot(p, float2(-0.37,0.29)) - t*0.17) + 0.6*sin(dot(p, float2(0.19,-0.61)) + t*0.11));
            }

            // One Gerstner-lite wave: returns height, accumulates xz pinch + gradient.
            float wave(float2 p, float2 dir, float freq, float speed, float amp,
                       float steep, inout float2 pinch, inout float2 grad)
            {
                float phase = dot(dir, p) * freq + _Time.y * speed;
                float s = sin(phase), c = cos(phase);
                pinch += dir * (steep * amp * c);
                grad  += dir * (freq * amp * c);
                return amp * s;
            }

            v2f vert(appdata v)
            {
                v2f o;
                float3 wp = mul(unity_ObjectToWorld, v.vertex).xyz;
                float2 p = wp.xz;
                float2 wind = normalize(_WindDir.xy + float2(0.0001,0));
                float2 d1 = wind;
                float2 d2 = normalize(wind * float2(0.62,-1.31) + float2(0.37,0.53));
                float2 d3 = normalize(wind * float2(-1.13,0.71) + float2(-0.61,0.29));
                float2 d4 = normalize(wind * float2(0.83,0.97) + float2(-0.29,-0.71));
                float amp = _WaveHeight;
                float2 pinch = 0, grad = 0;
                float h = 0;
                // Wave height 0 => every wave term is 0, crest stays 0.5:
                // skipping is output-identical.
                if (amp != 0.0)
                {
                    // Domain-warped sample point: crests curve, no straight tiling.
                    float2 wp2 = p + warpField(p, _Time.y * _WaveSpeed) * (0.28 / max(_WaveScale, 0.25));
                    h += wave(wp2, d4, 0.29*_WaveScale, 0.67*_WaveSpeed, amp*0.26, _WaveSteepness, pinch, grad);
                    h += wave(wp2, d1, 0.55*_WaveScale, 1.05*_WaveSpeed, amp*0.38, _WaveSteepness, pinch, grad);
                    h += wave(wp2, d2, 1.13*_WaveScale, 1.47*_WaveSpeed, amp*0.24, _WaveSteepness*0.82, pinch, grad);
                    h += wave(wp2, d3, 2.39*_WaveScale, 2.11*_WaveSpeed, amp*0.12, _WaveSteepness*0.64, pinch, grad);
                    wp.xz += pinch;
                    wp.y  += h;
                }
                o.worldPos = wp;
                o.normal = normalize(half3(-grad.x, 1.0, -grad.y));
                float depthF = (_UseUVShore > 0.5) ? v.uv.y : v.color.r;
                float foamMask = (_UseUVShore > 0.5) ? 1.0 : v.color.g;
                float crest = saturate(h / max(amp, 0.001) * 0.5 + 0.5);
                o.shore = half4(saturate(depthF), foamMask, crest, v.uv.y);
                o.pos = UnityWorldToClipPos(wp);
                UNITY_TRANSFER_FOG(o, o.pos);
                return o;
            }

            half hash12(half2 p)
            {
                half3 p3 = frac(half3(p.xyx) * 0.1031);
                p3 += dot(p3, p3.yzx + 33.33);
                return frac((p3.x + p3.y) * p3.z);
            }
            half vnoise(half2 p)
            {
                half2 i = floor(p), f = frac(p);
                f = f*f*(3.0-2.0*f);
                return lerp(lerp(hash12(i), hash12(i+half2(1,0)), f.x),
                            lerp(hash12(i+half2(0,1)), hash12(i+half2(1,1)), f.x), f.y);
            }

            // One detail layer: phase modulated by the perpendicular
            // coordinate, so crests curve instead of running as stripes.
            half2 detailLayer(float2 q, float2 d, float freq, float amp, float t, float speed)
            {
                float ph = dot(q, d) * freq + sin(dot(q, float2(-d.y, d.x)) * freq * 0.37 + t*0.71) * 1.15 + t*speed;
                return half2(d * (cos(ph) * amp));
            }

            // Detail normal gradient: 5 warped, rotated layers at irrational
            // frequency ratios. Fine layers fade with distance (scaled by
            // detail size, so large Open-sea detail survives) to kill moire.
            half2 detailGrad(float2 p, float t, float dist)
            {
                float2 q = p * _DetailScale + warpField(p, t) * (1.35 * clamp(_DetailScale * 1.8, 0.35, 1.0));
                half2 g = 0;
                g += detailLayer(q, float2( 0.71, 0.70), 0.83, 0.34, t, 0.71);
                g += detailLayer(q, float2( 0.94, 0.34), 1.73, 0.52, t, 1.13);
                g += detailLayer(q, float2(-0.42, 0.91), 2.87, 0.38, t, 1.61);
                #ifndef _WATER_CHEAP_DETAIL
                // Opt-in cheap detail drops these two finest layers. Their
                // distance fade shrinks their amplitude, never their cost.
                half fade3 = 1.0 / (1.0 + dist * 0.055 * _DetailScale);
                half fade4 = 1.0 / (1.0 + dist * 0.13 * _DetailScale);
                g += detailLayer(q, float2( 0.58,-0.81), 4.71, 0.24 * fade3, t, 2.17);
                g += detailLayer(q, float2(-0.97,-0.24), 7.63, 0.13 * fade4, t, 2.83);
                #endif
                return g;
            }

            half3 envSample(half3 dir, half lod)
            {
                if (_UseCustomCube > 0.5) return texCUBElod(_EnvCube, float4(dir, lod)).rgb;
                return DecodeHDR(UNITY_SAMPLE_TEXCUBE_LOD(unity_SpecCube0, dir, lod), unity_SpecCube0_HDR);
            }

            fixed4 frag(v2f i) : SV_Target
            {
                float t = _Time.y * _WaveSpeed;
                float2 p = i.worldPos.xz;
                if (_FlowStrength != 0.0)
                {
                    float2 flow = normalize(_FlowDir.xy + float2(0.0001,0));
                    p -= flow * (_Time.y * _FlowStrength * 0.6);
                }

                float camDist = length(_WorldSpaceCameraPos - i.worldPos);
                // Chop or detail strength 0 => dg is 0 either way.
                half2 dg = 0;
                if (_Chop != 0.0 && _DetailStrength != 0.0)
                    dg = detailGrad(p, t * _DetailScroll, camDist) * (_Chop * _DetailStrength * 0.16);
                half3 N = normalize(i.normal + half3(-dg.x, 0, -dg.y));
                half3 V = normalize(_WorldSpaceCameraPos - i.worldPos);
                half ndv = saturate(dot(N, V));

                // Schlick Fresnel, F0 = 0.02 for water.
                half fres = saturate((0.02 + 0.98 * pow(1.0 - ndv, _FresnelPower)) * _FresnelStrength);

                half depthF = saturate(i.shore.x * _DepthRange * (0.6 + _Absorption * 0.4));
                half3 body = lerp(_ShallowColor.rgb, _DeepColor.rgb, pow(depthF, 0.65));
                body = lerp(body, half3(0.10,0.16,0.10), _Murkiness * 0.45);

                // Reflection strength 0 => refl is 0; skip the cubemap sample.
                half3 refl = 0;
                if (_ReflectionStrength != 0.0)
                {
                    half3 R = reflect(-V, normalize(N + half3(-dg.x,0,-dg.y) * (_Distortion - 1.0)));
                    R.y = abs(R.y); // never sample below-horizon probe mud
                    refl = envSample(R, _Roughness * 6.0) * _ReflectionStrength;
                }

                // Sun glints: tight sparkle lobe + wide sheen.
                // Sun glint 0 => glint is 0. Sparkle 0 (or the opt-in skip
                // toggle) => spark 0.5 keeps the factor below at exactly 1.
                half glint = 0;
                if (_SunGlint != 0.0)
                {
                    half3 L = normalize(_WorldSpaceLightPos0.xyz);
                    half3 H = normalize(L + V);
                    half ndh = saturate(dot(N, H));
                    half spark = 0.5;
                    #ifndef _WATER_SKIP_SPARKLE_NOISE
                    if (_Sparkle != 0.0)
                        spark = smoothstep(0.55, 0.95, vnoise(mul(float2x2(0.81,-0.59,0.59,0.81), p + warpField(p, t) * 0.3) * 17.3 + t * 2.1));
                    #endif
                    half ndh2 = ndh * ndh;
                    half ndh4 = ndh2 * ndh2;
                    half ndh8 = ndh4 * ndh4;
                    half ndh16 = ndh8 * ndh8;
                    half ndh32 = ndh16 * ndh16;
                    half ndh64 = ndh32 * ndh32; // pow(ndh, 64) as multiplies
                    glint = (pow(ndh, _SunPower) * 3.0 * (1.0 - _Sparkle * 0.5 + spark * _Sparkle) + ndh64 * 0.18) * _SunGlint;
                }

                // Shore foam: band at depthF ~ 0, noise-broken, lapping toward shore.
                // Outside the band with no crest foam (or Shore foam 0, or foam
                // mask 0) foam must come out 0, so skip both noise layers and
                // the warp there - that is most deep-water pixels. Note the
                // Open sea preset sets Crest foam above 0, which keeps the
                // noise running everywhere, as before.
                half foamBand = smoothstep(_FoamWidth, 0.0, depthF);
                half foam = 0;
                if (_FoamAmount != 0.0 && i.shore.y != 0.0 && (foamBand > 0.0 || _CrestFoam != 0.0))
                {
                    half lap = 0.5 + 0.5 * sin(t * 1.4 * _FoamSpeed - depthF * 42.0);
                    float2 fwp = p + warpField(p, t * _FoamSpeed) * 0.7;
                    half fn = vnoise(mul(float2x2(0.80,-0.60,0.60,0.80), fwp) * 2.17 + t * 0.22 * _FoamSpeed) * 0.65
                            + vnoise(mul(float2x2(0.36,0.93,-0.93,0.36), fwp) * 5.93 - t * 0.31 * _FoamSpeed) * 0.35;
                    foam = foamBand * smoothstep(_FoamThreshold, _FoamThreshold + _EdgeSoftness, fn + lap * 0.28 - foamBand * 0.18);
                    foam += _CrestFoam * smoothstep(0.72, 0.95, i.shore.z + fn * 0.14 - 0.07);
                    foam = saturate(foam * _FoamAmount * i.shore.y);
                }

                // Caustic fake, shallow band only. Deep water (depthF 1) or
                // Shallow caustic fake 0 => ca is 0; skip the warp and sines.
                half ca = 0;
                if (_Caustics != 0.0 && depthF < 1.0)
                {
                    float2 cp = (mul(float2x2(0.89,-0.45,0.45,0.89), p) + warpField(p, t * _CausticSpeed) * 0.55) * 2.3 * _CausticScale;
                    float ct = t * _CausticSpeed;
                    half caRaw = sin(cp.x*1.93 + ct*1.7 + sin(cp.y*1.71 - ct*1.3)*1.6)
                            * sin(cp.y*2.71 - ct*1.5 + sin(cp.x*1.37 + ct*1.1)*1.6);
                    half caSat = saturate(caRaw);
                    ca = caSat * caSat * caSat * _Caustics * (1.0 - depthF) * 0.35; // pow(x, 3)
                }

                half3 col = lerp(body, refl, saturate(fres * 1.35));
                col += _SunColor.rgb * glint * saturate(fres * 4.0);
                col += ca;
                col = lerp(col, _FoamColor.rgb, foam);

                half alpha = lerp(0.18, 0.97, saturate(depthF * _Clarity * 1.6 + fres));
                alpha = max(alpha, foam);
                alpha *= _Opacity * lerp(1.0 - _ShoreFade, 1.0, smoothstep(0.0, 0.12, depthF));
                alpha = saturate(alpha + _Murkiness * 0.25 * depthF);
                fixed4 outCol = fixed4(col, alpha);
                UNITY_APPLY_FOG(i.fogCoord, outCol);
                return outCol;
            }
            ENDCG
        }
    }
    FallBack Off
}
