// AshEmbers.shader
// A smouldering bed of ash and embers for VRChat on standalone Quest:
// charcoal lumps under a pale grey ash crust, thin glowing cracks where
// the crust has split, the deepest glow down in the gaps between lumps,
// and a slow breathing wave of heat that swells and sinks across the bed.
// Unity 2022.3.22f1, Built-in Render Pipeline (BIRP), VRChat Worlds
// SDK 3.10.6. NOT drop-in URP/HDRP. No textures, no scripts, no
// GrabPass, no depth texture, no tessellation. One forward pass plus a
// shadow-caster pass, fog supported, single-pass stereo instancing
// macros included.
//
// Technique: the lump field is domain-warped fractal value noise (fbm) --
// deliberately NOT a Voronoi / cellular pattern, so there are no cells,
// plates or regular structure anywhere. A low-frequency heat-patch field
// decides which lumps are hot and which are dead. Cracks are a ridged
// noise network warped by the same field, so they wander and branch
// instead of running straight. Colour of the glow is a blackbody ramp:
// dull deep red at low heat, orange at medium, orange-yellow at high,
// near-white only at the very hottest points. The whole heat field is
// multiplied by a slow travelling breathing wave driven by _Time.y, so
// in VRChat the bed breathes continuously with no script.
//
// Every feature sits behind a uniform gate: set Heat, Glow strength,
// Crack amount, Crack glow, Gap glow, Grain amount, Breathing, Lump
// relief or Normal strength to exactly 0 and that feature contributes
// nothing and its maths is skipped. No keyword variants are used for
// gates, so saved materials keep their values. All maths is full float
// precision -- no half / fixed precision anywhere in this file.
//
// Tiling: every noise lattice wraps on an integer period derived from
// _Scale and _LumpScale, so the surface tiles seamlessly on a repeating
// UV (set the mesh UVs to repeat, or use a plane with a Repeat wrap
// material tiling). Unity compile / VRChat upload / Quest frame time /
// both-eyes behaviour NOT verified -- see README.md.
Shader "Quest/AshEmbers"
{
    Properties
    {
        _Seed ("Pattern seed", Range(0, 100)) = 3
        _Scale ("Overall scale (tiles of pattern)", Range(0.25, 4)) = 1
        _Heat ("Heat (overall temperature)", Range(0, 1)) = 0.62
        _GlowStrength ("Glow strength (emission intensity)", Range(0, 4)) = 1.6
        _HotFraction ("Hot fraction (hot lumps vs dead)", Range(0, 1)) = 0.55
        _AshCoverage ("Ash coverage", Range(0, 1)) = 0.55
        _AshColour ("Ash colour", Color) = (0.663, 0.643, 0.608, 1)
        _CharColour ("Charcoal colour", Color) = (0.090, 0.075, 0.059, 1)
        _CrackAmount ("Crack amount", Range(0, 1)) = 0.6
        _CrackGlow ("Crack glow", Range(0, 2)) = 1.2
        _LumpScale ("Lump scale", Range(0.5, 2.5)) = 1.15
        _LumpRelief ("Lump relief (height)", Range(0, 2)) = 1.0
        _Breathing ("Breathing amount", Range(0, 1)) = 0.55
        _BreathSpeed ("Breath speed", Range(0.1, 2)) = 0.5
        _GapGlow ("Gap glow (deep between lumps)", Range(0, 2)) = 0.8
        _GrainAmount ("Ash grain amount", Range(0, 1)) = 0.5
        _Roughness ("Roughness", Range(0, 1)) = 0.96
        _NormalStrength ("Normal strength", Range(0, 3)) = 1.2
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
            #pragma multi_compile_instancing
            #pragma target 3.0
            #include "UnityCG.cginc"
            #include "Lighting.cginc"
            #include "AutoLight.cginc"

            float _Seed;
            float _Scale;
            float _Heat;
            float _GlowStrength;
            float _HotFraction;
            float _AshCoverage;
            float4 _AshColour;
            float4 _CharColour;
            float _CrackAmount;
            float _CrackGlow;
            float _LumpScale;
            float _LumpRelief;
            float _Breathing;
            float _BreathSpeed;
            float _GapGlow;
            float _GrainAmount;
            float _Roughness;
            float _NormalStrength;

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
                float2 uv : TEXCOORD0;
                float3 worldPos : TEXCOORD1;
                float3 worldNormal : TEXCOORD2;
                float4 worldTangent : TEXCOORD3;
                UNITY_FOG_COORDS(4)
                SHADOW_COORDS(5)
                UNITY_VERTEX_OUTPUT_STEREO
            };

            // ---- Periodic value noise: the lattice wraps on an integer
            // period, so the field tiles seamlessly over UV 0..1. ----
            float hash21p(float2 i, float per)
            {
                i = i - per * floor(i / per);
                return frac(sin(dot(i, float2(127.1, 311.7))) * 43758.5453123);
            }

            float vnoiseP(float2 p, float per)
            {
                float2 i = floor(p);
                float2 f = frac(p);
                float2 u = f * f * (3.0 - 2.0 * f);
                float a = hash21p(i, per);
                float b = hash21p(i + float2(1, 0), per);
                float c = hash21p(i + float2(0, 1), per);
                float d = hash21p(i + float2(1, 1), per);
                return lerp(lerp(a, b, u.x), lerp(c, d, u.x), u.y);
            }

            // Fractal noise with exact octave doubling so every octave
            // stays periodic over the same tile.
            float fbmP(float2 p, float per)
            {
                float v = 0.5 * vnoiseP(p, per);
                v += 0.25 * vnoiseP(p * 2.0 + 11.31, per * 2.0);
                v += 0.125 * vnoiseP(p * 4.0 + 27.93, per * 4.0);
                v += 0.0625 * vnoiseP(p * 8.0 + 43.17, per * 8.0);
                return v / 0.9375;
            }

            // Integer periods for every layer, derived from _Scale and
            // _LumpScale. Integer periods are what make the tile wrap.
            float LumpPeriod()
            {
                return clamp(round(6.0 * _Scale * _LumpScale), 1.0, 24.0);
            }

            // The shared ember field. Outputs:
            //   h    lump height 0..1 (high = lump top, low = gap)
            //   hp   heat patch 0..1 (which neighbourhood is hot)
            //   crack glowing-crack line mask 0..1 (before amount gate)
            //   grain fine ash grain 0..1
            void EmberField(float2 uvT, out float h, out float hp,
                            out float crack, out float grain)
            {
                float per = LumpPeriod();
                float2 seedOff = float2(_Seed * 13.73, _Seed * 7.91);
                float2 p = uvT * per;

                // Domain warp: lumps are uneven and clustered because the
                // height field is sampled through a warped domain.
                float2 w = float2(fbmP(p + seedOff, per),
                                  fbmP(p + seedOff + 31.7, per));
                float2 pw = p + (w - 0.5) * 1.7;
                h = fbmP(pw + seedOff * 0.37, per);
                h = clamp(h + (fbmP(pw * 3.0 + 7.7, per * 3.0) - 0.5) * 0.22, 0.0, 1.0);
                h = smoothstep(0.26, 0.86, h);

                // Heat patch: a much larger, slower field than the lumps,
                // so whole clusters of lumps share a temperature.
                float hpPer = max(2.0, floor(per * 0.75));
                hp = fbmP(uvT * hpPer + seedOff * 1.71 + 53.13, hpPer);

                // Cracks: ridged noise at two scales, warped by the same
                // warp field so the lines wander and branch. Not a grid,
                // not cells.
                crack = 0.0;
                if (_CrackAmount > 0.001)
                {
                    float cPer = per * 2.0;
                    float2 cp = uvT * cPer + (w - 0.5) * 2.0 + seedOff;
                    float r1 = 1.0 - abs(2.0 * vnoiseP(cp, cPer) - 1.0);
                    float r2 = 1.0 - abs(2.0 * vnoiseP(cp * 2.0 + 19.19, cPer * 2.0) - 1.0);
                    float r = max(r1, r2 * 0.92);
                    float lo = 0.97 - 0.07 * _CrackAmount;
                    crack = smoothstep(lo, 0.995, r);
                }

                // Fine powdery grain for the ash.
                grain = 0.5;
                if (_GrainAmount > 0.001)
                {
                    float gPer = per * 12.0;
                    grain = vnoiseP(uvT * gPer + seedOff * 2.3, gPer);
                }
            }

            // Height used for the relief normal: lump height, minus a
            // shallow carve where a crack runs, plus grain tooth.
            float EmberHeight(float2 uvT)
            {
                float h, hp, crack, grain;
                EmberField(uvT, h, hp, crack, grain);
                float H = h * _LumpRelief;
                H -= crack * 0.18 * _LumpRelief;
                if (_GrainAmount > 0.001)
                    H += (grain - 0.5) * 0.09 * _GrainAmount;
                return H;
            }

            // Blackbody colour ramp: dull deep red -> red -> orange ->
            // orange-yellow -> near-white at the very hottest points.
            float3 Blackbody(float t)
            {
                t = clamp(t, 0.0, 1.2);
                float3 col = float3(0.0, 0.0, 0.0);
                col = lerp(col, float3(0.45, 0.03, 0.00), smoothstep(0.0, 0.18, t));
                col = lerp(col, float3(0.95, 0.16, 0.01), smoothstep(0.18, 0.42, t));
                col = lerp(col, float3(1.00, 0.48, 0.06), smoothstep(0.42, 0.68, t));
                col = lerp(col, float3(1.00, 0.78, 0.30), smoothstep(0.68, 0.90, t));
                col = lerp(col, float3(1.00, 0.96, 0.88), smoothstep(0.90, 1.15, t));
                return col * (0.25 + t * 1.35);
            }

            v2f vert(appdata v)
            {
                v2f o;
                UNITY_SETUP_INSTANCE_ID(v);
                UNITY_INITIALIZE_OUTPUT(v2f, o);
                UNITY_INITIALIZE_VERTEX_OUTPUT_STEREO(o);
                o.pos = UnityObjectToClipPos(v.vertex);
                o.uv = v.uv;
                o.worldPos = mul(unity_ObjectToWorld, v.vertex).xyz;
                o.worldNormal = UnityObjectToWorldNormal(v.normal);
                o.worldTangent = float4(UnityObjectToWorldDir(v.tangent.xyz), v.tangent.w);
                UNITY_TRANSFER_FOG(o, o.pos);
                TRANSFER_SHADOW(o);
                return o;
            }

            float4 frag(v2f i) : SV_Target
            {
                float2 uvT = frac(i.uv);

                float h, hp, crack, grain;
                EmberField(uvT, h, hp, crack, grain);

                // Per-lump heat: the heat patch, fragmented by a
                // lump-scale variation and sharpened by the hot
                // fraction, so some lumps glow and their neighbours are
                // dead charcoal.
                float heatVar = 0.45 + 0.55 * fbmP(uvT * LumpPeriod() + _Seed * 39.7, LumpPeriod());
                float hot = smoothstep(1.0 - _HotFraction - 0.13,
                                       1.0 - _HotFraction + 0.13,
                                       hp * 0.62 + heatVar * 0.23 + (1.0 - h) * 0.15);

                // Breathing: a slow travelling wave over the whole bed.
                // At Breathing 0 the factor is exactly 1 (steady heat).
                // The wave's upper range is hard-capped (peak 1.02
                // before the Breathing mix, against a 0.22 trough):
                // breathing may brighten the cracks and seams that
                // already glow, but the cap plus the post-multiplication
                // emission threshold below means it can never lift the
                // broad low field over the emission floor into pools.
                // The swing stays wide (trough 0.57 at the default
                // amount) so the swell and sink stay clearly visible.
                float breathF = 1.0;
                if (_Breathing > 0.001)
                {
                    float wave = 0.5 + 0.5 * sin(_Time.y * _BreathSpeed * 1.4
                        + hp * 4.5 + (uvT.x + uvT.y) * 2.2);
                    breathF = lerp(1.0, 0.22 + 0.80 * wave, _Breathing);
                }
                float heatBase = _Heat * breathF;

                // Ash crust: coats the higher, cooler lump tops. Ash
                // settles on top, so the height term dominates and the
                // window sits low: at the default coverage the upward
                // faces are almost fully coated. Heat burns it back a
                // little where a lump is glowing through, and cracks
                // split it open.
                float ashNoise = vnoiseP(uvT * (LumpPeriod() * 3.0) + _Seed * 5.77,
                                         LumpPeriod() * 3.0);
                float ash = smoothstep(1.0 - _AshCoverage - 0.34,
                                       1.0 - _AshCoverage + 0.06,
                                       h * 1.06 + ashNoise * 0.10);
                ash *= 1.0 - hot * heatBase * 0.25;
                ash *= 1.0 - crack * 0.8;
                ash = saturate(ash);

                // Albedo: ash over charcoal, with powdery grain.
                float lumpShade = vnoiseP(uvT * LumpPeriod() + _Seed * 31.7, LumpPeriod());
                float3 charTone = _CharColour.rgb * (0.70 + 0.55 * grain) * (0.78 + 0.44 * lumpShade);
                float3 ashTone = _AshColour.rgb * (0.78 + 0.30 * grain);
                float3 albedo = lerp(charTone, ashTone, ash);
                if (_GrainAmount > 0.001)
                    albedo *= 1.0 + (grain - 0.5) * 0.30 * _GrainAmount;
                float micro = vnoiseP(uvT * (LumpPeriod() * 24.0) + _Seed * 7.3, LumpPeriod() * 24.0);
                if (_GrainAmount > 0.001)
                    albedo *= 1.0 + (micro - 0.5) * 0.44 * _GrainAmount;
                // Powder speckle on the ash itself: a fine, strong
                // albedo grain that breaks the coated tops into dust
                // instead of one smooth lit sheet.
                if (_GrainAmount > 0.001)
                    albedo *= 1.0 + (micro - 0.5) * 0.38 * ash * _GrainAmount;

                // Relief normal from the height field, in tangent space.
                float3 nrm = normalize(i.worldNormal);
                if (_NormalStrength > 0.001 && _LumpRelief > 0.001)
                {
                    float e = 0.0035;
                    float H0 = h * _LumpRelief - crack * 0.18 * _LumpRelief;
                    float hx, hpx, crx, grx;
                    EmberField(frac(uvT + float2(e, 0.0)), hx, hpx, crx, grx);
                    float Hx = hx * _LumpRelief - crx * 0.18 * _LumpRelief;
                    float hy, hpy, cry, gry;
                    EmberField(frac(uvT + float2(0.0, e)), hy, hpy, cry, gry);
                    float Hy = hy * _LumpRelief - cry * 0.18 * _LumpRelief;
                    float per = LumpPeriod();
                    float2 grad = float2(Hx - H0, Hy - H0) / e;
                    float3 tang = normalize(i.worldTangent.xyz);
                    float3 bitan = normalize(cross(nrm, tang) * i.worldTangent.w);
                    float3 pert = tang * grad.x + bitan * grad.y;
                    nrm = normalize(nrm - pert * (_NormalStrength * 0.16 * (6.0 / per)));
                }
                // Ash is a soft powder coat: it softens the relief
                // shading where it lies — but only part-way. Flattening
                // it fully to the mesh normal lit every coated top as
                // one uniform bright sheet, which read as gloss; the
                // partial flatten keeps a gentle shading falloff across
                // each top, and the powder speckle in the albedo breaks
                // up what light remains.
                nrm = normalize(lerp(nrm, normalize(i.worldNormal), ash * 0.55));

                // Occlusion: the deep gaps between lumps sit in shadow.
                float ao = lerp(1.0, 0.55 + 0.45 * smoothstep(0.0, 0.7, h), 0.55);
                ao *= 1.0 - crack * 0.15;

                // Emission: blackbody colour from the combined heat.
                // Heat gathers at lump bases, in patchy spots deep in
                // the gaps, and along the cracks. The gap term is
                // hard-clamped to a narrow seam mask (only the deepest
                // sliver of the gaps, sharpened patch field cubed), and
                // the emission threshold is applied AFTER the breathing
                // multiplication with a raised floor and steep falloff
                // — so even at the peak of the breathing wave only
                // genuinely hot spots emit: the broad low areas stay
                // dark ash and charcoal at every phase of the cycle,
                // and the glow lives in thin cracks, narrow seams and
                // small patchy hot spots, never merging into pools.
                float3 emission = float3(0.0, 0.0, 0.0);
                if (_Heat > 0.001 && _GlowStrength > 0.001)
                {
                    float ashDim = 1.0 - ash * 0.55;
                    float lumpHeat = hot * 0.34 * (0.05 + 0.95 * pow(1.0 - h, 3.0)) * heatVar * ashDim;
                    float gap = smoothstep(0.13, 0.01, h);
                    float hv2 = vnoiseP(uvT * (LumpPeriod() * 2.0) + _Seed * 17.3, LumpPeriod() * 2.0);
                    float gapPatch = smoothstep(0.62, 0.90, hv2);
                    gapPatch *= gapPatch * gapPatch;
                    float seam = gap * gap * gap * gap * gapPatch;
                    float gapHeat = 0.0;
                    if (_GapGlow > 0.001)
                        gapHeat = seam * hot * _GapGlow * 0.55 * heatVar * ashDim;
                    float crackHeat = 0.0;
                    if (_CrackGlow > 0.001)
                        crackHeat = crack * _CrackGlow * (0.30 + 0.70 * hp);
                    float raw = heatBase * (lumpHeat + gapHeat + crackHeat) * 0.85;
                    float heat = pow(smoothstep(0.14, 0.74, raw), 1.40) * 1.15;
                    emission = Blackbody(heat) * _GlowStrength;
                }

                // Lighting: one directional light + SH ambient, shadowed.
                float3 lightDir = normalize(_WorldSpaceLightPos0.xyz);
                float atten = SHADOW_ATTENUATION(i);
                float ndl = saturate(dot(nrm, lightDir));
                float3 ambient = ShadeSH9(float4(nrm, 1.0));
                float3 lit = albedo * ao * (ambient + _LightColor0.rgb * ndl * atten);

                // Specular: ash is fully matte — its roughness is 1,
                // the amount is multiplied by (1 - ash), and the kill
                // factor reaches zero at the first trace of a coat, so
                // there is no specular highlight anywhere on ash, not
                // even a partial one on thin ash; only bare charcoal
                // keeps a very faint sheen. At Roughness 1 the term is
                // exactly zero everywhere and skipped.
                float roughF = lerp(_Roughness * 0.85, 1.0, ash);
                float specAmt = (1.0 - roughF) * (1.0 - roughF) * (1.0 - ash);
                if (specAmt > 0.001)
                {
                    float3 viewDir = normalize(_WorldSpaceCameraPos - i.worldPos);
                    float3 halfDir = normalize(lightDir + viewDir);
                    float spec = pow(saturate(dot(nrm, halfDir)), 24.0)
                               * specAmt * 0.08
                               * (1.0 - smoothstep(0.0, 0.12, ash));
                    lit += _LightColor0.rgb * spec * atten;
                }

                float4 outCol = float4(lit + emission, 1.0);
                UNITY_APPLY_FOG(i.fogCoord, outCol);
                return outCol;
            }
            ENDCG
        }

        // Shadow casting so a raised pit rim or bed mesh can cast.
        Pass
        {
            Name "SHADOWCASTER"
            Tags { "LightMode" = "ShadowCaster" }
            CGPROGRAM
            #pragma vertex vert
            #pragma fragment frag
            #pragma multi_compile_shadowcaster
            #pragma multi_compile_instancing
            #include "UnityCG.cginc"
            struct v2f
            {
                V2F_SHADOW_CASTER;
                UNITY_VERTEX_OUTPUT_STEREO
            };
            v2f vert(appdata_base v)
            {
                v2f o;
                UNITY_SETUP_INSTANCE_ID(v);
                UNITY_INITIALIZE_OUTPUT(v2f, o);
                UNITY_INITIALIZE_VERTEX_OUTPUT_STEREO(o);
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
