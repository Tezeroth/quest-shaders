// LeatherSheen — fresnel-sheen variant for SUEDE / NUBUCK / VELVET only.
//
// Built for: Unity 2022.3.22f1, Built-in Render Pipeline, VRChat Worlds
// SDK 3.10.6, standalone Quest (Android). Worlds only — VRChat restricts
// AVATAR shaders on Quest to VRChat/Mobile; world shaders are not
// restricted, but must be performance-first.
//
// Why this shader exists: Unity's Built-in Standard (and VRChat/Mobile/
// Standard Lite) has NO sheen, clearcoat or fuzz term. Grain leather does
// not need one — its GGX lobe already brightens at grazing angles. Suede
// and velvet are defined by a retro-reflective fibre lobe that sits even
// where there is no specular highlight, and in VR the head always moves,
// so the moving pale rim is the material's defining cue. This shader adds
// exactly one term to the Standard lighting model:
//
//     sheen = pow(1 - NdotV, _SheenPower) * _SheenColor * light
//
// Cost: one pow + a few ALU, ZERO extra texture samples (the sheen mask
// reuses the B channel of the _MetallicGlossMap fetch), zero extra
// passes, zero extra lights. Do NOT use it for grain leather: sheen
// strength there would be <= 0.1 and indistinguishable from a roughness
// tweak — use VRChat/Mobile/Standard Lite for all grain leather instead.
//
// Property names are identical to Unity Standard / Standard Lite so the
// same baked sets swap between shaders without re-export:
//   _MainTex, _BumpMap, _MetallicGlossMap, _OcclusionMap.
// Packed map layout: R = Metallic (0 for leather), G = Occlusion,
// B = sheen/nap mask, A = Smoothness (= 1 - Roughness). Assign the SAME
// packed texture to both _MetallicGlossMap and _OcclusionMap.

Shader "Leather/LeatherSheen"
{
    Properties
    {
        _Color ("Color", Color) = (1,1,1,1)
        _MainTex ("Albedo", 2D) = "white" {}
        _BumpMap ("Normal Map", 2D) = "bump" {}
        _BumpScale ("Normal Scale", Float) = 0.3
        _MetallicGlossMap ("Packed: Metallic(R) Occlusion(G) SheenMask(B) Smoothness(A)", 2D) = "white" {}
        _Metallic ("Metallic (unused when packed map assigned - read from R)", Float) = 0.0
        _Glossiness ("Smoothness Scale", Range(0.0, 1.0)) = 1.0
        _OcclusionMap ("Occlusion (assign the same packed texture)", 2D) = "white" {}
        _OcclusionStrength ("Occlusion Strength", Range(0.0, 1.0)) = 1.0

        [Header(Sheen - suede velvet nubuck only)]
        _SheenColor ("Sheen Color", Color) = (1,1,1,1)
        _SheenStrength ("Sheen Strength", Range(0.0, 1.0)) = 0.6
        _SheenPower ("Sheen Power", Range(3.0, 5.0)) = 4.0
    }

    SubShader
    {
        Tags { "RenderType" = "Opaque" }
        LOD 200

        CGPROGRAM
        #pragma surface surf StandardSheen fullforwardshadows
        #pragma target 3.0
        #pragma multi_compile_instancing

        sampler2D _MainTex;
        sampler2D _BumpMap;
        sampler2D _MetallicGlossMap;
        sampler2D _OcclusionMap;

        fixed4 _Color;
        float _BumpScale;
        float _Metallic;
        float _Glossiness;
        float _OcclusionStrength;

        fixed4 _SheenColor;
        float _SheenStrength;
        float _SheenPower;

        // Sheen mask carried from surf() to the lighting function within
        // the same fragment invocation (reuses the packed-map fetch).
        half _SheenMask;

        struct Input
        {
            float2 uv_MainTex;
        };

        void surf (Input IN, inout SurfaceOutputStandard o)
        {
            fixed4 c = tex2D (_MainTex, IN.uv_MainTex) * _Color;
            o.Albedo = c.rgb;

            fixed4 mg = tex2D (_MetallicGlossMap, IN.uv_MainTex);
            o.Metallic = mg.r;                       // leather maps store 0
            o.Smoothness = mg.a * _Glossiness;
            _SheenMask = mg.b;

            o.Normal = UnpackScaleNormal (tex2D (_BumpMap, IN.uv_MainTex), _BumpScale);
            o.Occlusion = LerpOneTo (tex2D (_OcclusionMap, IN.uv_MainTex).g, _OcclusionStrength);
            o.Alpha = 1.0;
        }

        // Standard lighting + the single fresnel sheen lobe.
        half4 LightingStandardSheen (SurfaceOutputStandard s, half3 viewDir, UnityGI gi)
        {
            half4 c = LightingStandard (s, viewDir, gi);

            float ndv = saturate (dot (s.Normal, viewDir));
            float sheen = pow (1.0 - ndv, _SheenPower);
            half lightLevel = dot (gi.light.color + gi.indirect.diffuse, half3 (0.3333, 0.3333, 0.3333));
            c.rgb += _SheenColor.rgb * (sheen * _SheenStrength * _SheenMask * lightLevel);
            return c;
        }

        void LightingStandardSheen_GI (SurfaceOutputStandard s, UnityGIInput data, inout UnityGI gi)
        {
            LightingStandard_GI (s, data, gi);
        }

        // Deferred path (PC worlds): forwards to Standard. The sheen lobe
        // is forward-only; Quest/Android VRChat renders forward, so the
        // sheen is present on the target platform.
        half4 LightingStandardSheen_Deferred (SurfaceOutputStandard s, half3 viewDir, UnityGI gi,
            out half4 outDiffuseOcclusion, out half4 outSpecSmoothness, out half4 outNormal)
        {
            return LightingStandard_Deferred (s, viewDir, gi, outDiffuseOcclusion, outSpecSmoothness, outNormal);
        }

        ENDCG
    }

    // Fall back to Standard Lite behaviour (no sheen) on anything that
    // cannot run the surface shader above.
    FallBack "VRChat/Mobile/Standard Lite"
}
