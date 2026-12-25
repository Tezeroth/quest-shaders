// LavaQuest.shader
// Flowing molten rock with a glowing, cracking crust for VRChat on
// standalone Quest. Unity 2022.3.22f1, Built-in Render Pipeline (BIRP),
// VRChat Worlds SDK 3.10.6.
// Modes: Bubbly / Settled / Flowing. PBR basalt texture set (albedo,
// normal, ORM-packed) included in the download.
// NOT drop-in URP/HDRP. No GrabPass, no depth texture, no tessellation,
// no scripts. One forward pass plus a shadow-caster pass, fog supported.
//
// Technique: domain-warped ridged-noise crack channels at two scales
// (deliberately not a Voronoi cell pattern); cracks widen inside
// low-frequency
// "heat zones" so open molten pools form where it is hottest and thin
// glowing seams where the crust has mostly closed. Temperature drives a
// cool -> mid -> hot emissive ramp, pulses slowly, and cools toward the
// edge of the object. Crust plates get procedural basalt detail, a
// noise-gradient bump, one directional light + ambient, warm bounce
// glow spilling from the cracks, and a specular sheen on the melt.
//
// Optimisation pass (2026-12-17): identical-output exact-zero gates
// only -- a feature set to exactly 0 (warp, pulse, edge cooling,
// crust texture, bump, glow, specular) and the colour sweep at its
// default 0 now skip work whose result was multiplied by that 0 or
// returned unchanged. No property, range, default or precision
// changed; no half precision added; no keywords, so saved materials
// keep their values. Unity compile / Quest frame time unverified.
//
// Seam repair (2026-12-24, v8): a single straight seam line was
// reported on a phone (Galaxy A52, Forge Channel preset) crossing
// the lava in plane space. Measurement of the owner's screenshots
// found one line only (cross-line difference 34 vs a 9 median,
// z ~ 5), at 28 degrees from vertical on screen -- not a repeating
// texture grid, not a screen-axis compositor tile, and not a mesh
// diagonal (the preview is a single fullscreen triangle with no
// varyings, and this shader's displacement is a pure function of
// position, so shared vertices always agree). The one straight
// discontinuity in plane space in this shader is the pattern
// coordinate wrap: p jumps by exactly -100 across one world-space
// line, pw and texUV jump with it, and while every field value is
// periodic across that jump, the texture coordinates' screen-space
// derivatives spike there, so hardware mip selection draws the
// line. Fix: the three basalt textures are now sampled with
// tex2Dgrad, with gradients taken from pwC -- the same warped
// pattern coordinate rebuilt WITHOUT the wrap (unwrapped flow
// coordinate plus the warp offset) -- so filtering is smooth
// across the wrap line while values, tiling and bounded inputs
// are unchanged. The web preview uses textureGrad identically.
// No property, range, default or preset changed. Rollback point
// (v7, pre-repair): LavaQuest.shader 27,707 bytes, SHA-256
// 51e40cde3d4629257cc5dc413ab29290afe3ece9df70d0c2e7987bda97024283;
// index.html 92,326 bytes, SHA-256
// 1c2711d0c167273d9fce379f89bd0bc9359219ff66d19ec0368c4d0c2e04d6a1.
// The pre-tiling-fix rollback (v6) is recorded in the v7 report.
// Accuracy pass: the Edge cooling radius label now says local units,
// because the code measures local XZ, not world metres; header text
// only otherwise. No code, property name, range or default changed.
//
// Tiling fix (2026-12-24): the value noise is now exactly periodic at
// a 100-unit pattern period. Lattice indices wrap modulo each
// octave's period, every FBM octave is rotated as it scales x2
// (0 / +/-36.87 / +/-53.13 degrees -- rational rotations, cos/sin from
// 3-4-5 triangles, so the rotated lattice still wraps exactly), and
// interpolation is quintic instead of cubic smoothstep, so noise
// cells no longer read as axis-aligned square plateaus. Pattern
// coordinates are wrapped into the period and flow / warp / pulse
// time is wrapped with frac, so hash inputs stay bounded at any
// world size and any run time. Heat zone / pool scales 0.32 / 0.28
// became 0.30 / 0.30 so every noise period is a whole number of
// lattice cells. All position / UV / noise / time maths is float
// (fixed only on colour values, as before). The web preview uses
// identical noise code. No property, range or default changed.
Shader "Quest/Lava"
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
        _EdgeRadius ("Edge cooling radius (local units)", Range(0.5, 50)) = 8
        _GlowAmount ("Crack glow spill on crust", Range(0, 2)) = 0.7
        _BumpStrength ("Crust bump strength", Range(0, 2)) = 0.8
        _Specular ("Molten specular sheen", Range(0, 2)) = 0.6
        [Toggle] _WorldSpace ("World-space pattern (ignore UVs)", Float) = 0
        [Toggle] _VertexDisplacement ("Vertex displacement (wobble / drift)", Float) = 1
        _DisplacementAmount ("Displacement amount (m)", Range(0, 1)) = 0.12
        _DisplacementSpeed ("Displacement speed", Range(0, 3)) = 0.5
    }
    SubShader
    {
        Tags { "RenderType" = "Opaque" "Queue" = "Geometry" }
        LOD 200

        Pass
        {
            Name "FORWARD"
            Tags { "LightMode" = "ForwardBase" }

            CGPROGRAM
            #pragma vertex vert
            #pragma fragment frag
            #pragma multi_compile_fwdbase
            #pragma multi_compile_fog
            #pragma target 3.0
            #include "UnityCG.cginc"
            #include "Lighting.cginc"
            #include "AutoLight.cginc"

            float _Mode;
            sampler2D _AlbedoMap;
            sampler2D _NormalMap;
            sampler2D _ORMMap;
            float _TextureScale;
            float _NormalStrength;
            fixed4 _HotColor;
            fixed4 _MidColor;
            fixed4 _CoolColor;
            fixed4 _CrustColor;
            fixed4 _CrustColor2;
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

            struct appdata
            {
                float4 vertex : POSITION;
                float3 normal : NORMAL;
                float4 tangent : TANGENT;
                float2 uv : TEXCOORD0;
            };

            struct v2f
            {
                float4 pos : SV_POSITION;
                float2 uv : TEXCOORD0;
                float3 worldPos : TEXCOORD1;
                float3 worldNormal : TEXCOORD2;
                float4 worldTangent : TEXCOORD6;
                float3 localPos : TEXCOORD3;
                UNITY_FOG_COORDS(4)
                SHADOW_COORDS(5)
            };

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

            // Periodic value noise (tiling fix 2026-12-24): lattice
            // indices wrap modulo per, so the noise is exactly
            // periodic with period per in its input, and hash inputs
            // stay below per however large the input coordinates get.
            // Quintic interpolation: no flat plateau at cell corners.
            float2 wrapPer(float2 x, float per)
            {
                return x - per * floor(x / per);
            }

            float wrapPer1(float x, float per)
            {
                return x - per * floor(x / per);
            }

            float vnoisePer(float2 p, float per)
            {
                float2 i = floor(p);
                float2 f = frac(p);
                float2 u = f * f * f * (f * (f * 6.0 - 15.0) + 10.0);
                float a = hash21(wrapPer(i, per));
                float b = hash21(wrapPer(i + float2(1, 0), per));
                float c = hash21(wrapPer(i + float2(0, 1), per));
                float d = hash21(wrapPer(i + float2(1, 1), per));
                return lerp(lerp(a, b, u.x), lerp(c, d, u.x), u.y);
            }

            // Octave rotations: 0, +/-36.87 and +/-53.13 degrees.
            // cos/sin are 4/5, 3/5 (3-4-5 triangles), so a shift of
            // one full period in the unrotated frame lands exactly on
            // the rotated lattice when indices wrap at per*scale/5 --
            // the rotation breaks the shared axis-aligned lattice
            // without breaking exact periodicity.
            float2x2 rotMat(int idx)
            {
                if (idx == 1) return float2x2(0.8, -0.6, 0.6, 0.8);
                if (idx == 2) return float2x2(0.6, -0.8, 0.8, 0.6);
                if (idx == 3) return float2x2(0.8, 0.6, -0.6, 0.8);
                if (idx == 4) return float2x2(0.6, 0.8, -0.8, 0.6);
                return float2x2(1, 0, 0, 1);
            }

            // Periodic FBM: exactly per-periodic in x. per must be a
            // multiple of 5 so every octave's wrap modulus is a whole
            // number of lattice cells. phase rotates which octave
            // gets which orientation, decorrelating call sites.
            float fbmPer(float2 x, float per, int phase)
            {
                float v = 0.0;
                float a = 0.5;
                float sc = 1.0;
                for (int j = 0; j < 3; j++)
                {
                    int idx = (phase + j) % 5;
                    float mp = (idx == 0) ? per * sc : per * sc / 5.0;
                    v += a * vnoisePer(mul(rotMat(idx), x * sc)
                        + (float)j * 19.7, mp);
                    sc *= 2.0;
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
                    // Cell indices wrap at the bubble period (170 =
                    // 1.7 * the 100-unit pattern period) so the dome
                    // field tiles with the pattern and hashes stay
                    // bounded.
                    float2 h = hash22(wrapPer(ip + g, 170.0));
                    float2 r = g + h - fp;
                    float d = dot(r, r);
                    // id was hash21(ip + g), which is h.x by
                    // construction -- reuse it instead of rehashing.
                    if (d < best) { best = d; bestR = r; id = h.x; }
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

            v2f vert(appdata v)
            {
                v2f o;
                // Selectable vertex displacement: travelling noise waves
                // running along Flow direction, so the surface wobbles
                // and looks as though it is drifting/flowing that way.
                // Per-vertex: needs a subdivided mesh (see README).
                if (_VertexDisplacement > 0.5 && _DisplacementAmount > 0.0)
                {
                    float ang = radians(_FlowAngle);
                    float2 flowDir = float2(cos(ang), sin(ang));
                    float2 dp = (_WorldSpace > 0.5)
                        ? mul(unity_ObjectToWorld, v.vertex).xz
                        : v.uv;
                    float2 q = wrapPer(dp * _PatternScale * 1.6
                        - flowDir * (_Time.y * _DisplacementSpeed), 160.0);
                    float h = fbmPer(q, 160.0, 0) - 0.5;
                    h += 0.35 * sin(6.2831853 * frac(dot(dp, flowDir)
                        * 0.3501409 - _Time.y * _DisplacementSpeed
                        * 0.4774648));
                    float modeMul = (_Mode < 0.5) ? 1.0
                                  : (_Mode < 1.5) ? 0.15 : 1.0;
                    if (_Mode < 0.5) // Bubbly: domes swell out of the melt
                    {
                        float2 bd;
                        h += bubbleDome(wrapPer(dp * _PatternScale * 1.7
                            - flowDir * (_Time.y * 0.03), 170.0),
                            _Time.y, bd) * 1.6;
                    }
                    v.vertex.xyz += v.normal * h * _DisplacementAmount * modeMul;
                }
                o.pos = UnityObjectToClipPos(v.vertex);
                o.uv = v.uv;
                o.worldPos = mul(unity_ObjectToWorld, v.vertex).xyz;
                o.worldNormal = UnityObjectToWorldNormal(v.normal);
                o.worldTangent = float4(UnityObjectToWorldDir(v.tangent.xyz), v.tangent.w);
                o.localPos = v.vertex.xyz;
                UNITY_TRANSFER_FOG(o, o.pos);
                TRANSFER_SHADOW(o);
                return o;
            }

            // Hue rotation for the big colour slider: 0 = natural lava
            // orange, then the melt sweeps through red, purple, blue,
            // green, yellow and back to orange at 1.
            float3 hueShift(float3 col, float shift)
            {
                // At shift exactly 0 (the default) the rotation below
                // is the identity: cos = 1, sin = 0, col returned
                // unchanged. Skip it.
                if (shift == 0.0) return col;
                float ang = shift * 6.2831853;
                float c = cos(ang);
                float s = sin(ang);
                float3 k = float3(0.57735, 0.57735, 0.57735);
                return col * c + cross(k, col) * s
                     + k * dot(k, col) * (1.0 - c);
            }

            // Irregular crack network from ridged, domain-warped noise
            // at two scales -- deliberately NOT a Voronoi cell pattern:
            // no regular plates, no uniform crack widths. Returns
            // distance-to-channel (0 at the channel centre).
            float crackField(float2 pw)
            {
                float r1 = 1.0 - abs(2.0 * fbmPer(pw * 0.85, 85.0, 0) - 1.0);
                // Second scale at a different octave-rotation phase
                // instead of the old fixed coordinate rotation, so
                // both scales stay exactly periodic at the pattern
                // period (a rotated input would not).
                float r2 = 1.0 - abs(2.0 * fbmPer(pw * 1.9 + 13.7, 190.0, 1) - 1.0);
                float field = max(r1, r2 * 0.92);
                return (1.0 - field) * 0.55;
            }

            fixed4 frag(v2f i) : SV_Target
            {
                float t = _Time.y;
                float ang = radians(_FlowAngle);
                float2 flowDir = float2(cos(ang), sin(ang));

                // Pattern coordinates. World-space mode uses world XZ in
                // metres. UV mode uses the mesh UVs directly, so author
                // UVs at roughly 1 unit per metre (or raise Pattern
                // scale to compensate for 0..1 UVs on a large mesh).
                float2 base = (_WorldSpace > 0.5) ? i.worldPos.xz : i.uv;
                // Mode factors: Bubbly (0), Settled (1), Flowing (2).
                float flowMul = (_Mode < 0.5) ? 0.25 : (_Mode < 1.5) ? 0.05 : 1.0;
                float coverageEff = saturate(_CrustCoverage
                    + ((_Mode < 0.5) ? -0.12 : (_Mode < 1.5) ? 0.18 : 0.0));
                float pulseMul = (_Mode < 1.5 && _Mode > 0.5) ? 0.3 : 1.0;
                float heatMul = (_Mode < 1.5 && _Mode > 0.5) ? 0.85 : 1.0;
                // Wrapped into the 100-unit pattern period: the
                // whole field below is exactly periodic there, so
                // this wrap is seamless and keeps every noise input
                // bounded however far the flow has run. pRaw keeps
                // the same coordinate WITHOUT the wrap; it rebuilds
                // the continuous pattern coordinate (pwC, below)
                // whose derivatives drive texture filtering, so
                // the wrap jump cannot spike the mip level along
                // the wrap line (v8 seam repair, see header).
                float2 pRaw = base * _PatternScale
                    - flowDir * (t * _FlowSpeed * flowMul * _PatternScale);
                float2 p = wrapPer(pRaw, 100.0);

                // Domain warp so plate borders wander like cooling skin
                // being dragged by the flow underneath.
                // Warp amount exactly 0: pw was p + (warp - 0.5) * 0,
                // so skip both warp FBMs and use p directly.
                float2 pw = p;
                if (_WarpAmount != 0.0)
                {
                    float2 warp = float2(
                        fbmPer(p * 0.55 + float2(0.0, wrapPer1(t * 0.015, 55.0)), 55.0, 0),
                        fbmPer(p * 0.55 + float2(31.4, 17.2) - float2(0.0, wrapPer1(t * 0.012, 55.0)), 55.0, 0));
                    pw = p + (warp - 0.5) * 2.0 * _WarpAmount;
                }

                // Continuous twin of pw: unwrapped coordinate plus
                // the same warp offset (pw - p). Identical pattern
                // position to pw everywhere, but with no -100 jump
                // at the wrap line, so its screen-space derivatives
                // are smooth there. Used only for texture gradients.
                float2 pwC = pRaw + (pw - p);

                float crackDist = crackField(pw);
                // Non-uniform width: erode the channel edges with noise
                // so cracks pinch shut in places and gape in others.
                crackDist += (fbmPer(pw * 3.1 + 5.2, 310.0, 2) - 0.5) * 0.09;
                float plateId = fbmPer(pw * 0.45 + 3.1, 45.0, 3); // tint/pulse variation

                // Low-frequency heat zones: open pools where hot,
                // hairline seams where the crust has closed over.
                // (Scale 0.30, was 0.32, so the period is a whole
                // number of lattice cells -- see the tiling note.)
                float heatZone = smoothstep(0.38, 0.78, fbmPer(pw * 0.30 + 7.3, 30.0, 4));
                float cw = _CrackWidth * (1.6 - 1.25 * coverageEff)
                         * (0.35 + 1.9 * heatZone);
                float lavaMask = 1.0 - smoothstep(cw, cw + 0.10, crackDist);
                // Open molten pools inside the hottest zones.
                // (Scale 0.30, was 0.28, same reason as heat zones.)
                float pool = smoothstep(0.60, 0.80, fbmPer(pw * 0.30 + 21.4, 30.0, 0));
                lavaMask = saturate(lavaMask + pool * heatZone * 0.85);
                float core = 1.0 - smoothstep(0.0, max(cw, 0.001), crackDist);
                float bubble = 0.0;
                float2 bubbleDir = float2(0, 0);
                if (_Mode < 0.5) // Bubbly
                {
                    bubble = bubbleDome(wrapPer(pw * 1.7 - flowDir * (t * 0.03), 170.0), t, bubbleDir);
                    lavaMask = saturate(lavaMask + bubble * 0.3);
                    core = saturate(core + bubble * 0.45);
                }

                // Temperature: hottest at crack cores inside heat zones.
                // Pulse amount exactly 0: pulse was 1 + 0 * sin(...).
                float pulse = 1.0;
                if (_PulseAmount != 0.0)
                    pulse = 1.0 + _PulseAmount * pulseMul * 0.5 *
                        sin(6.2831853 * frac(t * _PulseSpeed) + plateId * 40.0 + heatZone * 9.0);
                // Edge cooling exactly 0: both uses below multiplied
                // edge by _EdgeCooling, so edge = 0 is identical.
                float edge = 0.0;
                if (_EdgeCooling != 0.0)
                    edge = smoothstep(_EdgeRadius * 0.45, _EdgeRadius,
                        length(i.localPos.xz));
                float temp = pow(core, 1.4) * (0.45 + 0.75 * heatZone) * pulse;
                temp *= 1.0 - _EdgeCooling * edge;
                temp = saturate(temp);

                // Emissive ramp: cool red -> molten orange -> white-hot.
                float3 lavaCol = lerp(_CoolColor.rgb, _MidColor.rgb,
                    smoothstep(0.0, 0.45, temp));
                lavaCol = lerp(lavaCol, _HotColor.rgb,
                    smoothstep(0.45, 0.95, temp));
                lavaCol = hueShift(lavaCol, _ColourShift);
                float3 emissive = lavaCol * _HeatIntensity * heatMul * (0.35 + temp);

                // Crust: basalt detail + per-plate variation.
                float detail = fbmPer(pw * 6.0, 600.0, 1);
                // Grain only feeds the flat colour, which the texture
                // blend below discards entirely at amount exactly 1.
                // Its coordinate wraps at 10 pattern units (a whole
                // sub-period of 100) so its lattice stays small.
                float grain = 0.0;
                if (_DetailAmount != 1.0) grain = vnoisePer(wrapPer(pw, 10.0) * 26.0, 260.0);
                // PBR basalt texture set, tiled in pattern space so it
                // drifts with the crust. ORM: R=AO, G=Roughness, B=Metal.
                float2 texUV = pw * _TextureScale;
                // Explicit gradients from the continuous coordinate
                // (v8 seam repair): implicit derivatives of texUV
                // spike where pw jumps at the pattern wrap, which
                // made hardware mip selection draw a straight seam
                // line across the surface on a phone GPU.
                float2 texDx = ddx(pwC) * _TextureScale;
                float2 texDy = ddy(pwC) * _TextureScale;
                // Crust texture amount exactly 0: albedo only fed the
                // textured colour the blend discards, so skip the
                // sample. ORM also tints the specular (orm.b), so it
                // is only skipped when specular is exactly 0 too;
                // the stand-in values reproduce ao = 1 and the 0.9
                // roughness the blend produced at amount 0.
                float3 albedo = float3(0.0, 0.0, 0.0);
                if (_DetailAmount != 0.0)
                    albedo = tex2Dgrad(_AlbedoMap, texUV, texDx, texDy).rgb;
                float3 orm = float3(1.0, 0.9, 0.0);
                if (_DetailAmount != 0.0 || _Specular != 0.0)
                    orm = tex2Dgrad(_ORMMap, texUV, texDx, texDy).rgb;
                float3 tint = lerp(_CrustColor.rgb, _CrustColor2.rgb,
                    saturate(plateId * 0.8 + detail * 0.35));
                float3 textured = albedo * tint * 1.7;
                float3 flatCol = tint * 0.10
                    * (0.72 + 0.55 * detail + 0.18 * grain);
                float3 crustCol = lerp(flatCol, textured, _DetailAmount);
                // Dark scorch right beside the cracks.
                crustCol *= 0.45 + 0.55 * smoothstep(0.0, 0.22, crackDist);

                // Bump the crust normal with the detail gradient.
                // Bump strength exactly 0: the perturbation term was
                // multiplied by 0, so skip both gradient FBMs.
                float3 n = normalize(i.worldNormal);
                float3 tang = normalize(cross(float3(0, 1, 0), n) + 0.0001);
                float3 bitang = cross(n, tang);
                float3 bumped = normalize(n);
                if (_BumpStrength != 0.0)
                {
                    float e = 0.06;
                    float hx = fbmPer((pw + float2(e, 0)) * 6.0, 600.0, 1) - detail;
                    float hy = fbmPer((pw + float2(0, e)) * 6.0, 600.0, 1) - detail;
                    bumped = normalize(n
                        - (tang * hx + bitang * hy) * _BumpStrength * 2.2
                          * (1.0 - lavaMask));
                }
                // Normal-mapped basalt detail on the cooled crust.
                // Texture amount exactly 0: the blend factor below
                // was 0, so skip the normal sample and map normal.
                if (_DetailAmount != 0.0)
                {
                    float3 tn = UnpackNormal(tex2Dgrad(_NormalMap, texUV, texDx, texDy));
                    float3 wTang = normalize(i.worldTangent.xyz);
                    float3 wBitan = cross(n, wTang) * i.worldTangent.w;
                    float3 mapN = normalize(wTang * tn.x * _NormalStrength
                        + wBitan * tn.y * _NormalStrength + n * tn.z);
                    bumped = normalize(lerp(bumped, mapN,
                        _DetailAmount * (1.0 - lavaMask)));
                }
                // Bubble dome tilt in Bubbly mode.
                if (bubble > 0.0)
                    bumped = normalize(bumped
                        + (tang * bubbleDir.x + bitang * bubbleDir.y)
                          * bubble * 0.7);

                // One directional light + ambient, shadowed.
                float3 lightDir = normalize(_WorldSpaceLightPos0.xyz);
                float atten = SHADOW_ATTENUATION(i);
                float ndl = saturate(dot(bumped, lightDir));
                float3 ambient = ShadeSH9(float4(bumped, 1.0));
                float ao = lerp(1.0, orm.r, _DetailAmount);
                float3 crustLit = crustCol * ao *
                    (ambient + _LightColor0.rgb * ndl * atten);

                // Warm bounce: crack glow spilling onto nearby crust.
                // Glow amount exactly 0: the whole term was 0.
                if (_GlowAmount != 0.0)
                {
                    float glow = exp(-crackDist * 5.5) * _GlowAmount
                               * (0.35 + 0.65 * heatZone) * pulse;
                    crustLit += hueShift(_MidColor.rgb, _ColourShift) * glow * 0.45
                              * (1.0 - _EdgeCooling * edge);
                }

                // Specular sheen on the molten surface only.
                // Sheen exactly 0: spec was pow(...) * 0, so skip the
                // view/half vectors, roughness and the pow.
                float spec = 0.0;
                if (_Specular != 0.0)
                {
                    float3 viewDir = normalize(_WorldSpaceCameraPos - i.worldPos);
                    float3 halfDir = normalize(lightDir + viewDir);
                    // Roughness: ORM G on the crust, near-mirror on the melt.
                    float roughness = lerp(lerp(0.9, orm.g, _DetailAmount),
                        0.15, lavaMask);
                    float specPow = lerp(90.0, 8.0, roughness);
                    spec = pow(saturate(dot(bumped, halfDir)), specPow)
                               * _Specular * (1.0 - roughness)
                               * lerp(0.3, 1.0, lavaMask);
                }

                float3 col = lerp(crustLit, emissive, lavaMask);
                col += spec * _LightColor0.rgb
                     * lerp(float3(1,1,1), lavaCol, orm.b);

                fixed4 outCol = fixed4(col, 1.0);
                UNITY_APPLY_FOG(i.fogCoord, outCol);
                return outCol;
            }
            ENDCG
        }

        // Shadow casting so a lava channel / crust rock can cast.
        Pass
        {
            Name "SHADOWCASTER"
            Tags { "LightMode" = "ShadowCaster" }
            CGPROGRAM
            #pragma vertex vert
            #pragma fragment frag
            #pragma multi_compile_shadowcaster
            #include "UnityCG.cginc"
            struct v2f { V2F_SHADOW_CASTER; };
            v2f vert(appdata_base v)
            {
                v2f o;
                TRANSFER_SHADOW_CASTER_NORMALOFFSET(o)
                return o;
            }
            float4 frag(v2f i) : SV_Target
            {
                SHADOW_CASTER_FRAGMENT(i)
            }
            ENDCG
        }
    }
    FallBack "Diffuse"
}
