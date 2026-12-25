Shader "Quest/CausticOverlay"
{
    // =====================================================================
    // AI IMPLEMENTATION NOTES — read before applying or modifying
    // =====================================================================
    // PURPOSE
    //   Animated water-caustic light pattern projected in WORLD space
    //   (metre scale) as an ADDITIVE overlay on a DUPLICATE mesh. It sits
    //   on top of ANY already-textured object: ORM-packed PBR, Standard
    //   material, Quest/RockMoss, vertex colours, plain colour — the
    //   base material is never read, replaced or modified.
    //
    // DEFAULT LOOK = SUBTLE OVERLAY
    //   Defaults are the soft Subtle overlay values: _Intensity 0.45,
    //   _Sharpness 2.2, _Contrast 0.9, _UpBias 0.8, _ChromaAmount
    //   0.15 (chromatic aberration kept, gentle), displacement OFF.
    //   Stronger values read electric/merging. Viewer presets all
    //   use this same pattern, varying colour only (Deep lagoon,
    //   Moonlit and Golden hour also change the preview-only Base
    //   brightness slider; Top/Wall presets vary projection
    //   direction only and do NOT change _UpBias, which stays 0.8
    //   in the preview -- set _UpBias 0 by hand for a wall-only
    //   Unity material).
    //
    // TARGET
    //   Unity 2022.3.22f1, Built-in Render Pipeline (BIRP), VRChat
    //   Worlds SDK 3.10.6, standalone Quest. NOT URP/HDRP drop-in.
    //   No GrabPass, no depth
    //   texture, no textures at all, no CPU scripts, no particles.
    //
    // PRIMARY ROUTE — DUPLICATE MESH OVERLAY (the implemented route)
    //   1. Original object keeps its own material(s) untouched.
    //   2. Duplicate it (Ctrl+D). The duplicate is the overlay shell.
    //   3. On the duplicate DELETE Collider(s) and scripts/Udon.
    //   4. Assign a Quest/CausticOverlay material to the duplicate. If
    //      the mesh has several material slots (submeshes), keep the
    //      same slot count and put the caustic material in EVERY slot.
    //      Do NOT shrink Materials Size to 1 (holes in the overlay).
    //   5. Duplicate renderer (Mesh Renderer, or SkinnedMeshRenderer
    //      for a skinned mesh): Cast Shadows = Off, Receive
    //      Shadows = Off, Light Probes = Off, Reflection Probes = Off.
    //   6. Do NOT scale the duplicate up. Keep its Transform IDENTICAL
    //      to the original. _NormalOffset (metres, default 0.01) moves
    //      overlay vertices along their world normals — the even
    //      anti-z-fighting separation. Raise to 0.02-0.03 only if
    //      flicker remains at distance; 0.003-0.005 for small props.
    //
    // COORDINATES / SCALE / PROJECTION DIRECTIONS (selectable)
    //   Unity left-handed, Y-up: +X right, +Y up, +Z forward.
    //   1 unit = 1 metre. _PatternScale = caustic cells per metre
    //   (default 2.2, cell about 0.45 m) regardless of UVs/textures.
    //   Three world projection planes, each toggleable 0..1:
    //     _ProjX (default 1): X-facing surfaces, samples world ZY.
    //     _ProjY (default 1): tops/floors, samples world XZ (top-down).
    //     _ProjZ (default 1): Z-facing walls, samples world XY.
    //   Weights = |world normal|^_TriSharpness * toggle, normalised.
    //   All 1 = full triplanar. _ProjY=1 only = top projection only.
    //   _ProjZ=1 only = wall (XY) only. _ProjX=1 only = side wall
    //   (ZY) only. All zero = no pattern. Lower _TriSharpness toward
    //   1 to let a single projection spill/stretch onto neighbouring
    //   faces; raise it to confine pattern to enabled-axis faces.
    //   _LineDistortion adds animated travelling line-stretch
    //   (strongest on top XZ, weaker on walls).
    //
    // PATTERN (not plain uniform voronoi)
    //   Two domain-warped voronoi filament layers; filament width is
    //   per-cell randomised (_WidthVariation) and breathes over time
    //   (_WidthAnimSpeed); _FilamentWidth default 0.65 is thinner than
    //   a plain voronoi web. A sine/noise ripple layer (_RippleMix /
    //   _RippleScale) blends in so it is not a uniform crack pattern.
    //
    // COLOUR
    //   _ChromaAmount/_ChromaSpread: chromatic aberration, R/B pattern
    //   copies offset along flow for RGB fringes. _ColorVariation
    //   mixes _Color toward _Color2 through moving world noise.
    //   _EmissionIntensity adds glow on bright filaments;
    //   _ShimmerAmount adds animated sparkle. Additive only: emission
    //   here does not light neighbours or change baked lighting.
    //
    // VERTEX DISPLACEMENT (heavy option — warnings)
    //   _DisplacementAmount (metres, default 0 = OFF, range 0..0.25)
    //   pushes overlay vertices along world normal by pattern value.
    //   0 = flat overlay (safest). 0.10-0.25 = heavy. MESH DENSITY
    //   MATTERS: per-vertex effect; a plain cube cannot show it —
    //   subdivide overlay mesh (vertices every few cm where it should
    //   read). Hard edges/split normals can crack under heavy values.
    //   The BASE mesh is never displaced.
    //
    // FADES: _UpBias, _SurfaceY/_DepthFade/_AboveFade (set _SurfaceY
    //   to water level), _DistanceFade, _GrazingFade. Multiplicative.
    //
    // COST (Quest): one extra draw + overdraw per overlay object.
    //   Chroma red/blue copies each run one cheap single-layer
    //   filament per enabled projection plane (up to 6 in total);
    //   each plane adds cost; displacement evaluates the cheap
    //   pattern per vertex.
    //   Reduce: _ChromaAmount=0; fewer planes; smaller objects;
    //   shorter _DistanceFade. Avoid huge full-screen geometry.
    //
    // OPTIMISATION PASS (baseline test pending — see below)
    //   Pre-pass snapshot: this file 18,839 bytes, SHA-256
    //   ff274162d8638dfc57663238f3666d9cc3b44b3f0088116ef8efb27d73998597;
    //   README.md 8,020 bytes, SHA-256
    //   8a45cfb020de32e631ac9ee0531736c9d819d9834b568166016cc356685e3f2b.
    //   The previous version had NOT been baseline-tested in Unity or
    //   on Quest, so the default look is intended unchanged and every
    //   quality-affecting option is opt-in, default off. No frame-time
    //   gain is claimed; counts below are from the code, not measured.
    //   COST AT DEFAULTS: per enabled projection plane, causticPlane
    //   runs 2 filament layers + ripple. One filament = 2 warp noise
    //   (8 sin-hashes) + 3x3 voronoi (18 sin-hashes) = 26 sin-hashes;
    //   one plane = 56 sin-hashes. Chroma R/B each run cheapPattern,
    //   which is one filament PER ENABLED PLANE (up to 3), so chroma
    //   adds up to 6 filaments (156 sin-hashes), not two single
    //   evaluations. Worst case (3 planes + chroma) = 324 sin-hashes
    //   per fragment plus colour-variation noise. Flat top-only = 1
    //   plane. Planes with weight <= 0.01 were already skipped (that
    //   approximate gate is preserved as-is). Transparent additive
    //   duplicate = one draw per overlay object/submesh + overdraw
    //   over its silhouette; ZWrite Off, Cull Back, Queue
    //   Transparent+10. Displacement (off by default) = up to 3
    //   filaments per vertex when on. Variants: multi_compile_fog
    //   only; no instancing keyword. Precision: float throughout
    //   except the pre-existing fixed4 colours — NO half precision
    //   was added and existing precision is untouched.
    //   ALWAYS-ON CHANGES (identical output, by construction):
    //   exact-zero gates only — work multiplied by exactly zero or
    //   blended with a zero lerp factor is now skipped: fade == 0
    //   (Intensity 0, beyond Distance fade, outside the depth/above
    //   band, UpBias 1 on a down face, GrazingFade 1 at exactly
    //   grazing) returns black before any pattern work (additive
    //   black changes nothing); all projection sliders 0 likewise.
    //   _LayerMix 0 skips layer 2, _RippleMix 0 skips ripple,
    //   _Distortion 0 skips warp noise, _LineDistortion 0 skips the
    //   line sines, _WidthVariation 0 skips width randomise/breathe,
    //   _UpBias 0 / _GrazingFade 0 skip their pow, _ShimmerAmount 0
    //   skips shimmer, colour-variation noise is skipped when both
    //   _ColorVariation and _ShimmerAmount are 0. Reuse: projection
    //   weights are computed once and passed to the full pattern and
    //   both chroma copies (was 3x); _ChromaSpread 0 reuses the red
    //   copy for blue (identical inputs). Gates use != 0 so any
    //   non-zero value, however small, runs the original maths.
    //   OPT-IN TOGGLES (new, default OFF, float uniforms — NOT
    //   shader keywords, so no new variants and saved materials keep
    //   their settings; existing 37 properties unchanged):
    //   _PerfSingleAxis: dominant projection plane only (seams where
    //   the dominant axis flips). _PerfSingleLayer: skip second
    //   filament layer + ripple (Second layer mix / Sine ripple mix
    //   inert while on; plainer web). Leave both off until the
    //   default look has been baseline-tested, then try one toggle
    //   at a time (page section 05).
    //   NOT CHANGED: pattern maths/hash, defaults, plane-skip 0.01
    //   threshold, chroma gate > 0.001, displacement gate > 0.0001,
    //   fog variants, DisableBatching, no discard (returning black
    //   keeps tile-GPU behaviour predictable), no keyword conversion
    //   (keyword state is stored separately from saved float values
    //   and could flip existing materials).
    //
    // INTEGRATED ROUTE — NOT IMPLEMENTED. Duplicate-mesh route only.
    // SKINNED: duplicate must share bones/Root Bone. Static intended.
    // UNVERIFIED: Unity 2022.3.22f1 compile, VRChat upload and
    // standalone Quest frame time have not been tested.
    // =====================================================================

    Properties
    {
        [Header(Caustic pattern)]
        _Intensity ("Intensity", Range(0, 4)) = 0.45
        _Color ("Caustic colour", Color) = (0.65, 0.9, 1.0, 1.0)
        _PatternScale ("Pattern scale (cells per metre)", Range(0.2, 8)) = 2.2
        _Sharpness ("Filament sharpness", Range(0.5, 8)) = 2.2
        _Contrast ("Contrast", Range(0, 3)) = 0.9
        _Distortion ("Distortion (warp)", Range(0, 2)) = 0.55
        _LayerMix ("Second layer mix", Range(0, 1)) = 0.65
        _LayerScale ("Second layer scale", Range(0.5, 4)) = 1.7
        _FilamentWidth ("Filament width", Range(0.15, 2)) = 0.65
        _WidthVariation ("Filament width variation", Range(0, 1)) = 0.75
        _WidthAnimSpeed ("Width animation speed", Range(0, 3)) = 0.8
        _RippleMix ("Sine ripple layer mix", Range(0, 1)) = 0.45
        _RippleScale ("Sine ripple scale", Range(0.5, 6)) = 2.4
        _LineDistortion ("Animated line distortion", Range(0, 2)) = 0.7

        [Header(Colour)]
        _ChromaAmount ("Chromatic aberration amount", Range(0, 1)) = 0.15
        _ChromaSpread ("Chromatic aberration spread (cells)", Range(0, 0.3)) = 0.07
        _Color2 ("Variation colour", Color) = (0.35, 1.0, 0.85, 1.0)
        _ColorVariation ("Colour variation amount", Range(0, 1)) = 0.35
        _ColorVarScale ("Colour variation scale", Range(0.1, 4)) = 0.7
        _ColorVarSpeed ("Colour variation speed", Range(0, 2)) = 0.25
        _EmissionIntensity ("Emission intensity", Range(0, 3)) = 0.6
        _ShimmerAmount ("Shimmer amount", Range(0, 1)) = 0.35

        [Header(Motion)]
        _Speed ("Animation speed", Range(0, 3)) = 0.7
        _FlowAngle ("Flow direction (degrees)", Range(0, 360)) = 35
        _FlowSpeed ("Flow drift speed", Range(-2, 2)) = 0.12

        [Header(Projection directions)]
        _ProjX ("Project X faces (world ZY)", Range(0, 1)) = 1
        _ProjY ("Project top XZ", Range(0, 1)) = 1
        _ProjZ ("Project Z wall (world XY)", Range(0, 1)) = 1
        _TriSharpness ("Projection blend sharpness", Range(1, 16)) = 5
        _NormalOffset ("Normal offset (metres)", Range(0, 0.06)) = 0.01
        _DisplacementAmount ("Vertex displacement (metres)", Range(0, 0.25)) = 0

        [Header(Fades)]
        _UpBias ("Up-facing bias", Range(0, 1)) = 0.8
        _SurfaceY ("Water surface Y (metres)", Float) = 3.0
        _DepthFade ("Depth fade below surface (metres)", Range(0.5, 40)) = 9
        _AboveFade ("Fade above surface (metres)", Range(0.05, 10)) = 0.6
        _DistanceFade ("Camera distance fade (metres)", Range(3, 80)) = 35
        _GrazingFade ("Grazing angle fade", Range(0, 1)) = 0.35

        [Header(Performance opt-in default off)]
        [Toggle] _PerfSingleAxis ("Performance: single-axis projection (opt-in)", Float) = 0
        [Toggle] _PerfSingleLayer ("Performance: single filament layer (opt-in)", Float) = 0
    }

    SubShader
    {
        Tags { "RenderType" = "Transparent" "Queue" = "Transparent+10"
               "IgnoreProjector" = "True" "DisableBatching" = "True" }
        LOD 100
        Pass
        {
            Name "CausticOverlay"
            Blend One One
            ZWrite Off
            ZTest LEqual
            Cull Back
            CGPROGRAM
            #pragma vertex vert
            #pragma fragment frag
            #pragma multi_compile_fog
            #pragma target 3.0
            #include "UnityCG.cginc"

            float _Intensity, _PatternScale, _Sharpness, _Contrast;
            float _Distortion, _LayerMix, _LayerScale;
            float _FilamentWidth, _WidthVariation, _WidthAnimSpeed;
            float _RippleMix, _RippleScale, _LineDistortion;
            float _ChromaAmount, _ChromaSpread;
            float _ColorVariation, _ColorVarScale, _ColorVarSpeed;
            float _EmissionIntensity, _ShimmerAmount;
            float _Speed, _FlowAngle, _FlowSpeed;
            float _ProjX, _ProjY, _ProjZ, _TriSharpness;
            float _NormalOffset, _DisplacementAmount;
            float _UpBias, _SurfaceY, _DepthFade, _AboveFade;
            float _DistanceFade, _GrazingFade;
            float _PerfSingleAxis, _PerfSingleLayer;
            fixed4 _Color, _Color2;

            float hash21 (float2 p)
            { return frac(sin(dot(p, float2(127.1, 311.7))) * 43758.5453); }

            float vnoise (float2 p)
            {
                float2 i = floor(p), f = frac(p);
                f = f * f * (3.0 - 2.0 * f);
                return lerp(lerp(hash21(i), hash21(i + float2(1, 0)), f.x),
                            lerp(hash21(i + float2(0, 1)),
                                 hash21(i + float2(1, 1)), f.x), f.y);
            }

            // Returns (F2-F1 edge distance, nearest cell hash).
            float2 voroEdge (float2 p, float t)
            {
                float2 ip = floor(p), fp = frac(p);
                float f1 = 8.0, f2 = 8.0, id = 0.0;
                for (int j = -1; j <= 1; j++)
                for (int i = -1; i <= 1; i++)
                {
                    float2 g = float2(i, j);
                    float2 h = float2(hash21(ip + g),
                                      hash21(ip + g + 31.7));
                    float2 o = 0.5 + 0.38 * sin(t + 6.28318 * h);
                    float2 r = g + o - fp;
                    float d = dot(r, r);
                    if (d < f1) { f2 = f1; f1 = d; id = h.x; }
                    else if (d < f2) { f2 = d; }
                }
                return float2(sqrt(f2) - sqrt(f1), id);
            }

            float filament (float2 p, float t)
            {
                // Exact-zero gate: warp * 0 adds nothing.
                if (_Distortion != 0.0)
                {
                    float2 warp = float2(vnoise(p * 0.65 + t * 0.11),
                                         vnoise(p * 0.65 + 19.7 - t * 0.09)) - 0.5;
                    p += warp * _Distortion;
                }
                float2 e = voroEdge(p, t);
                // Exact-zero gate: at 0, wf was lerp(1, ..., 0) * 1 = 1.
                float wf = 1.0;
                if (_WidthVariation != 0.0)
                {
                    wf = lerp(1.0, 0.35 + 1.3 * e.y, _WidthVariation);
                    wf *= 1.0 + 0.35 * _WidthVariation
                          * sin(t * _WidthAnimSpeed * 2.0 + e.y * 6.28318);
                }
                float line = saturate(1.0 - e.x * 3.2
                                      / max(_FilamentWidth * wf, 0.02));
                return pow(line, _Sharpness);
            }

            float ripple (float2 p, float t)
            {
                float w = vnoise(p * 0.8 - t * 0.07) * 2.4;
                float a = sin(p.x * _RippleScale + w + t * 1.3);
                float b = sin(p.y * _RippleScale * 0.83 - w - t * 1.1);
                float c = sin((p.x + p.y) * _RippleScale * 0.55 + t * 0.7);
                return pow(saturate((a * b + c * 0.6) * 0.5 + 0.5), 3.0);
            }

            float causticPlane (float2 planeMetres, float t, float2 flowDir,
                                float2 cellOffset, float lineFactor)
            {
                float2 p = planeMetres * _PatternScale
                         + flowDir * (t * _FlowSpeed) + cellOffset;
                // Exact-zero gate: both terms scale by _LineDistortion.
                if (_LineDistortion != 0.0)
                {
                    float2 perp = float2(-flowDir.y, flowDir.x);
                    p += perp * sin(dot(p, flowDir) * 2.2 - t * 2.4)
                         * 0.09 * _LineDistortion * lineFactor;
                    p += flowDir * sin(dot(p, perp) * 1.7 + t * 1.9)
                         * 0.05 * _LineDistortion * lineFactor;
                }
                float a = filament(p, t);
                float c = a;
                // Opt-in single layer skips layer 2 + ripple. Otherwise
                // exact-zero gates: lerp(x, y, 0) == x.
                if (_PerfSingleLayer < 0.5)
                {
                    if (_LayerMix != 0.0)
                    {
                        float2 q = float2(p.x * 0.8 - p.y * 0.6,
                                          p.x * 0.6 + p.y * 0.8) * _LayerScale + 13.1;
                        float b = filament(q, -t * 0.83 + 4.7);
                        c = lerp(a, max(a, b * 0.9), _LayerMix);
                    }
                    if (_RippleMix != 0.0)
                        c = lerp(c, max(c, ripple(p, t)), _RippleMix * 0.7);
                }
                return pow(saturate(c), _Contrast);
            }

            float3 projectionWeights (float3 N)
            {
                float3 w = pow(abs(N), _TriSharpness)
                         * float3(_ProjX, _ProjY, _ProjZ);
                float s = w.x + w.y + w.z;
                if (s <= 1e-4) return float3(0, 0, 0);
                w /= s;
                // Opt-in (default off): dominant plane only. Seams can
                // show where the dominant axis flips.
                if (_PerfSingleAxis > 0.5)
                {
                    if (w.x >= w.y && w.x >= w.z) w = float3(1, 0, 0);
                    else if (w.y >= w.z) w = float3(0, 1, 0);
                    else w = float3(0, 0, 1);
                }
                return w;
            }

            // Weights passed in: computed once by the caller and reused
            // for the full pattern and both chroma copies.
            float cheapPattern (float3 wp, float3 w, float t, float2 flowDir)
            {
                float c = 0.0;
                if (w.x > 0.01) c += w.x * filament(
                    wp.zy * _PatternScale + flowDir * (t * _FlowSpeed), t);
                if (w.y > 0.01) c += w.y * filament(
                    wp.xz * _PatternScale + flowDir * (t * _FlowSpeed), t + 2.3);
                if (w.z > 0.01) c += w.z * filament(
                    wp.xy * _PatternScale + flowDir * (t * _FlowSpeed), t + 4.1);
                return c;
            }

            struct appdata
            {
                float4 vertex : POSITION;
                float3 normal : NORMAL;
                UNITY_VERTEX_INPUT_INSTANCE_ID
            };
            struct v2f
            {
                float4 pos : SV_POSITION;
                float3 worldPos : TEXCOORD0;
                float3 worldNormal : TEXCOORD1;
                UNITY_FOG_COORDS(2)
                UNITY_VERTEX_OUTPUT_STEREO
            };

            v2f vert (appdata v)
            {
                v2f o;
                UNITY_SETUP_INSTANCE_ID(v);
                UNITY_INITIALIZE_VERTEX_OUTPUT_STEREO(o);
                float3 wp = mul(unity_ObjectToWorld, v.vertex).xyz;
                float3 wn = UnityObjectToWorldNormal(v.normal);
                float lift = _NormalOffset;
                if (_DisplacementAmount > 0.0001)
                {
                    float t = _Time.y * _Speed;
                    float ang = radians(_FlowAngle);
                    float2 flowDir = float2(cos(ang), sin(ang));
                    float pat = cheapPattern(wp, projectionWeights(wn), t, flowDir);
                    lift += (pat - 0.35) * _DisplacementAmount;
                }
                wp += wn * lift;
                o.worldPos = wp;
                o.worldNormal = wn;
                o.pos = mul(UNITY_MATRIX_VP, float4(wp, 1.0));
                UNITY_TRANSFER_FOG(o, o.pos);
                return o;
            }

            float causticAt (float3 wp, float3 w, float t, float2 flowDir,
                             float2 cellOffset)
            {
                float c = 0.0;
                if (w.x > 0.01) c += w.x * causticPlane(
                    wp.zy, t, flowDir, cellOffset, 0.35);
                if (w.y > 0.01) c += w.y * causticPlane(
                    wp.xz, t + 2.3, flowDir, cellOffset, 1.0);
                if (w.z > 0.01) c += w.z * causticPlane(
                    wp.xy, t + 4.1, flowDir, cellOffset, 0.35);
                return c;
            }

            fixed4 frag (v2f i) : SV_Target
            {
                float3 N = normalize(i.worldNormal);
                float3 wp = i.worldPos;
                float t = _Time.y * _Speed;
                float ang = radians(_FlowAngle);
                float2 flowDir = float2(cos(ang), sin(ang));

                // Fades first: fade == 0 makes the whole additive
                // output exactly black, so pattern work is skipped.
                // Exact-zero gates: lerp(1, x, 0) == 1.
                float upFactor = 1.0;
                if (_UpBias != 0.0)
                {
                    float up = saturate(N.y * 0.5 + 0.5);
                    upFactor = lerp(1.0, pow(up, 1.8), _UpBias);
                }
                float depth = _SurfaceY - wp.y;
                float depthFactor = depth >= 0.0
                    ? saturate(1.0 - depth / max(_DepthFade, 0.01))
                    : saturate(1.0 + depth / max(_AboveFade, 0.01));
                float3 V = normalize(_WorldSpaceCameraPos - wp);
                float camDist = distance(_WorldSpaceCameraPos, wp);
                float distFactor = 1.0 - smoothstep(_DistanceFade * 0.55,
                                                    _DistanceFade, camDist);
                float grazingFactor = 1.0;
                if (_GrazingFade != 0.0)
                    grazingFactor = lerp(1.0,
                        pow(abs(dot(N, V)), 1.5), _GrazingFade);
                float fade = upFactor * depthFactor * distFactor
                           * grazingFactor * _Intensity;
                float3 w = projectionWeights(N);
                if (fade == 0.0 || (w.x + w.y + w.z) == 0.0)
                    return fixed4(0, 0, 0, 1);

                float g = causticAt(wp, w, t, flowDir, float2(0, 0));
                float3 causticRGB = float3(g, g, g);
                if (_ChromaAmount > 0.001)
                {
                    // R/B use the cheap single-layer pattern (fringe
                    // only) so chroma does not triple full cost. Each
                    // copy still runs one filament per enabled plane.
                    float2 off = flowDir * _ChromaSpread;
                    float r = cheapPattern(wp + float3(off.x, 0, off.y)
                                           / max(_PatternScale, 0.01),
                                           w, t, flowDir);
                    // Spread 0: blue inputs are identical to red.
                    float b = _ChromaSpread == 0.0 ? r
                        : cheapPattern(wp - float3(off.x, 0, off.y)
                                       / max(_PatternScale, 0.01),
                                       w, t, flowDir);
                    causticRGB = lerp(float3(g, g, g), float3(r, g, b),
                                      _ChromaAmount);
                }

                // Variation noise feeds tint and shimmer; skip it only
                // when both are exactly zero.
                float varNoise = 0.0;
                if (_ColorVariation != 0.0 || _ShimmerAmount != 0.0)
                    varNoise = vnoise(wp.xz * _ColorVarScale
                                 + wp.y * _ColorVarScale * 0.7
                                 + t * _ColorVarSpeed);
                float3 tint = _ColorVariation == 0.0 ? _Color.rgb
                    : lerp(_Color.rgb, _Color2.rgb,
                           varNoise * _ColorVariation);
                float emission = 1.0 + _EmissionIntensity * g;
                float shimmer = 0.0;
                if (_ShimmerAmount != 0.0)
                    shimmer = pow(g, 3.0) * _ShimmerAmount
                        * (0.5 + 0.5 * sin(t * 6.0 + varNoise * 25.0));
                float3 col = tint * causticRGB * fade * emission
                           + tint * shimmer * fade;
                fixed4 outCol = fixed4(col, 1.0);
                UNITY_APPLY_FOG_COLOR(i.fogCoord, outCol, fixed4(0, 0, 0, 0));
                return outCol;
            }
            ENDCG
        }
    }
    FallBack Off
}
