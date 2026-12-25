# Hologram — Quest / VRChat (Unity 2022.3, Built-in RP)

Princess-Leia style hologram **replacement material**. Drag it onto any object
and the object becomes a translucent blue hologram: scanlines, fresnel edge
glow, flicker, rolling interference bar, glitch slices, RGB fringe.

**The object's original texture type does not matter.** UV-mapped, ORM-packed
PBR, triplanar, vertex colours, completely untextured — the hologram replaces
the material and never reads the old one. No UVs are needed for the hologram
itself. One optional albedo slot lets the original colours show through.

Target: Unity **2022.3.22f1**, **Built-in Render Pipeline (BIRP)**, VRChat
world, standalone **Quest**. Not a URP/HDRP drop-in. No GrabPass, no depth
texture, no lights sampled, no scripts.

Files:

- `HologramQuest.shader` — the Unity shader (`Quest/Hologram`), 41 Inspector
  properties (38 look controls + 3 opt-in Performance toggles, off by default).
- The web page this file was downloaded from — WebGL2 preview (animated
  robot + floating message text + GIF flipbook figure + orb + crate,
  9 preview presets and preview sliders; some Inspector-only controls
  have no preview slider). The preview is not a file in this download.

---

## Human instructions — exact clicks

### 1. Import the shader (once)

1. Download `HologramQuest.shader`.
2. In Unity's **Project** window, right-click `Assets` → **Create → Folder**,
   name it `Shaders` (skip if it exists).
3. Drag `HologramQuest.shader` from your file explorer into
   `Assets/Shaders` in the Project window.
4. Click the shader file once. The Inspector should show no red errors.
   (Pink/magenta later = shader failed to compile or wrong pipeline —
   this is Built-in RP only.)

### 2. Make the material (once)

1. Right-click in the Project window → **Create → Material**.
2. Name it `Hologram`.
3. With it selected, in the Inspector click the **Shader** dropdown
   (it says `Standard`) → **Quest → Hologram**.
4. You now see the hologram controls (colour, scanlines, glitch...).
   The defaults are the Leia-blue look; change nothing yet.

### 3a. Put it on a normal object (prop, rock, crate...)

1. Drag the `Hologram` material from the Project window onto the object
   in the Scene view, **or** select the object, find **Mesh Renderer →
   Materials** in the Inspector, and drag `Hologram` into **Element 0**.
2. **If the object has more than one material slot** (Materials Size > 1):
   put `Hologram` in **every** Element slot. Do not shrink Size to 1 —
   parts of the mesh would vanish.
3. On the Mesh Renderer set **Cast Shadows = Off** and
   **Receive Shadows = Off** (holograms don't cast shadows).
4. Done. Whatever texture it had before is irrelevant now.

### 3b. Put it on an animated character (FBX or glTF/GLB)

This is the important one. An animated FBX, and equally a glTF/GLB model
imported into Unity (UnityGLTF, glTFast, etc.), is just a hierarchy of
**SkinnedMeshRenderer**s driven by an Animator. The hologram is only a
material swap — **animation, bones and skinning are completely untouched.**

1. Drag the character into the scene and confirm its animation plays
   (Animator component with a controller/clip, as usual).
2. In the **Hierarchy**, expand the character root (click the triangle).
   You will see bone objects plus one or more mesh objects (often named
   Body, Head, Hair, Clothes...).
3. Click each mesh object one at a time. In the Inspector it has a
   **Skinned Mesh Renderer** component with a **Materials** list.
4. Drag your `Hologram` material into **every Element slot** of that list.
   Keep the same number of slots.
5. Repeat for **every** SkinnedMeshRenderer in the hierarchy. Miss one
   (hair is the usual culprit) and that part stays solid.
6. On each Skinned Mesh Renderer set **Cast Shadows = Off**,
   **Receive Shadows = Off**.
7. Press Play. The character animates exactly as before, now as a
   hologram. Dragging the material onto the character in the Scene view
   only fills the first slot of the renderer you dropped it on — always
   verify in the Inspector.

### 4. Optional: original colours showing through (albedo)

Pure hologram needs nothing. To let the model's own colours ghost through:

1. Select the `Hologram` material.
2. Drag the model's original **albedo / base-colour texture** into the
   **Albedo texture (optional)** slot.
3. Raise **Albedo amount** from 0 to about **0.35**. It uses the mesh's
   UVs, so the texture lands exactly where it originally did — FBX and
   GLB UVs both work.
4. **Multi-material models:** one material has one albedo slot. If the
   body, head and clothes each had different textures, duplicate the
   hologram material per part (Ctrl+D, or Cmd+D on Mac, in Project window), assign each
   part's own texture to its copy, and put each copy in that part's slot.
   One shared material with Albedo amount > 0 would stamp the same single
   texture over every part.

### 5. Tune it (beginner order)

1. **Opacity / Base fill** — how solid vs ghostly. Leia: Opacity ~0.55,
   Base fill ~0.35.
2. **Scanlines per metre** — 90 default (fine lines on a human). Bigger
   objects can go lower; small props higher.
3. **Scan space** — `0` = world height: lines stay fixed in the room and
   the body moves through them (classic projection). `1` = object height:
   lines stick to the body and travel with it. Walking character → 0.
   Hologram prop you carry/rotate → try 1.
4. **Fresnel strength** — edge glow. Raise for a brighter rim silhouette.
5. **Glitch offset** — keep small on characters (0.01–0.03 m). Big values
   tear the body into slices (fun for a malfunctioning hologram).
6. **Colour** — any colour; presets in the preview show cyan/green/
   amber/red variants.

### 6. Transparency: additive vs true translucent

- **Default (additive):** Src Blend `SrcAlpha`, Dst Blend `One`. Glows
  over dark backgrounds, sorting problems mostly invisible. Washes out
  over bright backgrounds; never darkens what's behind.
- **True translucent:** set **Dst Blend = OneMinusSrcAlpha** in the
  Inspector and raise **Opacity**. Reads as Leia over a lit room, but
  overlapping transparent objects can sort wrongly (draw in wrong order).
  Fix: select the material, set **Render Queue** (bottom of Inspector)
  higher than the transparents it must draw after — e.g. 3100.
- Seeing the inside of the far side of the body is **intended** (back
  faces render first, dimmed by **Backface brightness**). Set Backface
  brightness to 0 for a solid-shell look.

### Troubleshooting

| Symptom | Fix |
|---|---|
| Material is pink/magenta | Shader not imported, compile error, or project is URP/HDRP. This shader is Built-in RP only. Re-import into `Assets/Shaders`. |
| `Quest/Hologram` missing from Shader dropdown | Shader file not in the project yet, or it has a compile error — click the .shader file and read the Inspector/console. |
| Part of character still solid (hair!) | You missed a SkinnedMeshRenderer or a material slot. Expand the hierarchy, check every mesh object, every Element. |
| Parts of mesh missing | Materials Size was shrunk. Restore the original slot count, hologram in every slot. |
| Hologram invisible | Opacity/Base fill at 0, or additive blend over a bright background. Raise Opacity, or switch Dst Blend to OneMinusSrcAlpha. |
| Scanlines swim through body weirdly | That's world scan space (0) — intended projection look. Set Scan space 1 to stick lines to the body. |
| Wrong texture stamped everywhere | One shared material + Albedo amount > 0 on a multi-material model. Duplicate material per part (step 4.4) or set amount 0. |
| Albedo looks stretched/smeared | Mesh UVs are poor or absent. Albedo needs decent UV0; pure hologram (amount 0) needs none. |
| Draws in front of glass/water wrongly | Render Queue: raise hologram material queue above theirs (e.g. 3100). |
| Too heavy on Quest | Main cost is transparent overdraw (two passes). Shrink hologram screen coverage, Albedo amount 0, then try the Performance toggles one at a time (Cost section). Backface brightness 0 alone does not skip the back pass. |

### 7. Transparent GIF as a hologram (flipbook)

Unity does **not** animate GIF files natively — importing a .gif gives you a
still first frame. The working route is a **sprite-sheet atlas**: all GIF
frames in one grid image, alpha preserved, and the shader steps through the
grid. This shader has that built in.

**Convert the GIF (pick one):**

- **No install:** ezgif.com → *GIF to sprite sheet* → upload → set columns
  (e.g. 4) → convert → download the PNG. Keep transparency on.
- **ffmpeg:** `ffmpeg -i anim.gif -vf "tile=4x4" sheet.png` (adjust grid;
  pad with transparent frames if the count isn't a full grid).
- **ImageMagick (two commands):** `magick anim.gif -coalesce
  frame-%03d.png` then `magick montage frame-*.png -tile 4x -geometry
  +0+0 -background none sheet.png` (set Flipbook rows to the number of
  rows actually in the sheet).

The grid must have enough cells for every frame. Frame order must be
left-to-right, top-to-bottom, frame 0 top-left, every frame the same
size, transparent background preserved (PNG, not JPG).

**In Unity:**

1. Drag `sheet.png` into the Project. Click it: **Texture Type = Default**,
   **Alpha Is Transparency = ON**, **Wrap Mode = Clamp**,
   **Compression = None** (or High Quality — compression fringes alpha
   edges), **Generate Mip Maps = ON**. Click **Apply**.
2. Make a flat **Quad** (GameObject → 3D Object → Quad), size it to the
   GIF's aspect ratio, delete its Mesh Collider. (A quad facing the viewer
   is the message-screen look; the flipbook also maps through UV0 on any
   mesh, like albedo.)
3. Put the `Hologram` material on the quad (Mesh Renderer → Element 0),
   Cast/Receive Shadows Off.
4. On the material: drag the sheet into **Flipbook sprite-sheet**, set
   **Flipbook amount = 1**, **columns/rows** to your grid, **frame count**
   to the real number of GIF frames, **FPS** to playback speed.
5. Transparent parts of the GIF stay transparent (**alpha cutoff** trims
   semi-transparent fringe pixels; raise it if you see a halo box).
   Scanlines/flicker/glitch still apply over the animation.

### Cost / Performance (optimisation pass, defaults unchanged, baseline pending)

Two passes (back + front faces), transparent and additive by default, so
every covered pixel is shaded twice in both eyes and overlapping parts
stack. No GrabPass, depth texture or light sampling. The real cost is
fill-rate when a big hologram fills the view, then texture samples, then
the sin/exp/pow/hash effect stack. No frame-time gain is claimed: Unity
2022.3.22f1 compile, VRChat upload (Worlds SDK 3.10.6) and Quest frame
time are **not yet verified** for either version, and the pre-optimisation
version was never baseline-tested, so defaults, ranges and presets were
left exactly as they were.

Texture samples per covered pixel **per pass**: 0 at defaults (albedo and
flipbook off); albedo on = 3 (RGB-fringe offset samples); flipbook on = 1;
both on = 4. Before this pass the 3 albedo samples ran even at Albedo
amount 0 (the default).

Changed, identical output at default settings (exact-zero uniform gates,
no new shader variants, no half precision added):

- `_AlbedoAmount` exactly 0 skips all albedo sampling; `_GlitchRGB` 0
  collapses albedo to one sample (the three offsets read the same texel).
- `_ScanlineStrength`, `_RollBarStrength`, `_FresnelStrength`,
  `_FlickerAmount`, `_NoiseAmount`, `_DropoutAmount` at exactly 0 skip
  their sin/exp/pow/hash work (each term was multiplied by zero).
- `_GlitchAmount` and `_GlitchRGB` both 0 skip the vertex glitch hashes.
- Camera distance is computed once and reused for view direction + fades.
- The flipbook gate (`_FlipbookAmount <= 0.001` = off) is pre-existing.

Opt-in Performance toggles — **all off by default**, at the bottom of the
Inspector. Turn on one at a time, only if you need the headroom:

| Toggle | Saves | You lose |
|---|---|---|
| Performance: single-sample albedo fringe | Albedo 3 samples → 1 per pass | Per-channel fringe offset (tint remains); no effect while Albedo amount is 0 |
| Performance: skip back-face pass fragments | All back-pass fragment maths/samples (discard first) | The hollow see-through interior (solid shell). Vertex work, raster and the draw call remain; discard cost on tile GPUs must be measured |
| Performance: skip static noise and dropout | 3 hash (sin) evaluations per pass | Static noise and signal dropout |

Not changed, deliberately: two passes stay (the back pass is the
silhouette read); `_BackfaceDim` 0 does not auto-skip it, because blend
modes are user-selectable and discard cost is unmeasured — that is what
the opt-in toggle is for. No keywords were added (saved materials keep
working; toggles are plain float uniforms). Fade far is a visual fade,
not culling — a faded-out hologram still draws; use LOD/distance culling
in the world if distant holograms cost draw calls.

Animated models: vertex + skinning work runs in **both** passes, and every
material slot is a draw call per pass, so vertex count and slot count
multiply. Keep hologram characters as low-poly and as few-slotted as the
look allows, merge slots where one material serves, and remember glitch
slices need vertices along the height to cut cleanly. Screen coverage
still dominates fragment cost.

Baseline test: one scene, fixed viewpoint, hologram filling much of the
view. (1) Defaults, all Performance toggles off: note GPU frame time and
look — this is the baseline. (2) Hide the hologram: the difference is its
cost at that coverage. (3) One Performance toggle at a time, note frame
time and look, turn it off before the next; all three together last.
(4) Check the zeros: Albedo amount 0, Scanline strength 0, Fresnel
strength 0, Flicker/Noise/Dropout 0 in turn (restore each) — clean
vanish/steady, no artefacts. (5) Worst case: duplicate to the count you
actually plan, overlap them from the player's viewpoint, measure again.

---

## AI implementation notes (explicit, no assumptions)

- **Target:** Unity 2022.3.22f1, Built-in Render Pipeline, VRChat world,
  standalone Quest. Shader name `Quest/Hologram`, file
  `HologramQuest.shader`. Not URP/HDRP. No GrabPass, depth texture, light
  sampling, scripts, or particles.
- **Model:** replacement material. Original material/texture type (UV, ORM
  PBR, triplanar, vertex colour, none) is irrelevant and unread. UV0 only
  used for optional `_AlbedoTex`.
- **Geometry contract:** any mesh, static or skinned. Normals required
  (fresnel). UVs optional (albedo only). No vertex colours, tangents, or
  second UV set used. Scale: 1 unit = 1 metre; `_ScanlineScale` lines/m
  (default 90), `_GlitchAmount` metres (default 0.015).
- **Animated FBX / glTF / GLB:** identical method — assign the material to
  **every** slot of **every** SkinnedMeshRenderer in the hierarchy; keep
  slot counts. Skinning/Animator/clips unaffected. Glitch displacement
  offsets already-skinned vertices in world X by world-height bands.
- **Albedo:** `_AlbedoTex` (default white), `_AlbedoAmount` default **0**
  (pure hologram). >0 mixes `albedo * _Color * 1.6` sampled at UV0 with
  RGB-fringe offsets during glitch slices. One slot per material →
  multi-texture models need one material instance per part/slot.
- **Scanlines:** height = `lerp(worldY, objectY, _ScanSpace)`; `_ScanSpace`
  0 world (lines fixed in room), 1 object/bind-pose (lines stick to body).
  Rolling bar uses same height. Flicker/noise/dropout are hash-of-stepped-
  time; no textures.
- **Passes/blending:** Queue Transparent, ZWrite Off, ZTest LEqual.
  Pass 1 Cull Front × `_BackfaceDim` (0.12), pass 2 Cull Back × 1.
  Blend `[_SrcBlend] [_DstBlend]`, defaults SrcAlpha(5)/One(1) additive;
  true alpha = Dst OneMinusSrcAlpha(10) + raise `_Opacity`; fix sorting
  via material Render Queue. Renderer Cast/Receive Shadows Off.
- **Properties (41):** _Color, _EdgeColor, _Opacity 0.55, _Brightness
  1.15, _BaseFill 0.35, _AlbedoTex, _AlbedoAmount 0, _AlbedoBrightness 1,
  _ScanlineScale 90, _ScanlineStrength 0.55, _ScanlineSpeed 0.35,
  _ScanSpace 0, _RollBarStrength 0.35, _RollBarSpeed 0.22,
  _RollBarWidth 0.18, _FresnelPower 2.4, _FresnelStrength 0.9,
  _FlickerAmount 0.18, _FlickerSpeed 24, _NoiseAmount 0.12,
  _NoiseScale 160, _GlitchAmount 0.015, _GlitchRate 1.6,
  _GlitchBandScale 9, _GlitchRGB 0.35, _DropoutAmount 0.15,
  _FlipbookTex, _FlipbookAmount 0, _FlipCols 4, _FlipRows 4,
  _FlipFrames 16, _FlipFPS 12, _FlipCutoff 0.05, _BackfaceDim 0.12,
  _SrcBlend 5, _DstBlend 1, _FadeNear 0.15,
  _FadeFar 0 (off; active only when > _FadeNear),
  _PerfSingleSampleAlbedo 0, _PerfSkipBackface 0, _PerfSkipStatic 0
  (opt-in Performance toggles, off = standard look).
- **Transparent GIF:** Unity has no native animated-GIF support. Convert
  to a sprite-sheet atlas PNG (alpha preserved, frame 0 top-left, L-to-R
  T-to-B, uniform frame size; ezgif / ffmpeg `tile` / ImageMagick `-coalesce` to
  frames then `montage -tile`). Import: Default, Alpha Is Transparency on, Clamp,
  Compression None/High Quality, mipmaps on. Assign `_FlipbookTex`, set
  cols/rows/frames/FPS, `_FlipbookAmount` 1. Shader computes frame UV
  from `_Time`, alpha × sheet alpha with `_FlipCutoff` smoothstep cutout.
  Best on a viewer-facing quad; maps via UV0 on any mesh.
- **Cost:** two transparent passes; samples/pass 0 at defaults, albedo 3,
  flipbook 1, both 4. Exact-zero gates skip albedo/scanline/roll-bar/
  fresnel/flicker/noise/dropout/glitch-hash work at exactly 0 (identical
  output). No new variants (only `multi_compile_instancing`), no half
  precision added. Reduction order: reduce screen coverage → albedo
  amount 0 → Performance toggles one at a time → fewer vertices/slots on
  animated models. _BackfaceDim 0 alone does not skip the back pass.
- **Unverified:** Unity 2022.3 compile, standalone Quest frame time.
