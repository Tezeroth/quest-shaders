// ============================================================================
// Quest/RainFloor - wet floor overlay (puddles + rain ripples) for VRChat
// standalone Quest, Unity 2022.3 Built-in RP. Reflection-probe cubemap,
// no GrabPass, no depth texture. Single file, no textures needed.
//
// AI IMPLEMENTATION NOTES (for an AI assistant working in the Unity project)
// ----------------------------------------------------------------------------
// GEOMETRY FIRST
// - Keep your existing PBR floor (concrete/mud/cobble) exactly as is.
// - Create ONE flat plane/quad polygon covering only where rain falls,
//   laid 0.01-0.02 m ABOVE the floor surface. Closer z-fights at distance;
//   shader also sets Offset -1,-1. Pivot anywhere; no subdivision needed
//   (pattern is fragment/world-space). Delete its collider.
// - UV/vertex-colour contract: NONE. Pattern is computed from world-space
//   XZ in metres (1 unit = 1 m). _PuddleMinSize/_PuddleMaxSize (defaults
//   0.7/3.2) set the noise scales the mask is built from, not measured
//   puddle diameters; _RippleSize (default 0.11) scales ripple radius.
//   Floor must be roughly horizontal; slopes/steps need separate overlays
//   per level or puddles will float/clip.
//
// REFLECTION PROBE
// - Reflection Probe over the area, ~1-1.5 m above floor, bake it. 512
//   recommended, 256 minimum. Shader samples unity_SpecCube0, sharp in
//   puddles, blurred on damp ground, streak-bent for lamp reflections.
// - Without a baked probe affecting this renderer, unity_SpecCube0 falls
//   back to the scene default reflection, so puddles reflect that instead
//   of the local area. Optional _UseCustomCube override.
// - A baked probe will not reflect avatars/moving objects - expected; do not try
//   to fix with planar reflection (Quest fill-rate).
//
// MATERIAL / QUEUE
// - Material shader Quest/RainFloor. Queue Transparent-10 (renders before
//   most transparents, after opaque floor), ZWrite Off, Cull Back: overlay
//   normal must face UP or it is invisible from above.
//
// QUEST COST
// - Transparent overlay = extra fill over the floor beneath.
//   Keep overlay area to rain area only; do not cover the whole world.
//   Ripples bend reflection normals only (never grey rings) and fade with
//   distance (_DistanceFade) to stop grazing shimmer.
// - Early-outs skip only work whose result is multiplied by exactly zero
//   (beyond _DistanceFade, alpha 0, _Opacity 0, _ReflectionStrength 0,
//   _ImpactFlash 0, _Wetness 0, _SizeVariance 0, _StreakAmount 0), so
//   they do not change the rendered result. Three opt-in Performance
//   toggles (all default OFF = default look) trade quality for less
//   fragment work:
//   _PerfSingleRippleLayer skips the fine second ripple layer;
//   _PerfCheapPuddleNoise uses the large-scale puddle field only (Size
//   variance then has no effect) and reuses it for wetness variation;
//   _PerfNoMicroNoise skips the fine in-puddle surface disturbance.
//   Toggles are plain float uniforms, not shader_feature keywords, so they
//   add no shader variants. No half precision is used; maths stays float
//   (fixed4 output and _Tint). An earlier version of this shader was not
//   baseline-tested on Quest, so if copies are compared, a look
//   difference at defaults cannot be assumed to have been present in
//   that earlier version.
//
// PAIRING PIECES (separate from this shader)
// - Rain audio, splash particles (keep counts tiny), wet footprints,
//   slippery movement (Udon), dripping from roofs. None belongs here.
//
// TROUBLESHOOTING
// - Z-fighting/shimmer: raise overlay to 0.01-0.02 m above floor.
// - Invisible: normal facing down (Cull Back) or overlay under floor.
// - Puddles wrong size: world scale is not 1 unit = 1 m, retune sizes.
// - Wrong/dark puddle reflections: probe unbaked or not affecting this
//   renderer (scene default reflection instead).
//
// Verification status: NOT compiled in Unity 2022.3 and NOT frame-time
// tested on Quest 3. Check the Console on import.
// ============================================================================
Shader "Quest/RainFloor"
{
    Properties
    {
        _RainQuantity ("Rain quantity", Range(0,1)) = 0.75
        _RippleSize ("Ripple size (m)", Range(0.03,0.3)) = 0.11
        _RippleSpeed ("Ripple speed", Range(0.2,3)) = 1
        _RippleLife ("Ripple lifetime (s)", Range(0.3,3)) = 1.1
        _ImpactFlash ("Impact flash", Range(0,2)) = 0.7
        _PuddleCoverage ("Puddle coverage", Range(0,1)) = 0.60
        _PuddleMinSize ("Puddle min size (m)", Range(0.2,3)) = 0.7
        _PuddleMaxSize ("Puddle max size (m)", Range(0.5,8)) = 3.2
        _PuddleEdge ("Puddle edge softness", Range(0.01,0.6)) = 0.18
        _RandomSeed ("Random seed", Range(0,100)) = 7
        _SizeVariance ("Size variance", Range(0,1)) = 0.55
        _Wetness ("Wetness / darkening", Range(0,1)) = 0.75
        _ReflectionStrength ("Reflection strength", Range(0,2)) = 1
        _ReflectionBlur ("Reflection blur", Range(0,1)) = 0.35
        _StreakAmount ("Streak amount", Range(0,1)) = 0.55
        _FresnelPower ("Fresnel power", Range(0.5,6)) = 3
        _DistanceFade ("Distance fade (m)", Range(4,40)) = 18
        _Opacity ("Overall opacity", Range(0,1)) = 1
        [Toggle] _PerfSingleRippleLayer ("Performance: single ripple layer", Float) = 0
        [Toggle] _PerfCheapPuddleNoise ("Performance: cheaper puddle noise", Float) = 0
        [Toggle] _PerfNoMicroNoise ("Performance: no micro surface noise", Float) = 0
        [Toggle] _UseCustomCube ("Use custom cubemap", Float) = 0
        _EnvCube ("Custom cubemap (optional)", Cube) = "" {}
        _Tint ("Tint", Color) = (1,1,1,1)
    }
    SubShader
    {
        Tags { "RenderType"="Transparent" "Queue"="Transparent-10" }
        LOD 100
        Blend SrcAlpha OneMinusSrcAlpha
        ZWrite Off
        Cull Back
        Offset -1, -1

        Pass
        {
            CGPROGRAM
            #pragma vertex vert
            #pragma fragment frag
            #pragma target 3.0
            #include "UnityCG.cginc"

            float _RainQuantity,_RippleSize,_RippleSpeed,_RippleLife,_ImpactFlash;
            float _PuddleCoverage,_PuddleMinSize,_PuddleMaxSize,_PuddleEdge;
            float _RandomSeed,_SizeVariance,_Wetness,_ReflectionStrength;
            float _ReflectionBlur,_StreakAmount,_FresnelPower,_DistanceFade;
            float _Opacity,_UseCustomCube;
            float _PerfSingleRippleLayer,_PerfCheapPuddleNoise,_PerfNoMicroNoise;
            samplerCUBE _EnvCube;
            fixed4 _Tint;

            struct appdata { float4 vertex : POSITION; float3 normal : NORMAL; };
            struct v2f { float4 pos : SV_POSITION; float3 worldPos : TEXCOORD0; };

            v2f vert(appdata v)
            {
                v2f o;
                o.pos = UnityObjectToClipPos(v.vertex);
                o.worldPos = mul(unity_ObjectToWorld, v.vertex).xyz;
                return o;
            }

            float hash12(float2 p)
            {
                float3 p3 = frac(float3(p.xyx) * 0.1031);
                p3 += dot(p3, p3.yzx + 33.33);
                return frac((p3.x + p3.y) * p3.z);
            }
            float2 hash22(float2 p)
            {
                float n = hash12(p);
                return float2(n, hash12(p + n + 17.17));
            }
            float vnoise(float2 p)
            {
                float2 i = floor(p), f = frac(p); f = f*f*(3.0-2.0*f);
                return lerp(lerp(hash12(i), hash12(i+float2(1,0)), f.x),
                            lerp(hash12(i+float2(0,1)), hash12(i+float2(1,1)), f.x), f.y);
            }
            float fbm(float2 p)
            {
                float a = 0.55, s = 0.0;
                [unroll] for (int i = 0; i < 4; i++) { s += a*vnoise(p); p = p*2.13+11.7; a *= 0.5; }
                return s;
            }
            float3 envSample(float3 dir, float lod)
            {
                if (_UseCustomCube > 0.5) return texCUBElod(_EnvCube, float4(dir, lod)).rgb;
                return DecodeHDR(UNITY_SAMPLE_TEXCUBE_LOD(unity_SpecCube0, dir, lod), unity_SpecCube0_HDR);
            }

            // Expanding ripple rings in metres: xy = normal gradient, z = impact flash.
            // Rings perturb the reflection normal only; they are never drawn as grey circles.
            float3 rippleLayer(float2 xz, float cell, float seedOff, float t)
            {
                float2 id = floor(xz / cell);
                float3 acc = 0;
                [unroll] for (int j = -1; j <= 1; j++)
                [unroll] for (int i = -1; i <= 1; i++)
                {
                    float2 c = id + float2(i, j);
                    float2 rnd = hash22(c + seedOff + _RandomSeed * 13.7);
                    if (rnd.x > _RainQuantity) continue;
                    float2 centre = (c + 0.15 + rnd * 0.7) * cell;
                    float life = _RippleLife * lerp(0.7, 1.4, rnd.y);
                    float age = frac(t * _RippleSpeed / life + rnd.x * 9.31);
                    float maxR = _RippleSize * lerp(0.6, 1.6, rnd.y);
                    float radius = maxR * pow(age, 0.65);
                    float2 d = xz - centre;
                    float r = length(d);
                    if (r > maxR * 1.25 || r < 1e-4) continue;
                    float wave = sin((r - radius) * 260.0) * exp(-abs(r - radius) * 90.0);
                    float fade = (1.0-age)*(1.0-age) / sqrt(0.25 + r*8.0);
                    acc.xy += (d / r) * wave * fade * 0.55;
                    // Flash term is multiplied by _ImpactFlash later, so at
                    // exactly 0 these two exp() calls cannot affect output.
                    if (_ImpactFlash != 0.0)
                        acc.z = max(acc.z, exp(-r*r*900.0) * exp(-age*22.0));
                }
                return acc;
            }

            fixed4 frag(v2f i) : SV_Target
            {
                // Alpha 0 blends to the floor unchanged (SrcAlpha factor 0).
                if (_Opacity == 0.0) return fixed4(0.0, 0.0, 0.0, 0.0);
                float t = _Time.y;
                float2 xz = i.worldPos.xz; // world metres: 1 Unity unit = 1 m
                float3 viewDir = normalize(_WorldSpaceCameraPos - i.worldPos);
                float dist = distance(_WorldSpaceCameraPos, i.worldPos);

                // Puddle mask from size-range noise (metres). No height map:
                // overlay must work over any PBR floor material.
                float fLarge = fbm(xz / max(_PuddleMaxSize, 0.05) + _RandomSeed * 3.1);
                float field;
                if (_PerfCheapPuddleNoise > 0.5 || _SizeVariance == 0.0)
                {
                    // Opt-in cheap path; also exact at _SizeVariance 0, where
                    // lerp(fLarge, fSmall, 0) == fLarge and fSmall is unused.
                    field = fLarge;
                }
                else
                {
                    float fSmall = fbm(xz / max(_PuddleMinSize, 0.05) + _RandomSeed * 7.9 + 31.0);
                    field = lerp(fLarge, fSmall, _SizeVariance * 0.65);
                }
                float thr = 1.05 - _PuddleCoverage * 1.05;
                float puddle = smoothstep(thr, thr + _PuddleEdge, field);
                float wet;
                if (_Wetness == 0.0) wet = 0.0; // exact: 0 * anything finite
                else if (_PerfCheapPuddleNoise > 0.5) wet = _Wetness * (0.55 + 0.45 * fLarge);
                else wet = _Wetness * (0.55 + 0.45 * fbm(xz * 0.8 + _RandomSeed * 5.0));

                float alpha = _Opacity * saturate(max(wet * 0.85, puddle));
                // Alpha exactly 0 blends to the floor unchanged; skip the
                // ripple layers and cubemap sample for such pixels.
                if (alpha == 0.0) return fixed4(0.0, 0.0, 0.0, 0.0);

                float distFade = 1.0 - smoothstep(_DistanceFade * 0.55, _DistanceFade, dist);
                float waterMask = max(puddle, wet * 0.18);
                float3 rip = float3(0.0, 0.0, 0.0);
                float2 grad = float2(0.0, 0.0);
                // Beyond _DistanceFade distFade is exactly 0, so grad and the
                // impact-flash term below were both multiplied by 0; with
                // waterMask exactly 0, puddle is 0 too, so the same holds.
                // Skipping the layers in those cases is output-identical.
                if (distFade != 0.0 && waterMask != 0.0)
                {
                    rip = rippleLayer(xz, 0.34, 3.1, t);
                    if (_PerfSingleRippleLayer < 0.5)
                        rip += rippleLayer(xz * float2(0.94, 1.06) + float2(7.3, 2.9), 0.13, 17.7, t * 1.35) * 0.7;
                    grad = rip.xy * waterMask * distFade;
                    if (_PerfNoMicroNoise < 0.5 && puddle != 0.0 && _RainQuantity != 0.0)
                        grad += (float2(vnoise(xz*38.0 + t*1.7), vnoise(xz*38.0 - t*1.3 + 9.0)) - 0.5)
                                * 0.10 * puddle * _RainQuantity * distFade;
                }
                float3 n = normalize(float3(grad.x, 1.0, grad.y));

                // Reflection probe, mip blur by roughness, streak bend at grazing angles.
                // At _ReflectionStrength exactly 0 the sampled colour was
                // multiplied by 0, so skipping the cubemap sample is
                // output-identical for any finite probe/cubemap values.
                float3 reflCol = float3(0.0, 0.0, 0.0);
                float reflAmt = 0.0;
                if (_ReflectionStrength != 0.0)
                {
                    float3 reflDir = reflect(-viewDir, n);
                    if (_StreakAmount != 0.0)
                    {
                        float grazing = pow(1.0 - max(viewDir.y, 0.0), 1.5);
                        reflDir.y *= lerp(1.0, 0.30, _StreakAmount * grazing * (1.0 - puddle * 0.55));
                    }
                    float lod = lerp(3.2, 0.4, puddle) + _ReflectionBlur * 3.0 + (1.0 - puddle) * 1.5;
                    reflCol = envSample(normalize(reflDir), lod);
                    float fres = 0.02 + 0.98 * pow(1.0 - max(dot(viewDir, n), 0.0), _FresnelPower);
                    reflAmt = _ReflectionStrength * fres * lerp(0.20 + 0.60 * wet, 1.25, puddle);
                }

                // Dark wet tint (porosity darkening) blended over the floor beneath,
                // plus probe reflection and impact flash.
                float3 col = float3(0.015, 0.02, 0.03) * (1.0 - puddle * 0.6);
                col += reflCol * reflAmt * _Tint.rgb;
                col += float3(1.0, 0.85, 0.65) * rip.z * _ImpactFlash * puddle * distFade * 0.55;

                return fixed4(col, alpha);
            }
            ENDCG
        }
    }
    FallBack Off
}
