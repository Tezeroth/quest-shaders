// Waterfall (river + lip + fall sheet) - AltspaceVR / Unity 6000.3.21f1 / URP 17.4.0
// Creator SDK 4.0.46 (13 Dec 2026), standalone Quest assumed, Forward.
// Port of Quest/Waterfall (Unity 2022.3.22f1 Built-in RP, VRChat Worlds
// SDK 3.10.6). Same 19 properties (Properties block line-identical),
// same flow/foam/breakup maths and constants, same vertex shaping.
// One ribbon mesh river->lip->pool, ONE material, one flow phase:
// river is NOT a separate strip. Local axes X across (origin centred),
// Y up, Z out of the cliff face; UV V=0 source, V=1 base, Lip Position
// V at the lip. 60+ rows (builder mesh: 140 rows x 28 cols).
// Reflection: baked reflection probe via URP GlossyEnvironmentReflection
// (box projection/blending by URP; keep Probe Blending + Box Projection
// on in URP assets incl. Android, probe Type Baked, Anchor Override set).
// NO GrabPass, NO Scene Color, NO Scene Depth / depth texture, NO
// opaque texture: opaque/depth screen textures are OFF on Quest in
// AltspaceVR and this shader reads neither (as the VRChat original).
// No Stencil block: does not write passthrough stencil bit 128.
// Safe-level BS/Mobile restriction applies to other players' avatars/
// inventory, not world scene materials. Stereo macros are in this
// .shader file (Builder VR-shaders check reads it).
// Lighting, honestly: unlit pass-through as original - pale Deep/Shallow
// base blended toward the probe by Fresnel, foam colour, sun glint from
// _SunColor (fixed, not the scene sun), no lamp/ambient/lightmap/shadow
// response. Cast Shadows Off, Receive Shadows Off on the renderer
// (no ShadowCaster/DepthOnly pass, as original noshadow).
// COST: Queue Transparent+10 (3010), Blend SrcAlpha OneMinusSrcAlpha,
// ZWrite Off, Cull Off (double-sided: back face is a second fragment
// layer where both faces cover the pixel). Fragment hash evals per
// covered pixel per eye: 5 fbm + 3 noise = 72 max (river + lip band);
// fall pixels below the band skip both river fbm (river exactly 0,
// lerp identity) = 48. Zero-alpha pixels (breakup holes, edge fade)
// return before foam colour / probe sample / glint noise. One baked
// probe cubemap tap per surviving pixel (two if probe blending).
// Invocation counts, not frame times. Overdraw is the Quest cost.
// Optimisation pass (17 Dec 2026): output-identical exact-zero /
// early-out / reuse only; no precision change, no new keywords or
// properties. Baseline visual check in Unity/Quest still pending; no frame-time gain
// claimed.
// Unity 6 / URP performance kept in: SRP Batcher CBUFFER (all 18
// non-texture properties in Properties order), half4 output,
// multi_compile_instancing, fog + reflection-probe keywords only
// (Strip Unused Variants keeps used combinations).
// Verification: NOT compiled in Unity 6000.3.21f1, NOT Altspace
// Builder upload-validated, NOT Quest frame-time tested.
Shader "Altspace/Waterfall"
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
        _SunGlint ("Sun glint", Range(0,4)) = 1.6
        _SunColor ("Sun colour", Color) = (1,0.88,0.66,1)
        _FresnelPower ("Fresnel power", Range(1,8)) = 5
        _FresnelStrength ("Fresnel strength", Range(0,2)) = 1
        _FoamAmount ("Foam amount", Range(0,2)) = 1.1
        _FoamColor ("Foam colour", Color) = (0.96,0.98,0.99,1)
        _Opacity ("Overall opacity", Range(0,1)) = 1
        [Header(Waterfall add ons)]
        _FlowSpeed ("Flow speed", Range(0,3)) = 1.1
        _LipCurve ("Lip curve (0 if mesh pre-bent)", Range(0,2)) = 0
        _TubeNarrow ("Tube narrowing at lip (0 if mesh pre-shaped)", Range(0,0.9)) = 0
        _FallSpread ("Extra fall spread (0 if mesh pre-shaped)", Range(0,1)) = 0
        _RiverWidth ("River width (1 if mesh pre-shaped)", Range(0.5,2)) = 1
        _LipV ("Lip position V (river above, fall below)", Range(0.05,0.95)) = 0.62
    }
    SubShader
    {
        Tags { "RenderType"="Transparent" "Queue"="Transparent+10" "IgnoreProjector"="True" "RenderPipeline"="UniversalPipeline" }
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
            TEXTURE2D(_MainTex); SAMPLER(sampler_MainTex); // declared, never sampled (UV source only, as original)
            CBUFFER_START(UnityPerMaterial)
                float4 _DeepColor;
                float4 _ShallowColor;
                float _Clarity;
                float _ReflectionStrength;
                float _Roughness;
                float _SunGlint;
                float4 _SunColor;
                float _FresnelPower;
                float _FresnelStrength;
                float _FoamAmount;
                float4 _FoamColor;
                float _Opacity;
                float _FlowSpeed;
                float _LipCurve;
                float _TubeNarrow;
                float _FallSpread;
                float _RiverWidth;
                float _LipV;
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
                // Vertex shaping verbatim from the VRChat original (object
                // space). Defaults leave a pre-shaped ribbon untouched.
                float3 posOS = input.positionOS.xyz;
                float vv = input.uv.y;
                float fall = smoothstep(_LipV, 1.0, vv);
                // Neutral shaping defaults (0,0,0,1 - pre-shaped mesh)
                // are the identity: widthF 1, offsets 0. Skip the
                // exp/pow/smoothstep work only in that exact case.
                if (_LipCurve != 0.0 || _TubeNarrow != 0.0 || _FallSpread != 0.0 || _RiverWidth != 1.0)
                {
                    float lipBand = exp(-pow((vv - _LipV) / 0.10, 2.0));
                    float widthF = lerp(_RiverWidth, 1.0, smoothstep(_LipV - 0.28, _LipV + 0.02, vv));
                    widthF = lerp(widthF, 1.0 + _FallSpread, fall);
                    posOS.x *= widthF * (1.0 - _TubeNarrow * lipBand * 0.5);
                    posOS.z -= lipBand * _LipCurve * 0.35;
                    posOS.y += lipBand * _LipCurve * 0.10;
                }
                float flutter = sin(fmod(_Time.y,240.0)*3.0 + vv*14.0 + input.uv.x*7.0) * 0.03 * fall*fall;
                posOS += input.normalOS * flutter;
                output.positionWS = TransformObjectToWorld(posOS);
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
            // URP baked reflection probe (replaces Built-in unity_SpecCube0 +
            // manual WFBoxProject + DecodeHDR). Box projection / blending are
            // done by URP when Probe Blending + Box Projection are on in the
            // URP assets (incl. Android) and the keywords above are compiled.
            // lod 0..6 maps to perceptual roughness 0..1, keeping _Roughness.
            float3 WFProbe(float3 reflDir, float3 positionWS)
            {
                return GlossyEnvironmentReflection(reflDir, positionWS, saturate(_Roughness), 1.0);
            }
            float3 WFTangentNormal(float3 nTS, float3 T, float3 B, float3 N)
            { return normalize(T*nTS.x + B*nTS.y + N*nTS.z); }
            half4 frag(Varyings input) : SV_Target
            {
                UNITY_SETUP_INSTANCE_ID(input);
                UNITY_SETUP_STEREO_EYE_INDEX_POST_VERTEX(input);
                // Exact-zero: alpha would be 0 and SrcAlpha blending
                // would leave the framebuffer unchanged.
                if (_Opacity == 0.0) return half4(0.0, 0.0, 0.0, 0.0);
                float u = input.uv.x * 2.0 - 1.0;
                float absU = abs(u);
                float vv = input.uv.y;
                float f = saturate((vv - _LipV) / max(1.0 - _LipV, 0.001));
                float river = 1.0 - smoothstep(_LipV - 0.06, _LipV + 0.06, vv);
                float fallMix = 1.0 - river;
                float t = fmod(_Time.y, 240.0) * _FlowSpeed;
                float strand = 0.72 + 0.62*noise(float2(input.uv.x*5.0, 3.7));
                float scroll = vv*4.2 - 0.55*f*f - t*strand;
                float warp = (fbm(float2(input.uv.x*3.0, scroll*0.55)) - 0.5) * 0.55;
                float streak  = fbm(float2(input.uv.x*10.0 + warp,        scroll*1.05));
                float streak2 = fbm(float2(input.uv.x*24.0 + 31.0 + warp*1.7, scroll*2.1 - t*0.7));
                if (river > 0.0)
                {
                    // River pattern only where the crossfade uses it.
                    // Below the band river is exactly 0 and
                    // lerp(streak, rN, 0) == streak, so skipping both
                    // river fbm there is bit-identical.
                    float rN = fbm(float2(input.uv.x*6.0, scroll*0.55));
                    float rStreak = fbm(float2(input.uv.x*13.0, scroll*1.1 - t*0.3));
                    streak = lerp(streak, rN, river); streak2 = lerp(streak2, rStreak, river);
                }
                // Alpha before colour: zero-alpha pixels (breakup
                // holes, edge fade) return before foam colour, the
                // probe sample and glint noise. Alpha 0 under
                // SrcAlpha blending is a framebuffer no-op, so this
                // is output-identical (plain return, no discard).
                float edgeFall = 1.0 - smoothstep(0.68, 1.0, absU + 0.22*(noise(float2(vv*9.0, t*0.4))-0.5));
                float edgeRiver = 1.0 - smoothstep(0.72, 1.0, absU);
                float edge = lerp(edgeFall, edgeRiver, river);
                float holeD = streak + (1.0-f)*0.34;
                float breakup = smoothstep(0.30, 0.72, holeD);
                float body = smoothstep(0.16, 0.74, streak*0.72 + streak2*0.45);
                float alpha = lerp(body*breakup, 0.97, river) * edge * smoothstep(0.0, 0.05, vv);
                alpha = alpha * _Opacity * lerp(0.55, 1.0, _Clarity);
                if (alpha == 0.0) return half4(0.0, 0.0, 0.0, 0.0);
                float3 col = lerp(_DeepColor.rgb, _ShallowColor.rgb, streak*0.85 + 0.12);
                col = lerp(col, float3(0.88,0.94,0.96), f*f*0.52*fallMix);
                col = lerp(col, float3(0.92,0.96,0.97), (1.0-absU)*0.20*fallMix);
                col = lerp(col, _DeepColor.rgb*0.85, river*0.35);
                float lipFoam = exp(-pow((vv - _LipV + 0.02) / 0.07, 2.0));
                float bankFoam = smoothstep(0.78,0.97,absU)*river*smoothstep(0.45,0.80,streak2);
                float foamW = saturate(smoothstep(0.60,0.92,streak2)*(0.22+0.78*fallMix) + bankFoam*0.8
                              + lipFoam*smoothstep(0.42,0.80,streak2)*0.85
                              + smoothstep(0.72,1.0,f)*0.65) * _FoamAmount;
                float foamSat = saturate(foamW);
                col = lerp(col, _FoamColor.rgb, foamSat*0.9);
                float holeRim = smoothstep(0.30,0.48,holeD)*(1.0-smoothstep(0.48,0.72,holeD));
                col = lerp(col, _FoamColor.rgb, holeRim*fallMix*0.65);
                float3 N = normalize(input.normalWS);
                float3 T = normalize(input.tangentWS.xyz);
                float3 B = normalize(cross(N, T) * input.tangentWS.w);
                float3 V = normalize(GetCameraPositionWS() - input.positionWS);
                float3 nTS = normalize(float3(streak-0.5, streak2-0.5, 1.0));
                float3 nWS = WFTangentNormal(nTS, T, B, N);
                float ndv = saturate(dot(V, nWS));
                float fres = 0.16 + pow(1.0 - ndv, _FresnelPower) * _FresnelStrength;
                fres = lerp(fres, max(fres, 0.62), river);
                if (_ReflectionStrength != 0.0)
                {
                    // Exact-zero gate: at 0 the lerp factor is 0 and
                    // col is unchanged, so skip the probe sample.
                    float3 refl = WFProbe(reflect(-V, nWS), input.positionWS);
                    col = lerp(col, refl, saturate(fres * _ReflectionStrength * (1.0 - foamSat*0.75)));
                }
                float glint = 0.0;
                if (_SunGlint != 0.0) glint = pow(noise(float2(input.uv.x*36.0, scroll*13.0)), 6.0);
                col += (_SunColor.rgb * glint * _SunGlint * 0.35
                    + float3(0.75,0.86,0.90)*pow(1.0-ndv,2.0)*0.10*fallMix)
                    * saturate(alpha * 1.6);
                col = MixFog(col, input.fogFactor);
                return half4(col, alpha);
            }
            ENDHLSL
        }
    }
    FallBack Off
}
