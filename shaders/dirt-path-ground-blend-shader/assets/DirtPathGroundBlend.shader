// Dirt Path & Ground Blend — Quest Shaders library #39
// VRChat standalone Quest · Unity 2022.3.22f1 · Built-in Render Pipeline · VRChat Worlds SDK 3.10.6
//
// ONE small opaque shader, two material modes (set per material with _Mode):
//   Ground (0) — a sculpted ground patch with no reliable UVs. Both materials are
//                sampled top-down planar from world XZ (NOT triplanar). The blend
//                mask comes from _MaskMode: a baked coverage texture (default) or
//                vertex colour R (budget fallback).
//   Ribbon (1) — a generated path ribbon mesh. The dirt set is sampled from the
//                ribbon's generated UVs (U across 0..1, V along length / tile
//                length); the ground set is sampled planar for the edge blend.
//                Ruts, worn centre, grassy centre ridge and feathered edges are
//                all functions of U — there is no mask to paint.
//
// The blend is a HEIGHT blend (InnoGames masked-depth form), never a linear
// cross-fade and never transparent alpha: each material's height rides in its
// albedo alpha, so height costs no extra texture sample.
//
//   strengthGround = (1 - mask) * _GroundPriority * heightGround
//   strengthDirt   = mask       * _DirtPriority   * heightDirt
//   threshold      = max(strengthGround, strengthDirt) - _HeightBlendDepth
//   weightX        = max(strengthX - threshold, 0), then normalised.
//
// Mud is a STATE of the dirt material, not a third material: where the blended
// height is low and the dirt weight is high, albedo darkens (_DampDarken) and
// smoothness rises (_DampSmoothnessBoost) — wet collects in the lows.
//
// Cost (fragment texture samples): Ribbon pixel 5 (dirt set 2 + ground set 2 +
// shared macro 1). Ground pixel 6 (same + coverage 1). No POM, no triplanar,
// no stochastic tiling. All features are gated by uniform values — there are
// no shader keywords and no variant explosion. At its off value a feature
// costs a uniform branch and ~zero ALU.
//
// Settings: Opaque, Queue Geometry+1, ZWrite On, no Blend, polygon Offset
// -1,-1 so a ribbon wins depth against the ground it lies on. Keep mipmaps ON
// for every tiling texture; Android override ASTC, Max Size 1024.

Shader "QuestShaders/Dirt Path & Ground Blend"
{
    Properties
    {
        [Enum(Ground,0,Ribbon,1)] _Mode ("Mode", Float) = 0

        [Header(Ground material - surrounding ground)]
        _GroundAlbedoHeight ("Ground Albedo (RGB) + Height (A)", 2D) = "white" {}
        _GroundNormal ("Ground Normal", 2D) = "bump" {}
        _GroundScale ("Ground Scale (tiles per metre, planar XZ)", Float) = 0.3333
        _GroundTint ("Ground Tint", Color) = (1,1,1,1)
        _GroundSmoothness ("Ground Smoothness", Range(0,1)) = 0.05
        _GroundPriority ("Ground Priority", Range(0.01,2)) = 1

        [Header(Dirt material - the path / worn material)]
        _DirtAlbedoHeight ("Dirt Albedo (RGB) + Height (A)", 2D) = "white" {}
        _DirtNormal ("Dirt Normal", 2D) = "bump" {}
        _DirtScale ("Dirt Scale (Ground: tiles per metre. Ribbon: unused, UVs carry scale)", Float) = 0.3333
        _DirtTint ("Dirt Tint", Color) = (1,1,1,1)
        _DirtSmoothness ("Dirt Smoothness", Range(0,1)) = 0.1
        _DirtPriority ("Dirt Priority", Range(0.01,2)) = 1

        [Header(Mask - Ground mode)]
        [Enum(Vertex Colour R,0,Coverage Texture,1,Ribbon U,2)] _MaskMode ("Mask Source", Float) = 1
        _CoverageTex ("Coverage Texture (R = path mask, sRGB off)", 2D) = "black" {}
        _PatchOrigin ("Patch Origin (world XZ stored in XY)", Vector) = (0,0,0,0)
        _PatchSize ("Patch Size (metres, square)", Float) = 50

        [Header(Blend)]
        _HeightBlendDepth ("Height Blend Depth", Range(0.01,1)) = 0.2
        _NoiseBreakup ("Noise Breakup", Range(0,1)) = 0.25
        _MacroTex ("Macro Variation (one shared texture, sRGB off)", 2D) = "white" {}
        _MacroScale ("Macro Scale (tiles per metre, ~0.05 = 20 m tile)", Float) = 0.05

        [Header(Ribbon mode only)]
        _FeatherWidth ("Feather Width (metres from each edge)", Float) = 0.6
        _PathWidth ("Path Width (metres, must match the ribbon)", Float) = 3
        _RutPositionA ("Rut Position A (U)", Range(0.05,0.5)) = 0.28
        _RutPositionB ("Rut Position B (U)", Range(0.5,0.95)) = 0.72
        _RutDepth ("Rut Depth", Range(0,1)) = 0.5
        _CentreRidgeGrass ("Centre Ridge Grass (cart tracks)", Range(0,1)) = 0.6
        _WornCentreLighten ("Worn Centre Lighten", Range(0,0.5)) = 0.15

        [Header(Damp - mud as a state in both modes)]
        _DampDarken ("Damp Darken (1 = off)", Range(0.3,1)) = 0.7
        _DampSmoothnessBoost ("Damp Smoothness Boost", Range(0,1)) = 0.35
    }

    SubShader
    {
        Tags { "RenderType" = "Opaque" "Queue" = "Geometry+1" }
        LOD 200
        // Polygon offset: the ribbon sits 1-3 cm above the ground (mesh lift)
        // AND wins the depth test in the overlap band. Never transparency.
        Offset -1, -1

        CGPROGRAM
        #pragma surface surf Standard noforwardadd
        #pragma target 3.0

        sampler2D _GroundAlbedoHeight;
        sampler2D _GroundNormal;
        sampler2D _DirtAlbedoHeight;
        sampler2D _DirtNormal;
        sampler2D _CoverageTex;
        sampler2D _MacroTex;

        float  _Mode;
        float  _GroundScale;
        float4 _GroundTint;
        half   _GroundSmoothness;
        float  _GroundPriority;
        float  _DirtScale;
        float4 _DirtTint;
        half   _DirtSmoothness;
        float  _DirtPriority;
        float  _MaskMode;
        float4 _PatchOrigin;
        float  _PatchSize;
        float  _HeightBlendDepth;
        float  _NoiseBreakup;
        float  _MacroScale;
        float  _FeatherWidth;
        float  _PathWidth;
        float  _RutPositionA;
        float  _RutPositionB;
        float  _RutDepth;
        float  _CentreRidgeGrass;
        float  _WornCentreLighten;
        float  _DampDarken;
        float  _DampSmoothnessBoost;

        struct Input
        {
            float2 uv_DirtAlbedoHeight; // ribbon UVs in Ribbon mode; mesh UVs (unused) in Ground mode
            float3 worldPos;
            float4 vertColor;
        };

        void vert(inout appdata_full v, out Input o)
        {
            UNITY_INITIALIZE_OUTPUT(Input, o);
            o.vertColor = v.color;
        }

        // Masked-depth height blend for two materials (InnoGames form).
        // mask: 0 = all ground, 1 = all dirt (the large-scale tendency).
        // heights: per-pixel height of each material (from albedo alpha).
        // Returns weights in .x = ground, .y = dirt, normalised to sum 1.
        float2 HeightBlendWeights(float mask, float heightGround, float heightDirt)
        {
            float strengthGround = (1.0 - mask) * _GroundPriority * heightGround;
            float strengthDirt   = mask         * _DirtPriority   * heightDirt;
            float threshold = max(strengthGround, strengthDirt) - _HeightBlendDepth;
            float wGround = max(strengthGround - threshold, 0.0);
            float wDirt   = max(strengthDirt   - threshold, 0.0);
            float sum = max(wGround + wDirt, 1e-4);
            return float2(wGround, wDirt) / sum;
        }

        void surf(Input IN, inout SurfaceOutputStandard o)
        {
            float3 wp = IN.worldPos;

            // One shared macro sample: R = large-scale colour variation,
            // G = mid-scale noise used to break up the mask.
            float4 macro = tex2D(_MacroTex, wp.xz * _MacroScale);
            float breakupNoise = tex2D(_MacroTex, wp.xz * _MacroScale * 6.0).g;

            float mask;              // 0 ground -> 1 dirt, before height blend
            float2 dirtUV;
            float rut = 0.0;         // ribbon only: 0..1 rut depth factor

            if (_Mode > 0.5)
            {
                // ---- Ribbon mode -------------------------------------------------
                // Dirt follows the ribbon's generated UVs: U across, V along.
                dirtUV = IN.uv_DirtAlbedoHeight;
                float u = dirtUV.x;

                // Feather: mask falls 1 -> 0 over _FeatherWidth metres from each edge.
                float edgeDist = (0.5 - abs(u - 0.5)) * _PathWidth;
                mask = saturate(edgeDist / max(_FeatherWidth, 0.01));

                // Twin ruts: two gaussian dips at fixed U positions. Ruts lower
                // the dirt height (applied below), so they also collect damp.
                float gA = exp(-pow((u - _RutPositionA) / 0.055, 2.0));
                float gB = exp(-pow((u - _RutPositionB) / 0.055, 2.0));
                rut = saturate(gA + gB) * _RutDepth;

                // Grassy centre ridge (cart tracks): near U = 0.5 the mask bends
                // back toward the ground material, shaped by noise so it reads
                // grown, not painted. Footpaths: set _CentreRidgeGrass to 0.
                float ridgeBand = 1.0 - saturate(abs(u - 0.5) / 0.14);
                float ridge = ridgeBand * _CentreRidgeGrass * (0.35 + 0.65 * breakupNoise);
                mask = saturate(mask - ridge * mask);
            }
            else
            {
                // ---- Ground mode -------------------------------------------------
                // Dirt is planar from world XZ, same as the ground set.
                dirtUV = wp.xz * _DirtScale;

                if (_MaskMode < 0.5)
                {
                    // Vertex colour R (auto-baked or hand-painted fallback).
                    mask = IN.vertColor.r;
                }
                else
                {
                    // Baked coverage texture, addressed by patch bounds in world XZ.
                    float2 covUV = (wp.xz - _PatchOrigin.xy) / max(_PatchSize, 0.01);
                    mask = tex2D(_CoverageTex, covUV).r;
                }
            }

            // Noise perturbs the mask — it breaks the edge up, it never defines
            // the path on its own. Uniform-gated: at 0 the perturbation is skipped.
            if (_NoiseBreakup > 0.001)
            {
                mask = saturate(mask + (breakupNoise - 0.5) * _NoiseBreakup);
            }

            // ---- Sample both material sets --------------------------------------
            float4 groundAH = tex2D(_GroundAlbedoHeight, wp.xz * _GroundScale);
            float4 dirtAH;
            if (_Mode > 0.5)
            {
                dirtAH = tex2D(_DirtAlbedoHeight, dirtUV);
                // Ruts sit low: reduce dirt height inside them (before blending,
                // so ground pebbles can win at rut edges) and darken slightly.
                dirtAH.a = saturate(dirtAH.a - rut * 0.5);
                dirtAH.rgb *= (1.0 - rut * 0.25);
                // Worn centre: traffic polishes and lightens the middle band.
                float centre = 1.0 - saturate(abs(dirtUV.x - 0.5) / 0.28);
                dirtAH.rgb += centre * _WornCentreLighten * (1.0 - rut);
            }
            else
            {
                dirtAH = tex2D(_DirtAlbedoHeight, dirtUV);
            }

            float3 groundN = UnpackNormal(tex2D(_GroundNormal, wp.xz * _GroundScale));
            float3 dirtN   = UnpackNormal(tex2D(_DirtNormal, dirtUV));

            // ---- Height blend ----------------------------------------------------
            float2 w = HeightBlendWeights(mask, groundAH.a, dirtAH.a);

            float3 albedo = groundAH.rgb * _GroundTint.rgb * w.x
                          + dirtAH.rgb   * _DirtTint.rgb   * w.y;
            float  height = groundAH.a * w.x + dirtAH.a * w.y;

            // Macro variation: one shared texture kills far-field tiling.
            albedo *= (0.85 + 0.30 * macro.r);

            // Tangent-space normals under a planar XZ projection are treated as
            // if UV tangents = world X/Z. Valid while the surface faces up; it
            // softens on steep slopes — keep sculpted ground gentle.
            o.Normal = normalize(groundN * w.x + dirtN * w.y);

            // ---- Damp: mud is a state of the dirt, in the lows -------------------
            float damp = w.y * (1.0 - height);
            if (_Mode > 0.5) damp = saturate(damp + rut * w.y * 0.5);
            albedo *= lerp(1.0, _DampDarken, damp);

            o.Albedo = albedo;
            o.Metallic = 0.0;
            o.Smoothness = saturate(_GroundSmoothness * w.x + _DirtSmoothness * w.y
                                     + _DampSmoothnessBoost * damp);
            o.Alpha = 1.0;
        }
        ENDCG
    }
    // Fallback for very old GPUs only; Quest uses the SubShader above.
    FallBack "Legacy Shaders/Diffuse"
}
