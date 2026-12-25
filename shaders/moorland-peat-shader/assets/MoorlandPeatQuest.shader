// ============================================================================
// Quest/MoorlandPeat - grassy peat moorland smart material
// VRChat standalone Quest, Unity 2022.3.22f1 Built-in RP (BIRP), SDK 3.10.6.
// NOT URP/HDRP drop-in.
//
// WHAT IT IS
// One drag-and-drop material: a tileable 2K texture set (albedo / normal /
// ORM) projected TRIPLANAR from world space onto environment geometry, so
// the mesh needs no usable UVs and no tangents - only normals. Tufty moor
// grass (olive / straw / russet) over dark wet peat, sphagnum moss patches,
// heather bloom tint, wetness darkening + sheen in the peat hollows,
// puddle glints, slope peat on steep faces, and a far-distance fade that
// melts the tiling into one moor colour at the horizon.
//
// TEXTURES (assign all three, same import settings - see page section 03)
//   MoorlandPeat_Albedo_2K.jpg  sRGB ON
//   MoorlandPeat_Normal_2K.jpg  sRGB OFF, Texture Type = Normal map
//   MoorlandPeat_ORM_2K.jpg     sRGB OFF, packed: R = ambient occlusion,
//                               G = roughness, B = grass-tuft mask
//                               (metallic is 0 everywhere - peat is not metal,
//                               so the blue channel carries the tuft mask the
//                               _GrassAmount / wetness logic needs)
//   All three: Wrap Mode = Repeat, Filter Mode = Trilinear,
//   Generate Mip Maps ON. One tile covers _TileSize metres (default 20 m,
//   range 15-60 m; larger = bigger, calmer hummock clumps and a less
//   obvious repeat). At those scales the base texture alone would look
//   blurry close up, so _DetailAmount adds a close-up detail layer (see
//   below). Enable anisotropic filtering (Quality settings / texture
//   Aniso Level 4-8) - ground at grazing angles needs it.
//   Quest memory: uncompressed the set is about 64 MiB with mips (editor
//   figure). On Quest Unity compresses to ASTC: roughly 4-7.5 MB for all
//   three depending on ASTC block size (8x8 to 6x6), mips included. If a
//   world is tight, set Max Size 1024 on all three (about a quarter of
//   that, roughly 1-1.9 MB) - the material still works, close-up detail
//   softens.
//
// AI IMPLEMENTATION NOTES (for an AI assistant working in the Unity project)
// ----------------------------------------------------------------------------
// - Geometry: STATIC environment only (terrain, banks, peat hags, paths).
//   Triplanar is world-anchored; on a moving object the pattern swims.
//   _Triplanar OFF = UV mode (cheaper, pattern sticks to surface, needs
//   clean UVs + tangents); set _UvScale so UV units read as metres.
// - Cost: 3 texture taps per triplanar axis that carries weight > 0.01,
//   plus 2 blurred taps per axis while _TuftMerge > 0 (default 0.45),
//   plus 1 detail tap per weighted axis within 18 m (_DetailAmount
//   default 0.65), plus 1 reflection-probe cubemap tap. At defaults
//   flat ground near the camera pays 7 taps (6 beyond the detail fade);
//   a diagonal face blending 2 axes pays up to 13 near / 11 far, and a
//   3-axis corner up to 19 near / 16 far. UV mode pays 7 near / 6 far.
//   Colour-variation + heather noise (both on by default) add two
//   2-octave value-noise evaluations (16 hashes) of ALU per pixel.
//   _TriplanarSharpness up = fewer blended axes = cheaper.
//   Heather / colour-variation noise runs ONLY when its amount > 0.001.
//   Half precision throughout the fragment maths. No GrabPass, no depth
//   texture, no tessellation. Stereo instancing macros included.
// - Light: one directional light (ForwardBase) + SH ambient + reflection
//   probe (unity_SpecCube0). Place/bake a probe over the moor for wet sheen;
//   without one it falls back to the scene default reflection.
// - _GrassAmount scales the tuft mask: below 1 the tufts thin back toward
//   _PeatColor (bare peat / burnt moor), above 1 they close over.
// - _TuftMerge (0-1, default 0.45) blends the tufts into each other and
//   into the peat: a mip-biased (blurred) sample of albedo + ORM is mixed
//   in only around tuft edges and the gaps between tufts, the tuft mask
//   expands into those gaps (so wetness/heather/grass-amount treat the
//   bridges as grass, not bare peat), and tuft-rim normals soften. Tuft
//   centres keep their sharp detail. 0 = original separate tufts with
//   dark peat channels; 1 = fully merged, continuous moor. Tileability
//   is preserved (Repeat wrap on the blurred sample too). Cost: gated -
//   at 0 it is skipped entirely; above 0 it adds 2 texture taps (blurred
//   albedo + blurred ORM) per triplanar axis carrying weight.
// - Grassy strand noise is baked into the texture set: directional,
//   elongated strand detail in the normal map (strongest on the raised
//   clumps, lighter in the peat), matching strand brightness/hue detail
//   in the albedo on raised areas, and strand roughness variation in
//   ORM green. It was generated periodically, so the set stays tileable
//   with no seam. _ClumpHeight exaggerates those strand normals further.
// - _DetailAmount (0-1, default 0.65) is the anti-blur layer: the
//   grassy strand normal is re-sampled at a fixed 2 m repeat (whatever
//   _TileSize is) and blended into the normal plus a little albedo
//   breakup, strongest on the tufts, fading out between 6 m and 18 m
//   from the camera so it never shimmers or repeats at distance. That
//   keeps close-ups crisp even at a 60 m tile. Gated: free at 0; above
//   0 it adds 1 texture tap per triplanar axis carrying weight, and
//   only on pixels within the fade range.
// - _ClumpHeight (0-1, default 0.5) makes the green clumps look pulled
//   up out of the ground: clump slopes in the normal are exaggerated in
//   proportion to the tuft mask, occlusion contrast deepens in the gaps
//   between clumps, clump tops lift slightly brighter and a touch
//   smoother. It is a shading height effect, not geometry displacement,
//   so silhouettes do not move. Gated: free at 0, and it adds no texture
//   taps at any value - a few ALU ops only.
// - _Wetness darkens and smooths the peat between tufts first, grass last.
//   _PuddleAmount adds near-mirror glints in the lowest, darkest hollows
//   (driven by the AO channel) - keep it low unless the moor is flooded.
// - _FarFadeDistance melts detail into _FarColor with distance so the
//   repeat never reads as tiling across a big terrain. Set _FarColor to the
//   average moor colour of your preset.
// - Performance pass (2026-12-17): output-identical reuse/early-outs
//   only - slope blend and tuft-bridge mask computed once instead of
//   twice, far-fade block skipped while its mix is exactly 0, normal-
//   strength blend skipped at strength >= 1 (already-normalised normal),
//   specular/probe blocks skipped at exactly 0 strength, fresnel pow(x,5)
//   written as multiplies. No property, range, default or precision
//   changed; existing half precision preserved, none added. No frame-time
//   gain is claimed: baseline headset test still pending (see page).
// Verification status: NOT compiled in Unity 2022.3, NOT frame-time tested
// on Quest 3 at time of writing. Check the Console on import.
// ============================================================================
Shader "Quest/MoorlandPeat"
{
    Properties
    {
        [Header(Texture set 2K tileable)]
        _AlbedoTex ("Albedo (sRGB)", 2D) = "white" {}
        _NormalTex ("Normal (linear, Normal map type)", 2D) = "bump" {}
        _ORMTex ("ORM packed R=AO G=Rough B=Tuft (linear)", 2D) = "gray" {}
        _TileSize ("Tile size (metres per repeat)", Range(15, 60)) = 20
        [Header(Projection)]
        [Toggle] _Triplanar ("Triplanar (static env, no UVs)", Float) = 1
        _TriplanarSharpness ("Triplanar blend sharpness", Range(1, 16)) = 6
        _UvScale ("UV scale (UV mode only, metres)", Range(0.1, 200)) = 40
        [Header(Grass peat moss)]
        _GrassAmount ("Grass tuft amount", Range(0, 1.6)) = 1
        _TuftMerge ("Tuft merge (blend tufts together)", Range(0, 1)) = 0.45
        _ClumpHeight ("Clump height (raised tufts)", Range(0, 1)) = 0.5
        _DetailAmount ("Close-up detail (anti-blur)", Range(0, 1)) = 0.65
        _GrassTint ("Grass tint", Color) = (1, 1, 1, 1)
        _PeatColor ("Bare peat colour", Color) = (0.16, 0.10, 0.06, 1)
        _SlopePeat ("Peat on steep slopes", Range(0, 1)) = 0.7
        _OverallTint ("Overall tint", Color) = (1, 1, 1, 1)
        [Header(Heather bloom)]
        _HeatherAmount ("Heather bloom amount", Range(0, 1)) = 0.25
        _HeatherColor ("Heather colour", Color) = (0.49, 0.29, 0.48, 1)
        _HeatherScale ("Heather patch scale (per metre)", Range(0.02, 2)) = 0.16
        [Header(Colour variation)]
        _ColourVariation ("Large colour variation", Range(0, 1)) = 0.45
        _VariationScale ("Variation patch scale (per metre)", Range(0.01, 1)) = 0.07
        _Seed ("Pattern seed", Range(0, 50)) = 7
        [Header(Wetness)]
        _Wetness ("Wetness", Range(0, 1)) = 0.45
        _WetDarken ("Wet darkening", Range(0, 1)) = 0.55
        _PuddleAmount ("Puddle glints in hollows", Range(0, 1)) = 0.25
        [Header(PBR response)]
        _NormalStrength ("Normal strength", Range(0, 2.5)) = 1
        _RoughnessScale ("Roughness scale", Range(0.2, 1.6)) = 1
        _ReflectionStrength ("Reflection probe strength", Range(0, 2)) = 0.7
        _Specular ("Sun specular", Range(0, 2)) = 0.6
        _SunIntensity ("Sun intensity", Range(0, 2)) = 1
        _AmbientStrength ("Ambient (SH) strength", Range(0, 2)) = 1
        [Header(Distance fade)]
        _FarFadeDistance ("Far fade distance (metres)", Range(10, 400)) = 90
        _FarColor ("Far moor colour", Color) = (0.36, 0.36, 0.22, 1)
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
            half _TileSize, _Triplanar, _TriplanarSharpness, _UvScale;
            half _GrassAmount, _TuftMerge, _ClumpHeight, _DetailAmount, _SlopePeat, _HeatherAmount, _HeatherScale;
            half _ColourVariation, _VariationScale, _Seed;
            half _Wetness, _WetDarken, _PuddleAmount;
            half _NormalStrength, _RoughnessScale, _ReflectionStrength;
            half _Specular, _SunIntensity, _AmbientStrength, _FarFadeDistance;
            fixed4 _GrassTint, _PeatColor, _OverallTint, _HeatherColor, _FarColor;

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
                return vnoise(p) * 0.65 + vnoise(p * 2.13 + 17.0) * 0.35;
            }

            // One axis of the texture set. Returns albedo, orm, tangent normal.
            void sampleAxis(float2 uv, out half3 alb, out half3 orm, out half3 nrm)
            {
                alb = tex2D(_AlbedoTex, uv).rgb;
                orm = tex2D(_ORMTex, uv).rgb;
                nrm = UnpackNormal(tex2D(_NormalTex, uv));
            }

            // Blurred albedo + ORM for tuft merging: mip bias widens the
            // footprint so neighbouring tuft colour bleeds across the peat
            // gaps. Repeat wrap keeps it tileable. Only called when
            // _TuftMerge > 0.001 (gated cost).
            void sampleAxisBlurred(float2 uv, half bias, out half3 albB, out half3 ormB)
            {
                albB = tex2Dbias(_AlbedoTex, float4(uv, 0, bias)).rgb;
                ormB = tex2Dbias(_ORMTex, float4(uv, 0, bias)).rgb;
            }

            fixed4 frag(v2f i) : SV_Target
            {
                UNITY_SETUP_INSTANCE_ID(i);
                UNITY_SETUP_STEREO_EYE_INDEX_POST_VERTEX(i);
                float3 wp = i.worldPos;
                half3 wn = normalize(i.worldNormal);
                half3 albedo; half3 orm; half3 n;
                half3 albB = 0; half3 ormB = 0;
                half mergeBias = 3.0 + 3.5 * _TuftMerge;
                float camDist = distance(wp, _WorldSpaceCameraPos);
                half detailFade = 1.0 - smoothstep(6.0, 18.0, camDist);
                bool useDetail = _DetailAmount > 0.001 && detailFade > 0.001;
                half3 detailWorld = wn;
                half2 detailXY = 0;

                if (_Triplanar > 0.5)
                {
                    half3 w = pow(abs(wn), _TriplanarSharpness);
                    w /= (w.x + w.y + w.z);
                    float2 uvX = wp.zy / _TileSize;
                    float2 uvY = wp.xz / _TileSize;
                    float2 uvZ = wp.xy / _TileSize;
                    albedo = 0; orm = 0;
                    half3 nx = half3(0, 0, 1), ny = half3(0, 0, 1), nz = half3(0, 0, 1);
                    half3 a, o, ab, ob; half3 tn;
                    half3 dnx = half3(0, 0, 1), dny = half3(0, 0, 1), dnz = half3(0, 0, 1);
                    if (w.x > 0.01) { sampleAxis(uvX, a, o, tn); albedo += a * w.x; orm += o * w.x; nx = tn;
                        if (_TuftMerge > 0.001) { sampleAxisBlurred(uvX, mergeBias, ab, ob); albB += ab * w.x; ormB += ob * w.x; }
                        if (useDetail) { dnx = UnpackNormal(tex2D(_NormalTex, wp.zy / 2.0)); detailXY += dnx.xy * w.x; } }
                    if (w.y > 0.01) { sampleAxis(uvY, a, o, tn); albedo += a * w.y; orm += o * w.y; ny = tn;
                        if (_TuftMerge > 0.001) { sampleAxisBlurred(uvY, mergeBias, ab, ob); albB += ab * w.y; ormB += ob * w.y; }
                        if (useDetail) { dny = UnpackNormal(tex2D(_NormalTex, wp.xz / 2.0)); detailXY += dny.xy * w.y; } }
                    if (w.z > 0.01) { sampleAxis(uvZ, a, o, tn); albedo += a * w.z; orm += o * w.z; nz = tn;
                        if (_TuftMerge > 0.001) { sampleAxisBlurred(uvZ, mergeBias, ab, ob); albB += ab * w.z; ormB += ob * w.z; }
                        if (useDetail) { dnz = UnpackNormal(tex2D(_NormalTex, wp.xy / 2.0)); detailXY += dnz.xy * w.z; } }
                    // Whiteout-style triplanar normal blend.
                    half3 nX = half3(nx.xy + wn.zy, abs(nx.z) * wn.x);
                    half3 nY = half3(ny.xy + wn.xz, abs(ny.z) * wn.y);
                    half3 nZ = half3(nz.xy + wn.xy, abs(nz.z) * wn.z);
                    n = normalize(nX.zyx * w.x + nY.xzy * w.y + nZ.xyz * w.z);
                    if (useDetail)
                    {
                        half3 dnX = half3(dnx.xy + wn.zy, abs(dnx.z) * wn.x);
                        half3 dnY = half3(dny.xy + wn.xz, abs(dny.z) * wn.y);
                        half3 dnZ = half3(dnz.xy + wn.xy, abs(dnz.z) * wn.z);
                        detailWorld = normalize(dnX.zyx * w.x + dnY.xzy * w.y + dnZ.xyz * w.z);
                    }
                }
                else
                {
                    float2 uv = i.uv * (_UvScale / _TileSize);
                    half3 tn;
                    sampleAxis(uv, albedo, orm, tn);
                    if (_TuftMerge > 0.001) sampleAxisBlurred(uv, mergeBias, albB, ormB);
                    if (useDetail)
                    {
                        half3 dn = UnpackNormal(tex2D(_NormalTex, i.uv * (_UvScale / 2.0)));
                        detailXY = dn.xy;
                        detailWorld = normalize(i.worldTangent * dn.x
                                              + i.worldBitangent * dn.y + wn * dn.z);
                    }
                    tn.xy *= _NormalStrength;
                    n = normalize(i.worldTangent * tn.x + i.worldBitangent * tn.y + wn * tn.z);
                }
                // At strength >= 1 this lerp returns the already-normalised
                // n unchanged, so skip it (exact; default strength is 1).
                if (_Triplanar > 0.5 && _NormalStrength < 1.0)
                    n = normalize(lerp(wn, n, saturate(_NormalStrength)));

                // Tuft merge: blend blurred tuft colour across the peat
                // gaps and soften mask edges, so tufts merge into each
                // other and into the peat instead of sitting as separate
                // blobs. Only edge/gap zones change; tuft centres stay
                // sharp. Gated: free at _TuftMerge = 0.
                if (_TuftMerge > 0.001)
                {
                    half tuftSharp = orm.b;
                    half tuftBlur = ormB.b;
                    half mergeEdge = saturate(abs(tuftBlur - tuftSharp) * 3.0);
                    half mw = min(1.0, _TuftMerge * 1.5) * mergeEdge;
                    albedo = lerp(albedo, albB, mw);
                    orm = lerp(orm, ormB, mw * 0.85);
                    // Bridge lift: gaps between tufts take on the blurred
                    // grass colour instead of staying dark peat.
                    half bridgeMask = smoothstep(0.15, 0.6, tuftBlur);
                    half bridge = bridgeMask
                                * (1.0 - tuftSharp) * _TuftMerge * 0.55;
                    albedo = lerp(albedo, saturate(albB * 1.15), bridge);
                    // Expand the tuft mask into the bridges so grass
                    // amount, wetness and heather treat them as grass.
                    orm.b = lerp(orm.b, bridgeMask, _TuftMerge * 0.8);
                    // Soften tuft-rim normals where the merge happens.
                    n = normalize(lerp(n, wn, mergeEdge * _TuftMerge * 0.45));
                }

                // Clump height: green patches pulled up out of the
                // ground. Exaggerate clump slopes, deepen occlusion in
                // the gaps, lift and slightly smooth the clump tops.
                // Shading only - no displacement, no extra taps. Gated.
                if (_ClumpHeight > 0.001)
                {
                    half tuftH = orm.b;
                    half clumpTop = smoothstep(0.55, 1.0, tuftH);
                    n = normalize(wn + (n - wn)
                                  * (1.0 + _ClumpHeight * 1.3 * tuftH));
                    orm.r = pow(orm.r, 1.0 + _ClumpHeight * 0.9);
                    albedo *= 1.0 + _ClumpHeight
                              * (clumpTop * 0.16 - (1.0 - tuftH) * 0.18);
                    orm.g = lerp(orm.g, orm.g * 0.85,
                                 _ClumpHeight * clumpTop);
                }

                // Close-up detail layer: strand detail at a fixed 2 m
                // repeat, distance-faded, so large tile sizes stay crisp
                // close up instead of blurry. Gated (see useDetail).
                if (useDetail)
                {
                    half dw = _DetailAmount * detailFade
                            * (0.4 + 0.6 * orm.b);
                    n = normalize(n + (detailWorld - wn) * dw * 0.75);
                    albedo *= 1.0 + detailXY.x * 0.10 * dw;
                }

                half ao = orm.r;
                half rough = saturate(orm.g * _RoughnessScale);
                half tuft = orm.b;

                // Grass amount: thin tufts back to bare peat, or close over.
                half grassMask = saturate(tuft * _GrassAmount);
                albedo = lerp(_PeatColor.rgb, albedo * _GrassTint.rgb,
                              saturate(grassMask / max(tuft, 0.001)) * step(0.001, tuft)
                              + step(tuft, 0.001));
                // Steep faces shed grass and show peat (peat hags, banks).
                half slope = 1.0 - saturate(wn.y);
                half slopeMix = smoothstep(0.25, 0.75, slope) * _SlopePeat;
                albedo = lerp(albedo, _PeatColor.rgb * 1.15, slopeMix);
                rough = lerp(rough, 0.62, slopeMix);

                // Large colour variation patches (gated: free when off).
                if (_ColourVariation > 0.001)
                {
                    half v = fbm2(wp.xz * _VariationScale + _Seed);
                    half3 warm = half3(1.12, 1.0, 0.82);
                    half3 cool = half3(0.86, 0.98, 0.88);
                    albedo = lerp(albedo, albedo * lerp(cool, warm, v), _ColourVariation);
                }
                // Heather bloom patches on the tufts (gated: free when off).
                if (_HeatherAmount > 0.001)
                {
                    half h = fbm2(wp.xz * _HeatherScale + _Seed * 1.7);
                    half hm = smoothstep(0.58, 0.78, h) * tuft * _HeatherAmount;
                    albedo = lerp(albedo, _HeatherColor.rgb, hm * 0.8);
                }

                // Wetness: peat between tufts darkens and smooths first.
                if (_Wetness > 0.001)
                {
                    half wet = _Wetness * (1.0 - tuft * 0.65);
                    albedo *= 1.0 - wet * _WetDarken;
                    rough = lerp(rough, 0.32, wet * 0.8);
                }
                // Puddle glints in the lowest hollows (AO-driven, gated).
                half puddle = 0;
                if (_PuddleAmount > 0.001 && _Wetness > 0.001)
                {
                    puddle = smoothstep(0.42, 0.18, ao) * _PuddleAmount * _Wetness;
                    albedo *= 1.0 - puddle * 0.5;
                    rough = lerp(rough, 0.07, puddle);
                }

                albedo *= _OverallTint.rgb * ao;

                // Far fade: melt tiling into one moor colour.
                half farMix = smoothstep(_FarFadeDistance * 0.45, _FarFadeDistance, camDist);
                if (farMix > 0.0) // exact-zero early-out inside the fade start
                {
                    albedo = lerp(albedo, _FarColor.rgb, farMix * 0.85);
                    rough = lerp(rough, 0.95, farMix);
                    n = normalize(lerp(n, wn, farMix));
                }

                // Lighting: one directional + SH ambient + reflection probe.
                half3 L = normalize(_WorldSpaceLightPos0.xyz);
                half3 V = normalize(_WorldSpaceCameraPos - wp);
                half ndl = saturate(dot(n, L));
                half3 sun = _LightColor0.rgb * _SunIntensity;
                half3 ambient = ShadeSH9(half4(n, 1)) * _AmbientStrength;
                half3 col = albedo * (ambient + sun * ndl);

                if (_Specular > 0.0) // exact-zero gate; default 0.6 runs it
                {
                    half3 H = normalize(L + V);
                    half specPow = exp2((1.0 - rough) * 10.0 + 1.0);
                    half spec = pow(saturate(dot(n, H)), specPow) * (1.0 - rough);
                    col += sun * spec * _Specular * (0.25 + puddle);
                }

                if (_ReflectionStrength > 0.0) // exact-zero gate; default 0.7
                {
                    half3 R = reflect(-V, n);
                    half mip = rough * 6.0;
                    half4 probe = UNITY_SAMPLE_TEXCUBE_LOD(unity_SpecCube0, R, mip);
                    half3 probeCol = DecodeHDR(probe, unity_SpecCube0_HDR);
                    half fresBase = 1.0 - saturate(dot(n, V));
                    half fresSq = fresBase * fresBase;
                    half fres = fresSq * fresSq * fresBase; // = pow(fresBase, 5)
                    col += probeCol * _ReflectionStrength * (1.0 - rough) * (0.04 + 0.96 * fres) * ao;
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
