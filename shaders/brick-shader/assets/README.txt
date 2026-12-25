BrickQuest — procedural brickwork shader
Quest 3 / Unity 2022.3.22f1 / Built-in Render Pipeline / VRChat SDK 3.10.6
NOT a URP/HDRP drop-in.

CONTENTS
  BrickQuest.shader   Shader "Quest/Brick". No textures — fully procedural.
  README.txt          This file: setup, bonds, POM, every preset's values.
  Editor/BrickShaderGUI.cs
                      Preset PBR Set dropdown for the material Inspector. Keep it
                      in an Editor folder inside Assets. Without it the
                      shader still works; apply preset values from below.

SETUP
  1. Drag this folder into your Unity Assets. Check the Console: no errors.
  2. Create a Material, set its Shader to Quest/Brick. Red stretcher bond
     appears immediately; there are no texture slots.
  3. Triplanar (default ON): drag onto static architecture. Brick size is in
     real metres from world space; no UVs or tangents needed. Do not move
     triplanar meshes — the pattern is world-anchored and will swim.
  4. UV mode (untick Triplanar): for moving/hero objects with a clean unwrap.
     UV Scale = pattern metres per UV unit (wall 4 m across UV 0-1 -> 4).
  5. Using both: triplanar on the building, UV for moving pieces.

BONDS
  Stretcher / Flemish / English / Stack / Herringbone.
  Header width (Flemish/English) = (length - mortar) / 2, as real brickwork.
  Herringbone uses 2:1 units at 45 degrees: length = 2*(height+mortar)-mortar.
  Scale herringbone with Brick Height. Projection Rotation turns any bond.

MORTAR DEPTH (normal relief + POM)
  Mortar Recess + Edge Rounding drive normal relief (nearly free).
  POM (parallax occlusion) marches the joint heightfield on the dominant
  projection plane. Gated for Quest:
    POM Steps 0 = march fully off. 8 = default / Quest starting point,
    12 = more depth if frame time allows, 16-24 = PC / hero walls.
    POM Depth default 0.012 m (12 mm). Head-on fragments whose maximum
    parallax offset is under 0.5 mm skip the march.
    POM Fade Distance: depth fades to zero by this camera distance (25 m).
  If frame time is tight: steps 8 -> lower -> 0, raise Relief a little.

PRESETS (values not listed = defaults below)
  Defaults: Bond Stretcher, Length 0.215, Height 0.065, Mortar Width 0.01,
  Rotation 0, Seed 7, Base #7E3520, Variation #9C4C30, Per-Brick 0.55,
  Mottling 0.45, Mortar #9E9480, Recess 0.65, Mortar Roughness 0.95,
  Roughness 0.82, Glaze 0, Relief 1, Edge Rounding 0.35, Grain 0.5,
  Pitting 0.15, Wobble 0.1, Paint #E8E4DA Amount 0 Wear 0.5, Moss 0,
  Soot 0.08, Efflorescence 0.05, Streaks 0.15, Damp 0, Dry 0,
  Patch Scale 1, Triplanar on,
  Blend Sharpness 6, UV Scale 1, Anti-Repeat 0.6, POM Depth 0.012,
  POM Steps 8, POM Fade 25.

  Red                 defaults.
  Staffordshire Blue  Base #2E3440, Variation #454E5E, Per-Brick 0.35,
                      Mottling 0.25, Mortar #8D8574, Recess 0.5, Roughness
                      0.55, Glaze 0.25, Grain 0.25, Pitting 0.05, Wobble
                      0.03, Edge Rounding 0.2.
  London Stock        Base #B08D57, Variation #C4A26B, Per-Brick 0.5,
                      Mottling 0.6, Mortar #A99E88, Soot 0.35, Streaks 0.4,
                      Efflorescence 0.1, Roughness 0.9, Grain 0.6,
                      Pitting 0.2, Wobble 0.2.
  Engineering         Base #6E2F22, Variation #7D3A28, Per-Brick 0.25,
                      Mottling 0.2, Mortar #7E7668, Recess 0.4, Roughness
                      0.45, Glaze 0.15, Grain 0.2, Pitting 0.02, Wobble
                      0.02, Edge Rounding 0.15, Soot 0.05.
  Reclaimed           Base #7C3A28, Variation #9C5A3A, Per-Brick 0.9,
                      Mottling 0.7, Mortar #B3A68C, Recess 0.8, Roughness
                      0.95, Grain 0.8, Pitting 0.5, Wobble 0.45, Moss 0.15,
                      Soot 0.15, Streaks 0.25, Edge Rounding 0.6,
                      Damp 0.3, Dry 0.3.
  White Painted       Paint #E8E4DA, Paint Amount 0.92, Paint Wear 0.45,
                      Roughness 0.8, Grain 0.4.
  Black               Base #232323, Variation #33302C, Per-Brick 0.4,
                      Mottling 0.35, Mortar #4A4741, Roughness 0.7,
                      Glaze 0.1, Soot 0.2, Grain 0.4.
  Handmade            Base #9A4A30, Variation #B46A42, Per-Brick 0.75,
                      Mottling 0.65, Wobble 0.85, Grain 0.75, Pitting 0.35,
                      Edge Rounding 0.55, Recess 0.75, Mortar #B0A28A,
                      Roughness 0.92, Length 0.22, Height 0.07,
                      Mortar Width 0.012.
  Tumbled             Base #8F4630, Variation #A86A48, Per-Brick 0.65,
                      Mottling 0.55, Wobble 0.5, Edge Rounding 0.95,
                      Grain 0.6, Pitting 0.3, Recess 0.7, Mortar #A89A80,
                      Roughness 0.9.
  Glazed              Base #1F5F5B, Variation #2A7A72, Per-Brick 0.3,
                      Mottling 0.15, Roughness 0.18, Glaze 1, Grain 0.1,
                      Pitting 0.02, Wobble 0.02, Recess 0.45,
                      Mortar #CFC8B8, Edge Rounding 0.2, Soot 0.02,
                      Streaks 0.05.
  Weathered / Mossy   Base #7A3C2A, Variation #8F5A3C, Per-Brick 0.65,
                      Mottling 0.6, Moss 0.8, Streaks 0.55,
                      Efflorescence 0.35, Soot 0.25, Patch Scale 0.7,
                      Recess 0.8, Grain 0.8, Pitting 0.4, Mortar #8F8672,
                      Roughness 0.95, Damp 0.55, Dry 0.15.
  Soot                Base #5A3428, Variation #6E4232, Per-Brick 0.5,
                      Mottling 0.5, Soot 0.85, Streaks 0.7,
                      Efflorescence 0.05, Mortar #6B6257, Roughness 0.95,
                      Grain 0.65, Pitting 0.25, Damp 0.25.
  Accrington Nori     Base #7E2F1E, Variation #93402A, Per-Brick 0.3,
                      Mottling 0.2, Mortar #8A8072, Recess 0.45, Roughness
                      0.42, Glaze 0.2, Grain 0.18, Pitting 0.02, Wobble
                      0.02, Edge Rounding 0.12, Soot 0.04.
  Ruabon Red          Base #9C4630, Variation #B05A3C, Per-Brick 0.4,
                      Mottling 0.35, Mortar #A79A84, Roughness 0.72,
                      Grain 0.35, Pitting 0.06, Wobble 0.05,
                      Edge Rounding 0.2.
  Cheshire Handmade   Base #96452E, Variation #B06A44, Per-Brick 0.8,
                      Mottling 0.65, Mortar #B3A68C, Recess 0.75,
                      Roughness 0.92, Grain 0.7, Pitting 0.3, Wobble 0.6,
                      Edge Rounding 0.5, Length 0.23, Height 0.07,
                      Mortar Width 0.012, Dry 0.2.
  Red Rubber          Base #A04A34, Variation #AC5A40, Per-Brick 0.35,
                      Mottling 0.3, Mortar #C2B49A, Mortar Width 0.004,
                      Recess 0.3, Roughness 0.78, Grain 0.55,
                      Pitting 0.08, Wobble 0.25, Edge Rounding 0.3.
  Gault Buff          Base #C9B18A, Variation #D8C49C, Per-Brick 0.45,
                      Mottling 0.5, Mortar #B8AB90, Roughness 0.88,
                      Grain 0.55, Pitting 0.15, Wobble 0.15, Soot 0.12,
                      Streaks 0.2, Dry 0.25.

NOTES
  - Change Variation Seed per building so tints/weathering differ.
  - Course height = Height + Mortar Width (75 mm default). Fit whole courses
    to wall height, or shift the mesh vertically.
  - No texture memory. Cost is fragment maths: triplanar evaluates the
    colour stack once per contributing axis (axes under 0.4% weight are
    skipped, so flat walls usually pay once); POM adds the gated march.
    UV mode is cheapest. Optional layers (mottling, grain, pitting, moss,
    salt, streaks, damp, dry, paint) are uniform-gated: amount 0 = the
    noise is never evaluated.
  - Keep brick architecture within ~200 m of the world origin: triplanar
    world-space hashing loses precision far out.
  - If a material shows flat colour with no brickwork, the shader fell
    back to Diffuse (compile failure or unsupported target). Check the
    Console. Target is 3.0 (ES3.0-safe); no custom keywords, so bond /
    triplanar / preset add no shader variants.
  - Unity compile and Quest 3 frame time are NOT verified.
    This is a source-level audit only. Check the Console on import,
    confirm brickwork in a standalone build, and profile in headset.

APPLICATION
  Default: drag the material onto the object. Triplanar is on by default:
  true-metre brick size from world space, courses wrap corners, curves and
  the top, no UVs or tangents needed. Keep the object static (the pattern
  is world-anchored). For a moving object, duplicate the material, untick
  Triplanar, set UV Scale to pattern metres per UV unit, clean unwrap.
  Short alternative, outside wall only: apply the material to an
  outward-facing plane or the outward-facing material slot. A single-sided
  plane is invisible from behind (back faces are culled) — fine for a
  facade nobody goes behind; otherwise use the default on a sealed object.

SELECTABLE PBR SETS + MEMORY TRADE-OFF
  Seventeen brick sets are selectable in the web preview and from the
  Preset PBR Set dropdown at the top of the material Inspector in Unity (keep the
  Editor folder in Assets; the shader works without it, values are listed
  above and in the web page). Applying a set writes its appearance values
  to the material; bond, rotation, seed, projection and POM are untouched,
  and tweaks afterwards stick.
  Sets: Red, Staffordshire Blue, London Stock, Engineering, Reclaimed,
  White Painted, Black, Handmade, Tumbled, Glazed, Weathered/Mossy, Soot,
  Accrington Nori, Ruabon Red, Cheshire Handmade, Red Rubber, Gault Buff.
  Memory: procedural sets cost ZERO texture memory — all 17 selectable at
  once, each material a few hundred bytes of parameters. A baked texture
  PBR set (albedo/normal/ORM, 2K, ASTC, with mips) is roughly 4-7.5 MB;
  17 such sets would be roughly 68-128 MB. The trade-off: this shader
  spends fragment maths instead of memory, and its detail ceiling is
  procedural grain/mottling rather than photographic micro-detail.

WEATHERING
  Moss, soot, efflorescence, rain streaks, water damage/damp (darkens,
  saturates and wets low patches, roughness drops so they sheen) and dry
  patches (pale, dusty, roughness back up) are separate controls, sized by
  Weathering Patch Scale (larger = smaller, denser patches;
  smaller = broader patches).

PERFORMANCE (optimisation pass, 2026-12-17)
  Findings first, from the shader source. There are no texture taps at
  all: every "tap" is procedural value noise (each vnoise = 4 hash21
  calls; each fbm = 3 vnoise). At defaults, one projection evaluated
  19 vnoise calls (wobble 2, mottling fbm 3, grain colour 1, mortar
  speckle 2, grain height fbm 3, pitting 1, two weathering patch fbm 6,
  rain streaks 1) plus 3 per-brick hashes. Triplanar multiplies the
  per-axis part by the number of contributing axes (flat wall usually
  1, corners/curves 2-3; axes under 0.4% weight are skipped). POM adds
  up to POM Steps + 2 brick-layout evaluations on the dominant plane
  only (each layout includes the 2-vnoise wobble warp at defaults);
  it early-outs on brick faces and head-on views, and the distance
  fade shrinks depth until the march gate skips it — the step count
  itself does not shrink with distance. Bond layout maths itself is
  cheap arithmetic next to the noise; herringbone is a closed-form
  branch, no array indexing. Normal relief (screen-space derivative
  bump) and the Standard PBS lighting are once per fragment, on top
  of the brick maths. Bond / Triplanar / Preset are float uniforms,
  not keywords, so they add no variants; optional layers are
  uniform-gated (amount 0 = noise never evaluated). The Editor preset
  script is editor-only (Inspector redraw / preset click) and costs
  nothing at runtime; _Preset is Inspector-only and the shader never
  reads it. There is no bake code in this package beyond Unity's
  standard lightmap meta pass (editor/build time, not frame time).

  What changed in this pass — output-identical reuse/early-outs only:
  world-anchored weathering fields (patch fbm x2, streak noise, soot
  factor, dry-patch fbm) are computed once per fragment instead of
  once per triplanar axis; mortar speckle noise is skipped where the
  mortar factor is exactly 0; the POM march reuses its previous
  height sample instead of re-evaluating it; zero Mortar Recess
  (flat heightfield) skips the POM march; exact-zero Glaze / Soot
  skip a multiply-by-one. No properties, ranges, defaults, presets
  or precision changed, and no half precision was added. The Editor
  script is byte-identical to the previous package.

  No frame-time gain is claimed: this is a source-level audit.
  No baseline frame-time test has been run yet, and Unity compile, editor
  GUI behaviour, VRChat upload and Quest frame time remain unverified
  until tested in Unity 2022.3.22f1 / standalone Quest. If frame time
  is tight, the existing cheaper routes are, in order: POM Steps
  8 -> lower -> 0; UV mode instead of triplanar on large flat walls;
  set unused layers (mottling, grain, pitting, wobble, anti-repeat,
  soot, efflorescence, streaks, moss, damp, dry, paint) to 0.
  Accuracy pass (2026-12-17): fresh-material colour defaults in the
  shader were aligned to the Red preset hex values above (Base
  #7E3520, Variation #9C4C30, Mortar #9E9480, Paint #E8E4DA), so a
  new material, the Red preset and the web preview start identical.
  No other property, range, preset or precision changed; no half
  precision was added.
