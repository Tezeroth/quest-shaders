// ============================================================================
// Quest/ConcreteBrutalist - triplanar concrete smart material, many variations
// VRChat standalone Quest, Unity 2022.3.22f1 Built-in RP (BIRP), SDK 3.10.6.
// NOT URP/HDRP drop-in.
//
// WHAT IT IS
// One drag-and-drop material for brutalist worlds: a tileable 2K concrete
// texture set (albedo / normal / ORM) projected TRIPLANAR from world space,
// so walls, columns, steps and sculpted masses need no usable UVs and no
// tangents - only normals. On top of the base concrete, gated procedural
// layers give the variations (mix them freely, or use the preset values in
// the README / demo page):
//   board-formed (plank grooves + wood grain), exposed aggregate (pebbles),
//   bush-hammered (pitted), rough cast (coarse), weathered/stained
//   (damp blotches + efflorescence), mossy, cracked, spalled, polished
//   (low roughness preset), dark basalt / white concrete (tint presets),
//   wet concrete, formwork tie holes (toggle amount + spacing), grime
//   rain streaks, and optional panel joints (off by default - the material
//   does not force panelled brutalism on you).
//
// TEXTURES (assign all three - import settings on the demo page, section 02)
//   ConcreteBrutalist_Albedo_2K.jpg  sRGB ON
//   ConcreteBrutalist_Normal_2K.jpg  Texture Type = Normal map (sRGB off)
//   ConcreteBrutalist_ORM_2K.jpg     sRGB OFF, packed: R = ambient
//       occlusion, G = roughness, B = height mask (metallic is 0 -
//       concrete is not metal, so blue carries the height the wetness
//       pooling logic reads)
//   All three: Wrap Mode = Repeat, Filter Mode = Trilinear, Generate Mip
//   Maps ON, Aniso Level 4-8. The set is generated periodically: seamless,
//   fully tileable, no visible seam at any _TileSize.
//   _TileSize = metres per repeat, range 0.5-30, default 6 (~341 px/m).
//   The base set is deliberately hole-free: no baked blowholes or
//   pin pores. All pitting is procedural and
//   controllable (_PittingAmount, default 0.35; Smooth Poured sets 0
//   with Normal Strength 0.22 for a truly smooth finish, while the
//   other variations keep full bumpy stone relief). _AntiRepeat
//   (default 0.65) blends a rotated/rescaled second albedo sample in
//   large world-anchored patches plus macro brightness drift, so the
//   repeat does not read and Tile Size does not need shrinking to hide
//   holes. _DetailAmount re-samples the normal at a fixed 1.8 m repeat
//   close to camera so close-ups stay crisp
//   even at a 30 m tile. Quest memory: ASTC-compressed the set is roughly
//   4-7.5 MB with mips depending on block size; Max Size 1024 quarters it.
//
// AI IMPLEMENTATION NOTES (for an AI assistant working in the Unity project)
// ----------------------------------------------------------------------------
// - Geometry: STATIC environment only. Triplanar is world-anchored; on a
//   moving object the pattern swims. _Triplanar OFF = UV mode (cheaper,
//   sticks to surface, needs clean UVs + tangents; _UvScale sets how many
//   metres one UV unit covers). Board rows, tie holes and grime streaks
//   align to world Y on side faces in triplanar mode; in UV mode they
//   follow the UVs (V = up).
// - Every variation layer is GATED: amount 0 = skipped entirely, no cost.
//   Base cost: 3 texture taps per triplanar axis carrying weight >= 0.01
//   (flat wall = 3 taps), +1 albedo tap per axis while _AntiRepeat > 0,
//   +1 normal tap per axis while _DetailAmount > 0
//   and within its 4-14 m fade. Voronoi layers (aggregate, bush-hammered,
//   cracked) are the expensive ones - use one at a time on Quest, or keep
//   amounts on hero surfaces only via a second material. _TriplanarSharpness
//   up = fewer blended axes = cheaper.
// - Procedural relief (board grooves, pebbles, pits, cracks, tie holes,
//   panel grooves) is a shading height effect via screen-space derivatives:
//   silhouettes do not move, no displacement, no extra texture taps.
// - Light: one directional light (ForwardBase, receives shadows) + SH
//   ambient + reflection probe (unity_SpecCube0). Polished / wet presets
//   need a reflection probe placed over the concrete or they read flat.
// - _Seed shifts every procedural pattern; duplicate the material with a
//   different seed per building to break repetition between structures.
// - _ProjectionRotation (degrees, -180..180, default 0) rotates the
//   triplanar projection axes around world Y, so board rows stay level
//   while tie holes / panel joints / aggregate align to a building that
//   sits at an angle to the world axes. Gated: at 0 it is skipped and
//   costs nothing. No effect in UV mode.
// - _FarFadeDistance melts detail into _FarColor with distance so tiling
//   never reads across a big facade. Set _FarColor near your preset tint.
// PERFORMANCE (optimisation pass, findings first)
// At defaults the cost is NOT the variation layers (all amounts 0, gated
// by uniform branches and skipped). The drivers are: triplanar sampling
// (3 taps per blended axis: albedo/normal/ORM), +1 anti-repeat albedo
// tap and (within ~14 m) +1 close-up detail normal tap per blended
// axis, fbm/value-noise ALU (anti-repeat mask per axis, large colour
// variation and macro breakup globally), pitting hashes per axis, then
// whiteout normal blend, derivative bump where procedural height is
// non-zero, SH ambient, specular pow, reflection-probe cubemap and
// shadow attenuation. Flat wall near camera = 5 material taps + probe
// + shadow; three-axis blend near camera = 15 material taps + probe +
// shadow. Variation layers run per blended axis, so voronoi layers
// (aggregate / bush-hammered / cracked, 9-cell loop each) multiply on
// curved/angled surfaces. Far fade does not skip any sampling or
// noise; it only blends the result. One opaque ForwardBase pass, no
// GrabPass / depth texture / alpha test; screen coverage and overdraw
// multiply everything above.
// This pass adds only output-identical exact-zero / early-out / reuse
// guards (ORM height accumulation only while Wetness is on, detail
// rotation only while detail is on, far-fade blend only past its start,
// specular/probe/SH/shadow work only while their strength is non-zero,
// fresnel pow(x,5) as multiplies, board-row division reused) plus two
// clearly labelled OPT-IN Performance toggles, both default OFF, for
// quality-changing cheaper options: single-axis triplanar (dominant
// projection only, harder blend transitions) and cheap noise (fbm
// drops to one octave, coarser breakup). Existing properties, ranges,
// defaults and precision are unchanged; no half precision was added
// and nothing was blanket-converted. No frame-time gain is claimed:
// A baseline test of the pre-optimisation build is still pending:
// and Unity compile / Quest frame time remain unverified (below).
// Verification status: NOT compiled in Unity 2022.3, NOT frame-time tested
// on Quest 3 at time of writing. Check the Console on import.
// ============================================================================
Shader "Quest/ConcreteBrutalist"
{
    Properties
    {
        [Header(Texture set 2K tileable)]
        _AlbedoTex ("Albedo (sRGB)", 2D) = "white" {}
        _NormalTex ("Normal (linear, Normal map type)", 2D) = "bump" {}
        _ORMTex ("ORM packed R=AO G=Rough B=Height (linear)", 2D) = "gray" {}
        _TileSize ("Tile size (metres per repeat)", Range(0.5, 30)) = 6
        [Header(Projection)]
        [Toggle] _Triplanar ("Triplanar (static env, no UVs)", Float) = 1
        _TriplanarSharpness ("Triplanar blend sharpness", Range(1, 16)) = 6
        _UvScale ("UV scale (UV mode only, metres)", Range(0.1, 200)) = 10
        _ProjectionRotation ("Projection rotation (degrees, triplanar)", Range(-180, 180)) = 0
        _AntiRepeat ("Anti-repeat breakup", Range(0, 1)) = 0.65
        [Header(Base concrete)]
        _Tint ("Tint", Color) = (1, 1, 1, 1)
        _ColourVariation ("Large colour variation", Range(0, 1)) = 0.4
        _VariationScale ("Variation patch scale (per metre)", Range(0.01, 1)) = 0.12
        _Seed ("Pattern seed", Range(0, 50)) = 7
        _DetailAmount ("Close-up detail (anti-blur)", Range(0, 1)) = 0.35
        _PittingAmount ("Blowhole pitting amount", Range(0, 1)) = 0.35
        [Header(Variations mix freely 0 = off and free)]
        _BoardAmount ("Board-formed amount", Range(0, 1)) = 0
        _BoardWidth ("Board width (metres)", Range(0.08, 0.6)) = 0.22
        _AggregateAmount ("Exposed aggregate amount", Range(0, 1)) = 0
        _AggregateScale ("Aggregate stones (per metre)", Range(4, 40)) = 14
        _BushHammerAmount ("Bush-hammered amount", Range(0, 1)) = 0
        _RoughCastAmount ("Rough cast amount", Range(0, 1)) = 0
        _StainAmount ("Weathered / stained amount", Range(0, 1)) = 0
        _PatchScale ("Weathered patch size (metres)", Range(0.5, 12)) = 4
        _GrimeStreaks ("Grime rain streaks", Range(0, 1)) = 0
        _MossAmount ("Moss amount", Range(0, 1)) = 0
        _MossColor ("Moss colour", Color) = (0.23, 0.38, 0.14, 1)
        _CrackAmount ("Cracked amount", Range(0, 1)) = 0
        _SpallAmount ("Spalled amount", Range(0, 1)) = 0
        _TieHoles ("Formwork tie holes", Range(0, 1)) = 0
        _TieSpacing ("Tie hole spacing (metres)", Range(0.3, 2.5)) = 1.2
        _PanelJoints ("Panel joints (optional)", Range(0, 1)) = 0
        _PanelSpacing ("Panel spacing (metres)", Range(0.5, 6)) = 2.4
        [Header(Wetness)]
        _Wetness ("Wetness", Range(0, 1)) = 0
        _WetDarken ("Wet darkening", Range(0, 1)) = 0.55
        [Header(PBR response)]
        _NormalStrength ("Normal strength", Range(0, 2.5)) = 1
        _RoughnessScale ("Roughness scale", Range(0.2, 1.6)) = 1
        _AoStrength ("AO strength", Range(0, 2)) = 1
        _ReflectionStrength ("Reflection probe strength", Range(0, 2)) = 0.7
        _Specular ("Sun specular", Range(0, 2)) = 0.6
        _SunIntensity ("Sun intensity", Range(0, 2)) = 1
        _AmbientStrength ("Ambient (SH) strength", Range(0, 2)) = 1
        [Header(Distance fade)]
        _FarFadeDistance ("Far fade distance (metres)", Range(10, 400)) = 120
        _FarColor ("Far concrete colour", Color) = (0.55, 0.55, 0.53, 1)
        [Header(Performance opt-in default off quality changes)]
        [Toggle] _PerfSingleAxis ("Performance: single-axis triplanar (opt-in, harder blend transitions)", Float) = 0
        [Toggle] _PerfCheapNoise ("Performance: cheap noise one octave (opt-in, coarser breakup)", Float) = 0
    }
    SubShader
    {
        Tags { "RenderType" = "Opaque" "Queue" = "Geometry" }
        LOD 200

        Pass
        {
            Name "ForwardBase"
            Tags { "LightMode" = "ForwardBase" }
            CGPROGRAM
            #pragma vertex vert
            #pragma fragment frag
            #pragma multi_compile_fwdbase
            #pragma multi_compile_fog
            #pragma multi_compile_instancing
            #pragma target 3.0
            #include "UnityCG.cginc"
            #include "Lighting.cginc"
            #include "AutoLight.cginc"

            sampler2D _AlbedoTex; sampler2D _NormalTex; sampler2D _ORMTex;
            half _TileSize, _Triplanar, _TriplanarSharpness, _UvScale, _ProjectionRotation;
            half _AntiRepeat, _PittingAmount;
            half _ColourVariation, _VariationScale, _Seed, _DetailAmount;
            half _BoardAmount, _BoardWidth, _AggregateAmount, _AggregateScale;
            half _BushHammerAmount, _RoughCastAmount, _StainAmount, _PatchScale, _GrimeStreaks;
            half _MossAmount, _CrackAmount, _SpallAmount;
            half _TieHoles, _TieSpacing, _PanelJoints, _PanelSpacing;
            half _Wetness, _WetDarken;
            half _NormalStrength, _RoughnessScale, _AoStrength;
            half _ReflectionStrength, _Specular, _SunIntensity, _AmbientStrength;
            half _FarFadeDistance;
            float _PerfSingleAxis, _PerfCheapNoise;
            fixed4 _Tint, _MossColor, _FarColor;

            struct appdata
            {
                float4 vertex : POSITION;
                float3 normal : NORMAL;
                float4 tangent : TANGENT;
                float2 uv : TEXCOORD0;
                UNITY_VERTEX_INPUT_INSTANCE_ID
            };
            struct v2f
            {
                float4 pos : SV_POSITION;
                float3 worldPos : TEXCOORD0;
                float3 worldNormal : TEXCOORD1;
                float2 uv : TEXCOORD2;
                float3 worldTangent : TEXCOORD3;
                float3 worldBitangent : TEXCOORD4;
                UNITY_FOG_COORDS(5)
                UNITY_LIGHTING_COORDS(6, 7)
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
                o.worldTangent = UnityObjectToWorldDir(v.tangent.xyz);
                o.worldBitangent = cross(o.worldNormal, o.worldTangent) * v.tangent.w;
                o.uv = v.uv;
                UNITY_TRANSFER_FOG(o, o.pos);
                UNITY_TRANSFER_LIGHTING(o, v.uv);
                return o;
            }

            half hash21(float2 p)
            {
                p = frac(p * float2(123.34, 456.21));
                p += dot(p, p + 45.32);
                return frac(p.x * p.y);
            }
            half vnoise(float2 p)
            {
                float2 i = floor(p), f = frac(p);
                f = f * f * (3.0 - 2.0 * f);
                half a = hash21(i), b = hash21(i + float2(1, 0));
                half c = hash21(i + float2(0, 1)), d = hash21(i + float2(1, 1));
                return lerp(lerp(a, b, f.x), lerp(c, d, f.x), f.y);
            }
            half fbm2(float2 p)
            {
                // Opt-in cheap noise (default off): one octave instead
                // of two. Coarser breakup/stain/moss masks.
                if (_PerfCheapNoise > 0.5) return vnoise(p);
                return vnoise(p) * 0.65 + vnoise(p * 2.13 + 17.0) * 0.35;
            }
            // Voronoi: x = F1, y = F2, z = cell hash.
            half3 voronoi(float2 p)
            {
                float2 ip = floor(p), fp = frac(p);
                half f1 = 8.0, f2 = 8.0, id = 0.0;
                for (int j = -1; j <= 1; j++)
                for (int i = -1; i <= 1; i++)
                {
                    float2 g = float2(i, j);
                    float2 cell = ip + g;
                    float2 o = float2(hash21(cell), hash21(cell + 19.19));
                    float2 r = g + o - fp;
                    half d = dot(r, r);
                    if (d < f1) { f2 = f1; f1 = d; id = hash21(cell + 7.7); }
                    else if (d < f2) { f2 = d; }
                }
                return half3(sqrt(f1), sqrt(f2), id);
            }

            // Procedural variation layers for one projection plane.
            // p = plane coords in metres, vert = 1 on side faces (board rows,
            // tie holes, streaks live there), 0 on top faces.
            // Modifies albedo / rough / ao in place; returns shading height
            // (metres, small) and writes the moss mask for global blending.
            half patternPlane(float2 p, half vert,
                              inout half3 albedo, inout half rough,
                              inout half ao, out half mossMask)
            {
                half h = 0.0;
                mossMask = 0.0;
                float2 sp = p + _Seed * 3.71;

                // Sparse blowhole pitting: ~1.3 holes/m2 at full
                // amount, jittered grid (no voronoi loop). 0 = none;
                // Smooth Poured / Polished presets set it to 0.
                if (_PittingAmount > 0.001)
                {
                    float cell = 0.55;
                    float2 id = floor(sp / cell);
                    half on = step(0.62, hash21(id + 5.3));
                    float2 centre = (id + 0.25 + 0.5 * float2(
                        hash21(id + 3.1), hash21(id + 9.7))) * cell;
                    float rad = lerp(0.008, 0.030, hash21(id + 7.9));
                    half hole = (1.0 - smoothstep(rad * 0.55, rad,
                        length(sp - centre))) * on * _PittingAmount;
                    albedo *= 1.0 - hole * 0.38;
                    h -= hole * 0.004;
                    ao *= 1.0 - hole * 0.30;
                }

                if (_BoardAmount > 0.001 && vert > 0.001)
                {
                    half amt = _BoardAmount * vert;
                    float rowF = p.y / _BoardWidth;
                    float row = floor(rowF);
                    float f = frac(rowF);
                    float dGroove = min(f, 1.0 - f) * _BoardWidth;
                    half groove = 1.0 - smoothstep(0.0, 0.014, dGroove);
                    half grain = vnoise(float2(p.x * 2.2, p.y * 110.0));
                    half grain2 = vnoise(float2(p.x * 0.7 + row * 13.1, p.y * 34.0));
                    half plank = hash21(float2(row, _Seed));
                    albedo *= 1.0 - amt * (groove * 0.5
                        + (grain - 0.5) * 0.20 + (grain2 - 0.5) * 0.14
                        + (plank - 0.5) * 0.13);
                    h -= groove * 0.007 * amt;
                    rough = saturate(rough + amt * 0.04);
                }
                if (_AggregateAmount > 0.001)
                {
                    half3 v = voronoi(sp * _AggregateScale);
                    half edge = smoothstep(0.015, 0.11, v.y - v.x);
                    half3 pebble = lerp(half3(0.36, 0.33, 0.30),
                                        half3(0.78, 0.73, 0.66), v.z);
                    pebble = lerp(pebble, half3(0.55, 0.42, 0.33),
                                  step(0.78, v.z) * 0.7);
                    pebble = lerp(pebble, half3(0.22, 0.22, 0.24),
                                  step(v.z, 0.16) * 0.8);
                    pebble *= 0.85 + 0.3 * vnoise(sp * _AggregateScale * 3.0);
                    half3 matrix = albedo * 0.72;
                    albedo = lerp(albedo, lerp(matrix, pebble, edge),
                                  _AggregateAmount);
                    h += (edge - 0.45) * 0.005 * _AggregateAmount;
                    rough = lerp(rough, lerp(0.95, 0.55, edge),
                                 _AggregateAmount * 0.8);
                    ao *= 1.0 - (1.0 - edge) * 0.35 * _AggregateAmount;
                }
                if (_BushHammerAmount > 0.001)
                {
                    half3 v = voronoi(sp * 34.0);
                    half pit = smoothstep(0.36, 0.05, v.x);
                    half chip = vnoise(sp * 120.0);
                    albedo *= 1.0 - _BushHammerAmount
                        * (pit * 0.27 + (chip - 0.5) * 0.18);
                    h -= pit * 0.0035 * _BushHammerAmount;
                    rough = saturate(rough + _BushHammerAmount * 0.05);
                    ao *= 1.0 - pit * 0.3 * _BushHammerAmount;
                }
                if (_RoughCastAmount > 0.001)
                {
                    half coarse = fbm2(sp * 16.0);
                    half finer = vnoise(sp * 90.0);
                    albedo *= 1.0 + _RoughCastAmount
                        * ((coarse - 0.5) * 0.30 + (finer - 0.5) * 0.16);
                    h += (coarse - 0.5) * 0.009 * _RoughCastAmount;
                    rough = saturate(rough + _RoughCastAmount * 0.04);
                }
                if (_StainAmount > 0.001)
                {
                    // _PatchScale = metres per weathered patch
                    // (default 4, larger = broader damp patches).
                    float pf = 2.0 / max(_PatchScale, 0.1);
                    half blotch = fbm2(sp * 0.55 * pf);
                    half damp = smoothstep(0.52, 0.85, blotch);
                    half salt = smoothstep(0.72, 0.92,
                                           fbm2(sp * 1.4 * pf + 31.0));
                    albedo = lerp(albedo, albedo * half3(0.62, 0.58, 0.52),
                                  damp * _StainAmount);
                    albedo = lerp(albedo, half3(0.88, 0.87, 0.83),
                                  salt * _StainAmount * 0.55);
                    rough = lerp(rough, 0.98, damp * _StainAmount * 0.6);
                }
                if (_GrimeStreaks > 0.001 && vert > 0.001)
                {
                    half n = vnoise(float2(sp.x * 13.0, p.y * 0.32))
                           * vnoise(float2(sp.x * 3.2, p.y * 0.10));
                    half streak = smoothstep(0.16, 0.42, n)
                                * _GrimeStreaks * vert;
                    albedo *= 1.0 - streak * 0.42;
                    rough = lerp(rough, 0.45, streak * 0.5);
                }
                if (_CrackAmount > 0.001)
                {
                    half3 v = voronoi(sp * 1.55);
                    half mask = smoothstep(0.42, 0.72, fbm2(sp * 0.75));
                    half crack = (1.0 - smoothstep(0.0, 0.030, v.y - v.x))
                               * mask * _CrackAmount;
                    albedo *= 1.0 - crack * 0.58;
                    h -= crack * 0.005;
                    ao *= 1.0 - crack * 0.4;
                }
                if (_SpallAmount > 0.001)
                {
                    half spPatch = smoothstep(0.60, 0.70, fbm2(sp * 2.1 + 53.0))
                               * _SpallAmount;
                    half grit = vnoise(sp * 70.0);
                    half3 inner = half3(0.42, 0.38, 0.34)
                                * (0.75 + 0.5 * grit);
                    albedo = lerp(albedo, inner, spPatch * 0.9);
                    h -= spPatch * 0.007;
                    rough = lerp(rough, 1.0, spPatch);
                    ao *= 1.0 - spPatch * 0.25;
                }
                if (_TieHoles > 0.001 && vert > 0.001)
                {
                    float2 g = p / _TieSpacing;
                    float2 local = (frac(g) - 0.5) * _TieSpacing;
                    float d = length(local);
                    half hole = (1.0 - smoothstep(0.019, 0.029, d))
                              * _TieHoles * vert;
                    half rim = smoothstep(0.029, 0.044, d)
                             * (1.0 - smoothstep(0.044, 0.075, d))
                             * _TieHoles * vert;
                    half drip = (1.0 - smoothstep(0.008, 0.045, abs(local.x)))
                        * smoothstep(0.02, -0.35, local.y)
                        * step(local.y, 0.0) * _TieHoles * vert;
                    albedo *= 1.0 - hole * 0.64 - rim * 0.15 - drip * 0.24;
                    h -= hole * 0.012;
                    ao *= 1.0 - hole * 0.5;
                }
                if (_PanelJoints > 0.001)
                {
                    float2 g = p / _PanelSpacing;
                    float2 f = frac(g);
                    float2 dEdge = min(f, 1.0 - f) * _PanelSpacing;
                    half groove = 1.0 - smoothstep(0.0, 0.016,
                                        min(dEdge.x, dEdge.y));
                    groove *= _PanelJoints;
                    albedo *= 1.0 - groove * 0.55;
                    h -= groove * 0.008;
                    ao *= 1.0 - groove * 0.35;
                }
                if (_MossAmount > 0.001)
                {
                    half n = fbm2(sp * 1.7) * 0.72
                           + vnoise(sp * 9.0) * 0.28;
                    mossMask = smoothstep(0.54, 0.74, n) * _MossAmount;
                }
                return h;
            }

            void sampleAxis(float2 uv, out half3 alb, out half3 orm,
                            out half3 nrm)
            {
                alb = tex2D(_AlbedoTex, uv).rgb;
                orm = tex2D(_ORMTex, uv).rgb;
                nrm = UnpackNormal(tex2D(_NormalTex, uv));
            }

            // Anti-repeat breakup: blend the albedo with a rotated,
            // rescaled second sample in large soft patches (world-
            // anchored, never tiles), so the repeat does not read
            // even at a large Tile Size. +1 albedo tap per axis
            // while on; 0 = off and free. Albedo only - relief
            // (normal/ORM) stays single-sample, it repeats far
            // less visibly than colour.
            half3 antiBlend(float2 plane, half3 a)
            {
                if (_AntiRepeat < 0.001) return a;
                float2x2 rot = float2x2(0.80, 0.60, -0.60, 0.80);
                float2 uv2 = mul(rot, plane * 0.371) / _TileSize
                           + float2(0.37, 0.71) + _Seed * 0.013;
                half m = smoothstep(0.32, 0.68,
                    fbm2(plane * 0.16 + _Seed * 1.7)) * _AntiRepeat;
                return lerp(a, tex2D(_AlbedoTex, uv2).rgb, m * 0.85);
            }

            // Screen-space-derivative bump from procedural height.
            float3 perturbNormal(float3 n, float3 pos, float h)
            {
                float3 dpx = ddx(pos), dpy = ddy(pos);
                float dhx = ddx(h), dhy = ddy(h);
                float3 r1 = cross(dpy, n), r2 = cross(n, dpx);
                float det = dot(dpx, r1);
                float3 grad = sign(det) * (dhx * r1 + dhy * r2);
                return normalize(abs(det) * n - grad);
            }

            fixed4 frag(v2f i) : SV_Target
            {
                UNITY_SETUP_INSTANCE_ID(i);
                UNITY_SETUP_STEREO_EYE_INDEX_POST_VERTEX(i);
                float3 wp = i.worldPos;
                half3 wn = normalize(i.worldNormal);
                float camDist = distance(wp, _WorldSpaceCameraPos);
                half detailFade = 1.0 - smoothstep(4.0, 14.0, camDist);
                bool useDetail = _DetailAmount > 0.001 && detailFade > 0.001;

                half3 albedo = 0; half3 orm = 0; half3 n = wn;
                half rough = 0.0; half ao = 1.0; half mossMask = 0.0;
                float procH = 0.0;
                half3 detailWorld = wn;

                if (_Triplanar > 0.5)
                {
                    // Optional projection rotation around world Y (gated:
                    // free at 0). rp/rn are position/normal in projection
                    // space; normals are rotated back before lighting.
                    float3 rp = wp; half3 rn = wn;
                    half pc = 1.0, ps = 0.0;
                    if (abs(_ProjectionRotation) > 0.001)
                    {
                        half a = _ProjectionRotation * 0.01745329252;
                        pc = cos(a); ps = sin(a);
                        rp = float3(pc * wp.x - ps * wp.z, wp.y,
                                    ps * wp.x + pc * wp.z);
                        rn = normalize(half3(pc * wn.x - ps * wn.z, wn.y,
                                             ps * wn.x + pc * wn.z));
                    }
                    half3 w = pow(abs(rn), _TriplanarSharpness);
                    w /= (w.x + w.y + w.z);
                    // Opt-in single-axis triplanar (default off): keep
                    // only the dominant projection, so one axis samples
                    // instead of two/three. Harder blend transitions.
                    if (_PerfSingleAxis > 0.5)
                    {
                        if (w.x >= w.y && w.x >= w.z) w = half3(1, 0, 0);
                        else if (w.y >= w.z) w = half3(0, 1, 0);
                        else w = half3(0, 0, 1);
                    }
                    half3 nx = half3(0, 0, 1), ny = half3(0, 0, 1),
                          nz = half3(0, 0, 1);
                    half3 dnx = half3(0, 0, 1), dny = half3(0, 0, 1),
                          dnz = half3(0, 0, 1);
                    // X plane (side), Y plane (top), Z plane (side).
                    if (w.x > 0.01)
                    {
                        half3 a, o, tn; half mm;
                        sampleAxis(rp.zy / _TileSize, a, o, tn); nx = tn;
                        half r = saturate(o.g * _RoughnessScale);
                        half aoA = o.r;
                        a = antiBlend(rp.zy, a);
                        float hh = patternPlane(rp.zy, 1.0, a, r, aoA, mm);
                        albedo += a * w.x;
                        // ORM height is only read by wetness.
                        if (_Wetness > 0.001) orm += o * w.x;
                        rough += r * w.x;
                        ao = lerp(ao, aoA, w.x); mossMask += mm * w.x;
                        procH += hh * w.x;
                        if (useDetail)
                            dnx = UnpackNormal(tex2D(_NormalTex, rp.zy / 1.8));
                    }
                    if (w.y > 0.01)
                    {
                        half3 a, o, tn; half mm;
                        sampleAxis(rp.xz / _TileSize, a, o, tn); ny = tn;
                        half r = saturate(o.g * _RoughnessScale);
                        half aoA = o.r;
                        a = antiBlend(rp.xz, a);
                        float hh = patternPlane(rp.xz, 0.0, a, r, aoA, mm);
                        albedo += a * w.y;
                        // ORM height is only read by wetness.
                        if (_Wetness > 0.001) orm += o * w.y;
                        rough += r * w.y;
                        ao = lerp(ao, aoA, w.y); mossMask += mm * w.y;
                        procH += hh * w.y;
                        if (useDetail)
                            dny = UnpackNormal(tex2D(_NormalTex, rp.xz / 1.8));
                    }
                    if (w.z > 0.01)
                    {
                        half3 a, o, tn; half mm;
                        sampleAxis(rp.xy / _TileSize, a, o, tn); nz = tn;
                        half r = saturate(o.g * _RoughnessScale);
                        half aoA = o.r;
                        a = antiBlend(rp.xy, a);
                        float hh = patternPlane(rp.xy, 1.0, a, r, aoA, mm);
                        albedo += a * w.z;
                        // ORM height is only read by wetness.
                        if (_Wetness > 0.001) orm += o * w.z;
                        rough += r * w.z;
                        ao = lerp(ao, aoA, w.z); mossMask += mm * w.z;
                        procH += hh * w.z;
                        if (useDetail)
                            dnz = UnpackNormal(tex2D(_NormalTex, rp.xy / 1.8));
                    }
                    // Whiteout-style triplanar normal blend.
                    half3 nX = half3(nx.xy + rn.zy, abs(nx.z) * rn.x);
                    half3 nY = half3(ny.xy + rn.xz, abs(ny.z) * rn.y);
                    half3 nZ = half3(nz.xy + rn.xy, abs(nz.z) * rn.z);
                    n = normalize(nX.zyx * w.x + nY.xzy * w.y + nZ.xyz * w.z);
                    n = normalize(lerp(rn, n, saturate(_NormalStrength)));
                    if (useDetail)
                    {
                        half3 dnX = half3(dnx.xy + rn.zy, abs(dnx.z) * rn.x);
                        half3 dnY = half3(dny.xy + rn.xz, abs(dny.z) * rn.y);
                        half3 dnZ = half3(dnz.xy + rn.xy, abs(dnz.z) * rn.z);
                        detailWorld = normalize(dnX.zyx * w.x
                                              + dnY.xzy * w.y
                                              + dnZ.xyz * w.z);
                    }
                    if (abs(_ProjectionRotation) > 0.001)
                    {
                        n = normalize(half3(pc * n.x + ps * n.z, n.y,
                                            -ps * n.x + pc * n.z));
                        if (useDetail)
                            detailWorld = normalize(half3(
                                pc * detailWorld.x + ps * detailWorld.z,
                                detailWorld.y,
                                -ps * detailWorld.x + pc * detailWorld.z));
                    }
                }
                else
                {
                    float2 uv = i.uv * (_UvScale / _TileSize);
                    half3 tn; half mm;
                    sampleAxis(uv, albedo, orm, tn);
                    rough = saturate(orm.g * _RoughnessScale);
                    ao = orm.r;
                    float2 p = i.uv * _UvScale;
                    albedo = antiBlend(p, albedo);
                    procH = patternPlane(p, 1.0, albedo, rough, ao, mm);
                    mossMask = mm;
                    tn.xy *= _NormalStrength;
                    n = normalize(i.worldTangent * tn.x
                                + i.worldBitangent * tn.y + wn * tn.z);
                    if (useDetail)
                    {
                        half3 dn = UnpackNormal(
                            tex2D(_NormalTex, i.uv * (_UvScale / 1.8)));
                        detailWorld = normalize(i.worldTangent * dn.x
                            + i.worldBitangent * dn.y + wn * dn.z);
                    }
                }

                if (useDetail)
                    n = normalize(n + (detailWorld - wn)
                                  * _DetailAmount * detailFade * 0.5);
                if (abs(procH) > 0.00001)
                    n = perturbNormal(n, wp, procH);

                albedo *= _Tint.rgb;

                // Large colour variation (gated).
                if (_ColourVariation > 0.001)
                {
                    half v = (fbm2(wp.xy * _VariationScale + _Seed)
                            + fbm2(wp.zy * _VariationScale + _Seed)) * 0.5;
                    half3 warm = half3(1.10, 1.0, 0.86);
                    half3 cool = half3(0.90, 0.97, 1.06);
                    albedo = lerp(albedo,
                                  albedo * lerp(cool, warm, v),
                                  _ColourVariation);
                }

                // Macro breakup (part of Anti-repeat): two world-
                // anchored scales of brightness/roughness drift
                // that never tile, breaking up large facades.
                if (_AntiRepeat > 0.001)
                {
                    half macro = (fbm2(wp.xz * 0.045 + _Seed * 2.3)
                                + fbm2(wp.xy * 0.045 + _Seed)) * 0.5;
                    half macro2 = fbm2(wp.zy * 0.21 + _Seed * 0.7);
                    albedo *= 1.0 + ((macro - 0.5) * 0.16
                        + (macro2 - 0.5) * 0.07) * _AntiRepeat;
                    rough = saturate(rough
                        + (macro2 - 0.5) * 0.08 * _AntiRepeat);
                }

                // Moss: strongest on up-facing and in crevices (low AO),
                // still present low on walls, never on undersides.
                if (_MossAmount > 0.001)
                {
                    half up = saturate(0.30 + 0.70 * wn.y);
                    half m = saturate(mossMask * up
                             * (0.55 + 0.65 * (1.0 - ao)));
                    half detail = 0.65 + 0.7 * vnoise(
                        (wp.xz + wp.xy) * 26.0 + _Seed);
                    albedo = lerp(albedo, _MossColor.rgb * detail, m);
                    rough = lerp(rough, 1.0, m);
                }

                // Wet concrete: darkens everywhere, pools (smooths) most
                // on up-facing low spots (height mask in ORM blue).
                half wet = 0.0;
                if (_Wetness > 0.001)
                {
                    half up = saturate(wn.y);
                    half low = 1.0 - orm.b;
                    wet = _Wetness * saturate(0.55 + 0.45 * up);
                    albedo *= 1.0 - wet * _WetDarken;
                    half pool = _Wetness * up * smoothstep(0.45, 0.85, low);
                    rough = lerp(rough, 0.16, saturate(wet * 0.75 + pool));
                }

                ao = saturate(lerp(1.0, ao, _AoStrength));
                albedo *= ao;

                // Far fade: melt tiling into one concrete colour.
                half farMix = smoothstep(_FarFadeDistance * 0.45,
                                         _FarFadeDistance, camDist);
                if (farMix > 0.0)
                {
                    albedo = lerp(albedo, _FarColor.rgb, farMix * 0.85);
                    rough = lerp(rough, 0.95, farMix);
                    n = normalize(lerp(n, wn, farMix));
                }

                // Lighting: one directional (shadow-receiving) + SH ambient
                // + reflection probe.
                half3 L = normalize(_WorldSpaceLightPos0.xyz);
                half3 V = normalize(_WorldSpaceCameraPos - wp);
                half ndl = saturate(dot(n, L));
                // Exact-zero guards: strength 0 contributes exactly 0.
                half shadow = 0.0;
                if (_SunIntensity != 0.0)
                    shadow = UNITY_SHADOW_ATTENUATION(i, wp);
                half3 sun = _LightColor0.rgb * _SunIntensity * shadow;
                half3 ambient = half3(0, 0, 0);
                if (_AmbientStrength != 0.0)
                    ambient = ShadeSH9(half4(n, 1)) * _AmbientStrength;
                half3 col = albedo * (ambient + sun * ndl);

                if (_Specular != 0.0 && _SunIntensity != 0.0)
                {
                    half3 H = normalize(L + V);
                    half specPow = exp2((1.0 - rough) * 10.0 + 1.0);
                    half spec = pow(saturate(dot(n, H)), specPow)
                              * (1.0 - rough);
                    col += sun * spec * _Specular * (0.3 + wet);
                }

                if (_ReflectionStrength != 0.0)
                {
                    half3 R = reflect(-V, n);
                    half mip = rough * 6.0;
                    half4 probe = UNITY_SAMPLE_TEXCUBE_LOD(
                        unity_SpecCube0, R, mip);
                    half3 probeCol = DecodeHDR(probe, unity_SpecCube0_HDR);
                    half fresBase = 1.0 - saturate(dot(n, V));
                    half fres = fresBase * fresBase;
                    fres *= fres * fresBase; // pow(fresBase, 5)
                    col += probeCol * _ReflectionStrength * (1.0 - rough)
                         * (0.04 + 0.96 * fres) * ao;
                }

                fixed4 outCol = fixed4(col, 1);
                UNITY_APPLY_FOG(i.fogCoord, outCol);
                return outCol;
            }
            ENDCG
        }
    }
    FallBack "Diffuse"
}
