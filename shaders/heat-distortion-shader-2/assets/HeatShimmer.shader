// HeatShimmer.shader — Tier 1 (default, Quest-safe) FAKE heat shimmer for VRChat.
// Unity 2022.3.22f1, Built-in Render Pipeline, VRChat Worlds SDK 3.10.6, standalone Quest.
//
// A FAKE shimmer: this shader never reads the scene. It draws one open cylinder
// above the heat source and modulates a faint alpha veil with ONE fetch of a
// tileable RG noise texture, so the air above a fire looks alive against a dark
// or busy background. It does NOT bend the background behind it — for true
// refraction use HeatDistortion.shader (Tier 2, GrabPass) and profile on device.
//
// CORRECTED PARAMETERS (2026-12-23 correction research): the previous values
// came from a full-screen desktop teaching demo whose units were fractions of
// screen height; on this sub-metre volume its effective scroll was only about
// 0.09–0.10 UV/s — the "far too slow" fault. The canonical definitions here:
//   _VolumeHeight = 0.75 m (canonical campfire-scale volume)
//   _ScrollSpeed is a TRUE UV/s translation of the pattern:
//       sampleUV = uv + float2(_ScrollSpeed.x, -_ScrollSpeed.y) * time
//       noise    = tex2D(_NoiseTex, sampleUV * _NoiseScale)
//   so a feature's world rise speed = _ScrollSpeed.y * _VolumeHeight.
//   Default rise 1.0 m/s / 0.75 m = _ScrollSpeed (0, 1.33) UV/s.
//
// Cost: one small transparent draw call, ONE noise texture fetch per fragment,
// no GrabPass, no scene copy, no depth texture, no keywords. All gating is by
// uniform: set Peak alpha to 0 and the fragment work is skipped by a uniform
// branch (the draw itself remains until you remove the mesh or the renderer).
//
// Apply to an open cylinder (no caps), base radius ~0.30 m, top radius ~0.42 m
// (a real plume widens as it rises), height 0.75 m, base at the flame tips.
// UV v = 0 at the base, 1 at the top. Vertex colour alpha (color.a) fades the
// effect, so a particle system or hand-painted vertex alpha can drive it.

Shader "Quest/HeatShimmer"
{
    Properties
    {
        _NoiseTex ("Noise texture (tileable RG noise, 256x256)", 2D) = "white" {}
        _PeakAlpha ("Peak alpha", Range(0, 0.12)) = 0.06
        _ShimmerContrast ("Shimmer contrast (brightness swing)", Range(0, 0.15)) = 0.05
        _NoiseScale ("Noise scale (cells across UV)", Range(12, 16)) = 14
        _ScrollSpeed ("Scroll speed (UV/s, X = sway, Y = rise)", Vector) = (0, 1.33, 0, 0)
        _FalloffPower ("Falloff power (strength vs height)", Range(1.0, 2.5)) = 1.7
        _VolumeHeight ("Volume height (m, scaling reference)", Range(0.3, 1.5)) = 0.75
    }
    SubShader
    {
        Tags { "RenderType" = "Transparent" "Queue" = "Transparent" "IgnoreProjector" = "True" "ForceNoShadowCasting" = "True" }
        LOD 100

        Blend SrcAlpha OneMinusSrcAlpha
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
                float3 normal : NORMAL;
                float2 uv : TEXCOORD0;
                fixed4 color : COLOR;
                UNITY_VERTEX_INPUT_INSTANCE_ID
            };

            struct v2f
            {
                float4 vertex : SV_POSITION;
                float2 uv : TEXCOORD0;
                fixed4 color : COLOR;
                float3 worldNormal : TEXCOORD1;
                float3 worldViewDir : TEXCOORD2;
                UNITY_VERTEX_OUTPUT_STEREO
            };

            sampler2D _NoiseTex;
            float _PeakAlpha;
            float _ShimmerContrast;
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
                o.worldNormal = UnityObjectToWorldNormal(v.normal);
                float3 worldPos = mul(unity_ObjectToWorld, v.vertex).xyz;
                o.worldViewDir = _WorldSpaceCameraPos - worldPos;
                return o;
            }

            fixed4 frag (v2f i) : SV_Target
            {
                UNITY_SETUP_STEREO_EYE_INDEX_POST_VERTEX(i);

                // Uniform gate: at 0 the noise fetch is skipped entirely.
                if (_PeakAlpha <= 0.0)
                    return fixed4(0, 0, 0, 0);

                // Canonical scroll: _ScrollSpeed is a true UV/s translation.
                // Rise speed in m/s = _ScrollSpeed.y * _VolumeHeight
                // (default 1.33 * 0.75 = 1.0 m/s). If you resize the volume,
                // set _ScrollSpeed.y = rise m/s / _VolumeHeight.
                float2 sampleUV = i.uv + float2(_ScrollSpeed.x, -_ScrollSpeed.y) * _Time.y;

                // ONE fetch of the shared tileable RG noise texture. The two
                // independent channels give the field its variation; there is
                // no per-pixel procedural noise and no second layer.
                half2 n = tex2D(_NoiseTex, sampleUV * _NoiseScale).rg;
                half field = (n.r + n.g) * 0.5h;

                // Falloff: distortion STRENGTH fades with height, derived from
                // the plume centreline falloff (temperature excess ~ height^-5/3).
                // The scroll SPEED does not fade — plume velocity falls only as
                // height^-1/3, so the pattern keeps rising; the strength dies.
                float heightFade = pow(1.0 - saturate(i.uv.y), _FalloffPower);

                // Centre/chord mask — NOT fresnel. The optical path through a
                // cylinder is longest through the centre of the silhouette and
                // zero at the edges, so the mask peaks face-on (abs(NdotV) = 1)
                // and reaches 0 at the silhouette edge. A fresnel (edge-strong)
                // mask is physically backwards for this volume.
                float3 N = normalize(i.worldNormal);
                float3 V = normalize(i.worldViewDir);
                half chord = abs(dot(N, V));
                half mask = heightFade * chord * i.color.a;

                // Fake cue: a faint veil whose brightness wobbles by
                // +/- _ShimmerContrast around 1.0. Without the contrast term a
                // flat-alpha cylinder reads as smoke, not heat.
                half brightness = 1.0h + (field - 0.5h) * 2.0h * (half)_ShimmerContrast;
                half3 veil = half3(1.0h, 0.97h, 0.92h) * brightness;

                half a = (half)_PeakAlpha * field * mask;
                return fixed4(veil, a);
            }
            ENDCG
        }
    }
    Fallback Off
}
