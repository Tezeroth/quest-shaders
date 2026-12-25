// Quest Shaders — Library #37 — Portal (swirling portal SURFACE)
// Unity 2022.3.22f1 · Built-in Render Pipeline · VRChat Worlds SDK 3.10.6 · standalone Quest
//
// WHAT THIS IS: an unlit swirling portal *surface* on one quad — 2 triangles,
// 1 draw call, 0 render textures, 0 extra cameras, 0 extra passes.
// 1 noise texture sample per pixel, plus 1 optional extra sample when the
// Tier 2 domain warp (_WarpStrength) is above 0.
//
// WHAT THIS IS NOT: a see-through portal. It does not show the destination
// and you cannot see "through" it. True see-through portals are not a
// supported feature in VRChat worlds (worlds run Udon/UdonSharp only, and a
// stencil portal would need every material in the world — including avatar
// shaders — rewritten for it). To MOVE with it: pair it with the included
// PortalTeleporter (Udon, same world) or put a frame around VRChat's own
// VRC Portal Marker (other worlds). See README.md.
//
// HOW THE LOOK WORKS (polar coordinates, after Cyanilux's portal breakdown):
//   uv -> centred coords -> radius r, angle a
//   sample UV = ( r - time * _InwardSpeed ,  a + r * _SwirlAmount )
//   offsetting radius by time = flow sucked inwards;
//   offsetting angle by radius = spiral (a constant would only rotate).
// The rim is built from the radial coordinate r — NOT fresnel. On a flat
// quad the normal and view direction barely change across the surface, so
// fresnel gives a near-uniform value, not a rim. Fresnel belongs on a
// separate torus/ring rim mesh if you build one.
// Colour is authored at intensity ~1 on purpose: post-processing (bloom) is
// disabled in VRChat on Android, so HDR values > 1 would clip, not glow.
// The "glow" here is the radial falloff and the rim, baked into the surface.
//
// STEREO: the fragment shader uses no view-dependent data at all, so it is
// Single-Pass Stereo Instanced (SPS-I) safe by construction. The vertex
// shader still carries Unity's stereo/instancing macros as required.
//
// RENDER STATE: Opaque queue + clip() discard (alpha-tested style), depth
// write ON, no blending — VRChat's Android guidance warns that alpha fill
// rate is a significant sink on mobile GPUs, so the disc stays opaque and
// participates in early-z. Cull Back by default: set Cull Off only if the
// portal must read from behind, and know that doubles its fill cost when
// seen from behind.
//
// GATING: every optional feature is a uniform value, never a shader keyword,
// so there are no variant explosions. _WarpStrength = 0 skips the warp
// sample behind a uniform branch (coherent across the whole quad).

Shader "Quest/Portal"
{
    Properties
    {
        _NoiseTex ("Noise texture (tileable, Wrap = Repeat)", 2D) = "white" {}
        _Color ("Colour A — bright swirl", Color) = (0.20, 0.55, 1.00, 1.00)
        _ColorB ("Colour B — deep swirl", Color) = (0.01, 0.07, 0.30, 1.00)
        _CoreColor ("Core colour", Color) = (0.00, 0.01, 0.04, 1.00)
        _RimColor ("Rim colour", Color) = (0.50, 0.80, 1.00, 1.00)
        _InwardSpeed ("Inward flow speed (+ = sucked in)", Range(-1, 2)) = 0.6
        _SwirlAmount ("Swirl amount (spiral twist)", Range(0, 4)) = 1.2
        _NoiseScale ("Noise scale", Range(0.25, 4)) = 1.0
        _Contrast ("Contrast (noise power)", Range(0.5, 6)) = 3.0
        _WarpStrength ("Domain warp strength — Tier 2 (0 = off)", Range(0, 1)) = 0.0
        _RimStart ("Rim start (radius 0–1)", Range(0.50, 0.99)) = 0.82
        _RimIntensity ("Rim intensity", Range(0, 3)) = 1.5
        _RimWobble ("Rim wobble", Range(0, 0.5)) = 0.10
        _CoreSize ("Core size (radius 0–1)", Range(0, 0.8)) = 0.35
        _Open ("Open (0 = shut, 1 = fully open)", Range(0, 1)) = 1.0
        _Softness ("Open edge softness", Range(0, 0.3)) = 0.08
        _Seed ("Seed (per-portal variation)", Float) = 0.0
    }
    SubShader
    {
        Tags { "RenderType" = "Opaque" "Queue" = "Geometry" }
        LOD 100
        Cull Back
        ZWrite On

        Pass
        {
            CGPROGRAM
            #pragma vertex vert
            #pragma fragment frag
            #pragma target 3.0
            #pragma multi_compile_instancing
            #include "UnityCG.cginc"

            struct appdata
            {
                float4 vertex : POSITION;
                float2 uv : TEXCOORD0;
                UNITY_VERTEX_INPUT_INSTANCE_ID
            };

            struct v2f
            {
                float4 pos : SV_POSITION;
                float2 uv : TEXCOORD0;
                UNITY_VERTEX_OUTPUT_STEREO
            };

            sampler2D _NoiseTex;
            float4 _Color;
            float4 _ColorB;
            float4 _CoreColor;
            float4 _RimColor;
            float _InwardSpeed;
            float _SwirlAmount;
            float _NoiseScale;
            float _Contrast;
            float _WarpStrength;
            float _RimStart;
            float _RimIntensity;
            float _RimWobble;
            float _CoreSize;
            float _Open;
            float _Softness;
            float _Seed;

            v2f vert (appdata v)
            {
                v2f o;
                UNITY_SETUP_INSTANCE_ID(v);
                UNITY_INITIALIZE_OUTPUT(v2f, o);
                UNITY_INITIALIZE_VERTEX_OUTPUT_STEREO(o);
                o.pos = UnityObjectToClipPos(v.vertex);
                o.uv = v.uv;
                return o;
            }

            float4 frag (v2f i) : SV_Target
            {
                // 1. Centred coordinates: (0,0) is the middle of the quad,
                //    radius r = 1 is the rim circle inscribed in the quad.
                float2 c = i.uv - 0.5;
                float r = length(c) * 2.0;
                float a = atan2(c.y, c.x) / 6.2831853 + 0.5;

                // 2. Open / close: clip-based. Everything outside the current
                //    open radius is discarded; _Open = 0 shuts the portal
                //    completely (nothing drawn, rim included).
                clip(_Open - r);

                // 3. Polar swirl UV: radius flows inward with time, angle is
                //    twisted by radius to make a spiral.
                float2 suv = float2(r - _Time.y * _InwardSpeed,
                                    a + r * _SwirlAmount + _Seed);

                // 4. Tier 2 domain warp (opt-in): one extra noise sample
                //    offsets the main sample position. Skipped entirely by a
                //    uniform branch when _WarpStrength is 0 — 1 sample total.
                if (_WarpStrength > 0.001)
                {
                    float2 wuv = float2(r * 1.7 + _Time.y * _InwardSpeed * 0.6 + _Seed,
                                        a - r * _SwirlAmount * 0.7);
                    float w = tex2D(_NoiseTex, wuv * _NoiseScale).r;
                    suv += (w - 0.5) * _WarpStrength * 0.35;
                }

                // 5. The one main noise sample.
                float n = tex2D(_NoiseTex, suv * _NoiseScale).r;

                // 6. Colour: paired A/B colours remapped by the contrasted
                //    noise, with a radial glow falloff (brighter outward —
                //    on Quest the falloff IS the glow; there is no bloom).
                float m = pow(saturate(n), _Contrast);
                float3 col = lerp(_ColorB.rgb, _Color.rgb, m);
                col *= lerp(0.55, 1.10, smoothstep(0.0, 1.0, r));

                // 7. Core: a distinct dark centre, different in value from
                //    both the mid-field and the rim, or the disc reads flat.
                float core = 1.0 - smoothstep(0.0, _CoreSize, r);
                col = lerp(col, _CoreColor.rgb, core * 0.9);

                // 8. Rim: built from the radial coordinate (never fresnel on
                //    this flat quad), wobbled for free by the noise sample
                //    already taken. Added after the open-edge fade below so
                //    the ring stays strong and closed at full open.
                float openEdge = 1.0 - smoothstep(_Open - _Softness, _Open, r);
                col *= lerp(1.0, 0.25, openEdge);
                float rimR = r + (n - 0.5) * _RimWobble;
                float rim = smoothstep(_RimStart, 1.0, rimR);
                col += _RimColor.rgb * rim * _RimIntensity;

                return float4(col, 1.0);
            }
            ENDCG
        }
    }
}
