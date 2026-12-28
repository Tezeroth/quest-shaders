// ---- FIX NOTES: black stretched streaks in VRChat ----------------------
// SYMPTOM: long black triangles across the grass in VRChat. They went
//   away with the material switched to Unlit/Color.
// CAUSE: the distance-fade keep test used each VERTEX's camera distance.
//   A collapsed vertex is moved to float4(2,2,2,1), off-screen. When only
//   one vertex of a blade failed the test, the triangle stretched out to
//   that point. Black = the collapsed vertex's colours are zero.
// EVIDENCE: the streaks in a VRChat screenshot all aimed at the place
//   where (2,2) lands on screen.
// FIX (needs BOTH files):
//   1. GrassPatchGenerator.cs stores the blade root in TEXCOORD2, the
//      same value on all 3 vertices.
//   2. GrassFoliageWindQuest.shader measures the fade from that root, and
//      from the midpoint of the two eyes in VR.
//   Also: per-vertex camDist is now only computed for the cloud texture.
// AFTER UPDATING: delete and regenerate all grass. Old meshes have no
//   TEXCOORD2, so their fade would be measured from the object's origin.
// RULE: anything that decides whether to collapse a vertex must give the
//   same answer for all 3 vertices of a blade.
// STATUS: not yet compiled in Unity or tested in VRChat.
// -------------------------------------------------------------------------
//
// Grass & Foliage Wind — Quest / VRChat (Unity 2022.3, Built-in Render Pipeline)
// Untextured grass blades, ONE TRIANGLE EACH (3 vertices: root pair + tip),
// in merged sector/cell chunk meshes (one draw call per chunk, sectors
// behind the camera culled whole), all motion in the vertex shader,
// drifting cloud shadows projected in world XZ.
// No GrabPass, no depth texture, no tessellation, no alpha test, no
// transparency. Opaque, ZWrite On, single ForwardBase pass, no
// ShadowCaster pass (grass casts no shadows) and NO realtime shadow
// receiving — cloud shadow + baked per-blade tint are the shadow system.
//
// QUEST COST SHAPE: grass inverts the usual mobile rule. Fragment cost
// per blade is tiny (few pixels, no texture), but vertex count is 3x
// blade count and every vertex runs twice (two eyes; a full mirror
// doubles it again). So this shader makes the VERTEX shader do the
// colour work once per vertex and the FRAGMENT shader almost nothing:
// root colour and tip colour (gradient endpoints, per-blade variation,
// hue shift, lighting, cloud shadow, backlight) are computed in the
// vertex shader, passed as two packed half4 varyings, and the fragment
// shader only mixes them through the gradient curve (the curve itself
// must stay per-pixel or it would do nothing — its endpoints are 0 and
// 1). Collapsed blades (density thinning / distance fade) early-out
// before any gust/cloud/colour maths. Exact-zero gates (17 Dec 2026
// optimisation pass) skip work whose contribution was multiplied by
// exactly 0 — cloud darkness, backlight, flutter, gust amount, wind,
// colour/size/height/thickness variation — and the UV varying is
// only declared in foliage mode, so grass mode carries one fewer
// interpolator. All of these are output-identical: no property,
// range, default or keyword changed, and no precision was changed.
// Gusts are analytic sine waves
// (no noise hash), root vertices skip gust/flutter entirely (only the
// tip moves), hue-shift trig is skipped at zero, and there is no
// per-fragment normalize, noise, derivative or discard.
//
// LIGHTING, HONESTLY: main directional light (wrap term from its
// height) + scene ambient colour + cloud shadow + baked tint in
// vertex colour A. Point/spot lights do NOT affect this grass.
// Lightmaps and light probes do NOT affect it either (no lightmap /
// probe variants are compiled — that is deliberate variant hygiene for
// Quest). Match it to your baked world by setting the scene ambient
// (Window > Rendering > Lighting > Environment Lighting) and Root/Tip
// colours to sit with your baked ground, and let the generator bake
// slope/shadow tint per blade at scatter time (vertex colour A).
//
// VARIANT HYGIENE: no multi_compile_fwdbase (that one line pulls in
// lightmap/dirlightmap/shadowmask/probe variant sets this shader never
// uses). Mode toggles are shader_feature_local, so only the
// combinations your materials actually use get compiled. Fog and
// instancing variants stay (fog so grass does not pop against fogged
// ground; instancing for repeated patch copies). Stereo (single-pass
// instanced) macros are included for Quest.
//
// Vertex colour convention (written by GrassPatchGenerator.cs):
//   R = height factor (0 root, 1 tip) / foliage sway weight
//   G = per-blade random variation, B = per-blade phase
//   A = baked light/shadow tint (1 = full light; FBX/foliage meshes
//       without painted alpha read as 1)
// TEXCOORD2 (grass mode) = blade root position in object space, the
// SAME value on all 3 vertices. The distance fade is measured from it,
// so a blade is always kept or collapsed as a whole. Meshes made by an
// older generator do not have it: regenerate them.
// Mesh-scattered grass (generator Route E) also writes uv.x = root
// height; tick "Mesh-scattered grass" on the material for that route
// only, so height scaling works around roots at different heights.
// No vertex colours? Tick "Use UV.y as height", author UV.y 0 root,
// 1 tip (you lose per-blade variation/density hashing).
//
// DENSITY: the maximum blade count is BAKED INTO THE MESH by the
// generator. _GrassDensity only THINS below that maximum live
// (collapsed blades early-out, saving fill and most vertex maths, but
// they are still submitted — regenerating lower is the only way to
// cut submitted vertices). It can never add blades.
//
// WIND/CLOUD SYNC: gusts and cloud drift run off each client's own
// clock, so players do NOT see gusts/cloud shadows in the same place
// at the same moment. That is normal for shader wind; nothing here
// needs syncing to work, but do not build gameplay on gust position.
Shader "Quest/Grass Foliage Wind"
{
    Properties
    {
        [Header(Mode)]
        [Toggle(_FOLIAGE_MODE)] _FoliageMode ("Foliage sway mode (existing leaf/bush mesh)", Float) = 0
        [Toggle(_USE_UV_HEIGHT)] _UseUVHeight ("Use UV.y as height (no vertex colours)", Float) = 0
        [Toggle(_MESH_SCATTER)] _MeshScatterMode ("Mesh-scattered grass (generator Route E only)", Float) = 0
        _MainTex ("Foliage texture (foliage mode only, optional)", 2D) = "white" {}

        [Header(Grass density)]
        _GrassDensity ("Grass density (fraction of baked blades shown, 1 = all)", Range(0, 1)) = 1

        [Header(Colour)]
        _RootColor ("Root colour", Color) = (0.05, 0.14, 0.03, 1)
        _TipColor ("Tip colour", Color) = (0.35, 0.62, 0.16, 1)
        _ColourVariation ("Per-blade colour variation", Range(0, 1)) = 0.35
        _GradientCurve ("Root-to-tip gradient curve", Range(0.3, 3)) = 1.4
        _HueShift ("Colour shift (sweep all colours)", Range(0, 1)) = 0
        _BacklightAmount ("Tip backlight (sun through blades)", Range(0, 2)) = 0.6

        [Header(Wind)]
        _WindDirection ("Wind direction (degrees, 0 = +X, 90 = +Z)", Range(0, 360)) = 35
        _WindStrength ("Wind strength (base metres of tip bend)", Range(0, 1.5)) = 0.35
        _GustSpeed ("Gust speed (m/s travelling across field)", Range(0, 12)) = 3.5
        _GustScale ("Gust scale (waves per metre)", Range(0.01, 1)) = 0.08
        _GustAmount ("Gust amount (0 = steady wind)", Range(0, 1)) = 0.75
        _BladeStiffness ("Blade stiffness", Range(0, 1)) = 0.35
        _FlutterAmount ("Flutter amount (per-blade shiver)", Range(0, 0.2)) = 0.03
        _FlutterSpeed ("Flutter speed", Range(0, 20)) = 7

        [Header(Blade shape and random variation)]
        _BladeHeight ("Blade height scale", Range(0.2, 3)) = 1
        _BladeWidth ("Blade width scale", Range(0.2, 3)) = 1
        _SizeVariation ("Random size variation (per blade)", Range(0, 1)) = 0.3
        _HeightVariation ("Random height variation (per blade)", Range(0, 1)) = 0.55
        _ThicknessVariation ("Random thickness variation (per blade)", Range(0, 1)) = 0.55

        [Header(Cloud shadows)]
        [KeywordEnum(Procedural, Texture)] _CloudSource ("Cloud source", Float) = 0
        _CloudTex ("Cloud texture (world XZ, trilinear, Repeat, sRGB OFF)", 2D) = "white" {}
        _CloudScale ("Cloud scale (features per metre)", Range(0.005, 0.5)) = 0.035
        _CloudSpeed ("Cloud drift speed (m/s)", Range(0, 10)) = 1.6
        _CloudDarkness ("Cloud shadow darkness", Range(0, 0.9)) = 0.45
        _CloudCoverage ("Cloud coverage", Range(0, 1)) = 0.5

        [Header(Distance fade)]
        _FadeStart ("Distance fade start (m)", Range(1, 200)) = 40
        _FadeEnd ("Distance fade end (m, blades gone)", Range(2, 300)) = 60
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
            // reads. Fog + instancing stay; modes are local features
            // so only used combinations compile.
            #pragma multi_compile_fog
            #pragma multi_compile_instancing
            #pragma shader_feature_local _FOLIAGE_MODE
            #pragma shader_feature_local_vertex _USE_UV_HEIGHT
            #pragma shader_feature_local_vertex _MESH_SCATTER
            #pragma shader_feature_local_vertex _CLOUDSOURCE_PROCEDURAL _CLOUDSOURCE_TEXTURE
            #include "UnityCG.cginc"
            #include "Lighting.cginc"

            sampler2D _MainTex;
            sampler2D _CloudTex;

            half _GrassDensity;
            half4 _RootColor;
            half4 _TipColor;
            half _ColourVariation;
            half _GradientCurve;
            half _HueShift;
            half _BacklightAmount;
            half _WindDirection;
            half _WindStrength;
            half _GustSpeed;
            half _GustScale;
            half _GustAmount;
            half _BladeStiffness;
            half _FlutterAmount;
            half _FlutterSpeed;
            half _BladeHeight;
            half _BladeWidth;
            half _SizeVariation;
            half _HeightVariation;
            half _ThicknessVariation;
            float _CloudScale;
            half _CloudSpeed;
            half _CloudDarkness;
            half _CloudCoverage;
            float _FadeStart;
            float _FadeEnd;

            struct appdata
            {
                float4 vertex : POSITION;
                // No NORMAL: lighting is up-vector + cloud shadow, and
                // generator meshes do not store normals at all.
                float4 tangent : TANGENT; // xyz = blade right, w = signed half-width
                float4 color : COLOR;     // R height, G/B randoms, A baked tint
                float2 uv : TEXCOORD0;    // foliage/UV-height; Route E uv.x = root height
                float3 bladeRoot : TEXCOORD2; // same value on all 3 vertices
                UNITY_VERTEX_INPUT_INSTANCE_ID
            };

            struct v2f
            {
                float4 pos : SV_POSITION;
                half4 rootCol : TEXCOORD0; // rgb root colour, w = height factor
                half4 tipCol : TEXCOORD1;  // rgb tip colour, w unused
                #if defined(_FOLIAGE_MODE)
                    // UV is only read by the foliage texture. Declaring
                    // it in grass mode would cost an interpolator per
                    // fragment for a value nothing reads.
                    float2 uv : TEXCOORD2;
                    UNITY_FOG_COORDS(3)
                #else
                    UNITY_FOG_COORDS(2)
                #endif
                UNITY_VERTEX_OUTPUT_STEREO
            };

            // Value noise for the procedural cloud only (vertex stage,
            // once per vertex). Gusts below are analytic — no hash.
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

            // Cloud shadow factor in world XZ, scrolling along the wind.
            // Texture source: sampled with a camera-distance mip level
            // (vertex shaders have no derivatives) and trilinear
            // filtering blending between mips. Import that texture with
            // Wrap Repeat, Generate Mip Maps ON, Filter Trilinear, and
            // sRGB (Color Texture) OFF — it is data, not colour.
            half cloudShadow(float2 worldXZ, float2 windDir, float camDist)
            {
                // Exact-zero gate: darkness 0 returned
                // 1 - cover * 0 = 1 after paying for the noise /
                // texture sample. Return that 1 directly.
                if (_CloudDarkness == 0.0)
                    return 1.0;
                float2 p = worldXZ * _CloudScale
                         - windDir * (_Time.y * _CloudSpeed * _CloudScale);
                float n;
                #if defined(_CLOUDSOURCE_TEXTURE)
                    float lod = clamp(log2(max(camDist, 1.0) * 0.12), 0.0, 6.0);
                    n = tex2Dlod(_CloudTex, float4(p, 0, lod)).r;
                #else
                    n = vnoise(p) * 0.65 + vnoise(p * 2.13 + 17.7) * 0.35;
                #endif
                float threshold = 1.0 - _CloudCoverage;
                float cover = smoothstep(threshold - 0.18, threshold + 0.18, n);
                return (half)(1.0 - cover * _CloudDarkness);
            }

            half3 hueShift(half3 col, half shift)
            {
                half angle = shift * 6.2831853;
                half3 k = half3(0.57735, 0.57735, 0.57735);
                half cosA = cos(angle);
                return col * cosA + cross(k, col) * sin(angle)
                     + k * dot(k, col) * (1.0 - cosA);
            }

            v2f vert(appdata v)
            {
                v2f o;
                UNITY_SETUP_INSTANCE_ID(v);
                UNITY_INITIALIZE_VERTEX_OUTPUT_STEREO(o);
                o.rootCol = half4(0, 0, 0, 0);
                o.tipCol = half4(0, 0, 0, 0);
                #if defined(_FOLIAGE_MODE)
                    o.uv = v.uv;
                #endif

                #if defined(_USE_UV_HEIGHT)
                    float heightFactor = saturate(v.uv.y);
                #else
                    float heightFactor = saturate(v.color.r);
                #endif
                float variation = v.color.g;

                // Wind direction is only read by wind displacement and
                // cloud drift. With both exactly off the trig result
                // was computed and never used; skip it. (Cloud
                // darkness 0 early-outs in cloudShadow above.)
                float2 windDir = float2(1.0, 0.0);
                if (_WindStrength != 0.0 || _FlutterAmount != 0.0
                    || _CloudDarkness != 0.0)
                {
                    float ang = radians((float)_WindDirection);
                    windDir = float2(cos(ang), sin(ang));
                }

                float3 localPos = v.vertex.xyz;
                float3 worldPos = mul(unity_ObjectToWorld,
                                      float4(localPos, 1.0)).xyz;
                // Per-vertex camera distance is only read by the
                // cloud-texture mip choice.
                #if defined(_CLOUDSOURCE_TEXTURE)
                    float camDist = distance(worldPos, _WorldSpaceCameraPos);
                #else
                    float camDist = 0.0;
                #endif
                #if !defined(_FOLIAGE_MODE)
                    // Distance fade is per BLADE, never per vertex: all
                    // three vertices must reach the same keep result, or
                    // one gets thrown off-screen alone and the triangle
                    // stretches into a black streak.
                    float3 rootWS = mul(unity_ObjectToWorld,
                                        float4(v.bladeRoot, 1.0)).xyz;
                    // Midpoint of the eyes, so both eyes agree too.
                    #if defined(USING_STEREO_MATRICES)
                        float3 fadeCam = 0.5 * (unity_StereoWorldSpaceCameraPos[0]
                                              + unity_StereoWorldSpaceCameraPos[1]);
                    #else
                        float3 fadeCam = _WorldSpaceCameraPos;
                    #endif
                    float fadeT = saturate((distance(rootWS, fadeCam) - _FadeStart)
                                  / max(_FadeEnd - _FadeStart, 0.001));
                #else
                    float fadeT = 0.0; // foliage has no distance fade
                #endif

                #if !defined(_FOLIAGE_MODE)
                    // Density thinning + distance fade keep test FIRST:
                    // a collapsed blade early-outs before any gust,
                    // cloud or colour maths. Same hash and same root
                    // distance on all 3 vertices, so the whole blade
                    // goes together.
                    // At density 1 every hash in [0,1) passes
                    // step(hash, 1), so the hash itself is skipped;
                    // below 1 the same hash decides as before. The
                    // distance-fade keep test always runs.
                    float keep = step(fadeT, variation * 0.999 + 0.001);
                    if (_GrassDensity < 1.0)
                    {
                        float densityHash = frac(dot(v.color.gb,
                                                     float2(17.13, 29.71)) + 3.7);
                        keep *= step(densityHash, (float)_GrassDensity);
                    }
                    if (keep < 0.5)
                    {
                        o.pos = float4(2.0, 2.0, 2.0, 1.0); // clipped away
                        UNITY_TRANSFER_FOG(o, o.pos);
                        return o;
                    }

                    // Per-blade random size/height/thickness from stable
                    // hashes of the stored randoms. 0 = baked size.
                    // Exact-zero gates: a variation of 0 made its
                    // scale 1 + (hash - 0.5) * 0 = 1 after paying for
                    // the hash. Each hash now runs only while its
                    // variation is non-zero; scales are unchanged.
                    float sizeScale = 1.0;
                    if (_SizeVariation != 0.0)
                    {
                        float sizeHash = frac(dot(v.color.gb,
                                                  float2(41.31, 13.97)) + 9.1);
                        sizeScale = 1.0 + (sizeHash - 0.5) * _SizeVariation;
                    }
                    float heightScale = sizeScale;
                    if (_HeightVariation != 0.0)
                    {
                        float heightHash = frac(dot(v.color.gb,
                                                    float2(23.71, 51.43)) + 5.3);
                        heightScale = sizeScale
                            * (1.0 + (heightHash - 0.5) * 1.2 * _HeightVariation);
                    }
                    float thickScale = sizeScale;
                    if (_ThicknessVariation != 0.0)
                    {
                        float thickHash = frac(dot(v.color.gb,
                                                   float2(59.17, 7.89)) + 1.9);
                        thickScale = sizeScale
                            * (1.0 + (thickHash - 0.5) * 1.4 * _ThicknessVariation);
                    }
                    float shrink = 1.0 - fadeT * 0.6;
                    float heightMul = lerp(1.0, shrink, heightFactor)
                                    * _BladeHeight * heightScale;
                    #if defined(_MESH_SCATTER)
                        // Roots sit at different heights: scale around
                        // the root height stored in uv.x.
                        localPos.y = v.uv.x + (localPos.y - v.uv.x) * heightMul;
                    #else
                        localPos.y *= heightMul; // roots at local Y = 0
                    #endif
                    // Width scale from tangent data (generator meshes).
                    // FBX tangents store w = +/-1, which must not be
                    // treated as a width, so those keep baked width.
                    // Blades also narrow across the distance fade
                    // (mip-like: less shimmer/coverage at range).
                    float widthData = step(abs(v.tangent.w), 0.5);
                    localPos += v.tangent.xyz * (v.tangent.w * widthData
                              * (_BladeWidth * thickScale * shrink - 1.0));
                    worldPos = mul(unity_ObjectToWorld,
                                   float4(localPos, 1.0)).xyz;
                #endif

                // Wind displacement. Roots (heightFactor 0) skip gust
                // and flutter entirely — only the tip moves, the
                // straight triangle pivots from its root (tip sway).
                // Exact-zero gates: wind strength 0 with flutter 0
                // displaced by exactly 0; gust amount 0 made the gust
                // factor lerp(1, ..., 0) = 1 after two sines; flutter
                // amount 0 added sin(...) * 0. Each now skips.
                if (heightFactor > 0.001
                    && (_WindStrength != 0.0 || _FlutterAmount != 0.0))
                {
                    float2 perp = float2(-windDir.y, windDir.x);
                    float gust = 1.0;
                    if (_GustAmount != 0.0)
                    {
                        // Analytic gust bands travelling along the
                        // wind, modulated across it. No noise hash.
                        float gustPhase = dot(worldPos.xz, windDir) * _GustScale
                                        - _Time.y * _GustSpeed * _GustScale;
                        float crossPhase = dot(worldPos.xz, perp)
                                         * _GustScale * 3.1
                                         - _Time.y * _GustSpeed * _GustScale * 2.0;
                        float gustWave = 0.5 + 0.5 * sin(gustPhase * 6.2831853
                                         + 1.7 * sin(crossPhase * 6.2831853));
                        gust = lerp(1.0, 0.25 + 1.75 * gustWave,
                                    (float)_GustAmount);
                    }
                    float bend = _WindStrength * gust
                               * lerp(1.0, 0.25, (float)_BladeStiffness)
                               * heightFactor * heightFactor;
                    float flutter = 0.0;
                    if (_FlutterAmount != 0.0)
                    {
                        float phase = v.color.b * 6.2831853;
                        flutter = sin(_Time.y * _FlutterSpeed + phase
                                      + worldPos.x * 1.7 + worldPos.z * 1.3)
                                  * _FlutterAmount * heightFactor;
                    }
                    worldPos.xz += windDir * bend + perp * flutter;
                    worldPos.y -= bend * bend * 0.35 * heightFactor;
                }

                o.pos = mul(UNITY_MATRIX_VP, float4(worldPos, 1.0));

                // ---- Colour, once per vertex --------------------------
                // Directional light direction is already normalized;
                // no per-fragment normalize anywhere in this shader.
                float3 lightDir = _WorldSpaceLightPos0.xyz;
                float ndl = saturate((lightDir.y + 0.65) / 1.65);
                half3 lighting = unity_AmbientSky.rgb
                               + _LightColor0.rgb * (half)ndl;
                half cloud = cloudShadow(worldPos.xz, windDir, camDist);

                #if defined(_FOLIAGE_MODE)
                    half3 rootCol = _TipColor.rgb * 0.55;
                    half3 tipCol = _TipColor.rgb * 1.15;
                #else
                    half3 rootCol = _RootColor.rgb;
                    half3 tipCol = _TipColor.rgb;
                    // Per-blade variation: some yellower, some deeper.
                    // Exact-zero gate: variation 0 made varMul exactly
                    // 1; skip computing it.
                    if (_ColourVariation != 0.0)
                    {
                        half varAmt = (half)(variation - 0.5) * _ColourVariation;
                        half3 varMul = (1.0 + varAmt * 0.7)
                            * lerp(half3(1, 1, 1), half3(1.18, 1.05, 0.55),
                                   saturate(varAmt) * 0.8);
                        rootCol *= varMul;
                        tipCol *= varMul;
                    }
                    // Hue-shift trig skipped entirely at zero (default).
                    if (_HueShift > 0.001)
                    {
                        rootCol = hueShift(rootCol, _HueShift);
                        tipCol = hueShift(tipCol, _HueShift);
                    }
                    // Baked light/shadow tint from the generator.
                    half tint = (half)v.color.a;
                    rootCol *= tint;
                    tipCol *= tint;
                #endif

                // Backlight: tips glow looking toward the sun.
                // Exact-zero gate: amount 0 added exactly 0 after a
                // per-vertex normalize; skip both.
                if (_BacklightAmount != 0.0)
                {
                    float3 viewDir = normalize(_WorldSpaceCameraPos - worldPos);
                    half backDot = saturate((half)dot(viewDir, -lightDir));
                    half back = backDot * backDot * backDot;
                    tipCol += _TipColor.rgb * back * _BacklightAmount * 0.35;
                }

                o.rootCol = half4(rootCol * lighting * cloud,
                                  (half)heightFactor);
                o.tipCol = half4(tipCol * lighting * cloud, 0);
                UNITY_TRANSFER_FOG(o, o.pos);
                return o;
            }

            fixed4 frag(v2f i) : SV_Target
            {
                // Almost nothing here by design: mix the two vertex
                // colours through the gradient curve, apply fog.
                half hf = saturate(i.rootCol.w);
                #if defined(_FOLIAGE_MODE)
                    half3 col = tex2D(_MainTex, i.uv).rgb
                              * lerp(i.rootCol.rgb, i.tipCol.rgb, hf);
                #else
                    // Cheap polynomial approximation of pow(t, curve).
                    half bright = 1.0 - (1.0 - hf) * (1.0 - hf);
                    half dark = hf * hf * hf;
                    half grad = (_GradientCurve < 1.0)
                        ? lerp(bright, hf, _GradientCurve)
                        : lerp(hf, dark, (_GradientCurve - 1.0) * 0.5);
                    half3 col = lerp(i.rootCol.rgb, i.tipCol.rgb, grad);
                #endif
                fixed4 outCol = fixed4(col, 1.0);
                UNITY_APPLY_FOG(i.fogCoord, outCol);
                return outCol;
            }
            ENDCG
        }
    }
    // No FallBack shader: the usual "Diffuse" fallback needs normals
    // and UVs these meshes deliberately do not store. If this shader
    // fails to compile you get pink grass and a Console error naming
    // the line — fix that, do not rely on a fallback hiding it.
    FallBack Off

    CustomEditor "GrassWindShaderGUI"
}
