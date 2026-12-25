# Sandstone Cliff Strata Shader — Altspace / SandstoneCliffStrata (URP)

Layered sedimentary sandstone for AltspaceVR world building: horizontal
strata bands in a four-colour sandstone palette, bent by warp and tilt, with
differential erosion relief, fine grain, dust on ledges and desert-varnish
streaks. Fully procedural — no textures.

**Target:** AltspaceVR (SideQuest relaunch), Creator SDK 4.0.46, Unity
6000.3.21f1, Universal Render Pipeline 17.4.0, standalone Quest assumed.
Hand-written URP ShaderLab/HLSL. This is NOT the VRChat Built-in version
(Unity 2022.3.22f1 / Built-in RP / VRChat Worlds SDK 3.10.6) — the two
downloads are **not interchangeable**: a Built-in / surface shader renders
pink in this SDK.

**Verification status:** Unity 6000.3.21f1 compilation, AltspaceVR upload,
Quest frame time and both-eyes (single-pass instanced stereo) behaviour
have NOT been verified. The web page preview is a WebGL approximation.
Check the Console on import and profile in the headset.

## Prerequisites (stated once)

- Unity 6000.3.21f1 with the Universal Render Pipeline 17.4.0 (the
  AltspaceVR Creator SDK 4.0.46 template project).
- AltspaceVR Creator SDK 4.0.46, build target Android (standalone Quest
  assumed).
- One directional light in the scene and a baked Reflection Probe over
  the cliff (see Route A, step 5).

## Quick Setup

1. Download `SandstoneCliffStrataAltspaceURP.shader` and copy it into your
   Unity project under `Assets/Shaders` (create the folder if it does not
   exist).
2. Open the Console (Window → General → Console) and confirm there are no
   red errors mentioning SandstoneCliffStrata.
3. Create a material (right-click in Project → Create → Material), name it
   `SandstoneCliff`, and set its Shader dropdown to
   **Altspace → SandstoneCliffStrata**.
4. Drag the material onto a static cliff, canyon wall or block mesh. Leave
   **Triplanar** ticked (`_UseTriplanar` = 1, the default) — no UVs are
   needed and there are no seams.
5. Add one Directional Light if the scene has none, add a Reflection Probe
   covering the cliff, and bake lighting (Window → Rendering → Lighting →
   Generate Lighting).
6. Check the Console again, then build for Quest standalone and check the
   look and frame time in the headset.

## Route A — Procedural triplanar (default)

Best for: flexible use on many meshes, cliffs you are still sculpting,
instant recolouring from the material Inspector. The pattern is projected
from world space in metres, so it needs no UVs and never seams.

1. Complete Quick Setup steps 1–3.
2. Select the material and confirm **Triplanar** is ticked
   (`_UseTriplanar` = 1) under the **Projection** header.
3. Drag the material onto each static cliff mesh (Mesh Renderer →
   Materials → Element 0).
4. Tune the bands: **Strata scale** sets bands per metre (default 1.1,
   about 0.9 m per band); **Strata tilt** leans the bands; **Warp amount**
   bends them.
5. Keep the meshes static at runtime — the pattern is anchored to world
   space and would swim on a moving object.

**Geometry edits:** raising, sculpting or extending the mesh in Unity
does not break triplanar mapping — there are no UVs to break. The bands
stay at the same world heights while the mesh moves through them. After a
large height change, re-check that the band thickness still suits the mesh.

## Route B — UV mode (simple geometry, clean UVs)

Best for: a simple block or plane with clean UVs, or a moving object
(triplanar is world-anchored and would swim). Strata bands still follow
world Y, so bands stay horizontal.

1. Complete Quick Setup steps 1–3.
2. Select the material and untick **Triplanar** (`_UseTriplanar` = 0)
   under the **Projection** header.
3. Set **UV scale** (`_UVScale`) to the metres your UV 0–1 span covers
   (a 20 m plane with 0–1 UVs → UV scale 20).
4. Drag the material onto the mesh.
5. If the grain or dust stretches, the UVs are the problem — tick
   Triplanar back on and use Route A.

## Route C — Bake-down (one finished hero cliff, lowest runtime cost)

Best for: one finished cliff mesh that will not change again, when a
headset profile shows the procedural material costing real frame time.
Baking trades per-pixel maths for texture memory and loses instant
recolouring. No frame-time comparison has been run — measure both before
assuming the bake is faster in your world.

1. Finish the cliff mesh and give it a clean UV unwrap in your 3D tool
   (the bake is one sheet laid over the UVs).
2. In your texturing tool (Substance, Blender, or similar), paint the
   strata with the same band colours and spacing as your material
   (Strata scale in bands per metre converts directly), or render the
   triplanar result to textures from a high view of the mesh.
3. Export one albedo texture (2K for a backdrop cliff, 4K for a hero
   cliff you stand next to) and a normal map from the same relief if your
   tool produces one.
4. In Unity, put the baked textures on a simple URP Lit material, set
   the texture Wrap Mode to Clamp, and drag it onto the original mesh.
5. Compare in the headset and keep the procedural material in the project
   — if you re-sculpt the mesh, the bake is stale and must be redone,
   while the triplanar material just works.

**Triplanar vs UV-packed:** triplanar projects from three world axes and
needs nothing from the mesh — no seams, no stretching, up to three pattern
evaluations per pixel. UV-packed evaluates once and sticks to the surface,
but only looks right with a careful unwrap, and seams can show where UV
islands meet. For cliffs and canyon walls, triplanar is the safer default;
UV is the cheaper option on simple, well-unwrapped geometry.

## Properties (25, in Inspector order)

Band colours: `_BandColorA` (0.780, 0.620, 0.420), `_BandColorB` (0.660,
0.450, 0.260), `_BandColorC` (0.560, 0.290, 0.190), `_BandColorD` (0.760,
0.640, 0.550), `_DustColor` (0.840, 0.720, 0.550).

Strata: `_StrataScale` Range 0.2–4, default 1.1 · `_BandContrast` 0–1,
0.65 · `_ColorVariation` 0–1, 0.55 · `_WarpAmount` 0–1, 0.45 ·
`_StrataTilt` −15–15 degrees, 2 · `_BoundaryJitter` 0–1, 0.5.

Grain and relief: `_GrainAmount` 0–1, 0.6 · `_GrainScale` 2–60, 28 ·
`_ErosionAmount` 0–1, 0.6 · `_NormalStrength` 0–2, 1 · `_ParallaxAmount`
0–1, 0.35.

Slope dressing: `_DustAmount` 0–1, 0.45 · `_VarnishStreaks` 0–1, 0.35 ·
`_MottleAmount` 0–1, 0.4 · `_Roughness` 0–1, 0.92.

Projection: `_UseTriplanar` toggle, 1 · `_TriplanarSharpness` 1–16, 6 ·
`_UVScale` 1–100, 20.

Light: `_ProbeAmount` 0–1, 0.15 · `_Seed` 0–100, 0.

Every expensive feature is gated by a uniform branch: set Grain amount,
Erosion amount, Parallax amount, Dust amount, Varnish streaks, Mottling
or Reflection probe amount to 0 and that feature's maths is skipped. No
keyword variants are used for the gates, and no half precision is used
anywhere. Lighting is URP Forward: main directional light, SH / probe
ambient, plus up to 4 additional lights per object (diffuse only). The
parallax is the same 3-step offset march as the Built-in version — URP
needs no change there, so there is no platform fallback difference.

## Presets (preview values — copy onto the material by hand)

- **Classic Sandstone Cliff** — the defaults above.
- **Red Rock Canyon** — Band A #B0703F, Band B #8F4526, Band C #6E2F1D,
  Band D #C08B62, Dust #D9B98C; Strata scale 0.9, Band contrast 0.75,
  Warp 0.55, Varnish streaks 0.5, Roughness 0.94.
- **Pale Desert Sandstone** — Band A #DCC49A, Band B #D3B98E, Band C
  #C4A87E, Band D #E7DCC2, Dust #EBDCBB; Band contrast 0.4, Colour
  variation 0.4, Warp 0.3, Dust amount 0.65, Varnish streaks 0.1.
- **Banded Strata** — Band A #E3D3AC, Band B #7A3B26, Band C #D9B87C,
  Band D #8F4A30; Strata scale 1.6, Band contrast 1, Boundary jitter 0.25,
  Erosion amount 0.8, Dust amount 0.25, Varnish streaks 0.2.

## Limits

- Static geometry in triplanar mode; use UV mode for moving objects.
- URP Forward lighting: one main directional light plus up to 4
  additional lights per object; ambient from SH / light probes and the
  reflection probe.
- Strata follow world Y — a mesh rotated onto its side gets bands across
  its world height, not along its local height.
- Procedural, not photographic texture; the bake-down route is the path
  to baked photographic detail.
- URP only (Unity 6000.3.21f1 / URP 17.4.0 / Creator SDK 4.0.46). Not
  interchangeable with the VRChat Built-in version.
