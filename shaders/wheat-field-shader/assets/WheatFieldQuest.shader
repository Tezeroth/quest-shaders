// Wheat Field — Quest / VRChat (Unity 2022.3.22f1, Built-in Render Pipeline,
// VRChat Worlds SDK 3.10.6, standalone Quest). NOT Unity 6, NOT URP, and
// not interchangeable with any future AltspaceVR version.
//
// Thin-rectangle wheat stalks in merged sector-chunk meshes (one draw
// call per chunk, sectors behind the camera culled whole), built by
// WheatFieldGenerator.cs (editor-only). Each stalk is a 5-row strip
// (10 vertices, 8 triangles): narrow stem, wider seed head near the
// top, pointed tip. The head is suggested by the strip width profile
// plus the head colour gradient — no grain geometry, no texture, no
// alpha test, no transparency. Opaque, ZWrite On, single ForwardBase
// pass, no ShadowCaster pass (wheat casts no shadows) and NO realtime
// shadow receiving — cloud shadow + baked tint are the shadow system.
//
// All maths is full float precision (no half; the fragment return
// type is the pre-existing fixed4 and is unchanged). Colour, patch tint,
// cloud shadow and lighting are computed once per vertex; the
// fragment shader only interpolates and applies fog. Collapsed stalks
// (density thinning / distance fade) early-out before any gust, patch,
// cloud or colour maths. Expensive features are behind shader
// keywords, so turning a toggle off removes the code from the
// compiled variant instead of just multiplying by zero. Exact-zero
// guards also skip work whose result is identically zero/no-op
// (patch blend 0, cloud darkness 0, backlight amount 0 or root
// vertices, wind strength 0, flutter 0, colour/size/height/
// thickness variation 0, hue shift 0); at the defaults none of
// those guards change the output. No frame-time gain is claimed:
// submitted vertex count is the dominant cost (see the web page
// Performance dropdown). Feature list:
//   _CLOUD_SHADOW_ON   procedural cloud-shadow noise (2-octave)
//   _PATCH_ON          dry/green patch colour noise (2-octave)
//   _BACKLIGHT_ON      sun-through-heads backlight
//
// CLOUD SYNC: the cloud maths below (hash21, vnoise, the 0.65/0.35
// two-octave mix, threshold = 1 - coverage, smoothstep +/- 0.18) is
// IDENTICAL to Grass & Foliage Wind (Quest/Grass Foliage Wind) and
// Textured Grass Ground (Quest/Textured Grass Ground). Set the same
// _CloudScale, _CloudSpeed, _CloudDarkness and _CloudCoverage on all
// three materials, keep this shader's _WindDirection equal to the
// blade grass wind direction and the ground's _CloudDirection, and
// keep the ground's _CloudSoftness at 0.18 — then the same cloud
// shadows line up and drift together over ground, blades and wheat.
// Cloud drift and gusts run off each client's own clock, so players
// do not see them in the same place at the same moment; that is
// normal for shader wind.
//
// LIGHTING, HONESTLY: main directional light (wrap term from its
// height) + scene ambient colour + cloud shadow + baked tint in
// vertex colour A. Point/spot lights, lightmaps and light probes do
// NOT affect the wheat (no lightmap/probe variants are compiled —
// deliberate variant hygiene for Quest). Match it to your baked world
// through the scene ambient and the stalk colours, and let the ground
// underneath (its own separate material, e.g. Textured Grass Ground)
// carry the baked look.
//
// Vertex colour convention (written by WheatFieldGenerator.cs):
//   R = height factor (0 root, 1 tip)
//   G = per-stalk random variation, B = per-stalk phase
//   A = baked light/shadow tint (1 = full light)
// Tangent convention: xyz = stalk right vector, w = signed half-width
// offset already applied to the vertex (used for width scaling).
// Roots sit at local Y = 0 of the generated parent: position the
// parent at ground level. The generator builds a flat field; it does
// not scatter over sloped terrain.
//
// DENSITY: the maximum stalk count is BAKED INTO THE MESH by the
// generator. _WheatDensity only THINS below that maximum live
// (collapsed stalks early-out, saving fill and most vertex maths, but
// they are still submitted — regenerating lower is the only way to
// cut submitted vertices). It can never add stalks.
//
// Unity compile and Quest frame time are unverified; test in Unity
// 2022.3.22f1 and on a standalone Quest before relying on it.
Shader "Quest/Wheat Field"
{
    Properties
    {
        [Header(Features)]
        [Toggle(_CLOUD_SHADOW_ON)] _UseCloudShadow ("Cloud shadows on (keyword gated)", Float) = 1
        [Toggle(_PATCH_ON)] _UsePatches ("Dry/green patch colours on (keyword gated)", Float) = 1
        [Toggle(_BACKLIGHT_ON)] _UseBacklight ("Head backlight on (keyword gated)", Float) = 1

        [Header(Density)]
        _WheatDensity ("Wheat density (fraction of baked stalks shown, 1 = all)", Range(0, 1)) = 1

        [Header(Stalk colour)]
        _BaseColor ("Stalk base colour", Color) = (0.32, 0.22, 0.08, 1)
        _TipColor ("Stalk tip colour", Color) = (0.78, 0.58, 0.24, 1)
        _HeadColor ("Seed head colour", Color) = (0.85, 0.63, 0.28, 1)
        _ColourVariation ("Per-stalk colour variation", Range(0, 1)) = 0.35
        _GradientCurve ("Base-to-tip gradient curve", Range(0.3, 3)) = 1.2
        _HeadStart ("Head start (height factor where head colour begins)", Range(0.4, 0.95)) = 0.68
        _HeadBlend ("Head blend width (height factor)", Range(0.01, 0.4)) = 0.12
        _HueShift ("Colour shift (sweep all colours)", Range(0, 1)) = 0
        _BacklightAmount ("Head backlight (sun through heads)", Range(0, 2)) = 0.5

        [Header(Patch colours)]
        _PatchDryColor ("Patch dry colour", Color) = (0.82, 0.66, 0.34, 1)
        _PatchGreenColor ("Patch green colour", Color) = (0.35, 0.48, 0.16, 1)
        _PatchScale ("Patch scale (features per metre)", Range(0.005, 0.5)) = 0.045
        _PatchContrast ("Patch contrast", Range(0, 3)) = 1.2
        _PatchBlend ("Patch blend strength", Range(0, 1)) = 0.55
        _PatchBalance ("Patch balance (0 = mostly green, 1 = mostly dry)", Range(0, 1)) = 0.5

        [Header(Wind)]
        _WindDirection ("Wind direction (degrees, 0 = +X, 90 = +Z, match blade grass)", Range(0, 360)) = 35
        _WindStrength ("Wind strength (base metres of tip bend)", Range(0, 1.5)) = 0.28
        _GustSpeed ("Gust speed (m/s travelling across field)", Range(0, 12)) = 3.5
        _GustScale ("Gust scale (waves per metre)", Range(0.01, 1)) = 0.08
        _GustAmount ("Gust amount (0 = steady wind)", Range(0, 1)) = 0.75
        _StalkStiffness ("Stalk stiffness", Range(0, 1)) = 0.45
        _FlutterAmount ("Flutter amount (per-stalk shiver)", Range(0, 0.2)) = 0.02
        _FlutterSpeed ("Flutter speed", Range(0, 20)) = 7

        [Header(Stalk shape and random variation)]
        _StalkHeight ("Stalk height scale", Range(0.2, 3)) = 1
        _StalkWidth ("Stalk width scale", Range(0.2, 3)) = 1
        _HeadWidth ("Seed head width scale", Range(0.2, 3)) = 1
        _SizeVariation ("Random size variation (per stalk)", Range(0, 1)) = 0.25
        _HeightVariation ("Random height variation (per stalk)", Range(0, 1)) = 0.4
        _ThicknessVariation ("Random thickness variation (per stalk)", Range(0, 1)) = 0.4

        [Header(Cloud shadows match blade grass and ground)]
        _CloudScale ("Cloud scale (features per metre, match grass/ground)", Range(0.005, 0.5)) = 0.035
        _CloudSpeed ("Cloud drift speed (m/s, match grass/ground)", Range(0, 10)) = 1.6
        _CloudDarkness ("Cloud shadow darkness (match grass/ground)", Range(0, 0.9)) = 0.45
        _CloudCoverage ("Cloud coverage (match grass/ground)", Range(0, 1)) = 0.5

        [Header(Distance fade)]
        _FadeStart ("Distance fade start (m)", Range(1, 200)) = 40
        _FadeEnd ("Distance fade end (m, stalks gone)", Range(2, 300)) = 60
    }

    SubShader
    {
        Tags { "RenderType" = "Opaque" "Queue" = "Geometry" }
        LOD 100
        Cull Off
        ZWrite On

        Pass
        {
            Tags { "LightMode" = "ForwardBase" }
            CGPROGRAM
            #pragma vertex vert
            #pragma fragment frag
            #pragma target 3.0
            // No multi_compile_fwdbase: it would compile lightmap /
            // shadowmask / light-probe variant sets this shader never
            // reads. Fog + instancing stay; features are local
            // keywords so only used combinations compile.
            #pragma multi_compile_fog
            #pragma multi_compile_instancing
            #pragma shader_feature_local_vertex _CLOUD_SHADOW_ON
            #pragma shader_feature_local_vertex _PATCH_ON
            #pragma shader_feature_local_vertex _BACKLIGHT_ON
            #include "UnityCG.cginc"
            #include "Lighting.cginc"

            float _WheatDensity;
            float4 _BaseColor;
            float4 _TipColor;
            float4 _HeadColor;
            float _ColourVariation;
            float _GradientCurve;
            float _HeadStart;
            float _HeadBlend;
            float _HueShift;
            float _BacklightAmount;
            float4 _PatchDryColor;
            float4 _PatchGreenColor;
            float _PatchScale;
            float _PatchContrast;
            float _PatchBlend;
            float _PatchBalance;
            float _WindDirection;
            float _WindStrength;
            float _GustSpeed;
            float _GustScale;
            float _GustAmount;
            float _StalkStiffness;
            float _FlutterAmount;
            float _FlutterSpeed;
            float _StalkHeight;
            float _StalkWidth;
            float _HeadWidth;
            float _SizeVariation;
            float _HeightVariation;
            float _ThicknessVariation;
            float _CloudScale;
            float _CloudSpeed;
            float _CloudDarkness;
            float _CloudCoverage;
            float _FadeStart;
            float _FadeEnd;

            struct appdata
            {
                float4 vertex : POSITION;
                // No NORMAL: lighting is up-vector + cloud shadow, and
                // generator meshes do not store normals at all.
                float4 tangent : TANGENT; // xyz = stalk right, w = signed half-width
                float4 color : COLOR;     // R height, G/B randoms, A baked tint
                UNITY_VERTEX_INPUT_INSTANCE_ID
            };

            struct v2f
            {
                float4 pos : SV_POSITION;
                float4 col : TEXCOORD0; // rgb final vertex colour, w unused
                UNITY_FOG_COORDS(1)
                UNITY_VERTEX_OUTPUT_STEREO
            };

            // Value noise, identical to Grass & Foliage Wind and
            // Textured Grass Ground. Used by the cloud shadow (so the
            // shadows line up across materials) and, at a different
            // scale and offset, by the patch colours.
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

            // Cloud shadow factor in world XZ, scrolling along the
            // wind. Identical maths to the blade grass and ground
            // shaders (ground _CloudSoftness 0.18 = the +/- 0.18
            // here), so matching scale/speed/darkness/coverage/
            // direction lines the shadows up across all three.
            float cloudShadow(float2 worldXZ, float2 windDir)
            {
                float2 p = worldXZ * _CloudScale
                         - windDir * (_Time.y * _CloudSpeed * _CloudScale);
                float n = vnoise(p) * 0.65 + vnoise(p * 2.13 + 17.7) * 0.35;
                float threshold = 1.0 - _CloudCoverage;
                float cover = smoothstep(threshold - 0.18, threshold + 0.18, n);
                return 1.0 - cover * _CloudDarkness;
            }

            float3 hueShift(float3 col, float shift)
            {
                float angle = shift * 6.2831853;
                float3 k = float3(0.57735, 0.57735, 0.57735);
                float cosA = cos(angle);
                return col * cosA + cross(k, col) * sin(angle)
                     + k * dot(k, col) * (1.0 - cosA);
            }

            v2f vert(appdata v)
            {
                v2f o;
                UNITY_SETUP_INSTANCE_ID(v);
                UNITY_INITIALIZE_VERTEX_OUTPUT_STEREO(o);
                o.col = float4(0, 0, 0, 1);

                float heightFactor = saturate(v.color.r);
                float variation = v.color.g;
                // phase and windDir are computed after the keep test
                // below, so collapsed stalks skip that trig too.

                float3 localPos = v.vertex.xyz;
                float3 worldPos = mul(unity_ObjectToWorld,
                                      float4(localPos, 1.0)).xyz;
                float camDist = distance(worldPos, _WorldSpaceCameraPos);
                float fadeT = saturate((camDist - _FadeStart)
                              / max(_FadeEnd - _FadeStart, 0.001));

                // Density thinning + distance fade keep test FIRST:
                // a collapsed stalk early-outs before any gust,
                // patch, cloud or colour maths. Same hash on all 10
                // vertices, so the whole stalk goes together.
                float densityHash = frac(dot(v.color.gb,
                                             float2(17.13, 29.71)) + 3.7);
                float keep = step(densityHash, _WheatDensity)
                           * step(fadeT, variation * 0.999 + 0.001);
                if (keep < 0.5)
                {
                    o.pos = float4(2.0, 2.0, 2.0, 1.0); // clipped away
                    UNITY_TRANSFER_FOG(o, o.pos);
                    return o;
                }

                float phase = v.color.b * 6.2831853;
                float ang = radians(_WindDirection);
                float2 windDir = float2(cos(ang), sin(ang));
                float2 crossDir = float2(-windDir.y, windDir.x);
                float heightFactor2 = heightFactor * heightFactor;

                // Per-stalk random size/height/thickness from stable
                // hashes of the stored randoms. 0 = baked size.
                // Exact-zero: variation 0 makes its scale exactly 1
                // whatever the hash, so the hash is skipped then.
                float sizeHash = 0.5;
                if (_SizeVariation > 0.0)
                    sizeHash = frac(dot(v.color.gb,
                                        float2(41.31, 13.97)) + 9.1);
                float heightHash = 0.5;
                if (_HeightVariation > 0.0)
                    heightHash = frac(dot(v.color.gb,
                                          float2(23.71, 51.43)) + 5.3);
                float thickHash = 0.5;
                if (_ThicknessVariation > 0.0)
                    thickHash = frac(dot(v.color.gb,
                                         float2(59.17, 7.89)) + 1.9);
                float sizeScale = 1.0 + (sizeHash - 0.5) * _SizeVariation;
                float heightScale = sizeScale
                    * (1.0 + (heightHash - 0.5) * 1.2 * _HeightVariation);
                float thickScale = sizeScale
                    * (1.0 + (thickHash - 0.5) * 1.4 * _ThicknessVariation);
                float shrink = 1.0 - fadeT * 0.6;
                // Height scale around the root (roots at local Y = 0),
                // so stalks never stretch through the ground.
                float heightMul = lerp(1.0, shrink, heightFactor)
                                * _StalkHeight * heightScale;
                localPos.y *= heightMul;
                // Width scale from tangent data. Head rows (height
                // factor past _HeadStart) take the extra head-width
                // scale. Stalks also narrow across the distance fade
                // (mip-like: less shimmer/coverage at range).
                float headFactor = smoothstep(_HeadStart,
                                              _HeadStart + _HeadBlend,
                                              heightFactor);
                float widthMul = _StalkWidth * thickScale * shrink
                               * lerp(1.0, _HeadWidth, headFactor);
                localPos += v.tangent.xyz * (v.tangent.w * (widthMul - 1.0));
                worldPos = mul(unity_ObjectToWorld,
                               float4(localPos, 1.0)).xyz;

                // Wind displacement, softened to flow like the
                // grass preview after a visual check found the old
                // field harsh with a zigzag in it. Bend follows a
                // smoothstep height profile across the 5 strip
                // rows: the stem arcs, the head rides as a block
                // instead of folding at the tip rows, and roots
                // (heightFactor 0) do not move at all. The y drop
                // keeps the tip on a bending arc instead of
                // stretching the stalk longer. Identical formula
                // in the web preview.
                // Exact-zero: wind strength 0 makes bend (and its y
                // drop) exactly 0; flutter 0 makes flutter exactly
                // 0. Each sin set is skipped only in that case.
                if (heightFactor > 0.001
                    && (_WindStrength > 0.0 || _FlutterAmount > 0.0))
                {
                    float bend = 0.0;
                    if (_WindStrength > 0.0)
                    {
                        // Broad analytic gust bands travelling
                        // along the wind, only gently and slowly
                        // modulated across it (0.55x gust scale,
                        // 0.55 rad) so neighbouring stalks bend
                        // together in coherent waves instead of
                        // zigzag rows. Smoothstep-shaped wave,
                        // gentler contrast (0.55-1.5 at full gust
                        // amount). No noise hash.
                        float gustTime = _Time.y * _GustSpeed
                                       * _GustScale;
                        float gustPhase = dot(worldPos.xz, windDir)
                                        * _GustScale - gustTime;
                        float crossPhase = dot(worldPos.xz, crossDir)
                                         * _GustScale * 0.55
                                         - gustTime * 0.35;
                        float gustWave = 0.5 + 0.5
                            * sin(gustPhase * 6.2831853
                                  + 0.55 * sin(crossPhase * 6.2831853));
                        gustWave = gustWave * gustWave
                                 * (3.0 - 2.0 * gustWave);
                        float gust = lerp(1.0, 0.55 + 0.95 * gustWave,
                                          _GustAmount);
                        float bendProfile = heightFactor * heightFactor
                            * (3.0 - 2.0 * heightFactor);
                        bend = _WindStrength * gust
                             * lerp(1.0, 0.25, _StalkStiffness)
                             * bendProfile;
                    }
                    // Flutter: slower, head-weighted and coherent
                    // across neighbouring stalks (small per-stalk
                    // phase share), not random per-stalk shiver.
                    float flutter = 0.0;
                    if (_FlutterAmount > 0.0)
                        flutter = sin(_Time.y * _FlutterSpeed * 0.6
                                      + phase * 0.35
                                      + worldPos.x * 0.35
                                      + worldPos.z * 0.27)
                                * _FlutterAmount
                                * heightFactor * heightFactor;
                    worldPos.xz += windDir * bend + crossDir * flutter;
                    float bendProfileY = heightFactor * heightFactor
                        * (3.0 - 2.0 * heightFactor);
                    worldPos.y -= bend * bend * 0.35 * bendProfileY;
                }

                o.pos = mul(UNITY_MATRIX_VP, float4(worldPos, 1.0));

                // ---- Colour, once per vertex --------------------------
                // Base-to-tip gradient through the curve (cheap
                // polynomial approximation of pow(t, curve)), then
                // the seed-head colour blended in past _HeadStart.
                float grad;
                if (_GradientCurve < 1.0)
                {
                    float oneMinusHf = 1.0 - heightFactor;
                    float bright = 1.0 - oneMinusHf * oneMinusHf;
                    grad = lerp(bright, heightFactor, _GradientCurve);
                }
                else
                {
                    float dark = heightFactor2 * heightFactor;
                    grad = lerp(heightFactor, dark,
                                (_GradientCurve - 1.0) * 0.5);
                }
                float3 col = lerp(_BaseColor.rgb, _TipColor.rgb, grad);
                // Head brightens slightly toward the awn tip.
                float3 headCol = _HeadColor.rgb
                               * (0.82 + 0.36 * heightFactor);
                col = lerp(col, headCol, headFactor);

                // Per-stalk variation: some paler/drier, some deeper.
                // Exact-zero: variation 0 makes varMul exactly 1.
                if (_ColourVariation > 0.0)
                {
                    float varAmt = (variation - 0.5)
                                 * _ColourVariation;
                    float3 varMul = (1.0 + varAmt * 0.7)
                        * lerp(float3(1, 1, 1),
                               float3(1.18, 1.05, 0.55),
                               saturate(varAmt) * 0.8);
                    col *= varMul;
                }

                #if defined(_PATCH_ON)
                  // Exact-zero: blend 0 makes the lerp a no-op, so
                  // the patch noise is skipped then. The keyword
                  // toggle off still removes the code entirely.
                  if (_PatchBlend > 0.0)
                  {
                    // Dry/green patches in world XZ. Same value-noise
                    // family as the cloud but a different scale and a
                    // fixed offset, so patches stay put while cloud
                    // shadows drift over them. Patch colour is scaled
                    // by height so the base-to-head gradient survives
                    // the blend instead of flattening to one colour.
                    float2 pp = worldPos.xz * _PatchScale + 31.7;
                    float pn = vnoise(pp) * 0.65
                             + vnoise(pp * 2.13 + 17.7) * 0.35;
                    float pt = saturate((pn - 0.5) * _PatchContrast + 0.5);
                    float dryF = smoothstep(_PatchBalance - 0.25,
                                            _PatchBalance + 0.25, pt);
                    float3 patchCol = lerp(_PatchGreenColor.rgb,
                                           _PatchDryColor.rgb, dryF)
                                    * (0.62 + 0.55 * heightFactor);
                    col = lerp(col, patchCol,
                               _PatchBlend * (0.35 + 0.65 * heightFactor));
                  }
                #endif

                // Hue-shift trig skipped entirely at zero (default).
                if (_HueShift > 0.001)
                    col = hueShift(col, _HueShift);

                // Baked light/shadow tint from the generator.
                col *= v.color.a;

                // Directional light direction is already normalized;
                // no per-fragment normalize anywhere in this shader.
                float3 lightDir = _WorldSpaceLightPos0.xyz;
                float ndl = saturate((lightDir.y + 0.65) / 1.65);
                float3 lighting = unity_AmbientSky.rgb
                                + _LightColor0.rgb * ndl;

                float cloud = 1.0;
                #if defined(_CLOUD_SHADOW_ON)
                    // Exact-zero: darkness 0 makes cloudShadow
                    // return exactly 1, so its noise is skipped
                    // then. Cloud maths itself is unchanged, so
                    // grass/ground alignment is unaffected.
                    if (_CloudDarkness > 0.0)
                        cloud = cloudShadow(worldPos.xz, windDir);
                #endif

                #if defined(_BACKLIGHT_ON)
                    // Backlight: heads glow looking toward the sun.
                    // Exact-zero: amount 0, or a root vertex
                    // (heightFactor 0), makes the term exactly 0,
                    // so the normalize is skipped then.
                    if (_BacklightAmount > 0.0 && heightFactor > 0.0)
                    {
                        float3 viewDir = normalize(
                            _WorldSpaceCameraPos - worldPos);
                        float backDot = saturate(
                            dot(viewDir, -lightDir));
                        float back = backDot * backDot * backDot;
                        col += _HeadColor.rgb * back
                             * _BacklightAmount * 0.35
                             * heightFactor * heightFactor;
                    }
                #endif

                o.col = float4(col * lighting * cloud, 1.0);
                UNITY_TRANSFER_FOG(o, o.pos);
                return o;
            }

            fixed4 frag(v2f i) : SV_Target
            {
                // Almost nothing here by design: the interpolated
                // vertex colour, plus fog.
                fixed4 outCol = fixed4(i.col.rgb, 1.0);
                UNITY_APPLY_FOG(i.fogCoord, outCol);
                return outCol;
            }
            ENDCG
        }
    }
    // No FallBack shader: the usual "Diffuse" fallback needs normals
    // and UVs these meshes deliberately do not store. If this shader
    // fails to compile you get pink wheat and a Console error naming
    // the line — fix that, do not rely on a fallback hiding it.
    FallBack Off
}
