// Crystal & Gem — Quest Shader #18
// Unity 2022.3.22f1 / Built-in Render Pipeline / VRChat Worlds SDK 3.10.6 / standalone Quest.
// NOT URP, NOT Unity 6. Two passes (depth pre-pass + colour), no textures, no GrabPass, no depth texture.
// Depth pre-pass writes the front-most surface depth; colour pass runs ZTest Equal, so only that
// front surface shades. Rear shards / inner back faces can never draw over the front of the crystal,
// whatever order the mesh triangles arrive in. Trade-off: a rear shard is not visible THROUGH a
// front one (the parallax interior fakes the depth instead), and other transparent objects that
// must show through the crystal need a render queue below Transparent (2999 or less) so they draw first.
// Facet normals from screen-space derivatives: geometry must be faceted (chunky shards / cut gems).
// On top of that sits a procedural micro-normal (derivative bump mapping of a noise height field):
// frosty/snowy surface roughness with NO normal-map texture, no UVs and no tangent frame, so it
// works on un-UV'd shards. It only perturbs surface lighting; the parallax interior stays
// underneath it. Frost + micro-normal cling to facet edges/rims via a noise-broken edge mask
// (grazing rim + facet-normal discontinuity), weighted toward top/tip and bottom/base
// edges over mid-height side edges, thinner on flat facet centres.
// Interior is faked with three parallax-offset noise layers — no real refraction.
//
// Optimisation passes (look unchanged — see the Performance dropdown on the page):
//  - Every feature block is gated on its uniform(s): frost/micro-normal, banding, parallax
//    interior, opal, dispersion rainbow, environment, sparkle, emission. A control at 0
//    costs no noise/pow/trig work for that feature (uniform branch: same for every pixel
//    in the draw, so it is coherent on Adreno). Hash counts here exclude the 1-hash
//    facet glint: polished diamond is 48 per pixel (49 including the glint) and
//    emerald/frosted 96 (97 including it), after dropping always-on banding noise.
//  - Per-object/per-frame constants moved to the vertex stage: hue-shifted base/deep
//    colours (trig + matrix), per-object frost seed hash, emission pulse sine, and the
//    normalised light direction, packed into three varyings.
//  - Integer-exponent pow() calls replaced with multiply chains (veins^6, core^3,
//    env^24, grain^90, glint^600); the three dispersion fresnel pows share one
//    log2/exp2. Remaining pow(): rim, absorption, fresnel, variable-exponent specular.
//  - Most direction vectors (view, facet normal, perturbed normal, light, reflect,
//    half) and uniforms are half precision; positions, noise coordinates and the
//    derivative-bump intermediates stay float.
//  - No multi_compile_fwdbase: this shader samples no lightmaps and receives no
//    shadows, so those variants were compiled but unused. (The optional Light
//    Volumes keyword still has its own on/off variants.)
// Second pass (17 Dec 2026) — exact-zero early-outs and reuse only, output
// identical at every setting, no precision changes (existing half/float kept
// as-is, none added), no property/range/default changes, no existing toggle
// keyword-converted:
//  - Frost patch noise (16 hashes) skipped when Frost and Frost Edge Cling are
//    both exactly 0 (its only consumers are then multiplied by zero / unused).
//  - Parallax view-direction transform skipped when Parallax Depth is exactly
//    0; interior loop hoists the scaled base position out of the layer loop;
//    vein/cloud accumulation skipped when Inclusions
//    is exactly 0, core accumulation when Emission is exactly 0.
//  - Absorption pow, inclusion body terms and frost veil lerps skipped at
//    their exact zeros; Light Volumes not sampled when Light Volume Strength
//    is exactly 0 (still optional, default off, guarded include, once).
//  - Screen-space derivatives of world position computed once and shared by
//    the facet normal and the micro-normal perturb; grazing term reused for
//    alpha; vertex pulse sine skipped when Pulse is exactly 0; object origin
//    read from the matrix translation column instead of a matrix multiply.
// At the emerald defaults none of the new fragment gates fire (the look is
// the cost: ~97 noise-hash evaluations per covered pixel); they pay off on
// polished / zeroed-feature materials. No frame-time gain is claimed:
// Unity compile and Quest frame time remain unverified, and the baseline
// test of the pre-pass snapshot is still pending.
// Unity compile and Quest frame time: UNVERIFIED at time of writing. Test on device.
Shader "Tezz/CrystalGem"
{
    Properties
    {
        [Header(Colour)]
        _Color ("Base Colour", Color) = (0.07, 0.72, 0.42, 1)
        _DeepColor ("Deep Colour", Color) = (0.016, 0.36, 0.21, 1)
        _ColourShift ("Colour Shift", Range(0, 1)) = 0
        [Header(Body)]
        _Clarity ("Clarity", Range(0, 1)) = 0.8
        _Absorption ("Absorption", Range(0, 2)) = 1.0
        _Opacity ("Opacity", Range(0, 1)) = 0.82
        _Banding ("Banding", Range(0, 1)) = 0
        _OpalAmount ("Opal Play-of-Colour", Range(0, 1)) = 0
        [Header(Surface)]
        _Frost ("Frost", Range(0, 1)) = 0.15
        _FrostScale ("Frost Scale", Range(0.5, 8)) = 3
        _SurfaceNormalStrength ("Surface Normal Strength", Range(0, 2)) = 0.55
        _SurfaceNormalScale ("Surface Normal Scale", Range(1, 16)) = 6
        _FrostEdgeCling ("Frost Edge Cling", Range(0, 1)) = 0.45
        _EnvIntensity ("Environment Intensity", Range(0, 2)) = 1
        _FresnelStrength ("Fresnel Strength", Range(0, 2)) = 1
        _FresnelPower ("Fresnel Power", Range(0.5, 6)) = 2.6
        [Header(Interior)]
        _ParallaxDepth ("Parallax Depth", Range(0, 1)) = 0.45
        _InclusionAmount ("Inclusions", Range(0, 1)) = 0.55
        _InclusionScale ("Inclusion Scale", Range(0.3, 6)) = 2.2
        _Sparkle ("Sparkle", Range(0, 2)) = 0.9
        _Dispersion ("Dispersion", Range(0, 1)) = 0.35
        [Header(Glow)]
        _EmissionStrength ("Emission", Range(0, 2)) = 0.18
        _PulseAmount ("Pulse", Range(0, 1)) = 0
        [Header(VRC Light Volumes optional)]
        [Toggle(_USE_LIGHT_VOLUMES)] _UseLightVolumes ("Use Light Volumes", Float) = 0
        _LightVolumeStrength ("Light Volume Strength", Range(0, 2)) = 1
    }
    SubShader
    {
        Tags { "RenderType" = "Transparent" "Queue" = "Transparent" "IgnoreProjector" = "True" }
        LOD 100
        // Pass 1: depth only. Lays down the front-most surface depth so the
        // colour pass can shade exactly that surface and nothing behind it.
        Pass
        {
            Name "CrystalDepth"
            Tags { "LightMode" = "ForwardBase" }
            ColorMask 0
            ZWrite On
            ZTest LEqual
            Cull Back

            CGPROGRAM
            #pragma vertex vertDepth
            #pragma fragment fragDepth
            #pragma target 3.0
            #include "UnityCG.cginc"

            struct appdataDepth
            {
                float4 vertex : POSITION;
                UNITY_VERTEX_INPUT_INSTANCE_ID
            };

            struct v2fDepth
            {
                float4 pos : SV_POSITION;
                UNITY_VERTEX_OUTPUT_STEREO
            };

            v2fDepth vertDepth(appdataDepth v)
            {
                v2fDepth o;
                UNITY_SETUP_INSTANCE_ID(v);
                UNITY_INITIALIZE_OUTPUT(v2fDepth, o);
                UNITY_INITIALIZE_VERTEX_OUTPUT_STEREO(o);
                o.pos = UnityObjectToClipPos(v.vertex);
                return o;
            }

            fixed4 fragDepth(v2fDepth i) : SV_Target
            {
                UNITY_SETUP_STEREO_EYE_INDEX_POST_VERTEX(i);
                return fixed4(0, 0, 0, 0);
            }
            ENDCG
        }
        // Pass 2: colour, only where depth equals the pre-pass surface.
        Pass
        {
            Name "CrystalGem"
            Tags { "LightMode" = "ForwardBase" }
            Blend SrcAlpha OneMinusSrcAlpha
            ZWrite Off
            ZTest Equal
            Cull Back

            CGPROGRAM
            #pragma vertex vert
            #pragma fragment frag
            // No multi_compile_fwdbase on purpose: no lightmap sampling, no shadow
            // receiving in this shader, so those variants would compile unused.
            #pragma shader_feature_local _USE_LIGHT_VOLUMES
            #pragma target 3.0
            #include "UnityCG.cginc"
            #include "Lighting.cginc"
            #ifdef _USE_LIGHT_VOLUMES
                #include "Packages/red.sim.lightvolumes/Shaders/LightVolumes.cginc"
            #endif

            fixed4 _Color;
            fixed4 _DeepColor;
            half _ColourShift;
            half _Clarity, _Absorption, _Opacity, _Banding, _OpalAmount;
            half _Frost, _FrostScale, _SurfaceNormalStrength, _SurfaceNormalScale, _FrostEdgeCling;
            half _EnvIntensity, _FresnelStrength, _FresnelPower;
            half _ParallaxDepth, _InclusionAmount, _InclusionScale, _Sparkle, _Dispersion;
            half _EmissionStrength, _PulseAmount;
            half _LightVolumeStrength;

            struct appdata
            {
                float4 vertex : POSITION;
                UNITY_VERTEX_INPUT_INSTANCE_ID
            };

            struct v2f
            {
                float4 pos : SV_POSITION;
                float3 worldPos : TEXCOORD0;
                float3 localPos : TEXCOORD1;
                // Packed per-object constants computed in the vertex stage:
                half4 baseColPulse : TEXCOORD2; // rgb = hue-shifted base colour, w = emission pulse
                half4 deepColSeed : TEXCOORD3;  // rgb = hue-shifted deep colour, w = per-object frost seed
                half3 lightDir : TEXCOORD4;     // normalised main light direction
                UNITY_VERTEX_OUTPUT_STEREO
            };

            half hash31(float3 p)
            {
                p = frac(p * 0.3183099 + float3(0.1, 0.17, 0.13));
                p *= 17.0;
                return frac(p.x * p.y * p.z * (p.x + p.y + p.z));
            }

            fixed3 hueShift(fixed3 c, half s)
            {
                if (s < 0.001) return c;
                half a = s * 6.28318;
                half sa, ca;
                sincos(a, sa, ca);
                half3x3 m = half3x3(
                    0.299 + 0.701*ca + 0.168*sa, 0.587 - 0.587*ca + 0.330*sa, 0.114 - 0.114*ca - 0.5*sa,
                    0.299 - 0.299*ca - 0.328*sa, 0.587 + 0.413*ca + 0.035*sa, 0.114 - 0.114*ca + 0.292*sa,
                    0.299 - 0.3*ca + 1.25*sa,     0.587 - 0.588*ca - 1.05*sa,  0.114 + 0.886*ca - 0.203*sa);
                return saturate(mul(m, c));
            }

            v2f vert(appdata v)
            {
                v2f o;
                UNITY_SETUP_INSTANCE_ID(v);
                UNITY_INITIALIZE_OUTPUT(v2f, o);
                UNITY_INITIALIZE_VERTEX_OUTPUT_STEREO(o);
                o.pos = UnityObjectToClipPos(v.vertex);
                o.worldPos = mul(unity_ObjectToWorld, v.vertex).xyz;
                o.localPos = v.vertex.xyz;
                // Constants for the whole draw — vertex stage, not per pixel.
                // Pulse sine skipped at exact zero (result is exactly 1.0).
                o.baseColPulse = half4(hueShift(_Color.rgb, _ColourShift),
                                       _PulseAmount > 0.0
                                           ? 1.0 + _PulseAmount * 0.45 * sin(_Time.y * 1.6)
                                           : 1.0);
                // Seed from the object's world origin so duplicated clusters do not
                // all wear the identical frost pattern.
                // Translation column == mul(unity_ObjectToWorld, float4(0,0,0,1)).xyz
                float3 objOrigin = float3(unity_ObjectToWorld._m03,
                                          unity_ObjectToWorld._m13,
                                          unity_ObjectToWorld._m23);
                o.deepColSeed = half4(hueShift(_DeepColor.rgb, _ColourShift),
                                      hash31(objOrigin * 3.7));
                o.lightDir = half3(normalize(_WorldSpaceLightPos0.xyz));
                return o;
            }

            half noise3(float3 p)
            {
                float3 i = floor(p);
                float3 f = frac(p);
                f = f * f * (3.0 - 2.0 * f);
                return lerp(
                    lerp(lerp(hash31(i), hash31(i + float3(1,0,0)), f.x),
                         lerp(hash31(i + float3(0,1,0)), hash31(i + float3(1,1,0)), f.x), f.y),
                    lerp(lerp(hash31(i + float3(0,0,1)), hash31(i + float3(1,0,1)), f.x),
                         lerp(hash31(i + float3(0,1,1)), hash31(i + float3(1,1,1)), f.x), f.y), f.z);
            }

            half fbm(float3 p)
            {
                return noise3(p) * 0.65 + noise3(p * 2.13) * 0.35;
            }

            // Procedural micro-normal height: multi-scale noise + ridged crystalline
            // grain. Randomised per placed object by the caller (seed offset).
            half surfHeight(float3 p)
            {
                half n = fbm(p);
                half r = 1.0 - abs(noise3(p * 2.71 + 13.1) * 2.0 - 1.0);
                half g = noise3(p * 5.3 + 27.7);
                return n * 0.55 + r * r * 0.3 + g * 0.15;
            }

            // Derivative bump mapping (Mikkelsen): perturbs the facet normal by the
            // height field's screen-space gradient. No UVs/tangents/texture needed.
            half3 perturbNormal(half3 N, float3 dpx, float3 dpy, half h, half strength)
            {
                half dhx = ddx(h), dhy = ddy(h);
                float3 r1 = cross(dpy, float3(N)), r2 = cross(float3(N), dpx);
                half det = dot(dpx, r1);
                float3 grad = sign(det) * (dhx * r1 + dhy * r2);
                return half3(normalize(abs(det) * float3(N) - strength * grad));
            }

            fixed4 frag(v2f i) : SV_Target
            {
                UNITY_SETUP_STEREO_EYE_INDEX_POST_VERTEX(i);
                half3 V = half3(normalize(_WorldSpaceCameraPos - i.worldPos));
                // Facet normal from derivatives: one crisp normal per flat face.
                // Derivatives computed once, shared with perturbNormal below.
                float3 dpx = ddx(i.worldPos), dpy = ddy(i.worldPos);
                half3 facetN = half3(normalize(cross(dpx, dpy)));
                if (dot(facetN, V) < 0) facetN = -facetN;
                half3 L = i.lightDir;
                fixed3 lightCol = _LightColor0.rgb;
                fixed3 baseCol = fixed3(i.baseColPulse.rgb);
                fixed3 deepCol = fixed3(i.deepColSeed.rgb);

                // Frost + micro-normal, clinging to edges. Gated on the uniforms:
                // a polished preset (Frost 0, Surface Normal Strength 0) pays no
                // frost/surface noise at all. Edge mask = grazing rim (fresnel) +
                // true facet-edge detection (facet normal discontinuity between
                // neighbouring pixels), broken up by noise so frost patches, thins
                // and gaps irregularly instead of a uniform rim band.
                half frost = 0;
                half height = 0.5;
                half effNormal = 0;
                half3 N = facetN;
                if (_Frost > 0.001 || _SurfaceNormalStrength > 0.001)
                {
                    half seed = i.deepColSeed.w;
                    // Exact-zero early-out: with Frost and Frost Edge Cling both
                    // exactly 0, frostN's only consumers (breakup -> distribution
                    // and the upward-frost term) are unused / multiplied by zero,
                    // so its 16 hashes are skipped. Placeholder value never shows.
                    half frostN = 0;
                    if (_Frost > 0.0 || _FrostEdgeCling > 0.0)
                        frostN = fbm(i.localPos * _FrostScale + seed * 7.0);
                    height = surfHeight(i.localPos * _SurfaceNormalScale + seed * 19.7);
                    half breakup = smoothstep(0.18, 0.88, frostN * 0.55 + height * 0.65);
                    half distribution = 1.0;
                    half normalDist = 1.0;
                    if (_FrostEdgeCling > 0.001)
                    {
                        half ndvFacet = saturate(dot(facetN, V));
                        half rim = pow(1.0 - ndvFacet, 2.2);
                        half edgeLine = saturate((length(ddx(facetN)) + length(ddy(facetN))) * 1.4);
                        // Top/bottom focus: tip/crown and base-facing edges (slanted
                        // facets, |facetN.y| high) gather more frost; mid-height
                        // vertical side edges (|facetN.y| ~ 0) less. Orientation-based:
                        // no mesh height/origin needed, same on stalagmites,
                        // stalactites and cut gems.
                        half tbWeight = lerp(0.35, 1.35, smoothstep(0.05, 0.75, abs(facetN.y)));
                        half edgeMask = saturate(max(rim * 1.25, edgeLine) * (0.3 + 0.95 * breakup) * tbWeight);
                        distribution = lerp(1.0, lerp(0.22, 2.3, edgeMask), _FrostEdgeCling);
                        normalDist = lerp(1.0, lerp(0.25, 2.0, edgeMask), _FrostEdgeCling);
                    }
                    frost = saturate(_Frost * (0.55 + 0.9 * frostN) * (0.75 + 0.5 * height) * distribution);
                    // Snowy bits settle on upward facets, noise-broken.
                    half upward = smoothstep(0.3, 0.85, facetN.y);
                    frost = saturate(frost + _Frost * upward * breakup * 0.35 * (1.0 - _FrostEdgeCling * 0.5));
                    // Micro-normal on the surface, over the parallax interior: tied
                    // to Frost, concentrated by the same edge mask.
                    effNormal = _SurfaceNormalStrength * (0.2 + 0.8 * saturate(_Frost * 1.6)) * normalDist;
                    if (effNormal > 0.001)
                        N = perturbNormal(facetN, dpx, dpy, height, effNormal * 0.18);
                }
                half ndv = saturate(dot(N, V));

                // Banding through the body (local Y; rotate the mesh to re-aim
                // bands). Gated: Banding 0 pays no banding noise.
                fixed3 base = baseCol;
                if (_Banding > 0.001)
                {
                    half band = 0.5 + 0.5 * sin(i.localPos.y * 7.0 + fbm(i.localPos * 1.6) * 4.0);
                    base = lerp(baseCol, deepCol, band * _Banding);
                }

                // Parallax interior: three layers sliding behind the surface.
                // View direction in object space so clusters can be rotated freely.
                // Gated: skipped when nothing would show it (no inclusions and no
                // emission core, or clarity/frost veil it completely).
                half veins = 0, cloud = 0, core = 0;
                half interiorVis = _Clarity * (1.0 - frost * 0.75);
                if (interiorVis > 0.001 && (_InclusionAmount > 0.001 || _EmissionStrength > 0.001))
                {
                    // Exact-zero early-out: Parallax Depth exactly 0 makes every
                    // offset below exactly 0, so the view-direction transform is
                    // skipped. Hoisted terms keep the original arithmetic order.
                    half3 vObj = half3(0, 0, 0);
                    half2 par = half2(0, 0);
                    if (_ParallaxDepth > 0.0)
                    {
                        vObj = half3(normalize(mul((float3x3)unity_WorldToObject, float3(V))));
                        par = vObj.xz / max(abs(vObj.y) + 0.35, 0.35);
                    }
                    float3 qBase = i.localPos * _InclusionScale;
                    [unroll]
                    for (int k = 0; k < 3; k++)
                    {
                        half d = (k + 1) / 3.0;
                        float3 q = qBase;
                        q.xz -= par * _ParallaxDepth * d * 0.55;
                        q.y -= vObj.y * _ParallaxDepth * d * 0.2;
                        q += k * 3.7;
                        half n = fbm(q);
                        // Exact-zero: veins/cloud are multiplied by Inclusions
                        // below, core is only read by the Emission block.
                        if (_InclusionAmount > 0.0)
                        {
                            half vein = 1.0 - abs(n * 2.0 - 1.0);
                            half vein2 = vein * vein;
                            veins += vein2 * vein2 * vein2 * (1.0 - d * 0.45); // vein^6
                            cloud += n * (1.0 - d * 0.4);
                        }
                        if (_EmissionStrength > 0.0)
                            core += n * n * n * d; // n^3
                    }
                    veins = saturate(veins * 0.72);
                    cloud /= 2.2;
                    core /= 1.8;
                }

                // Body: absorption deepens colour toward the thick centre.
                // Exact-zero early-outs: Absorption 0 -> thick 0 -> lerp factor
                // 0; Inclusions 0 -> every inclusion term below is exactly 0.
                half thick = 0;
                if (_Absorption > 0.0)
                    thick = pow(ndv, 1.4) * _Absorption;
                fixed3 col = lerp(base, deepCol, saturate(thick * 0.75));
                if (_InclusionAmount > 0.0)
                {
                    col = lerp(col, deepCol * 0.55, cloud * _InclusionAmount * 0.55 * interiorVis);
                    col += base * veins * _InclusionAmount * 0.85 * interiorVis;
                    col += veins * veins * veins * _InclusionAmount * 0.35 * interiorVis;
                }

                // Opal play-of-colour (gated on its uniform)
                if (_OpalAmount > 0.001)
                {
                    half patchN = fbm(i.localPos * 2.4);
                    fixed3 oc = hueShift(fixed3(0.9, 0.45, 0.2), frac(patchN * 1.7 + ndv * 0.6));
                    col = lerp(col, oc, _OpalAmount * smoothstep(0.35, 0.75, patchN) * (0.35 + 0.65 * (1.0 - ndv)));
                }

                // Ambient: scene SH, or VRC Light Volumes when opted in
                fixed3 ambient = ShadeSH9(half4(N, 1.0));
                #ifdef _USE_LIGHT_VOLUMES
                    // Strength exactly 0 -> lerp factor 0 and scale 1, i.e. ambient
                    // unchanged, so the volume is not sampled at all. Nested (not
                    // &&) so the skip does not rely on short-circuit evaluation.
                    // Still sampled at most once per pixel when it is used.
                    if (_LightVolumeStrength > 0.0)
                    {
                        if (LightVolumesEnabled() > 0.5)
                        {
                            fixed3 lv = LightVolumeSH_L0(i.worldPos);
                            ambient = lerp(ambient, lv, saturate(_LightVolumeStrength)) * max(_LightVolumeStrength, 1.0);
                        }
                    }
                #endif
                col *= 0.55 + ambient;

                // Fresnel + chromatic dispersion on grazing edges. Dispersion 0
                // skips the rainbow hue-shift trig entirely; with dispersion the
                // three channel pows share one log2/exp2.
                half fr = 0;
                half graze = 1.0 - ndv; // reused for alpha below
                if (_FresnelStrength > 0.001)
                {
                    if (_Dispersion > 0.001)
                    {
                        half lg = log2(max(graze, 0.0001)) * _FresnelPower;
                        fixed3 frCol = fixed3(exp2(lg * half3(1.0 - _Dispersion * 0.45, 1.0,
                                                               1.0 + _Dispersion * 0.45)))
                                       * _FresnelStrength;
                        fr = frCol.g;
                        fixed3 rainbow = hueShift(fixed3(1.0, 0.25, 0.1), frac(graze * 1.4 + 0.55));
                        col += lerp(frCol * fixed3(0.85, 0.95, 1.0), rainbow * fr, _Dispersion * 0.65)
                               * (0.35 + 0.65 * _Clarity);
                    }
                    else
                    {
                        fr = pow(graze, _FresnelPower) * _FresnelStrength;
                        col += fr * fixed3(0.85, 0.95, 1.0) * (0.35 + 0.65 * _Clarity);
                    }
                }

                // Procedural environment reflection (not a probe), gated on its uniform
                if (_EnvIntensity > 0.001)
                {
                    half3 R = reflect(-V, N);
                    fixed3 env = lerp(fixed3(0.05, 0.07, 0.09), fixed3(0.55, 0.68, 0.8),
                                      smoothstep(-0.4, 0.9, R.y));
                    half rl = saturate(dot(R, L));
                    half rl2 = rl * rl, rl4 = rl2 * rl2, rl8 = rl4 * rl4, rl16 = rl8 * rl8;
                    env += fixed3(1.0, 0.92, 0.8) * (rl16 * rl8) * 0.8; // rl^24
                    col += env * _EnvIntensity * (0.12 + fr * 0.75) * (1.0 - frost * 0.55);
                }

                // Facet glint from the main directional light; frost broadens it.
                // Whole block gated on Sparkle; grain only under frost, hard glint
                // only where frost has not already killed it.
                if (_Sparkle > 0.001)
                {
                    half3 H = normalize(L + V);
                    half ndh = saturate(dot(N, H));
                    half specPow = lerp(240.0, 26.0, saturate(frost + effNormal * 0.22));
                    half spec = pow(ndh, specPow);
                    col += lightCol * spec * _Sparkle * (1.4 - frost * 0.7);
                    if (frost > 0.001)
                    {
                        // Frost grains catching the light individually. ndh^90 by
                        // multiply chain: 64+16+8+2.
                        half g2 = ndh * ndh, g4 = g2 * g2, g8 = g4 * g4;
                        half g16 = g8 * g8, g32 = g16 * g16, g64 = g32 * g32;
                        half grain = g64 * g16 * g8 * g2 * smoothstep(0.62, 0.9, height);
                        col += lightCol * grain * frost * _Sparkle * 0.45;
                    }
                    if (frost < 0.999)
                    {
                        // Hard facet glint. fdh^600 by multiply chain: 512+64+16+8.
                        half fdh = saturate(dot(facetN, H));
                        half f2 = fdh * fdh, f4 = f2 * f2, f8 = f4 * f4, f16 = f8 * f8;
                        half f32 = f16 * f16, f64 = f32 * f32, f128 = f64 * f64;
                        half f256 = f128 * f128, f512 = f256 * f256;
                        half glint = f512 * f64 * f16 * f8
                                   * step(0.55, hash31(floor(float3(facetN) * 14.0)));
                        col += lightCol * glint * _Sparkle * 2.2 * (1.0 - frost);
                    }
                }

                // Wrapped diffuse so shadow facets are not dead black
                half wrap = 0.35 + 0.65 * saturate(dot(N, L) * 0.5 + 0.5);
                col *= lerp(1.0, wrap, 0.55);

                // Frost scattering veil (exact-zero early-out: frost 0 makes
                // both lerp factors exactly 0, i.e. col unchanged)
                if (frost > 0.0)
                {
                    col = lerp(col, fixed3(0.92, 0.96, 1.0) * (0.35 + 0.65 * wrap), frost * 0.55);
                    col = lerp(col, base * 1.15, frost * 0.18);
                }

                // Inner glow (pulse sine computed in the vertex stage), gated
                if (_EmissionStrength > 0.001)
                {
                    col += base * _EmissionStrength * i.baseColPulse.w * (0.35 + core * 1.1) * interiorVis;
                    col += base * _EmissionStrength * 0.25;
                }

                half alpha = saturate(_Opacity + frost * 0.25 + graze * 0.18 * _FresnelStrength);
                alpha = lerp(alpha, 1.0, (1.0 - _Clarity) * 0.55);
                return fixed4(col, alpha);
            }
            ENDCG
        }
    }
    FallBack "Transparent/Diffuse"
}
