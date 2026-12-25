// FallingLeaves.shader — Quest Shaders library #36
// Falling Leaves & Petals for VRChat worlds on standalone Quest.
//
// Target: Unity 2022.3.22f1, Built-in Render Pipeline, VRChat Worlds SDK 3.10.6.
// NOT a URP/HDRP shader — it will not compile there.
//
// Architecture (one draw call, zero per-frame CPU, zero Udon, zero ParticleSystem):
//   * One baked, merged mesh of bent quads (4 triangles per leaf) generated in the
//     Editor by LeafVolumeBaker.cs. Per-leaf random seeds live in UV2 (TEXCOORD1).
//   * ALL motion is computed here in the vertex shader from those seeds, _Time and
//     _WorldSpaceCameraPos. The leaf volume wraps around the camera in XZ (mod),
//     so the single MeshRenderer silently follows the player. Nothing is scripted.
//   * Motion imitates falling-plate physics: flutter (rocking) and tumble
//     (end-over-end) regimes chosen per leaf by seed; sideways slip is coupled to
//     the rotation angle (fastest edge-on, stalled face-on, with the flutter cusp
//     stall at each turning point); descent is modulated by the same phase.
//   * Alpha: cutout in the AlphaTest queue, ZWrite On, AlphaToMask On
//     (alpha-to-coverage, needs MSAA) with mip-scaled, sharpened alpha
//     (Arm's anti-aliased alpha-test recipe). Fades (distance / ground / spawn)
//     lower the output alpha so coverage thins instead of popping.
//     If the Quest client runs without MSAA this degrades to plain cutout;
//     FallingLeavesPlainCutout.shader is the A/B fallback — compare on device.
//   * No normal maps (sub-pixel at leaf size; relief is baked into the atlas
//     albedo and the bent-quad fold), no shadows cast or received, no keywords —
//     every feature is gated by a uniform, so a feature at 0 costs ~nothing.

Shader "Quest/FallingLeaves"
{
    Properties
    {
        _MainTex ("Leaf atlas (4x4: species rows, front/back columns)", 2D) = "white" {}
        _Cutoff ("Alpha cutoff", Range(0.05, 0.95)) = 0.5
        _TintA ("Tint A (palette start)", Color) = (0.85, 0.42, 0.12, 1)
        _TintB ("Tint B (palette end)", Color) = (1.0, 0.72, 0.25, 1)
        _BoxSize ("Volume size XZ (metres)", Vector) = (24, 10, 24, 0)
        _VolumeHeight ("Volume height (metres)", Float) = 10
        _GroundY ("Ground height Y (world metres)", Float) = 0
        _FallSpeed ("Fall speed (mean, m/s)", Range(0, 3)) = 0.9
        _ScaleMul ("Leaf scale multiplier", Range(0.2, 2.5)) = 1
        _Density ("Density (fraction of baked leaves shown)", Range(0, 1)) = 1
        _PetalMode ("Petal mode (0 = leaves, 1 = cherry petals)", Range(0, 1)) = 0
        _WindDir ("Wind direction (XZ)", Vector) = (1, 0, 0.35, 0)
        _WindStrength ("Wind strength", Range(0, 4)) = 0.6
        _GustFreq ("Gust frequency", Range(0, 3)) = 0.5
        _FadeNear ("Distance fade start (m)", Float) = 12
        _FadeFar ("Distance fade end (m)", Float) = 18
        _MipScale ("Mip alpha scale (A2C sharpening)", Range(0, 1)) = 0.25
    }
    SubShader
    {
        Tags { "Queue" = "AlphaTest" "RenderType" = "TransparentCutout" "IgnoreProjector" = "True" }
        LOD 100
        Cull Off
        ZWrite On
        AlphaToMask On

        Pass
        {
            CGPROGRAM
            #pragma vertex vert
            #pragma fragment frag
            #pragma target 3.0
            #include "UnityCG.cginc"

            sampler2D _MainTex;
            float4 _MainTex_TexelSize;
            float _Cutoff;
            float4 _TintA;
            float4 _TintB;
            float4 _BoxSize;
            float _VolumeHeight;
            float _GroundY;
            float _FallSpeed;
            float _ScaleMul;
            float _Density;
            float _PetalMode;
            float4 _WindDir;
            float _WindStrength;
            float _GustFreq;
            float _FadeNear;
            float _FadeFar;
            float _MipScale;

            struct appdata
            {
                float4 vertex : POSITION;   // bent-quad vertex, leaf-local, size baked in metres
                float3 normal : NORMAL;     // fold normal from the baker
                float2 uv : TEXCOORD0;      // 0..1 inside the leaf's atlas cell
                float4 seed : TEXCOORD1;    // per-leaf seeds (UV2), written by the baker
            };

            struct v2f
            {
                float4 pos : SV_POSITION;
                float2 uv : TEXCOORD0;
                float3 normal : TEXCOORD1;
                float3 worldPos : TEXCOORD2;
                float fade : TEXCOORD3;
                float palette : TEXCOORD4;
            };

            float hash11(float n) { return frac(sin(n) * 43758.5453123); }

            float3 rotX(float3 p, float a)
            {
                float c = cos(a), s = sin(a);
                return float3(p.x, c * p.y - s * p.z, s * p.y + c * p.z);
            }
            float3 rotY(float3 p, float a)
            {
                float c = cos(a), s = sin(a);
                return float3(c * p.x + s * p.z, p.y, -s * p.x + c * p.z);
            }
            float3 rotZ(float3 p, float a)
            {
                float c = cos(a), s = sin(a);
                return float3(c * p.x - s * p.y, s * p.x + c * p.y, p.z);
            }

            v2f vert(appdata v)
            {
                v2f o;
                float4 seed = v.seed;
                float t = _Time.y;
                float petal = _PetalMode;
                float TAU = 6.2831853;

                // ---- Expand the 4 seed floats into per-leaf parameters ----
                float baseX = hash11(seed.x * 3.17);
                float baseZ = hash11(seed.x * 7.71);
                float baseY = hash11(seed.x * 13.37);
                float regimeH = hash11(seed.y * 5.31);
                float phase0 = seed.y * TAU;
                float tumbleRate = lerp(0.3, 1.5, hash11(seed.z * 3.73));       // rev/s, tumblers only
                float flutterFreq = lerp(0.5, 2.0, hash11(seed.z * 9.17));      // Hz
                float flutterAmp = lerp(0.7, 1.22, hash11(seed.z * 15.71));     // rad, ~40-70 deg
                float yawRate = lerp(0.2, 1.0, hash11(seed.z * 21.37)) * (hash11(seed.z * 27.91) > 0.5 ? 1.0 : -1.0);
                float fallMul = lerp(0.65, 1.35, hash11(seed.w * 4.31));        // per-leaf fall-speed spread
                float slipAmp = lerp(0.2, 0.6, hash11(seed.w * 8.93));          // metres of sideways glide
                float palette = hash11(seed.w * 23.57);
                float densityH = hash11(seed.x * 31.73);
                float cellH = hash11(seed.w * 18.31);

                // Petals: slower, gentler rocking, more drift, almost no tumbling.
                flutterFreq = lerp(flutterFreq, lerp(0.5, 1.5, hash11(seed.z * 9.17)), petal);
                flutterAmp = lerp(flutterAmp, lerp(0.35, 0.7, hash11(seed.z * 15.71)), petal);
                tumbleRate = lerp(tumbleRate, lerp(0.1, 0.4, hash11(seed.z * 3.73)), petal);
                slipAmp = lerp(slipAmp, lerp(0.3, 1.0, hash11(seed.w * 8.93)), petal);

                // ---- Regime weights: flutter / tumble / spin, chosen by seed ----
                float tumbleEdge = lerp(0.55, 0.80, petal);
                float spinEdge = lerp(0.85, 0.92, petal);
                float wF = (regimeH < tumbleEdge) ? 1.0 : 0.0;
                float wS = (regimeH >= spinEdge) ? 1.0 : 0.0;
                float wT = 1.0 - wF - wS;

                // ---- Rotation angles ----
                float phaseF = TAU * flutterFreq * t + phase0;
                float thetaF = flutterAmp * sin(phaseF);                        // flutter rock
                float thetaT = TAU * tumbleRate * t + phase0;                   // end-over-end
                float thetaS = 0.5 * sin(TAU * 0.6 * t + phase0 * 1.7);         // gentle rock for spinners
                float theta = wF * thetaF + wT * thetaT + wS * thetaS;
                float yaw = TAU * yawRate * t * (1.0 + wS * 1.5) + phase0 * 2.0;
                float roll = 0.3 * sin(TAU * flutterFreq * 0.83 * t + phase0 * 1.3) * (wF + wS)
                           + 0.15 * sin(thetaT * 0.5) * wT;

                // ---- Fall cycle: vertical wrap with per-cycle re-seeding ----
                float height = max(_VolumeHeight, 0.01);
                float fallSpeed = _FallSpeed * fallMul;
                float u = baseY + t * fallSpeed / height;
                float cycle = floor(u);
                float fr = u - cycle;
                float bx = frac(baseX + (hash11(cycle * 7.13 + seed.x * 91.7) - 0.5) * 0.3);
                float bz = frac(baseZ + (hash11(cycle * 11.31 + seed.x * 57.3) - 0.5) * 0.3);
                float topY = _GroundY + height;
                float y = topY - fr * height;
                float h0 = y - _GroundY;

                // ---- Rotation-translation coupling (the physics that sells it) ----
                // Slip and the descent bob share the rotation angle: both surge when
                // the leaf is edge-on and stall when it is face-on. At a flutter
                // turning point theta' passes through zero, so the leaf briefly
                // hangs — the cusp behaviour from the falling-plate literature.
                float slip = -slipAmp * cos(theta);
                float bob = slipAmp * 0.35 * cos(theta) * smoothstep(0.0, 0.35, h0);
                float yF = y + bob;
                float h = yF - _GroundY;
                float2 slipDir = float2(cos(phase0 * 3.0), sin(phase0 * 3.0));

                // ---- Wind: one global direction + a bounded gust wobble ----
                float2 windDir = _WindDir.xz;
                float wl = length(windDir);
                windDir = (wl > 0.0001) ? windDir / wl : float2(1.0, 0.0);
                float gust = sin(TAU * _GustFreq * t + phase0 * 3.0 + bx * 6.28);
                float2 gustOff = windDir * (_WindStrength * 0.3 * gust);
                float2 drift = windDir * (_WindStrength * t);

                // ---- Camera-centred horizontal wrap ----
                float2 box = max(_BoxSize.xz, float2(1.0, 1.0));
                float2 camXZ = _WorldSpaceCameraPos.xz;
                float2 p = float2(bx, bz) * box + drift;
                float2 rel = (p - camXZ + box * 0.5) - box * floor((p - camXZ + box * 0.5) / box) - box * 0.5;
                float2 worldXZ = camXZ + rel + slipDir * slip + gustOff;

                // ---- Ground handling: flatten, then fade + shrink, never clip ----
                float flatF = 1.0 - smoothstep(0.0, 0.4, h0);
                float thetaFlat = round(theta / 3.14159265) * 3.14159265;
                theta = lerp(theta, thetaFlat, flatF * 0.85);
                float groundScale = smoothstep(0.0, 0.15, h);
                float groundFade = smoothstep(0.0, 0.22, h);

                // ---- Scale: density gate + global multiplier + ground shrink ----
                float scl = _ScaleMul * groundScale * ((densityH <= _Density) ? 1.0 : 0.0);

                // ---- Compose the leaf ----
                float3 lp = v.vertex.xyz * scl;
                lp = rotZ(lp, roll);
                lp = rotX(lp, theta);
                lp = rotY(lp, yaw);
                float3 ln = v.normal;
                ln = rotZ(ln, roll);
                ln = rotX(ln, theta);
                ln = rotY(ln, yaw);
                float3 center = float3(worldXZ.x, yF, worldXZ.y);
                float3 worldPos = center + lp;

                // ---- Fades ----
                float dist = distance(worldPos, _WorldSpaceCameraPos);
                float fadeFar = 1.0 - smoothstep(_FadeNear, _FadeFar, dist);
                float fadeNear = smoothstep(0.25, 0.9, dist);
                float topFade = smoothstep(0.0, 0.45, topY - yF);
                o.fade = fadeFar * fadeNear * groundFade * topFade;
                o.palette = palette;

                // ---- Atlas cell from seed (rows: 0 maple, 1 oval, 2 round, 3 petal) ----
                float row = (petal >= 0.5) ? 3.0 : floor(cellH * 3.0);
                float col = floor(hash11(seed.w * 26.13) * 4.0);
                float2 cellBase = float2(col * 0.25, 1.0 - (row + 1.0) * 0.25);
                o.uv = cellBase + (float2(0.06, 0.06) + v.uv * 0.88) * 0.25;

                o.normal = ln;
                o.worldPos = worldPos;
                o.pos = UnityWorldToClipPos(worldPos);
                return o;
            }

            float4 frag(v2f i) : SV_Target
            {
                float4 tex = tex2D(_MainTex, i.uv);
                float3 tint = lerp(_TintA.rgb, _TintB.rgb, i.palette);
                float3 col = tex.rgb * tint;

                // Cheap wrap lighting against one fixed sun direction; the leaf's
                // own fold normal does the work as it tumbles. No lights, no probes.
                float3 sunDir = normalize(float3(0.45, 0.8, 0.35));
                float3 n = normalize(i.normal);
                float ndl = dot(n, sunDir) * 0.5 + 0.5;
                col *= 0.45 + 0.55 * ndl;

                // Back faces read darker (real leaves differ front to back).
                float3 V = _WorldSpaceCameraPos - i.worldPos;
                float frontFace = (dot(n, normalize(V)) > 0.0) ? 1.0 : 0.0;
                col *= lerp(0.78, 1.0, frontFace);

                // Arm's anti-aliased alpha test: scale alpha by mip level so
                // distant leaves keep their coverage, then sharpen to ~1 pixel.
                float alpha = tex.a;
                float2 dx = ddx(i.uv) * _MainTex_TexelSize.zw;
                float2 dy = ddy(i.uv) * _MainTex_TexelSize.zw;
                float mipLevel = max(0.0, 0.5 * log2(max(dot(dx, dx), dot(dy, dy))));
                alpha *= 1.0 + mipLevel * _MipScale;
                alpha = (alpha - _Cutoff) / max(fwidth(alpha), 0.0001) + _Cutoff;

                // Fades lower the output alpha: with AlphaToMask + MSAA the
                // coverage thins stochastically instead of popping.
                alpha *= i.fade;
                clip(alpha - 0.004);

                return float4(col, alpha);
            }
            ENDCG
        }
    }
}
