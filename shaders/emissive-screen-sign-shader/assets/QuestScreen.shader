// QuestScreen/UnlitScreen — Emissive Screen & Sign shader, library #43
// VRChat standalone Quest · Unity 2022.3.22f1 · Built-in Render Pipeline · VRChat Worlds SDK 3.10.6
//
// One unlit, opaque pass. One texture sample in Clean look. CRT and LED looks are
// uniform-gated branches on _Look (no keyword variants): a look you do not use
// costs a single uniform comparison per pixel, and every feature slider at 0
// multiplies its own term out. No GrabPass, no transparency, no scene texture.
//
// Feed routes (Quest preference order):
//   1. Static texture straight into _MainTex.
//   2. VideoTXL / ProTV shared-material or Material Property Block update into
//      _MainTex, with _FlipY / _ApplyGamma / _TargetAspect set by the player
//      (VideoTXL Property Map, from CaptureNeedsInvert / CaptureNeedsApplyGamma).
//      Or tick _UseProTVTex and sample ProTV's global _Udon_VideoTex directly.
//   3. A Custom Render Texture (max 1280x720 on Quest) assigned to _MainTex —
//      the player has already applied flip + gamma + aspect, so leave the
//      correction flags OFF on this route or you correct twice.
//
// Room light comes from the META pass below: bake with _MetaEmission, light
// probes where players stand, and one fake-glow gradient quad. LTCGI is a
// separate hero-screen system, off by default in a Quest build.

Shader "QuestScreen/UnlitScreen"
{
    Properties
    {
        _MainTex ("Content texture", 2D) = "white" {}
        _Tint ("Tint", Color) = (1,1,1,1)
        _Brightness ("Brightness", Range(0, 4)) = 1
        _Saturation ("Saturation", Range(0, 2)) = 1.15
        [Toggle] _FlipY ("Flip Y (set by player for AVPro input)", Float) = 0
        [Toggle] _ApplyGamma ("Apply gamma (set by player when capture needs it)", Float) = 0
        _TargetAspect ("Target aspect (surface width / height)", Float) = 1.7778
        [Enum(Fit,0,Fill,1,Stretch,2)] _FitMode ("Fit mode", Float) = 0
        [Enum(Clean,0,CRT,1,LED,2)] _Look ("Look", Float) = 0
        _ScanlineStrength ("CRT scanline strength", Range(0, 1)) = 0.45
        _Scanlines ("CRT scanline count", Float) = 540
        _GrilleStrength ("CRT aperture grille strength", Range(0, 1)) = 0.35
        _Barrel ("CRT barrel curvature", Range(0, 0.25)) = 0.06
        _Flicker ("CRT flicker amount", Range(0, 0.05)) = 0.02
        _Vignette ("CRT vignette", Range(0, 1)) = 0.35
        _CellsX ("LED cells across", Float) = 96
        _CellsY ("LED cells down", Float) = 54
        _DotSize ("LED dot size", Range(0.3, 1)) = 0.8
        _ScrollSpeed ("Ticker scroll speed (UV per second)", Range(-1, 1)) = 0
        [Toggle] _UseProTVTex ("Sample ProTV global _Udon_VideoTex", Float) = 0
        _MetaEmission ("Baked emission strength (META pass)", Range(0, 4)) = 1
    }

    SubShader
    {
        Tags { "RenderType" = "Opaque" "Queue" = "Geometry" }
        LOD 100
        Cull Back
        ZWrite On

        Pass
        {
            Name "Screen"
            Tags { "LightMode" = "ForwardBase" }

            CGPROGRAM
            #pragma vertex vert
            #pragma fragment frag
            #pragma target 3.0
            #include "UnityCG.cginc"

            sampler2D _MainTex;
            float4 _MainTex_ST;
            float4 _MainTex_TexelSize;

            // ProTV global video texture contract (set by ProTV's TVManager).
            // _Udon_VideoTex_ST must be applied; a texture width of 16 or less
            // means "no video" and the shader falls back to _MainTex.
            sampler2D _Udon_VideoTex;
            float4 _Udon_VideoTex_ST;
            float4 _Udon_VideoTex_TexelSize;

            half4 _Tint;
            float _Brightness;
            float _Saturation;
            float _FlipY;
            float _ApplyGamma;
            float _TargetAspect;
            float _FitMode;
            float _Look;
            float _ScanlineStrength;
            float _Scanlines;
            float _GrilleStrength;
            float _Barrel;
            float _Flicker;
            float _Vignette;
            float _CellsX;
            float _CellsY;
            float _DotSize;
            float _ScrollSpeed;
            float _UseProTVTex;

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

            v2f vert(appdata v)
            {
                v2f o;
                UNITY_SETUP_INSTANCE_ID(v);
                UNITY_INITIALIZE_OUTPUT(v2f, o);
                UNITY_INITIALIZE_VERTEX_OUTPUT_STEREO(o);
                o.pos = UnityObjectToClipPos(v.vertex);
                o.uv = v.uv;
                return o;
            }

            // Fit content of aspect srcAspect into a surface of aspect
            // _TargetAspect. Returns corrected UV; *inFrame is 0 in the bars.
            float2 FitUV(float2 uv, float srcAspect, out float inFrame)
            {
                float2 f = uv;
                if (_FitMode < 0.5) // Fit: whole image visible, black bars
                {
                    if (srcAspect > _TargetAspect) f.y = (uv.y - 0.5) * (srcAspect / _TargetAspect) + 0.5;
                    else                           f.x = (uv.x - 0.5) * (_TargetAspect / srcAspect) + 0.5;
                }
                else if (_FitMode < 1.5) // Fill: surface covered, edges cropped
                {
                    if (srcAspect > _TargetAspect) f.x = (uv.x - 0.5) * (_TargetAspect / srcAspect) + 0.5;
                    else                           f.y = (uv.y - 0.5) * (srcAspect / _TargetAspect) + 0.5;
                }
                // Stretch: f = uv unchanged.
                inFrame = step(0.0, f.x) * step(f.x, 1.0) * step(0.0, f.y) * step(f.y, 1.0);
                return f;
            }

            half4 frag(v2f i) : SV_Target
            {
                // Wrap time at 1000 s: unbounded _Time loses float precision
                // in long sessions.
                float t = fmod(_Time.y, 1000.0);

                float2 uv = i.uv * _MainTex_ST.xy + _MainTex_ST.zw;

                // Ticker scroll (needs _MainTex Wrap Mode = Repeat).
                if (_ScrollSpeed != 0.0)
                    uv.x = frac(uv.x + t * _ScrollSpeed);

                // Player-set orientation correction (VideoTXL CaptureNeedsInvert).
                if (_FlipY > 0.5)
                    uv.y = 1.0 - uv.y;

                // CRT barrel warp happens before sampling; corners go black.
                float barrelMask = 1.0;
                float2 centred = uv - 0.5;
                if (_Look > 0.5 && _Look < 1.5 && _Barrel > 0.0001)
                {
                    uv = centred * (1.0 + dot(centred, centred) * _Barrel) + 0.5;
                    centred = uv - 0.5;
                    barrelMask = step(0.0, uv.x) * step(uv.x, 1.0) * step(0.0, uv.y) * step(uv.y, 1.0);
                }

                // Choose the texture source and its aspect.
                bool useGlobal = false;
                float srcAspect = _MainTex_TexelSize.z * _MainTex_TexelSize.y;
                if (_UseProTVTex > 0.5 && _Udon_VideoTex_TexelSize.z > 16.0)
                {
                    useGlobal = true;
                    srcAspect = _Udon_VideoTex_TexelSize.z * _Udon_VideoTex_TexelSize.y;
                }
                if (srcAspect <= 0.0) srcAspect = _TargetAspect;

                float inFrame;
                float2 fuv = FitUV(uv, srcAspect, inFrame);

                half3 col;
                if (_Look > 1.5)
                {
                    // LED dot-matrix: one sample per cell, taken at the cell
                    // centre, multiplied by a circular dot mask. Black gaps
                    // between cells are what make it read as "off" LEDs.
                    float2 cells = float2(_CellsX, _CellsY);
                    float2 cellUV = frac(fuv * cells);
                    float2 centreUV = (floor(fuv * cells) + 0.5) / cells;
                    col = useGlobal ? tex2D(_Udon_VideoTex, centreUV * _Udon_VideoTex_ST.xy + _Udon_VideoTex_ST.zw).rgb
                                    : tex2D(_MainTex, centreUV).rgb;
                    float d = length((cellUV - 0.5) * 2.0);
                    float mask = smoothstep(1.0, 1.0 - (1.0 - _DotSize) * 1.4, d);
                    // Fade the dots out as a cell approaches pixel size, or a
                    // distant LED wall shimmers.
                    float cellPx = 1.0 / max(fwidth(fuv.x * _CellsX), 0.0001);
                    mask = lerp(1.0, mask, smoothstep(1.0, 3.0, cellPx));
                    col *= mask;
                }
                else
                {
                    col = useGlobal ? tex2D(_Udon_VideoTex, fuv * _Udon_VideoTex_ST.xy + _Udon_VideoTex_ST.zw).rgb
                                    : tex2D(_MainTex, fuv).rgb;

                    if (_Look > 0.5 && _Look < 1.5)
                    {
                        // CRT: texture-space scanlines (never screen-space —
                        // screen-space lines swim in stereo), aperture grille,
                        // small flicker, vignette reusing the centred UV.
                        if (_ScanlineStrength > 0.001)
                        {
                            float s = sin(fuv.y * _Scanlines * 6.2831853);
                            col *= 1.0 - _ScanlineStrength * 0.5 * (1.0 - s);
                        }
                        if (_GrilleStrength > 0.001)
                        {
                            float ph = frac(fuv.x * _Scanlines * _TargetAspect) * 3.0;
                            half3 gm = half3(
                                smoothstep(1.0, 0.7, abs(ph - 0.5)),
                                smoothstep(1.0, 0.7, abs(ph - 1.5)),
                                smoothstep(1.0, 0.7, abs(ph - 2.5)));
                            // A stripe mask lights ~1/3 of each cell per channel;
                            // the x2.2 compensates so the grille does not just dim.
                            col *= lerp(half3(1, 1, 1), gm * 2.2, _GrilleStrength);
                        }
                        if (_Flicker > 0.0001)
                            col *= 1.0 + _Flicker * sin(t * 39.0) + _Flicker * 0.5 * sin(t * 13.7);
                        if (_Vignette > 0.001)
                            col *= 1.0 - _Vignette * smoothstep(0.35, 0.95, length(centred) * 1.41421);
                    }
                }

                col *= inFrame * barrelMask;

                // Gamma correction happens exactly once, in exactly one place.
                // On the CRT route the player already applied it: leave this off.
                if (_ApplyGamma > 0.5)
                    col = pow(col, 0.4545);

                // Saturation reads as "emissive" more cheaply than raw value.
                half luma = dot(col, half3(0.2126, 0.7152, 0.0722));
                col = lerp(luma.xxx, col, _Saturation);

                col *= _Tint.rgb * _Brightness;
                return half4(col, 1.0);
            }
            ENDCG
        }

        // META pass: lets this screen contribute its content to baked
        // lightmaps and light probes (ProTV requires a META pass for
        // lightprobe GI). Emission = content x _MetaEmission. Bake with a
        // representative mid-brightness frame on _MainTex.
        Pass
        {
            Name "Meta"
            Tags { "LightMode" = "Meta" }
            Cull Off

            CGPROGRAM
            #pragma vertex vert_meta
            #pragma fragment frag_meta
            #include "UnityCG.cginc"
            #include "UnityMeta.cginc"

            sampler2D _MainTex;
            half4 _Tint;
            float _MetaEmission;

            float4 frag_meta(v2f_meta i) : SV_Target
            {
                UnityMetaInput o;
                UNITY_INITIALIZE_OUTPUT(UnityMetaInput, o);
                o.Albedo = float3(0, 0, 0);
                o.Emission = tex2D(_MainTex, i.uv).rgb * _Tint.rgb * _MetaEmission;
                return UnityMetaFragment(o);
            }
            ENDCG
        }
    }

    Fallback Off
}
