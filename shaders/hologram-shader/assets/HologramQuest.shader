Shader "Quest/Hologram"
{
    // =====================================================================
    // AI IMPLEMENTATION NOTES — read before applying or modifying
    // =====================================================================
    // PURPOSE
    //   Princess-Leia style hologram REPLACEMENT material: translucent
    //   blue, horizontal scanlines, fresnel edge glow, flicker, rolling
    //   interference bar, glitch slice displacement + RGB fringe.
    //   Drag ONE material onto ANY object and it becomes a hologram.
    //   The object's original texture type does NOT matter: UV-mapped,
    //   ORM-packed PBR, triplanar, vertex colours, untextured — this
    //   shader replaces the material, it does not read the old one.
    //   No UVs are required for the hologram itself (scanlines use
    //   world or object height, fresnel uses normals).
    //
    // OPTIONAL ALBEDO (original colours showing through)
    //   _AlbedoTex + _AlbedoAmount (default 0 = pure hologram, texture
    //   ignored). To keep some original colour: assign the model's
    //   albedo/base-colour texture to _AlbedoTex and raise
    //   _AlbedoAmount (try 0.35). The albedo is sampled with the
    //   mesh's UV0, so it lands exactly where the original texture
    //   landed. If the mesh has no UVs, leave amount at 0.
    //   LIMITATION: one albedo slot per material. A multi-material
    //   model (several slots, different textures) needs one hologram
    //   material PER SLOT if each part's own albedo must show, each
    //   with that slot's texture assigned. One shared material in
    //   every slot = pure hologram everywhere (amount 0), or the same
    //   single texture wrongly repeated on every part (amount > 0).
    //
    // ANIMATED FBX / glTF / GLB MODELS (skinned characters)
    //   Works the same for FBX and for glTF/GLB imported into Unity
    //   (e.g. via UnityGLTF / glTFast): once imported, both are just
    //   GameObjects with SkinnedMeshRenderer(s) + Animator.
    //   1. Select the character root, find every SkinnedMeshRenderer
    //      in its hierarchy (body, head, clothes, hair...).
    //   2. On EACH SkinnedMeshRenderer, replace EVERY entry in
    //      Materials with the hologram material (keep the same slot
    //      count; do not shrink Size). Dragging the material onto the
    //      model in the Scene view only fills the first slot of the
    //      renderer you drop it on — check the Inspector afterwards.
    //   3. Animation/skinning is UNAFFECTED: this shader does not
    //      touch bones, weights, Animator or clips. The hologram
    //      follows the animated mesh exactly like the old material.
    //   4. Albedo (optional): assign each part's original base-colour
    //      texture per slot as above; it uses the FBX/GLB UVs.
    //   5. Scanline space: _ScanSpace 0 = world height (lines stay
    //      fixed in the room, body moves through them — classic
    //      projection look). _ScanSpace 1 = object/bind-pose height
    //      (lines stick to the body and travel with it). For a
    //      walking character, world usually reads better; for a
    //      hologram that is carried/rotated as a prop, object can.
    //   NOTE: glitch slice displacement is in world X. On a skinned
    //   mesh it offsets the already-skinned vertices, so slices cut
    //   across the posed body — intended. Keep _GlitchAmount small
    //   (0.01-0.03 m) on characters.
    //
    // TARGET
    //   Unity 2022.3.22f1, Built-in Render Pipeline (BIRP), VRChat
    //   world, standalone Quest. NOT URP/HDRP drop-in. No GrabPass,
    //   no depth texture, no lights sampled, no CPU scripts. Two
    //   passes (back faces then front faces). Texture samples per
    //   covered pixel per pass: 0 at defaults (albedo and flipbook
    //   both off); albedo on = 3 (RGB-fringe offsets), flipbook
    //   on = 1, both on = 4. See PERFORMANCE below.
    //
    // TRANSPARENCY / SORTING (read this, it is the main gotcha)
    //   Queue = Transparent, ZWrite Off, ZTest LEqual, Cull per pass
    //   (pass 1 back faces dimmed by _BackfaceDim, pass 2 front).
    //   Default blend is additive-ish (SrcAlpha, One): glows over
    //   dark backgrounds, sorting artefacts are mostly invisible,
    //   but it washes out over bright backgrounds and never darkens.
    //   For true translucent (Leia over a lit room), set in the
    //   Inspector: Src Blend = SrcAlpha (5), Dst Blend =
    //   OneMinusSrcAlpha (10), and raise _Opacity. Alpha mode shows
    //   sorting errors between overlapping transparent objects —
    //   fix order with Material Render Queue (3000 default here;
    //   raise the hologram above other transparents it must draw
    //   after, e.g. 3100). Self-overlap (arm in front of torso) is
    //   handled approximately by the back/front two-pass split.
    //   Shadows: holograms should not cast/receive — set Cast
    //   Shadows Off, Receive Shadows Off on the renderer(s).
    //
    // SCALE
    //   1 unit = 1 metre. _ScanlineScale = lines per metre (default
    //   90, fine Leia lines on a human). _GlitchAmount in metres.
    //   _FadeNear/_FadeFar in metres from camera (0 far = off...
    //   far fade only applies when _FadeFar > _FadeNear).
    //
    // PERFORMANCE (optimisation pass, defaults unchanged)
    //   Main cost is transparent overdraw: two passes shade every
    //   covered pixel in both eyes, and overlapping parts stack.
    //   Exact-zero gates (identical output, uniform branches, no
    //   new variants): _AlbedoAmount 0 skips all 3 albedo samples
    //   (this is the default, so the default look now samples no
    //   texture at all); _GlitchRGB 0 collapses albedo to 1
    //   sample; _ScanlineStrength / _RollBarStrength /
    //   _FresnelStrength / _FlickerAmount / _NoiseAmount /
    //   _DropoutAmount at exactly 0 skip their sin/exp/pow/hash
    //   work; _GlitchAmount and _GlitchRGB both 0 skip the vertex
    //   glitch hashes. The flipbook gate (_FlipbookAmount <=
    //   0.001) is pre-existing and unchanged. Camera distance is
    //   computed once and reused for the view direction and the
    //   distance fades. No half precision was added; existing
    //   precision declarations are untouched.
    //   Opt-in toggles, ALL default 0 = previous look:
    //   _PerfSingleSampleAlbedo 1 = 1 albedo sample instead of 3
    //   (loses per-channel fringe offset, tint remains).
    //   _PerfSkipBackface 1 = back pass discards before fragment
    //   maths (loses the hollow interior; vertex work, raster and
    //   the draw call remain, and discard cost on tile GPUs must
    //   be measured, not assumed). _PerfSkipStatic 1 = skip the
    //   static-noise and dropout hashes (loses static/dropout).
    //   _BackfaceDim 0 alone does NOT skip the back pass.
    //   Animated models: vertex + skinning work runs in BOTH
    //   passes, and every material slot is a draw call per pass,
    //   so vertex count and slot count multiply. Keep hologram
    //   characters as low-poly and as few-slotted as the look
    //   allows; screen coverage still dominates fragment cost.
    //
    // TRANSPARENT GIF ROUTE (flipbook sprite-sheet)
    //   Unity does NOT animate GIF files natively. Convert the GIF
    //   to a sprite-sheet atlas (grid of frames, alpha preserved,
    //   PNG) and assign it to _FlipbookTex: set _FlipCols/_FlipRows
    //   to the grid, _FlipFrames to the real frame count, _FlipFPS
    //   to playback speed, _FlipbookAmount 1. Frame 0 is TOP-LEFT
    //   of the sheet, reading left-to-right, top-to-bottom. The
    //   sheet alpha multiplies hologram alpha with _FlipCutoff
    //   cutout, so transparent GIF backgrounds stay transparent.
    //   Best on a flat quad/plane facing the viewer (message
    //   screen); on a 3D mesh it maps through UV0 like albedo.
    //   Texture import: Texture Type Default, Alpha Is Transparency
    //   ON, Wrap Clamp, Compression None or High Quality (alpha
    //   edges), Generate Mip Maps ON. Conversion steps in README.
    //
    // UNVERIFIED: Unity 2022.3 compile and standalone Quest frame time.
    // =====================================================================

    Properties
    {
        [Header(Hologram colour)]
        _Color ("Hologram colour", Color) = (0.25, 0.65, 1.0, 1.0)
        _EdgeColor ("Fresnel edge colour", Color) = (0.6, 0.9, 1.0, 1.0)
        _Opacity ("Opacity", Range(0.0, 1.0)) = 0.55
        _Brightness ("Brightness", Range(0.0, 3.0)) = 1.15
        _BaseFill ("Base fill (solidity)", Range(0.0, 1.0)) = 0.35

        [Header(Optional albedo)]
        _AlbedoTex ("Albedo texture (optional)", 2D) = "white" {}
        _AlbedoAmount ("Albedo amount (0 = pure hologram)", Range(0.0, 1.0)) = 0.0
        _AlbedoBrightness ("Albedo brightness", Range(0.0, 3.0)) = 1.0

        [Header(Scanlines)]
        _ScanlineScale ("Scanlines per metre", Range(5.0, 300.0)) = 90.0
        _ScanlineStrength ("Scanline strength", Range(0.0, 1.0)) = 0.55
        _ScanlineSpeed ("Scanline scroll speed", Range(-3.0, 3.0)) = 0.35
        _ScanSpace ("Scan space (0 world, 1 object)", Range(0.0, 1.0)) = 0.0
        _RollBarStrength ("Rolling bar strength", Range(0.0, 1.0)) = 0.35
        _RollBarSpeed ("Rolling bar speed", Range(0.0, 2.0)) = 0.22
        _RollBarWidth ("Rolling bar width (m)", Range(0.02, 1.0)) = 0.18

        [Header(Fresnel and flicker)]
        _FresnelPower ("Fresnel power", Range(0.5, 8.0)) = 2.4
        _FresnelStrength ("Fresnel strength", Range(0.0, 2.0)) = 0.9
        _FlickerAmount ("Flicker amount", Range(0.0, 1.0)) = 0.18
        _FlickerSpeed ("Flicker speed", Range(0.0, 60.0)) = 24.0
        _NoiseAmount ("Static noise amount", Range(0.0, 1.0)) = 0.12
        _NoiseScale ("Static noise scale", Range(10.0, 400.0)) = 160.0

        [Header(Glitch)]
        _GlitchAmount ("Glitch slice offset (m)", Range(0.0, 0.25)) = 0.015
        _GlitchRate ("Glitch rate (bursts/sec)", Range(0.0, 10.0)) = 1.6
        _GlitchBandScale ("Glitch bands per metre", Range(1.0, 40.0)) = 9.0
        _GlitchRGB ("Glitch RGB fringe", Range(0.0, 1.0)) = 0.35
        _DropoutAmount ("Signal dropout amount", Range(0.0, 1.0)) = 0.15

        [Header(Transparent GIF flipbook)]
        _FlipbookTex ("Flipbook sprite-sheet (from GIF)", 2D) = "white" {}
        _FlipbookAmount ("Flipbook amount (0 = off)", Range(0.0, 1.0)) = 0.0
        _FlipCols ("Flipbook columns", Range(1.0, 32.0)) = 4.0
        _FlipRows ("Flipbook rows", Range(1.0, 32.0)) = 4.0
        _FlipFrames ("Flipbook frame count", Range(1.0, 256.0)) = 16.0
        _FlipFPS ("Flipbook frames per second", Range(0.0, 60.0)) = 12.0
        _FlipCutoff ("Flipbook alpha cutoff", Range(0.0, 1.0)) = 0.05

        [Header(Transparency and fades)]
        _BackfaceDim ("Backface brightness", Range(0.0, 1.0)) = 0.12
        [Enum(UnityEngine.Rendering.BlendMode)] _SrcBlend ("Src Blend (5=SrcAlpha)", Float) = 5.0
        [Enum(UnityEngine.Rendering.BlendMode)] _DstBlend ("Dst Blend (1=One additive, 10=OneMinusSrcAlpha)", Float) = 1.0
        _FadeNear ("Fade near (m)", Range(0.0, 2.0)) = 0.15
        _FadeFar ("Fade far (m, 0 = off)", Range(0.0, 60.0)) = 0.0

        [Header(Performance toggles off = standard look)]
        [Toggle] _PerfSingleSampleAlbedo ("Performance: single-sample albedo fringe", Float) = 0.0
        [Toggle] _PerfSkipBackface ("Performance: skip back-face pass fragments", Float) = 0.0
        [Toggle] _PerfSkipStatic ("Performance: skip static noise and dropout", Float) = 0.0
    }

    SubShader
    {
        Tags { "Queue" = "Transparent" "RenderType" = "Transparent" "IgnoreProjector" = "True" }
        Blend [_SrcBlend] [_DstBlend]
        ZWrite Off
        ZTest LEqual

        CGINCLUDE
        #include "UnityCG.cginc"

        fixed4 _Color;
        fixed4 _EdgeColor;
        float _Opacity;
        float _Brightness;
        float _BaseFill;
        sampler2D _AlbedoTex;
        float4 _AlbedoTex_ST;
        float _AlbedoAmount;
        float _AlbedoBrightness;
        float _ScanlineScale;
        float _ScanlineStrength;
        float _ScanlineSpeed;
        float _ScanSpace;
        float _RollBarStrength;
        float _RollBarSpeed;
        float _RollBarWidth;
        float _FresnelPower;
        float _FresnelStrength;
        float _FlickerAmount;
        float _FlickerSpeed;
        float _NoiseAmount;
        float _NoiseScale;
        float _GlitchAmount;
        float _GlitchRate;
        float _GlitchBandScale;
        float _GlitchRGB;
        float _DropoutAmount;
        sampler2D _FlipbookTex;
        float _FlipbookAmount;
        float _FlipCols;
        float _FlipRows;
        float _FlipFrames;
        float _FlipFPS;
        float _FlipCutoff;
        float _BackfaceDim;
        float _FadeNear;
        float _FadeFar;
        float _PerfSingleSampleAlbedo;
        float _PerfSkipBackface;
        float _PerfSkipStatic;

        float holoHash(float n)
        {
            return frac(sin(n) * 43758.5453123);
        }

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
            float scanH : TEXCOORD3;
            float glitch : TEXCOORD4;
            UNITY_VERTEX_OUTPUT_STEREO
        };

        v2f vert(appdata v)
        {
            v2f o;
            UNITY_SETUP_INSTANCE_ID(v);
            UNITY_INITIALIZE_VERTEX_OUTPUT_STEREO(o);

            float3 worldPos = mul(unity_ObjectToWorld, v.vertex).xyz;

            // Glitch: horizontal slice bands (world height) that jump
            // sideways in short bursts. Burst gate from stepped time.
            // Exact-zero gate: with no slice offset and no RGB
            // fringe, the hashes cannot affect the output.
            o.glitch = 0.0;
            if (_GlitchAmount != 0.0 || _GlitchRGB != 0.0)
            {
                float burstT = floor(_Time.y * max(_GlitchRate, 0.001));
                float burst = step(0.72, holoHash(burstT * 1.37));
                float band = floor(worldPos.y * _GlitchBandScale);
                float bandRand = holoHash(band * 7.13 + burstT * 3.71) - 0.5;
                float slice = step(0.55, holoHash(band * 3.97 + burstT * 9.17));
                worldPos.x += bandRand * 2.0 * _GlitchAmount * burst * slice;
                o.glitch = burst * slice;
            }

            o.worldPos = worldPos;
            o.pos = mul(UNITY_MATRIX_VP, float4(worldPos, 1.0));
            o.worldNormal = UnityObjectToWorldNormal(v.normal);
            o.uv = TRANSFORM_TEX(v.uv, _AlbedoTex);
            // Scanline height: world Y or object/bind-pose Y.
            o.scanH = lerp(worldPos.y, v.vertex.y, _ScanSpace);
            return o;
        }

        fixed4 frag(v2f i, float faceDim)
        {
            // Camera distance computed once: view direction here,
            // distance fades below.
            float3 viewVec = _WorldSpaceCameraPos - i.worldPos;
            float dist = length(viewVec);
            float3 V = viewVec / dist;
            float3 N = normalize(i.worldNormal);
            float ndv = abs(dot(N, V));
            // Exact-zero gates below: each skipped term was
            // multiplied by exactly zero, so output is identical.
            float fresnel = 0.0;
            if (_FresnelStrength != 0.0)
                fresnel = pow(1.0 - ndv, _FresnelPower);

            // Scanlines travelling up the projection.
            float scan = 1.0;
            if (_ScanlineStrength != 0.0)
            {
                float scanPhase = i.scanH * _ScanlineScale - _Time.y * _ScanlineSpeed * 10.0;
                scan = 0.5 + 0.5 * sin(scanPhase * 6.2831853);
                scan = lerp(1.0, scan, _ScanlineStrength);
            }

            // Rolling bright interference bar (scan height: world or object,
            // following _ScanSpace like the scanlines).
            float bar = 0.0;
            if (_RollBarStrength != 0.0)
            {
                float barPos = frac(_Time.y * _RollBarSpeed) * 3.0 - 1.0;
                float barD = (i.scanH - barPos) / max(_RollBarWidth, 0.001);
                bar = exp(-barD * barD) * _RollBarStrength;
            }

            // Flicker + static noise + occasional signal dropout.
            float flick = 1.0;
            if (_FlickerAmount != 0.0)
                flick = 1.0 - _FlickerAmount * holoHash(floor(_Time.y * _FlickerSpeed));
            float noise = 0.0;
            if (_NoiseAmount != 0.0 && _PerfSkipStatic < 0.5)
                noise = holoHash(floor(i.scanH * _NoiseScale) * 13.7
                                 + floor(_Time.y * 18.0) * 7.3);
            float dropout = 1.0;
            if (_DropoutAmount != 0.0 && _PerfSkipStatic < 0.5)
            {
                float dropGate = step(1.0 - _DropoutAmount * 0.25,
                                      holoHash(floor(_Time.y * 2.7) * 5.31));
                dropout = 1.0 - dropGate * _DropoutAmount
                          * step(0.5, holoHash(floor(i.scanH * 22.0)
                                               + floor(_Time.y * 2.7)));
            }

            fixed3 col = _Color.rgb;
            // Optional albedo through the mesh UVs, RGB-fringed while
            // a glitch slice is active. Exact-zero gate: amount 0
            // (the default) samples nothing. With no fringe
            // (_GlitchRGB 0) the three offset samples read the same
            // texel, so one sample is identical; the opt-in
            // _PerfSingleSampleAlbedo forces that single sample and
            // loses only the per-channel offset.
            if (_AlbedoAmount != 0.0)
            {
                fixed3 albedo;
                if (_PerfSingleSampleAlbedo > 0.5 || _GlitchRGB == 0.0)
                {
                    albedo = tex2D(_AlbedoTex, i.uv).rgb;
                }
                else
                {
                    float2 uvR = i.uv + float2(_GlitchRGB * 0.01 * i.glitch, 0.0);
                    float2 uvB = i.uv - float2(_GlitchRGB * 0.01 * i.glitch, 0.0);
                    albedo.r = tex2D(_AlbedoTex, uvR).r;
                    albedo.g = tex2D(_AlbedoTex, i.uv).g;
                    albedo.b = tex2D(_AlbedoTex, uvB).b;
                }
                albedo *= _AlbedoBrightness;
                col = lerp(col, albedo * _Color.rgb * 1.6, _AlbedoAmount);
            }
            col += _EdgeColor.rgb * fresnel * _FresnelStrength;
            col += _Color.rgb * bar;
            // RGB fringe tint on glitch slices even without albedo.
            col.r += _GlitchRGB * 0.25 * i.glitch;
            col.b += _GlitchRGB * 0.25 * i.glitch;

            float alpha = _Opacity * (_BaseFill + fresnel * _FresnelStrength);
            alpha *= scan * flick * dropout;
            alpha *= 1.0 - _NoiseAmount * noise;
            alpha += _Opacity * bar * 0.5;

            alpha *= smoothstep(0.0, max(_FadeNear, 0.001), dist);
            if (_FadeFar > _FadeNear)
                alpha *= 1.0 - smoothstep(_FadeFar * 0.7, _FadeFar, dist);

            // Transparent GIF flipbook: sprite-sheet atlas frame,
            // alpha preserved as cutout over the hologram.
            if (_FlipbookAmount > 0.001)
            {
                float frame = fmod(floor(_Time.y * _FlipFPS), max(_FlipFrames, 1.0));
                float fcol = fmod(frame, _FlipCols);
                float frow = floor(frame / _FlipCols);
                float2 fuv = (frac(i.uv) + float2(fcol, _FlipRows - 1.0 - frow))
                             / float2(_FlipCols, _FlipRows);
                fixed4 flip = tex2D(_FlipbookTex, fuv);
                float cut = smoothstep(_FlipCutoff, _FlipCutoff + 0.08, flip.a);
                col = lerp(col, flip.rgb * _Color.rgb * 1.6, _FlipbookAmount);
                alpha *= lerp(1.0, cut * flip.a, _FlipbookAmount);
            }

            col *= _Brightness * faceDim;
            alpha = saturate(alpha) * faceDim;
            return fixed4(col, alpha);
        }
        ENDCG

        // Pass 1: back faces first, dimmed — gives the hollow
        // see-through-body read and approximates self-sorting.
        Pass
        {
            Cull Front
            CGPROGRAM
            #pragma vertex vert
            #pragma fragment fragBack
            #pragma multi_compile_instancing
            fixed4 fragBack(v2f i) : SV_Target
            {
                // Opt-in only (default off): discard before any
                // fragment maths. Vertex/raster/draw still happen.
                if (_PerfSkipBackface > 0.5) discard;
                return frag(i, _BackfaceDim);
            }
            ENDCG
        }

        // Pass 2: front faces.
        Pass
        {
            Cull Back
            CGPROGRAM
            #pragma vertex vert
            #pragma fragment fragFront
            #pragma multi_compile_instancing
            fixed4 fragFront(v2f i) : SV_Target { return frag(i, 1.0); }
            ENDCG
        }
    }
    FallBack Off
}
