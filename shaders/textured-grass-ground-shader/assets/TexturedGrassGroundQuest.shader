// Textured Grass Ground — VRChat Quest (standalone Quest)
// Unity 2022.3.22f1, Built-in Render Pipeline, VRChat Worlds SDK 3.10.6.
// NOT Unity 6, NOT URP. Not interchangeable with any AltspaceVR version.
//
// Triplanar grass ground: detailed 1K albedo + normal + packed
// Height/Roughness/AO, procedural colour patches, dry and dirt
// patches, optional parallax occlusion (POM) on the top projection,
// anti-repeat blend, and moving cloud shadows built into this shader
// (there is no second cloud-shadow object or pass to add).
//
// Cloud shadows use the same hash, value noise and formula as the
// Grass & Foliage Wind blade shader's Procedural cloud source, so
// with matching _CloudScale, _CloudSpeed, _CloudCoverage and
// _CloudDarkness, _CloudDirection set to the blade shader's wind
// direction, and _CloudSoftness 0.18 (the blade shader's fixed edge
// width), the shadow factor and drift match. The blade shader
// evaluates it per vertex and this shader per pixel, so shadow
// edges on blades are only as sharp as the blade geometry.
//
// This file's own maths is full float precision (no half declared
// here; Unity's generated Standard lighting code is outside this
// file). Expensive features are
// behind shader keywords, so turning a toggle off removes the code
// from the compiled variant instead of just multiplying by zero:
//   _POM_ON            parallax occlusion stepping (top projection)
//   _ANTI_REPEAT_ON    second rotated albedo sample on top
//   _CLOUD_SHADOW_ON   procedural cloud-shadow noise
//   _PERF_SKIP_AXES_ON opt-in Performance toggle, OFF by default:
//                      skip triplanar axes whose blend weight is
//                      below 0.002 (cheaper flat ground, tiny blend
//                      change). Samples use tex2Dgrad with derivatives
//                      taken outside the branch, so mip selection
//                      stays defined at blend boundaries.
//
// Optimisation (2026-12-17): exact-zero early-outs only, plus the
// opt-in toggle above. Patch noise is skipped when
// _PatchColorStrength is 0, dry noise below _DryAmount 0.001, dirt
// noise below _DirtAmount 0.001, cloud noise when _CloudDarkness is
// 0, and the anti-repeat sample when _AntiRepeat is 0. In each case
// the skipped work multiplied out to exactly no change, so output
// is identical in those states; at the defaults none of these
// guards trigger. If updating from an earlier version of this
// shader, its 33 non-texture properties keep their names, ranges
// and defaults here; _PerfSkipAxes is the only added property.
//
// Unity compile, VRChat upload, Quest frame time and visual check
// are unverified; test in Unity 2022.3.22f1 and on a standalone
// Quest before relying on it.

Shader "Quest/Textured Grass Ground"
{
    Properties
    {
        [Header(Textures)]
        _AlbedoTex ("Albedo (1K, sRGB ON, Repeat)", 2D) = "white" {}
        _NormalTex ("Normal (1K, Texture Type Normal map, sRGB OFF)", 2D) = "bump" {}
        _PackedTex ("Packed Height/Rough/AO (1K, sRGB OFF, Repeat) R=Height G=Roughness B=AO", 2D) = "white" {}

        [Header(Tiling and triplanar)]
        _TileSize ("Tile size (metres covered by one texture tile)", Range(0.5, 12)) = 3
        _TriplanarSharpness ("Triplanar blend sharpness (higher = harder switch on slopes)", Range(1, 16)) = 6

        [Header(Grass colour patches)]
        _Tint ("Overall tint (multiplies ground colour)", Color) = (1, 1, 1, 1)
        _GrassColorA ("Grass colour A - main zone", Color) = (0.205, 0.381, 0.102, 1)
        _GrassColorB ("Grass colour B - light zone", Color) = (0.332, 0.509, 0.133, 1)
        _GrassColorC ("Grass colour C - deep zone", Color) = (0.084, 0.212, 0.063, 1)
        _PatchColorStrength ("Patch colour strength (0 = texture colour only, 1 = zone colours with texture detail)", Range(0, 1)) = 0.65
        _PatchScale ("Patch scale (patch features per metre, lower = bigger patches)", Range(0.01, 1)) = 0.08
        _PatchContrast ("Patch contrast (how strongly zones separate)", Range(0, 1)) = 0.55
        _PatchBlend ("Patch blend softness (edge width between zones, dry and dirt)", Range(0.01, 0.5)) = 0.18

        [Header(Dry and dirt patches)]
        _DryColor ("Dry grass colour", Color) = (0.451, 0.352, 0.112, 1)
        _DryAmount ("Dry patch amount", Range(0, 1)) = 0.25
        _DryScale ("Dry patch scale (features per metre)", Range(0.01, 1)) = 0.15
        _DirtColor ("Dirt colour (soil showing through)", Color) = (0.156, 0.093, 0.040, 1)
        _DirtAmount ("Dirt amount", Range(0, 1)) = 0.30
        _DirtScale ("Dirt patch scale (features per metre)", Range(0.01, 1)) = 0.06
        _DirtHeightBias ("Dirt in low spots (dirt favours low height areas)", Range(0, 1)) = 0.5

        [Header(Surface detail)]
        _NormalStrength ("Normal strength (surface bumpiness)", Range(0, 2)) = 1.5
        [Toggle(_POM_ON)] _UsePOM ("Parallax occlusion POM (top projection only, costs per step)", Float) = 1
        _POMDepth ("POM depth (metres of apparent relief)", Range(0, 0.08)) = 0.03
        _POMSteps ("POM steps (more = smoother relief, more cost)", Range(4, 24)) = 12
        _RoughnessScale ("Roughness scale (higher = more matte)", Range(0.5, 1.5)) = 1
        _AOStrength ("Ambient occlusion strength (darkening in the detail)", Range(0, 1)) = 0.7
        [Toggle(_ANTI_REPEAT_ON)] _UseAntiRepeat ("Anti repeat blend (second rotated sample, hides tiling)", Float) = 1
        _AntiRepeat ("Anti repeat amount", Range(0, 1)) = 0.6
        _DetailFadeDistance ("Detail fade distance in metres (normal and POM fade out, anti shimmer)", Range(5, 80)) = 35

        [Header(Cloud shadows built into this shader)]
        [Toggle(_CLOUD_SHADOW_ON)] _UseCloudShadow ("Cloud shadows on", Float) = 1
        _CloudScale ("Cloud scale (features per metre, match blade grass)", Range(0.005, 0.5)) = 0.035
        _CloudSpeed ("Cloud drift speed (m/s, match blade grass)", Range(0, 10)) = 1.6
        _CloudDarkness ("Cloud shadow darkness (match blade grass)", Range(0, 0.9)) = 0.45
        _CloudCoverage ("Cloud coverage (match blade grass)", Range(0, 1)) = 0.5
        _CloudDirection ("Cloud drift direction degrees (0 = +X, 90 = +Z, match blade wind)", Range(0, 360)) = 35
        _CloudSoftness ("Cloud edge softness (0.18 matches blade procedural cloud)", Range(0.02, 0.5)) = 0.18

        [Header(Performance opt in default off)]
        [Toggle(_PERF_SKIP_AXES_ON)] _PerfSkipAxes ("Performance skip near zero triplanar axes (cheaper flat ground tiny blend change)", Float) = 0
    }

    SubShader
    {
        Tags { "RenderType" = "Opaque" "Queue" = "Geometry" }
        LOD 200

        CGPROGRAM
        #pragma surface surf Standard fullforwardshadows vertex:vert
        #pragma target 3.0
        #pragma shader_feature_local _POM_ON
        #pragma shader_feature_local _ANTI_REPEAT_ON
        #pragma shader_feature_local _CLOUD_SHADOW_ON
        #pragma shader_feature_local _PERF_SKIP_AXES_ON

        sampler2D _AlbedoTex;
        sampler2D _NormalTex;
        sampler2D _PackedTex;

        float _TileSize;
        float _TriplanarSharpness;
        float4 _Tint;
        float4 _GrassColorA;
        float4 _GrassColorB;
        float4 _GrassColorC;
        float _PatchColorStrength;
        float _PatchScale;
        float _PatchContrast;
        float _PatchBlend;
        float4 _DryColor;
        float _DryAmount;
        float _DryScale;
        float4 _DirtColor;
        float _DirtAmount;
        float _DirtScale;
        float _DirtHeightBias;
        float _NormalStrength;
        float _POMDepth;
        float _POMSteps;
        float _RoughnessScale;
        float _AOStrength;
        float _AntiRepeat;
        float _DetailFadeDistance;
        float _CloudScale;
        float _CloudSpeed;
        float _CloudDarkness;
        float _CloudCoverage;
        float _CloudDirection;
        float _CloudSoftness;

        struct Input
        {
            float3 worldPos;
            float3 worldNormal;
            float3 viewDirWorld;
            float3 tangentWorld;
            float3 bitangentWorld;
            INTERNAL_DATA
        };

        void vert(inout appdata_full v, out Input o)
        {
            UNITY_INITIALIZE_OUTPUT(Input, o);
            float3 wNormal = UnityObjectToWorldNormal(v.normal);
            float3 wTangent = UnityObjectToWorldDir(v.tangent.xyz);
            float tangentSign = v.tangent.w * unity_WorldTransformParams.w;
            o.tangentWorld = wTangent;
            o.bitangentWorld = cross(wNormal, wTangent) * tangentSign;
            float3 wPos = mul(unity_ObjectToWorld, v.vertex).xyz;
            o.viewDirWorld = _WorldSpaceCameraPos - wPos;
        }

        // Same hash and value noise as Grass & Foliage Wind, so the
        // cloud shadows match the blade grass when settings match.
        float hash21(float2 p)
        {
            p = frac(p * float2(123.34, 456.21));
            p += dot(p, p + 45.32);
            return frac(p.x * p.y);
        }

        float vnoise(float2 p)
        {
            float2 i = floor(p);
            float2 f = frac(p);
            float2 u = f * f * (3.0 - 2.0 * f);
            float a = hash21(i);
            float b = hash21(i + float2(1.0, 0.0));
            float c = hash21(i + float2(0.0, 1.0));
            float d = hash21(i + float2(1.0, 1.0));
            return lerp(lerp(a, b, u.x), lerp(c, d, u.x), u.y);
        }

        float fbm2(float2 p)
        {
            return vnoise(p) * 0.65 + vnoise(p * 2.13 + 17.7) * 0.35;
        }

        float fbm3(float2 p)
        {
            return vnoise(p) * 0.55 + vnoise(p * 2.17 + 31.4) * 0.30
                 + vnoise(p * 4.31 + 57.9) * 0.15;
        }

        void surf(Input IN, inout SurfaceOutputStandard o)
        {
            float3 wPos = IN.worldPos;
            float3 wNormal = normalize(IN.worldNormal);
            float camDist = length(IN.viewDirWorld);
            float3 viewDir = IN.viewDirWorld / max(camDist, 0.0001);

            // Detail (normal + POM) fades with distance: anti-shimmer.
            float detailFade = saturate(1.0 - camDist / _DetailFadeDistance);
            detailFade = detailFade * detailFade * (3.0 - 2.0 * detailFade);

            float invTile = 1.0 / max(_TileSize, 0.01);
            float2 uvTop = wPos.xz * invTile;
            float2 uvSideX = wPos.zy * invTile;
            float2 uvSideZ = wPos.xy * invTile;

            // Parallax occlusion on the top projection only. Gated by
            // keyword: toggle off and this code is not compiled at all.
            #if defined(_POM_ON)
            {
                float pomFade = detailFade * saturate(abs(wNormal.y));
                if (pomFade > 0.001 && _POMDepth > 0.0001)
                {
                    float2 viewXZ = viewDir.xz / max(abs(viewDir.y), 0.15);
                    float2 maxOffset = viewXZ * (_POMDepth * invTile) * pomFade;
                    int steps = (int)clamp(_POMSteps, 4.0, 24.0);
                    float layerDepth = 1.0 / (float)steps;
                    float2 deltaUV = maxOffset / (float)steps;
                    float2 curUV = uvTop;
                    float curLayer = 0.0;
                    float curHeight = 1.0 - tex2Dlod(_PackedTex, float4(curUV, 0, 0)).r;
                    [loop]
                    for (int i = 0; i < 24; i++)
                    {
                        if (i >= steps || curLayer >= curHeight) break;
                        curUV -= deltaUV;
                        curLayer += layerDepth;
                        curHeight = 1.0 - tex2Dlod(_PackedTex, float4(curUV, 0, 0)).r;
                    }
                    uvTop = curUV;
                }
            }
            #endif

            // Triplanar weights from the world normal.
            float3 weights = pow(abs(wNormal), _TriplanarSharpness);
            weights /= max(weights.x + weights.y + weights.z, 0.0001);

            #if defined(_PERF_SKIP_AXES_ON)
            // Opt-in Performance path (default off): an axis whose
            // blend weight is under 0.002 contributes under 0.2% of
            // the result, so do not sample its three textures at
            // all; renormalise the kept weights so brightness holds.
            // On flat ground this skips both side projections (6 of
            // the 9 triplanar taps). The largest weight is always at
            // least 1/3, so at least one axis is always kept.
            // Derivatives are taken here, outside the per-axis
            // branches, and passed to tex2Dgrad, because implicit
            // mip derivatives are undefined inside non-uniform
            // control flow.
            float3 axisKeep = step(0.002, weights);
            weights *= axisKeep;
            weights /= max(weights.x + weights.y + weights.z, 0.0001);
            float2 dTopX = ddx(uvTop);   float2 dTopY = ddy(uvTop);
            float2 dSideXX = ddx(uvSideX); float2 dSideXY = ddy(uvSideX);
            float2 dSideZX = ddx(uvSideZ); float2 dSideZY = ddy(uvSideZ);

            float3 albedoX = float3(0.0, 0.0, 0.0);
            float3 albedoY = float3(0.0, 0.0, 0.0);
            float3 albedoZ = float3(0.0, 0.0, 0.0);
            if (axisKeep.x > 0.5) albedoX = tex2Dgrad(_AlbedoTex, uvSideX, dSideXX, dSideXY).rgb;
            if (axisKeep.y > 0.5) albedoY = tex2Dgrad(_AlbedoTex, uvTop, dTopX, dTopY).rgb;
            if (axisKeep.z > 0.5) albedoZ = tex2Dgrad(_AlbedoTex, uvSideZ, dSideZX, dSideZY).rgb;
            #else
            float3 albedoX = tex2D(_AlbedoTex, uvSideX).rgb;
            float3 albedoY = tex2D(_AlbedoTex, uvTop).rgb;
            float3 albedoZ = tex2D(_AlbedoTex, uvSideZ).rgb;
            #endif

            #if defined(_ANTI_REPEAT_ON)
            {
                // Second top sample, rotated and at a different scale,
                // blended by a large soft noise so the tile repeat
                // stops reading as a grid. Top projection only.
                // Exact-zero early-out: at _AntiRepeat 0 the blend
                // amount is exactly 0, so the sample and noise would
                // change nothing. With the Performance axis skip on,
                // a skipped top axis (weight renormalised to 0) also
                // makes this work contribute exactly nothing.
                float2 rotUV = float2(uvTop.x * 0.80 - uvTop.y * 0.60,
                                      uvTop.x * 0.60 + uvTop.y * 0.80) * 0.37 + 0.413;
                #if defined(_PERF_SKIP_AXES_ON)
                float2 dRotX = ddx(rotUV); float2 dRotY = ddy(rotUV);
                if (_AntiRepeat > 0.0 && axisKeep.y > 0.5)
                #else
                if (_AntiRepeat > 0.0)
                #endif
                {
                    #if defined(_PERF_SKIP_AXES_ON)
                    float3 albedoY2 = tex2Dgrad(_AlbedoTex, rotUV, dRotX, dRotY).rgb;
                    #else
                    float3 albedoY2 = tex2D(_AlbedoTex, rotUV).rgb;
                    #endif
                    float blendNoise = fbm2(wPos.xz * 0.045 + 91.2);
                    float blendAmt = smoothstep(0.35, 0.65, blendNoise) * _AntiRepeat;
                    albedoY = lerp(albedoY, albedoY2, blendAmt);
                }
            }
            #endif

            float3 albedo = albedoX * weights.x + albedoY * weights.y + albedoZ * weights.z;

            #if defined(_PERF_SKIP_AXES_ON)
            float3 packedX = float3(0.0, 0.0, 0.0);
            float3 packedY = float3(0.0, 0.0, 0.0);
            float3 packedZ = float3(0.0, 0.0, 0.0);
            if (axisKeep.x > 0.5) packedX = tex2Dgrad(_PackedTex, uvSideX, dSideXX, dSideXY).rgb;
            if (axisKeep.y > 0.5) packedY = tex2Dgrad(_PackedTex, uvTop, dTopX, dTopY).rgb;
            if (axisKeep.z > 0.5) packedZ = tex2Dgrad(_PackedTex, uvSideZ, dSideZX, dSideZY).rgb;
            #else
            float3 packedX = tex2D(_PackedTex, uvSideX).rgb;
            float3 packedY = tex2D(_PackedTex, uvTop).rgb;
            float3 packedZ = tex2D(_PackedTex, uvSideZ).rgb;
            #endif
            float3 packed = packedX * weights.x + packedY * weights.y + packedZ * weights.z;
            float height = packed.r;
            float roughness = saturate(packed.g * _RoughnessScale);
            float ao = lerp(1.0, packed.b, _AOStrength);

            // Triplanar normal (whiteout blend), faded with distance.
            // A skipped axis keeps a flat tangent normal here; its
            // renormalised weight is 0, so it contributes nothing.
            #if defined(_PERF_SKIP_AXES_ON)
            float3 nX = float3(0.0, 0.0, 1.0);
            float3 nY = float3(0.0, 0.0, 1.0);
            float3 nZ = float3(0.0, 0.0, 1.0);
            if (axisKeep.x > 0.5) nX = UnpackNormal(tex2Dgrad(_NormalTex, uvSideX, dSideXX, dSideXY));
            if (axisKeep.y > 0.5) nY = UnpackNormal(tex2Dgrad(_NormalTex, uvTop, dTopX, dTopY));
            if (axisKeep.z > 0.5) nZ = UnpackNormal(tex2Dgrad(_NormalTex, uvSideZ, dSideZX, dSideZY));
            #else
            float3 nX = UnpackNormal(tex2D(_NormalTex, uvSideX));
            float3 nY = UnpackNormal(tex2D(_NormalTex, uvTop));
            float3 nZ = UnpackNormal(tex2D(_NormalTex, uvSideZ));
            #endif
            float nScale = _NormalStrength * detailFade;
            nX.xy *= nScale; nY.xy *= nScale; nZ.xy *= nScale;
            nX = float3(nX.xy + wNormal.zy, abs(nX.z) * wNormal.x);
            nY = float3(nY.xy + wNormal.xz, abs(nY.z) * wNormal.y);
            nZ = float3(nZ.xy + wNormal.xy, abs(nZ.z) * wNormal.z);
            float3 worldN = normalize(nX.zyx * weights.x + nY.xzy * weights.y + nZ.xyz * weights.z);

            // Keep the texture's fine detail, take hue from the zones.
            // (detail is also used by the dry patches below.)
            float detail = dot(albedo, float3(0.299, 0.587, 0.114)) / 0.22;
            float3 col = albedo;

            // ---- Procedural colour patches (world XZ, so they stay
            // put on slopes and do not swim with the texture tile) ----
            // Exact-zero early-out: at _PatchColorStrength 0 the
            // lerp below returns albedo unchanged, so both fbm3
            // evaluations (24 hash calls) would change nothing.
            if (_PatchColorStrength > 0.0)
            {
                float patchN1 = fbm3(wPos.xz * _PatchScale);
                float patchN2 = fbm3(wPos.xz * _PatchScale * 0.61 + 47.3);
                float contrast = lerp(0.5, 2.2, _PatchContrast);
                float zoneAB = smoothstep(0.5 - _PatchBlend, 0.5 + _PatchBlend,
                                          (patchN1 - 0.5) * contrast + 0.5);
                float zoneC = smoothstep(0.58 - _PatchBlend, 0.58 + _PatchBlend,
                                         (patchN2 - 0.5) * contrast + 0.5);
                float3 zoneColor = lerp(_GrassColorA.rgb, _GrassColorB.rgb, zoneAB);
                zoneColor = lerp(zoneColor, _GrassColorC.rgb, zoneC * 0.85);
                float3 patchColor = zoneColor * detail;
                col = lerp(albedo, patchColor, _PatchColorStrength);
            }

            // Dry patches: separate noise, straw colour, rougher.
            // Exact-zero early-out: below _DryAmount 0.001 the
            // step() in the mask makes dryMask exactly 0, so the
            // fbm3 (12 hash calls) would change nothing.
            if (_DryAmount >= 0.001)
            {
                float dryN = fbm3(wPos.xz * _DryScale + 113.7);
                float dryMask = smoothstep(1.0 - _DryAmount - _PatchBlend,
                                           1.0 - _DryAmount + _PatchBlend, dryN)
                              * step(0.001, _DryAmount);
                float3 dryCol = _DryColor.rgb * (0.55 + detail * 0.65);
                col = lerp(col, dryCol, dryMask * 0.85);
                roughness = lerp(roughness, 1.0, dryMask * 0.5);
            }

            // Dirt showing through: its own noise, favouring low spots
            // in the height map, flatter normal where soil is bare.
            // Exact-zero early-out: below _DirtAmount 0.001 the
            // step() in the mask makes dirtMask exactly 0 (and
            // worldN is already unit length, so renormalising it
            // unchanged would change nothing), so the fbm3 + fbm2
            // (20 hash calls) would change nothing.
            if (_DirtAmount >= 0.001)
            {
                float dirtN = fbm3(wPos.xz * _DirtScale + 211.9);
                float dirtField = dirtN + (0.5 - height) * _DirtHeightBias * 0.35;
                float dirtMask = smoothstep(1.0 - _DirtAmount - _PatchBlend,
                                            1.0 - _DirtAmount + _PatchBlend, dirtField)
                               * step(0.001, _DirtAmount);
                float3 dirtCol = _DirtColor.rgb * (0.45 + height * 0.9)
                               * (0.85 + 0.3 * fbm2(wPos.xz * 2.7));
                col = lerp(col, dirtCol, dirtMask);
                worldN = normalize(lerp(worldN, wNormal, dirtMask * 0.55));
                roughness = lerp(roughness, 0.96, dirtMask * 0.6);
            }

            col *= _Tint.rgb * ao;

            // ---- Cloud shadows, built into this shader. Same formula
            // as Grass & Foliage Wind: match the five settings and the
            // direction to the blade wind and they drift together. ----
            #if defined(_CLOUD_SHADOW_ON)
            // Exact-zero early-out: at _CloudDarkness 0 the final
            // multiply is exactly 1, so the fbm2 (8 hash calls)
            // would change nothing.
            if (_CloudDarkness > 0.0)
            {
                float ang = radians(_CloudDirection);
                float2 cloudDir = float2(cos(ang), sin(ang));
                float2 p = wPos.xz * _CloudScale
                         - cloudDir * (_Time.y * _CloudSpeed * _CloudScale);
                float n = fbm2(p);
                float threshold = 1.0 - _CloudCoverage;
                float cover = smoothstep(threshold - _CloudSoftness,
                                         threshold + _CloudSoftness, n);
                col *= 1.0 - cover * _CloudDarkness;
            }
            #endif

            o.Albedo = col;
            o.Normal = float3(dot(IN.tangentWorld, worldN),
                              dot(IN.bitangentWorld, worldN),
                              dot(wNormal, worldN));
            o.Smoothness = 1.0 - roughness;
            o.Metallic = 0.0;
            o.Occlusion = ao;
            o.Alpha = 1.0;
        }
        ENDCG
    }
    FallBack "Diffuse"
}
