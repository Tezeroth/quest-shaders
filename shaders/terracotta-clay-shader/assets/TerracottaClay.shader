// Terracotta & Clay — VRChat Quest (standalone) world shader
// Unity 2022.3.22f1, Built-in Render Pipeline, VRChat Worlds SDK 3.10.6.
// Library #45. One shared shader for the terracotta / brick / plaster family.
//
// Cost: 3 texture samples per pixel (Albedo + Normal + Packed) plus 1 shared
// macro-variation sample. Opaque only. No POM, no triplanar, no transparency,
// no keywords for features — every control below is a plain uniform, so there
// is exactly one shader variant to compile and warm.
//
// Texture packing (custom route, written on every texture's README entry):
//   _MainTex    Albedo, sRGB. Colour comes from iron oxide + firing; no baked
//               lighting or AO in this map.
//   _BumpMap    Tangent-space normal, OpenGL (+Y). Do NOT flip green for Unity.
//   _PackedMap  R = Ambient Occlusion
//               G = Roughness (NOT smoothness — Smoothness = 1 - Roughness)
//               B = Wet mask (pores / grout / base wet first)
//               A = Weather mask (where efflorescence / moss sits; carried for
//                   your own extensions — the shipped lighting does not read it)
//   _MacroNoise Shared low-frequency noise, sampled in world space.
//
// Variants (New / Aged / Efflorescence / Mossy / DarkFired / PartialGlaze and
// the PlainPot strip) are TEXTURE variants — swap the three maps, keep this
// shader and one material per variant. Wetness is the slider below, never a
// separate "wet" texture set. Never tint a material green and call it mossy.
Shader "Terracotta/TerracottaClay"
{
    Properties
    {
        _Color ("Tint", Color) = (1,1,1,1)
        _MainTex ("Albedo (sRGB)", 2D) = "white" {}
        _BumpMap ("Normal (OpenGL)", 2D) = "bump" {}
        _PackedMap ("Packed (R=AO, G=Rough, B=WetMask, A=Weather)", 2D) = "white" {}
        _MacroNoise ("Macro Variation Noise (shared)", 2D) = "gray" {}
        _NormalStrength ("Normal Strength", Range(0, 2)) = 0.6
        _Wetness ("Wetness", Range(0, 1)) = 0
        _WetRoughness ("Wet Roughness Target (extrapolated — tune on device)", Range(0.2, 0.8)) = 0.55
        _MacroStrength ("Macro Variation Strength", Range(0, 0.5)) = 0.35
        _MacroScale ("Macro Scale (metres per repeat)", Range(2, 60)) = 30
    }
    SubShader
    {
        Tags { "RenderType"="Opaque" "Queue"="Geometry" }
        LOD 200

        CGPROGRAM
        #pragma surface surf Standard fullforwardshadows vertex:vert
        #pragma target 3.0
        #pragma multi_compile_instancing

        sampler2D _MainTex;
        sampler2D _BumpMap;
        sampler2D _PackedMap;
        sampler2D _MacroNoise;

        fixed4 _Color;
        half _NormalStrength;
        half _Wetness;
        half _WetRoughness;
        half _MacroStrength;
        half _MacroScale;

        struct Input
        {
            float2 uv_MainTex;
            float2 macroUV;   // filled in by the vertex function below
        };

        // Pick the macro-noise projection by the surface's dominant world axis
        // (one sample total — this is NOT triplanar PBR, just a 30 m luminance
        // wash, so a hard axis switch is invisible at this frequency).
        void vert (inout appdata_full v, out Input o)
        {
            UNITY_INITIALIZE_OUTPUT(Input, o);
            float3 wp = mul(unity_ObjectToWorld, v.vertex).xyz;
            float3 wn = UnityObjectToWorldNormal(v.normal);
            float3 an = abs(wn);
            float2 muv = (an.y >= an.x && an.y >= an.z) ? wp.xz
                       : (an.x >= an.z) ? wp.zy : wp.xy;
            o.macroUV = muv / max(_MacroScale, 0.001);
        }

        void surf (Input IN, inout SurfaceOutputStandard o)
        {
            // Sample 3 of 3: packed data.
            fixed4 packed = tex2D(_PackedMap, IN.uv_MainTex);
            half wetMask = packed.b;
            half wet = _Wetness * wetMask;

            // Sample 1 of 3: albedo. Sample 4 (shared): macro variation.
            fixed4 alb = tex2D(_MainTex, IN.uv_MainTex) * _Color;
            half macro = tex2D(_MacroNoise, IN.macroUV).r;
            half macroF = 1.0 + (macro - 0.5) * _MacroStrength;
            alb.rgb *= macroF;

            // Wet state (uniform transform of the same pattern): water replaces
            // air in the pores, so the clay darkens and saturates, and the
            // roughness falls toward the wet target band (0.45–0.65, an
            // extrapolated art value — no terracotta-specific source; A/B it
            // on the headset).
            half lum = dot(alb.rgb, half3(0.3333, 0.3333, 0.3333));
            alb.rgb = lerp(half3(lum, lum, lum), alb.rgb, 1.0 + 0.25 * wet);
            alb.rgb *= (1.0 - 0.35 * wet);

            half rough = packed.g;
            rough = clamp(rough + (macro - 0.5) * _MacroStrength * 0.5, 0.03, 1.0);
            rough = lerp(rough, _WetRoughness, wet);

            // Sample 2 of 3: normal. Water filling the pores softens relief
            // slightly, so normal strength eases down as wetness rises.
            o.Normal = UnpackScaleNormal(tex2D(_BumpMap, IN.uv_MainTex),
                                         _NormalStrength * (1.0 - 0.25 * wet));

            o.Albedo = alb.rgb;
            o.Metallic = 0.0;              // clay is dielectric everywhere
            o.Smoothness = 1.0 - rough;    // Smoothness = 1 - Roughness
            o.Occlusion = packed.r;
            o.Alpha = 1.0;
        }
        ENDCG
    }
    FallBack "Diffuse"
}
