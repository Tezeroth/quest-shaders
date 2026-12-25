# Marble and Granite Shader — Altspace / MarbleGranite (URP)

Polished marble and granite for AltspaceVR world building. One shader,
two stone families selected by **Stone type** (`_StoneType`: 0 = Marble,
1 = Granite). Marble veins are domain-warped fractal noise (the classic
marble method — no cell patterns); granite speckle is high-frequency
value noise at several scales (no Voronoi / cellular pattern anywhere).

**Target:** AltspaceVR (SideQuest relaunch), Creator SDK 4.0.46,
Unity 6000.3.21f1, Universal Render Pipeline 17.4.0, standalone Quest
assumed. Hand-written URP ShaderLab / HLSL. **This file is NOT
interchangeable with the VRChat Built-in version** — a Built-in RP /
surface shader renders pink in this SDK.

**Verification status:** Unity 6000.3.21f1 compilation, AltspaceVR
upload, Quest frame time and both-eyes (single-pass instanced stereo)
behaviour have NOT been verified. The web page preview is a WebGL
approximation. Check the Console on import and profile in the headset.

## Prerequisites (stated once)

- Unity **6000.3.21f1** with a Universal 3D (URP) project, URP **17.4.0**,
  colour space **Linear** (Project Settings → Player → Other Settings →
  Color Space). Do not use a Built-in RP project — this shader will not
  compile there.
- **AltspaceVR Creator SDK 4.0.46** installed in the project (verify in
  Window → Package Manager → SideQuest Creator SDK). Run
  **Creator SDK → Setup** and press **Fix All**; leave every item
  green/ticked before continuing.
- Android Build Support (SDK/NDK/OpenJDK) and Windows Build Support
  (IL2CPP) modules — the Creator SDK Builder builds both platforms.
- One directional light in the scene (URP reads it as the Main Light).
- A Reflection Probe covering the stone, baked (see Part 3) — in URP the
  polished finish reads the environment lighting / reflection probes, so
  without a baked probe the polish has nothing to reflect.

## Quick Setup

1. Download `MarbleGraniteAltspaceURP.zip` and unzip it. Inside are
   `MarbleGraniteAltspaceURP.shader` and this `README.md`.
2. Open your Altspace project in exactly Unity 6000.3.21f1 (URP 17.4.0,
   Creator SDK 4.0.46). Run Creator SDK → Setup and press Fix All.
3. In Unity's Project window, make a folder
   `Assets/AltspaceShaders/MarbleGranite` and drag the shader file into
   it. Check the Console (Window → General → Console) for red errors —
   none expected.
4. Create a material (right-click in that folder → Create → Material),
   name it `MarbleGranite`, and set its Shader dropdown to
   **Altspace → MarbleGranite**.
5. Drag the material onto a countertop, column, block or floor mesh.
   Leave **Triplanar** ticked (`_UseTriplanar` = 1, the default) — no
   UVs are needed.
6. Add a Reflection Probe covering the stone and bake it (see Part 3)
   so the polish can reflect the room.
7. Pick a preset from the web page and copy its values onto the material
   by hand, then upload with Creator SDK → Builder → World tab and
   check in the headset on standalone Quest, both eyes.

## Part 1 — Prerequisites & import (once)

1. Install or open exactly Unity 6000.3.21f1 in Unity Hub, with the
   Android Build Support (SDK/NDK/OpenJDK) and Windows Build Support
   (IL2CPP) modules.
2. Create or open a Universal 3D (URP) project. Colour space must be
   Linear (Project Settings → Player → Other Settings → Color Space).
3. Install the Creator SDK if it is not already in the project, then
   verify the version in Window → Package Manager → SideQuest Creator
   SDK: it must read **4.0.46**.
4. Run Setup: Creator SDK → Setup. Press **Fix All** and leave every
   item green/ticked before continuing. Keep Probe Blending and Box
   Projection enabled in the URP assets, including the Android asset —
   the polish in this shader reads the baked reflection probe through
   them.
5. Download `MarbleGraniteAltspaceURP.zip` from the web page and unzip
   it. You get two files: `MarbleGraniteAltspaceURP.shader` and
   `README.md`.
6. In Unity's Project window, make the folder
   `Assets/AltspaceShaders/MarbleGranite` (right-click Assets → Create →
   Folder). Drag the shader file into it and wait for the import
   spinner to stop.
7. Right-click in that folder → Create → Material. Name it
   `MarbleGranite`. Select it, and in the Inspector's Shader dropdown
   choose **Altspace → MarbleGranite**.
8. Check the Console (Window → General → Console) for red shader
   errors. None expected; if any appear, see Troubleshooting on the
   web page.

## Part 2, Route A — Triplanar (countertops, columns, blocks, floors)

Best for: carved or irregular geometry, countertops, columns, blocks
and floors. The pattern is projected from world space in metres, so it
needs no UVs and never seams. Triplanar is world-anchored: use it on
static geometry only — on a moving object the pattern would swim.

1. Create or select the `MarbleGranite` material (Part 1, steps 7–8).
2. Select your stone mesh and drag the material onto it (or into its
   Mesh Renderer → Materials → Element 0 slot).
3. Select the material. Under **Projection**, confirm **Triplanar** is
   ticked (`_UseTriplanar` = 1, the default).
4. Set **Pattern scale** (`_Scale`, default 1) so the pattern reads at
   true metres: leave it at 1 when the mesh is modelled at real-world
   scale.
5. Choose the family under **Stone**: **Stone type** (`_StoneType`) 0 =
   Marble, 1 = Granite. Tune the family controls (below).

**Geometry edits:** raising, sculpting or extending the mesh does not
break triplanar mapping — there are no UVs to break. The pattern stays
anchored to world space while the mesh moves through it.

## Part 2, Route B — UV mode (cut slabs and tiles)

Best for: proper cut slabs and tiles where vein direction matters, and
for moving objects. The pattern follows the mesh UVs and sticks to the
surface.

1. Create or select the `MarbleGranite` material (Part 1, steps 7–8).
2. Select the mesh and drag the material onto it (Mesh Renderer →
   Materials → Element 0).
3. On the material, under **Projection**, untick **Triplanar**
   (`_UseTriplanar` = 0).
4. Set **UV scale** (`_UVScale`, default 2) to the slab size in metres
   that UV 0–1 covers: a 2 m slab with 0–1 UVs → UV scale 2. A 0.6 m
   floor tile with 0–1 UVs → UV scale 0.6.
5. Rotate the mesh (or its UVs) to set the vein direction — in UV mode
   the veins follow the UVs, so the direction you unwrap is the
   direction the veins run.
6. For book-matched tiles, mirror alternate tiles' UVs in your 3D tool
   so neighbouring tiles mirror each other's veins.
7. If the pattern stretches or smears, the UVs are the problem — tick
   Triplanar back on and use Route A.

**Slab size guidance:** at the default Vein scale 2.2, a 2–3 m slab
shows two to four main vein crossings, which reads like real cut
Carrara. For 60 cm tiles, either raise Vein scale or accept that each
tile shows a quieter section of the pattern.

## Part 2, Route C — Bake-down (one finished hero piece)

Best for: one finished countertop or slab that will not change again,
when a headset profile shows the procedural material costing real frame
time. Baking trades per-pixel maths for texture memory and loses
instant recolouring. No frame-time comparison has been run — measure
both before assuming the bake is faster in your world.

1. Finish the mesh and give it a clean UV unwrap in your 3D tool (the
   bake is one sheet laid over the UVs).
2. In your texturing tool (Substance, Blender, or similar), paint the
   marble veins or granite speckle to match your material's colours and
   scale, or render the triplanar result to textures from the mesh.
3. Export one albedo texture (2K is plenty for a countertop; 4K for a
   hero slab you stand next to) and a roughness map if your tool
   produces one — polished areas are dark (smooth) in a roughness map.
4. In Unity, put the baked textures on a simple URP Lit material, set
   the texture Wrap Mode to Clamp, and drag it onto the original mesh.
5. Compare in the headset and keep the procedural material in the
   project — if you change the mesh, the bake is stale and must be
   redone, while the triplanar material just works.

## Part 3 — Reflection probe, light and tuning (every route)

1. Make sure the scene has **one directional light**. URP reads it as
   the Main Light; this shader is lit by the main light plus spherical-
   harmonic ambient.
2. **Reflection probe setup (needed for the polish to read):** add a
   Reflection Probe (GameObject → Light → Reflection Probe), position
   it just above the stone, and size its box to cover the stone and the
   room features the polish should reflect (windows and bright areas
   read best). Set its Type to **Baked** for static scenes.
3. Bake the probe: Window → Rendering → Lighting → Generate Lighting
   (or press Bake on the probe itself). In URP the polished finish
   samples the scene's reflection probes / environment lighting — with
   no probe, or an unbaked one, polished stone reflects only the plain
   environment and looks flat. Also check Window → Rendering → Lighting
   → Environment: Environment Lighting Source should match your scene
   (Skybox or Gradient), because the ambient term comes from there.
4. Tune the finish: **Roughness** (`_Roughness`, default 0.18) runs from
   mirror polish at 0 to honed matte at 1. **Reflection probe amount**
   (`_ProbeAmount`, default 0.9) scales how strongly the probe shows —
   set it to 0 to check the stone with no reflection at all.
5. Tune the family: for marble — **Vein scale**, **Vein turbulence**,
   **Vein contrast**, **Vein amount**, then **Gold vein amount** (0 =
   off) for Nero-style gold veining. For granite — **Speckle scale**,
   **Speckle amount**, **Speckle contrast**, then **Mica glint amount**
   (0 = off).
6. Keep **Normal strength** (`_NormalStrength`, default 0.25) low:
   polished stone is nearly flat. Raise it only for a honed, lightly
   textured finish.
7. Set scene fog (Window → Rendering → Lighting → Environment → Fog) to
   match your sky so distant stone agrees with the horizon.

## Part 4 — Upload & headset check

1. Save the scene and make sure it contains a spawn point (GameObject →
   BS → Player → Spawn Point) if it is a new world scene.
2. Open Creator SDK → Builder → World tab and upload the world.
3. Enter the world in AltspaceVR on standalone Quest and check both
   eyes: vein scale against a player avatar, the polish reflecting the
   room, and frame time with the stone filling the view. Unity compile,
   Altspace upload, Quest frame time and both-eyes behaviour are **not
   yet verified** — this step is that check.

## Properties (24, in Inspector order)

Stone: `_StoneType` Range 0–1, default 0 (0 = Marble, 1 = Granite) ·
`_BaseColor` (0.910, 0.902, 0.882) #E8E6E1.

Marble veins: `_VeinColor` (0.478, 0.510, 0.533) #7A8288 ·
`_GoldVeinColor` (0.788, 0.635, 0.294) #C9A24B · `_VeinScale` 0.5–8,
2.2 · `_VeinContrast` 0–1, 0.75 · `_VeinTurbulence` 0–3, 1.4 ·
`_VeinAmount` 0–1, 0.85 · `_GoldVeinAmount` 0–1, 0 (off) ·
`_MottleAmount` 0–1, 0.35.

Granite speckle: `_SpeckleLight` (0.851, 0.851, 0.851) #D9D9D9 ·
`_SpeckleDark` (0.165, 0.165, 0.180) #2A2A2E · `_SpeckleScale` 10–120,
55 · `_SpeckleAmount` 0–1, 0.85 · `_SpeckleContrast` 0–1, 0.8 ·
`_MicaGlint` 0–1, 0.35.

Finish: `_Roughness` 0–1, 0.18 (0 = mirror polish) · `_NormalStrength`
0–1, 0.25 · `_ProbeAmount` 0–1, 0.9.

Projection: `_UseTriplanar` toggle, 1 · `_TriplanarSharpness` 1–16, 6 ·
`_UVScale` 0.5–20, 2 · `_Scale` 0.25–4, 1.

Light: `_Seed` 0–100, 0.

Every expensive feature is gated by a uniform branch: set Gold vein
amount, Mica glint, Cloud mottling or Reflection probe amount to 0 and
that feature's maths is skipped; the family not selected by Stone type
is skipped entirely. No keyword variants are used for the gates. No
half precision is used anywhere. No Scene Color / Scene Depth / opaque
texture, no GrabPass, no stencil tricks.

## Presets (preview values — copy onto the material by hand)

- **Carrara Marble** — the defaults above (Stone type 0).
- **Nero Marquina** — Base #1C1C1F, Vein #E8E8E8, Gold vein amount 0.25,
  Vein scale 2.6, Vein contrast 0.85, Vein turbulence 1.2, Roughness
  0.12.
- **Verde Marble** — Base #1E4D3B, Vein #DDE8DD, Vein scale 2.4,
  Roughness 0.16.
- **Emperador** — Base #5A3A26, Vein #D9B98C, Vein scale 4.5, Vein
  contrast 0.6, Vein amount 0.7, Roughness 0.2.
- **Grey Granite** — Stone type 1, Base #8A8A8C, Speckle light #D9D9D9,
  Speckle dark #333338, Roughness 0.22 (other speckle values default).
- **Black Granite** — Stone type 1, Base #1C1C20, Speckle light
  #9AA0A8, Speckle dark #08080A, Speckle scale 65, Speckle amount 0.95,
  Speckle contrast 0.9, Mica glint 0.7, Roughness 0.14.

## Limits

- Static geometry in triplanar mode; use UV mode for moving objects.
- Lit by the URP main directional light plus SH ambient; additional
  lights follow URP's per-object limits and are not the main term.
- The polished finish needs a baked Reflection Probe — without one,
  polished stone reflects only the plain environment lighting.
- Relief is shading, not silhouette: Normal strength tilts the lighting
  normal; the mesh outline does not change.
- Procedural, not photographic texture; the bake-down route is the path
  to baked photographic detail.
- URP only. Not interchangeable with the VRChat Built-in version.
