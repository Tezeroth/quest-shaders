// Sparkle Starfield Surface - AltspaceVR / Unity 6000.3.21f1 / URP 17.4.0
// SideQuest Creator SDK 4.0.46, standalone Quest assumed, Forward.
// Port of Quest/Sparkle Starfield Surface (Unity 2022.3 Built-in
// RP, VRChat). Same look, properties, ranges, defaults and presets:
// the same star maths as the skybox version, evaluated in the
// mesh's UV space - drag the material onto a wall, ceiling,
// backdrop, dome interior or any model. Gated extras: bokeh discs,
// hero starburst + rainbow ring at the centre of the UV space, soft
// background glow, diagonal spikes, and world-space triplanar
// mapping for models whose UVs are stretched or unsuitable. No
// textures. Downloads are NOT interchangeable with the VRChat
// Built-in version.
//
// OPAQUE BY DEFAULT. Opaque queue, depth writing on, no blending:
// no transparency sorting cost, no see-through overdraw beyond the
// pixels the object covers. Additive overlay mode (sparkles added
// over whatever is behind) is available by changing four Inspector
// values - see README / web page. Additive mode is transparent: it
// pays transparent overdraw and sorting, so keep the covered screen
// area small and avoid stacking layers.
//
// URP SPECIFICS
// Single UniversalForward pass, Cull Back (single-sided, as the
// original: flip a dome's normals for an interior), ZWrite and
// Blend driven by the Inspector properties. Unlit: no light loops,
// no shadow receiving. No ShadowCaster/DepthOnly pass: this surface
// casts no shadows even if Cast Shadows is ticked (leave it Off),
// and the Windows depth texture will not contain it (SSAO/decals
// miss it; Quest opaque/depth textures are OFF). No fog (sparkles
// stay bright through scene fog, as the original). No Scene Color,
// no Scene Depth, no opaque/depth texture read, no GrabPass, no
// refraction. No Stencil block: does not write passthrough stencil
// bit 128. Safe-level BS/Mobile restriction applies to other
// players' avatars/inventory, not world scene materials.
//
// STEREO
// Stereo/single-pass instancing macros are in this .shader file, in
// its only pass (multi_compile_instancing,
// UNITY_VERTEX_INPUT_INSTANCE_ID, UNITY_VERTEX_OUTPUT_STEREO,
// UNITY_SETUP_INSTANCE_ID, UNITY_INITIALIZE_VERTEX_OUTPUT_STEREO,
// UNITY_SETUP_STEREO_EYE_INDEX_POST_VERTEX); the Builder VR-shaders
// check reads this file. Missing stereo can render in one eye only,
// and flat Play mode may not reveal it - check in the headset,
// both eyes.
//
// PRECISION / PERFORMANCE
// Full float throughout, NO half precision in this shader. Unity 6/URP performance kept within SDK constraints:
// CBUFFER UnityPerMaterial for SRP Batcher compatibility, local
// shader features so only used keyword combinations compile, no
// additional-light/lightmap/probe keywords. Keep Strip Unused
// Variants ticked in Creator SDK Setup. Triplanar mode evaluates
// the field three times (roughly 3x fragment cost) and is gated
// off by default.
//
// Verification: NOT compiled in Unity 6000.3.21f1, NOT Altspace
// Builder upload-validated, NOT Quest frame-time tested, both-eyes
// stereo and headset visual result unverified. FallBack is Diffuse:
// a compile failure can show plain Diffuse with no sparkles.
// PERFORMANCE OPTIONS: exact-zero gates only (a term that is
// exactly zero is skipped: glow/bokeh/hero/ring/diagonal/white-core
// amounts, sparkle amount, palette mix, saturation 1, gradient power
// 1, rotation 0, star brightness 0, exposure/overall 0), plus two
// opt-in quality-changing keyword toggles, OFF by default:
// _PerfTwoLayers compiles out the finest (third) star layer (sparser
// field) and _PerfStaticStars compiles out star sparkle glints and stills the
// hero pulse (steadier
// field; bokeh drift/twinkle unchanged). Glow/diagonal/bokeh/hero/
// triplanar are likewise keyword toggles: off compiles that code
// out. Amount 0 is a uniform-branch skip; the code stays in the
// variant while its keyword is on. Saved materials store float
// values and keyword state; materials predating a toggle behave as
// off for it. No bake script or bake pass is included. No half
// precision; full float preserved. No Quest frame-time gain claimed.
Shader "Altspace/Sparkle Starfield Surface"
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
        _StarBrightness ("Star brightness", Range(0, 4)) = 1.4
        _BrightStarAmount ("Bright star amount (how many stars are large)", Range(0, 1)) = 0.35
        _AntiShimmer ("Anti-shimmer (minimum star size in pixels)", Range(0, 2)) = 0.8

        [Header(Sparkle glints)]
        _TwinkleAmount ("Sparkle amount (glint strength)", Range(0, 1)) = 0.85
        _TwinkleSpeed ("Sparkle speed", Range(0, 6)) = 2.4
        _TwinkleSharpness ("Sparkle sharpness (brief flashes vs gentle breathing)", Range(1, 8)) = 5

        [Header(Diffraction spikes and halo)]
        _SpikeAmount ("Spike amount", Range(0, 3)) = 1
        _SpikeLength ("Spike length", Range(0.2, 3)) = 1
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

        [Header(Performance - opt-in, changes the look, off by default)]
        [Toggle(_PERF_TWO_LAYERS)] _PerfTwoLayers ("Performance: two star layers (drops finest layer - sparser field)", Float) = 0
        [Toggle(_PERF_STATIC_STARS)] _PerfStaticStars ("Performance: static stars (no sparkle glints - steadier field)", Float) = 0
    }
    SubShader
    {
        Tags { "RenderType"="Opaque" "Queue"="Geometry" "RenderPipeline"="UniversalPipeline" }
        LOD 100
        Cull Back
        ZWrite [_ZWrite]
        Blend [_SrcBlend] [_DstBlend]
        Fog { Mode Off }

        Pass
        {
            Name "UniversalForward"
            Tags { "LightMode"="UniversalForward" }

            HLSLPROGRAM
            #pragma vertex vert
            #pragma fragment frag
            #pragma shader_feature_local _USE_GLOW
            #pragma shader_feature_local _USE_DIAGONAL_SPIKES
            #pragma shader_feature_local _USE_BOKEH
            #pragma shader_feature_local _USE_HERO
            #pragma shader_feature_local _PERF_TWO_LAYERS
            #pragma shader_feature_local _PERF_STATIC_STARS
            #pragma shader_feature_local _USE_WORLD_SPACE
            #pragma target 3.5
            #pragma multi_compile_instancing
            #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Core.hlsl"

            CBUFFER_START(UnityPerMaterial)
                float _OverallBrightness;
                float _Seed;
                float _PatternScale;
                float _UseWorldSpace;
                float _WorldScale;
                float _SrcBlend;
                float _DstBlend;
                float _ZWrite;
                float4 _BgColorTop;
                float4 _BgColorBottom;
                float _BgGradientPower;
                float _UseGlow;
                float4 _GlowColor;
                float _GlowAmount;
                float _GlowScale;
                float4 _StarColorA;
                float4 _StarColorB;
                float4 _StarColorC;
                float4 _StarColorD;
                float _PaletteMix;
                float _ColorSaturation;
                float _WhiteCoreAmount;
                float _StarDensity;
                float _StarSize;
                float _StarBrightness;
                float _BrightStarAmount;
                float _AntiShimmer;
                float _TwinkleAmount;
                float _TwinkleSpeed;
                float _TwinkleSharpness;
                float _SpikeAmount;
                float _SpikeLength;
                float _SpikeSharpness;
                float _UseDiagonalSpikes;
                float _DiagonalSpikeAmount;
                float _HaloAmount;
                float _HaloSize;
                float _UseBokeh;
                float _BokehAmount;
                float _BokehSize;
                float _BokehSoftness;
                float _BokehRimAmount;
                float _BokehDensity;
                float _BokehDrift;
                float _UseHero;
                float4 _HeroColor;
                float _HeroAmount;
                float _HeroSize;
                float _HeroCenterU;
                float _HeroCenterV;
                float _HeroRayCount;
                float _HeroRaySharpness;
                float _RingAmount;
                float _RingSize;
                float _RingWidth;
                float _RingSaturation;
                float _PerfTwoLayers;
                float _PerfStaticStars;
            CBUFFER_END


            struct Attributes
            {
                float4 positionOS : POSITION;
                float3 normalOS : NORMAL;
                float2 uv : TEXCOORD0;
                UNITY_VERTEX_INPUT_INSTANCE_ID
            };
            struct Varyings
            {
                float4 positionCS : SV_POSITION;
                float2 uv : TEXCOORD0;
                float3 worldPos : TEXCOORD1;
                #ifdef _USE_WORLD_SPACE
                float3 worldNormal : TEXCOORD2;
                #endif
                UNITY_VERTEX_INPUT_INSTANCE_ID
                UNITY_VERTEX_OUTPUT_STEREO
            };

            Varyings vert(Attributes input)
            {
                Varyings output;
                UNITY_SETUP_INSTANCE_ID(input);
                UNITY_TRANSFER_INSTANCE_ID(input, output);
                UNITY_INITIALIZE_VERTEX_OUTPUT_STEREO(output);
                output.uv = input.uv;
                output.worldPos = TransformObjectToWorld(input.positionOS.xyz);
                #ifdef _USE_WORLD_SPACE
                output.worldNormal = TransformObjectToWorldNormal(input.normalOS);
                #endif
                output.positionCS = TransformWorldToHClip(output.worldPos);
                return output;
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
                // Exact-zero gate: palette mix 0 is colour A only, so the
                // B/C/D walk would be lerped away entirely.
                if (_PaletteMix != 0.0)
                {
                    col = lerp(col, _StarColorB.rgb, smoothstep(0.18, 0.42, t));
                    col = lerp(col, _StarColorC.rgb, smoothstep(0.45, 0.68, t));
                    col = lerp(col, _StarColorD.rgb, smoothstep(0.72, 0.95, t));
                    col = lerp(_StarColorA.rgb, col, _PaletteMix);
                }
                // Exact gate: saturation 1 returns the colour unchanged
                // (the max clamp is kept).
                if (_ColorSaturation == 1.0) return max(col, 0.0);
                float grey = dot(col, float3(0.299, 0.587, 0.114));
                return max(lerp(grey.xxx, col, _ColorSaturation), 0.0);
            }

            float3 starLayer(float2 uv, float scale, float layerSeed, float pixelSize, float brightnessScale)
            {
                float2 p = uv * scale;
                float2 cell = floor(p);
                float2 f = frac(p);
                float2 rnd = hash22(cell + layerSeed);
                if (rnd.x > _StarDensity) return float3(0, 0, 0);

                float2 centre = 0.28 + 0.44 * hash22(cell + layerSeed + 7.31);
                float2 d = f - centre;
                float dist = length(d);

                float colourPick = hash21(cell + layerSeed + 3.17);
                float sizePick = hash21(cell + layerSeed + 5.53);
                float bigness = pow(sizePick, lerp(6.0, 1.6, _BrightStarAmount));
                float brightness = (0.12 + 1.5 * bigness) * brightnessScale;

                // Sparkle glint state (declared outside the static-stars
                // keyword block so core/spike code below always compiles;
                // with static stars on both stay 0 and every lerp is 1).
                float glint = 0.0;
                float sparkleAmt = 0.0;
                #ifndef _PERF_STATIC_STARS
                // Each star has its own phase AND its own
                // rate, and the peak is brief (sharpness power), so at any
                // moment a few stars flash while the rest sit dimmer --
                // that contrast is what reads as sparkling. The glint also
                // swells the core, whitens it and flares the spikes below;
                // brightness alone just looks like slow breathing.
                // Exact-zero gate: sparkle amount 0 leaves glint at 0 and
                // every lerp below at 1, so phase/sin/pow are skipped.
                if (_TwinkleAmount != 0.0)
                {
                    sparkleAmt = _TwinkleAmount;
                    float phase = hash21(cell + layerSeed + 9.87) * 6.2831853;
                    float rate = 0.55 + 1.5 * hash21(cell + layerSeed + 13.73);
                    float wave = 0.5 + 0.5 * sin(_Time.y * _TwinkleSpeed * rate + phase);
                    glint = pow(wave, _TwinkleSharpness);
                    brightness *= lerp(1.0, 0.45 + 2.0 * glint, sparkleAmt);
                }
                #endif

                float3 col = paletteColour(colourPick);

                float coreR = (0.012 + 0.05 * bigness) * _StarSize * lerp(1.0, 0.78 + 0.6 * glint, sparkleAmt);
                float minR = _AntiShimmer * pixelSize * scale;
                float rEff = max(coreR, minR);
                float core = exp(-(dist * dist) / (rEff * rEff));
                core *= (coreR * coreR) / (rEff * rEff) * 0.85 + 0.15;

                float3 result = col * core * brightness;
                if (_WhiteCoreAmount != 0.0 && bigness != 0.0)
                    result += float3(1, 1, 1) * core * core * bigness * _WhiteCoreAmount * brightness * lerp(1.0, 0.35 + 1.8 * glint, sparkleAmt);

                float spikeWeight = bigness * bigness * _SpikeAmount;
                if (spikeWeight > 0.001)
                {
                    float len = (0.10 + 0.34 * bigness) * _SpikeLength * lerp(1.0, 0.5 + 1.1 * glint, sparkleAmt);
                    float thin = _SpikeSharpness * (2.2 - 1.4 * bigness);
                    float sx = exp(-abs(d.x) / len) * exp(-abs(d.y) * thin * 6.0);
                    float sy = exp(-abs(d.y) / len) * exp(-abs(d.x) * thin * 6.0);
                    float spikes = sx + sy;
                    #ifdef _USE_DIAGONAL_SPIKES
                      if (_DiagonalSpikeAmount != 0.0)
                      {
                        float2 rd = float2(d.x - d.y, d.x + d.y) * 0.7071068;
                        float sdx = exp(-abs(rd.x) / (len * 0.8)) * exp(-abs(rd.y) * thin * 6.0);
                        float sdy = exp(-abs(rd.y) / (len * 0.8)) * exp(-abs(rd.x) * thin * 6.0);
                        spikes += (sdx + sdy) * _DiagonalSpikeAmount;
                      }
                    #endif
                    result += col * spikes * spikeWeight * brightness * 0.55 * lerp(1.0, 0.3 + 2.5 * glint, sparkleAmt);
                }

                if (_HaloAmount > 0.001 && bigness != 0.0)
                {
                    float haloR = (0.05 + 0.16 * bigness) * _HaloSize;
                    float halo = exp(-dist / haloR) * bigness * _HaloAmount;
                    result += col * halo * brightness * 0.35;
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
                float rim = (_BokehRimAmount != 0.0) ? exp(-pow((dist - radius) / (edge * 0.9 + 0.001), 2.0)) * _BokehRimAmount : 0.0;
                float3 col = paletteColour(hash21(cell + layerSeed + 8.23));
                float tw = 0.65 + 0.55 * pow(0.5 + 0.5 * sin(_Time.y * _TwinkleSpeed * (0.4 + 0.8 * rnd.y) + rnd.y * 6.2831853), 3.0);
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
                  if (_GlowAmount != 0.0)
                  {
                    float glow = valueNoise(uv * _GlowScale * scaleMul)
                               * 0.65 + valueNoise(uv * _GlowScale * scaleMul * 2.7 + 31.0) * 0.35;
                    col += _GlowColor.rgb * pow(saturate(glow), 2.2) * _GlowAmount;
                  }
                #endif
                if (_StarBrightness != 0.0)
                {
                    float3 stars = float3(0, 0, 0);
                    stars += starLayer(rot2(uv, 0.0),   _PatternScale * scaleMul,        0.0,  pixelSize, 1.0);
                    stars += starLayer(rot2(uv, 0.7),   _PatternScale * scaleMul * 1.9,  41.0, pixelSize, 0.75);
                    #ifndef _PERF_TWO_LAYERS
                    stars += starLayer(rot2(uv, -1.15), _PatternScale * scaleMul * 3.7,  83.0, pixelSize, 0.5);
                    #endif
                    col += stars * _StarBrightness;
                }
                #ifdef _USE_BOKEH
                  if (_BokehAmount != 0.0)
                  {
                    float drift = _Time.y * _BokehDrift * 0.02;
                    col += bokehLayer(rot2(uv, 0.35), _PatternScale * scaleMul * 0.30, 121.0, drift);
                    col += bokehLayer(rot2(uv, -0.9), _PatternScale * scaleMul * 0.55, 167.0, -drift * 0.7) * 0.7;
                  }
                #endif
                return col;
            }

            float4 frag(Varyings i) : SV_Target
            {
                UNITY_SETUP_INSTANCE_ID(i);
                UNITY_SETUP_STEREO_EYE_INDEX_POST_VERTEX(i);
                // Background gradient follows UV v even in world-space mode,
                // so a wall still fades bottom-to-top the way you set it.
                if (_OverallBrightness == 0.0) return float4(0, 0, 0, 1);
                float hRaw = saturate(i.uv.y);
                float h = (_BgGradientPower == 1.0) ? hRaw : pow(hRaw, _BgGradientPower);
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
                    // Derivatives taken unconditionally (outside the
                    // per-pixel weight branches below).
                    float pxX = length(fwidth(uvX));
                    float pxY = length(fwidth(uvY));
                    float pxZ = length(fwidth(uvZ));
                    // Exact-zero gates: an axis-aligned normal gives the
                    // other projections weight exactly 0.
                    if (w.x > 0.0) col += sparkleField(uvX, 1.0, pxX) * w.x;
                    if (w.y > 0.0) col += sparkleField(uvY, 1.0, pxY) * w.y;
                    if (w.z > 0.0) col += sparkleField(uvZ, 1.0, pxZ) * w.z;
                #else
                    col += sparkleField(i.uv, 1.0, length(fwidth(i.uv)));
                #endif

                #ifdef _USE_HERO
                if (_HeroAmount != 0.0 || _RingAmount != 0.0)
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
                    if (_HeroAmount != 0.0)
                    {
                        float heroGlint = pow(0.5 + 0.5 * sin(_Time.y * _TwinkleSpeed * 1.7), 3.0);
                        float heroPulse = lerp(1.0, 0.7 + 0.7 * heroGlint, _TwinkleAmount);
                        #ifdef _PERF_STATIC_STARS
                        heroPulse = 1.0;
                        #endif
                        col += _HeroColor.rgb * (core + (rays * 0.85 + crossSpike * 0.9) * heroPulse) * _HeroAmount;
                    }
                    if (_RingAmount != 0.0)
                    {
                        float ringBand = exp(-pow((r - _RingSize) / max(_RingWidth, 0.001), 2.0));
                        float3 rainbow = 0.5 + 0.5 * cos(6.2831853 * (r * 1.15 + float3(0.0, 0.33, 0.67)));
                        if (_RingSaturation != 1.0)
                        {
                            float grey = dot(rainbow, float3(0.299, 0.587, 0.114));
                            rainbow = lerp(grey.xxx, rainbow, _RingSaturation);
                        }
                        rainbow = max(rainbow, 0.0);
                        col += rainbow * ringBand * _RingAmount * 0.55;
                    }
                }
                #endif

                col *= _OverallBrightness;
                return float4(col, 1.0);
            }
            ENDHLSL
        }
    }
    FallBack "Diffuse"
}
