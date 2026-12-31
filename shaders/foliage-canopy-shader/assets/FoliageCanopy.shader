// Foliage Canopy / Leaves — Quest Shaders library #42
// VRChat standalone Quest · Unity 2022.3.22f1 · Built-in Render Pipeline · VRChat Worlds SDK 3.10.6
//
// Route A from the library research: ONE custom, stripped-down Built-in
// CUTOUT shader + cluster-normal-authored card meshes + one shared 1024 atlas.
//
//   Geometry   Canopy = leaf-cluster cards (one card = a painted twig of
//              ~20-30 leaves) placed in 3-D puffs at branch ends. Trunk and
//              branches are ordinary opaque geometry with their own material.
//   Normals    AUTHORED, not geometric: every card vertex carries the normal
//              of a fitted sphere/blob around its puff (Blender Data Transfer
//              from a proxy blob — see the page guide, Part 2). Free at
//              runtime: same attribute, different numbers. The canopy lights
//              as a volume instead of a pile of flat cards.
//   Alpha      Cutout (alpha test) in the AlphaTest queue, depth write ON,
//              Cull Off with back-face normal flip. Never the Transparent
//              queue. Mip erosion is fixed at import (Texture Importer:
//              Mip Maps Preserve Coverage ON, Alpha Test Reference Value =
//              _Cutoff) plus the softened ARM fwidth sharpening below.
//              AlphaToMask ships OFF: enable it only after the on-device
//              MSAA check in Part 5 of the guide passes in the VRChat client.
//   Light      Wrap diffuse (energy-conserving form) + the Frostbite
//              view-dependent translucency term (spherical-Gaussian exp2
//              form), both for the single directional light only
//              (noforwardadd). Ambient = light probes / SH x interior AO.
//   Wind       Vertex shader only, two layers, driven by vertex colour:
//                R = branch sway weight   (0 at trunk base -> 1 at tips)
//                G = leaf flutter weight  (0 at card stem -> 1 at card edge)
//                B = per-card random phase (constant across a card's verts)
//                A = interior AO          (1 at crown rim -> ~0.65 at centre)
//              The ShadowCaster pass runs the IDENTICAL displacement, or
//              shadows detach from the leaves.
//   Season     Per-instance hue hash of object position (free, always on,
//              LOD-stable because it never reads vertex data) + one global
//              season value: the material property _Season, lerping
//              _SeasonTintA -> _SeasonTintB. One material for every species:
//              per-tree variation must NOT come from material clones.
//   Gates      _WIND_ON and _TRANSLUCENCY_ON are uniform toggles (floats),
//              not shader_feature keywords: one compiled variant serves every
//              material, and a feature at its off value costs a uniform
//              branch and ~zero ALU. No keyword explosion.
//   Globals    Wind direction/gust is a GLOBAL uniform, _GlobalWindDir
//              (xyz = direction, w = gust multiplier), set once per world by
//              one UdonBehaviour via Shader.SetGlobalVector so instancing
//              and batching survive. If it is never set it reads (0,0,0,0)
//              and the shader falls back to direction (1, 0, 0.35), gust 1.
//
// Cost: 1 texture fetch in the fragment shader, roughly 15-25 half ALU,
// a few sin() per vertex. No normal map on Quest (cluster normals + albedo
// carry the look), no per-pixel additional lights, no procedural noise in
// the fragment shader. Canopy shadow casting: OFF at runtime on Quest
// (renderer setting), ON for the lightmap bake. See the page, section 06.

Shader "QuestShaders/Foliage Canopy"
{
    Properties
    {
        _MainTex ("Leaf Atlas (RGB albedo, A alpha/cutout)", 2D) = "white" {}
        _Cutoff ("Alpha Cutoff (match the atlas Alpha Test Reference Value)", Range(0,1)) = 0.5
        _Color ("Species Tint", Color) = (1,1,1,1)

        [Header(Light through leaves)]
        _Wrap ("Wrap Lighting (0 = plain Lambert)", Range(0,1)) = 0.35
        [Toggle] _TRANSLUCENCY_ON ("Translucency On (uniform gate)", Float) = 1
        _TranslucencyColor ("Translucency Colour", Color) = (0.55,0.85,0.35,1)
        _TranslucencyAmount ("Translucency Amount", Range(0,2)) = 0.5
        _TranslucencyPower ("Translucency Power (SG form, ~3)", Float) = 3
        _TranslucencyDistortion ("Translucency Distortion (normal bend)", Range(0,1)) = 0.1

        [Header(Wind - vertex shader only - masks in vertex colour)]
        [Toggle] _WIND_ON ("Wind On (uniform gate)", Float) = 1
        _WindStrength ("Wind Strength (branch sway, ~0.35 m at tips at 1)", Range(0,1)) = 0.25
        _WindFlutter ("Wind Flutter (per-card, ~3 cm at 1)", Range(0,1)) = 0.35

        [Header(Season)]
        _Season ("Season (0 = Tint A, 1 = Tint B)", Range(0,1)) = 0
        _SeasonTintA ("Season Tint A (spring/summer)", Color) = (1,1,1,1)
        _SeasonTintB ("Season Tint B (autumn)", Color) = (1,0.55,0.2,1)

        [Header(Interior)]
        _InteriorAO ("Interior AO Strength (vertex colour A)", Range(0,1)) = 1
    }

    // Shared uniforms + the wind function. Both passes below use the SAME
    // wind code: that is what keeps cast shadows attached to moving leaves.
    CGINCLUDE
    #include "UnityCG.cginc"

    sampler2D _MainTex;
    float4 _MainTex_ST;
    float _Cutoff;
    float4 _Color;
    float _Wrap;
    float _TRANSLUCENCY_ON;
    float4 _TranslucencyColor;
    float _TranslucencyAmount;
    float _TranslucencyPower;
    float _TranslucencyDistortion;
    float _WIND_ON;
    float _WindStrength;
    float _WindFlutter;
    float _Season;
    float4 _SeasonTintA;
    float4 _SeasonTintB;
    float _InteriorAO;

    // Global wind, set once per world by one UdonBehaviour:
    //   Shader.SetGlobalVector("_GlobalWindDir", new Vector4(dx, dy, dz, gust));
    // Unset it reads (0,0,0,0) and the fallback below applies.
    float4 _GlobalWindDir;

    // Two-layer vertex wind. color = the fixed vertex-colour packing:
    // R sway weight, G flutter weight, B per-card phase, A interior AO.
    // worldPos is the UNDISPLACED world position of the vertex.
    float3 CanopyWindOffset(float3 worldPos, float4 color)
    {
        if (_WIND_ON < 0.5) return float3(0, 0, 0);

        float3 dir = _GlobalWindDir.xyz;
        float gust = _GlobalWindDir.w;
        if (dot(dir, dir) < 0.0001) { dir = normalize(float3(1, 0, 0.35)); gust = 1.0; }
        dir = normalize(dir);

        float t = _Time.y;
        float phase = color.b * 6.2831853;

        // Layer 1 — branch sway: low frequency, phase from world position so
        // a gust travels across the world and neighbouring trees agree.
        float gustPhase = dot(worldPos.xz, float2(0.11, 0.073));
        float swayWave = sin(t * 1.15 + gustPhase + phase * 0.4)
                       + 0.6 * sin(t * 0.61 + gustPhase * 1.7 + phase);
        float3 offset = dir * (swayWave * 0.11 * _WindStrength * color.r * gust);

        // Layer 2 — per-card flutter: high frequency, small amplitude,
        // incommensurate with layer 1 so the sum never visibly loops.
        float fl = sin(t * 7.3 + phase + worldPos.x * 1.7 + worldPos.y * 2.3)
                 + 0.5 * sin(t * 11.7 + phase * 1.3 + worldPos.z * 1.9);
        offset += float3(0.3, 1.0, 0.2) * (fl * 0.011 * _WindFlutter * color.g * gust);

        return offset;
    }

    // ARM's alpha sharpening around the cutoff, at HALF slope: the atlas
    // already uses Preserve Coverage mips (the primary fix), and stacking
    // both at full strength over-thickens distant crowns. See guide Part 1.
    float CanopySharpenedAlpha(float alpha)
    {
        float w = max(fwidth(alpha), 0.0001);
        return (alpha - _Cutoff) / w * 0.5 + _Cutoff;
    }
    ENDCG

    SubShader
    {
        Tags { "Queue" = "AlphaTest" "RenderType" = "TransparentCutout" }
        LOD 200
        Cull Off

        // ---- Pass 1: ForwardBase — the one visible pass -------------------
        Pass
        {
            Tags { "LightMode" = "ForwardBase" }
            // AlphaToMask Off — deliberate. It only helps when the client is
            // actually rendering with MSAA, which in VRChat the builder does
            // not control. Flip to On ONLY after the on-device check in
            // Part 5 of the guide passes on a real Quest 3 in VRChat.
            AlphaToMask Off

            CGPROGRAM
            #pragma vertex vert
            #pragma fragment frag
            #pragma target 3.0
            #pragma multi_compile_fog
            #pragma multi_compile_instancing
            #pragma multi_compile_fwdbase

            #include "Lighting.cginc"
            #include "AutoLight.cginc"

            struct appdata
            {
                float4 vertex : POSITION;
                float3 normal : NORMAL;
                float2 uv : TEXCOORD0;
                float4 color : COLOR;
                UNITY_VERTEX_INPUT_INSTANCE_ID
            };

            struct v2f
            {
                float4 pos : SV_POSITION;
                float2 uv : TEXCOORD0;
                float4 color : COLOR;
                float3 worldNormal : TEXCOORD1;
                float3 worldPos : TEXCOORD2;
                float hue : TEXCOORD3;
                SHADOW_COORDS(4)
                UNITY_FOG_COORDS(5)
                UNITY_VERTEX_OUTPUT_STEREO
            };

            v2f vert(appdata v)
            {
                v2f o;
                UNITY_SETUP_INSTANCE_ID(v);
                UNITY_INITIALIZE_VERTEX_OUTPUT_STEREO(o);

                float4 worldPos = mul(unity_ObjectToWorld, v.vertex);
                worldPos.xyz += CanopyWindOffset(worldPos.xyz, v.color);
                o.pos = mul(UNITY_MATRIX_VP, worldPos);
                o.worldPos = worldPos.xyz;
                o.worldNormal = UnityObjectToWorldNormal(v.normal);
                o.uv = TRANSFORM_TEX(v.uv, _MainTex);
                o.color = v.color;

                // Per-instance hue variation: hash of the OBJECT position
                // only — never of vertex data — so the value is identical
                // on every LOD of the same tree and nothing changes colour
                // at a LOD swap.
                float3 objPos = float3(unity_ObjectToWorld[0][3],
                                       unity_ObjectToWorld[1][3],
                                       unity_ObjectToWorld[2][3]);
                o.hue = frac(sin(dot(objPos.xz + objPos.yy, float2(12.9898, 78.233))) * 43758.5453);

                TRANSFER_SHADOW(o);
                UNITY_TRANSFER_FOG(o, o.pos);
                return o;
            }

            float4 frag(v2f i, fixed facing : VFACE) : SV_Target
            {
                float4 tex = tex2D(_MainTex, i.uv);
                float alpha = CanopySharpenedAlpha(tex.a);
                clip(alpha - _Cutoff);

                // Double-sided cards: the back face flips its normal, or
                // back faces light inside-out and show as dark patches.
                float3 N = normalize(i.worldNormal) * facing;
                float3 V = normalize(_WorldSpaceCameraPos - i.worldPos);
                float3 L = normalize(_WorldSpaceLightPos0.xyz);

                // Albedo: species tint, season lerp, per-instance hue hash.
                float3 albedo = tex.rgb * _Color.rgb;
                albedo *= lerp(_SeasonTintA.rgb, _SeasonTintB.rgb, _Season);
                albedo *= lerp(0.93, 1.07, i.hue);
                albedo = lerp(albedo, albedo * float3(1.05, 1.0, 0.90), i.hue * 0.5);

                // Interior AO from vertex colour A (1 rim -> ~0.65 centre).
                float ao = lerp(1.0, i.color.a, _InteriorAO);

                UNITY_LIGHT_ATTENUATION(atten, i, i.worldPos);

                // Wrap diffuse, energy-conserving form:
                // saturate((NdotL + w) / (1 + w)^2). Without the squared
                // division the surface gets brighter as well as softer.
                float ndl = dot(N, L);
                float denom = 1.0 + _Wrap;
                float wrapDiff = saturate((ndl + _Wrap) / (denom * denom));
                float3 lightCol = _LightColor0.rgb;
                float3 col = albedo * lightCol * wrapDiff * atten * lerp(1.0, ao, 0.5);

                // Ambient: light-probe SH, fully AO-weighted (the interior
                // darkening is what stops the crown reading as a lit shell).
                float3 ambient = ShadeSH9(float4(N, 1.0));
                col += albedo * ambient * ao;

                // Frostbite view-dependent translucency (Barré-Brisebois):
                // peaks looking into the sun through the leaf. pow() is
                // replaced by the spherical-Gaussian exp2(x*n - n) form
                // with n pre-scaled by 1/ln(2) = 1.4427. Thickness is a
                // constant modulated by vertex colour A (rim transmits
                // most). Uniform-gated: at _TRANSLUCENCY_ON = 0 this whole
                // block is skipped by the branch.
                if (_TRANSLUCENCY_ON > 0.5)
                {
                    float3 LT = normalize(L + N * _TranslucencyDistortion);
                    float back = saturate(dot(V, -LT));
                    float sg = exp2(back * _TranslucencyPower * 1.4427
                                    - _TranslucencyPower * 1.4427);
                    float thickness = 0.35 + 0.5 * i.color.a;
                    col += albedo * _TranslucencyColor.rgb * lightCol
                           * (sg * _TranslucencyAmount * thickness) * atten;
                }

                UNITY_APPLY_FOG(i.fogCoord, col);
                return float4(col, 1.0);
            }
            ENDCG
        }

        // ---- Pass 2: ShadowCaster — identical wind + identical clip -------
        // Enabled per-renderer. On Quest: Cast Shadows OFF at runtime,
        // ON for the lightmap bake. If a hero tree casts at runtime, it
        // casts from LOD1 (see guide Part 3).
        Pass
        {
            Tags { "LightMode" = "ShadowCaster" }
            ZWrite On
            ZTest LEqual
            Cull Off

            CGPROGRAM
            #pragma vertex vertShadow
            #pragma fragment fragShadow
            #pragma target 3.0
            #pragma multi_compile_shadowcaster
            #pragma multi_compile_instancing

            struct appdataS
            {
                float4 vertex : POSITION;
                float3 normal : NORMAL;
                float2 uv : TEXCOORD0;
                float4 color : COLOR;
                UNITY_VERTEX_INPUT_INSTANCE_ID
            };

            struct v2fS
            {
                V2F_SHADOW_CASTER;
                float2 uv : TEXCOORD2;
            };

            v2fS vertShadow(appdataS v)
            {
                v2fS o;
                UNITY_SETUP_INSTANCE_ID(v);
                float4 worldPos = mul(unity_ObjectToWorld, v.vertex);
                float3 offset = CanopyWindOffset(worldPos.xyz, v.color);
                // World offset -> object space (direction transform; the
                // displacement itself is the same one the visible pass uses).
                v.vertex.xyz += mul((float3x3)unity_WorldToObject, offset);
                TRANSFER_SHADOW_CASTER_NORMALOFFSET(o);
                o.uv = TRANSFORM_TEX(v.uv, _MainTex);
                return o;
            }

            float4 fragShadow(v2fS i) : SV_Target
            {
                float alpha = CanopySharpenedAlpha(tex2D(_MainTex, i.uv).a);
                clip(alpha - _Cutoff);
                SHADOW_CASTER_FRAGMENT(i);
            }
            ENDCG
        }
    }
    // No FallBack: a silent fallback would hide a compile failure behind a
    // different-looking material. A magenta canopy means fix the error.
}
