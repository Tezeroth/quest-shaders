// ============================================================================
// Quest/Fire - flame/smoke/glow in one shader (Mode 0/1/2) for VRChat
// standalone Quest, Unity 2022.3 Built-in RP. Additive, no GrabPass,
// no depth texture, no heat distortion. Needs FireNoise.png assigned to
// _NoiseTex for the intended look (default gray texture = flat noise).
//
// AI IMPLEMENTATION NOTES (for an AI assistant working in the Unity project)
// ----------------------------------------------------------------------------
// FILES / TEXTURE FIRST
// - Import FireQuest.shader AND FireNoise.png. Noise import settings:
//   sRGB OFF, Wrap Repeat, Bilinear, mipmaps on. Assign to _NoiseTex.
//   Missing texture = flat constant noise; sRGB on shifts noise values.
//
// GEOMETRY FIRST (crossed planes, default)
// - Two Quads crossed at 90 degrees (second rotated Y 90), same material
//   Mode=Flame, delete colliders. Each quad's GameObject origin must sit
//   AT the fuel (wick/logs/furnace mouth) with scale 1,1,1: in Flame mode
//   the vertex shader rebuilds the quad from UVs around the object origin
//   (_Width wide, _Height tall; top fade reaches zero at the top edge), so mesh
//   pivot/vertex positions do not set the base - object origin does.
//   UV contract: UV 0..1, V=0 base, V=1 top.
// - Billboard alternative: tick _Billboard, ONE quad only.
// - _FloorY = floor world Y (usually 0), _FloorFade ~0.25 campfire /
//   0.02 candle: vertical gradient melting flame/smoke into ground.
//   _TopFade ~0.35: same gradient at top so tongues dissolve, not clip.
//
// MODES / PAIRING PIECES (all separate objects/materials)
// - Smoke: Particle System above flame, material duplicate Mode=Smoke,
//   Max Particles ~14 campfire (biggest overdraw risk, do not raise
//   casually), peak alpha >= ~0.4 or additive smoke is invisible.
// - Glow: material duplicate Mode=Glow on a coals-only mesh. It glows
//   the whole mesh (noise from mesh UVs, no mask), so use a separate
//   coals-only mesh, not the whole campfire prop.
// - Embers: Particle System, Max ~80, additive round sprite with a
//   standard particle material (not a Mode of this shader).
// - Lighting: baked warm light pool preferred (zero runtime cost);
//   ONE flickering realtime point light only if world budget allows,
//   irregular curve, never clean sine. No bloom dependence on Quest.
// - Audio crackle, heat damage, cooking/interaction: Udon, separate.
// - Every fire instance needs a different _Seed or fires flicker in sync;
//   duplicate material per fire if seed/preset differs. _HueShift colour
//   must match across flame/smoke/glow materials + ember colour manually.
//
// MATERIAL / QUEUE
// - Queue Transparent (3000), Blend One One (additive), ZWrite Off,
//   Cull Off. Leave Render Queue at From Shader (3000) on every
//   material: additive blending is order-independent, so no queue
//   offsets between flame, smoke and glow.
//
// QUEST COST / OPTIMISATION PASS (defaults unchanged)
// - Overdraw from crossed planes + smoke sprites is the cost. Limit fire
//   count/screen coverage, cap particles as above, third crossed plane
//   only for hero campfire/furnace.
// - Per covered pixel at defaults: Flame 15 noise-texture samples
//   (flicker 6 + sway 3 + two flame-noise layers 3+3), Smoke 9
//   (flicker 6 + sprite noise 3), Glow 9 (flicker 6 + pulse 3).
//   Same 256x256 texture throughout, so cache helps; sample count is
//   the addressing/ALU cost, not 15 separate texture downloads.
// - Snapshot before this pass: FireQuest.shader 14,378 bytes,
//   SHA-256 5fd6ead861a916cf6edf92802c688b800bb99e94a89c30016613de5af8d0c80e;
//   FireNoise.png 108,350 bytes,
//   SHA-256 6b8b21fb40a456dbb43484981f9540887dab6e19e9b01694d1ea2fd9445b3fd4
//   (texture unchanged by this pass). Baseline test of that version
//   was still pending, so default look/behaviour were not changed.
// - Default-path changes are output-identical only (fog caveat
//   below): the flame quad no longer extends 18% above _Height into
//   a strip that was always exactly black before fog (top fade is
//   zero at/above flame top; the colour field below _Height is
//   unchanged). With scene fog on, that strip used to add a faint
//   fog-coloured band above the flame; removing the strip removes
//   that band. Smoke sprite corners and
//   below-floor smoke skip work that multiplied to exactly zero, and
//   zero-valued controls (Opacity, Intensity in Flame, Smoke Amount,
//   Glow Strength in Glow, Flicker Amount, Turbulence, Blue Base)
//   now skip the work they used to multiply away.
// - Opt-in Performance toggles, all default OFF (= previous look):
//   cheap noise 2-octave (Flame 15->10 samples, Smoke/Glow 9->6),
//   simple flicker 1 layer (3 fewer samples in every mode), skip
//   fine flame detail (3 fewer in Flame). All three on: Flame 6,
//   Smoke/Glow 4 samples per covered pixel. Runtime uniform
//   branches, no new keywords/variants. No half precision added.
//   Set the toggles on every material of a fire (flame/smoke/glow)
//   for a consistent trade; skip-fine-detail only affects Flame.
//
// TROUBLESHOOTING
// - Flame floating/sunk: quad GameObject origin not at fuel, or scale
//   not 1,1,1 - see geometry above.
// - Hard cut at floor/top: raise _FloorFade/_TopFade, check _FloorY.
// - Invisible smoke: peak alpha too low / _SmokeAmount 0.
// - Flat, featureless flame: FireNoise.png not assigned to _NoiseTex.
// - Washed/shifted flame: noise texture sRGB left on.
//
// Verification status: NOT compiled in Unity 2022.3, NOT frame-time tested
// on Quest 3 at time of writing, before or after the optimisation pass.
// No frame-time gain is claimed. Check console on import.
// ============================================================================
Shader "Quest/Fire"
{
    Properties
    {
        [Enum(Flame,0,Smoke,1,Glow,2)] _Mode ("Mode (0 Flame, 1 Smoke, 2 Glow)", Float) = 0
        _NoiseTex ("Noise Texture (FireNoise.png, Repeat, sRGB off)", 2D) = "gray" {}
        _Height ("Flame Height (m)", Range(0.01, 3.0)) = 0.72
        _Width ("Flame Width (m)", Range(0.005, 2.0)) = 0.50
        _Intensity ("Intensity", Range(0, 3)) = 1.15
        _HueShift ("Colour / Hue Shift (0 = natural, full spectrum)", Range(0, 1)) = 0
        _Turbulence ("Turbulence", Range(0, 2)) = 1.05
        _RiseSpeed ("Rise Speed", Range(0.1, 3)) = 1
        _WindStrength ("Wind Strength", Range(0, 1)) = 0.12
        _WindDirection ("Wind Direction (-1..1, local X)", Range(-1, 1)) = 0.4
        _TempShift ("Colour Temperature Shift", Range(-1, 1)) = 0
        _BlueBase ("Blue Base Amount", Range(0, 1)) = 0.08
        _GlowStrength ("Glow Strength", Range(0, 2)) = 1
        _FlickerAmount ("Flicker Amount", Range(0, 1)) = 0.55
        _FlickerSpeed ("Flicker Speed", Range(0.1, 3)) = 1
        _Opacity ("Opacity", Range(0, 1)) = 1
        _Seed ("Random Seed", Range(0, 100)) = 7
        _Detail ("Detail / Noise Scale", Range(0.5, 2)) = 1
        _EdgeSoftness ("Edge Softness", Range(0, 1)) = 0.55
        _FloorY ("Floor World Y (m)", Float) = 0
        _FloorFade ("Floor Fade Height (m)", Range(0, 1)) = 0.25
        _TopFade ("Top Fade (fraction of flame height)", Range(0, 0.9)) = 0.35
        _SmokeDarkness ("Smoke Darkness", Range(0, 1)) = 0.5
        _SmokeAmount ("Smoke Amount (Smoke mode)", Range(0, 2)) = 1
        [Toggle] _Billboard ("Billboard (off = crossed planes)", Float) = 0
        _LowColor ("Low Temperature Colour", Color) = (0.85, 0.12, 0.01, 1)
        _HighColor ("High Temperature Colour", Color) = (1.0, 0.93, 0.72, 1)
        [Toggle] _PerfCheapNoise ("Performance: cheap noise (2-octave)", Float) = 0
        [Toggle] _PerfSimpleFlicker ("Performance: simple flicker (1 noise layer)", Float) = 0
        [Toggle] _PerfSkipDetail ("Performance: skip fine flame detail", Float) = 0
    }
    SubShader
    {
        Tags { "Queue"="Transparent" "RenderType"="Transparent" "IgnoreProjector"="True" }
        Blend One One          // additive in all modes; smoke can only brighten, see page guide
        ZWrite Off
        Cull Off
        Pass
        {
            CGPROGRAM
            #pragma vertex vert
            #pragma fragment frag
            #pragma multi_compile_fog
            #include "UnityCG.cginc"

            sampler2D _NoiseTex;
            float _Mode, _Height, _Width, _Intensity, _Turbulence, _RiseSpeed;
            float _WindStrength, _WindDirection, _TempShift, _BlueBase;
            float _GlowStrength, _FlickerAmount, _FlickerSpeed, _Opacity;
            float _Seed, _Detail, _EdgeSoftness, _FloorY, _FloorFade;
            float _SmokeDarkness, _Billboard, _TopFade, _HueShift, _SmokeAmount;
            float _PerfCheapNoise, _PerfSimpleFlicker, _PerfSkipDetail;
            fixed4 _LowColor, _HighColor;

            struct appdata { float4 vertex : POSITION; float2 uv : TEXCOORD0; fixed4 color : COLOR; };
            struct v2f
            {
                float4 pos : SV_POSITION;
                float2 uv : TEXCOORD0;
                float3 worldPos : TEXCOORD1;
                fixed4 color : COLOR;
                UNITY_FOG_COORDS(2)
            };

            float fbm(float2 uv)
            {
                float a = tex2D(_NoiseTex, uv).r;
                float b = tex2D(_NoiseTex, uv * 2.13 + 0.37).r;
                // Opt-in cheap noise: skip the finest octave and
                // renormalise the remaining weights (0.55+0.30=0.85)
                // so the noise range/brightness stays comparable.
                if (_PerfCheapNoise > 0.5) return (a * 0.55 + b * 0.30) * 1.1764706;
                float c = tex2D(_NoiseTex, uv * 4.31 + 0.71).r;
                return a * 0.55 + b * 0.30 + c * 0.15;
            }
            // Hue rotation about the grey axis: white-hot core stays white,
            // brightness structure preserved, colours sweep full spectrum.
            // _HueShift 0 = natural fire; ~0.25 green, ~0.58 blue, ~0.67 purple.
            float3 hueShift(float3 col)
            {
                if (_HueShift < 0.0005) return col;
                float a = _HueShift * 6.2831853;
                float3 k = float3(0.57735027, 0.57735027, 0.57735027);
                float ca = cos(a);
                return col * ca + cross(k, col) * sin(a) + k * dot(k, col) * (1.0 - ca);
            }
            float flicker(float t)
            {
                // Flicker Amount 0 multiplied both noise terms to
                // exactly zero before; skip sampling them.
                if (_FlickerAmount == 0.0) return 1.0;
                float n  = fbm(float2(t * 1.7 * _FlickerSpeed, _Seed * 0.13));
                // Opt-in simple flicker: one noise layer, combined
                // 0.55+0.30 coefficient keeps the same peak range.
                if (_PerfSimpleFlicker > 0.5)
                    return 1.0 + (n - 0.5) * 0.85 * _FlickerAmount;
                float n2 = fbm(float2(t * 4.3 * _FlickerSpeed + 9.0, _Seed * 0.29));
                return 1.0 + (n - 0.5) * 0.55 * _FlickerAmount
                           + (n2 - 0.5) * 0.30 * _FlickerAmount;
            }
            float3 blackbody(float h)
            {
                h = clamp(h + _TempShift * 0.18, 0.0, 1.25);
                float3 c = lerp(float3(0.25,0.015,0.0), _LowColor.rgb, smoothstep(0.0,0.32,h));
                c = lerp(c, float3(1.0,0.42,0.03), smoothstep(0.30,0.58,h));
                c = lerp(c, float3(1.0,0.72,0.18), smoothstep(0.55,0.80,h));
                c = lerp(c, _HighColor.rgb, smoothstep(0.78,1.05,h));
                return c;
            }

            v2f vert(appdata v)
            {
                v2f o;
                o.uv = v.uv;
                o.color = v.color;
                if (_Mode < 0.5)
                {
                    // Unit quad, pivot at base centre, UV 0..1. Scale to metres here
                    // so one prefab serves candle -> furnace via material presets.
                    float3 local = float3((v.uv.x - 0.5) * _Width, v.uv.y * _Height, 0.0); // top fade is zero at the top edge; no black headroom strip
                    float3 origin = mul(unity_ObjectToWorld, float4(0,0,0,1)).xyz;
                    float3 world;
                    if (_Billboard > 0.5)
                    {
                        float3 right = normalize(float3(UNITY_MATRIX_V[0][0], UNITY_MATRIX_V[1][0], UNITY_MATRIX_V[2][0]));
                        right.y = 0; right = normalize(right);
                        world = origin + right * local.x + float3(0, local.y, 0);
                    }
                    else
                    {
                        // Crossed planes: keep mesh orientation (two quads at 90 deg in prefab)
                        float3 scaled = float3(local.x, local.y, v.vertex.z * _Width);
                        world = mul(unity_ObjectToWorld, float4(scaled, 1.0)).xyz;
                    }
                    o.worldPos = world;
                    o.pos = mul(UNITY_MATRIX_VP, float4(world, 1.0));
                }
                else
                {
                    // Smoke particles / glow geometry: use mesh as-is
                    o.worldPos = mul(unity_ObjectToWorld, v.vertex).xyz;
                    o.pos = UnityObjectToClipPos(v.vertex);
                }
                UNITY_TRANSFER_FOG(o, o.pos);
                return o;
            }

            fixed4 frag(v2f i) : SV_Target
            {
                float t = _Time.y;
                // Opacity 0 multiplied every mode to exactly black
                // (additive: adds nothing). Fog is still applied to
                // that black, exactly as before.
                if (_Opacity == 0.0)
                {
                    fixed4 zeroCol = fixed4(0.0, 0.0, 0.0, 1.0);
                    UNITY_APPLY_FOG(i.fogCoord, zeroCol);
                    return zeroCol;
                }
                // Vertical transparency gradient up from the floor: kills the hard
                // billboard cut-off where smoke/flame meets the ground. No depth
                // texture needed (Quest-safe).
                float floorFade = smoothstep(0.0, max(_FloorFade, 0.001), i.worldPos.y - _FloorY);
                float3 col = 0;

                if (_Mode < 0.5)
                {
                  // Intensity 0 multiplied the whole flame (blue zone
                  // included) to exactly black; skip it.
                  if (_Intensity != 0.0)
                  {
                    float fl = flicker(t);
                    float qy = i.uv.y; // 0 at fuel, 1 at flame top = quad top edge
                    float lean = _WindStrength * _WindDirection * qy * qy * 0.9;
                    // Turbulence 0 zeroed sway, the qx noise offset
                    // and erosion exactly; skip all three noise
                    // layers (n/n2 stay 0.5, their neutral value).
                    float sway = 0.0;
                    if (_Turbulence != 0.0)
                        sway = (fbm(float2(t * 0.55 * _RiseSpeed, _Seed * 0.7)) - 0.5)
                               * _Turbulence * 0.10 * qy;
                    float qx = (i.uv.x - 0.5) - lean - sway;
                    // Noise scale tied to flame height in metres
                    float riseScale = 0.35 + 0.65 * pow(0.35 / max(_Height, 0.02), 0.35);
                    float2 nUv = float2(qx * 2.3, qy * 1.55 - t * 0.85 * _RiseSpeed * riseScale)
                                 * _Detail + float2(_Seed * 0.37, _Seed * 0.173);
                    float n  = 0.5;
                    float n2 = 0.5;
                    if (_Turbulence != 0.0)
                    {
                        n = fbm(nUv);
                        // Opt-in: skip the fine detail layer; n2 stays
                        // at its neutral 0.5 so erosion uses n only.
                        if (_PerfSkipDetail < 0.5) n2 = fbm(nUv * 2.4 + 4.7);
                    }
                    qx += (n - 0.5) * _Turbulence * 0.42 * qy;
                    float halfW = 0.26 * pow(max(1.0 - qy, 0.0), 0.52)
                                  * smoothstep(-0.02, 0.10, qy) + 0.001;
                    float dist = abs(qx) / halfW;
                    float erosion = ((n - 0.5) * 1.5 + (n2 - 0.5) * 0.7) * _Turbulence;
                    // Top gradient fade, mirror of the floor fade: tongues
                    // dissolve to zero before the flame top, no hard clip line.
                    float topFade = 1.0 - smoothstep(1.0 - max(_TopFade, 0.001), 1.0, qy);
                    float heat = clamp(1.12 - dist - erosion * qy * 1.25, 0.0, 1.0);
                    heat *= 1.0 - qy * 0.48;
                    heat *= topFade; // cools colour as it dissolves
                    heat = pow(heat, lerp(2.1, 1.15, _EdgeSoftness));
                    heat *= lerp(1.0 - _BlueBase * 0.55, 1.0, smoothstep(0.0, 0.28, qy));
                    float baseFade = smoothstep(-0.01, 0.07, qy);
                    col = blackbody(heat * 1.05) * heat * 1.85;
                    // Blue Base 0 zeroed this zone exactly; skip exp.
                    float blueZone = 0.0;
                    if (_BlueBase != 0.0)
                        blueZone = exp(-max(qy, 0.0) * 6.5)
                                   * smoothstep(0.85, 0.15, dist) * _BlueBase;
                    col += float3(0.12, 0.32, 1.0) * blueZone * 1.5;
                    col = hueShift(col);
                    col *= _Intensity * fl * _Opacity * baseFade * topFade * lerp(0.25, 1.0, floorFade);
                  }
                }
                else if (_Mode < 1.5)
                {
                    // Smoke sprite: soft radial falloff, warm-lit near base,
                    // floor gradient fade so it never slices at the ground.
                    // Exactly-zero regions skip all sampling: Smoke
                    // Amount 0, at/below the floor (floorFade = 0), and
                    // sprite corners outside the radial falloff
                    // (r >= 1 gives a = 0; about 21% of the sprite quad).
                    float2 c = i.uv - 0.5;
                    float r = length(c) * 2.0;
                    if (_SmokeAmount != 0.0 && i.worldPos.y > _FloorY && r < 1.0)
                    {
                        float fl = flicker(t);
                        float n = fbm(i.uv * 2.2 + float2(_Seed * 0.31, -t * 0.05 * _RiseSpeed));
                        float a = smoothstep(1.0, 0.25, r) * smoothstep(0.35, 0.75, n);
                        float3 smokeCol = lerp(float3(0.58,0.50,0.43), float3(0.15,0.14,0.14), _SmokeDarkness);
                        smokeCol += hueShift(float3(1.0,0.42,0.10)) * 0.28 * _GlowStrength * fl * (1.0 - i.uv.y);
                        col = smokeCol * a * 1.6 * _SmokeAmount * _Opacity * floorFade * i.color.a;
                    }
                }
                else
                {
                    // Coal / log glow: pulsing noise, not sine.
                    // Glow Strength 0 zeroed this exactly; skip it.
                    if (_GlowStrength != 0.0)
                    {
                        float fl = flicker(t);
                        float pulse = 0.75 + 0.45 * fbm(i.uv * 6.0 + float2(0, t * 0.25 + _Seed));
                        col = hueShift(float3(1.0, 0.30, 0.04)) * _GlowStrength * 0.55 * pulse * fl * _Opacity;
                    }
                }
                col *= i.color.rgb;
                fixed4 outCol = fixed4(col, 1.0);
                UNITY_APPLY_FOG(i.fogCoord, outCol);
                return outCol;
            }
            ENDCG
        }
    }
    FallBack Off
}
