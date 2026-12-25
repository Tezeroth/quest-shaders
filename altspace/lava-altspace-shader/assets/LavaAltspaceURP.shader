// Lava - AltspaceVR / Unity 6000.3.21f1 / URP 17.4.0
// Creator SDK 4.0.46 (13 Dec 2026), standalone Quest assumed, Forward.
// Port of Quest/Lava (Unity 2022.3 Built-in RP). Same flowing molten
// rock with a glowing, cracking crust: domain-warped ridged-noise
// crack network (deliberately NOT a Voronoi cell pattern), heat
// zones opening molten pools, cool -> mid -> hot emissive ramp,
// per-plate heat pulse, edge cooling, PBR basalt texture set
// (albedo / normal / ORM-packed, included in the download), crack
// glow spill, molten specular sheen, selectable vertex displacement.
// Same 31 properties, ranges, defaults, modes and presets; URP
// includes/HLSL syntax. Modes: Bubbly / Settled / Flowing.
//
// PATTERN COORDINATES (full guide in README.md)
//   Default: mesh UVs used directly - author UVs at roughly
//   1 unit per metre, or raise _PatternScale to compensate for
//   0..1 UVs on a large mesh. _WorldSpace ON: world XZ in metres,
//   UVs ignored (best for a flat lava lake you scale freely; on
//   steep/vertical geometry the pattern stretches - use UVs there).
//   Edge cooling is radial from the OBJECT ORIGIN (local XZ), not
//   distance to the mesh edge. Texture tiling/offset in the
//   Inspector has no effect, as in the original: the basalt set is
//   sampled in pattern space (pw * _TextureScale) so it drifts
//   with the crust.
//
// VERTEX DISPLACEMENT
//   Selectable (_VertexDisplacement, on by default): travelling
//   noise waves along _FlowAngle, plus swelling bubble domes in
//   Bubbly mode. Per-vertex, so it needs a subdivided mesh (a
//   vertex every 0.5-1 m where the wobble should read). On a flat
//   unsubdivided mesh (single quad, low-poly rock) turn it OFF -
//   everything else works identically. Unlike the original, whose
//   shadow caster ignored displacement, this port applies the same
//   displacement in ShadowCaster and DepthOnly so the cast shadow
//   and the Windows depth texture match the displaced surface.
//
// RENDERING / LIGHTING
//   Opaque, Queue Geometry, Cull Back, ZWrite On (original set no
//   Cull/ZWrite, so Unity defaults applied; explicit here). Inside
//   faces of open geometry will not draw. Lit by the main
//   directional only (GetMainLight with shadow coordinate replaces
//   _WorldSpaceLightPos0/_LightColor0/SHADOW_ATTENUATION - the
//   crust receives the main light's shadow, as in the original;
//   hard shadows on Quest, one cascade, 1024 map) + SH ambient
//   (SampleSH replaces ShadeSH9). Additional point/spot lights do
//   NOT light the crust and there is no lightmap/APV or reflection
//   probe response, matching the original: the emissive melt does
//   not need them, and the specular sheen is the main light only.
//   It does not emit real light into the scene - add a baked or
//   real-time orange point light above the lava if nearby objects
//   should glow (that light will not change the lava itself).
//   No Meta pass: the emissive melt does not bake into lightmaps
//   or probes. Specular sheen is strongest on the melt and
//   weaker (x0.3, high roughness) on the crust, not melt-only.
//   Casts shadows (ShadowCaster) and writes depth for the Windows
//   camera depth texture (DepthOnly). No DepthNormals pass:
//   Windows SSAO/decals get no correct normals (Quest has
//   neither). Scene fog via MixFog, as the original applied fog.
//   No _MAIN_LIGHT_SHADOWS_SCREEN variant is declared: if the
//   project enables screen-space shadows, this material falls
//   back to unshadowed crust rather than failing - Quest Forward
//   does not use them.
//
// NO GrabPass, NO Scene Color, NO Scene Depth / depth texture
// read, NO opaque texture, NO tessellation, NO scripts: opaque/
// depth screen textures are OFF on Quest in AltspaceVR and this
// shader never needed them. No Stencil block: does not write
// passthrough stencil bit 128. Safe-level BS/Mobile restriction
// applies to other players' avatars/inventory, not world scene
// materials. Stereo macros are in this .shader file, in every
// pass (Builder VR-shaders check reads it). Specular uses
// GetCameraPositionWS(); both-eyes agreement in a headset is
// unverified. Forward state: Queue Geometry, RenderType
// Opaque, no Blend state (opaque default), ZWrite On, Cull
// Back, ZTest default (LEqual), fog via MixFog in the forward
// pass only. ShadowCaster: ZWrite On, ZTest LEqual, ColorMask
// 0, Cull Back. DepthOnly: ZWrite On, ColorMask R, Cull Back,
// and it only runs when a depth-texture pass runs (Windows;
// Quest opaque/depth textures are off). No DepthNormals or
// Meta pass.
//
// COST: one opaque forward pass, no transparency/overdraw beyond
// the surface. Per pixel in Flowing/Settled at the defaults:
// 11 three-octave value-noise fbm fields (warp x2, crack field
// x2 scales, erosion, plate id, heat zone, pool, detail + 2
// bump-gradient taps = 33 vnoise / ~132 hash21) plus one grain
// vnoise (4 more hash21) and three texture samples (albedo,
// ORM, normal; albedo/normal are skipped at _DetailAmount
// exactly 0, ORM is still sampled); no triplanar (one UV or
// world-XZ projection). The supplied ORM blue channel is 0
// everywhere (metalness 0), so its specular-tint factor is 0
// with the supplied set; a replacement ORM with B > 0 would
// tint the specular toward the lava colour.
// Bubbly adds a 3x3 bubble search in fragment (and vertex when
// displacement is on). Mid-cost procedural surface: fine for a
// lake, channel or hero rock; do not cover every surface in a
// world with it. See README Performance.
//
// PERFORMANCE GATES: default look, all 31 original
// properties/ranges/defaults/modes/presets unchanged. Only
// (a) output-identical exact-zero early-outs/reuse: hue shift at
// _ColourShift 0 (the default, twice per pixel), warp at
// _WarpAmount 0, pulse sine at _PulseAmount 0, edge length at
// _EdgeCooling 0, glow exp/hue at _GlowAmount 0, specular pow at
// _Specular 0, bump-gradient fbm taps at _BumpStrength 0,
// albedo/normal samples at _DetailAmount 0 (ORM still sampled:
// its B channel tints specular regardless), shared
// (1-lavaMask)/edge-cooling/mode factors; and (b) two opt-in
// Performance toggles, both default OFF, that change the look
// when ticked: _PerfFastCracks (single-scale crack field, skips
// 1 fbm) and _PerfSkipBumpDetail (skips the 2 bump-gradient fbm
// taps; normal map still applies). Gate mechanism: both
// Performance toggles are [Toggle] Float material properties
// read as uniform branches - there is no shader_feature or
// multi_compile keyword for either, so ticking one creates no
// shader variant and both code paths stay in the compiled
// shader; the decision is uniform for the whole material and
// a GPU may skip the block, but no frame saving is guaranteed
// or measured. The exact-zero early-outs are likewise uniform
// branches, not keywords. Existing property names/types are
// unchanged, so saved material values carry over, and a
// material with no stored value for the two new toggles uses
// their shader default (off). No half-precision maths: the
// only half type is the half4 fragment return type. No
// frame-time gain is claimed: there is no measured
// before/after comparison and Quest frame time is unmeasured.
// Verification: NOT compiled in Unity 6000.3.21f1, NOT Altspace
// Builder upload-validated, NOT Quest frame-time tested.
Shader "Altspace/Lava"
{
    Properties
    {
        [Enum(Bubbly,0,Settled,1,Flowing,2)] _Mode ("Mode (Bubbly / Settled / Flowing)", Float) = 2
        _AlbedoMap ("Basalt albedo (sRGB)", 2D) = "white" {}
        _NormalMap ("Basalt normal map", 2D) = "bump" {}
        _ORMMap ("ORM packed (R=AO G=Roughness B=Metalness)", 2D) = "white" {}
        _TextureScale ("Texture scale (repeats per plate)", Range(0.1, 8)) = 2
        _NormalStrength ("Normal map strength", Range(0, 2)) = 1
        _HotColor ("Hot colour (crack core)", Color) = (1.0, 0.95, 0.62, 1)
        _MidColor ("Mid colour (molten)", Color) = (1.0, 0.42, 0.02, 1)
        _CoolColor ("Cool colour (cooling edge)", Color) = (0.45, 0.05, 0.0, 1)
        _CrustColor ("Crust tint (over albedo)", Color) = (1.0, 0.96, 0.92, 1)
        _CrustColor2 ("Crust tint 2 (plate variation)", Color) = (0.55, 0.48, 0.42, 1)
        _FlowSpeed ("Flow speed (m/s)", Range(0, 1)) = 0.12
        _FlowAngle ("Flow direction (degrees)", Range(0, 360)) = 35
        _PatternScale ("Pattern scale (plates per metre)", Range(0.1, 4)) = 0.55
        _CrustCoverage ("Crust coverage", Range(0, 1)) = 0.62
        _CrackWidth ("Crack width", Range(0.01, 0.4)) = 0.10
        _HeatIntensity ("Heat intensity (emissive)", Range(0, 4)) = 2.0
        _ColourShift ("Lava colour (sweep all colours)", Range(0, 1)) = 0
        _PulseSpeed ("Heat pulse speed", Range(0, 3)) = 0.6
        _PulseAmount ("Heat pulse amount", Range(0, 1)) = 0.25
        _WarpAmount ("Domain warp amount", Range(0, 1.5)) = 0.9
        _DetailAmount ("Crust texture amount", Range(0, 1)) = 0.9
        _EdgeCooling ("Edge cooling amount", Range(0, 1)) = 0.35
        _EdgeRadius ("Edge cooling radius (m)", Range(0.5, 50)) = 8
        _GlowAmount ("Crack glow spill on crust", Range(0, 2)) = 0.7
        _BumpStrength ("Crust bump strength", Range(0, 2)) = 0.8
        _Specular ("Molten specular sheen", Range(0, 2)) = 0.6
        [Toggle] _WorldSpace ("World-space pattern (ignore UVs)", Float) = 0
        [Toggle] _VertexDisplacement ("Vertex displacement (wobble / drift)", Float) = 1
        _DisplacementAmount ("Displacement amount (m)", Range(0, 1)) = 0.12
        _DisplacementSpeed ("Displacement speed", Range(0, 3)) = 0.5
        [Toggle] _PerfFastCracks ("Performance: fast cracks (single scale, changes look)", Float) = 0
        [Toggle] _PerfSkipBumpDetail ("Performance: skip crust bump detail (changes look)", Float) = 0
    }
    SubShader
    {
        Tags { "RenderType"="Opaque" "Queue"="Geometry" "RenderPipeline"="UniversalPipeline" }
        LOD 200
        Cull Back
        ZWrite On

        HLSLINCLUDE
        #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Core.hlsl"
        // Core in the shared include (all three passes displace the
        // same way); Lighting.hlsl is included only in the forward
        // pass below. No screen texture is read anywhere: opaque/
        // depth textures are OFF on Quest and never needed.

        TEXTURE2D(_AlbedoMap); SAMPLER(sampler_AlbedoMap);
        TEXTURE2D(_NormalMap); SAMPLER(sampler_NormalMap);
        TEXTURE2D(_ORMMap);    SAMPLER(sampler_ORMMap);

        CBUFFER_START(UnityPerMaterial)
            float _Mode;
            float _TextureScale;
            float _NormalStrength;
            float4 _HotColor;
            float4 _MidColor;
            float4 _CoolColor;
            float4 _CrustColor;
            float4 _CrustColor2;
            float _FlowSpeed;
            float _FlowAngle;
            float _PatternScale;
            float _CrustCoverage;
            float _CrackWidth;
            float _HeatIntensity;
            float _ColourShift;
            float _PulseSpeed;
            float _PulseAmount;
            float _WarpAmount;
            float _DetailAmount;
            float _EdgeCooling;
            float _EdgeRadius;
            float _GlowAmount;
            float _BumpStrength;
            float _Specular;
            float _WorldSpace;
            float _VertexDisplacement;
            float _DisplacementAmount;
            float _DisplacementSpeed;
            float _PerfFastCracks;
            float _PerfSkipBumpDetail;
        CBUFFER_END
        // Texture _ST values are deliberately not in the CBUFFER:
        // the original sampled in pattern space and ignored
        // Inspector tiling/offset, and so does this port.

        float hash21(float2 p)
        {
            p = frac(p * float2(123.34, 456.21));
            p += dot(p, p + 45.32);
            return frac(p.x * p.y);
        }

        float2 hash22(float2 p)
        {
            float n = hash21(p);
            return float2(n, hash21(p + n + 17.17));
        }

        float vnoise(float2 p)
        {
            float2 i = floor(p);
            float2 f = frac(p);
            float2 u = f * f * (3.0 - 2.0 * f);
            float a = hash21(i);
            float b = hash21(i + float2(1, 0));
            float c = hash21(i + float2(0, 1));
            float d = hash21(i + float2(1, 1));
            return lerp(lerp(a, b, u.x), lerp(c, d, u.x), u.y);
        }

        float fbm(float2 p)
        {
            float v = 0.0;
            float a = 0.5;
            for (int i = 0; i < 3; i++)
            {
                v += a * vnoise(p);
                p = p * 2.03 + 19.7;
                a *= 0.5;
            }
            return v;
        }

        // Bubbly mode: swelling bubble domes that grow, then burst
        // into a bright ring. Returns dome height 0..1; gradDir
        // points outward from the bubble centre for normal tilt.
        float bubbleDome(float2 p, float t, out float2 gradDir)
        {
            float2 ip = floor(p);
            float2 fp = frac(p);
            float best = 8.0;
            float2 bestR = float2(0, 0);
            float id = 0.0;
            for (int j = -1; j <= 1; j++)
            for (int i = -1; i <= 1; i++)
            {
                float2 g = float2(i, j);
                float2 r = g + hash22(ip + g) - fp;
                float d = dot(r, r);
                if (d < best) { best = d; bestR = r; id = hash21(ip + g); }
            }
            float dist = sqrt(best);
            float phase = frac(t * 0.07 + id);
            float grow = smoothstep(0.0, 0.7, phase)
                       * (1.0 - smoothstep(0.85, 1.0, phase));
            float radius = 0.16 + 0.30 * grow;
            float dome = smoothstep(radius, radius * 0.2, dist) * grow;
            float ring = smoothstep(0.07, 0.0, abs(dist - radius))
                       * smoothstep(0.78, 0.95, phase);
            gradDir = dist > 0.001 ? -bestR / dist : float2(0, 0);
            return saturate(dome + ring * 0.7);
        }

        // Selectable vertex displacement, shared by all passes:
        // travelling noise waves running along Flow direction, so
        // the surface wobbles and looks as though it is drifting/
        // flowing that way. Per-vertex: needs a subdivided mesh
        // (see README). Returns the displaced object-space position.
        float3 lavaDisplace(float3 positionOS, float3 normalOS, float2 uv)
        {
            if (_VertexDisplacement > 0.5 && _DisplacementAmount > 0.0)
            {
                float ang = radians(_FlowAngle);
                float2 flowDir = float2(cos(ang), sin(ang));
                float2 dp = (_WorldSpace > 0.5)
                    ? TransformObjectToWorld(positionOS).xz
                    : uv;
                float2 q = dp * _PatternScale * 1.6
                    - flowDir * (_Time.y * _DisplacementSpeed);
                float h = fbm(q) - 0.5;
                h += 0.35 * sin(dot(dp, flowDir) * 2.2
                    - _Time.y * _DisplacementSpeed * 3.0);
                float modeMul = (_Mode < 0.5) ? 1.0
                              : (_Mode < 1.5) ? 0.15 : 1.0;
                if (_Mode < 0.5) // Bubbly: domes swell out of the melt
                {
                    float2 bd;
                    h += bubbleDome(dp * _PatternScale * 1.7
                        - flowDir * (_Time.y * 0.03), _Time.y, bd) * 1.6;
                }
                positionOS += normalOS * h * _DisplacementAmount * modeMul;
            }
            return positionOS;
        }
        ENDHLSL

        Pass
        {
            Name "UniversalForward"
            Tags { "LightMode"="UniversalForward" }

            HLSLPROGRAM
            #pragma vertex vert
            #pragma fragment frag
            #pragma target 3.5
            #pragma multi_compile_instancing
            #pragma multi_compile_fog
            // Main-light shadow receiving, as the original's
            // SHADOW_ATTENUATION. No _MAIN_LIGHT_SHADOWS_SCREEN
            // variant (screen-space shadows are a Windows renderer
            // feature; Quest Forward does not use them) and no
            // soft-shadow keyword (Quest shadows are hard).
            #pragma multi_compile _ _MAIN_LIGHT_SHADOWS _MAIN_LIGHT_SHADOWS_CASCADE
            // Lighting.hlsl: GetMainLight(shadowCoord) for the sun
            // and its shadow, SampleSH() for ambient. No additional-
            // light, lightmap/APV or reflection-probe keywords:
            // none are read, matching the original.
            #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Lighting.hlsl"

            struct Attributes
            {
                float4 positionOS : POSITION;
                float3 normalOS : NORMAL;
                float4 tangentOS : TANGENT;
                float2 uv : TEXCOORD0;
                UNITY_VERTEX_INPUT_INSTANCE_ID
            };

            struct Varyings
            {
                float4 positionCS : SV_POSITION;
                float2 uv : TEXCOORD0;
                float3 positionWS : TEXCOORD1;
                float3 normalWS : TEXCOORD2;
                float4 tangentWS : TEXCOORD3;
                float3 positionOS : TEXCOORD4;
                float4 shadowCoord : TEXCOORD5;
                float fogFactor : TEXCOORD6;
                UNITY_VERTEX_INPUT_INSTANCE_ID
                UNITY_VERTEX_OUTPUT_STEREO
            };

            Varyings vert(Attributes input)
            {
                Varyings output;
                UNITY_SETUP_INSTANCE_ID(input);
                UNITY_TRANSFER_INSTANCE_ID(input, output);
                UNITY_INITIALIZE_VERTEX_OUTPUT_STEREO(output);

                float3 displacedOS = lavaDisplace(input.positionOS.xyz,
                    input.normalOS, input.uv);
                output.positionWS = TransformObjectToWorld(displacedOS);
                output.positionCS = TransformWorldToHClip(output.positionWS);
                output.uv = input.uv;
                output.normalWS = TransformObjectToWorldNormal(input.normalOS);
                // Tangent sign as authored, as the original passed
                // v.tangent.w through (mirrored-scale meshes keep
                // the original's behaviour).
                output.tangentWS = float4(
                    TransformObjectToWorldDir(input.tangentOS.xyz),
                    input.tangentOS.w);
                output.positionOS = input.positionOS.xyz;
                output.shadowCoord = TransformWorldToShadowCoord(output.positionWS);
                output.fogFactor = ComputeFogFactor(output.positionCS.z);
                return output;
            }

            // Hue rotation for the big colour slider: 0 = natural
            // lava orange, then the melt sweeps through red, purple,
            // blue, green, yellow and back to orange at 1.
            float3 hueShift(float3 col, float shift)
            {
                // Exact-zero early-out: at shift 0 (the default)
                // the rotation below returns col unchanged.
                if (shift == 0.0) return col;
                float ang = shift * 6.2831853;
                float c = cos(ang);
                float s = sin(ang);
                float3 k = float3(0.57735, 0.57735, 0.57735);
                return col * c + cross(k, col) * s
                     + k * dot(k, col) * (1.0 - c);
            }

            // Irregular crack network from ridged, domain-warped
            // noise at two scales -- deliberately NOT a Voronoi
            // cell pattern: no regular plates, no uniform crack
            // widths. Returns distance-to-channel (0 at centre).
            float crackField(float2 pw)
            {
                float r1 = 1.0 - abs(2.0 * fbm(pw * 0.85) - 1.0);
                // Opt-in Performance toggle (default off): skip
                // the finer second ridged scale. Changes the
                // crack pattern; default path is unchanged.
                if (_PerfFastCracks > 0.5)
                    return (1.0 - r1) * 0.55;
                float2 rot = float2(pw.x * 0.8 - pw.y * 0.6,
                                    pw.x * 0.6 + pw.y * 0.8);
                float r2 = 1.0 - abs(2.0 * fbm(rot * 1.9 + 13.7) - 1.0);
                float field = max(r1, r2 * 0.92);
                return (1.0 - field) * 0.55;
            }

            half4 frag(Varyings input) : SV_Target
            {
                UNITY_SETUP_INSTANCE_ID(input);
                UNITY_SETUP_STEREO_EYE_INDEX_POST_VERTEX(input);

                float t = _Time.y;
                float ang = radians(_FlowAngle);
                float2 flowDir = float2(cos(ang), sin(ang));

                // Pattern coordinates. World-space mode uses world
                // XZ in metres. UV mode uses the mesh UVs directly,
                // so author UVs at roughly 1 unit per metre (or
                // raise Pattern scale to compensate for 0..1 UVs
                // on a large mesh).
                float2 base = (_WorldSpace > 0.5) ? input.positionWS.xz : input.uv;
                // Mode factors: Bubbly (0), Settled (1), Flowing (2).
                bool isBubbly = _Mode < 0.5;
                bool isSettled = _Mode > 0.5 && _Mode < 1.5;
                float flowMul = isBubbly ? 0.25 : isSettled ? 0.05 : 1.0;
                float coverageEff = saturate(_CrustCoverage
                    + (isBubbly ? -0.12 : isSettled ? 0.18 : 0.0));
                float pulseMul = isSettled ? 0.3 : 1.0;
                float heatMul = isSettled ? 0.85 : 1.0;
                float2 p = base * _PatternScale
                    - flowDir * (t * _FlowSpeed * flowMul * _PatternScale);

                // Domain warp so plate borders wander like cooling
                // skin being dragged by the flow underneath.
                // Exact-zero early-out: at _WarpAmount 0 the warp
                // term is multiplied by 0, so pw == p.
                float2 pw = p;
                if (_WarpAmount != 0.0)
                {
                    float2 warp = float2(
                        fbm(p * 0.55 + float2(0.0, t * 0.015)),
                        fbm(p * 0.55 + float2(31.4, 17.2) - float2(0.0, t * 0.012)));
                    pw = p + (warp - 0.5) * 2.0 * _WarpAmount;
                }

                float crackDist = crackField(pw);
                // Non-uniform width: erode the channel edges with
                // noise so cracks pinch shut in places and gape in
                // others.
                crackDist += (fbm(pw * 3.1 + 5.2) - 0.5) * 0.09;
                float plateId = fbm(pw * 0.45 + 3.1); // tint/pulse variation

                // Low-frequency heat zones: open pools where hot,
                // hairline seams where the crust has closed over.
                float heatZone = smoothstep(0.38, 0.78, fbm(pw * 0.32 + 7.3));
                float cw = _CrackWidth * (1.6 - 1.25 * coverageEff)
                         * (0.35 + 1.9 * heatZone);
                float lavaMask = 1.0 - smoothstep(cw, cw + 0.10, crackDist);
                // Open molten pools inside the hottest zones.
                float pool = smoothstep(0.60, 0.80, fbm(pw * 0.28 + 21.4));
                lavaMask = saturate(lavaMask + pool * heatZone * 0.85);
                float core = 1.0 - smoothstep(0.0, max(cw, 0.001), crackDist);
                float bubble = 0.0;
                float2 bubbleDir = float2(0, 0);
                if (isBubbly) // Bubbly
                {
                    bubble = bubbleDome(pw * 1.7 - flowDir * (t * 0.03), t, bubbleDir);
                    lavaMask = saturate(lavaMask + bubble * 0.3);
                    core = saturate(core + bubble * 0.45);
                }

                // Temperature: hottest at crack cores inside heat
                // zones.
                // Exact-zero early-outs: pulse is exactly 1 at
                // _PulseAmount 0; edge cooling factor is exactly
                // 1 at _EdgeCooling 0 (length/smoothstep skipped).
                float pulse = (_PulseAmount == 0.0) ? 1.0
                    : 1.0 + _PulseAmount * pulseMul * 0.5 *
                    sin(t * _PulseSpeed * 6.2831 + plateId * 40.0 + heatZone * 9.0);
                float edgeCoolFactor = 1.0;
                if (_EdgeCooling != 0.0)
                {
                    float edge = smoothstep(_EdgeRadius * 0.45, _EdgeRadius,
                        length(input.positionOS.xz));
                    edgeCoolFactor = 1.0 - _EdgeCooling * edge;
                }
                float temp = pow(core, 1.4) * (0.45 + 0.75 * heatZone) * pulse;
                temp *= edgeCoolFactor;
                temp = saturate(temp);

                // Emissive ramp: cool red -> molten orange ->
                // white-hot.
                float3 lavaCol = lerp(_CoolColor.rgb, _MidColor.rgb,
                    smoothstep(0.0, 0.45, temp));
                lavaCol = lerp(lavaCol, _HotColor.rgb,
                    smoothstep(0.45, 0.95, temp));
                lavaCol = hueShift(lavaCol, _ColourShift);
                float3 emissive = lavaCol * _HeatIntensity * heatMul * (0.35 + temp);

                // Crust: basalt detail + per-plate variation.
                float detail = fbm(pw * 6.0);
                float grain = vnoise(pw * 26.0);
                // PBR basalt texture set, tiled in pattern space so
                // it drifts with the crust. ORM: R=AO, G=Roughness,
                // B=Metal.
                float2 texUV = pw * _TextureScale;
                // Exact-zero early-out: at _DetailAmount 0 the
                // albedo is blended out by lerp(...,0) below, so
                // sampling it cannot change the output. ORM is
                // still sampled: orm.b tints the specular sheen
                // regardless of _DetailAmount. The branch is on a
                // uniform material property.
                float3 albedo = float3(0, 0, 0);
                if (_DetailAmount != 0.0)
                    albedo = SAMPLE_TEXTURE2D(_AlbedoMap, sampler_AlbedoMap, texUV).rgb;
                float3 orm = SAMPLE_TEXTURE2D(_ORMMap, sampler_ORMMap, texUV).rgb;
                float3 tint = lerp(_CrustColor.rgb, _CrustColor2.rgb,
                    saturate(plateId * 0.8 + detail * 0.35));
                float3 textured = albedo * tint * 1.7;
                float3 flatCol = tint * 0.10
                    * (0.72 + 0.55 * detail + 0.18 * grain);
                float3 crustCol = lerp(flatCol, textured, _DetailAmount);
                // Dark scorch right beside the cracks.
                crustCol *= 0.45 + 0.55 * smoothstep(0.0, 0.22, crackDist);

                // Bump the crust normal with the detail gradient.
                // Skipped when it cannot affect the output
                // (_BumpStrength exactly 0) or when the opt-in
                // Performance toggle is ticked (default off;
                // changes the crust relief, normal map remains).
                float e = 0.06;
                float hx = 0.0;
                float hy = 0.0;
                if (_BumpStrength != 0.0 && _PerfSkipBumpDetail <= 0.5)
                {
                    hx = fbm((pw + float2(e, 0)) * 6.0) - detail;
                    hy = fbm((pw + float2(0, e)) * 6.0) - detail;
                }
                float oneMinusLavaMask = 1.0 - lavaMask;
                float3 n = normalize(input.normalWS);
                float3 tang = normalize(cross(float3(0, 1, 0), n) + 0.0001);
                float3 bitang = cross(n, tang);
                float3 bumped = normalize(n
                    - (tang * hx + bitang * hy) * _BumpStrength * 2.2
                      * oneMinusLavaMask);
                // Normal-mapped basalt detail on the cooled crust.
                // Exact-zero early-out: at _DetailAmount 0 the
                // blend factor below is 0, so the sampled normal
                // cannot change the output (uniform branch).
                float3 tn = float3(0, 0, 1);
                if (_DetailAmount != 0.0)
                    tn = UnpackNormal(SAMPLE_TEXTURE2D(_NormalMap, sampler_NormalMap, texUV));
                float3 wTang = normalize(input.tangentWS.xyz);
                float3 wBitan = cross(n, wTang) * input.tangentWS.w;
                float3 mapN = normalize(wTang * tn.x * _NormalStrength
                    + wBitan * tn.y * _NormalStrength + n * tn.z);
                bumped = normalize(lerp(bumped, mapN,
                    _DetailAmount * oneMinusLavaMask));
                // Bubble dome tilt in Bubbly mode.
                if (bubble > 0.0)
                    bumped = normalize(bumped
                        + (tang * bubbleDir.x + bitang * bubbleDir.y)
                          * bubble * 0.7);

                // Main directional light + ambient, shadowed.
                // Guarded zero-sun when the scene has no main light
                // (ambient + emissive remain, as the original's
                // ambient-only crust did).
                Light mainLight = GetMainLight(input.shadowCoord);
                float sunLen = length(mainLight.direction);
                float3 lightDir = sunLen > 0.0001
                    ? mainLight.direction / sunLen : float3(0, 1, 0);
                float3 lightCol = sunLen > 0.0001
                    ? mainLight.color : float3(0, 0, 0);
                float atten = mainLight.shadowAttenuation;
                float ndl = saturate(dot(bumped, lightDir));
                float3 ambient = SampleSH(bumped);
                float ao = lerp(1.0, orm.r, _DetailAmount);
                float3 crustLit = crustCol * ao *
                    (ambient + lightCol * ndl * atten);

                // Warm bounce: crack glow spilling onto nearby crust.
                // Exact-zero early-out at _GlowAmount 0.
                if (_GlowAmount != 0.0)
                {
                    float glow = exp(-crackDist * 5.5) * _GlowAmount
                               * (0.35 + 0.65 * heatZone) * pulse;
                    crustLit += hueShift(_MidColor.rgb, _ColourShift) * glow * 0.45
                              * edgeCoolFactor;
                }

                // Specular sheen: strongest on the melt, weaker
                // on the crust (x0.3 factor, high roughness).
                float3 viewDir = normalize(GetCameraPositionWS() - input.positionWS);
                float3 halfDir = normalize(lightDir + viewDir);
                // Roughness: ORM G on the crust, near-mirror on melt.
                float roughness = lerp(lerp(0.9, orm.g, _DetailAmount),
                    0.15, lavaMask);
                float specPow = lerp(90.0, 8.0, roughness);
                // Exact-zero early-out at _Specular 0.
                float spec = (_Specular == 0.0) ? 0.0
                    : pow(saturate(dot(bumped, halfDir)), specPow)
                           * _Specular * (1.0 - roughness)
                           * lerp(0.3, 1.0, lavaMask);

                float3 col = lerp(crustLit, emissive, lavaMask);
                if (_Specular != 0.0)
                    col += spec * lightCol
                         * lerp(float3(1,1,1), lavaCol, orm.b);

                col = MixFog(col, input.fogFactor);
                return half4(col, 1.0);
            }
            ENDHLSL
        }

        // Shadow casting so a lava channel / crust rock can cast.
        // Same vertex displacement as the forward pass (the
        // original's caster did not displace - stated deviation).
        Pass
        {
            Name "ShadowCaster"
            Tags { "LightMode"="ShadowCaster" }
            ZWrite On
            ZTest LEqual
            ColorMask 0
            Cull Back

            HLSLPROGRAM
            #pragma vertex vert
            #pragma fragment frag
            #pragma target 3.5
            #pragma multi_compile_instancing
            #pragma multi_compile_vertex _ _CASTING_PUNCTUAL_LIGHT_SHADOW
            #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Shadows.hlsl"

            struct Attributes
            {
                float4 positionOS : POSITION;
                float3 normalOS : NORMAL;
                float2 uv : TEXCOORD0;
                UNITY_VERTEX_INPUT_INSTANCE_ID
            };

            struct Varyings
            {
                float4 positionCS : SV_POSITION;
                UNITY_VERTEX_INPUT_INSTANCE_ID
                UNITY_VERTEX_OUTPUT_STEREO
            };

            Varyings vert(Attributes input)
            {
                Varyings output;
                UNITY_SETUP_INSTANCE_ID(input);
                UNITY_TRANSFER_INSTANCE_ID(input, output);
                UNITY_INITIALIZE_VERTEX_OUTPUT_STEREO(output);
                float3 displacedOS = lavaDisplace(input.positionOS.xyz,
                    input.normalOS, input.uv);
                float3 positionWS = TransformObjectToWorld(displacedOS);
                float3 normalWS = TransformObjectToWorldNormal(input.normalOS);
                output.positionCS = GetShadowPositionHClip(positionWS, normalWS);
                return output;
            }

            half4 frag(Varyings input) : SV_Target
            {
                UNITY_SETUP_INSTANCE_ID(input);
                UNITY_SETUP_STEREO_EYE_INDEX_POST_VERTEX(input);
                return 0;
            }
            ENDHLSL
        }

        // Camera depth texture on Windows (Quest opaque/depth OFF,
        // so unused there). This shader never reads the depth
        // texture. Same vertex displacement as the forward pass.
        Pass
        {
            Name "DepthOnly"
            Tags { "LightMode"="DepthOnly" }
            ZWrite On
            ColorMask R
            Cull Back

            HLSLPROGRAM
            #pragma vertex vert
            #pragma fragment frag
            #pragma target 3.5
            #pragma multi_compile_instancing

            struct Attributes
            {
                float4 positionOS : POSITION;
                float3 normalOS : NORMAL;
                float2 uv : TEXCOORD0;
                UNITY_VERTEX_INPUT_INSTANCE_ID
            };

            struct Varyings
            {
                float4 positionCS : SV_POSITION;
                UNITY_VERTEX_INPUT_INSTANCE_ID
                UNITY_VERTEX_OUTPUT_STEREO
            };

            Varyings vert(Attributes input)
            {
                Varyings output;
                UNITY_SETUP_INSTANCE_ID(input);
                UNITY_TRANSFER_INSTANCE_ID(input, output);
                UNITY_INITIALIZE_VERTEX_OUTPUT_STEREO(output);
                float3 displacedOS = lavaDisplace(input.positionOS.xyz,
                    input.normalOS, input.uv);
                output.positionCS = TransformObjectToHClip(displacedOS);
                return output;
            }

            half4 frag(Varyings input) : SV_Target
            {
                UNITY_SETUP_INSTANCE_ID(input);
                UNITY_SETUP_STEREO_EYE_INDEX_POST_VERTEX(input);
                return 0;
            }
            ENDHLSL
        }
    }
    FallBack Off
}
