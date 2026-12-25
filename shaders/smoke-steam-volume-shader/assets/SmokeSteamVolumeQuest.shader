// Smoke / Steam / Dry-Ice Volume — Quest / VRChat
// Unity 2022.3.22f1, Built-in Render Pipeline, VRChat Worlds SDK 3.10.6, standalone Quest.
// Drag-and-drop: make a material from this shader and drag it onto a Cube.
// The cube IS the volume: smoke/steam/dry-ice is raymarched inside it in
// object space, so scaling/rotating the cube scales/rotates the effect.
// No textures, no scripts, no GrabPass, no depth texture.
// Modes: 0 = Chimney Plume (soft, slow, wide)  1 = Steam Vent Jet (tight, fast)
//        2 = Dry Ice Spill (pools at emitter height, spills and sinks)
// Emitter position (X/Y/Z in cube space) and direction (yaw/pitch) are
// adjustable for every mode: bottom/side/top/centre, any angle. One emitter.
// A side emitter starts on the cube's side face and buoyancy bends the
// stream upward as it travels. Use a Cube: the volume maths is a box, and
// the plume inside is already cone-shaped (narrow at source, widening).
// Not drop-in URP: this is a Built-in RP shader.
// Optimisation pass: stream frame hoisted out of the raymarch loop and
// exact-zero skips only (Turbulence/Density/Max opacity/empty sample).
// Default look, properties, ranges and precision unchanged; no half
// precision added. Performance mode remains the opt-in cheaper variant.
Shader "Quest/SmokeSteamVolume"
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
        Tags { "Queue"="Transparent" "RenderType"="Transparent" "IgnoreProjector"="True" }
        LOD 100
        Pass
        {
            Cull Front          // back faces render; raymarch handles camera inside the volume
            ZWrite Off
            ZTest LEqual
            Blend One OneMinusSrcAlpha   // premultiplied accumulation
            Fog { Mode Off }

            CGPROGRAM
            #pragma vertex vert
            #pragma fragment frag
            #pragma multi_compile_instancing
            #pragma shader_feature_local _SMOKE_PERFORMANCE
            #include "UnityCG.cginc"

            float _Mode;
            float4 _BaseColor, _TipColor;
            float _ColourShift, _Density, _RiseSpeed, _BillowScale, _Turbulence;
            float _WindBend, _Spread, _Softness, _Brightness, _MaxAlpha, _Steps;
            float _EmitterX, _EmitterY, _EmitterZ, _DirYaw, _DirPitch;

            struct appdata { float4 vertex : POSITION; UNITY_VERTEX_INPUT_INSTANCE_ID };
            struct v2f
            {
                float4 pos : SV_POSITION;
                float3 worldPos : TEXCOORD0;
                float4 screenPos : TEXCOORD1;
                UNITY_VERTEX_OUTPUT_STEREO
            };

            v2f vert(appdata v)
            {
                v2f o;
                UNITY_SETUP_INSTANCE_ID(v);
                UNITY_INITIALIZE_VERTEX_OUTPUT_STEREO(o);
                o.pos = UnityObjectToClipPos(v.vertex);
                o.worldPos = mul(unity_ObjectToWorld, v.vertex).xyz;
                o.screenPos = ComputeScreenPos(o.pos);
                return o;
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

            // Density + colour at object-space point q (cube spans -0.5..0.5).
            // Emitter position + yaw/pitch direction are fully adjustable:
            // bottom emitter + pitch 90 = chimney; side emitter + yaw 0 = vent;
            // top emitter + pitch -90 = vapour pouring down. Dry ice uses the
            // emitter as pool centre/height instead of a stream direction.
            // Returns rgb = lit colour, a = density 0..~1.
            // Stream frame: everything that is constant across raymarch
            // steps for a given material/time. Computed once per fragment
            // instead of once per step; same expressions, same values.
            struct StreamFrame
            {
                float3 D;
                float3 U;
                float3 upPerp;
                float3 flow;
                float buoy;
                float r0;
                float r1;
            };
            StreamFrame makeStreamFrame(float time)
            {
                StreamFrame f;
                f.D = float3(0,0,0); f.U = float3(0,0,0);
                f.upPerp = float3(0,0,0); f.flow = float3(0,0,0);
                f.buoy = 0; f.r0 = 0; f.r1 = 0;
                if (_Mode > 1.5) return f; // dry ice does not use the frame
                float yaw = radians(_DirYaw), pitch = radians(_DirPitch);
                f.D = float3(cos(pitch) * cos(yaw), sin(pitch), cos(pitch) * sin(yaw));
                f.U = cross(f.D, float3(0,0,1));
                if (dot(f.U,f.U) < 0.001) f.U = float3(1,0,0); else f.U = normalize(f.U);
                float3 upPerp = float3(0,1,0) - f.D * f.D.y;
                float upLen = length(upPerp);
                f.upPerp = (upLen > 0.001) ? upPerp / upLen : float3(0,0,0);
                f.buoy = (_Mode < 0.5) ? 0.24 : 0.22;
                f.r0 = (_Mode < 0.5) ? 0.055 : 0.035;
                f.r1 = (_Mode < 0.5) ? 0.34 : 0.32;
                float speed = (_Mode < 0.5) ? 0.30 : 0.50;
                f.flow = -(f.D + f.upPerp * 0.45) * (_RiseSpeed * speed * time);
                return f;
            }

            float4 sampleStream(float3 q, float time, float3 lightDirObj, float3 E, StreamFrame frame)
            {
                float profile, along01;
                float3 flow;

                if (_Mode > 1.5) // ---- Dry ice spill: pool at emitter height, sinks
                {
                    float r = length(q.xz - E.xz);
                    profile = smoothstep(0.56, 0.16, r * (2.0 - _Spread));
                    profile *= smoothstep(-0.5, -0.34, q.y); // tendrils fade before bottom face
                    along01 = saturate(0.5 + (E.y - q.y));
                    float2 outDir = (q.xz - E.xz) / max(r, 0.001);
                    flow = float3(-outDir.x, 0.38, -outDir.y) * (_RiseSpeed * 0.42 * time) + float3(0,0,time*0.03); // churns outward and sinks
                }
                else // ---- Stream (plume or jet) from emitter along D
                {
                    float3 rel = q - E;
                    float along = dot(rel, frame.D);
                    float3 radial = rel - frame.D * along;
                    radial -= frame.U * (_WindBend * 0.35 * along * along); // wind/steer bend
                    // buoyancy: side stream starts at the face, then lifts
                    float bendA = saturate(along);
                    radial -= frame.upPerp * (frame.buoy * bendA * bendA);
                    float r = length(radial);
                    along01 = saturate(along);
                    float radius = lerp(frame.r0, frame.r1, pow(along01, 0.72)) * _Spread;
                    profile = smoothstep(radius, radius * (1.0 - _Softness * 0.6), r);
                    profile *= smoothstep(-0.02, 0.06, along) * smoothstep(1.02, 0.72, along);
                    flow = frame.flow;
                }

                if (profile < 0.003) return float4(0,0,0,0);

                float3 p = q * _BillowScale + flow * _BillowScale;
                // Exact zero: at Turbulence 0 the warp term adds 0, so
                // skipping its three noise evaluations changes nothing.
                if (_Turbulence != 0.0)
                {
                    float warp = noise3(p * 0.55 + float3(3.1, 7.7, 1.9));
                    p += _Turbulence * 0.95 * float3(warp - 0.5, noise3(p * 0.55 + 9.2) - 0.5, noise3(p * 0.55 + 4.7) - 0.5);
                }
                float n = fbm(p);

                float dens;
                if (_Mode > 1.5)
                {
                    float surf = E.y + (n - 0.5) * 0.16;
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
                float nL = fbm(p + lightDirObj * 0.55);
                shade = (_Mode > 1.5) ? lerp(1.08, 0.62, smoothstep(0.22, 0.85, nL)) : lerp(1.18, 0.36, smoothstep(0.22, 0.85, nL));
            #endif

                float3 col = lerp(_BaseColor.rgb, _TipColor.rgb, along01);
                col = hueShift(col, _ColourShift);
                col *= _Brightness * shade;
                return float4(col, dens);
            }

            float4 sampleVolume(float3 q, float time, float3 lightDirObj, StreamFrame frame)
            {
                return sampleStream(q, time, lightDirObj,
                    float3(_EmitterX, _EmitterY, _EmitterZ), frame);
            }

            fixed4 frag(v2f i) : SV_Target
            {
                UNITY_SETUP_STEREO_EYE_INDEX_POST_VERTEX(i);
                // Exact zero: Density 0 or Max opacity 0 already produced
                // transparent black after the full march; return it now.
                if (_Density == 0.0 || _MaxAlpha == 0.0) return fixed4(0,0,0,0);
                float3 roW = _WorldSpaceCameraPos;
                float3 rdW = normalize(i.worldPos - roW);

                // ray into object space (unnormalised: box is -0.5..0.5)
                float3 ro = mul(unity_WorldToObject, float4(roW, 1)).xyz;
                float3 rd = mul((float3x3)unity_WorldToObject, rdW);

                float3 inv = 1.0 / rd;
                float3 t0 = (-0.5 - ro) * inv;
                float3 t1 = ( 0.5 - ro) * inv;
                float3 tmin = min(t0, t1), tmax = max(t0, t1);
                float tNear = max(max(tmin.x, tmin.y), tmin.z);
                float tFar  = min(min(tmax.x, tmax.y), tmax.z);
                tNear = max(tNear, 0.0);
                if (tFar <= tNear) return fixed4(0,0,0,0);

                int steps = (int)_Steps;
            #ifdef _SMOKE_PERFORMANCE
                steps = min(steps, 8);
            #endif
                float dt = (tFar - tNear) / steps;
                // world length of one object-space step, so density is scale-aware
                float stepWorld = length(mul((float3x3)unity_ObjectToWorld, rd * dt));

                float3 lightDirObj = normalize(mul((float3x3)unity_WorldToObject,
                    normalize(_WorldSpaceLightPos0.xyz)));

                // per-pixel jitter hides step banding without a depth texture
                float2 sp = i.screenPos.xy / max(i.screenPos.w, 1e-5);
                float jitter = hash13(float3(sp * _ScreenParams.xy, 7.0));

                float time = _Time.y;
                StreamFrame frame = makeStreamFrame(time);
                float3 accum = float3(0,0,0);
                float trans = 1.0;
                float sigma = _Density * 2.6;

                [loop]
                for (int k = 0; k < 24; k++)
                {
                    if (k >= steps || trans < 0.01) break;
                    float tt = tNear + (k + jitter) * dt;
                    float3 q = ro + rd * tt;
                    float4 smp = sampleVolume(q, time, lightDirObj, frame);
                    // Exact zero: an empty sample already added 0 and left
                    // transmittance unchanged; skip its exp() entirely.
                    if (smp.a != 0.0)
                    {
                        float a = 1.0 - exp(-smp.a * sigma * stepWorld);
                        accum += trans * a * smp.rgb;
                        trans *= 1.0 - a;
                    }
                }

                float alpha = (1.0 - trans) * _MaxAlpha;
                // premultiplied output for Blend One OneMinusSrcAlpha
                return fixed4(accum * _MaxAlpha, alpha);
            }
            ENDCG
        }
    }
    FallBack Off
}
