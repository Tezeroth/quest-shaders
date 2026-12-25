// Sparkle Starfield Skybox — VRChat / standalone Quest
// Unity 2022.3.22f1, Built-in Render Pipeline, VRChat Worlds SDK 3.10.6.
// Not Unity 6, not URP. Not interchangeable with any AltspaceVR version.
// Original implementation. No textures. Full float throughout — no half
// precision anywhere (half precision visibly banded skyboxes on Quest).
// Unity compile and Quest frame time are unverified; test on your headset.
//
// HOW IT WORKS, PLAINLY
// The view direction is projected onto the six faces of a cube (the same
// idea as a cubemap), and three rotated layers of jittered star points are
// evaluated on that 2D projection. Each star is a soft photographic core
// plus optional four-point diffraction spikes and a faint halo — no drawn
// clip-art shapes and no visible cell pattern, because the three layers use
// different scales and rotations and most stars are tiny and dim while a
// few are bright. Stars sparkle: each has its own glint rate and phase,
// briefly flaring in brightness, core size and spike length. Optional
// gated layers add soft bokeh discs, a central
// hero starburst with a rainbow halo ring, and a soft background glow.
// Gated layers are keyword toggles: off means the code is not compiled
// into the variant at all, so it costs nothing on Quest.
// Two opt-in Performance keyword toggles (two layers only / static
// stars) are off by default and change the look; see README.
Shader "Quest/Sparkle Starfield Skybox"
{
    Properties
    {
        [Header(Skybox)]
        _Exposure ("Exposure (overall sky brightness)", Range(0, 4)) = 1
        _Rotation ("Rotation (degrees around Y)", Range(0, 360)) = 0
        _Seed ("Seed (reshuffles every star)", Float) = 7

        [Header(Background gradient)]
        _BgColorTop ("Background colour — top", Color) = (0, 0, 0, 1)
        _BgColorBottom ("Background colour — bottom", Color) = (0, 0, 0, 1)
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
        _PatternScale ("Pattern scale (cells across a cube face)", Range(4, 120)) = 42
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
        [Toggle(_USE_HERO)] _UseHero ("Hero starburst on", Float) = 0
        _HeroColor ("Hero colour", Color) = (1, 0.9, 0.7, 1)
        _HeroAmount ("Hero amount", Range(0, 4)) = 1.6
        _HeroSize ("Hero size", Range(0.2, 3)) = 1
        _HeroAzimuth ("Hero azimuth (degrees, 0 = +Z, 90 = +X)", Range(-180, 180)) = 0
        _HeroElevation ("Hero elevation (degrees above horizon)", Range(-80, 80)) = 18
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
        Tags { "Queue" = "Background" "RenderType" = "Background" "PreviewType" = "Skybox" }
        Cull Off
        ZWrite Off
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
            #pragma target 3.0
            #include "UnityCG.cginc"

            float _Exposure, _Rotation, _Seed;
            float4 _BgColorTop, _BgColorBottom;
            float _BgGradientPower;
            float4 _GlowColor;
            float _GlowAmount, _GlowScale;
            float4 _StarColorA, _StarColorB, _StarColorC, _StarColorD;
            float _PaletteMix, _ColorSaturation, _WhiteCoreAmount;
            float _PatternScale, _StarDensity, _StarSize, _StarBrightness;
            float _BrightStarAmount, _AntiShimmer;
            float _TwinkleAmount, _TwinkleSpeed, _TwinkleSharpness;
            float _SpikeAmount, _SpikeLength, _SpikeSharpness;
            float _DiagonalSpikeAmount, _HaloAmount, _HaloSize;
            float _BokehAmount, _BokehSize, _BokehSoftness, _BokehRimAmount;
            float _BokehDensity, _BokehDrift;
            float4 _HeroColor;
            float _HeroAmount, _HeroSize, _HeroAzimuth, _HeroElevation;
            float _HeroRayCount, _HeroRaySharpness;
            float _RingAmount, _RingSize, _RingWidth, _RingSaturation;

            struct appdata { float4 vertex : POSITION; };
            struct v2f
            {
                float4 pos : SV_POSITION;
                float3 dir : TEXCOORD0;
            };

            v2f vert(appdata v)
            {
                v2f o;
                o.pos = UnityObjectToClipPos(v.vertex);
                // Skybox mesh is centred on the camera; object-space position
                // is the view direction.
                o.dir = v.vertex.xyz;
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
                // Smooth walk A -> B -> C -> D across the random value t.
                float3 col = _StarColorA.rgb;
                col = lerp(col, _StarColorB.rgb, smoothstep(0.18, 0.42, t));
                col = lerp(col, _StarColorC.rgb, smoothstep(0.45, 0.68, t));
                col = lerp(col, _StarColorD.rgb, smoothstep(0.72, 0.95, t));
                col = lerp(_StarColorA.rgb, col, _PaletteMix);
                float grey = dot(col, float3(0.299, 0.587, 0.114));
                return max(lerp(grey.xxx, col, _ColorSaturation), 0.0);
            }

            // One layer of stars. uv is in "pattern units"; scale = cells
            // across. pixelSize is the size of one screen pixel in the same
            // units, used by the anti-shimmer minimum-size clamp.
            float3 starLayer(float2 uv, float scale, float layerSeed, float pixelSize, float brightnessScale)
            {
                float2 p = uv * scale;
                float2 cell = floor(p);
                float2 f = frac(p);
                // Density only needs hash22's x; computing y too was
                // wasted work. hash21 here returns the identical value.
                if (hash21(cell + layerSeed) > _StarDensity) return float3(0, 0, 0);

                // Star sits in the middle half of its cell so its light
                // never has to cross a cell edge (no neighbour search,
                // which is what keeps this cheap enough for Quest).
                float2 centre = 0.28 + 0.44 * hash22(cell + layerSeed + 7.31);
                float2 d = f - centre;                 // cell units
                float dist2 = dot(d, d);
                float dist = sqrt(dist2);

                float colourPick = hash21(cell + layerSeed + 3.17);
                float sizePick = hash21(cell + layerSeed + 5.53);
                // Most stars small/dim, a few large/bright.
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

                // Core: photographic gaussian, clamped to a minimum pixel
                // size so tiny stars do not shimmer/alias on Quest.
                float coreR = (0.012 + 0.05 * bigness) * _StarSize * (1.0 + 0.35 * glint);
                float minR = _AntiShimmer * pixelSize * scale; // in cell units
                float rEff = max(coreR, minR);
                float rEff2 = rEff * rEff;
                float core = exp(-dist2 / rEff2);
                // Keep total light roughly constant when clamped bigger.
                core *= (coreR * coreR) / rEff2 * 0.85 + 0.15;

                float3 result = col * core * brightness;
                // White-hot centre on the brightest stars.
                if (_WhiteCoreAmount > 0.0)
                    result += float3(1, 1, 1) * core * core * bigness * _WhiteCoreAmount * brightness * (1.0 + 2.0 * glint);

                // Four-point diffraction spikes, only worth it on bigger stars.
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

                // Soft halo around brighter stars.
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

            float4 frag(v2f i) : SV_Target
            {
                float3 dir = normalize(i.dir);

                // Skybox rotation around Y.
                float ra = radians(_Rotation);
                float rs = sin(ra), rc = cos(ra);
                dir = float3(dir.x * rc + dir.z * rs, dir.y, -dir.x * rs + dir.z * rc);

                // Background gradient by height.
                float h = pow(saturate(dir.y * 0.5 + 0.5), _BgGradientPower);
                float3 col = lerp(_BgColorBottom.rgb, _BgColorTop.rgb, h);

                // Cube-face projection (like a cubemap): dominant axis picks
                // the face, the other two components give 2D pattern coords.
                float3 ad = abs(dir);
                float2 uv;
                float faceId;
                if (ad.x >= ad.y && ad.x >= ad.z)      { uv = dir.zy / ad.x; faceId = dir.x > 0 ? 1.0 : 2.0; }
                else if (ad.y >= ad.z)                 { uv = dir.xz / ad.y; faceId = dir.y > 0 ? 3.0 : 4.0; }
                else                                   { uv = dir.xy / ad.z; faceId = dir.z > 0 ? 5.0 : 6.0; }
                uv = uv * 0.5 + 0.5;
                float2 faceOffset = float2(faceId * 13.73, faceId * 7.91);

                // Screen-pixel size in pattern units, for anti-shimmer.
                float pixelSize = length(fwidth(uv));

                #ifdef _USE_GLOW
                    if (_GlowAmount > 0.0)
                    {
                        float glow = valueNoise(uv * _GlowScale + faceOffset)
                                   * 0.65 + valueNoise(uv * _GlowScale * 2.7 + faceOffset + 31.0) * 0.35;
                        col += _GlowColor.rgb * pow(saturate(glow), 2.2) * _GlowAmount;
                    }
                #endif

                // Three star layers: different scale + rotation each, so no
                // grid or cell pattern is visible.
                // Exact-zero early-out: density or brightness 0 makes
                // every layer exactly black, so skip all three.
                // rot2(uv, 0) is exactly uv, so layer 1 skips the call.
                if (_StarDensity > 0.0 && _StarBrightness > 0.0)
                {
                    float3 stars = float3(0, 0, 0);
                    stars += starLayer(uv + faceOffset,            _PatternScale,        0.0,  pixelSize, 1.0);
                    stars += starLayer(rot2(uv, 0.7)  + faceOffset, _PatternScale * 1.9,  41.0, pixelSize, 0.75);
                    #ifndef _PERF_TWO_LAYERS
                    stars += starLayer(rot2(uv, -1.15) + faceOffset, _PatternScale * 3.7, 83.0, pixelSize, 0.5);
                    #endif
                    col += stars * _StarBrightness;
                }

                #ifdef _USE_BOKEH
                    if (_BokehAmount > 0.0 && _BokehDensity > 0.0)
                    {
                        float drift = _Time.y * _BokehDrift * 0.02;
                        col += bokehLayer(rot2(uv, 0.35) + faceOffset, _PatternScale * 0.30, 121.0, drift);
                        col += bokehLayer(rot2(uv, -0.9) + faceOffset, _PatternScale * 0.55, 167.0, -drift * 0.7) * 0.7;
                    }
                #endif

                #ifdef _USE_HERO
                {
                    float az = radians(_HeroAzimuth);
                    float el = radians(_HeroElevation);
                    float3 heroDir = float3(sin(az) * cos(el), sin(el), cos(az) * cos(el));
                    float facing = dot(dir, heroDir);
                    if (facing > 0.05 && (_HeroAmount > 0.0 || _RingAmount > 0.0))
                    {
                        float3 tangent = normalize(cross(float3(0, 1, 0), heroDir) + float3(0.0001, 0, 0));
                        float3 bitangent = cross(heroDir, tangent);
                        float2 hd = float2(dot(dir, tangent), dot(dir, bitangent)) / facing;
                        float r = length(hd) / max(_HeroSize, 0.001);
                        float ang = atan2(hd.y, hd.x);
                        float core = exp(-r * r * 14.0) * 2.2 + exp(-r * 3.2) * 0.8;
                        float rays = pow(abs(cos(ang * _HeroRayCount * 0.5)), _HeroRaySharpness)
                                   * exp(-r * 2.4);
                        float crossSpike = (exp(-abs(hd.x) * 26.0 / _HeroSize) * exp(-abs(hd.y) * 2.2 / _HeroSize)
                                          + exp(-abs(hd.y) * 26.0 / _HeroSize) * exp(-abs(hd.x) * 2.2 / _HeroSize));
                        if (_HeroAmount > 0.0)
                            col += _HeroColor.rgb * (core + rays * 0.85 + crossSpike * 0.9) * _HeroAmount;
                        // Rainbow halo ring: spectral colours around the ring.
                        if (_RingAmount > 0.0)
                        {
                            float ringBand = exp(-pow((r - _RingSize) / max(_RingWidth, 0.001), 2.0));
                            float3 rainbow = 0.5 + 0.5 * cos(6.2831853 * (r * 1.15 + float3(0.0, 0.33, 0.67)));
                            float grey = dot(rainbow, float3(0.299, 0.587, 0.114));
                            rainbow = max(lerp(grey.xxx, rainbow, _RingSaturation), 0.0);
                            col += rainbow * ringBand * _RingAmount * 0.55;
                        }
                    }
                }
                #endif

                col *= _Exposure;
                return float4(col, 1.0);
            }
            ENDCG
        }
    }
    FallBack Off
}
