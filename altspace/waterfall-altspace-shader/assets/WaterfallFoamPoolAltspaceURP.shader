// Waterfall Foam / Pool / Splash Mist - AltspaceVR / Unity 6000.3.21f1 / URP 17.4.0
// Creator SDK 4.0.46 (13 Dec 2026), standalone Quest assumed, Forward.
// Port of Quest/Waterfall Foam Pool (Unity 2022.3.22f1 Built-in RP,
// VRChat Worlds SDK 3.10.6). Same 20 properties (Properties block
// line-identical), same three modes and maths/constants:
//   Mode 0 Foam Cone (wide flat cone, top-down planar UV 0-1,
//     centre 0.5,0.5, queue 3000 in the builder material)
//   Mode 1 Pool (flat disc fills UV 0-1, +V downstream, queue 2990)
//   Mode 2 Splash Mist (3 open cylinders, U round shell, V 0 base
//     1 top, queue 3020, Mist Amount ~0.5 for 3 shells)
// Mode is whole numbers only: exactly 0, 1 or 2. One material copy
// per mode/object; never share one material across modes.
// Reflection: baked probe via URP GlossyEnvironmentReflection (box
// projection/blending by URP; Probe Blending + Box Projection on in
// URP assets incl. Android, probe Type Baked, Anchor Override set).
// NO GrabPass, NO Scene Color, NO Scene Depth / depth texture, NO
// opaque texture (OFF on Quest in AltspaceVR; shore foam is a manual
// UV radial mask, as the original - no depth fade at intersections).
// No Stencil block: does not write passthrough stencil bit 128.
// Safe BS/Mobile restriction = avatars/inventory, not world materials.
// Stereo macros in this .shader file (Builder VR-shaders check).
// Lighting: unlit pass-through as original; no lamp/ambient/lightmap/
// shadow response. Cast/Receive Shadows Off (no ShadowCaster/
// DepthOnly pass, as original noshadow).
// COST: Blend SrcAlpha OneMinusSrcAlpha, ZWrite Off, Cull Off
// (double-sided). Per covered pixel per eye, hash evals (fbm=12):
// Mode 0: 3 fbm = 36. Mode 1: 7 fbm = 84 max (priciest; pool disc
// is large on screen - keep it no bigger than the visible pool);
// disc corners (r >= 1.02, alpha exactly 0) return before any fbm,
// and interior pixels skip the shore-foam fbm (shallow exactly 0)
// for 72. Mode 2: 2 fbm = 24 per shell layer; 3 shells x 2 faces
// can stack up to 6 layers at the impact point. Zero-alpha pixels
// return before the probe sample in every mode. Invocation counts,
// not frame times. Transparent overdraw stacked with sheet+foam
// is the cost. Optimisation pass (17 Dec 2026): output-identical
// exact-zero / early-out only; no precision change, no new
// keywords or properties. Baseline visual check in Unity/Quest still pending; no
// frame-time gain claimed.
// Unity 6 / URP performance kept in: SRP Batcher CBUFFER (19
// non-texture properties in Properties order), half4 output,
// multi_compile_instancing, coherent uniform _Mode branch (only the
// mode in use computes), fog + reflection-probe keywords only.
// Verification: NOT compiled in Unity 6000.3.21f1, NOT Altspace
// Builder upload-validated, NOT Quest frame-time tested.
Shader "Altspace/Waterfall Foam Pool"
{
    Properties
    {
        [HideInInspector] _MainTex ("Unused (UV source only)", 2D) = "white" {}
        [Header(Shared with Quest Water - copy values across)]
        _DeepColor ("Deep colour - keep pale, probe carries colour", Color) = (0.05,0.11,0.13,1)
        _ShallowColor ("Shallow colour - keep pale", Color) = (0.36,0.49,0.52,1)
        _Clarity ("Clarity (lower = clearer)", Range(0,1)) = 0.55
        _ReflectionStrength ("Reflection strength", Range(0,2)) = 1
        _Roughness ("Reflection roughness", Range(0,1)) = 0.12
        _FresnelPower ("Fresnel power", Range(1,8)) = 5
        _FresnelStrength ("Fresnel strength", Range(0,2)) = 1
        _FoamAmount ("Foam amount", Range(0,2)) = 1.1
        _FoamColor ("Foam colour", Color) = (0.96,0.98,0.99,1)
        _Opacity ("Overall opacity", Range(0,1)) = 1
        [Header(Foam and ripple add ons)]
        _Mode ("Mode (0 Foam Cone, 1 Pool, 2 Splash Mist)", Range(0,2)) = 0
        _MistAmount ("Splash mist amount (Mode 2, 3 shells)", Range(0,2)) = 0.5
        _MistRise ("Splash mist rise speed (Mode 2)", Range(0,4)) = 1.6
        _RippleStrength ("Ripple strength", Range(0,2)) = 0.8
        _EdgeFade ("Edge fade (foam cone)", Range(0.05,1)) = 0.45
        _ImpactCentre ("Impact centre (UV)", Vector) = (0.5,0.5,0,0)
        _FlowSpeed ("Flow speed", Range(0,3)) = 1
        _PoolSpeed ("Pool speed (separate from fall)", Range(0,3)) = 1
        _ShoreFoam ("Depth foam shore width (UV)", Range(0.01,0.4)) = 0.16
    }
    SubShader
    {
        Tags { "RenderType"="Transparent" "Queue"="Transparent" "IgnoreProjector"="True" "RenderPipeline"="UniversalPipeline" }
        LOD 100
        Pass
        {
            Name "UniversalForward"
            Tags { "LightMode"="UniversalForward" }
            Cull Off
            ZWrite Off
            ZTest LEqual
            Blend SrcAlpha OneMinusSrcAlpha
            HLSLPROGRAM
            #pragma vertex vert
            #pragma fragment frag
            #pragma target 3.5
            #pragma multi_compile_instancing
            #pragma multi_compile_fog
            #pragma multi_compile_fragment _ _REFLECTION_PROBE_BLENDING
            #pragma multi_compile_fragment _ _REFLECTION_PROBE_BOX_PROJECTION
            #if UNITY_VERSION >= 60000100
            #pragma multi_compile_fragment _ _REFLECTION_PROBE_ATLAS
            #endif
            #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Core.hlsl"
            #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Lighting.hlsl"
            TEXTURE2D(_MainTex); SAMPLER(sampler_MainTex); // declared, never sampled (UV source only)
            CBUFFER_START(UnityPerMaterial)
                float4 _DeepColor;
                float4 _ShallowColor;
                float _Clarity;
                float _ReflectionStrength;
                float _Roughness;
                float _FresnelPower;
                float _FresnelStrength;
                float _FoamAmount;
                float4 _FoamColor;
                float _Opacity;
                float _Mode;
                float _MistAmount;
                float _MistRise;
                float _RippleStrength;
                float _EdgeFade;
                float4 _ImpactCentre;
                float _FlowSpeed;
                float _PoolSpeed;
                float _ShoreFoam;
            CBUFFER_END
            struct Attributes
            {
                float4 positionOS : POSITION;
                float3 normalOS : NORMAL;
                float4 tangentOS : TANGENT;
                float2 uv : TEXCOORD0;
                UNITY_VERTEX_INPUT_INSTANCE_ID
            };
            struct Varyings
            {
                float4 positionCS : SV_POSITION;
                float2 uv : TEXCOORD0;
                float3 positionWS : TEXCOORD1;
                float3 normalWS : TEXCOORD2;
                float4 tangentWS : TEXCOORD3;
                float fogFactor : TEXCOORD4;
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
                output.tangentWS = float4(TransformObjectToWorldDir(input.tangentOS.xyz), input.tangentOS.w);
                output.uv = input.uv;
                output.fogFactor = ComputeFogFactor(output.positionCS.z);
                return output;
            }
            float hash(float2 p){ p=fmod(p,64.0); return frac(sin(dot(p, float2(127.1,311.7)))*43758.5453); }
            float noise(float2 p){ float2 i=floor(p), f=frac(p); f=f*f*(3.0-2.0*f);
                return lerp(lerp(hash(i),hash(i+float2(1,0)),f.x), lerp(hash(i+float2(0,1)),hash(i+float2(1,1)),f.x), f.y); }
            float fbm(float2 p){ float v=0.0, a=0.5; for(int i=0;i<3;i++){ v+=a*noise(p); p=p*2.03+17.3; a*=0.5; } return v; }
            float3 WFProbe(float3 reflDir, float3 positionWS)
            { return GlossyEnvironmentReflection(reflDir, positionWS, saturate(_Roughness), 1.0); }
            half4 frag(Varyings input) : SV_Target
            {
                UNITY_SETUP_INSTANCE_ID(input);
                UNITY_SETUP_STEREO_EYE_INDEX_POST_VERTEX(input);
                // Exact-zero: alpha would be 0 in every mode and
                // SrcAlpha blending would be a framebuffer no-op.
                if (_Opacity == 0.0) return half4(0.0, 0.0, 0.0, 0.0);
                float t = fmod(_Time.y, 240.0) * _FlowSpeed;
                float2 c = input.uv - _ImpactCentre.xy;
                float r = length(c) * 2.0;
                float3 col; float alpha;
                if (_Mode < 0.5)
                {
                    float ang = atan2(c.y, c.x);
                    float polar = fbm(float2(cos(ang)*2.6, sin(ang)*2.6) + r*0.65 - float2(0.0,t*0.5));
                    float rw = r + (polar-0.5)*0.4;
                    float rings = sin(rw*22.0 - t*5.0) * exp(-r*2.6) * _RippleStrength;
                    float churn = fbm(c*14.0 + fbm(c*8.0 - t*0.6) - float2(0.0, t*1.1));
                    float3 foamCol = lerp(lerp(_ShallowColor.rgb, _FoamColor.rgb, 0.55), _FoamColor.rgb, churn) * (0.85 + 0.25*rings);
                    float core = exp(-r*r*6.0);
                    foamCol = lerp(foamCol, _FoamColor.rgb, core*0.75);
                    float foamAlpha = exp(-r*2.5) * saturate((churn-0.08)*2.6) * (0.26+0.34*_FoamAmount);
                    foamAlpha += core * saturate(churn*2.0) * (0.30+0.35*_FoamAmount);
                    foamAlpha *= 1.0 - smoothstep(1.0-_EdgeFade, 1.0, r);
                    alpha = saturate(foamAlpha) * _Opacity;
                    // Alpha 0 (cone edge, dead churn): return before
                    // normal/fresnel/probe. Blend no-op, identical.
                    if (alpha == 0.0) return half4(0.0, 0.0, 0.0, 0.0);
                    float3 N = normalize(input.normalWS);
                    float3 T = normalize(input.tangentWS.xyz);
                    float3 B = normalize(cross(N, T) * input.tangentWS.w);
                    float3 V = normalize(GetCameraPositionWS() - input.positionWS);
                    float3 nTS = normalize(float3(churn-0.5, rings*0.12, 1.0));
                    float3 nWS = normalize(T*nTS.x + B*nTS.y + N*nTS.z);
                    float fres = 0.16 + pow(1.0 - saturate(dot(V, nWS)), _FresnelPower) * _FresnelStrength;
                    col = foamCol;
                    if (_ReflectionStrength != 0.0)
                        col = lerp(foamCol, WFProbe(reflect(-V, nWS), input.positionWS), saturate(fres * _ReflectionStrength) * 0.35);
                }
                else if (_Mode < 1.5)
                {
                    // Alpha first: disc corners (r >= 1.02) are
                    // exactly 0 and return before any fbm/atan2.
                    alpha = 0.96 * lerp(0.55,1.0,_Clarity) * (1.0 - smoothstep(0.94, 1.02, r)) * _Opacity;
                    if (alpha == 0.0) return half4(0.0, 0.0, 0.0, 0.0);
                    float tp = fmod(_Time.y, 240.0) * _PoolSpeed;
                    float ang = atan2(c.y, c.x);
                    float polar = fbm(float2(cos(ang)*2.6, sin(ang)*2.6) + r*0.65 - float2(0.0,tp*0.5));
                    float rw = r + (polar-0.5)*0.4;
                    float rings = sin(rw*22.0 - tp*5.0) * exp(-r*2.6) * _RippleStrength;
                    float pr = max(r*0.5, 0.001);
                    float2 flow = (c/pr)*exp(-pr*2.4)*1.3 + float2(0.0, 1.55);
                    float2 fp = input.uv*7.0 - float2(0.0, tp*0.85);
                    float pn  = fbm(fp + fbm(fp*0.8 + float2(0.0,-tp*0.3))*1.4);
                    float pn2 = fbm(input.uv*18.9 - float2(tp*0.55, tp*0.35) + 31.0);
                    float3 poolCol = lerp(_DeepColor.rgb, _ShallowColor.rgb, pn*0.6 + pn2*0.25)
                                   + max(rings,0.0)*0.12;
                    float flecks = smoothstep(0.78,0.94, fbm(input.uv*11.0 - flow*tp*0.9 + 13.0))
                                 * exp(-pr*7.6);
                    poolCol = lerp(poolCol, _FoamColor.rgb, flecks*(0.14+0.26*_FoamAmount));
                    float shoreD = 0.5 - length(c);
                    float shallow = 1.0 - smoothstep(0.0, _ShoreFoam, shoreD);
                    // Interior: shallow is exactly 0, so shoreFoam
                    // is exactly 0 whatever the fbm returns - skip
                    // it there (bit-identical).
                    float shoreFoam = 0.0;
                    if (shallow > 0.0)
                        shoreFoam = shallow * smoothstep(0.45,0.8, fbm(input.uv*18.0 - float2(0.0,tp*0.7)))
                                    * (0.55 + 0.45*sin(shoreD*48.0 - tp*2.4));
                    poolCol = lerp(poolCol, _FoamColor.rgb, saturate(shoreFoam)*(0.18+0.30*_FoamAmount));
                    poolCol = lerp(poolCol, _ShallowColor.rgb*1.12, shallow*0.22);
                    float3 N = normalize(input.normalWS);
                    float3 T = normalize(input.tangentWS.xyz);
                    float3 B = normalize(cross(N, T) * input.tangentWS.w);
                    float3 V = normalize(GetCameraPositionWS() - input.positionWS);
                    float3 nTS = normalize(float3((pn-0.5)*0.55+(pn2-0.5)*0.3,
                                                (fbm(fp*1.6+7.0)-0.5)*0.55 + rings*0.10, 1.0));
                    float3 nWS = normalize(T*nTS.x + B*nTS.y + N*nTS.z);
                    float fres = 0.16 + pow(1.0 - saturate(dot(V, nWS)), _FresnelPower) * _FresnelStrength;
                    col = poolCol;
                    if (_ReflectionStrength != 0.0)
                        col = lerp(poolCol, WFProbe(reflect(-V, nWS), input.positionWS), saturate(fres * _ReflectionStrength));
                }
                else
                {
                    float2 mp = input.uv;
                    float mistEdge = smoothstep(0.0,0.16,mp.y) * (1.0 - smoothstep(0.38,1.0,mp.y));
                    // Exact-zero: alpha saturates to 0 in both cases.
                    if (mistEdge == 0.0 || _MistAmount <= 0.0) return half4(0.0, 0.0, 0.0, 0.0);
                    float ang = mp.x * 6.2831853;
                    float2 ring = float2(cos(ang), sin(ang));
                    float mn  = fbm(ring*1.6 + float2(0.0, mp.y*2.2 - t*_MistRise));
                    float mn2 = fbm(ring*2.7 + float2(9.0, mp.y*3.4 - t*_MistRise*1.6));
                    float3 N = normalize(input.normalWS);
                    float3 V = normalize(GetCameraPositionWS() - input.positionWS);
                    // dot(V, geometric normal) = tangent-space view.z of the
                    // original: full density facing you, zero at silhouette.
                    float mistSoft = pow(abs(dot(V, N)), 1.4);
                    alpha = saturate(mistEdge * smoothstep(0.34,0.82,mn*0.7+mn2*0.45)
                              * 0.6 * _MistAmount * mistSoft) * _Opacity;
                    if (alpha == 0.0) return half4(0.0, 0.0, 0.0, 0.0);
                    col = _FoamColor.rgb;
                    if (_ReflectionStrength != 0.0)
                        col = lerp(_FoamColor.rgb, WFProbe(reflect(-V, N), input.positionWS), 0.3*_ReflectionStrength);
                }
                col = MixFog(col, input.fogFactor);
                return half4(col, alpha);
            }
            ENDHLSL
        }
    }
    FallBack Off
}
