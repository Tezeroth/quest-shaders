// Ground Fog - AltspaceVR / Unity 6000.3.21f1 / URP 17.4.0
// Creator SDK 4.0.46 (13 Dec 2026), standalone Quest assumed, Forward.
// Port of Quest/GroundFog (Unity 2022.3 Built-in RP). Same seamless
// mist volume, two modes in one shader:
//   Mode 0 Volume        - placed mist volume (graveyard/swamp/cave/dawn)
//   Mode 1 Seamless Floor - floor fog that dissolves into the floor with
//                           no hard clip or sharp edge at the intersection
// Same 22 properties, ranges, defaults, modes and presets; URP
// includes/HLSL syntax. 20 property lines are identical to the VRChat
// original; the last two are renamed/repurposed (see below).
//
// NO LIGHT VOLUMES IN ALTSPACE - READ THIS
// VRC Light Volumes (red.sim.lightvolumes) is a VRChat package. It
// does not exist in AltspaceVR, cannot be installed there, and this
// shader does not include it. The VRChat "Use Light Volumes" toggle
// and "Light Volume strength" are replaced here by "Use ambient
// tint" / "Ambient tint strength": when on, the fog colour is
// multiplied by the scene SH ambient (SampleSH up-vector, evaluated
// once in the vertex shader - it is uniform across the volume) using
// exactly the same tint maths the Light Volumes route used. What you
// lose versus VRChat: the tint no longer varies across the volume or
// from room to room inside one volume - one volume gets one ambient
// tint (from the scene ambient, or the baked light probe at the
// cube's centre if the renderer uses Blend Probes). Use separate
// volumes/materials per room if rooms need different tints. What you
// keep: with the toggle OFF (default) the fog is the original fixed
// colour, identical look to the VRChat version with Light Volumes
// off. There is no package to install either way.
//
// Put this material on a scaled Cube. The cube IS the fog volume:
// density is thickest at the cube's bottom face (sink it slightly
// below the floor) and thins exponentially with height above it.
// No GrabPass, no Scene Color, no Scene Depth / depth texture read,
// no opaque texture, no textures at all, no runtime scripts. One
// draw call per volume. Cost is transparent overdraw: the cube's
// faces are drawn with Cull Off (so the fog still works when a
// player walks inside the volume), which means up to two layers of
// fragments over the screen area the cube covers, each running the
// step loop below, in both eyes. Keep the volume no bigger than the
// area that needs fog, and keep Steps at 8 on Quest unless the
// volume is small on screen. A volume filling the whole screen at
// Steps 16 is the expensive case - avoid it.
//
// Optional, both OFF by default:
//   Performance mode - caps Quality steps at 6 and uses single-octave
//     noise. Cheaper; trade-off is more banding and simpler banks.
//   Use ambient tint - multiplies fog colour by scene SH ambient
//     (see above). No directional shading, no shadows on the fog,
//     point/spot lights do not affect it either way; match Fog
//     colour / Top glow colour / Brightness to your baked world, or
//     turn the tint on and retune strength (0 = untinted, 1 = full
//     ambient tint, 2 = exaggerated).
//
// Queue Transparent, Blend SrcAlpha OneMinusSrcAlpha, ZWrite Off,
// ZTest LEqual, Cull Off, single UniversalForward pass, no
// ShadowCaster/DepthOnly pass (original had neither; fog must never
// cast a cube shadow - leave Cast/Receive Shadows Off). No Stencil
// block: does not write passthrough stencil bit 128. Safe-level
// BS/Mobile restriction applies to other players' avatars/inventory,
// not world scene materials. Stereo macros are in this .shader file
// (Builder VR-shaders check reads it). Scene fog: the original
// applied NO fog and neither does this port - this volume IS fog;
// tint it with Fog colour instead of double-fogging it.
// Transparent sorting: put glass/water render queues after 3000 if
// they must draw over the fog, or accept the fog veiling them.
// Yaw rotation only. Tilting the volume tilts the height falloff.
// Output-identical early-outs and reuse: a segment wholly above
// the soft top (or, Seamless Floor, wholly at/below Floor level
// Y) discards
// before the loop; Maximum opacity below the existing 0.002
// visibility discard exits immediately; segment vectors and
// per-step optical depth are computed once and reused; Top glow
// accumulation is skipped only when Top glow amount is exactly 0
// (its mix is then exactly 0). No property, range, default,
// preset or mode is involved; half precision is limited to the
// ambient varying and fragment output, the rest is float. The
// quality-changing cheaper
// route remains the opt-in Performance mode above, default
// OFF. No frame-time gain is claimed: no measured before/after
// comparison against an earlier version is available.
// Verification: NOT compiled in Unity 6000.3.21f1, NOT Altspace
// Builder upload-validated, NOT Quest frame-time tested.
Shader "Altspace/Ground Fog"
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
        [Toggle(_GROUND_FOG_AMBIENT_TINT)] _UseAmbientTint ("Use ambient tint (scene SH ambient; replaces VRChat Light Volumes)", Float) = 0
        _AmbientTintStrength ("Ambient tint strength", Range(0, 2)) = 1
    }

    SubShader
    {
        Tags { "RenderType" = "Transparent" "Queue" = "Transparent" "RenderPipeline" = "UniversalPipeline" }
        LOD 100

        Pass
        {
            Name "UniversalForward"
            Tags { "LightMode" = "UniversalForward" }
            Blend SrcAlpha OneMinusSrcAlpha
            ZWrite Off
            ZTest LEqual
            Cull Off

            HLSLPROGRAM
            #pragma vertex vert
            #pragma fragment frag
            #pragma target 3.5
            // No fog/lightmap/probe/additional-light keywords: none
            // are read, matching the original. Instancing stays;
            // toggles are local features so only used combinations
            // compile. No Light Volumes keyword exists here.
            #pragma multi_compile_instancing
            #pragma shader_feature_local _GROUND_FOG_PERFORMANCE
            #pragma shader_feature_local _GROUND_FOG_AMBIENT_TINT
            #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Core.hlsl"
            // Lighting.hlsl: SampleSH() ambient for the optional
            // ambient tint only. No screen texture is read:
            // opaque/depth textures are OFF on Quest.
            #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Lighting.hlsl"

            CBUFFER_START(UnityPerMaterial)
                float _Mode;
                float _FloorLevel;
                float _FloorFade;
                float4 _FogColor;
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
                float4 _GlowColor;
                float _GlowAmount;
                float _MaxAlpha;
                float _Steps;
                float _PerformanceMode;
                float _UseAmbientTint;
                float _AmbientTintStrength;
            CBUFFER_END

            struct Attributes
            {
                float4 positionOS : POSITION;
                UNITY_VERTEX_INPUT_INSTANCE_ID
            };

            struct Varyings
            {
                float4 positionCS : SV_POSITION;
                float3 localPos : TEXCOORD0;
                // Constant across the cube: computed once per vertex
                // instead of once per fragment.
                float3 camLocal : TEXCOORD1;
                float3 boxScale : TEXCOORD2;
                // Scene SH ambient, uniform across the volume (the
                // Altspace fallback for VRChat Light Volumes).
                half3 ambientTint : TEXCOORD3;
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
                output.localPos = input.positionOS.xyz;
                output.camLocal = TransformWorldToObject(GetCameraPositionWS());
                output.boxScale = float3(
                    length(unity_ObjectToWorld._m00_m10_m20),
                    length(unity_ObjectToWorld._m01_m11_m21),
                    length(unity_ObjectToWorld._m02_m12_m22));
                #if defined(_GROUND_FOG_AMBIENT_TINT)
                    output.ambientTint = SampleSH(float3(0, 1, 0));
                #else
                    output.ambientTint = half3(1, 1, 1);
                #endif
                return output;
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

            half4 frag(Varyings input) : SV_Target
            {
                UNITY_SETUP_INSTANCE_ID(input);
                UNITY_SETUP_STEREO_EYE_INDEX_POST_VERTEX(input);
                if (_Density <= 0.0 || _MaxAlpha < 0.002) discard;

                // Ray in object-local space. The cube spans -0.5..0.5.
                float3 camLocal = input.camLocal;
                float3 rayLocal = input.localPos - camLocal;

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
                float3 enterWorld = TransformObjectToWorld(enterLocal);
                float3 exitWorld  = TransformObjectToWorld(exitLocal);
                float3 segLocal = exitLocal - enterLocal;
                float3 segWorld = exitWorld - enterWorld;
                float segLen = length(segWorld);
                if (segLen < 0.001) discard;

                // Upper-bound alpha: if even the thickest possible
                // fog along this segment is invisible, skip the loop.
                float noiseMax = lerp(1.0, 2.0, _NoiseAmount);
                if (1.0 - exp(-_Density * noiseMax * segLen) < 0.002)
                    discard;

                float scaleY = input.boxScale.y;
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
                // Exact-zero early-outs: height is linear along
                // the segment, so if both ends are at/above the
                // soft-top fade end every sample's density is
                // multiplied by zero; likewise a Seamless Floor
                // segment wholly at/below Floor level Y. Both
                // would integrate to alpha 0 and discard anyway.
                if (min(hEnter, hExit) >= topEdge0 + 1.0 / topInvRange)
                    discard;
                if (floorMode && max(hEnter, hExit) <= 0.0) discard;
                float invFloorFade = 1.0 / max(_FloorFade, 0.001);
                float invEdgeFade = 1.0 / max(_EdgeFade, 0.001);
                bool useEdgeFade = _EdgeFade > 0.001;
                bool useNoise = _NoiseAmount > 0.001;
                bool useGlow = _GlowAmount > 0.0;
                float2 boxScaleXZ = input.boxScale.xz;

                float ang = _DriftDirection * 0.01745329;
                float t = _Time.y;
                float2 noiseDrift = float2(cos(ang), sin(ang))
                    * (_DriftSpeed * t * _NoiseScale);
                float billowPhase = t * _BillowSpeed * 0.35;

                int steps = (int)_Steps;
                #if defined(_GROUND_FOG_PERFORMANCE)
                    steps = min(steps, 6);
                #endif
                float invSteps = 1.0 / steps;
                float dt = segLen * invSteps;
                float alpha = 0.0;
                float glowAcc = 0.0;

                // Jitter the start point per pixel to hide step banding.
                float jitter = hash21(input.positionCS.xy);
                float f0 = jitter * invSteps;
                float3 lp = lerp(enterLocal, exitLocal, f0);
                float3 wp = lerp(enterWorld, exitWorld, f0);
                float3 lpStep = segLocal * invSteps;
                float3 wpStep = segWorld * invSteps;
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
                        density *= 1.0 - softStep(topEdge0, topInvRange, h);

                        // Seamless floor intersection: density
                        // eases to zero over the last FloorFade
                        // metres above the floor, so where fog
                        // meets floor or pokes through objects
                        // there is no hard clip line - it dissolves
                        // into the surface while staying thickest
                        // just above floor level. Volume mode keeps
                        // full density to the (buried) box bottom.
                        if (floorMode)
                            density *= softStep(0.0, invFloorFade, h);

                        // Side edge fade in world metres from each
                        // wall, so the volume boundary dissolves
                        // instead of showing a vertical sheet edge.
                        if (useEdgeFade)
                        {
                            float2 edgeDist = (0.5 - abs(lp.xz))
                                * boxScaleXZ;
                            density *= softStep(0.0, invEdgeFade,
                                min(edgeDist.x, edgeDist.y));
                        }

                        // Skip the noise where the fog is already
                        // negligible; it cannot become visible.
                        float optical = density * dt;
                        if (optical > 0.0005)
                        {
                            // Patchiness: noise erodes the density
                            // into drifting banks and clearings.
                            if (useNoise)
                            {
                                float2 np = wp.xz * _NoiseScale
                                    - noiseDrift + wp.y * 0.55;
                                float n = fogNoise(np, billowPhase);
                                optical *= lerp(1.0, n * 2.0, _NoiseAmount);
                            }

                            float a = 1.0 - exp(-optical);
                            float w = (1.0 - alpha) * a;
                            alpha += w;
                            // Upper fog catches more light from
                            // above. Skipped only at Top glow
                            // amount exactly 0, where the final
                            // glow mix is exactly 0 either way.
                            if (useGlow)
                                glowAcc += w * saturate(h / glowDenom);
                            if (alpha > 0.995) break;
                        }
                    }
                    lp += lpStep;
                    wp += wpStep;
                    h += hStep;
                    if (expStarted) expTerm *= expRatio;
                }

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

                #if defined(_GROUND_FOG_AMBIENT_TINT)
                    // Altspace fallback for VRChat Light Volumes:
                    // scene SH ambient (uniform across the volume,
                    // evaluated in the vertex shader) with the same
                    // tint maths. No spatial variation inside one
                    // volume - separate volumes per room for
                    // different tints. Strength 0 = untinted.
                    if (_AmbientTintStrength > 0.001)
                    {
                        float3 tint = lerp(1.0, float3(input.ambientTint),
                            saturate(_AmbientTintStrength));
                        col *= tint * max(_AmbientTintStrength, 1.0);
                    }
                #endif

                return half4(half3(col), half(layerAlpha));
            }
            ENDHLSL
        }
    }
    FallBack Off
}
