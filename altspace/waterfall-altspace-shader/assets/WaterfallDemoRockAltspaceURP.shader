// Waterfall Demo Rock - AltspaceVR / Unity 6000.3.21f1 / URP 17.4.0
// Creator SDK 4.0.46 (13 Dec 2026), standalone Quest assumed, Forward.
// Port of Quest/Waterfall Demo Rock (Unity 2022.3.22f1 Built-in RP).
// Demo-scene rock for the builder preview only: unlit vertex colour x
// procedural detail x fake sun (_SunDir/_Brightness), no lightmaps,
// no lamp/ambient/probe response - exactly as the original. In a real
// world swap in your Altspace Rock & Moss port or a lightmapped URP
// Lit material; delete demo cliff/ground/boulders if not wanted.
// Same 3 properties (Properties block line-identical). Opaque,
// Queue Geometry, Cull Off as original; ShadowCaster + DepthOnly
// passes replace the surface shader's generated caster (demo rock
// casts/receives in the builder scene; only the main directional
// light casts on Quest, hard shadows, 1 cascade, 1024 map).
// NO GrabPass/Scene Color/Scene Depth/opaque texture read, no
// Stencil block (passthrough bit 128 untouched). Stereo macros in
// every pass in this .shader file (Builder VR-shaders check).
// COST: opaque, 2 fbm = 24 hash per covered pixel per eye + shadow
// caster pass when in the main light's shadow camera.
// Optimisation pass (17 Dec 2026): exact-zero _Brightness gate
// only (colour is exactly 0 before fog); no precision change.
// Unity 6 / URP performance kept in: SRP Batcher CBUFFER, half4,
// multi_compile_instancing, fog keyword only.
// Verification: NOT compiled in Unity 6000.3.21f1, NOT Altspace
// Builder upload-validated, NOT Quest frame-time tested.
Shader "Altspace/Waterfall Demo Rock"
{
    Properties
    {
        _Tint ("Tint", Color) = (1,1,1,1)
        _SunDir ("Sun direction", Vector) = (0.55,0.75,0.45,0)
        _Brightness ("Brightness", Range(0,2)) = 1
    }
    SubShader
    {
        Tags { "RenderType"="Opaque" "Queue"="Geometry" "RenderPipeline"="UniversalPipeline" }
        LOD 100
        Pass
        {
            Name "UniversalForward"
            Tags { "LightMode"="UniversalForward" }
            Cull Off
            ZWrite On
            ZTest LEqual
            HLSLPROGRAM
            #pragma vertex vert
            #pragma fragment frag
            #pragma target 3.5
            #pragma multi_compile_instancing
            #pragma multi_compile_fog
            #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Core.hlsl"
            CBUFFER_START(UnityPerMaterial)
                float4 _Tint;
                float4 _SunDir;
                float _Brightness;
            CBUFFER_END
            struct Attributes
            {
                float4 positionOS : POSITION;
                float3 normalOS : NORMAL;
                float4 color : COLOR;
                UNITY_VERTEX_INPUT_INSTANCE_ID
            };
            struct Varyings
            {
                float4 positionCS : SV_POSITION;
                float3 positionWS : TEXCOORD0;
                float3 normalWS : TEXCOORD1;
                float4 color : TEXCOORD2;
                float fogFactor : TEXCOORD3;
                UNITY_VERTEX_INPUT_INSTANCE_ID
                UNITY_VERTEX_OUTPUT_STEREO
            };
            Varyings vert(Attributes input)
            {
                Varyings output;
                UNITY_SETUP_INSTANCE_ID(input);
                UNITY_TRANSFER_INSTANCE_ID(input, output);
                UNITY_INITIALIZE_VERTEX_OUTPUT_STEREO(output);
                output.positionWS = TransformObjectToWorld(input.positionOS.xyz);
                output.positionCS = TransformWorldToHClip(output.positionWS);
                output.normalWS = TransformObjectToWorldNormal(input.normalOS);
                output.color = input.color;
                output.fogFactor = ComputeFogFactor(output.positionCS.z);
                return output;
            }
            float hash(float2 p){ p=fmod(p,64.0); return frac(sin(dot(p, float2(127.1,311.7)))*43758.5453); }
            float noise(float2 p){ float2 i=floor(p), f=frac(p); f=f*f*(3.0-2.0*f);
                return lerp(lerp(hash(i),hash(i+float2(1,0)),f.x), lerp(hash(i+float2(0,1)),hash(i+float2(1,1)),f.x), f.y); }
            float fbm(float2 p){ float v=0.0, a=0.5; for(int i=0;i<3;i++){ v+=a*noise(p); p=p*2.03+17.3; a*=0.5; } return v; }
            half4 frag(Varyings input) : SV_Target
            {
                UNITY_SETUP_INSTANCE_ID(input);
                UNITY_SETUP_STEREO_EYE_INDEX_POST_VERTEX(input);
                float3 col = float3(0.0, 0.0, 0.0);
                if (_Brightness != 0.0)
                {
                    float detail = fbm(input.positionWS.xz*2.2 + input.positionWS.y*1.7);
                    float detail2 = fbm(input.positionWS.xy*3.1 + input.positionWS.z*1.3);
                    col = input.color.rgb * _Tint.rgb * (0.72 + 0.38*detail + 0.18*detail2);
                    float dif = max(dot(normalize(input.normalWS), normalize(_SunDir.xyz)), 0.0);
                    col *= (0.40 + 0.78*dif) * _Brightness;
                }
                col = MixFog(col, input.fogFactor);
                return half4(col, 1.0);
            }
            ENDHLSL
        }
        Pass
        {
            Name "ShadowCaster"
            Tags { "LightMode"="ShadowCaster" }
            ZWrite On
            ZTest LEqual
            ColorMask 0
            Cull Off
            HLSLPROGRAM
            #pragma vertex vert
            #pragma fragment frag
            #pragma target 3.5
            #pragma multi_compile_instancing
            #pragma multi_compile_vertex _ _CASTING_PUNCTUAL_LIGHT_SHADOW
            #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Core.hlsl"
            #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Shadows.hlsl"
            struct Attributes
            {
                float4 positionOS : POSITION;
                float3 normalOS : NORMAL;
                UNITY_VERTEX_INPUT_INSTANCE_ID
            };
            struct Varyings
            {
                float4 positionCS : SV_POSITION;
                UNITY_VERTEX_INPUT_INSTANCE_ID
                UNITY_VERTEX_OUTPUT_STEREO
            };
            Varyings vert(Attributes input)
            {
                Varyings output;
                UNITY_SETUP_INSTANCE_ID(input);
                UNITY_TRANSFER_INSTANCE_ID(input, output);
                UNITY_INITIALIZE_VERTEX_OUTPUT_STEREO(output);
                float3 positionWS = TransformObjectToWorld(input.positionOS.xyz);
                float3 normalWS = TransformObjectToWorldNormal(input.normalOS);
                output.positionCS = GetShadowPositionHClip(positionWS, normalWS);
                return output;
            }
            half4 frag(Varyings input) : SV_Target
            {
                UNITY_SETUP_INSTANCE_ID(input);
                UNITY_SETUP_STEREO_EYE_INDEX_POST_VERTEX(input);
                return 0;
            }
            ENDHLSL
        }
        Pass
        {
            Name "DepthOnly"
            Tags { "LightMode"="DepthOnly" }
            ZWrite On
            ColorMask R
            Cull Off
            HLSLPROGRAM
            #pragma vertex vert
            #pragma fragment frag
            #pragma target 3.5
            #pragma multi_compile_instancing
            #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Core.hlsl"
            struct Attributes
            {
                float4 positionOS : POSITION;
                UNITY_VERTEX_INPUT_INSTANCE_ID
            };
            struct Varyings
            {
                float4 positionCS : SV_POSITION;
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
                return output;
            }
            half4 frag(Varyings input) : SV_Target
            {
                UNITY_SETUP_INSTANCE_ID(input);
                UNITY_SETUP_STEREO_EYE_INDEX_POST_VERTEX(input);
                return 0;
            }
            ENDHLSL
        }
    }
    FallBack Off
}
