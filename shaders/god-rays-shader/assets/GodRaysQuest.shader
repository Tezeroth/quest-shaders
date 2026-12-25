// ============================================================================
// Quest/GodRays - REAL 3D geometry light shafts (fake volumetrics) for
// VRChat standalone Quest, Unity 2022.3.22f1, Built-in Render Pipeline,
// VRChat Worlds SDK 3.10.6.
//
// WHAT THIS IS
//   A shaft is a MESH (cone/frustum for a lamp or spot source, window-shaped
//   prism for sunlight through a window) rendered with this unlit, additive,
//   double-sided, depth-write-off shader. It is a real 3D object: it reads
//   from the side, from behind and from inside. It is NOT a screen-space
//   radial-blur post effect and NOT raymarched volumetrics - neither is
//   available to VRChat Quest worlds (no world-owned camera pass, no
//   post-processing on Quest, GrabPass does not work on Quest).
//
// SHADER RECIPE (alpha is the product of these terms)
//   facing  = pow(abs(dot(N, V)), _FacingPower)   // NOT rim fresnel:
//             // brightness peaks facing the camera, fades at silhouette
//   axial   = pow(1 - uv.y, _Falloff) with smooth end fades at both ends
//   across  = per-face CENTRE-WEIGHTED dome for prism/faceted meshes:
//             pow(1 - au^2, 0.7 / _EdgeSoftness), au = 0 at the face
//             centre, 1 at its edges - bright core, soft edges, so a
//             flat prism face reads as light, not as a glass sheet
//   dispersion = real light SPREADS as it travels; a shaft is not a
//             laser. _Dispersion (0-2, default 1) does two things:
//             (a) the VERTEX stage widens the cross-section away from
//             the shaft centreline (object-space X/Z; the shaft axis
//             is +Y) by 1 + _Dispersion * 0.9 * uv.y - at the default
//             the far end is ~1.9x wider again than the mesh's own
//             taper, at 0 the mesh renders exactly as modelled;
//             (b) the FRAGMENT stage softens with distance travelled:
//             the across-dome exponent, the facing exponent and the
//             tail end-fade all relax as uv.y grows (scaled by
//             _Dispersion), and the dust contribution rises slightly,
//             so edges near the source stay comparatively defined
//             while the far end is diffuse. 0 = parallel laser-tight
//             beam; ~1 = natural sunbeam; 2 = broad hazy wash. The
//             only data the mechanism needs is UV.y, which the UV
//             contract below already guarantees on every shaft mesh.
//   dust    = lerp(1, noise, _DustAmount), noise = ONE shared 256x256
//             tiling texture sampled twice on world-space coords and
//             scrolled slowly with _Time (world-space, so dust stays in
//             the world while the viewer moves, and the inside view works)
//   near    = saturate((eyeDepth - _NearFadeStart)
//                      / (_NearFadeEnd - _NearFadeStart))
//   dither  = interleaved gradient noise, +/- 0.5/255, added LAST, static
//             (not animated - animated dither shimmers in VR)
//   alpha   = _Intensity * 0.5 * facing * axial * across * dust * near
//             * (soft-depth term, variant only - see below)
//   The 0.5 compensates for double-sided rendering: a through-view crosses
//   two faces, so each face is drawn at half strength.
//   Output convention: fragment returns (_Color.rgb, alpha) and the blend
//   state is SrcAlpha One, so the added light is _Color.rgb * alpha.
//
// INTENSITY STAGING. The falloff terms multiply down hard (facing x
// axial x dome x dust at mid-shaft is roughly a tenth of the source
// value), so _Intensity is staged to compensate: default 1.6 on a
// 0-3 range puts mid-shaft at a strong, clearly visible level against
// a normally lit room, with the source end bright. ~0.2-0.5 is the
// subtle end; 2.5-3 is dramatic. Additive blending still has no
// tonemapping safety net on Quest VRChat (post-processing is PC-only),
// so overlapping shafts stack and clip to flat white - drop Intensity
// on shafts that cross each other.
//
// SOFT-DEPTH FADE IS AN OFF-BY-DEFAULT VARIANT. _CameraDepthTexture is
// NOT guaranteed in a VRChat Quest world: Built-in RP only generates it
// when a shadow-casting realtime light exists or an Udon behaviour sets
// VRCCameraSettings.ScreenCamera.DepthTextureMode |= Depth. Enable the
// SOFTDEPTH_ON keyword on the material ONLY if your world does one of
// those. The default (keyword off) never samples depth; instead, author
// shafts to end slightly INSIDE the floor/geometry they hit, where the
// axial falloff is already ~0, so no hard intersection line shows.
//
// GEOMETRY / UV CONTRACT
//   UV.y = 0 at the SOURCE (window / lamp lens), 1 at the far end.
//   UV.x runs across each face 0->1 on prisms; wraps around cones.
//   Package meshes: GodRays_ConeFrustum.obj (16-sided open cone,
//   source radius 0.15 m, tail radius 0.7 m, length 3 m) and
//   GodRays_WindowPrism.obj (rectangular frustum, source 1.2 x 1.5 m,
//   tail 1.8 x 2.25 m, length 4 m). 1 unit = 1 metre. No end caps.
//   Normals must be smooth/radial - flat normals make visible facets.
//
// PLACEMENT
//   Prism: position at the window, aim along the SUN direction (match
//   your baked light direction and the bright patch on the floor).
//   Cone: apex (small end) at the lamp/spot fixture, axis along the
//   fixture's forward. End every shaft inside the geometry it hits.
//   No colliders, Cast Shadows OFF, Receive Shadows OFF.
//
// COST = screen coverage x layers (2 for double-sided, x N overlapping
// shafts) x ~10-25 ALU + 2 texture samples per fragment. Triangles are
// irrelevant (a shaft is a few hundred). Keep a handful of shafts per
// view and total shaft coverage a minority of the screen. One 256x256
// noise texture (ASTC) is shared by every shaft.
//
// STEREO: single-pass instanced macros are included and the view vector
// uses the per-eye _WorldSpaceCameraPos - do not replace it with a
// script-passed camera position or both eyes share one fresnel.
//
// VERIFICATION STATUS: not compiled in Unity 2022.3.22f1, not uploaded
// through Worlds SDK 3.10.6, not frame-time tested on Quest 3. Check the
// Unity Console on import and test in-headset before shipping a world.
// ============================================================================
Shader "Quest/GodRays"
{
    Properties
    {
        [Header(Shaft)]
        [HDR] _Color ("Shaft colour", Color) = (1, 0.89, 0.69, 1)
        _Intensity ("Intensity", Range(0, 3)) = 1.6
        _Falloff ("Axial falloff power", Range(0.2, 6)) = 1.1
        _FacingPower ("Facing power", Range(0, 4)) = 1.0
        _EdgeSoftness ("Edge softness (prism faces)", Range(0.05, 1)) = 0.7
        _Dispersion ("Dispersion (widens + softens with distance)", Range(0, 2)) = 1.0
        [Toggle] _UseAcross ("Use UV.x across fade (prism)", Float) = 0
        [Header(Dust)]
        _NoiseTex ("Noise texture (shared 256)", 2D) = "white" {}
        _DustAmount ("Dust amount", Range(0, 1)) = 0.45
        _NoiseScale ("Noise scale (per metre)", Range(0.05, 1)) = 0.25
        _ScrollSpeed ("Scroll speed", Range(0, 0.5)) = 0.05
        [Header(Camera fades)]
        _NearFadeStart ("Near fade start (m)", Range(0, 2)) = 0.4
        _NearFadeEnd ("Near fade end (m)", Range(0.5, 4)) = 2.5
        [Header(Options)]
        [Toggle] _Dither ("Dither (anti-banding)", Float) = 1
        [Toggle] _SoftClip ("Soft clip (for many overlapping shafts)", Float) = 0
        [Header(Soft depth variant - leave off unless world enables depth)]
        [Toggle(SOFTDEPTH_ON)] _SoftDepthOn ("Soft depth fade", Float) = 0
        _SoftDepth ("Soft depth range (m)", Range(0.1, 3)) = 1.2
    }
    SubShader
    {
        Tags { "RenderType"="Transparent" "Queue"="Transparent" "IgnoreProjector"="True" }
        LOD 100
        Blend SrcAlpha One
        ZWrite Off
        ZTest LEqual
        Cull Off

        Pass
        {
            CGPROGRAM
            #pragma vertex vert
            #pragma fragment frag
            #pragma target 3.0
            #pragma shader_feature_local _ SOFTDEPTH_ON
            #include "UnityCG.cginc"

            half4 _Color;
            half _Intensity, _Falloff, _FacingPower, _EdgeSoftness, _UseAcross;
            half _Dispersion;
            sampler2D _NoiseTex;
            half _DustAmount, _NoiseScale, _ScrollSpeed;
            half _NearFadeStart, _NearFadeEnd;
            half _Dither, _SoftClip;
            half _SoftDepth;
            #ifdef SOFTDEPTH_ON
            UNITY_DECLARE_DEPTH_TEXTURE(_CameraDepthTexture);
            #endif

            struct appdata
            {
                float4 vertex : POSITION;
                float3 normal : NORMAL;
                float2 uv : TEXCOORD0;
                UNITY_VERTEX_INPUT_INSTANCE_ID
            };

            struct v2f
            {
                float4 pos : SV_POSITION;
                float2 uv : TEXCOORD0;
                float3 worldPos : TEXCOORD1;
                float3 worldNormal : TEXCOORD2;
                float eyeDepth : TEXCOORD3;
                #ifdef SOFTDEPTH_ON
                float4 screenPos : TEXCOORD4;
                #endif
                UNITY_VERTEX_OUTPUT_STEREO
            };

            v2f vert(appdata v)
            {
                v2f o;
                UNITY_SETUP_INSTANCE_ID(v);
                UNITY_INITIALIZE_OUTPUT(v2f, o);
                UNITY_INITIALIZE_VERTEX_OUTPUT_STEREO(o);
                // Dispersion widening: expand the cross-section away
                // from the centreline (object X/Z, axis is +Y) in
                // proportion to distance travelled (uv.y). At
                // _Dispersion 0 the mesh renders exactly as modelled.
                v.vertex.xz *= 1.0 + _Dispersion * 0.9 * v.uv.y;
                o.pos = UnityObjectToClipPos(v.vertex);
                o.uv = v.uv;
                float4 wp = mul(unity_ObjectToWorld, v.vertex);
                o.worldPos = wp.xyz;
                o.worldNormal = UnityObjectToWorldNormal(v.normal);
                // Per-eye camera position under single-pass instanced.
                o.eyeDepth = length(_WorldSpaceCameraPos - wp.xyz);
                #ifdef SOFTDEPTH_ON
                o.screenPos = ComputeScreenPos(o.pos);
                #endif
                return o;
            }

            // Interleaved gradient noise - one dot + fract, static.
            float ign(float2 p)
            {
                return frac(52.9829189 * frac(dot(p, float2(0.06711056, 0.00583715))));
            }

            half4 frag(v2f i) : SV_Target
            {
                UNITY_SETUP_STEREO_EYE_INDEX_POST_VERTEX(i);
                float3 V = normalize(_WorldSpaceCameraPos - i.worldPos);
                float3 N = normalize(i.worldNormal);

                // Dispersion softening: how far the light has
                // travelled (uv.y), scaled by _Dispersion. 0 at the
                // source / whenever _Dispersion is 0 (the laser-tight
                // beam, unchanged), up to 1 at the far end.
                half dAmt = saturate(_Dispersion * 0.65h);
                half distSoft = dAmt * i.uv.y;

                // Facing falloff: pow(|N.V|, p) - peaks face-on, fades
                // at the silhouette. abs() so back faces match front.
                // The exponent relaxes with distance travelled, so the
                // far silhouette is diffuse, not a hard laser edge.
                half facing = pow(abs(dot(N, V)),
                                  _FacingPower * (1.0h - 0.7h * distSoft));

                // Axial falloff along the shaft, fully faded before
                // both mesh ends so no end disc or hard start shows.
                // The tail fade starts earlier as dispersion rises -
                // dispersed light has no crisp end.
                half axial = pow(saturate(1.0 - i.uv.y), _Falloff)
                           * smoothstep(1.0, 0.9 - 0.45 * dAmt, i.uv.y)
                           * smoothstep(0.0, 0.06, i.uv.y);

                // Across-face CENTRE-WEIGHTED dome for prism / faceted
                // meshes: bright core at the face centre, falling
                // smoothly to zero at the face edges, so a flat face
                // reads as a volume of light instead of a glass sheet.
                half across = 1.0;
                if (_UseAcross > 0.5)
                {
                    half au = abs(frac(i.uv.x) * 2.0 - 1.0);
                    // The dome broadens with distance travelled:
                    // defined edges near the source, diffuse at the
                    // floor. Lower exponent = wider, softer dome.
                    across = pow(saturate(1.0 - au * au),
                                 (0.7 / max(_EdgeSoftness, 0.05h))
                                 * (1.0h - 0.9h * distSoft));
                    // ...and the dome flattens toward an even
                    // plateau as the light disperses, so the full
                    // widened width carries visible light instead of
                    // a bright centre spine with invisible edges.
                    across = lerp(across, smoothstep(1.0h, 0.7h, au),
                                  distSoft * 0.6h);
                }

                // Animated dust: one shared noise texture, two
                // world-space samples scrolled slowly in _Time.
                float t = _Time.y;
                float2 np1 = i.worldPos.xz * _NoiseScale
                           + float2(t * _ScrollSpeed * 0.31, t * _ScrollSpeed * 0.17);
                float2 np2 = i.worldPos.xy * _NoiseScale * 1.7
                           - float2(t * _ScrollSpeed * 0.23, t * _ScrollSpeed * 0.41);
                half n = tex2D(_NoiseTex, np1).r * 0.65
                       + tex2D(_NoiseTex, np2).r * 0.35;
                // Scattered light picks up slightly more dust
                // variation the further it has travelled.
                half dust = lerp(1.0, n, saturate(_DustAmount
                                 * (1.0h + 0.4h * distSoft)));

                // Near-camera fade: fragments closer than the start
                // distance vanish, full by the end distance. This is
                // what makes standing inside / leaning through a shaft
                // read correctly instead of a bright shell.
                half nearFade = saturate((i.eyeDepth - _NearFadeStart)
                                       / max(_NearFadeEnd - _NearFadeStart, 0.01));

                half soft = 1.0;
                #ifdef SOFTDEPTH_ON
                // Optional depth-texture soft intersection. Only
                // correct if the world enables the camera depth
                // texture (see header). Float precision is required
                // for the subtraction.
                float sceneZ = LinearEyeDepth(SAMPLE_DEPTH_TEXTURE_PROJ(
                    _CameraDepthTexture, UNITY_PROJ_COORD(i.screenPos)));
                float partZ = -mul(UNITY_MATRIX_V, float4(i.worldPos, 1.0)).z;
                soft = saturate((sceneZ - partZ) / max(_SoftDepth, 0.01));
                #endif

                half a = _Intensity * 0.5 * facing * axial * across
                       * dust * nearFade * soft;
                half3 col = _Color.rgb;
                if (_SoftClip > 0.5)
                {
                    // Cheap soft knee for scenes with many overlapping
                    // shafts - there is no tonemapper to save you.
                    col = col / (1.0 + col * a);
                }
                if (_Dither > 0.5)
                {
                    col += (ign(i.pos.xy) - 0.5) * (1.0 / 255.0);
                }
                return half4(col, a);
            }
            ENDCG
        }
    }
    FallBack Off
}
