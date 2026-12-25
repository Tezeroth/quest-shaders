// Sparkle Starfield Surface — VRChat / standalone Quest
// Unity 2022.3.22f1, Built-in Render Pipeline, VRChat Worlds SDK 3.10.6.
// Not Unity 6, not URP. Not interchangeable with any AltspaceVR version.
// Original implementation. No textures. Full float throughout — no half
// precision anywhere. Unity compile and Quest frame time are unverified;
// test on your headset.
//
// HOW IT WORKS, PLAINLY
// The same star maths as the skybox version, evaluated in the mesh's UV
// space instead of view direction: drag the material onto a wall, ceiling,
// backdrop, dome interior or any model and the sparkle field is painted
// across its UVs. Three rotated layers of jittered star points give soft
// photographic cores with optional four-point diffraction spikes and
// halos — no drawn clip-art shapes, no visible cell pattern. Stars
// sparkle: each has its own glint rate and phase, briefly flaring in
// brightness, core size and spike length. Optional
// gated layers add bokeh discs, a hero starburst with rainbow ring at the
// centre of the UV space, a soft background glow, and world-space
// triplanar mapping for models whose UVs are stretched or unsuitable.
// Gated layers are keyword toggles: off means the code is not compiled
// into the variant at all, so it costs nothing on Quest.
// Two opt-in Performance keyword toggles (two layers only / static
// stars) are off by default and change the look; see README.
//
// OPAQUE BY DEFAULT. The material renders in the opaque queue with depth
// writing on, so there is no transparency sorting cost and no see-through
// overdraw beyond the pixels the object covers. An additive overlay mode
// (sparkles added over whatever is behind) is available by changing four
// Inspector values — see the README / web page. Additive mode is
// transparent: it pays transparent overdraw and sorting, so keep the
// covered screen area small.
Shader "Quest/Sparkle Starfield Surface"
{
    Properties
    {
        [Header(Surface)]
        _OverallBrightness ("Overall brightness", Range(0, 4)) = 1
        _Seed ("Seed (reshuffles every star)", Float) = 7
        _PatternScale ("Pattern scale (cells across the UV space)", Range(4, 120)) = 42
        [Toggle(_USE_WORLD_SPACE)] _UseWorldSpace ("World-space triplanar mapping on (ignore UVs)", Float) = 0
        _WorldScale ("World-space scale (cells per metre)", Range(0.2, 20)) = 2.5

        [Header(Blend — additive overlay only, see README)]
        [Enum(UnityEngine.Rendering.BlendMode)] _SrcBlend ("Source blend (1 = One, opaque default)", Float) = 1
        [Enum(UnityEngine.Rendering.BlendMode)] _DstBlend ("Destination blend (0 = Zero, opaque default)", Float) = 0
        [Enum(Off, 0, On, 1)] _ZWrite ("Depth write (1 = On, opaque default)", Float) = 1

        [Header(Background gradient)]
        _BgColorTop ("Background colour — top (UV v = 1)", Color) = (0, 0, 0, 1)
        _BgColorBottom ("Background colour — bottom (UV v = 0)", Color) = (0, 0, 0, 1)
        _BgGradientPower ("Background gradient curve", Range(0.2, 4)) = 1
        [Toggle(_USE_GLOW)] _UseGlow ("Soft background glow on", Float) = 0
        _GlowColor ("Glow colour", Color) = (0.25, 0.15, 0.45, 1)
        _GlowAmount ("Glow amount", Range(0, 2)) = 0.35
        _GlowScale ("Glow scale", Range(0.2, 6)) = 1.4

        [Header(Star colours — four-colour palette)]
        _StarColorA ("Star colour A", Color) = (1, 0.35, 0.3, 1)
        _StarColorB ("Star colour B", Color) = (0.35, 1, 0.8, 1)
        _StarColorC ("Star colour C", Color) = (1, 0.75, 0.35, 1)
        _StarColorD ("Star colour D", Color) = (0.45, 0.6, 1, 1)
        _PaletteMix ("Palette mix (0 = colour A only, 1 = full palette)", Range(0, 1)) = 1
        _ColorSaturation ("Star colour saturation", Range(0, 2)) = 1
        _WhiteCoreAmount ("White-hot core amount", Range(0, 1)) = 0.65

        [Header(Stars)]
        _StarDensity ("Star density (fraction of cells with a star)", Range(0, 1)) = 0.85
        _StarSize ("Star core size", Range(0.2, 3)) = 1
        _StarBrightness ("Star brightness", Range(0, 4)) = 1.7
        _BrightStarAmount ("Bright star amount (how many stars are large)", Range(0, 1)) = 0.45
        _AntiShimmer ("Anti-shimmer (minimum star size in pixels)", Range(0, 2)) = 0.8

        [Header(Sparkle glints)]
        _TwinkleAmount ("Sparkle amount (glint strength)", Range(0, 1)) = 0.8
        _TwinkleSpeed ("Sparkle speed", Range(0, 6)) = 2
        _TwinkleSharpness ("Sparkle sharpness (brief glints vs gentle breathing)", Range(1, 8)) = 3.5

        [Header(Diffraction spikes and halo)]
        _SpikeAmount ("Spike amount", Range(0, 3)) = 1.4
        _SpikeLength ("Spike length", Range(0.2, 3)) = 1.15
        _SpikeSharpness ("Spike sharpness (thin vs soft spikes)", Range(1, 12)) = 5
        [Toggle(_USE_DIAGONAL_SPIKES)] _UseDiagonalSpikes ("Diagonal spikes on (8-point stars)", Float) = 0
        _DiagonalSpikeAmount ("Diagonal spike amount", Range(0, 2)) = 0.45
        _HaloAmount ("Star halo amount", Range(0, 2)) = 0.35
        _HaloSize ("Star halo size", Range(0.2, 3)) = 1

        [Header(Bokeh discs — gated)]
        [Toggle(_USE_BOKEH)] _UseBokeh ("Bokeh discs on", Float) = 0
        _BokehAmount ("Bokeh amount", Range(0, 3)) = 1
        _BokehSize ("Bokeh disc size", Range(0.2, 3)) = 1
        _BokehSoftness ("Bokeh softness (edge feather)", Range(0.05, 1)) = 0.45
        _BokehRimAmount ("Bokeh rim brightness (bright disc edge)", Range(0, 2)) = 0.6
        _BokehDensity ("Bokeh density", Range(0, 1)) = 0.7
        _BokehDrift ("Bokeh drift speed", Range(0, 1)) = 0.15

        [Header(Hero starburst and rainbow ring — gated)]
        [Toggle(_USE_HERO)] _UseHero ("Hero starburst on (centre of UV space)", Float) = 0
        _HeroColor ("Hero colour", Color) = (1, 0.9, 0.7, 1)
        _HeroAmount ("Hero amount", Range(0, 4)) = 1.6
        _HeroSize ("Hero size", Range(0.2, 3)) = 1
        _HeroCenterU ("Hero centre U (0-1 across UV)", Range(0, 1)) = 0.5
        _HeroCenterV ("Hero centre V (0-1 up UV)", Range(0, 1)) = 0.5
        _HeroRayCount ("Hero ray count", Range(4, 24)) = 12
        _HeroRaySharpness ("Hero ray sharpness", Range(1, 16)) = 6
        _RingAmount ("Rainbow ring amount", Range(0, 3)) = 0.8
        _RingSize ("Rainbow ring size (radius)", Range(0.1, 2)) = 0.85
        _RingWidth ("Rainbow ring width", Range(0.02, 0.6)) = 0.16
        _RingSaturation ("Rainbow ring saturation", Range(0, 2)) = 1

        [Header(Performance opt-in — off by default, changes look)]
        [Toggle(_PERF_TWO_LAYERS)] _PerfTwoLayers ("Performance: two star layers only (drops finest layer)", Float) = 0
        [Toggle(_PERF_STATIC_STARS)] _PerfStaticStars ("Performance: static stars (no sparkle maths)", Float) = 0
    }
    SubShader
    {
        Tags { "RenderType" = "Opaque" }
        Cull Back
        ZWrite [_ZWrite]
        Blend [_SrcBlend] [_DstBlend]
        Fog { Mode Off }

        Pass
        {
            CGPROGRAM
            #pragma vertex vert
            #pragma fragment frag
            #pragma shader_feature_local _USE_GLOW
            #pragma shader_feature_local _USE_DIAGONAL_SPIKES
            #pragma shader_feature_local _USE_BOKEH
            #pragma shader_feature_local _USE_HERO
            #pragma shader_feature_local _PERF_TWO_LAYERS
            #pragma shader_feature_local _PERF_STATIC_STARS
            #pragma shader_feature_local _USE_WORLD_SPACE
            #pragma target 3.0
            #include "UnityCG.cginc"

            float _OverallBrightness, _Seed, _PatternScale, _WorldScale;
            float4 _BgColorTop, _BgColorBottom;
            float _BgGradientPower;
            float4 _GlowColor;
            float _GlowAmount, _GlowScale;
            float4 _StarColorA, _StarColorB, _StarColorC, _StarColorD;
            float _PaletteMix, _ColorSaturation, _WhiteCoreAmount;
            float _StarDensity, _StarSize, _StarBrightness;
            float _BrightStarAmount, _AntiShimmer;
            float _TwinkleAmount, _TwinkleSpeed, _TwinkleSharpness;
            float _SpikeAmount, _SpikeLength, _SpikeSharpness;
            float _DiagonalSpikeAmount, _HaloAmount, _HaloSize;
            float _BokehAmount, _BokehSize, _BokehSoftness, _BokehRimAmount;
            float _BokehDensity, _BokehDrift;
            float4 _HeroColor;
            float _HeroAmount, _HeroSize, _HeroCenterU, _HeroCenterV;
            float _HeroRayCount, _HeroRaySharpness;
            float _RingAmount, _RingSize, _RingWidth, _RingSaturation;

            struct appdata
            {
                float4 vertex : POSITION;
                float3 normal : NORMAL;
                float2 uv : TEXCOORD0;
            };
            struct v2f
            {
                float4 pos : SV_POSITION;
                float2 uv : TEXCOORD0;
                // World varyings exist only in the triplanar variant, so
                // default UV mode pays no interpolator bandwidth for them.
                #ifdef _USE_WORLD_SPACE
                float3 worldPos : TEXCOORD1;
                float3 worldNormal : TEXCOORD2;
                #endif
            };

            v2f vert(appdata v)
            {
                v2f o;
                o.pos = UnityObjectToClipPos(v.vertex);
                o.uv = v.uv;
                #ifdef _USE_WORLD_SPACE
                o.worldPos = mul(unity_ObjectToWorld, v.vertex).xyz;
                o.worldNormal = UnityObjectToWorldNormal(v.normal);
                #endif
                return o;
            }

            // --- small original hash / noise helpers (full float) ---
            float hash21(float2 p)
            {
                p = frac(p * float2(0.3183099, 0.3678794)) + _Seed * 0.173;
                p *= 17.0;
                return frac(p.x * p.y * (p.x + p.y));
            }
            float2 hash22(float2 p)
            {
                float n = hash21(p);
                return float2(n, hash21(p + 19.19));
            }
            float valueNoise(float2 p)
            {
                float2 i = floor(p);
                float2 f = frac(p);
                f = f * f * (3.0 - 2.0 * f);
                float a = hash21(i);
                float b = hash21(i + float2(1, 0));
                float c = hash21(i + float2(0, 1));
                float d = hash21(i + float2(1, 1));
                return lerp(lerp(a, b, f.x), lerp(c, d, f.x), f.y);
            }

            float3 paletteColour(float t)
            {
                float3 col = _StarColorA.rgb;
                col = lerp(col, _StarColorB.rgb, smoothstep(0.18, 0.42, t));
                col = lerp(col, _StarColorC.rgb, smoothstep(0.45, 0.68, t));
                col = lerp(col, _StarColorD.rgb, smoothstep(0.72, 0.95, t));
                col = lerp(_StarColorA.rgb, col, _PaletteMix);
                float grey = dot(col, float3(0.299, 0.587, 0.114));
                return max(lerp(grey.xxx, col, _ColorSaturation), 0.0);
            }

            float3 starLayer(float2 uv, float scale, float layerSeed, float pixelSize, float brightnessScale)
            {
                float2 p = uv * scale;
                float2 cell = floor(p);
                float2 f = frac(p);
                // Density only needs hash22's x; computing y too was
                // wasted work. hash21 here returns the identical value.
                if (hash21(cell + layerSeed) > _StarDensity) return float3(0, 0, 0);

                float2 centre = 0.28 + 0.44 * hash22(cell + layerSeed + 7.31);
                float2 d = f - centre;
                float dist2 = dot(d, d);
                float dist = sqrt(dist2);

                float colourPick = hash21(cell + layerSeed + 3.17);
                float sizePick = hash21(cell + layerSeed + 5.53);
                float bigness = pow(sizePick, lerp(6.0, 1.6, _BrightStarAmount));
                float brightness = (0.12 + 1.5 * bigness) * brightnessScale;

                // Sparkle: each star has its own phase AND its own
                // rate (0.65x-2.55x, derived from the same hash, no
                // extra hash), so glints never pulse in lockstep.
                // pulse is the broad twinkle; glint is its square, a
                // brief peak near the top of the cycle. At the
                // default amount 0.8 a star's brightness swings from
                // ~0.32x at trough to ~2.8x at the glint peak, and
                // its spikes flare and lengthen with the glint
                // (below) — that contrast is what reads as sparkle
                // rather than slow breathing. Exact-zero early-out:
                // amount 0 (or the opt-in static-stars keyword)
                // skips the phase hash, sin and pow entirely; every
                // multiplier below would be exactly 1.
                float glint = 0.0;
                float spikeFlare = 1.0;
                #ifndef _PERF_STATIC_STARS
                if (_TwinkleAmount > 0.0)
                {
                    float phaseHash = hash21(cell + layerSeed + 9.87);
                    float phase = phaseHash * 6.2831853;
                    float rate = 0.65 + 1.9 * frac(phaseHash * 7.13);
                    float wave = 0.5 + 0.5 * sin(_Time.y * _TwinkleSpeed * rate + phase);
                    float pulse = pow(wave, _TwinkleSharpness);
                    float sparkle = pulse * pulse;
                    glint = sparkle * _TwinkleAmount;
                    brightness *= lerp(1.0, 0.15 + 1.05 * pulse + 2.1 * sparkle, _TwinkleAmount);
                    spikeFlare = lerp(1.0, 0.35 + 2.6 * sparkle, _TwinkleAmount);
                }
                #endif

                float3 col = paletteColour(colourPick);

                float coreR = (0.012 + 0.05 * bigness) * _StarSize * (1.0 + 0.35 * glint);
                float minR = _AntiShimmer * pixelSize * scale;
                float rEff = max(coreR, minR);
                float rEff2 = rEff * rEff;
                float core = exp(-dist2 / rEff2);
                core *= (coreR * coreR) / rEff2 * 0.85 + 0.15;

                float3 result = col * core * brightness;
                if (_WhiteCoreAmount > 0.0)
                    result += float3(1, 1, 1) * core * core * bigness * _WhiteCoreAmount * brightness * (1.0 + 2.0 * glint);

                float spikeWeight = bigness * bigness * _SpikeAmount;
                if (spikeWeight > 0.001)
                {
                    float len = (0.10 + 0.34 * bigness) * _SpikeLength * (1.0 + 0.45 * glint);
                    float thin6 = _SpikeSharpness * (2.2 - 1.4 * bigness) * 6.0;
                    float sx = exp(-abs(d.x) / len) * exp(-abs(d.y) * thin6);
                    float sy = exp(-abs(d.y) / len) * exp(-abs(d.x) * thin6);
                    float spikes = sx + sy;
                    #ifdef _USE_DIAGONAL_SPIKES
                        float2 rd = float2(d.x - d.y, d.x + d.y) * 0.7071068;
                        if (_DiagonalSpikeAmount > 0.0)
                        {
                            float sdx = exp(-abs(rd.x) / (len * 0.8)) * exp(-abs(rd.y) * thin6);
                            float sdy = exp(-abs(rd.y) / (len * 0.8)) * exp(-abs(rd.x) * thin6);
                            spikes += (sdx + sdy) * _DiagonalSpikeAmount;
                        }
                    #endif
                    result += col * spikes * spikeWeight * brightness * spikeFlare * 0.55;
                }

                if (_HaloAmount > 0.001)
                {
                    float haloR = (0.05 + 0.16 * bigness) * _HaloSize;
                    float halo = exp(-dist / haloR) * bigness * _HaloAmount;
                    result += col * halo * brightness * (1.0 + glint) * 0.35;
                }
                return result;
            }

            #ifdef _USE_BOKEH
            float3 bokehLayer(float2 uv, float scale, float layerSeed, float drift)
            {
                float2 p = uv * scale + drift;
                float2 cell = floor(p);
                float2 f = frac(p);
                float2 rnd = hash22(cell + layerSeed);
                if (rnd.x > _BokehDensity) return float3(0, 0, 0);
                float2 centre = 0.3 + 0.4 * hash22(cell + layerSeed + 4.71);
                float dist = length(f - centre);
                float radius = (0.10 + 0.20 * rnd.y) * _BokehSize;
                float edge = max(_BokehSoftness * radius, 0.001);
                float disc = 1.0 - smoothstep(radius - edge, radius + edge, dist);
                float rim = exp(-pow((dist - radius) / (edge * 0.9 + 0.001), 2.0)) * _BokehRimAmount;
                float3 col = paletteColour(hash21(cell + layerSeed + 8.23));
                float tw = 0.8 + 0.2 * sin(_Time.y * _TwinkleSpeed * 0.5 + rnd.y * 6.2831853);
                return col * (disc * 0.55 + rim * 0.6) * _BokehAmount * tw;
            }
            #endif

            float2 rot2(float2 p, float a)
            {
                float s = sin(a), c = cos(a);
                return float2(p.x * c - p.y * s, p.x * s + p.y * c);
            }

            // Full sparkle field for one 2D coordinate set. scaleMul lets
            // world-space mode use cells-per-metre instead of cells-per-UV.
            float3 sparkleField(float2 uv, float scaleMul, float pixelSize)
            {
                float3 col = float3(0, 0, 0);
                #ifdef _USE_GLOW
                    if (_GlowAmount > 0.0)
                    {
                        float glow = valueNoise(uv * _GlowScale * scaleMul)
                                   * 0.65 + valueNoise(uv * _GlowScale * scaleMul * 2.7 + 31.0) * 0.35;
                        col += _GlowColor.rgb * pow(saturate(glow), 2.2) * _GlowAmount;
                    }
                #endif
                // Exact-zero early-out + rot2(uv, 0) == uv (see skybox).
                if (_StarDensity > 0.0 && _StarBrightness > 0.0)
                {
                    float3 stars = float3(0, 0, 0);
                    stars += starLayer(uv,              _PatternScale * scaleMul,        0.0,  pixelSize, 1.0);
                    stars += starLayer(rot2(uv, 0.7),   _PatternScale * scaleMul * 1.9,  41.0, pixelSize, 0.75);
                    #ifndef _PERF_TWO_LAYERS
                    stars += starLayer(rot2(uv, -1.15), _PatternScale * scaleMul * 3.7,  83.0, pixelSize, 0.5);
                    #endif
                    col += stars * _StarBrightness;
                }
                #ifdef _USE_BOKEH
                    if (_BokehAmount > 0.0 && _BokehDensity > 0.0)
                    {
                        float drift = _Time.y * _BokehDrift * 0.02;
                        col += bokehLayer(rot2(uv, 0.35), _PatternScale * scaleMul * 0.30, 121.0, drift);
                        col += bokehLayer(rot2(uv, -0.9), _PatternScale * scaleMul * 0.55, 167.0, -drift * 0.7) * 0.7;
                    }
                #endif
                return col;
            }

            float4 frag(v2f i) : SV_Target
            {
                // Background gradient follows UV v even in world-space mode,
                // so a wall still fades bottom-to-top the way you set it.
                float h = pow(saturate(i.uv.y), _BgGradientPower);
                float3 col = lerp(_BgColorBottom.rgb, _BgColorTop.rgb, h);

                #ifdef _USE_WORLD_SPACE
                    // Triplanar: three projections blended by normal. Roughly
                    // 3x the fragment cost of UV mode — gated, off by default.
                    float3 n = normalize(i.worldNormal);
                    float3 w = pow(abs(n), 4.0);
                    w /= (w.x + w.y + w.z);
                    float s = _WorldScale / max(_PatternScale, 0.001);
                    float2 uvX = i.worldPos.zy * s;
                    float2 uvY = i.worldPos.xz * s;
                    float2 uvZ = i.worldPos.xy * s;
                    // Exact-zero early-outs: an axis-aligned surface has
                    // exactly-zero weights for the other projections, so
                    // those field evaluations are skipped, not multiplied
                    // by zero. Near-axis weights are still evaluated.
                    if (w.x > 0.0) col += sparkleField(uvX, 1.0, length(fwidth(uvX))) * w.x;
                    if (w.y > 0.0) col += sparkleField(uvY, 1.0, length(fwidth(uvY))) * w.y;
                    if (w.z > 0.0) col += sparkleField(uvZ, 1.0, length(fwidth(uvZ))) * w.z;
                #else
                    col += sparkleField(i.uv, 1.0, length(fwidth(i.uv)));
                #endif

                #ifdef _USE_HERO
                {
                    // Hero sits in UV space (centre by default) in both modes.
                    float2 hd = (i.uv - float2(_HeroCenterU, _HeroCenterV)) * 2.0;
                    float r = length(hd) / max(_HeroSize, 0.001);
                    float ang = atan2(hd.y, hd.x);
                    float core = exp(-r * r * 14.0) * 2.2 + exp(-r * 3.2) * 0.8;
                    float rays = pow(abs(cos(ang * _HeroRayCount * 0.5)), _HeroRaySharpness)
                               * exp(-r * 2.4);
                    float crossSpike = (exp(-abs(hd.x) * 26.0 / _HeroSize) * exp(-abs(hd.y) * 2.2 / _HeroSize)
                                      + exp(-abs(hd.y) * 26.0 / _HeroSize) * exp(-abs(hd.x) * 2.2 / _HeroSize));
                    if (_HeroAmount > 0.0)
                        col += _HeroColor.rgb * (core + rays * 0.85 + crossSpike * 0.9) * _HeroAmount;
                    if (_RingAmount > 0.0)
                    {
                        float ringBand = exp(-pow((r - _RingSize) / max(_RingWidth, 0.001), 2.0));
                        float3 rainbow = 0.5 + 0.5 * cos(6.2831853 * (r * 1.15 + float3(0.0, 0.33, 0.67)));
                        float grey = dot(rainbow, float3(0.299, 0.587, 0.114));
                        rainbow = max(lerp(grey.xxx, rainbow, _RingSaturation), 0.0);
                        col += rainbow * ringBand * _RingAmount * 0.55;
                    }
                }
                #endif

                col *= _OverallBrightness;
                return float4(col, 1.0);
            }
            ENDCG
        }
    }
    FallBack "Diffuse"
}
