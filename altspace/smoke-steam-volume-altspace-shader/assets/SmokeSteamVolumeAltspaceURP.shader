// Smoke / Steam / Dry-Ice Volume - AltspaceVR / Unity 6000.3.21f1 / URP 17.4.0
// Creator SDK 4.0.46 (13 Dec 2026), standalone Quest assumed, Forward.
// Port of Quest/SmokeSteamVolume (Unity 2022.3.22f1 Built-in RP,
// VRChat Worlds SDK 3.10.6). Same 20 properties (Properties block
// line-identical), same three modes, same raymarch maths/constants:
//   Mode 0 = Chimney Plume (soft, slow, wide)
//   Mode 1 = Steam Vent Jet (tight, fast)
//   Mode 2 = Dry Ice Spill (pools at emitter height, spills/sinks)
// Emitter position (X/Y/Z in cube space) is adjustable for every
// mode; direction (yaw/pitch) applies to plume/jet stream modes.
// Dry Ice ignores yaw/pitch, Wind bend and Softness. One emitter
// per cube. A side emitter
// starts on the cube's side face and buoyancy bends the stream up.
//
// Drag-and-drop: make a material from this shader, drag it onto a
// Cube. The cube IS the volume: the effect is raymarched inside it
// in object space, so scaling/rotating the cube scales/rotates the
// effect. Use a Cube - the volume maths is a box and the plume
// inside is already cone-shaped (narrow at source, widening);
// other meshes only clip the silhouette with hard edges.
// No textures, no scripts, no GrabPass, no Scene Color, no Scene
// Depth / depth texture read, no opaque texture (opaque/depth
// textures are OFF on Quest in AltspaceVR - nothing here needs
// them: no soft-particle fade, intersections are the hard depth
// test described below). No Stencil block: does not write
// passthrough stencil bit 128. Safe-level BS/Mobile restriction
// applies to other players' avatars/inventory, not world scene
// materials. Stereo macros are in this .shader file (Builder
// VR-shaders check reads it).
//
// LIGHTING, HONESTLY: colours are the fixed Base/Tip colours x
// Brightness x a self-shadow shade sampled from the noise field
// toward the main directional light's DIRECTION only
// (GetMainLight().direction, evaluated once in the vertex shader).
// No light colour/intensity, no shadows received or cast, no
// point/spot lamp response, no ambient/probe/lightmap sampling -
// exactly as the VRChat original (which read only
// _WorldSpaceLightPos0 direction). Match Base/Tip/Brightness to
// your baked world by eye; a dark room does not darken the smoke
// and a lamp beside it does not light it. Scene fog: none, as the
// original (Fog Off) - this volume IS fog/smoke; tint it with
// Base/Tip colour instead of double-fogging it. Performance mode
// is a gated opt-in (default off): its Inspector toggle sets the
// local _SMOKE_PERFORMANCE keyword, caps steps at 8, compiles out
// the third noise octave and drops the self-shadow sample (flat
// 0.82 shade), as the original.
//
// COST - TRANSPARENT OVERDRAW, STATED PLAINLY: one transparent
// object, Cull Front (back faces only, so ONE layer of fragments
// over the screen area the cube covers - not two), ZWrite Off,
// premultiplied Blend One OneMinusSrcAlpha, Queue Transparent.
// Every covered pixel raymarches in BOTH eyes: worst case per
// covered pixel per eye at defaults (Steps 12, performance off)
// is 12 steps x up to 9 noise3 evaluations (3 domain-warp + 3
// fbm octaves + 3 self-shadow fbm octaves) = 108 noise3 = 864
// hash evaluations, before early-outs (empty profile/density
// samples and transmittance < 0.01 exit sooner; much of a plume
// cube is empty). Performance mode: steps capped at 8, 2-octave
// fbm, no self-shadow = up to 8 x 5 noise3 = 320 hashes. Steps
// 24 = up to 1728 hashes - hero volumes only, small on screen.
// Invocation counts, not measured frame times. Small/distant =
// cheap; screen-filling up close in a busy world is the worst
// case. Keep volumes as small on screen as the effect allows;
// one or two hero volumes at 12 steps is the intended budget,
// background chimneys 8 steps or Performance mode. Transparent
// sorting is by cube centre: overlapping volumes can pop order
// as you move - overlap them as little as possible. No
// ShadowCaster/DepthOnly pass (original had neither; the volume
// must never cast a cube shadow - leave Cast/Receive Shadows
// Off). Objects inside the cube: no depth-texture soft fade, so
// the volume draws over/behind them by centre sorting with a
// hard depth-test clip at the back faces - keep solid geometry
// out of the cube interior where you can.
//
// Unity 6 / URP performance kept in: SRP Batcher CBUFFER
// (UnityPerMaterial, all 20 properties in Properties order),
// half4 output, [loop] raymarch with early transmittance exit,
// multi_compile_instancing, shader_feature_local performance
// toggle (only used combinations compile), light direction and
// camera/object transforms hoisted where constant, jitter from
// SV_POSITION pixel coords (no screen-position varying).
// Verification: NOT compiled in Unity 6000.3.21f1, NOT Altspace
// Builder upload-validated, NOT Quest frame-time tested.
Shader "Altspace/Smoke Steam Volume"
{
    Properties
    {
        [Enum(Chimney Plume,0,Steam Vent Jet,1,Dry Ice Spill,2)] _Mode ("Mode", Float) = 0
        _BaseColor ("Base colour (at source)", Color) = (0.23,0.24,0.26,1)
        _TipColor ("Tip colour (dissipated)", Color) = (0.60,0.63,0.66,1)
        _ColourShift ("Colour shift (hue sweep)", Range(0,1)) = 0
        _Density ("Density", Range(0,3)) = 1.15
        _RiseSpeed ("Rise / flow speed", Range(0,3)) = 0.7
        _BillowScale ("Billow scale (noise frequency)", Range(0.5,6)) = 2.6
        _Turbulence ("Turbulence (domain warp)", Range(0,2)) = 0.7
        _WindBend ("Wind bend (-1..1)", Range(-1,1)) = 0.35
        _Spread ("Spread (plume width)", Range(0.3,2)) = 1
        _Softness ("Softness (edge fade)", Range(0.05,1)) = 0.55
        _Brightness ("Brightness", Range(0,2)) = 1
        _MaxAlpha ("Max opacity", Range(0,1)) = 0.92
        _Steps ("Raymarch steps", Range(6,24)) = 12
        _EmitterX ("Emitter position X (-0.5..0.5)", Range(-0.5,0.5)) = 0
        _EmitterY ("Emitter position Y (-0.5..0.5)", Range(-0.5,0.5)) = -0.5
        _EmitterZ ("Emitter position Z (-0.5..0.5)", Range(-0.5,0.5)) = 0
        _DirYaw ("Direction yaw (degrees, 0=+X)", Range(-180,180)) = 0
        _DirPitch ("Direction pitch (degrees, 90=up, -90=down)", Range(-90,90)) = 90
        [Toggle(_SMOKE_PERFORMANCE)] _PerformanceMode ("Performance mode (fewer steps, 2-octave noise, no self-shadow)", Float) = 0
    }
    SubShader
    {
        Tags { "RenderType" = "Transparent" "Queue" = "Transparent" "RenderPipeline" = "UniversalPipeline" }
        LOD 100

        Pass
        {
            Name "UniversalForward"
            Tags { "LightMode" = "UniversalForward" }
            Cull Front          // back faces render; raymarch handles camera inside the volume
            ZWrite Off
            ZTest LEqual
            Blend One OneMinusSrcAlpha   // premultiplied accumulation

            HLSLPROGRAM
            #pragma vertex vert
            #pragma fragment frag
            #pragma target 3.5
            // No fog/lightmap/probe/additional-light/shadow
            // keywords: none are read, matching the original.
            // Instancing stays; the performance toggle is a local
            // feature so only used combinations compile.
            #pragma multi_compile_instancing
            #pragma shader_feature_local _SMOKE_PERFORMANCE
            #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Core.hlsl"
            // Lighting.hlsl: GetMainLight().direction only, for
            // the self-shadow sample direction. No screen texture
            // is read: opaque/depth textures are OFF on Quest.
            #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Lighting.hlsl"

            CBUFFER_START(UnityPerMaterial)
                float _Mode;
                float4 _BaseColor;
                float4 _TipColor;
                float _ColourShift;
                float _Density;
                float _RiseSpeed;
                float _BillowScale;
                float _Turbulence;
                float _WindBend;
                float _Spread;
                float _Softness;
                float _Brightness;
                float _MaxAlpha;
                float _Steps;
                float _EmitterX;
                float _EmitterY;
                float _EmitterZ;
                float _DirYaw;
                float _DirPitch;
                float _PerformanceMode;
            CBUFFER_END

            struct Attributes
            {
                float4 positionOS : POSITION;
                UNITY_VERTEX_INPUT_INSTANCE_ID
            };

            struct Varyings
            {
                float4 positionCS : SV_POSITION;
                float3 worldPos : TEXCOORD0;
                // Main-light direction in object space: constant
                // across the cube, computed once per vertex
                // instead of once per fragment (same value the
                // VRChat original computed per fragment).
                float3 lightDirObj : TEXCOORD1;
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
                output.worldPos = TransformObjectToWorld(input.positionOS.xyz);
                output.lightDirObj = normalize(mul((float3x3)unity_WorldToObject,
                    normalize(GetMainLight().direction)));
                return output;
            }

            // ---- cheap 3D value noise (no textures, no sine hash) ----
            float hash13(float3 p)
            {
                p = frac(p * 0.3183099 + float3(0.1, 0.17, 0.13));
                p *= 17.0;
                return frac(p.x * p.y * p.z * (p.x + p.y + p.z));
            }
            float noise3(float3 p)
            {
                float3 i = floor(p), f = frac(p);
                f = f * f * (3.0 - 2.0 * f);
                return lerp(
                    lerp(lerp(hash13(i),                 hash13(i + float3(1,0,0)), f.x),
                         lerp(hash13(i + float3(0,1,0)), hash13(i + float3(1,1,0)), f.x), f.y),
                    lerp(lerp(hash13(i + float3(0,0,1)), hash13(i + float3(1,0,1)), f.x),
                         lerp(hash13(i + float3(0,1,1)), hash13(i + float3(1,1,1)), f.x), f.y), f.z);
            }
            float fbm(float3 p)
            {
                float n = 0.55 * noise3(p);
                p = p * 2.13 + 11.7;
                n += 0.30 * noise3(p);
            #ifndef _SMOKE_PERFORMANCE
                p = p * 2.07 + 5.3;
                n += 0.15 * noise3(p);
            #endif
                return n; // ~0..1
            }

            float3 hueShift(float3 c, float s)
            {
                if (s < 0.001) return c;
                float a = s * 6.2831853;
                float3 k = float3(0.57735, 0.57735, 0.57735);
                float ca = cos(a);
                return c * ca + cross(k, c) * sin(a) + k * dot(k, c) * (1.0 - ca);
            }

            // ---- material setup reuse + exact-zero gates ----
            // Everything that depends only on the material (emitter,
            // direction basis, buoyancy/mode constants, stream flow,
            // hue-rotated Base/Tip colours x Brightness, self-shadow
            // offset, wind/softness/spread coefficients) is computed
            // ONCE per fragment in makeSetup instead of once per
            // raymarch step. Same maths, same constants, same
            // properties/defaults/keyword; no precision change (the
            // existing half4 output stays, nothing else converted).
            // Gated uniform early-outs (not keyword variants):
            // Turbulence == 0 skips the 3 domain-warp noise evaluations
            // (their term is x0), and Brightness == 0 skips the
            // self-shadow fbm (colour is x0; alpha/density unchanged).
            // Empty samples (density exactly 0 from the profile/density
            // early-outs) skip exp(). Density/MaxAlpha <= 0 returns
            // transparent before the raymarch in frag.
            // Hue rotation is linear, so rotating Base/Tip once and
            // lerping equals lerping then rotating per sample.
            // The gated opt-in Performance mode (default off) uses the
            // existing _SMOKE_PERFORMANCE keyword: steps cap 8,
            // 2-octave noise and no self-shadow. Property and keyword
            // names are unchanged, so saved materials keep their state.
            // No frame-time gain is claimed without a measured
            // baseline: Unity compile / Quest frame time unverified.
            struct VolumeSetup
            {
                float3 E;
                float3 D;
                float3 U;
                float3 upPerp;
                float3 flow;
                float3 lightOffset;
                float3 baseCol;
                float3 tipCol;
                float buoy;
                float r0;
                float r1;
                float windCoeff;
                float softFactor;
                float drySpread;
                float dryFlowCoeff;
                float dryDrift;
            };

            VolumeSetup makeSetup(float time, float3 lightDirObj)
            {
                VolumeSetup s;
                s.E = float3(_EmitterX, _EmitterY, _EmitterZ);
                float yaw = radians(_DirYaw), pitch = radians(_DirPitch);
                s.D = float3(cos(pitch) * cos(yaw), sin(pitch), cos(pitch) * sin(yaw));
                s.U = cross(s.D, float3(0,0,1));
                if (dot(s.U,s.U) < 0.001) s.U = float3(1,0,0); else s.U = normalize(s.U);
                // buoyancy: side stream starts at the face, then lifts
                float3 upPerp = float3(0,1,0) - s.D * s.D.y;
                float upLen = length(upPerp);
                s.upPerp = (upLen > 0.001) ? upPerp / upLen : float3(0,0,0);
                s.buoy = (_Mode < 0.5) ? 0.24 : 0.22;
                s.r0 = (_Mode < 0.5) ? 0.055 : 0.035;
                s.r1 = (_Mode < 0.5) ? 0.34 : 0.32;
                float speed = (_Mode < 0.5) ? 0.30 : 0.50;
                s.flow = -(s.D + s.upPerp * 0.45) * (_RiseSpeed * speed * time);
                s.lightOffset = lightDirObj * 0.55;
                s.baseCol = hueShift(_BaseColor.rgb, _ColourShift) * _Brightness;
                s.tipCol = hueShift(_TipColor.rgb, _ColourShift) * _Brightness;
                s.windCoeff = _WindBend * 0.35;
                s.softFactor = 1.0 - _Softness * 0.6;
                s.drySpread = 2.0 - _Spread;
                s.dryFlowCoeff = _RiseSpeed * 0.42 * time;
                s.dryDrift = time * 0.03;
                return s;
            }

            // Density + colour at object-space point q (cube spans -0.5..0.5).
            // Emitter position + yaw/pitch direction are fully adjustable:
            // bottom emitter + pitch 90 = chimney; side emitter + yaw 0 = vent;
            // top emitter + pitch -90 = vapour pouring down. Dry ice uses the
            // emitter as pool centre/height instead of a stream direction.
            // Returns rgb = lit colour, a = density 0..~1.
            float4 sampleStream(float3 q, VolumeSetup s)
            {
                float profile, along01;
                float3 flow;

                if (_Mode > 1.5) // ---- Dry ice spill: pool at emitter height, sinks
                {
                    float r = length(q.xz - s.E.xz);
                    profile = smoothstep(0.56, 0.16, r * s.drySpread);
                    profile *= smoothstep(-0.5, -0.34, q.y); // tendrils fade before bottom face
                    along01 = saturate(0.5 + (s.E.y - q.y));
                    float2 outDir = (q.xz - s.E.xz) / max(r, 0.001);
                    flow = float3(-outDir.x, 0.38, -outDir.y) * s.dryFlowCoeff + float3(0,0,s.dryDrift); // churns outward and sinks
                }
                else // ---- Stream (plume or jet) from emitter along D
                {
                    float3 rel = q - s.E;
                    float along = dot(rel, s.D);
                    float3 radial = rel - s.D * along;
                    radial -= s.U * (s.windCoeff * along * along); // wind/steer bend
                    float bendA = saturate(along);
                    radial -= s.upPerp * (s.buoy * bendA * bendA);
                    float r = length(radial);
                    along01 = saturate(along);
                    float radius = lerp(s.r0, s.r1, pow(along01, 0.72)) * _Spread;
                    profile = smoothstep(radius, radius * s.softFactor, r);
                    profile *= smoothstep(-0.02, 0.06, along) * smoothstep(1.02, 0.72, along);
                    flow = s.flow;
                }

                if (profile < 0.003) return float4(0,0,0,0);

                float3 p = q * _BillowScale + flow * _BillowScale;
                if (_Turbulence != 0.0) // exact zero: warp term is x0, skip its 3 noise evaluations
                {
                    float3 warpBase = p * 0.55;
                    float warp = noise3(warpBase + float3(3.1, 7.7, 1.9));
                    p += _Turbulence * 0.95 * float3(warp - 0.5, noise3(warpBase + 9.2) - 0.5, noise3(warpBase + 4.7) - 0.5);
                }
                float n = fbm(p);

                float dens;
                if (_Mode > 1.5)
                {
                    float surf = s.E.y + (n - 0.5) * 0.16;
                    dens = profile * smoothstep(surf + 0.16, surf - 0.30, q.y);
                    dens *= smoothstep(0.10, 0.62, n + profile * 0.35);
                    dens = pow(dens, 1.2) * 1.05;
                }
                else
                {
                    dens = profile * smoothstep(0.02, 0.72, n * 1.18 + profile * 0.28 - 0.18);
                    dens = pow(dens, 1.25) * 1.35;
                }
                if (dens < 0.003) return float4(0,0,0,0);

                float shade = 0.82;
            #ifndef _SMOKE_PERFORMANCE
                if (_Brightness != 0.0) // exact zero: colour is x0, shade cannot show
                {
                    float nL = fbm(p + s.lightOffset);
                    shade = (_Mode > 1.5) ? lerp(1.08, 0.62, smoothstep(0.22, 0.85, nL)) : lerp(1.18, 0.36, smoothstep(0.22, 0.85, nL));
                }
            #endif

                float3 col = lerp(s.baseCol, s.tipCol, along01) * shade;
                return float4(col, dens);
            }

            half4 frag(Varyings input) : SV_Target
            {
                UNITY_SETUP_INSTANCE_ID(input);
                UNITY_SETUP_STEREO_EYE_INDEX_POST_VERTEX(input);
                if (_Density <= 0.0 || _MaxAlpha <= 0.0) return half4(0, 0, 0, 0);
                float3 roW = GetCameraPositionWS();
                float3 rdW = normalize(input.worldPos - roW);

                // ray into object space (unnormalised: box is -0.5..0.5)
                float3 ro = TransformWorldToObject(roW);
                float3 rd = mul((float3x3)unity_WorldToObject, rdW);

                float3 inv = 1.0 / rd;
                float3 t0 = (-0.5 - ro) * inv;
                float3 t1 = ( 0.5 - ro) * inv;
                float3 tmin = min(t0, t1), tmax = max(t0, t1);
                float tNear = max(max(tmin.x, tmin.y), tmin.z);
                float tFar  = min(min(tmax.x, tmax.y), tmax.z);
                tNear = max(tNear, 0.0);
                if (tFar <= tNear) return half4(0, 0, 0, 0);

                int steps = (int)_Steps;
            #ifdef _SMOKE_PERFORMANCE
                steps = min(steps, 8);
            #endif
                float dt = (tFar - tNear) / steps;
                // world length of one object-space step, so density is scale-aware
                float stepWorld = length(mul((float3x3)unity_ObjectToWorld, rd * dt));

                // per-pixel jitter hides step banding without a depth texture;
                // SV_POSITION xy is pixel coords, as the original's
                // screenPos * _ScreenParams was
                float jitter = hash13(float3(input.positionCS.xy, 7.0));

                VolumeSetup setup = makeSetup(_Time.y, input.lightDirObj);
                float3 accum = float3(0,0,0);
                float trans = 1.0;
                float sigmaStep = _Density * 2.6 * stepWorld;

                [loop]
                for (int k = 0; k < 24; k++)
                {
                    if (k >= steps || trans < 0.01) break;
                    float tt = tNear + (k + jitter) * dt;
                    float3 q = ro + rd * tt;
                    float4 smp = sampleStream(q, setup);
                    if (smp.a > 0.0) // empty sample: a would be exactly 0, skip exp()
                    {
                        float a = 1.0 - exp(-smp.a * sigmaStep);
                        accum += trans * a * smp.rgb;
                        trans *= 1.0 - a;
                    }
                }

                // premultiplied output for Blend One OneMinusSrcAlpha
                return half4(half3(accum * _MaxAlpha), half((1.0 - trans) * _MaxAlpha));
            }
            ENDHLSL
        }
    }
    FallBack Off
}
