# Caustic Overlay — VRChat standalone Quest (Unity 2022.3.22f1, Built-in RP, VRChat Worlds SDK 3.10.6)

Animated water-caustic light projected in **world space (metres)** as an
**additive overlay** over **any** already-textured object: ORM-packed PBR,
Standard material, `Quest/RockMoss`, vertex colours, plain colour. The base
material is never read or changed. 1 unit = 1 metre; pattern scale is cells
per metre regardless of UVs, so it stays proportionate on anything.

Downloads: `CausticOverlayQuest.shader` (the Unity shader) and this
README (condensed setup steps). The live WebGL2 preview is on the web
page; it is an approximation in a browser, not a Quest render, and its
sliders/presets change the preview only.

Target: Unity **2022.3.22f1**, **Built-in Render Pipeline (BIRP)**,
**VRChat Worlds SDK 3.10.6**, **standalone Quest** — not URP/HDRP.
No GrabPass, no depth texture, no textures, no scripts.
**Unverified:** Unity 2022.3.22f1 compile, VRChat upload and standalone
Quest frame time have not been tested.
**Optimisation pass:** default look/behaviour intended unchanged; the
baseline comparison against the pre-optimisation version is still
pending, so the two Performance tick-boxes are off by default and should
stay off until the default look has been baseline-tested (see
Performance below). No frame-time gain is claimed — none was measured.

## Unity setup (duplicate-mesh route — the implemented route)

1. Check the project first: Unity **2022.3.22f1**, **Built-in Render
   Pipeline (BIRP)**, VRChat Worlds SDK **3.10.6**, standalone Quest target.
   This shader is not a URP/HDRP drop-in.
2. Download `CausticOverlayQuest.shader` and drag it from wherever the
   browser saved it into `Assets/Shaders` in Unity's Project window
   (create the folder if needed). Wait for import; no errors should
   appear in the Console.
3. Right-click in the Project window → **Create → Material**. Name it e.g.
   `CausticOverlay`.
4. Select that material. Inspector, top **Shader** dropdown →
   **Quest → CausticOverlay**.
5. In the Hierarchy, select the object that should receive caustics (rock,
   floor, wall, prop — whatever it is textured with). Press **Ctrl+D**
   (Mac: Cmd+D). Original untouched; duplicate is the overlay shell.
6. Select the **duplicate**. Delete every **Collider** and any
   scripts/Udon behaviours. Keep only Transform + Mesh Filter + Mesh
   Renderer (for a skinned mesh, keep its SkinnedMeshRenderer instead,
   sharing the same bones and Root Bone as the original).
7. Duplicate's renderer **Materials**: put `CausticOverlay` in
   **every** slot. Multi-submesh: keep **Size** unchanged, fill each Element.
   Do **not** set Size to 1 — only submesh 0 would draw (holes).
8. Duplicate's renderer: **Cast Shadows = Off**, **Receive Shadows =
   Off**, **Light Probes = Off**, **Reflection Probes = Off**.
9. Do **not** scale the duplicate. Transform **identical** to original.
   **Normal offset** (default 0.01 m) separates surfaces along normals —
   anti-z-fighting. Raise 0.02–0.03 if flicker at distance; 0.003–0.005
   for small props.
10. Set **Water surface Y** to the water level (world Y, metres). Full at
   that height, fades to zero **Depth fade** metres below, **Fade above
   surface** metres above.
11. Choose projection directions (below; for a wall-only setup also set
    **Up-facing bias** to 0), then tune **Intensity** and
    **Pattern scale** first (default 2.2 cells/m ≈ 0.45 m cells).

## Projection directions (selectable planes)

Three world planes, each a 0–1 slider (partial mixes allowed), weighted by
|normal|^**Projection blend sharpness**:

- **Project X faces (world ZY)** — side walls facing ±X. Default 1.
- **Project top XZ** — tops/floors, top-down. Default 1.
- **Project Z wall (world XY)** — walls facing ±Z. Default 1.

All 1 = full triplanar. Top only: X=0, Y=1, Z=0. Wall only: Z=1, others 0
(or X=1 only for a side wall). All zero = no pattern. Lower **Blend
sharpness** toward 1 to let one projection spill/stretch onto neighbouring
faces; raise it to confine pattern to faces along enabled axes.
**Animated line distortion** (default 0.7) adds travelling line-stretch,
strongest on the top XZ plane, so a top-only projection distorts as it moves.

## Pattern, colour, displacement

- **Filaments:** two domain-warped voronoi layers, but **Filament width**
  (default 0.65, thinner than plain voronoi), per-cell **Width variation**
  (0.75) and animated **Width animation speed** (0.8) make widths
  non-uniform and breathing. **Sine ripple mix/scale** (0.45 / 2.4) blends
  a sine-interference layer in so it is not a uniform crack web.
- **Chromatic aberration amount/spread** (default 0.15 / 0.07 cells — kept, gentle): R and B
  pattern copies offset along flow — RGB fringes on filaments.
- **Colour variation** (0.35) mixes **Caustic colour** toward **Variation
  colour** through moving world noise (scale 0.7, speed 0.25).
- **Emission intensity** (0.6) adds glow on bright filaments; **Shimmer
  amount** (0.35) adds animated sparkle. Additive only — does not light
  neighbours or change baked lighting.
- **Vertex displacement** (metres, default 0 = off, range 0–0.25): overlay
  vertices pushed along world normals by pattern value; shell ripples.
  0 = flat/safest (values up to 0.0001 m also skip the vertex pattern
  cost), 0.10–0.25 = heavy (opt-in only). **Mesh density matters:** it is
  per-vertex, so a plain cube cannot show it — subdivide the overlay mesh
  (Blender Subdivision/remesh; vertices every few cm where it should read).
  Hard edges/split normals can crack under heavy values. Base mesh is
  never displaced.

## Controls (39 Inspector properties: original 37 + 2 Performance opt-ins)

- **Pattern (14):** Intensity, Caustic colour, Pattern scale, Filament
  sharpness, Contrast, Distortion, Second layer mix/scale, Filament width,
  Width variation, Width animation speed, Sine ripple mix/scale, Animated
  line distortion.
- **Colour (8):** Chromatic aberration amount/spread, Variation colour,
  Colour variation amount/scale/speed, Emission intensity, Shimmer amount.
- **Motion (3):** Animation speed, Flow direction, Flow drift speed.
- **Projection (6):** Project X / top XZ / Z wall, Blend sharpness, Normal
  offset, Vertex displacement.
- **Fades (6):** Up-facing bias, Water surface Y, Depth fade, Fade above
  surface, Distance fade, Grazing fade.
- **Performance (2, opt-in, default off):** single-axis projection,
  single filament layer. Leave unticked until the default look has
  been baseline-tested.

Preview presets (web page only, not a Unity file): Subtle overlay (the
default), Shallow pool, Deep lagoon, River shallows, Moonlit,
Golden hour, Fantasy colours, Chromatic, Top only, Wall XY only,
Wall ZY only. Tapping one resets every preview slider to the Subtle
overlay defaults first. **Every preset uses the identical Subtle
overlay pattern** — Intensity 0.45, Filament sharpness 2.2,
Contrast 0.9, Up-facing bias 0.8, Chromatic aberration 0.15,
Vertex displacement 0. Colour presets vary only the two colours,
except Deep lagoon, Moonlit and Golden hour, which also change the
preview-only **Base brightness** slider (no Unity property; Shallow
pool uses the default colours, so it matches Subtle overlay, and
Chromatic does not raise Chromatic aberration). Top/Wall presets vary
only the projection-direction sliders and do not change Up-facing
bias — for a wall-only Unity material, set **Up-facing bias** to 0
by hand. To use a preset in Unity, copy its slider values into the
material by hand.

## How it works / axes

Unity left-handed, Y-up (+X right, +Y up, +Z forward). Additive blending
(`Blend One One`, `ZWrite Off`, queue Transparent+10): only adds light
pattern. Cannot darken, cast/receive shadows, light neighbours, or alter
baked lighting. Over near-white bases it washes out — lower Intensity.

## Cost on Quest

One extra draw per overlay object/submesh + transparent overdraw. Per
enabled projection plane the main pattern is 2 filament layers + ripple
(56 sin-hashes; one filament = 26). Chromatic aberration's red/blue
"cheap" copies each run one filament **per enabled plane** — up to 6
filaments (156 sin-hashes), so the worst case at defaults is ~324
sin-hashes per fragment. Displacement evaluates a cheap pattern per
vertex (skipped at the default 0). Reduce in order: Chromatic
aberration = 0; fewer planes; smaller objects; shorter Distance fade.
Avoid huge full-screen overlay geometry. Merge static overlay
duplicates sharing one material where practical.

## Performance — optimisation pass (baseline pending)

Pre-pass snapshot: `CausticOverlayQuest.shader` 18,839 bytes, SHA-256
`ff274162d8638dfc57663238f3666d9cc3b44b3f0088116ef8efb27d73998597`;
`README.md` 8,020 bytes, SHA-256
`8a45cfb020de32e631ac9ee0531736c9d819d9834b568166016cc356685e3f2b`.
The pre-optimisation version had not been baseline-tested in Unity or
on Quest, so defaults are intended unchanged and quality options are
opt-in.

Always-on changes are identical-output only: exact-zero gates (fade
exactly 0 — Intensity 0, beyond Distance fade, outside the depth/above
band — or all projection sliders 0 returns black before pattern work;
Second layer mix / Sine ripple mix / Distortion / Animated line
distortion / Width variation / Up-facing bias / Grazing fade / Shimmer
amount at 0 skip their terms; colour-variation noise skipped only when
Colour variation and Shimmer are both 0) and reuse (projection weights
computed once; Chroma spread 0 reuses red for blue).

Opt-in tick-boxes, **default off**, float uniforms not keywords (no new
variants; saved materials keep settings): **Performance: single-axis
projection** (dominant plane only; seam where the dominant axis flips)
and **Performance: single filament layer** (skips second layer + ripple;
those mix sliders inert while on). No half precision was added;
existing precision untouched. Baseline test: import, confirm no Console
errors and both tick-boxes unticked. Where a copy of the
pre-optimisation version is available, compare the default look against
it from the same viewpoint before enabling either toggle; on a first
install there is no earlier version to compare, so leave both unticked,
check the default look, then try one toggle at a time and profile in
headset. No frame-time gain is claimed until measured.

## Integrated route — not implemented

Merging caustics into a base shader (e.g. editing RockMoss) would save the
extra draw/overdraw but needs an edited copy per base shader. This package
deliberately does not do that; use the duplicate-mesh route.

## Troubleshooting

- **Pink material:** compile error or wrong pipeline (URP/HDRP). BIRP only.
- **Quest/CausticOverlay missing:** shader not imported, or Console error.
- **Flickering/z-fighting:** raise Normal offset 0.02–0.03; Transform must
  match original exactly.
- **Holes:** multi-submesh Materials Size shrunk to 1; restore slots.
- **No pattern:** check projection toggles not all zero, Water surface Y /
  Depth fade, Intensity > 0, material on the duplicate.
- **Pattern on wrong faces:** adjust Project X/Y/Z and Blend sharpness.
- **Displacement invisible:** mesh too low-poly — subdivide overlay mesh.
- **Displacement cracks:** hard edges/split normals; lower amount or use
  smooth normals on overlay mesh.
- **Too strong/washed out:** lower Intensity/Emission; additive saturates
  over bright bases.
- **Physics broke:** duplicate still has a Collider — remove it.
- **Skinned overlay lags:** duplicate must share bones and Root Bone.
