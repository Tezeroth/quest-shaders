// Quest/NeonSign — single-pass unlit neon sign shader for VRChat worlds on
// standalone Quest. Unity 2022.3.22f1, Built-in Render Pipeline,
// VRChat Worlds SDK 3.10.6. Does NOT work in URP or HDRP.
//
// One pass, one SDF texture sample (Route A), three glow falloffs computed
// in-shader from a single distance value, flicker fully in-shader from
// per-letter seeds in vertex colour R. No bloom, no realtime lights,
// no scripts, no keyword variants — features gate on uniforms.
//
// Modes (_Mode): 0 Painted, 1 SDF (default), 2 Tube, 3 Splash.
// See README.md for the full setup guide.

Shader "Quest/NeonSign"
{
    Properties
    {
        [Enum(Painted,0,SDF,1,Tube,2,Splash,3)] _Mode ("Mode", Float) = 1
        [HDR] _Color ("Tube colour (hue)", Color) = (1, 0.22, 0.03, 1)
        _MainTex ("Painted / splash texture", 2D) = "white" {}
        _SDFTex ("SDF atlas (A = distance, edge at 0.5)", 2D) = "white" {}
        _SDFSpread ("SDF spread (texture units per tube radius)", Range(0.02, 0.5)) = 0.125
        _CoreGain ("Core gain", Range(0, 12)) = 6
        _HaloGain ("Halo gain", Range(0, 6)) = 2
        _BathGain ("Bath gain", Range(0, 2)) = 0.4
        _CoreRadius ("Core radius (tube radii)", Range(0.05, 1)) = 0.3
        _HaloRadius ("Halo radius (tube radii)", Range(0.2, 3)) = 1
        _BathRadius ("Bath radius (tube radii)", Range(1, 10)) = 4
        _Seed ("Sign seed", Float) = 0
        _FaultSeed ("Faulty letter seed (-1 = none)", Float) = 0.15
        _FaultAmount ("Fault amount", Range(0, 1)) = 0.75
        _On ("Master on/off", Range(0, 1)) = 1
        _IgnitionTime ("Ignition start time (Udon sets this to replay)", Float) = 0
        [Enum(UnityEngine.Rendering.BlendMode)] _SrcBlend ("Src blend", Float) = 1
        [Enum(UnityEngine.Rendering.BlendMode)] _DstBlend ("Dst blend", Float) = 1
        [Enum(Off,0,On,1)] _ZWrite ("ZWrite (On for Tube mode)", Float) = 0
        [Enum(Off,0,Front,1,Back,2)] _Cull ("Cull (Back for Tube mode)", Float) = 0
    }

    SubShader
    {
        Tags { "Queue" = "Transparent" "RenderType" = "Transparent" "IgnoreProjector" = "True" }
        LOD 100

        Pass
        {
            Blend [_SrcBlend] [_DstBlend]
            ZWrite [_ZWrite]
            Cull [_Cull]

            CGPROGRAM
            #pragma vertex vert
            #pragma fragment frag
            #pragma target 3.0
            #include "UnityCG.cginc"

            float _Mode;
            float4 _Color;
            sampler2D _MainTex;
            float4 _MainTex_ST;
            sampler2D _SDFTex;
            float4 _SDFTex_ST;
            float _SDFSpread;
            float _CoreGain, _HaloGain, _BathGain;
            float _CoreRadius, _HaloRadius, _BathRadius;
            float _Seed, _FaultSeed, _FaultAmount, _On, _IgnitionTime;

            struct appdata
            {
                float4 vertex : POSITION;
                float2 uv : TEXCOORD0;
                float3 normal : NORMAL;
                float4 color : COLOR;   // R channel = per-letter seed (letter index x 0.05)
            };

            struct v2f
            {
                float4 pos : SV_POSITION;
                float2 uv : TEXCOORD0;
                float4 color : COLOR;
                float3 worldPos : TEXCOORD1;
                float3 worldNormal : TEXCOORD2;
            };

            v2f vert(appdata v)
            {
                v2f o;
                o.pos = UnityObjectToClipPos(v.vertex);
                o.uv = v.uv;
                o.color = v.color;
                o.worldPos = mul(unity_ObjectToWorld, v.vertex).xyz;
                o.worldNormal = UnityObjectToWorldNormal(v.normal);
                return o;
            }

            float hash11(float p)
            {
                p = frac(p * 0.1031);
                p *= p + 33.33;
                p *= p + p;
                return frac(p);
            }

            // Ignition strike for one letter. lt = seconds since this letter's
            // strike moment. Stepped/binary like a real tube striking:
            // lit 0.07 s, dark 0.13 s, then full; some letters stutter once more.
            float ignite(float lt, float h)
            {
                if (lt < 0.0)  return 0.0;
                if (lt < 0.07) return 1.0;
                if (lt < 0.20) return 0.10;
                if (lt < 0.27) return h > 0.5 ? 0.25 : 1.0;
                return 1.0;
            }

            // Faulty-letter flicker on a repeating 6 s cycle. Three dip slots
            // per cycle, centres at least ~1.4 s apart, each dip ~0.1 s wide,
            // so the worst case is 2 flashes in any one second (WCAG budget
            // is 3; ignition's single strike flash is the other one).
            float faulty(float t, float fseed)
            {
                float cycle = floor(t / 6.0);
                float ct = t - cycle * 6.0;
                float actv = step(hash11(cycle * 7.13 + fseed * 91.7), 0.75);
                float v = 1.0;
                for (int i = 0; i < 3; i++)
                {
                    float fi = (float)i;
                    float slotOn = step(hash11(cycle * 3.71 + fseed * 57.3 + fi * 13.13), 0.6);
                    float centre = 0.8 + fi * 1.8 + (hash11(cycle * 5.31 + fseed * 31.9 + fi * 7.77) - 0.5) * 0.4;
                    float dip = 1.0 - smoothstep(0.035, 0.055, abs(ct - centre));
                    v = min(v, lerp(1.0, 0.12, slotOn * dip));
                }
                return lerp(1.0, v, actv);
            }

            // Per-letter on value: master x hum x ignition x (fault, one letter only).
            // Hum: +-4.5% swell, ~1.25 s period, whole sign together.
            float letterOn(float lseed)
            {
                float tW = fmod(_Time.y, 3600.0);            // wrapped: hash/sin precision guard
                float hum = 1.0 + 0.045 * sin(tW * 5.0265 + _Seed * 6.2831);
                float lt = (_Time.y - _IgnitionTime) - lseed * 4.0;  // letters strike in seed order
                float ig = ignite(lt, hash11(lseed * 127.1 + _Seed * 311.7));
                float on = _On * hum * ig;
                if (_FaultAmount > 0.001 && _FaultSeed > -0.5)
                {
                    float isFault = 1.0 - smoothstep(0.012, 0.024, abs(lseed - _FaultSeed));
                    if (isFault > 0.001)
                    {
                        float f = faulty(tW, lseed + _Seed * 0.37);
                        on *= lerp(1.0, lerp(1.0, f, _FaultAmount), isFault);
                    }
                }
                return on;
            }

            // Whole-sign on value (splash planes and painted faces): hum and
            // ignition with the sign's own seed, no per-letter fault.
            float signOn()
            {
                float tW = fmod(_Time.y, 3600.0);
                float hum = 1.0 + 0.045 * sin(tW * 5.0265 + _Seed * 6.2831);
                float ig = ignite(_Time.y - _IgnitionTime, hash11(_Seed * 17.31));
                return _On * hum * ig;
            }

            float4 frag(v2f i) : SV_Target
            {
                float3 hue = _Color.rgb;
                float lseed = i.color.r;   // per-letter seed from vertex colour R

                // ---------- Mode 1: SDF lettering (Route A, default) ----------
                if (_Mode > 0.5 && _Mode < 1.5)
                {
                    float a = tex2D(_SDFTex, i.uv * _SDFTex_ST.xy + _SDFTex_ST.zw).a;
                    // Distance from the tube centreline, in tube radii.
                    // Texture: 0.5 = tube edge, so centreline is _SDFSpread above 0.5.
                    float d = (0.5 - a) / _SDFSpread + 1.0;

                    float on = letterOn(lseed);

                    // Three falloffs of the SAME distance value (Detwiler ratios):
                    // bath 4r gain 0.4, halo 1r gain 2, core 0.3r gain 6.
                    // The hue is multiplied, never mixed to white: channels clip
                    // per-channel at different gains, which is what whitens the core.
                    float3 stack = float3(0, 0, 0);
                    if (_BathGain > 0.001) stack += hue * (exp(-d / _BathRadius) * _BathGain);
                    if (_HaloGain > 0.001) stack += hue * (exp(-d / _HaloRadius) * _HaloGain);
                    if (_CoreGain > 0.001) stack += hue * (exp(-d / _CoreRadius) * _CoreGain);

                    // Crisp stroke at the tube edge, ~1 screen pixel wide via fwidth.
                    float aa = fwidth(d) + 0.0001;
                    float inside = 1.0 - smoothstep(1.0 - aa, 1.0 + aa, d);
                    if (_CoreGain > 0.001) stack += hue * inside * _CoreGain * 0.12;

                    // A dead tube is grey glass, never invisible.
                    float3 glass = hue * 0.08 + 0.03;
                    float3 col = stack * on + glass * inside * (1.0 - on);

                    float peak = max(col.r, max(col.g, col.b));
                    if (d > 1.0 && peak < 0.004) discard;   // keep fill to the glow footprint
                    return float4(col, saturate(peak));
                }

                // ---------- Mode 2: Tube geometry (Route B) ----------
                if (_Mode > 1.5 && _Mode < 2.5)
                {
                    float3 N = normalize(i.worldNormal);
                    float3 V = normalize(_WorldSpaceCameraPos - i.worldPos);
                    float ndv = abs(dot(N, V));
                    // 0 at the tube's facing centreline, 1 at the silhouette edge.
                    float d = sqrt(saturate(1.0 - ndv * ndv));

                    float on = letterOn(lseed);
                    float3 stack = float3(0, 0, 0);
                    if (_CoreGain > 0.001) stack += hue * (exp(-d / _CoreRadius) * _CoreGain);
                    if (_HaloGain > 0.001) stack += hue * (exp(-d / _HaloRadius) * _HaloGain * 0.25); // in-glass scatter only; the air halo lives in the wall splash
                    float3 glass = hue * 0.08 + 0.03;
                    float3 col = stack * on + glass * (1.0 - on);
                    return float4(col, 1.0);
                }

                // ---------- Mode 3: Splash plane (wall light pool) ----------
                if (_Mode > 2.5)
                {
                    float m = tex2D(_MainTex, i.uv * _MainTex_ST.xy + _MainTex_ST.zw).a;
                    float on = signOn();
                    float3 col = hue * (m * _BathGain * on);
                    return float4(col, saturate(m * _BathGain * on));
                }

                // ---------- Mode 0: Painted face (background signs) ----------
                float4 tex = tex2D(_MainTex, i.uv * _MainTex_ST.xy + _MainTex_ST.zw);
                float son = signOn();
                float3 pcol = tex.rgb * max(son, 0.04);   // off state: faint dead print, not a hole
                return float4(pcol, tex.a);
            }
            ENDCG
        }
    }
    FallBack Off
}
