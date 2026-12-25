// TileFloorQuest.shader — Quest/TileFloor
// Procedural tile-floor smart material for VRChat standalone Quest.
// Unity 2022.3.22f1, Built-in Render Pipeline, VRChat Worlds SDK 3.10.6.
// Opaque, one ForwardBase pass (+ ForwardAdd only if extra realtime lights
// touch it, + ShadowCaster). No textures: every layout, material, grout
// line, bevel and wear pattern is computed in the fragment shader, so the
// whole 24-preset library costs zero texture memory and no texture
// download size in your world.
//
// Layouts:  Square / Running bond / Diamond / Hexagon / Octagon & dot / Plank
// Materials: Plain glaze / Marble / Ceramic crackle / Terrazzo / Slate /
//            Concrete / Encaustic motif / Wood grain / Travertine /
//            Speckled vinyl / Porcelain / Granite / Pool glass mosaic
// Projection: Triplanar (world-space metres, no UVs needed — drag onto any
//             floor, step, plinth or curved surface) or UV.
// Relief: bevelled tile edges + recessed grout via derivative bump normal,
//         plus gated parallax occlusion mapping (POM) that ray-marches the
//         analytic grout height field so grout sits visibly below tile
//         faces at grazing angles. POM fades out with distance and can be
//         switched off entirely for the cheapest Quest path.
// Anti-shimmer: grout edges are anti-aliased with screen-space derivatives
//         (ddx/ddy footprint) and fine-detail contrast/speckle fades as
//         the pixel footprint grows, so floors do
//         not sparkle or crawl at distance in headset.
//
// Stripping unused code: layout/material/projection/POM are uniform
// branches — on Quest's Adreno GPU a uniform branch is coherent, so the
// untaken side costs no execution, only instruction-cache space. There are
// deliberately NO shader keywords/multi_compile for layouts or materials:
// 6 layouts x 13 materials would be 78+ variants to compile and ship.
// For a single-preset floor, Editor/TileFloorSlimExport.cs writes a copy
// with TILE_SLIM_LAYOUT / TILE_SLIM_MATERIAL defines (and optionally
// TILE_SLIM_NO_POM) so
// the preprocessor removes every other layout and material entirely.
// Or bake down to textures (Editor/TileFloorBakeWindow.cs) and use Standard.
// Optimisation pass (exact-zero / early-out / reuse only, no new
// properties, no precision change): height reuses the layout result
// already computed for shading; hex parity hash is skipped where parity
// cannot be used (height/POM steps, Checker Mix 0 non-encaustic);
// Checker Mix 0, Per-Tile Variation 0, Wear 0, Dirt 0, Pattern
// Rotation 0 and Normal Relief 0 skip their maths exactly; grout noise
// is skipped where the grout mask is exactly 0; the reflection probe
// is skipped where roughness makes its contribution exactly 0.
// Cheaper quality-changing options remain the existing opt-ins: POM
// off/shorter fade, UV projection, slim export, bake-down.
// Not a URP/HDRP drop-in. Built-in RP only.
Shader "Quest/TileFloor"
{
    Properties
    {
        [Header(Preset)]
        // Handled by Editor/TileFloorShaderGUI.cs (24 named presets).
        // Without the Editor folder this is just a number; README.txt lists
        // every preset's values so nothing is locked behind the GUI.
        _Preset ("Preset (GUI)", Float) = 0

        [Header(Layout)]
        [Enum(Square,0,Running bond,1,Diamond,2,Hexagon,3,Octagon and dot,4,Plank,5)]
        _Layout ("Layout", Float) = 0
        [Enum(Plain glaze,0,Marble,1,Ceramic crackle,2,Terrazzo,3,Slate,4,Concrete,5,Encaustic motif,6,Wood grain,7,Travertine,8,Speckled vinyl,9,Porcelain,10,Granite,11,Pool glass mosaic,12)]
        _MaterialType ("Material", Float) = 0
        _TileSize ("Tile Size (m)", Range(0.05, 1.5)) = 0.3
        _CheckerMix ("Checker Mix (A/B tiles)", Range(0, 1)) = 1
        _Rotation ("Pattern Rotation (deg)", Range(-180, 180)) = 0
        _Seed ("Seed", Range(0, 100)) = 7

        [Header(Colours)]
        _ColorA ("Colour A", Color) = (0.09, 0.09, 0.10, 1)
        _ColorB ("Colour B", Color) = (0.91, 0.90, 0.87, 1)
        _GroutColor ("Grout Colour", Color) = (0.54, 0.53, 0.50, 1)
        _PerTileVariation ("Per-Tile Variation", Range(0, 1)) = 0.35

        [Header(Grout Bevel and Relief)]
        _GroutWidth ("Grout Width (fraction of tile)", Range(0, 0.3)) = 0.035
        _Bevel ("Edge Bevel", Range(0, 1)) = 0.5
        _GroutDepth ("Grout Recess Depth", Range(0, 1)) = 0.6
        _NormalStrength ("Normal Relief Strength", Range(0, 2)) = 1
        [Toggle] _POM ("Parallax Grout (POM)", Float) = 1
        _POMDepth ("POM Depth", Range(0, 1)) = 0.5
        _POMFade ("POM Fade Distance (m)", Range(1, 30)) = 8

        [Header(Surface)]
        _Roughness ("Tile Roughness", Range(0.03, 1)) = 0.35
        _GroutRoughness ("Grout Roughness", Range(0.03, 1)) = 0.9
        _DetailScale ("Detail Scale", Range(0.2, 4)) = 1
        _DetailStrength ("Detail Strength (veins/chips/crackle)", Range(0, 1)) = 0.8
        _Wear ("Wear (edges and scratches)", Range(0, 1)) = 0.25
        _Dirt ("Dirt (grout and patches)", Range(0, 1)) = 0.2
        _Wetness ("Wetness (darken + sheen + puddles)", Range(0, 1)) = 0

        [Header(Projection)]
        [Enum(Triplanar,0,UV,1)] _Projection ("Projection", Float) = 0
        _UVScale ("UV Scale (tiles across UV 0..1)", Range(0.1, 40)) = 4
        _TriplanarSharpness ("Triplanar Blend Sharpness", Range(1, 16)) = 6
        [HideInInspector] _BakeMode ("Bake Mode", Float) = 0
        [HideInInspector] _BakeTiles ("Bake Tiles Across", Float) = 4
    }
    SubShader
    {
        Tags { "RenderType" = "Opaque" "Queue" = "Geometry" }
        LOD 200

        CGINCLUDE
        #include "UnityCG.cginc"
        #include "Lighting.cginc"
        #include "AutoLight.cginc"

        float _Layout, _MaterialType, _TileSize, _CheckerMix, _Rotation, _Seed;
        float4 _ColorA, _ColorB, _GroutColor;
        float _PerTileVariation;
        float _GroutWidth, _Bevel, _GroutDepth, _NormalStrength;
        float _POM, _POMDepth, _POMFade;
        float _Roughness, _GroutRoughness, _DetailScale, _DetailStrength;
        float _Wear, _Dirt, _Wetness;
        float _Projection, _UVScale, _TriplanarSharpness;
        float _BakeMode, _BakeTiles;

        // ---- hash / noise -------------------------------------------------
        float hash12(float2 p)
        {
            float3 p3 = frac(float3(p.xyx) * 0.1031);
            p3 += dot(p3, p3.yzx + 33.33);
            return frac((p3.x + p3.y) * p3.z);
        }
        float vnoise(float2 p)
        {
            float2 i = floor(p), f = frac(p);
            f = f * f * (3.0 - 2.0 * f);
            float a = hash12(i), b = hash12(i + float2(1, 0));
            float c = hash12(i + float2(0, 1)), d = hash12(i + float2(1, 1));
            return lerp(lerp(a, b, f.x), lerp(c, d, f.x), f.y);
        }
        float fbm(float2 p)
        {
            float v = 0.0, a = 0.5;
            for (int k = 0; k < 3; k++)
            {
                v += a * vnoise(p);
                p = mul(float2x2(1.6, 1.2, -1.2, 1.6), p);
                a *= 0.5;
            }
            return v; // ~0..0.875
        }
        // Voronoi: returns F1 distance, F2 distance, cell id hash.
        float3 voronoi(float2 p)
        {
            float2 ip = floor(p), fp = frac(p);
            float f1 = 8.0, f2 = 8.0, id = 0.0;
            for (int j = -1; j <= 1; j++)
            for (int i = -1; i <= 1; i++)
            {
                float2 g = float2(i, j);
                float2 o = float2(hash12(ip + g), hash12(ip + g + 19.19));
                float2 r = g + o - fp;
                float d = dot(r, r);
                if (d < f1) { f2 = f1; f1 = d; id = hash12(ip + g + 7.7); }
                else if (d < f2) { f2 = d; }
            }
            return float3(sqrt(f1), sqrt(f2), id);
        }

        // ---- layout -------------------------------------------------------
        // p is in tile units. Outputs tile id, local 0..1 coords, signed
        // distance to the tile edge (tile units, >0 inside the tile) and
        // checker parity (0 = A tile, 1 = B tile).
        void layoutInfo(float2 p, out float2 id, out float2 local,
                        out float edge, out float parity, bool needParity)
        {
            int lay = (int)round(_Layout);
            id = floor(p); local = frac(p); parity = 0.0;
#if !defined(TILE_SLIM_LAYOUT) || TILE_SLIM_LAYOUT == 1
            if (lay == 1)        // Running bond (2:1 bricks, half offset)
            {
                float2 q = float2(p.x, p.y * 2.0);
                float row = floor(q.y);
                q.x += 0.5 * fmod(abs(row), 2.0);
                id = float2(floor(q.x), row);
                local = frac(q);
                edge = min(min(local.x, 1.0 - local.x),
                           min(local.y, 1.0 - local.y) * 0.5);
                parity = fmod(abs(id.x + row), 2.0);
            }
#endif
#if !defined(TILE_SLIM_LAYOUT) || TILE_SLIM_LAYOUT == 5
            if (lay == 5)   // Plank (3:1, staggered rows)
            {
                float2 q = float2(p.x / 3.0, p.y * 2.0);
                float row = floor(q.y);
                q.x += frac(row * 0.381966);
                id = float2(floor(q.x), row);
                local = frac(q);
                edge = min(min(local.x, 1.0 - local.x) * 3.0,
                           min(local.y, 1.0 - local.y) * 0.5);
                parity = fmod(abs(id.x + row), 2.0);
            }
#endif
#if !defined(TILE_SLIM_LAYOUT) || TILE_SLIM_LAYOUT == 2
            if (lay == 2)   // Diamond (square grid rotated 45 deg)
            {
                float2 q = float2(p.x - p.y, p.x + p.y) * 0.70710678;
                id = floor(q); local = frac(q);
                edge = min(min(local.x, 1.0 - local.x),
                           min(local.y, 1.0 - local.y));
                parity = fmod(abs(id.x + id.y), 2.0);
            }
#endif
#if !defined(TILE_SLIM_LAYOUT) || TILE_SLIM_LAYOUT == 3
            if (lay == 3)   // Hexagon
            {
                float2 r = float2(1.0, 1.7320508);
                float2 h = r * 0.5;
                float2 a = fmod(p, r) - h;
                float2 b = fmod(p - h, r) - h;
                // fmod keeps sign in HLSL; wrap to centred cells:
                a = a - r * floor(a / r + 0.5);
                b = b - r * floor(b / r + 0.5);
                float2 gv = (dot(a, a) < dot(b, b)) ? a : b;
                id = floor((p - gv) * 2.0);
                local = gv + 0.5;
                float2 ag = abs(gv);
                edge = 0.5 - max(dot(ag, float2(0.8660254, 0.5)), ag.x);
                parity = needParity ? step(0.5, hash12(id + _Seed)) : 0.0;
            }
#endif
#if !defined(TILE_SLIM_LAYOUT) || TILE_SLIM_LAYOUT == 4
            if (lay == 4)   // Octagon & dot
            {
                id = floor(p); local = frac(p);
                float2 q = abs(local - 0.5);
                float oct = max(max(q.x, q.y), (q.x + q.y) * 0.70710678);
                float dOct = 0.455 - oct;              // inside octagon
                float dDot = min(q.x, q.y) - 0.405;    // inside corner dot
                edge = max(dOct, dDot);
                parity = (dDot > dOct) ? 1.0 : 0.0;    // dot = B tile
            }
#endif
#if !defined(TILE_SLIM_LAYOUT) || TILE_SLIM_LAYOUT == 0
            if (lay == 0)        // Square grid
            {
                id = floor(p); local = frac(p);
                edge = min(min(local.x, 1.0 - local.x),
                           min(local.y, 1.0 - local.y));
                parity = fmod(abs(id.x + id.y), 2.0);
            }
#endif
        }

        // Analytic height from an already-computed layout result:
        // 1 on tile face, recessed in grout, bevelled edge.
        float heightFromEdge(float edge, float2 id)
        {
            float gh = _GroutWidth * 0.5;
            float bw = 0.02 + _Bevel * 0.16;
            float t = saturate((edge - gh) / bw);
            float h = t * t * (3.0 - 2.0 * t);
            h = lerp(1.0 - _GroutDepth, 1.0, pow(h, 0.75));
            // Slight per-tile height jitter so big floors are not dead
            // flat. Exact-zero gate: variation 0 adds exactly 0.
            if (_PerTileVariation != 0.0)
                h += (hash12(id + _Seed * 3.1) - 0.5) * 0.05
                     * _PerTileVariation * step(gh, edge);
            return h;
        }
        float heightAt(float2 p)
        {
            float2 id, local; float edge, parity;
            // Parity is unused for height: skip the hex parity hash.
            layoutInfo(p, id, local, edge, parity, false);
            return heightFromEdge(edge, id);
        }

        // Gated POM: ray-march the analytic height field (cheap: layout
        // distance only, no material detail), then shade once at the hit.
        // viewT is the view direction projected into the pattern plane,
        // divided by its normal component, length-capped for grazing angles.
        float2 parallax(float2 p, float2 viewT, float fade)
        {
#ifdef TILE_SLIM_NO_POM
            return p;
#else
            if (_POM < 0.5 || fade <= 0.001 || _POMDepth <= 0.001
                || dot(viewT, viewT) == 0.0) return p;
#endif
            float depth = _POMDepth * 0.09 * fade;   // in tile units
            float2 delta = viewT * depth / 8.0;
            float layer = 1.0 / 8.0;
            float curDepth = 0.0;
            float2 cur = p;
            float curH = 1.0 - heightAt(cur);
            [loop] for (int k = 0; k < 8; k++)
            {
                if (curDepth >= curH) break;
                cur -= delta;
                curDepth += layer;
                curH = 1.0 - heightAt(cur);
            }
            // One linear interpolation step between the last two samples.
            float2 prev = cur + delta;
            float after = curH - curDepth;
            float before = (1.0 - heightAt(prev)) - (curDepth - layer);
            float w = after / max(after - before, 1e-5);
            return lerp(cur, prev, saturate(w));
        }

        // ---- material detail ----------------------------------------------
        // Returns albedo; writes roughness and micro-height.
        float3 materialAlbedo(float2 p, float2 id, float2 local, float parity,
                              float detailFade, out float rough,
                              out float microH)
        {
            int mtype = (int)round(_MaterialType);
            float ds = _DetailScale;
            float str = _DetailStrength * detailFade;
            float2 sp = p + _Seed * 13.73;
            // Checker: swap A/B on alternate tiles, by _CheckerMix amount.
            float3 colA = _ColorA.rgb;
            float3 colB = _ColorB.rgb;
            if (_CheckerMix != 0.0)
            {
                float swap = parity * _CheckerMix;
                colA = lerp(_ColorA.rgb, _ColorB.rgb, swap);
                colB = lerp(_ColorB.rgb, _ColorA.rgb, swap);
            }
            float3 alb = colA;
            rough = _Roughness;
            microH = 0.0;

#if !defined(TILE_SLIM_MATERIAL) || TILE_SLIM_MATERIAL == 1
            if (mtype == 1)           // Marble: warped fbm veins
            {
                float warp = fbm(sp * 1.4 * ds);
                float veinField = fbm(sp * 2.6 * ds + warp * 3.5);
                float vein = pow(saturate(1.0 - abs(veinField * 2.0 - 1.14)), 7.0);
                float vein2 = pow(saturate(1.0 - abs(fbm(sp * 6.0 * ds + 4.7) * 2.0 - 1.1)), 12.0);
                float cloud = fbm(sp * 0.9 * ds + 9.1);
                alb = colA * (0.92 + cloud * 0.16);
                alb = lerp(alb, colB, saturate(vein * 1.2 + vein2 * 0.7) * str);
                microH = vein * 0.15;
            }
#endif
#if !defined(TILE_SLIM_MATERIAL) || TILE_SLIM_MATERIAL == 2
            if (mtype == 2)      // Ceramic: mottle + crackle glaze
            {
                float mot = fbm(sp * 3.0 * ds);
                alb = colA * (0.90 + mot * 0.20);
                alb = lerp(alb, colB, smoothstep(0.55, 0.85, fbm(sp * 1.2 * ds + 3.3)) * 0.35 * str);
                float3 v = voronoi(sp * 14.0 * ds);
                float crack = 1.0 - smoothstep(0.0, 0.06, v.y - v.x);
                alb *= 1.0 - crack * 0.22 * str;
                rough = _Roughness * (0.8 + mot * 0.5);
                microH = crack * 0.2;
            }
#endif
#if !defined(TILE_SLIM_MATERIAL) || TILE_SLIM_MATERIAL == 3
            if (mtype == 3)      // Terrazzo: stone chips in cement
            {
                float3 v = voronoi(sp * 9.0 * ds);
                float3 v2 = voronoi(sp * 23.0 * ds + 31.0);
                float chip = smoothstep(0.42, 0.30, v.x);
                float chip2 = smoothstep(0.40, 0.28, v2.x);
                float3 chipCol = lerp(colB, float3(0.55, 0.42, 0.34),
                                      step(0.66, v.z));
                chipCol = lerp(chipCol, float3(0.30, 0.31, 0.34),
                               step(v.z, 0.33));
                chipCol *= 0.75 + v.z * 0.5;
                alb = colA * (0.94 + fbm(sp * 5.0 * ds) * 0.12);
                alb = lerp(alb, chipCol, chip * str);
                alb = lerp(alb, colB * (0.6 + v2.z * 0.7), chip2 * 0.8 * str);
                rough = _Roughness * (0.85 + chip * 0.3);
                microH = chip * 0.1;
            }
#endif
#if !defined(TILE_SLIM_MATERIAL) || TILE_SLIM_MATERIAL == 4
            if (mtype == 4)      // Slate: stretched layered noise
            {
                float lay = fbm(float2(sp.x * 1.5, sp.y * 7.0) * ds);
                float lay2 = fbm(sp * 6.0 * ds);
                alb = lerp(colA, colB, saturate(lay * 1.3 - 0.15));
                alb *= 0.85 + lay2 * 0.3;
                rough = saturate(_Roughness * (0.9 + lay2 * 0.25));
                microH = lay * 0.6 * str;
            }
#endif
#if !defined(TILE_SLIM_MATERIAL) || TILE_SLIM_MATERIAL == 5
            if (mtype == 5)      // Concrete: fbm, pits, speckle
            {
                float mot = fbm(sp * 2.2 * ds);
                float pit = smoothstep(0.72, 0.85, vnoise(sp * 26.0 * ds));
                float spk = hash12(floor(sp * 90.0 * ds));
                alb = lerp(colA, colB, mot * 0.8);
                alb *= 0.88 + mot * 0.24;
                alb *= 1.0 - pit * 0.35 * str;
                alb *= 0.96 + step(0.92, spk) * 0.10 * detailFade;
                rough = saturate(_Roughness * (0.9 + mot * 0.2));
                microH = pit * 0.5;
            }
#endif
#if !defined(TILE_SLIM_MATERIAL) || TILE_SLIM_MATERIAL == 6
            if (mtype == 6)      // Encaustic: two-tone motif per tile
            {
                float2 l = local - 0.5;
                // Rotate motif 90 deg on alternate tiles for the classic
                // interlocking Victorian pattern.
                if (parity > 0.5) l = float2(-l.y, l.x);
                float r = length(l);
                float diamond = abs(l.x) + abs(l.y);
                float motif = smoothstep(0.34, 0.32, diamond);
                float ring = smoothstep(0.035, 0.02, abs(r - 0.30));
                float centre = smoothstep(0.13, 0.11, r);
                float corner = smoothstep(0.20, 0.18,
                    length(abs(l) - float2(0.5, 0.5)));
                float petal = smoothstep(0.16, 0.14,
                    length(float2(abs(l.x), abs(l.y)) - float2(0.28, 0.0)));
                alb = colA * (0.94 + fbm(sp * 4.0) * 0.12);
                alb = lerp(alb, colB, saturate(motif * 0.85 + corner) * str);
                alb = lerp(alb, colA, saturate(ring + centre * 0.0) * str);
                alb = lerp(alb, colB, saturate(centre + petal * 0.7) * str);
                rough = _Roughness;
                microH = motif * 0.08;
            }
#endif
#if !defined(TILE_SLIM_MATERIAL) || TILE_SLIM_MATERIAL == 7
            if (mtype == 7)      // Wood grain (planks / wood-look tile)
            {
                float tone = hash12(id + _Seed);
                float grain = fbm(float2(sp.x * 1.2, sp.y * 14.0) * ds
                                  + tone * 7.0);
                float lines = pow(saturate(1.0 - abs(grain * 2.0 - 1.0)), 3.0);
                alb = lerp(colA, colB, saturate(grain * 1.4 - 0.2));
                alb *= 0.82 + tone * 0.36;
                alb *= 1.0 - lines * 0.18 * str;
                rough = _Roughness * (0.85 + grain * 0.3);
                microH = lines * 0.2;
            }
#endif
#if !defined(TILE_SLIM_MATERIAL) || TILE_SLIM_MATERIAL == 8
            if (mtype == 8)      // Travertine: bands + elongated pits
            {
                float band = sin((sp.y * 9.0 + fbm(sp * 1.5 * ds) * 4.0)
                                 * ds * 3.14159);
                float pit = smoothstep(0.68, 0.82,
                    vnoise(float2(sp.x * 6.0, sp.y * 30.0) * ds));
                alb = lerp(colA, colB, 0.5 + band * 0.28);
                alb *= 0.92 + fbm(sp * 3.0 * ds) * 0.16;
                alb *= 1.0 - pit * 0.30 * str;
                microH = pit * 0.6;
            }
#endif
#if !defined(TILE_SLIM_MATERIAL) || TILE_SLIM_MATERIAL == 9
            if (mtype == 9)      // Speckled vinyl / cork
            {
                float cloud = fbm(sp * 1.6 * ds);
                float spk1 = hash12(floor(sp * 70.0 * ds));
                float spk2 = hash12(floor(sp * 70.0 * ds) + 41.0);
                alb = lerp(colA, colB, cloud * 0.55);
                alb = lerp(alb, colB * 1.15, step(0.88, spk1) * detailFade);
                alb = lerp(alb, colA * 0.55, step(0.90, spk2) * detailFade);
                rough = _Roughness;
            }
#endif
#if !defined(TILE_SLIM_MATERIAL) || TILE_SLIM_MATERIAL == 10
            if (mtype == 10)     // Porcelain: near-plain, faint cloud
            {
                float cloud = fbm(sp * 1.1 * ds);
                alb = colA * (0.96 + cloud * 0.08);
                alb = lerp(alb, colB, smoothstep(0.6, 0.9, cloud) * 0.18 * str);
            }
#endif
#if !defined(TILE_SLIM_MATERIAL) || TILE_SLIM_MATERIAL == 11
            if (mtype == 11)     // Granite: crystal voronoi + speckle
            {
                float3 v = voronoi(sp * 16.0 * ds);
                float spk = hash12(floor(sp * 110.0 * ds));
                alb = lerp(colA, colB, v.z);
                alb *= 0.8 + v.z * 0.45;
                alb = lerp(alb, float3(0.05, 0.05, 0.06),
                           step(0.93, spk) * detailFade);
                alb = lerp(alb, float3(0.95, 0.95, 0.96),
                           step(spk, 0.06) * detailFade);
                rough = _Roughness * (0.8 + v.z * 0.4);
                microH = v.z * 0.15;
            }
#endif
#if !defined(TILE_SLIM_MATERIAL) || TILE_SLIM_MATERIAL == 12
            if (mtype == 12)          // Pool glass mosaic: glossy aqua chips
            {
                float3 v = voronoi(sp * 6.0 * ds);
                float chipTone = hash12(id * 3.7 + _Seed);
                alb = lerp(colA, colB, chipTone);
                alb = lerp(alb, colB * 1.2, smoothstep(0.5, 0.9, v.z) * 0.5);
                alb *= 0.82 + vnoise(sp * 20.0 * ds) * 0.36;
                // Glassy sparkle flecks, faded with footprint.
                float spk = hash12(floor(sp * 130.0 * ds));
                alb += step(0.97, spk) * 0.35 * detailFade;
                rough = _Roughness * (0.6 + chipTone * 0.5);
                microH = chipTone * 0.2;
            }
#endif
#if !defined(TILE_SLIM_MATERIAL) || TILE_SLIM_MATERIAL == 0
            if (mtype == 0)           // Plain glaze
            {
                float mot = fbm(sp * 2.5 * ds);
                alb = colA * (0.94 + mot * 0.12);
                rough = _Roughness * (0.85 + mot * 0.3);
            }
#endif
            return alb;
        }

        struct TileSample
        {
            float3 albedo;
            float rough;
            float height;
        };

        // Full pattern evaluation at pattern-plane coords p (tile units).
        // viewT feeds POM; pomFade gates it by distance.
        TileSample samplePattern(float2 p, float2 viewT, float pomFade)
        {
            p = parallax(p, viewT, pomFade);
            float2 id, local; float edge, parity;
            // Parity only feeds Checker Mix and the encaustic motif
            // rotation; skip the hex parity hash when neither can use it.
            bool needParity = (_CheckerMix != 0.0)
                || ((int)round(_MaterialType) == 6);
            layoutInfo(p, id, local, edge, parity, needParity);

            // Anti-shimmer: pixel footprint in tile units.
            float footprint = max(length(float2(ddx(p.x), ddy(p.x))),
                                  length(float2(ddx(p.y), ddy(p.y))));
            float detailFade = saturate(1.0 - footprint * 6.0);
            float aa = max(footprint * 0.7, 0.0015);

            float rough, microH;
            float3 alb = materialAlbedo(p, id, local, parity, detailFade,
                                        rough, microH);

            // Per-tile tint variation (exact-zero gate at 0).
            if (_PerTileVariation != 0.0)
            {
                float tv = hash12(id + _Seed * 1.37);
                alb *= 1.0 + (tv - 0.5) * 0.36 * _PerTileVariation;
                alb = lerp(alb, alb * float3(1.04, 0.99, 0.92),
                           (tv - 0.5) * _PerTileVariation);
            }

            // Grout mask with derivative anti-aliasing.
            float gh = _GroutWidth * 0.5;
            float grout = 1.0 - smoothstep(gh - aa, gh + aa, edge);

            // Grout colour noise only where the grout mask is non-zero
            // (the lerp below discards it exactly where grout == 0).
            float3 groutCol = alb;
            if (grout > 0.0)
                groutCol = _GroutColor.rgb
                    * (0.85 + vnoise(p * 18.0) * 0.3);

            // Dirt: patches + grime concentrated in grout.
            // Exact-zero gate: Dirt 0 multiplies by exactly 1.
            if (_Dirt != 0.0)
            {
                float dirtPatch = fbm(p * 0.35 + _Seed);
                groutCol *= 1.0 - _Dirt * (0.35 + dirtPatch * 0.45);
                alb *= 1.0 - _Dirt
                    * smoothstep(0.45, 0.85, dirtPatch) * 0.35;
            }

            // Wear: pale worn edges + fine scratches.
            // Exact-zero gate: Wear 0 changes nothing below.
            if (_Wear != 0.0)
            {
                float edgeWear = smoothstep(gh + 0.10, gh + 0.01, edge)
                                 * (1.0 - grout);
                alb = lerp(alb, alb * 1.25 + 0.06,
                           edgeWear * _Wear * 0.7);
                if (detailFade > 0.0)
                {
                    float scratch = pow(saturate(1.0 - abs(
                        vnoise(float2(p.x * 2.0, p.y * 60.0)) * 2.0
                        - 1.0)), 8.0);
                    alb *= 1.0 + scratch * _Wear * 0.12 * detailFade;
                }
                rough = saturate(rough + edgeWear * _Wear * 0.25);
            }

            alb = lerp(alb, groutCol, grout);
            rough = lerp(rough, _GroutRoughness, grout);

            // Wetness: darken, drop roughness, puddle mask goes mirror-smooth.
            if (_Wetness > 0.001)
            {
                float puddle = smoothstep(0.55, 0.75,
                    fbm(p * 0.5 + _Seed * 2.0)) * _Wetness;
                alb *= 1.0 - _Wetness * 0.28 - puddle * 0.15;
                rough = lerp(rough, rough * 0.25, _Wetness * 0.8);
                rough = lerp(rough, 0.05, puddle);
            }

            TileSample s;
            s.albedo = alb;
            s.rough = saturate(rough);
            float h = heightFromEdge(edge, id); // reuse layout above
            s.height = h + microH * 0.04 * (1.0 - grout) * detailFade;
            // Grout AO baked into albedo slightly (real AO comes from
            // lightmaps/probes; this keeps recesses reading in flat light).
            s.albedo *= lerp(1.0, 0.82, grout * _GroutDepth);
            return s;
        }

        // Derivative bump: perturb world normal by procedural height.
        float3 perturbNormal(float3 n, float3 pos, float h, float strength)
        {
            if (strength == 0.0) return n;
            float3 dpx = ddx(pos), dpy = ddy(pos);
            float dhx = ddx(h), dhy = ddy(h);
            float3 r1 = cross(dpy, n), r2 = cross(n, dpx);
            float det = dot(dpx, r1);
            float3 grad = sign(det) * (dhx * r1 + dhy * r2);
            return normalize(abs(det) * n - grad * strength);
        }

        struct appdata
        {
            float4 vertex : POSITION;
            float3 normal : NORMAL;
            float2 uv : TEXCOORD0;
            float2 uv1 : TEXCOORD1;
            UNITY_VERTEX_INPUT_INSTANCE_ID
        };
        struct v2f
        {
            float4 pos : SV_POSITION;
            float3 worldPos : TEXCOORD0;
            float3 worldNormal : TEXCOORD1;
            float2 uv : TEXCOORD2;
            #ifdef LIGHTMAP_ON
            float2 lightmapUV : TEXCOORD3;
            #endif
            UNITY_SHADOW_COORDS(4)
            UNITY_FOG_COORDS(5)
            UNITY_VERTEX_INPUT_INSTANCE_ID
            UNITY_VERTEX_OUTPUT_STEREO
        };

        v2f vert(appdata v)
        {
            v2f o;
            UNITY_SETUP_INSTANCE_ID(v);
            UNITY_TRANSFER_INSTANCE_ID(v, o);
            UNITY_INITIALIZE_VERTEX_OUTPUT_STEREO(o);
            o.pos = UnityObjectToClipPos(v.vertex);
            o.worldPos = mul(unity_ObjectToWorld, v.vertex).xyz;
            o.worldNormal = UnityObjectToWorldNormal(v.normal);
            o.uv = v.uv;
            #ifdef LIGHTMAP_ON
            o.lightmapUV = v.uv1 * unity_LightmapST.xy + unity_LightmapST.zw;
            #endif
            UNITY_TRANSFER_SHADOW(o, v.uv1);
            UNITY_TRANSFER_FOG(o, o.pos);
            return o;
        }

        float2 rotate2(float2 p, float deg)
        {
            if (deg == 0.0) return p;
            float a = deg * 0.01745329252;
            float c = cos(a), s = sin(a);
            return float2(c * p.x - s * p.y, s * p.x + c * p.y);
        }
        float2 capViewT(float2 t)
        {
            float l = length(t);
            return t * min(1.0, 2.5 / max(l, 1e-4));
        }

        fixed4 fragBase(v2f i) : SV_Target
        {
            UNITY_SETUP_INSTANCE_ID(i);
            UNITY_SETUP_STEREO_EYE_INDEX_POST_VERTEX(i);
            // Bake-down route (Editor/TileFloorBakeWindow.cs): render the
            // pattern flat in UV space to Albedo/Normal/Mask PNGs (seamless
            // repeat only for some layouts), then use a plain Standard
            // material at zero procedural cost.
            if (_BakeMode > 0.5)
            {
                float2 bp = i.uv * _BakeTiles;
                TileSample bs = samplePattern(bp, float2(0, 0), 0.0);
                if (_BakeMode < 1.5) return float4(bs.albedo, 1.0);
                if (_BakeMode < 2.5)
                {
                    float e = 0.01;
                    float hx = heightAt(bp + float2(e, 0)) - heightAt(bp - float2(e, 0));
                    float hy = heightAt(bp + float2(0, e)) - heightAt(bp - float2(0, e));
                    float3 tn = normalize(float3(-hx * _NormalStrength * 2.0,
                                                 -hy * _NormalStrength * 2.0, 1.0));
                    return float4(tn * 0.5 + 0.5, 1.0);
                }
                return float4(bs.rough, 0.0, bs.height, 1.0);
            }
            float3 wp = i.worldPos;
            float3 wn = normalize(i.worldNormal);
            float3 viewDir = normalize(_WorldSpaceCameraPos - wp);
            float camDist = distance(wp, _WorldSpaceCameraPos);
            float pomFade = 1.0 - smoothstep(_POMFade * 0.6, _POMFade, camDist);

            TileSample s;
            if (_Projection > 0.5)  // UV
            {
                float2 p = rotate2(i.uv * _UVScale, _Rotation);
                float2 viewT = capViewT(viewDir.xz / max(viewDir.y, 0.2));
                s = samplePattern(p, viewT, pomFade);
            }
            else                    // Triplanar, world metres
            {
                float3 w = pow(abs(wn), _TriplanarSharpness);
                w /= (w.x + w.y + w.z);
                s.albedo = 0; s.rough = 0; s.height = 0;
                if (w.x > 0.01)
                {
                    float2 p = rotate2(wp.zy / _TileSize, _Rotation);
                    float2 vt = capViewT(viewDir.zy / max(abs(viewDir.x), 0.2)
                                         * sign(viewDir.x));
                    TileSample a = samplePattern(p, vt, pomFade);
                    s.albedo += a.albedo * w.x; s.rough += a.rough * w.x;
                    s.height += a.height * w.x;
                }
                if (w.y > 0.01)
                {
                    float2 p = rotate2(wp.xz / _TileSize, _Rotation);
                    float2 vt = capViewT(viewDir.xz / max(abs(viewDir.y), 0.2)
                                         * sign(viewDir.y));
                    TileSample a = samplePattern(p, vt, pomFade);
                    s.albedo += a.albedo * w.y; s.rough += a.rough * w.y;
                    s.height += a.height * w.y;
                }
                if (w.z > 0.01)
                {
                    float2 p = rotate2(wp.xy / _TileSize, _Rotation);
                    float2 vt = capViewT(viewDir.xy / max(abs(viewDir.z), 0.2)
                                         * sign(viewDir.z));
                    TileSample a = samplePattern(p, vt, pomFade);
                    s.albedo += a.albedo * w.z; s.rough += a.rough * w.z;
                    s.height += a.height * w.z;
                }
            }

            // Normal relief, fading with distance so it cannot shimmer.
            float reliefFade = 1.0 - smoothstep(6.0, 18.0, camDist);
            float3 n = perturbNormal(wn, wp,
                s.height * _GroutDepth * 0.05,
                _NormalStrength * reliefFade);

            // Lighting: directional + SH ambient / lightmap + reflection probe.
            float3 lightDir = normalize(_WorldSpaceLightPos0.xyz);
            float atten = UNITY_LIGHT_ATTENUATION(i, wp);
            float ndl = saturate(dot(n, lightDir));
            float3 ambient;
            #ifdef LIGHTMAP_ON
            ambient = DecodeLightmap(UNITY_SAMPLE_TEX2D(
                unity_Lightmap, i.lightmapUV));
            #else
            ambient = ShadeSH9(float4(n, 1.0));
            #endif
            float3 diffuse = s.albedo * (_LightColor0.rgb * ndl * atten
                                         + ambient);

            float3 halfDir = normalize(lightDir + viewDir);
            float shininess = exp2(10.0 * (1.0 - s.rough) + 1.0);
            float spec = pow(saturate(dot(n, halfDir)), shininess)
                         * (1.0 - s.rough) * 0.6;
            float fresnel = pow(1.0 - saturate(dot(n, viewDir)), 5.0);
            float reflAmt = lerp(0.04, 1.0, fresnel) * (1.0 - s.rough)
                            * (1.0 - s.rough);
            float3 probe = float3(0.0, 0.0, 0.0);
            if (reflAmt > 0.0)
            {
                float3 reflDir = reflect(-viewDir, n);
                float mip = s.rough * 6.0;
                probe = UNITY_SAMPLE_TEXCUBE_LOD(unity_SpecCube0,
                    BoxProjectedCubemapDirection(reflDir, wp,
                        unity_SpecCube0_ProbePosition,
                        unity_SpecCube0_BoxMin, unity_SpecCube0_BoxMax),
                    mip).rgb;
                probe *= unity_SpecCube0_HDR.r;
            }
            float3 col = diffuse
                + _LightColor0.rgb * spec * ndl * atten
                + probe * reflAmt;

            UNITY_APPLY_FOG(i.fogCoord, col);
            return float4(col, 1.0);
        }

        fixed4 fragAdd(v2f i) : SV_Target
        {
            UNITY_SETUP_INSTANCE_ID(i);
            UNITY_SETUP_STEREO_EYE_INDEX_POST_VERTEX(i);
            float3 wp = i.worldPos;
            float3 wn = normalize(i.worldNormal);
            float3 viewDir = normalize(_WorldSpaceCameraPos - wp);
            // Extra realtime lights: no POM (cost), pattern only.
            TileSample s;
            if (_Projection > 0.5)
            {
                s = samplePattern(rotate2(i.uv * _UVScale, _Rotation),
                                  float2(0, 0), 0.0);
            }
            else
            {
                float3 w = pow(abs(wn), _TriplanarSharpness);
                w /= (w.x + w.y + w.z);
                s.albedo = 0; s.rough = 0; s.height = 0;
                if (w.x > 0.01)
                {
                    TileSample a = samplePattern(
                        rotate2(wp.zy / _TileSize, _Rotation), float2(0,0), 0.0);
                    s.albedo += a.albedo * w.x; s.rough += a.rough * w.x;
                    s.height += a.height * w.x;
                }
                if (w.y > 0.01)
                {
                    TileSample a = samplePattern(
                        rotate2(wp.xz / _TileSize, _Rotation), float2(0,0), 0.0);
                    s.albedo += a.albedo * w.y; s.rough += a.rough * w.y;
                    s.height += a.height * w.y;
                }
                if (w.z > 0.01)
                {
                    TileSample a = samplePattern(
                        rotate2(wp.xy / _TileSize, _Rotation), float2(0,0), 0.0);
                    s.albedo += a.albedo * w.z; s.rough += a.rough * w.z;
                    s.height += a.height * w.z;
                }
            }
            float3 n = perturbNormal(wn, wp, s.height * _GroutDepth * 0.05,
                                     _NormalStrength);
            float3 lightDir = normalize(UnityWorldSpaceLightDir(wp));
            float atten = UNITY_LIGHT_ATTENUATION(i, wp);
            float ndl = saturate(dot(n, lightDir));
            float3 halfDir = normalize(lightDir + viewDir);
            float shininess = exp2(10.0 * (1.0 - s.rough) + 1.0);
            float spec = pow(saturate(dot(n, halfDir)), shininess)
                         * (1.0 - s.rough) * 0.6;
            float3 col = (s.albedo * ndl + spec * ndl)
                         * _LightColor0.rgb * atten;
            UNITY_APPLY_FOG(i.fogCoord, col);
            return float4(col, 1.0);
        }
        ENDCG

        Pass
        {
            Tags { "LightMode" = "ForwardBase" }
            CGPROGRAM
            #pragma vertex vert
            #pragma fragment fragBase
            #pragma multi_compile_fwdbase
            #pragma multi_compile_fog
            #pragma multi_compile_instancing
            #pragma target 3.0
            ENDCG
        }
        Pass
        {
            Tags { "LightMode" = "ForwardAdd" }
            Blend One One
            ZWrite Off
            CGPROGRAM
            #pragma vertex vert
            #pragma fragment fragAdd
            #pragma multi_compile_fwdadd_fullshadows
            #pragma multi_compile_fog
            #pragma multi_compile_instancing
            #pragma target 3.0
            ENDCG
        }
        Pass
        {
            Tags { "LightMode" = "ShadowCaster" }
            CGPROGRAM
            #pragma vertex vertShadow
            #pragma fragment fragShadow
            #pragma multi_compile_shadowcaster
            #pragma multi_compile_instancing
            #pragma target 3.0
            struct v2fShadow { V2F_SHADOW_CASTER; };
            v2fShadow vertShadow(appdata_base v)
            {
                v2fShadow o;
                UNITY_SETUP_INSTANCE_ID(v);
                TRANSFER_SHADOW_CASTER_NORMALOFFSET(o)
                return o;
            }
            fixed4 fragShadow(v2fShadow i) : SV_Target
            {
                SHADOW_CASTER_FRAGMENT(i)
            }
            ENDCG
        }
    }
    CustomEditor "TileFloorShaderGUI"
    FallBack "Diffuse"
}
