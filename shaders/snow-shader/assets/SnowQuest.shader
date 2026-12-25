// ============================================================================
// Quest/Snow - volumetric falling snow inside a box volume, for VRChat
// standalone Quest 3, Unity 2022.3 Built-in RP. One pass, no textures,
// no GrabPass, no depth texture, no geometry shader, no particles system.
// All motion is computed in the vertex shader from a static quad mesh, so
// CPU cost is zero and the same mesh loops forever. Scene-light response
// is one directional light only (ForwardBase _LightColor0 /
// _WorldSpaceLightPos0, the single main light in a VRChat Quest world)
// plus an SH ambient term, computed per flake in the vertex shader:
// wrap-diffuse from above plus forward scattering toward the light.
// No extra light loop, no shadow sampling.
//
// HOW IT WORKS
//   The mesh is N camera-facing quads (2 triangles each). Every vertex of a
//   flake carries the SAME base position inside a unit cube; the shader
//   hashes that position for per-flake randomness, animates the flake
//   falling/wrapping inside a metre-sized box volume (_VolumeSize), then
//   expands the quad corners in view space (billboard). Flakes wrap with
//   modulo, so the volume is an endless tiled repeat of falling snow.
//   Alpha fades at the top/bottom of the volume so the wrap never pops,
//   and near the camera so flakes do not smear across the lens.
//
// AXES (world space)
//   Unity is left-handed, Y up: +X right, +Y up, +Z forward. Snow falls
//   along -Y (p.y decreases); _WindX/_WindZ, gust and flutter move flakes
//   horizontally in X/Z only and never change the fall direction. Motion
//   is computed in object-local volume space, so fall is world -Y only
//   if the object has no pitch/roll (yaw about Y is fine). With
//   wind, gust and flutter all zero, flakes fall straight down. The web
//   preview is raw WebGL2 (right-handed, Y up, camera looking down -Z)
//   and uses the same convention: fall = -Y, wind = X/Z.
//
// // GEOMETRY CONTRACT (exact - the shader does nothing useful without this)
//   Per flake: 4 vertices, 2 triangles.
//   POSITION.xyz : flake base position in a UNIT CUBE, each component 0..1,
//                  identical for all 4 corners of the flake. Random spread
//                  gives random snow; the position itself is the seed.
//   UV0.xy       : quad corner, one of (0,0) (1,0) (1,1) (0,1).
//   Normals/tangents/colours are not read.
//   Mesh bounds: set bounds to the volume box (or larger) or Unity will
//   frustum-cull the whole snowfall when the origin leaves the screen.
//   Generate the mesh with the supplied SnowFlakeMeshGenerator.cs (editor
//   menu: Tools > Quest Snow > Generate Flake Mesh), or build the same
//   data in Blender/a script and export it.
//   Place the mesh object where the volume should be: the volume extends
//   from the object origin to origin + _VolumeSize (metres, local axes).
//   Centre it by offsetting the object by -_VolumeSize/2. Do NOT scale the
//   object to resize the volume - change _VolumeSize, or flake sizes and
//   fall speeds (which are in metres) will be wrong.
//
// FBX VERTEX PARTICLES - HONEST VERSION
//   An FBX whose particles are single vertices (one vertex per flake)
//   CANNOT be expanded into quads by this shader: that needs a geometry
//   shader, which Quest/Adreno does not support in Unity, and Unity point
//   sprites are size-capped and unreliable on Quest. The FBX route works
//   only if each particle is exported as a small quad (4 verts, 2 tris)
//   with the contract above - e.g. Blender particle system converted to
//   mesh instances, then baked so each instance is one quad whose 4 verts
//   share the particle position, UVs set to the four corners, positions
//   normalised into the unit cube. Baked FBX vertex ANIMATION (Nico-style)
//   also works but costs memory/bandwidth per frame and cannot loop or
//   retime as cheaply; the procedural wrap here is the cheaper option and
//   is why this shader animates in the vertex shader instead.
//
// COST / QUEST NOTES
//   Vertex cost scales with flake count (4 verts/flake, and the full
//   per-flake maths runs on every corner); fragment cost is tiny soft
//   discs. 3,000-8,000 flakes in view is a sensible Quest range;
//   15,000+ is blizzard territory, test it. Flakes culled by _Density
//   return early, right after the first hash, as degenerate triangles
//   behind the camera - identical output for those flakes (they drew
//   nothing before either), but how much vertex work that actually
//   skips on Adreno depends on thread grouping and is unmeasured.
//   For a permanent reduction, generate a smaller mesh.
//   _CheapMode (default OFF, so the default look is unchanged) is an
//   opt-in quality trade: flutter keeps only its X sway (the Z/Y
//   terms and their trig are skipped), sparkle shimmer is skipped,
//   and the forward-scattering light term is skipped (wrap-diffuse
//   plus SH ambient remain). It is a plain uniform branch, not a
//   keyword, so it adds no shader variants. No frame-time gain is
//   claimed for it - profile on Quest with it on and off.
//   Blend is premultiplied alpha, ZWrite Off, Queue Transparent: flakes
//   do not sort against each other, which is fine for soft white discs,
//   but they will draw over/under other transparents by queue order only.
//   No depth texture means no soft-particle fade against geometry: a
//   flake intersecting a wall/floor shows a hard intersection line,
//   softened only by the volume bottom fade. Keep the volume bottom at
//   or slightly below the floor so flakes fade before they clip.
//   Stereo single-pass instancing macros are included.
//
// AI IMPLEMENTATION NOTES (for an AI assistant working in the Unity project)
// ----------------------------------------------------------------------------
// - Pair with: a snow-covered ground material (the flakes land on nothing
//   visible otherwise), fog matched to _Color for distance blend, and
//   optionally a second, smaller/denser volume around the player spawn
//   for near-field detail instead of one huge volume.
// - Scene light: set _LightResponse for the world's single directional
//   light and _Ambient for SH/ambient fill. No point/spot lights are
//   sampled; that is deliberate for Quest cost.
// - _CheapMode defaults off and existing materials keep the previous
//   look. Turn it on only as a measured Quest trade-off (see COST
//   NOTES); do not convert it to a keyword without checking variant
//   count, and do not add half-precision types as a blanket change.
// - Wind sync: drive _WindX/_WindZ from the same values that bend trees/
//   flags in the world. Use a dedicated material instance; do not modify
//   a shared material at runtime.
// - Ground accumulation, footprints, melt: separate systems/materials,
//   not this shader.
// - Verification status: NOT compiled in Unity 2022.3, NOT frame-time
//   tested on Quest 3 at time of writing. Check console on import.
// ============================================================================
Shader "Quest/Snow"
{
    Properties
    {
        [Header(Volume metres)]
        _VolumeSize ("Volume size XYZ (m)", Vector) = (20, 12, 20, 0)
        _EdgeFade ("Volume top/bottom fade (fraction)", Range(0.01, 0.4)) = 0.12
        [Header(Flakes)]
        _Density ("Density (fraction drawn)", Range(0, 1)) = 0.7
        _SizeMin ("Flake size min (m)", Range(0.002, 0.1)) = 0.012
        _SizeMax ("Flake size max (m)", Range(0.005, 0.2)) = 0.035
        _Opacity ("Opacity", Range(0, 1)) = 0.85
        _Softness ("Edge softness power", Range(0.5, 4)) = 1.6
        _Stretch ("Vertical stretch (motion)", Range(1, 3)) = 1.15
        _SpinSpeed ("Flake spin speed", Range(0, 3)) = 0.4
        [Header(Motion)]
        _FallSpeed ("Fall speed down -Y (m/s)", Range(0.05, 4)) = 0.8
        _WindX ("Wind X sideways (m/s)", Range(-6, 6)) = 0.15
        _WindZ ("Wind Z depth (m/s)", Range(-6, 6)) = 0.05
        _GustAmount ("Gust amount (m/s)", Range(0, 4)) = 0.25
        _GustSpeed ("Gust speed", Range(0.05, 2)) = 0.35
        _FlutterAmount ("Flutter amount (m)", Range(0, 0.5)) = 0.05
        _FlutterSpeed ("Flutter speed (Hz)", Range(0.05, 6)) = 0.55
        [Header(Look)]
        _Color ("Flake colour", Color) = (0.92, 0.96, 1.0, 1)
        _Brightness ("Brightness", Range(0, 3)) = 1.0
        _LightResponse ("Scene light response (1 directional)", Range(0, 2)) = 0.65
        _Ambient ("Ambient / SH response", Range(0, 2)) = 0.55
        _Sparkle ("Sparkle", Range(0, 1)) = 0.25
        _NearFade ("Camera near fade (m)", Range(0.05, 3)) = 0.45
        _FarFade ("Distance fade start (m)", Range(3, 80)) = 28
        _Seed ("Seed offset", Range(0, 100)) = 0
        [Header(Performance)]
        [Toggle] _CheapMode ("Cheap mode (less flutter, no sparkle/scatter)", Float) = 0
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
            #include "UnityCG.cginc"
            #include "UnityLightingCommon.cginc"

            float4 _VolumeSize;
            float _EdgeFade, _Density, _SizeMin, _SizeMax, _Opacity;
            float _Softness, _Stretch, _SpinSpeed;
            float _FallSpeed, _WindX, _WindZ, _GustAmount, _GustSpeed;
            float _FlutterAmount, _FlutterSpeed;
            fixed4 _Color;
            float _Brightness, _LightResponse, _Ambient, _Sparkle, _NearFade, _FarFade, _Seed;
            float _CheapMode;

            struct appdata
            {
                float4 vertex : POSITION; // unit-cube base pos, same per flake
                float2 uv : TEXCOORD0;    // quad corner 0..1
                UNITY_VERTEX_INPUT_INSTANCE_ID
            };

            struct v2f
            {
                float4 pos : SV_POSITION;
                float2 corner : TEXCOORD0; // -1..1
                float alpha : TEXCOORD1;
                float sparkle : TEXCOORD2;
                fixed3 lightCol : TEXCOORD3;
                UNITY_FOG_COORDS(4)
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

                // Density early-out: a culled flake drew nothing before
                // (degenerate, behind the camera, alpha 0), so returning
                // the same degenerate result here, before the remaining
                // hashes/motion/lighting, is output-identical. The other
                // interpolators are set only so nothing is uninitialised;
                // no fragment is ever rasterised from these triangles.
                if (r1 > _Density)
                {
                    o.pos = float4(0, 0, -10, 1);
                    o.corner = float2(0, 0);
                    o.alpha = 0;
                    o.sparkle = 0.5;
                    o.lightCol = fixed3(0, 0, 0);
                    UNITY_TRANSFER_FOG(o, o.pos);
                    return o;
                }

                bool cheap = _CheapMode > 0.5;
                float r2 = hash13(base * 269.5 + _Seed + 17.0);
                float r3 = hash13(base * 419.2 + _Seed + 43.0);
                float r4 = hash13(base * 733.7 + _Seed + 91.0);

                float3 vol = max(_VolumeSize.xyz, 0.001);
                float t = _Time.y;

                // Bigger flakes fall a little faster (real snow behaviour).
                float sizeT = r2;
                float size = lerp(_SizeMin, _SizeMax, sizeT);
                float fall = _FallSpeed * lerp(0.65, 1.35, sizeT) * lerp(0.8, 1.2, r3);

                float3 p = base * vol;
                p.y = vol.y - fmod(vol.y - p.y + t * fall, vol.y);

                // Wind + gust: horizontal X/Z only, wrapped in volume.
                // Gust is a velocity (m/s) integrated analytically so
                // displacement stays bounded (t * gust(t) would make
                // sideways speed grow with elapsed time).
                float gustOmega = max(_GustSpeed * 6.2831, 0.001);
                float gustDisp = -cos(t * gustOmega + r1 * 6.2831)
                               * _GustAmount / gustOmega;
                p.x = fmod(p.x + t * _WindX + gustDisp, vol.x);
                p.z = fmod(p.z + t * _WindZ + gustDisp * 0.6, vol.z);
                if (p.x < 0) p.x += vol.x;
                if (p.z < 0) p.z += vol.z;

                // Flutter: per-flake sideways sway, continuous in time.
                // Cheap mode keeps only the X sway and skips the Z/Y
                // terms (two trig calls per vertex).
                float ph = r4 * 6.2831;
                p.x += sin(t * _FlutterSpeed * 6.2831 * lerp(0.6, 1.4, r1) + ph) * _FlutterAmount;
                if (!cheap)
                {
                    p.z += cos(t * _FlutterSpeed * 5.1 * lerp(0.6, 1.4, r3) + ph * 1.7) * _FlutterAmount * 0.7;
                    p.y += sin(t * _FlutterSpeed * 3.7 + ph * 2.3) * _FlutterAmount * 0.25;
                }

                float3 worldPos = mul(unity_ObjectToWorld, float4(p, 1.0)).xyz;
                float4 viewPos = mul(UNITY_MATRIX_V, float4(worldPos, 1.0));

                // Billboard expansion in view space, slow per-flake spin.
                float2 corner = v.uv * 2.0 - 1.0;
                float ang = ph + t * _SpinSpeed * lerp(-1.0, 1.0, r3);
                float ca = cos(ang), sa = sin(ang);
                float2 rc = float2(corner.x * ca - corner.y * sa,
                                   corner.x * sa + corner.y * ca);
                viewPos.xy += rc * float2(size, size * _Stretch);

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

                // Cheap mode: no sparkle shimmer (0.5 is the neutral
                // value in the fragment brightness term), skipping the
                // per-vertex sin. The Sparkle slider then has no effect.
                if (cheap) o.sparkle = 0.5;
                else o.sparkle = 0.5 + 0.5 * sin(t * lerp(2.0, 7.0, r4) + ph * 9.0);

                // Cheap scene light: ONE directional (ForwardBase) + SH
                // ambient, per flake in the vertex shader. _WorldSpaceLightPos0
                // is the light direction for a directional light (w = 0).
                float3 lightDir = normalize(_WorldSpaceLightPos0.xyz);
                float wrap = 0.5 + 0.5 * lightDir.y; // flakes lit from above
                // Cheap mode skips forward scattering (the view-direction
                // normalise and the pow); wrap-diffuse + SH remain, so
                // flakes no longer brighten when looking toward the light.
                float scatter = 0.0;
                if (!cheap)
                {
                    float3 viewDir = normalize(_WorldSpaceCameraPos - worldPos);
                    scatter = pow(saturate(dot(viewDir, -lightDir)), 4.0);
                }
                float3 ambient = ShadeSH9(float4(0, 1, 0, 1));
                o.lightCol = ambient * _Ambient
                           + _LightColor0.rgb * _LightResponse * (wrap * 0.75 + scatter * 0.6);
                UNITY_TRANSFER_FOG(o, o.pos);
                return o;
            }

            fixed4 frag(v2f i) : SV_Target
            {
                float r2 = dot(i.corner, i.corner);
                float disc = pow(saturate(1.0 - r2), _Softness);
                float a = disc * _Opacity * i.alpha;
                if (a < 0.003) discard;
                float bright = _Brightness * (1.0 + _Sparkle * (i.sparkle - 0.5));
                fixed3 col = _Color.rgb * bright * i.lightCol;
                UNITY_APPLY_FOG(i.fogCoord, col);
                return fixed4(col * a, a); // premultiplied
            }
            ENDCG
        }
    }
    FallBack Off
}
