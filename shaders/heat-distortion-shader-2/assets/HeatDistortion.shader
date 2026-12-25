// HeatDistortion.shader — Tier 2 (opt-in) true heat refraction for VRChat.
// Unity 2022.3.22f1, Built-in Render Pipeline, VRChat Worlds SDK 3.10.6, standalone Quest.
//
// *** PROFILE ON A REAL QUEST 3 BEFORE SHIPPING THIS IN A WORLD. ***
// No published GrabPass frame time in a shipped VRChat Quest world exists.
// The best available figures: a trivial full-screen copy pass measured at
// ~1.1 ms on Quest 3 (a measured FLOOR, Vulkanised 2026) and ~3.4 GB/s of
// extra bandwidth at 72 Hz for one full-screen pass at the default eye-buffer
// size (a DERIVED estimate). Budget at least the floor plus this pass's own
// overdraw, and measure on device. Acceptance test: in the actual world, on a
// real Quest 3, worst case — standing close (column at maximum screen
// coverage), mirror on, several avatars present — the world must hold 72 Hz
// (13.9 ms) with headroom, or Tier 2 does not ship. Use Tier 1 instead.
//
// This shader uses ONE shared, named GrabPass: GrabPass { "_HeatGrabTexture" }.
// The named form grabs the screen ONCE per frame per name and shares the
// texture across every material that uses the same name. Never change the name
// to a private one and never use the unnamed GrabPass { }: each of those is
// another full-frame copy. Keep the material Render Queue at Transparent/3000
// or above: a grab material queued below 3000 runs the grab too early and
// breaks every other use of the shared grab in the scene.
//
// The grab is full-frame no matter how small the fire is — Built-in RP
// GrabPass has NO resolution control. What you control is the size of the
// distortion draw: one open cylinder, base radius ~0.30 m, top radius
// ~0.42 m, height 0.75 m, base at the flame tips, UV v = 0 at base, 1 at top.
//
// CORRECTED PARAMETERS (2026-12-23 correction research):
//   _Strength is in SCREEN-UV units ONLY: 0.016 default, range 0–0.030,
//   applied as grabPos.xy += noise * _Strength * mask * grabPos.w before
//   tex2Dproj. Projective-unit strengths (the 1.0–10 style used by some
//   tutorials) are a DIFFERENT unit system and must never be copied into
//   this property.
//   _ScrollSpeed uses the same canonical definition as Tier 1: a true UV/s
//   translation, sampleUV = uv + float2(_ScrollSpeed.x, -_ScrollSpeed.y) *
//   time, noise = tex2D(_NoiseTex, sampleUV * _NoiseScale). Default rise
//   1.0 m/s over the 0.75 m volume = _ScrollSpeed (0, 1.33) UV/s.
//   Output alpha = 1 with Blend Off: the pass REPLACES the pixel with the
//   displaced scene sample. Blending a grab sample with SrcAlpha
//   double-blends the background and halves the apparent strength.
//   A mask/guide texture is mandatory: _MaskTexture (R channel) x the height
//   falloff shapes the distortion to zero at the column's edges — an unmasked
//   volume shows a hard silhouette edge.
//
// Historical warning: Unity Issue Tracker 1341356 recorded GrabPass shaders
// producing broken pink textures on Quest 2 under Single Pass Stereo
// (repro on Unity 2019.4–2021.2). Whether it affects 2022.3.22f1 is
// UNVERIFIED — test this tier on device, in both eyes, before shipping.
//
// Setting _Strength to 0 stops the wobble but does NOT stop the grab — the
// GrabPass still runs every frame. To remove the cost, remove the material
// or the mesh.

Shader "Quest/HeatDistortion"
{
    Properties
    {
        _NoiseTex ("Noise texture (tileable RG noise, 256x256)", 2D) = "white" {}
        _MaskTexture ("Mask texture (R channel, mandatory guide)", 2D) = "white" {}
        _Strength ("Strength (screen-UV offset)", Range(0, 0.03)) = 0.016
        _NoiseScale ("Noise scale (cells across UV)", Range(12, 16)) = 14
        _ScrollSpeed ("Scroll speed (UV/s, X = sway, Y = rise)", Vector) = (0, 1.33, 0, 0)
        _FalloffPower ("Falloff power (strength vs height)", Range(1.0, 2.5)) = 1.7
        _VolumeHeight ("Volume height (m, scaling reference)", Range(0.3, 1.5)) = 0.75
    }
    SubShader
    {
        Tags { "Queue" = "Transparent" "RenderType" = "Transparent" "IgnoreProjector" = "True" "ForceNoShadowCasting" = "True" }
        LOD 100

        // One shared grab for the whole scene. Do not rename. Do not add a second.
        GrabPass { "_HeatGrabTexture" }

        Blend Off
        ZWrite Off
        ZTest LEqual
        Cull Off

        Pass
        {
            CGPROGRAM
            #pragma vertex vert
            #pragma fragment frag
            #pragma multi_compile_instancing
            #include "UnityCG.cginc"

            struct appdata
            {
                float4 vertex : POSITION;
                float2 uv : TEXCOORD0;
                fixed4 color : COLOR;
                UNITY_VERTEX_INPUT_INSTANCE_ID
            };

            struct v2f
            {
                float4 vertex : SV_POSITION;
                float2 uv : TEXCOORD0;
                float4 grabPos : TEXCOORD1;
                fixed4 color : COLOR;
                UNITY_VERTEX_OUTPUT_STEREO
            };

            sampler2D _HeatGrabTexture;
            sampler2D _NoiseTex;
            sampler2D _MaskTexture;
            float _Strength;
            float _NoiseScale;
            float4 _ScrollSpeed;
            float _FalloffPower;
            float _VolumeHeight;

            v2f vert (appdata v)
            {
                v2f o;
                UNITY_SETUP_INSTANCE_ID(v);
                UNITY_INITIALIZE_OUTPUT(v2f, o);
                UNITY_INITIALIZE_VERTEX_OUTPUT_STEREO(o);
                o.vertex = UnityObjectToClipPos(v.vertex);
                o.uv = v.uv;
                o.color = v.color;
                // ComputeGrabScreenPos is stereo-aware; ComputeScreenPos is not
                // the right call for a grab texture under single-pass instancing.
                o.grabPos = ComputeGrabScreenPos(o.vertex);
                return o;
            }

            fixed4 frag (v2f i) : SV_Target
            {
                UNITY_SETUP_STEREO_EYE_INDEX_POST_VERTEX(i);

                // Mask: guide texture red channel x height falloff x vertex
                // colour alpha. The falloff fades distortion STRENGTH with
                // height (plume temperature excess ~ height^-5/3); the scroll
                // speed itself does not fade.
                float heightFade = pow(1.0 - saturate(i.uv.y), _FalloffPower);
                float mask = tex2D(_MaskTexture, i.uv).r * heightFade * i.color.a;

                float4 grabPos = i.grabPos;

                // Uniform gate: at 0 the noise fetch is skipped and the grab
                // is sampled undistorted (the grab itself still ran — see header).
                if (_Strength > 0.0 && mask > 0.0)
                {
                    // Canonical scroll, identical to Tier 1: _ScrollSpeed is a
                    // true UV/s translation of the pattern.
                    float2 sampleUV = i.uv + float2(_ScrollSpeed.x, -_ScrollSpeed.y) * _Time.y;

                    // ONE fetch of the shared tileable RG noise texture; the
                    // two channels are the independent X/Y wobble.
                    half2 n = tex2D(_NoiseTex, sampleUV * _NoiseScale).rg * 2.0h - 1.0h;

                    // _Strength is in screen-UV units. The offset MUST be
                    // multiplied by grabPos.w before tex2Dproj divides by w,
                    // otherwise strength varies with depth and field of view.
                    grabPos.xy += n * (half)_Strength * mask * grabPos.w;
                }

                // Output alpha = 1, no blending: the pixel IS the displaced
                // scene sample.
                fixed4 col = tex2Dproj(_HeatGrabTexture, grabPos);
                col.a = 1.0;
                return col;
            }
            ENDCG
        }
    }
    Fallback Off
}
