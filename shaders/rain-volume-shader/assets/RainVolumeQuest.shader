// ============================================================================
// Quest/RainVolume - volumetric falling rain inside a box volume, for
// VRChat standalone Quest 3, Unity 2022.3 Built-in RP. One pass, no
// textures, no GrabPass, no depth texture, no geometry shader, no
// particle system. All motion is computed in the vertex shader from a
// static quad mesh, so there is no per-drop CPU simulation (normal
// rendering/draw-call cost remains) and the same mesh loops forever.
// Each drop is an elongated billboard streak aligned to its velocity
// vector in view space. Scene-light response is one directional light
// only (ForwardBase _LightColor0 / _WorldSpaceLightPos0, the single main
// light in a VRChat Quest world) plus an SH ambient term, per drop in
// the vertex shader. No extra light loop, no shadow sampling.
//
// HOW IT WORKS
//   The mesh is N quads (2 triangles each). Every vertex of a drop
//   carries the SAME base position inside a unit cube; the shader hashes
//   that position for per-drop randomness, animates the drop falling and
//   wrapping inside a metre-sized box volume (_VolumeSize), then expands
//   the quad in view space: long axis along the projected velocity
//   (fall + wind + gust), short axis across it. Drops wrap with modulo,
//   so the volume is an endless tiled repeat of falling rain. Alpha
//   fades at the top/bottom of the volume so the wrap never pops, and
//   near the camera so streaks do not smear across the lens.
//
// AXES (world space) - read this before touching the motion code
//   Unity is left-handed, Y up: +X right, +Y up, +Z forward. Rain falls
//   along -Y (p.y decreases at _FallSpeed m/s); _WindX/_WindZ and gust
//   move drops horizontally in X/Z only and never change the fall
//   direction. There is no Wind Y. Motion is computed in object-local
//   volume space, so fall is world -Y only if the object has no
//   pitch/roll (yaw about Y is fine). With wind and gust at zero, drops
//   fall straight down and the streaks are vertical. The web preview is
//   raw WebGL2 (right-handed, Y up, camera looking down -Z) and uses the
//   same convention: fall = -Y, wind = X/Z.
//
// GEOMETRY CONTRACT (exact - the shader does nothing useful without this)
//   Per drop: 4 vertices, 2 triangles.
//   POSITION.xyz : drop base position in a UNIT CUBE, each component 0..1,
//                  identical for all 4 corners of the drop. Random spread
//                  gives random rain; the position itself is the seed.
//   UV0.xy       : quad corner, one of (0,0) (1,0) (1,1) (0,1).
//                  UV0.x is across the streak, UV0.y is along it.
//   Normals/tangents/colours are not read.
//   Mesh bounds: set bounds to the volume box (or larger) or Unity will
//   frustum-cull the whole rainfall when the origin leaves the screen.
//   Generate the mesh with the supplied RainDropMeshGenerator.cs (editor
//   menu: Tools > Quest Rain > Generate Drop Mesh (4000, lighter) /
//   (8000) / (16000, downpour)), or build the same
//   data in Blender/a script and export it. The snow volume mesh
//   (Quest/Snow) obeys the identical contract and can be reused.
//   Place the mesh object where the volume should be: the volume extends
//   from the object origin to origin + _VolumeSize (metres, local axes).
//   Centre it by offsetting the object by -_VolumeSize/2 in X/Z. Do NOT
//   scale the object to resize the volume - change _VolumeSize, or drop
//   lengths and fall speeds (which are in metres) will be wrong.
//
// FBX VERTEX PARTICLES - HONEST VERSION
//   An FBX whose particles are single vertices (one vertex per drop)
//   CANNOT be expanded into streak quads by this shader: that needs a
//   geometry shader, which Quest/Adreno does not support in Unity, and
//   Unity point sprites are size-capped and unreliable on Quest. The FBX
//   route works only if each particle is exported as a small quad
//   (4 verts, 2 tris) with the contract above - e.g. a Blender particle
//   system converted to mesh instances, then baked so each instance is
//   one quad whose 4 verts share the particle position, UVs set to the
//   four corners, positions normalised into the unit cube. Baked FBX
//   vertex ANIMATION (Nico-style) also works but costs memory/bandwidth
//   per frame and cannot loop or retime as cheaply; the procedural wrap
//   here is the cheaper option and is why this shader animates in the
//   vertex shader instead.
//
// COST / QUEST NOTES
//   Vertex cost scales with drop count (4 verts/drop); fragment cost is
//   thin streaks, very little fill. 4,000-10,000 drops in view is a
//   sensible Quest range; 16,000+ is downpour territory, test it.
//   _Density collapses unwanted drops to degenerate triangles in the
//   vertex shader (saves fill, not vertex cost) - for a permanent
//   reduction, generate a smaller mesh. Blend is premultiplied alpha,
//   ZWrite Off, Queue Transparent+20: drops do not sort against each
//   other, which is fine for faint streaks, but they draw over/under
//   other transparents by queue order only. No depth texture means no
//   soft-particle fade against geometry: a streak crossing a wall/floor
//   shows a hard intersection, softened only by the volume bottom fade.
//   Keep the volume bottom at or slightly below the floor so drops fade
//   before they clip. Pair with a wet-floor/puddle material for splash
//   and ripple read; this shader is the falling rain only.
//   Stereo single-pass instancing macros are included.
//
// AI IMPLEMENTATION NOTES (for an AI assistant working in the Unity project)
// ----------------------------------------------------------------------------
// - Pair with: the raindrops-on-floor overlay (Quest/RainFloor,
//   RainFloorQuest.shader) on a plane at the volume base for puddles
//   and ripples where drops land: same X/Z footprint as the volume,
//   plane 0.01-0.02 m above the existing floor, floor _RainQuantity
//   near this material's _Density (about 0.65-0.75 at the default
//   0.7), _RippleSpeed 1, _RippleLife about 1.1 s at 7 m/s fall,
//   _PuddleCoverage about 0.42 by default. Keep them
//   as two shaders/objects: the volume is vertex-bound streaks, the
//   plane is fragment-bound reflection/ripples; merging them would
//   force one material to pay both costs everywhere and could not reuse
//   the floor overlay over existing PBR ground. Also fog matched to
//   _Color, and optionally a second smaller/denser volume around spawn
//   for near-field detail instead of one huge volume.
// - Scene light: set _LightResponse for the world's single directional
//   light and _Ambient for SH/ambient fill. No point/spot lights are
//   sampled; that is deliberate for Quest cost. Streaks brighten when
//   looking toward the light (forward scattering), like real rain.
// - Wind sync: drive _WindX/_WindZ from the same values that bend
//   trees/flags and slant the snow volume, so weather agrees. Use a
//   dedicated material instance; do not modify a shared material at
//   runtime. Rain sound, splashes, drips off roofs: separate systems.
// - Verification status: NOT compiled in Unity 2022.3.22f1, NOT
//   uploaded via VRChat Worlds SDK 3.10.6, and NOT frame-time tested
//   on standalone Quest at time of writing. Check console on import.
//
// OPTIMISATION PASS (defaults unchanged)
//   Baseline snapshot before this pass: RainVolumeQuest.shader 16,002
//   bytes, SHA-256 ca27dbfa040aca76dcfc1382cddf55b3134ec1dc4b8261b76ee
//   572bd4d4145d7; RainDropMeshGenerator.cs 3,397 bytes, SHA-256
//   daa44097017af559e71d99dfafe86ae81f538b8e6cd3bae26c7f4920265393e3
//   (generator unchanged by this pass; mesh contract unchanged, so
//   existing generated/Route B meshes and saved materials still work).
//   The previous version had NOT yet been baseline-tested in Unity /
//   on Quest when this pass was made, so there is no tested baseline
//   to compare against - test defaults first, then the toggles.
//   Changed, output-identical at defaults: density-culled drops now
//   return before the remaining hashes/motion/lighting (they were
//   collapsed to a degenerate triangle at the end anyway); drops whose
//   fade alpha is exactly 0 collapse before lighting/rasterisation
//   (every fragment discarded anyway); the fragment shader discards
//   before its pow() when opacity*alpha is already under the discard
//   threshold (across/along are both <= 1, so the result is the same).
//   New opt-in toggles, both OFF by default (= previous look):
//   _CheapMotion removes gust + wobble (4 trig calls per vertex) -
//   rain still falls and slants on steady wind, but no gust swell or
//   per-drop sway. _CheapStreak replaces the fragment pow()/smoothstep
//   streak profile with a polynomial/linear approximation - slightly
//   harder taper, Softness slider has no effect while it is on.
//   Both are shader_feature_local keywords, so only variants a
//   material actually uses are built. No half precision was added;
//   the existing fixed4 colour/light varyings are untouched.
//   No frame-time gain is claimed: none was measured. Profile in
//   headset with the toggles off, then on, same scene and viewpoint.
// ============================================================================
Shader "Quest/RainVolume"
{
    Properties
    {
        [Header(Volume metres)]
        _VolumeSize ("Volume size XYZ (m)", Vector) = (20, 12, 20, 0)
        _EdgeFade ("Volume top/bottom fade (fraction)", Range(0.01, 0.4)) = 0.08
        [Header(Drops)]
        _Density ("Density (fraction drawn)", Range(0, 1)) = 0.7
        _LengthMin ("Streak length min (m)", Range(0.02, 1.5)) = 0.18
        _LengthMax ("Streak length max (m)", Range(0.05, 2.5)) = 0.45
        _Width ("Streak half width (m)", Range(0.0005, 0.02)) = 0.0035
        _Opacity ("Opacity", Range(0, 1)) = 0.5
        _Softness ("Across softness power", Range(0.5, 4)) = 1.4
        _HeadBright ("Head brightness (leading end)", Range(0, 2)) = 0.6
        [Header(Motion)]
        _FallSpeed ("Fall speed down -Y (m/s)", Range(0.5, 20)) = 7
        _WindX ("Wind X sideways (m/s)", Range(-12, 12)) = 0.4
        _WindZ ("Wind Z depth (m/s)", Range(-12, 12)) = 0.1
        _GustAmount ("Gust amount (m/s)", Range(0, 8)) = 0.6
        _GustSpeed ("Gust speed", Range(0.05, 2)) = 0.3
        _WobbleAmount ("Wobble amount (m)", Range(0, 0.1)) = 0.01
        _WobbleSpeed ("Wobble speed (Hz)", Range(0.05, 8)) = 1.2
        [Header(Look)]
        _Color ("Drop colour", Color) = (0.75, 0.85, 1.0, 1)
        _Brightness ("Brightness", Range(0, 3)) = 1.0
        _LightResponse ("Scene light response (1 directional)", Range(0, 2)) = 0.8
        _Ambient ("Ambient / SH response", Range(0, 2)) = 0.5
        _NearFade ("Camera near fade (m)", Range(0.05, 3)) = 0.6
        _FarFade ("Distance fade start (m)", Range(3, 80)) = 30
        _Seed ("Seed offset", Range(0, 100)) = 0
        [Header(Performance opt in default off)]
        [Toggle(_RAIN_CHEAP_MOTION)] _CheapMotion ("Cheap motion: no gust/wobble (faster)", Float) = 0
        [Toggle(_RAIN_CHEAP_STREAK)] _CheapStreak ("Cheap streak shading (faster)", Float) = 0
    }
    SubShader
    {
        Tags { "RenderType"="Transparent" "Queue"="Transparent+20" }
        LOD 100
        Blend One OneMinusSrcAlpha
        ZWrite Off
        ZTest LEqual
        Cull Off

        Pass
        {
            Tags { "LightMode"="ForwardBase" }
            CGPROGRAM
            #pragma vertex vert
            #pragma fragment frag
            #pragma target 3.0
            #pragma multi_compile_fog
            #pragma shader_feature_local _RAIN_CHEAP_MOTION
            #pragma shader_feature_local _RAIN_CHEAP_STREAK
            #include "UnityCG.cginc"
            #include "UnityLightingCommon.cginc"

            float4 _VolumeSize;
            float _EdgeFade, _Density, _LengthMin, _LengthMax, _Width;
            float _Opacity, _Softness, _HeadBright;
            float _FallSpeed, _WindX, _WindZ, _GustAmount, _GustSpeed;
            float _WobbleAmount, _WobbleSpeed;
            fixed4 _Color;
            float _Brightness, _LightResponse, _Ambient, _NearFade, _FarFade, _Seed;

            struct appdata
            {
                float4 vertex : POSITION; // unit-cube base pos, same per drop
                float2 uv : TEXCOORD0;    // quad corner 0..1 (x across, y along)
                UNITY_VERTEX_INPUT_INSTANCE_ID
            };

            struct v2f
            {
                float4 pos : SV_POSITION;
                float2 corner : TEXCOORD0; // x across -1..1, y along -1..1
                float alpha : TEXCOORD1;
                fixed3 lightCol : TEXCOORD2;
                UNITY_FOG_COORDS(3)
                UNITY_VERTEX_OUTPUT_STEREO
            };

            float hash13(float3 p)
            {
                p = frac(p * 0.1031);
                p += dot(p, p.zyx + 31.32);
                return frac((p.x + p.y) * p.z);
            }

            v2f vert(appdata v)
            {
                v2f o;
                UNITY_SETUP_INSTANCE_ID(v);
                UNITY_INITIALIZE_VERTEX_OUTPUT_STEREO(o);

                float3 base = saturate(v.vertex.xyz);
                float r1 = hash13(base * 127.1 + _Seed);

                // Density early-out (output-identical): culled drops
                // were collapsed to this same degenerate position at
                // the end of the old code, after all motion/lighting
                // maths. Returning here skips that work; all 4 corners
                // share r1, so the whole quad collapses together and
                // no fragment is ever produced, exactly as before.
                if (r1 > _Density)
                {
                    o.pos = float4(0, 0, -10, 1);
                    o.corner = v.uv * 2.0 - 1.0;
                    o.alpha = 0;
                    o.lightCol = fixed3(0, 0, 0);
                    UNITY_TRANSFER_FOG(o, o.pos);
                    return o;
                }

                float r2 = hash13(base * 269.5 + _Seed + 17.0);
                float r3 = hash13(base * 419.2 + _Seed + 43.0);
                float r4 = hash13(base * 733.7 + _Seed + 91.0);

                float3 vol = max(_VolumeSize.xyz, 0.001);
                float t = _Time.y;

                // Longer streaks fall a little faster (bigger drops).
                float lengthM = lerp(_LengthMin, _LengthMax, r2);
                float fall = _FallSpeed * lerp(0.75, 1.25, r2) * lerp(0.85, 1.15, r3);

                // Fall: -Y only. p.y decreases, wrapped in the volume.
                float3 p = base * vol;
                p.y = vol.y - fmod(vol.y - p.y + t * fall, vol.y);

                // Wind + gust: horizontal X/Z only, wrapped in volume.
                // Gust is a velocity (m/s) integrated analytically so
                // displacement stays bounded (t * gust(t) would make
                // sideways speed grow with elapsed time). gustVel is the
                // exact derivative of gustDisp, used to slant the streak.
                // Cheap motion (opt-in, default off): gust and wobble
                // are removed entirely - no trig, steady wind only.
                // With the toggle off this is the previous code.
                float gustDisp = 0;
                float gustVel = 0;
                #if !defined(_RAIN_CHEAP_MOTION)
                float gustOmega = max(_GustSpeed * 6.2831, 0.001);
                float gustPhase = t * gustOmega + r1 * 6.2831;
                gustDisp = -cos(gustPhase) * _GustAmount / gustOmega;
                gustVel = sin(gustPhase) * _GustAmount;
                #endif
                p.x = fmod(p.x + t * _WindX + gustDisp, vol.x);
                p.z = fmod(p.z + t * _WindZ + gustDisp * 0.6, vol.z);
                if (p.x < 0) p.x += vol.x;
                if (p.z < 0) p.z += vol.z;

                #if !defined(_RAIN_CHEAP_MOTION)
                // Small per-drop wobble, horizontal only.
                float ph = r4 * 6.2831;
                p.x += sin(t * _WobbleSpeed * 6.2831 + ph) * _WobbleAmount;
                p.z += cos(t * _WobbleSpeed * 5.1 + ph * 1.7) * _WobbleAmount * 0.7;
                #endif

                // Velocity (local space): fall -Y, wind/gust X/Z.
                float3 vel = float3(_WindX + gustVel, -fall, _WindZ + gustVel * 0.6);

                float3 worldPos = mul(unity_ObjectToWorld, float4(p, 1.0)).xyz;
                float3 worldVel = mul((float3x3)unity_ObjectToWorld, vel);
                float4 viewPos = mul(UNITY_MATRIX_V, float4(worldPos, 1.0));
                float3 viewVel = mul((float3x3)UNITY_MATRIX_V, worldVel);

                // Streak expansion in view space, long axis along the
                // projected velocity so wind slants the streaks.
                float2 axis = viewVel.xy;
                float axisLen = length(axis);
                axis = axisLen > 0.0001 ? axis / axisLen : float2(0, -1);
                float2 perp = float2(-axis.y, axis.x);
                float2 corner = v.uv * 2.0 - 1.0; // x across, y along
                viewPos.xy += perp * (corner.x * _Width)
                            + axis * (corner.y * lengthM * 0.5);

                o.pos = mul(UNITY_MATRIX_P, viewPos);
                o.corner = corner;

                // Fades: volume top/bottom (wrap), camera near, far distance.
                float yFrac = saturate(p.y / vol.y);
                float edge = smoothstep(0.0, _EdgeFade, yFrac)
                           * smoothstep(1.0, 1.0 - _EdgeFade, yFrac);
                float dist = length(viewPos.xyz);
                float nearF = smoothstep(_NearFade * 0.35, _NearFade, dist);
                float farF = 1.0 - smoothstep(_FarFade, _FarFade * 1.7, dist);
                o.alpha = edge * nearF * farF;

                // Fully faded drops (output-identical): alpha exactly
                // 0 means every fragment's alpha was 0 and discarded,
                // so collapse before lighting/rasterisation instead.
                // Covers far-faded volumes and drops at the lens.
                if (o.alpha <= 0)
                {
                    o.pos = float4(0, 0, -10, 1);
                    o.lightCol = fixed3(0, 0, 0);
                    UNITY_TRANSFER_FOG(o, o.pos);
                    return o;
                }

                // Cheap scene light: ONE directional (ForwardBase) + SH
                // ambient, per drop in the vertex shader.
                // _WorldSpaceLightPos0 is the light direction for a
                // directional light (w = 0). Rain reads mainly by forward
                // scattering when looking toward the light.
                float3 lightDir = normalize(_WorldSpaceLightPos0.xyz);
                float3 viewDir = normalize(_WorldSpaceCameraPos - worldPos);
                float scatter = pow(saturate(dot(viewDir, -lightDir)), 3.0);
                float3 ambient = ShadeSH9(float4(0, 1, 0, 1));
                o.lightCol = ambient * _Ambient
                           + _LightColor0.rgb * _LightResponse * (0.35 + scatter * 0.9);
                UNITY_TRANSFER_FOG(o, o.pos);
                return o;
            }

            fixed4 frag(v2f i) : SV_Target
            {
                // Early discard (output-identical): across and along
                // are both <= 1, so if opacity*alpha is already under
                // the threshold below, the final alpha was too.
                if (_Opacity * i.alpha < 0.003) discard;
                // Across: soft thin profile. Along: tapered ends, brighter
                // head at the leading (velocity) end, corner.y = +1.
                #if defined(_RAIN_CHEAP_STREAK)
                // Cheap streak (opt-in, default off): polynomial /
                // linear approximation of the profile below. Slightly
                // harder taper; _Softness has no effect in this mode.
                float baseProfile = saturate(1.0 - i.corner.x * i.corner.x);
                float across = baseProfile * (0.5 + 0.5 * baseProfile);
                float along = saturate((i.corner.y + 1.0) * 2.2222)
                            * saturate((1.0 - i.corner.y) * 4.0);
                float head = 1.0 + _HeadBright * saturate((i.corner.y - 0.2) * 1.25);
                #else
                float across = pow(saturate(1.0 - i.corner.x * i.corner.x), _Softness);
                float along = smoothstep(-1.0, -0.55, i.corner.y)
                            * smoothstep(1.0, 0.75, i.corner.y);
                float head = 1.0 + _HeadBright * smoothstep(0.2, 1.0, i.corner.y);
                #endif
                float a = across * along * _Opacity * i.alpha;
                if (a < 0.003) discard;
                fixed3 col = _Color.rgb * _Brightness * head * i.lightCol;
                UNITY_APPLY_FOG(i.fogCoord, col);
                return fixed4(col * a, a); // premultiplied
            }
            ENDCG
        }
    }
    FallBack Off
}
