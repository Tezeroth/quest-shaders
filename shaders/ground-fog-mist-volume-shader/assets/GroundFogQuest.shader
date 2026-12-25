// Ground Fog — Seamless Mist Volume
// Two modes in one shader:
//   Mode 0 Volume        — placed mist volume (graveyard/swamp/cave/dawn)
//   Mode 1 Seamless Floor — floor fog that dissolves into the floor with
//                           no hard clip or sharp edge at the intersection
// Target, exactly: stable Unity 2022.3.22f1, Built-in Render
// Pipeline, VRChat Worlds SDK 3.10.6, standalone Quest.
// No Unity 6, no URP/HDRP, no SDK beta. The only up-to-date item
// is the optional Light Volumes package (3.0.1 declares Unity
// 2022.3 or later, so it fits this stack).
// Shader name in Unity: Quest/GroundFog
//
// Put this material on a scaled Cube. The cube IS the fog volume:
// density is thickest at the cube's bottom face (sink it slightly
// below the floor) and thins exponentially with height above it.
// No GrabPass, no depth texture, no textures at all.
// One draw call. Cost is transparent overdraw: the cube's faces are
// drawn with Cull Off (so the fog still works when a player walks
// inside the volume), which means up to two layers of fragments over
// the screen area the cube covers, each running the step loop below.
// Keep the volume no bigger than the area that needs fog, and keep
// Steps at 8 on Quest unless the volume is small on screen.
//
// Optional, both OFF by default:
//   Performance mode — caps Quality steps at 6 and uses single-octave
//     noise. Cheaper; trade-off is more banding and simpler banks.
//   Use Light Volumes — tints the fog with the ambient (L0) light
//     from VRC Light Volumes (red.sim.lightvolumes), sampled ONCE per
//     fragment at the fog's alpha-weighted centroid, never per step.
//     The include below is guarded by the material keyword, so with
//     the toggle off this shader compiles and runs with NO Light
//     Volumes package in the project and the original untinted look.
//     Only turn the toggle on after installing the package
//     (checked against red.sim.lightvolumes 3.0.1, 15 Dec 2026;
//     LightVolumeSH_L0 is the documented ambient call for fog).
//     If the scene has no Light Volumes system, the fog falls back
//     to its untinted colour automatically.
//
// Optimisation pass 17 Dec 2026: identical-output gates only.
// Saturated fades (top / floor / side) are skipped where their
// smoothstep is exactly 0 or 1; glow accumulation is skipped at
// Top glow amount 0; Light Volume centroid accumulation is skipped
// at strength 0; drift trig is skipped when noise or drift is off;
// the segment's world delta is transformed once (3x3) instead of
// transforming both ends (4x4). No property, default, range or
// precision changed; no half precision added. Unity compilation
// and Quest frame time remain unverified — no gain is claimed.

Shader "Quest/GroundFog"
{
    Properties
    {
        [Enum(Volume,0,Seamless Floor,1)] _Mode ("Mode", Float) = 0
        _FloorLevel ("Floor level Y (Seamless Floor mode)", Float) = 0
        _FloorFade ("Floor intersection fade (m)", Range(0.01, 1)) = 0.18
        _FogColor ("Fog colour", Color) = (0.62, 0.68, 0.78, 1)
        _ColourShift ("Colour shift (hue sweep)", Range(0, 1)) = 0
        _Density ("Density", Range(0, 2)) = 0.55
        _Height ("Height falloff (metres)", Range(0.1, 4)) = 0.9
        _Softness ("Top softness", Range(0, 1)) = 0.6
        _EdgeFade ("Side edge fade (metres)", Range(0, 6)) = 2.5
        _NoiseScale ("Noise scale", Range(0.02, 1.5)) = 0.16
        _NoiseAmount ("Noise amount (patchiness)", Range(0, 1)) = 0.65
        _DriftDirection ("Drift direction (degrees)", Range(0, 360)) = 40
        _DriftSpeed ("Drift speed (m/s)", Range(0, 1.5)) = 0.12
        _BillowSpeed ("Billow speed", Range(0, 1)) = 0.25
        _Brightness ("Brightness", Range(0, 2)) = 1
        _GlowColor ("Top glow colour", Color) = (0.85, 0.9, 1, 1)
        _GlowAmount ("Top glow amount", Range(0, 1)) = 0.35
        _MaxAlpha ("Maximum opacity", Range(0.1, 1)) = 0.96
        _Steps ("Quality steps", Range(4, 16)) = 8
        [Toggle(_GROUND_FOG_PERFORMANCE)] _PerformanceMode ("Performance mode (steps capped at 6, simpler noise)", Float) = 0
        [Toggle(_GROUND_FOG_LIGHT_VOLUMES)] _UseLightVolumes ("Use Light Volumes (needs red.sim.lightvolumes package)", Float) = 0
        _LightVolumeStrength ("Light Volume strength", Range(0, 2)) = 1
    }

    SubShader
    {
        Tags { "RenderType" = "Transparent" "Queue" = "Transparent" "IgnoreProjector" = "True" }
        LOD 100

        Pass
        {
            Name "GroundFog"
            Tags { "LightMode" = "Always" }
            Blend SrcAlpha OneMinusSrcAlpha
            ZWrite Off
            ZTest LEqual
            Cull Off

            CGPROGRAM
            #pragma vertex vert
            #pragma fragment frag
            #pragma target 3.0
            #pragma multi_compile_instancing
            #pragma shader_feature_local _GROUND_FOG_PERFORMANCE
            #pragma shader_feature_local _GROUND_FOG_LIGHT_VOLUMES
            #include "UnityCG.cginc"
            #if defined(_GROUND_FOG_LIGHT_VOLUMES)
                // Guarded: only compiled when the material toggle is
                // on, so the shader works without the package.
                #include "Packages/red.sim.lightvolumes/Shaders/LightVolumes.cginc"
            #endif

            float _Mode;
            float _FloorLevel;
            float _FloorFade;
            fixed4 _FogColor;
            fixed4 _GlowColor;
            float _ColourShift;
            float _Density;
            float _Height;
            float _Softness;
            float _EdgeFade;
            float _NoiseScale;
            float _NoiseAmount;
            float _DriftDirection;
            float _DriftSpeed;
            float _BillowSpeed;
            float _Brightness;
            float _GlowAmount;
            float _MaxAlpha;
            float _Steps;
            float _LightVolumeStrength;

            struct appdata
            {
                float4 vertex : POSITION;
                UNITY_VERTEX_INPUT_INSTANCE_ID
            };

            struct v2f
            {
                float4 pos : SV_POSITION;
                float3 localPos : TEXCOORD0;
                // Constant across the cube: computed once per vertex
                // instead of once per fragment.
                float3 camLocal : TEXCOORD1;
                float3 boxScale : TEXCOORD2;
                UNITY_VERTEX_OUTPUT_STEREO
            };

            v2f vert(appdata v)
            {
                v2f o;
                UNITY_SETUP_INSTANCE_ID(v);
                UNITY_INITIALIZE_VERTEX_OUTPUT_STEREO(o);
                o.pos = UnityObjectToClipPos(v.vertex);
                o.localPos = v.vertex.xyz;
                o.camLocal = mul(unity_WorldToObject,
                    float4(_WorldSpaceCameraPos, 1)).xyz;
                o.boxScale = float3(
                    length(unity_ObjectToWorld._m00_m10_m20),
                    length(unity_ObjectToWorld._m01_m11_m21),
                    length(unity_ObjectToWorld._m02_m12_m22));
                return o;
            }

            // Hue rotation (YIQ-style matrix), angle in turns.
            float3 hueShift(float3 c, float turns)
            {
                float a = turns * 6.2831853;
                float ca = cos(a), sa = sin(a);
                float3x3 m = float3x3(
                    0.299 + 0.701 * ca + 0.168 * sa, 0.587 - 0.587 * ca + 0.330 * sa, 0.114 - 0.114 * ca - 0.500 * sa,
                    0.299 - 0.299 * ca - 0.328 * sa, 0.587 + 0.413 * ca + 0.035 * sa, 0.114 - 0.114 * ca + 0.292 * sa,
                    0.299 - 0.299 * ca + 0.500 * sa, 0.587 - 0.587 * ca - 0.330 * sa, 0.114 + 0.886 * ca - 0.168 * sa);
                return saturate(mul(m, c));
            }

            float hash21(float2 p)
            {
                p = frac(p * float2(123.34, 456.21));
                p += dot(p, p + 45.32);
                return frac(p.x * p.y);
            }

            float valueNoise(float2 p)
            {
                float2 i = floor(p);
                float2 f = frac(p);
                float2 u = f * f * (3.0 - 2.0 * f);
                float a = hash21(i);
                float b = hash21(i + float2(1, 0));
                float c = hash21(i + float2(0, 1));
                float d = hash21(i + float2(1, 1));
                return lerp(lerp(a, b, u.x), lerp(c, d, u.x), u.y);
            }

            // Drifting noise. The height term shears the pattern as
            // it rises so layers do not look extruded. Performance
            // mode drops the second octave (simpler banks).
            float fogNoise(float2 p, float billowPhase)
            {
                #if defined(_GROUND_FOG_PERFORMANCE)
                    return valueNoise(p);
                #else
                    return valueNoise(p) * 0.65
                         + valueNoise(p * 2.7 + 13.1 + billowPhase) * 0.35;
                #endif
            }

            // smoothstep with a precomputed reciprocal range.
            float softStep(float edge0, float invRange, float x)
            {
                float s = saturate((x - edge0) * invRange);
                return s * s * (3.0 - 2.0 * s);
            }

            fixed4 frag(v2f i) : SV_Target
            {
                UNITY_SETUP_STEREO_EYE_INDEX_POST_VERTEX(i);
                if (_Density <= 0.0) discard;

                // Ray in object-local space. The cube spans -0.5..0.5.
                float3 camLocal = i.camLocal;
                float3 rayLocal = i.localPos - camLocal;

                // Slab intersection with the unit cube.
                float3 inv = 1.0 / rayLocal;
                float3 t0s = (-0.5 - camLocal) * inv;
                float3 t1s = ( 0.5 - camLocal) * inv;
                float3 tmin3 = min(t0s, t1s);
                float3 tmax3 = max(t0s, t1s);
                float tEnter = max(max(tmin3.x, tmin3.y), tmin3.z);
                float tExit  = min(min(tmax3.x, tmax3.y), tmax3.z);
                tEnter = max(tEnter, 0.0); // camera inside the volume
                if (tExit <= tEnter) discard;

                // World-space length of the segment inside the box.
                float3 enterLocal = camLocal + rayLocal * tEnter;
                float3 exitLocal  = camLocal + rayLocal * tExit;
                float3 enterWorld = mul(unity_ObjectToWorld, float4(enterLocal, 1)).xyz;
                // Transform the segment delta once (3x3, no
                // translation) instead of both ends (4x4).
                float3 segWorld = mul((float3x3)unity_ObjectToWorld,
                    exitLocal - enterLocal);
                float3 exitWorld = enterWorld + segWorld;
                float segLen = length(segWorld);
                if (segLen < 0.001) discard;

                // Upper-bound alpha: if even the thickest possible
                // fog along this segment is invisible, skip the loop.
                float noiseMax = lerp(1.0, 2.0, _NoiseAmount);
                if (1.0 - exp(-_Density * noiseMax * segLen) < 0.002)
                    discard;

                float scaleY = i.boxScale.y;
                bool floorMode = _Mode > 0.5;
                float invHeight = 1.0 / max(_Height, 0.01);

                // Height above the floor line at both segment ends.
                // Volume mode measures from the box bottom; Seamless
                // Floor mode measures in world space from Floor
                // level Y, so one big slab can cover a whole map at
                // a true floor height. Height is linear along the
                // ray, so the exponential falloff is a geometric
                // progression: one exp() per fragment, then a
                // multiply per step instead of an exp() per step.
                float hEnter = floorMode ? (enterWorld.y - _FloorLevel)
                                         : (enterLocal.y + 0.5) * scaleY;
                float hExit  = floorMode ? (exitWorld.y - _FloorLevel)
                                         : (exitLocal.y + 0.5) * scaleY;

                // Soft-top fade range, hoisted out of the loop.
                float topEdge0, topInvRange, glowDenom;
                if (floorMode)
                {
                    topEdge0 = _Height * (2.0 + _Softness * 4.0);
                    topInvRange = 1.0 / max(_Height * (2.0 + _Softness * 2.0), 0.001);
                    glowDenom = max(_Height * 3.0, 0.01);
                }
                else
                {
                    topEdge0 = scaleY * (1.0 - _Softness * 0.9);
                    topInvRange = 1.0 / max(scaleY * _Softness * 0.9, 0.001);
                    glowDenom = max(scaleY, 0.01);
                }
                bool useEdgeFade = _EdgeFade > 0.001;
                bool useNoise = _NoiseAmount > 0.001;
                bool useGlow = _GlowAmount > 0.0;
                // Reciprocals only where the fade can act.
                float invFloorFade = 0.0;
                if (floorMode)
                    invFloorFade = 1.0 / max(_FloorFade, 0.001);
                float invEdgeFade = 0.0;
                if (useEdgeFade)
                    invEdgeFade = 1.0 / max(_EdgeFade, 0.001);

                float t = _Time.y;
                // Drift trig only when noise is on and actually
                // drifting; at Drift speed 0 the offset is exactly
                // the zero vector either way.
                float2 noiseDrift = 0.0;
                if (useNoise && _DriftSpeed > 0.0)
                {
                    float ang = _DriftDirection * 0.01745329;
                    noiseDrift = float2(cos(ang), sin(ang))
                        * (_DriftSpeed * t * _NoiseScale);
                }
                float billowPhase = useNoise ? t * _BillowSpeed * 0.35 : 0.0;

                int steps = (int)_Steps;
                #if defined(_GROUND_FOG_PERFORMANCE)
                    steps = min(steps, 6);
                #endif
                float invSteps = 1.0 / steps;
                float dt = segLen * invSteps;
                float alpha = 0.0;
                float glowAcc = 0.0;
                #if defined(_GROUND_FOG_LIGHT_VOLUMES)
                    float3 posAcc = 0.0;
                    // Same threshold as the tint gate below: at
                    // strength 0 the centroid is never used, so
                    // do not accumulate it per step.
                    bool useLV = _LightVolumeStrength > 0.001;
                #endif

                // Jitter the start point per pixel to hide step banding.
                float jitter = hash21(i.pos.xy);
                float f0 = jitter * invSteps;
                float3 lp = lerp(enterLocal, exitLocal, f0);
                float3 wp = lerp(enterWorld, exitWorld, f0);
                float3 lpStep = (exitLocal - enterLocal) * invSteps;
                float3 wpStep = (exitWorld - enterWorld) * invSteps;
                float h = lerp(hEnter, hExit, f0);
                float hStep = (hExit - hEnter) * invSteps;
                // Started lazily at the first above-floor sample so
                // a segment beginning far below the floor cannot
                // overflow the exponential.
                float expTerm = 0.0;
                bool expStarted = false;
                float expRatio = exp(-hStep * invHeight);

                [loop]
                for (int s = 0; s < 16; s++)
                {
                    if (s >= steps) break;
                    if (h >= 0.0)
                    {
                        if (!expStarted)
                        {
                            expTerm = exp(-h * invHeight);
                            expStarted = true;
                        }
                        // Exponential height falloff: thickest at floor.
                        float density = _Density * expTerm;

                        // Soft top: fade out before the box's top
                        // face so there is never a visible ceiling
                        // plane. Seamless Floor mode fades by
                        // height alone, no ceiling plane at all.
                        // Below the fade start the smoothstep is
                        // exactly 0; skip it there.
                        if (h > topEdge0)
                            density *= 1.0 - softStep(topEdge0, topInvRange, h);

                        // Seamless floor intersection: density
                        // eases to zero over the last FloorFade
                        // metres above the floor, so where fog
                        // meets floor or pokes through objects
                        // there is no hard clip line — it dissolves
                        // into the surface while staying thickest
                        // just above floor level. Volume mode keeps
                        // full density to the (buried) box bottom.
                        // Above the fade distance the smoothstep
                        // is exactly 1; skip it there.
                        if (floorMode && h < _FloorFade)
                            density *= softStep(0.0, invFloorFade, h);

                        // Side edge fade in world metres from each
                        // wall, so the volume boundary dissolves
                        // instead of showing a vertical sheet edge.
                        if (useEdgeFade)
                        {
                            float2 edgeDist = (0.5 - abs(lp.xz))
                                * i.boxScale.xz;
                            float minEdge = min(edgeDist.x, edgeDist.y);
                            // Beyond the fade distance the
                            // smoothstep is exactly 1; skip it.
                            if (minEdge < _EdgeFade)
                                density *= softStep(0.0, invEdgeFade,
                                    minEdge);
                        }

                        // Skip the noise where the fog is already
                        // negligible; it cannot become visible.
                        if (density * dt > 0.0005)
                        {
                            // Patchiness: noise erodes the density
                            // into drifting banks and clearings.
                            if (useNoise)
                            {
                                float2 np = wp.xz * _NoiseScale
                                    - noiseDrift + wp.y * 0.55;
                                float n = fogNoise(np, billowPhase);
                                density *= lerp(1.0, n * 2.0, _NoiseAmount);
                            }

                            float a = 1.0 - exp(-density * dt);
                            float w = (1.0 - alpha) * a;
                            alpha += w;
                            // Upper fog catches more light from above.
                            // At Top glow amount 0 the glow mix
                            // is exactly 0; skip accumulating it.
                            if (useGlow)
                                glowAcc += w * saturate(h / glowDenom);
                            #if defined(_GROUND_FOG_LIGHT_VOLUMES)
                                if (useLV) posAcc += w * wp;
                            #endif
                            if (alpha > 0.995) break;
                        }
                    }
                    lp += lpStep;
                    wp += wpStep;
                    h += hStep;
                    if (expStarted) expTerm *= expRatio;
                }

                #if defined(_GROUND_FOG_LIGHT_VOLUMES)
                    float3 lvSamplePos = float3(0.0, 0.0, 0.0);
                    if (useLV) lvSamplePos = posAcc / max(alpha, 0.001);
                #endif
                alpha = min(alpha, _MaxAlpha);
                if (alpha < 0.002) discard;

                // Cull Off draws front and back faces; where both
                // pass, two layers of this alpha compose back to the
                // integrated alpha. Where only one passes (an object
                // inside the volume occludes the far face, or the
                // camera is inside) the fog is slightly thinner,
                // which reads naturally.
                float layerAlpha = 1.0 - sqrt(1.0 - alpha);

                float3 col = _FogColor.rgb;
                float3 glow = _GlowColor.rgb;
                if (_ColourShift > 0.001)
                {
                    col = hueShift(col, _ColourShift);
                    glow = hueShift(glow, _ColourShift);
                }
                float glowMix = saturate(glowAcc / max(alpha, 0.001)) * _GlowAmount;
                col = lerp(col, glow, glowMix) * _Brightness;

                #if defined(_GROUND_FOG_LIGHT_VOLUMES)
                    // One ambient (L0) sample per fragment at the
                    // fog's alpha-weighted centroid — the cheapest
                    // Light Volumes call, and the one its docs
                    // recommend for volumetric fog. No Light
                    // Volumes system in the scene = untinted fog,
                    // exactly the original look.
                    if (useLV && LightVolumesEnabled() > 0.5)
                    {
                        float3 ambient = LightVolumeSH_L0(lvSamplePos);
                        float3 tint = lerp(1.0, ambient,
                            saturate(_LightVolumeStrength));
                        col *= tint * max(_LightVolumeStrength, 1.0);
                    }
                #endif

                return fixed4(col, layerAlpha);
            }
            ENDCG
        }
    }
    FallBack Off
}
