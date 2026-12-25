# Roof Tiles — AltspaceVR (URP port)

AltspaceVR port #22 of Quest/RoofTiles (Quest Shader #22). One
drag-and-drop procedural roofing smart material: nineteen PBR sets
(Terracotta Pantile, Welsh Slate, Spanish Slate, Fibre-Cement
Slate, Clay Plain Red, Staffordshire Blue Plain, Norfolk Pantile,
Double Roman Brown, Concrete Flat Grey, Concrete Flat Red, Spanish
Barrel, Glazed Green Pantile, Asphalt Shingle Charcoal, Cedar
Shake, Zinc Standing Seam, Copper Verdigris Seam, Thatched, Mossy
Old Slate, Weathered Wet Clay), ten profiles (slate, clay plain,
pantile, double roman, concrete flat, Spanish barrel, asphalt
shingle, cedar shake, standing seam metal, thatch), overlapping
courses with butt shadow, channel AO, per-tile variation,
weathering (moss, lichen, soot, efflorescence, down-slope water /
rust streaks, wet, dry) and gated parallax occlusion mapping
(POM). **Fully procedural: no textures at all, zero texture
memory.** The 45 properties here share names, ranges and
defaults with the VRChat version and the 19 presets match,
rewritten for URP includes and HLSL syntax — but the VRChat
version has a 46th property, `_PerfCheapPatches`, which is
absent here; the gates here are the existing uniform values.
**No GrabPass, no Scene Color, no Scene Depth / depth texture
read, no opaque texture, no tessellation, no runtime scripts** —
one opaque forward pass plus ShadowCaster and DepthOnly.
1 Unity unit = 1 m; default Terracotta Pantile cover width
250 mm, gauge (exposed row) 260 mm.

**Read this first:** three things decide whether this works.
1. **Slope-aligned by default, static roofs.** Courses stay level
   and run down any pitch from ONE pattern evaluation, true-metre
   tile size, no UVs or tangents. The pattern is world-anchored,
   so a moving roof swims — moving pieces need UV mode (Route C).
   Judge tile size from the ground at eye height, not from above.
   Keep roofs within ~200 m of the world origin (world-space
   hashing loses precision far out).
2. **Cone and caps are separate duplicates.** Turret cones need
   their own material copy in Cone wrap mode with the cone centre /
   eave radius / eave height set (Route B) — slope projection on a
   cone bunches and mirrors tiles. Ridge/hip cap logs are geometry
   with a UV-mode duplicate (U around the log, V along it, metres).
3. **Keep the Editor folder.** `Editor/RoofAltspaceShaderGUI.cs`
   adds the nineteen-set **Preset** dropdown;
   `Editor/RoofAltspaceBakeWindow.cs` adds **Altspace > Bake Roof
   Tiles** (tileable PBR bake for distant roofs). Both editor-only:
   C# does not run in published Altspace worlds, but values they
   write / textures they bake upload with the world. Without them
   the shader still works — type preset values from Preset values
   below. They must sit in a folder named `Editor` inside `Assets`.

**Lighting scope:** main directional **receiving its shadow** +
additional Forward lamps (Quest: at most 4 extra lights per
object, only the main directional casts shadows) + SH ambient +
baked reflection probe (glazed/wet/metal sheen; without a baked
probe it falls back to the scene default reflection and looks
flat). There is **no lightmap sampling** in this shader (a stated
deviation from the Built-in surface original), so baked
light/shadow detail does not land on the roof itself. Plan scene
lighting around that (Route D).

**Unity 6 / URP performance kept in** (not stripped to match
VRChat BIRP): all
45 properties in one `UnityPerMaterial` CBUFFER in Properties
order, so the material is **SRP Batcher compatible** (cheaper
material binds than Built-in per-material uploads); `half4`
output; `[loop]` on the POM march; URP reflection-probe
blending / box-projection / atlas variants so URP 17 selects
baked probes without extra passes; explicit ShadowCaster +
DepthOnly passes instead of a FallBack shader's extra variants;
`multi_compile_instancing` so repeated roof pieces can GPU
instance. No custom keywords beyond URP's own light/probe/fog
variants, and no `_PerfCheapPatches` or separate Performance
toggle in this Altspace version: the gates are the existing
uniform material values saved on the material (POM steps,
weathering amounts), not keywords. POM defaults on at 8 steps
(0 skips the march; overlap occlusion goes, relief stays);
Efflorescence and Wet default 0 = off, other weathering layers
default on at small amounts, and 0 skips a layer's noise. These are pipeline wins; fragment maths is unchanged.

**Not verified:** not compiled in Unity 6000.3.21f1, Editor
scripts not compiled, not Altspace Builder upload-validated,
in-Altspace look and Quest frame time not measured (see
Verification status). Unity, Altspace and Quest testing remain to be done.

## Target workflow (checked 16 Dec 2026)
- Relaunched AltspaceVR Creator SDK **4.0.46** (SideQuest package
  registry, published 13 Dec 2026; deep-research recheck 16 Dec
  2026 against official altvr.app docs + SideQuestVR/CreatorSDK
  docs). GitHub main/docs may lag (4.0.44/4.0.45 wording) —
  installer/registry is authoritative for latest.
- Unity **6000.3.21f1** exactly, URP **17.4.0**, Universal 3D
  template. Android + Windows Build Support (spaces build for
  both). Linear colour space, .NET Standard 2.1, Active Input
  Handling Both (restart Unity after changing it).
- Forward rendering on Quest; Forward (suggested) or Forward+ on
  Windows. This shader's additional-light loop runs in Forward;
  in Windows Forward+ lamps will not light the roof (main
  directional, ambient and probe still do) — use Forward on
  Windows if lamp response matters.
- Custom URP shaders are supported in worlds. Hand-written
  shaders must pass the eye index or they render in one eye only
  — the stereo macros are in this `.shader` file, in every pass,
  where the Builder VR-shaders check can read them. Flat-screen
  Play mode does not reveal a one-eye problem; check in headset.
- Quest opaque/depth screen textures are **OFF**: Scene Color /
  Scene Depth effects do not work there. This shader never reads
  them. It does not write passthrough stencil bit 128.
- The 15-shader `BS/Mobile/...` Safe restriction applies to
  other players' avatars/inventory, **not** world scene
  materials — it does not block this shader in a world.
- Builder sign-in: Creator SDK > Builder, **Sign in** opens
  altvr.app/link with a code; building works signed out, uploads
  need sign-in. Build output is `Assets/WebRoot/asset.world`.
  Builder-created worlds are **Private** by default.

## Custom shaders in AltspaceVR (documented)
Custom URP / Shader Graph shaders work in worlds subject to the
stereo and screen-texture rules above. Built-in RP shaders
(including the VRChat `Quest/RoofTiles` file) render **pink** in
URP and are flagged by the Builder Materials check — do not drop
the VRChat file into an Altspace project. C# scripts do not run
in published worlds; the Editor preset/bake scripts only write
material values / bake textures in the editor.
Keep **Strip Unused Variants** ticked and **Probe Blending** /
**Box Projection** on in URP assets including Android, or baked
probes will not blend/box-project even though the app has both
on. Your project's URP assets decide which shader variants the
world carries.

## Files
- `RoofTilesAltspaceURP.shader` — Shader `Altspace/RoofTiles`.
  No texture slots.
- `Editor/RoofAltspaceShaderGUI.cs` — preset dropdown. Keep in an
  `Editor` folder inside Assets. Renamed from the VRChat
  `RoofShaderGUI` so both can sit in one project; preset
  names/values/logic identical.
- `Editor/RoofAltspaceBakeWindow.cs` — **Altspace > Bake Roof
  Tiles** tileable PBR bake. Renamed from `RoofBakeWindow`; bake
  logic identical, menu/shader name updated.
- `README.md` — this file.
- No textures, no mesh, no generator, no zip required.

## Properties (45 in this Altspace version)
45 properties, sharing names/labels/ranges/defaults with the
VRChat version's corresponding properties (its 46th,
`_PerfCheapPatches`, is absent here), including the
`[Enum(...)]` preset/profile/projection attributes and the
hidden `_BakeMode`. `_Preset` is inert without the Editor GUI
script — the shader itself never reads it; the GUI applies
the set.

| Property | Label | Range | Default |
|---|---|---|---|
| _Preset | Preset (applies set, then tweak freely) | Custom + 19 sets | 1 (Terracotta Pantile) |
| _Profile | Tile profile | Slate/Clay Plain/Pantile/Double Roman/Concrete Flat/Spanish Barrel/Asphalt Shingle/Cedar Shake/Standing Seam Metal/Thatch | 2 Pantile |
| _TileWidth | Cover width (m) | 0.05–0.6 | 0.25 |
| _Gauge | Gauge / exposed row (m) | 0.05–3.0 | 0.26 |
| _Stagger | Course stagger (0–1 of width) | 0–1 | 0 |
| _SideGap | Side gap / keyway (m) | 0–0.03 | 0.004 |
| _ButtLift | Butt lift / overlap step (m) | 0–0.06 | 0.02 |
| _ProfileAmp | Profile curve height (m) | 0–0.09 | 0.045 |
| _Rotation | Projection rotation (deg) | -90–90 | 0 |
| _Seed | Variation seed | 0–100 | 7 |
| _BaseColor | Base colour | colour | (0.3231, 0.0685, 0.0273) #9A4A2E |
| _VarColor | Variation colour | colour | (0.4564, 0.1221, 0.0452) #B4623C |
| _PerTileVariation | Per-tile variation | 0–1 | 0.55 |
| _Mottling | Within-tile mottling | 0–1 | 0.45 |
| _GapColor | Gap / shadow colour | colour | (0.0273, 0.0152, 0.0097) #2E2119 |
| _ButtShadow | Butt shadow (course AO) | 0–1 | 0.65 |
| _Roughness | Roughness | 0–1 | 0.85 |
| _Metallic | Metallic | 0–1 | 0 |
| _Glaze | Glaze / sheen | 0–1 | 0 |
| _Relief | Relief strength (normal) | 0–2 | 1 |
| _Grain | Surface grain / cleft | 0–1 | 0.5 |
| _Chips | Chips / pitting | 0–1 | 0.15 |
| _Wobble | Tile jitter / handmade wobble | 0–1 | 0.15 |
| _Moss | Moss | 0–1 | 0.08 |
| _Lichen | Lichen | 0–1 | 0.05 |
| _Soot | Soot / grime | 0–1 | 0.08 |
| _Efflorescence | Efflorescence (salt) | 0–1 | 0 |
| _Streaks | Water / rust streaks (down-slope) | 0–1 | 0.2 |
| _Wet | Wet (darken + sheen) | 0–1 | 0 |
| _Dry | Dry / dusty patches | 0–1 | 0.1 |
| _PatchScale | Weathering patch scale | 0.2–3 | 1 |
| _Projection | Projection | Slope-aligned/Triplanar/UV/Cone wrap | 0 Slope-aligned |
| _BlendSharpness | Triplanar blend sharpness | 1–16 | 6 |
| _UVScale | UV scale X (m per UV unit) | 0.1–20 | 2 |
| _UVScaleY | UV scale Y (m per UV unit) | 0.1–20 | 2 |
| _AntiRepeat | Anti-repeat macro variation | 0–1 | 0.6 |
| _ConeCenterX | Cone centre X (m) | Float | 0 |
| _ConeCenterZ | Cone centre Z (m) | Float | 0 |
| _ConeRadius | Cone eave radius (m) | 0.05–10 | 1 |
| _ConeBaseY | Cone eave height Y (m) | Float | 0 |
| _ConeSeam | Cone seam angle (deg) | -180–180 | -110 |
| _POMDepth | POM depth (m) | 0–0.08 | 0.03 |
| _POMSteps | POM steps (0 = off) | 0–24 | 8 |
| _POMFadeDistance | POM fade distance (m) | 2–60 | 25 |
| _BakeMode | Bake Mode (hidden; Editor window only) | Float | 0 |

## How it works
Each profile is one closed-form cross-section curve across a tile
(slate camber, pantile S-curve roll+pan, barrel half-round,
standing-seam pan+seam, thatch bundle crown…). Courses overlap:
the butt of the course above shades the top of the exposed gauge
(butt shadow), channels sit darker than rolls (channel AO), side
gaps/keyways darken and occlude. Each tile hashes its identity
for tint/value/hue jitter; mottling, directional grain (slate
cleft, shake split, thatch straws, brushed metal run down-slope),
chips and handmade wobble break up the face. Derivative-bump
normal relief plus gated POM over the overlap heightfield gives
real overlap depth at grazing angles. Moss prefers gaps, channels,
butt lines and up-facing slopes; lichen and efflorescence patch;
streaks run down-slope (rust weep on metal); wet darkens,
saturates and sheens (channels wettest); dry dusts back up.
Anti-repeat macro variation plus Variation Seed mean two roofs
with the same preset never read as copies. Every optional layer
is uniform-gated: amount 0 = its noise is never evaluated. No
Voronoi pattern anywhere.

## Projection / bake — which route, and why
Plainly, the four projections and the bake choice:

| | Slope-aligned (default, Route A) | Cone wrap (Route B) | UV (Route C) | Triplanar (Route C) |
|---|---|---|---|---|
| Best for | Pitched roof slopes, any pitch, static | Turret cone duplicate only | Moving pieces, ridge/hip cap logs, clean unwrap | Sculpted masses, no usable unwrap |
| Setup cost | None: drag on, true metres | Duplicate + centre/radius/eave height | Unwrap, UV Scale X/Y per mesh | None |
| Shading cost | Pattern once — cheapest | Pattern once | Pattern once | Pattern per contributing axis (2–3 on a 45° roof) |
| Gains | Courses level on any pitch, no seams/ghosting | Level rings around cone, joints to the point, whole tiles at eave | Pattern sticks when object moves | Flows over corners/curves, no seams |
| Watch out | World-anchored: moving swims; mirrors on cap logs; bunches on cones | One seam line (put it at the back); tiles wedge to point | Stretched UVs stretch tiles; V must run up-slope | 45° roofs blend two projections = ghosting; priciest |

**Bake-down vs procedural:** this shader is procedural — all 19
sets cost zero texture memory, profile/size/colour/weathering
stay live, and the cost is fragment maths (see Cost / limits).
**Altspace > Bake Roof Tiles** bakes a tileable albedo / normal /
height / mask set (whole tiles across, whole courses up, so it
layout repeats — per-tile tint, noise and weathering patches
are not periodic, so check the repeat seam) for distant roofs on a plain URP Lit material:
roughly 4–7.5 MB for a 2K ASTC set with mips (estimate), ~1–1.9 MB
at 1K. Baking trades that memory for cheaper per-pixel shading
and freezes profile/weathering into the bake; the baked set is
flat (no POM overlap, no per-roof seed) unless you keep the
procedural material up close — hybrid: procedural near roofs,
baked far roofs. Neither is claimed to beat the other in frame
time without profiling your scene in headset — procedural spends
maths, baked spends memory and bandwidth. Note this shader does
not sample lightmaps, so a baked URP Lit roof is also the route
if baked AO/contact shadow on the roof itself is essential.
**Mask repack for URP Lit:** the bake mask is R=roughness,
G=metallic, B=occlusion (as the VRChat original). URP Lit wants
a Metallic map (R=metallic, A=smoothness) and an Occlusion map
(G=occlusion), so either set Metallic/Smoothness scalars by eye
and skip the mask, or repack in an image editor: Metallic map
R = mask G, A = 1 − mask R; Occlusion map G = mask B. Import the
normal bake as a Normal map, wrap Repeat on all bakes.

## Setup — common prerequisites (once)
- [ ] 1. Download `RoofTilesAltspaceURP.shader`,
  `RoofAltspaceShaderGUI.cs`, `RoofAltspaceBakeWindow.cs` and this
  README. No textures, no mesh, no generator, no package.
- [ ] 2. Unity Hub: install/open exactly Unity 6000.3.21f1 with
  Android Build Support (SDK/NDK/OpenJDK) and Windows Build
  Support (IL2CPP).
- [ ] 3. Create/open a Universal 3D (URP) project. Do not use a
  Built-in RP project.
- [ ] 4. Install the Creator SDK: download
  `Install-com.sidequest.creator-sdk-latest.unitypackage`, then
  double-click it with the project open, or use Assets > Import
  Package > Custom Package... and import everything. Updates:
  Window > Package Manager > SideQuest Creator SDK > Update.
- [ ] 5. Run Setup: the Setup panel opens itself; if not,
  Creator SDK > Setup. Press Fix All. Checklist includes
  Universal Render Pipeline (Forward on Quest; Forward suggested
  or Forward+ on Windows — pick Forward on Windows too if you
  want lamp response on roofs), Graphics APIs, Linear color
  space, .NET Standard 2.1 and Active Input Handling Both
  (restart Unity if it changed) — leave every item green/ticked
  before continuing. Keep **Strip Unused Variants** ticked
  (Project Settings > Graphics > URP > Additional Shader
  Stripping Settings) and keep **Probe Blending** and **Box
  Projection** enabled in the URP assets including the Android
  asset. On the Android renderer, Soft Shadows / Screen Space
  Ambient Occlusion / Decal features should be off (Quest app
  has hard shadows only, no SSAO/decals) to cut variants.
- [ ] 6. In the Project window make a folder
  `Assets/AltspaceShaders/RoofTiles/` and drag the shader into
  it. Make `Assets/AltspaceShaders/RoofTiles/Editor/` and drag
  both `.cs` files into that Editor folder. Wait for the import
  spinner to stop. Check Console (Window > General > Console):
  no shader or script errors. If pink/errors, stop and report
  the exact Console line.
- [ ] 7. Make the material: right-click in
  `Assets/AltspaceShaders/RoofTiles/` > Create > Material, name
  it `Roof_Terracotta`. Select it, set Shader (top of Inspector)
  to **Altspace/RoofTiles**. Terracotta pantiles should appear
  immediately — there are no texture slots to fill.
- [ ] 8. Pick a starting look from the **Preset** dropdown at
  the top of the material Inspector — nineteen sets, applied
  instantly; tweak any value afterwards and it stays tweaked.
  Applying a set resets profile/size/appearance values to
  defaults first, then applies the set; rotation, seed,
  projection, cone and POM are left alone. No dropdown = the
  Editor folder is not inside Assets (step 6); the shader still
  works, type values from Preset values.
- [ ] 9. Scene prerequisites before judging the look: Linear
  colour space (step 5), real metre scale (player eye height
  ~1.6 m), one main Directional Light as the sun, and a spawn
  point (GameObject > BS > Player > Spawn Point). Keep roofs
  within ~200 m of the origin and on the Default layer (layers
  25+ belong to the app).
- [ ] 10. Pick the route: **Route A** slope-aligned drag-onto-
  roof (default, start here), **Route B** turret cone + ridge/hip
  caps, **Route C** UV / triplanar / hybrid, the **Bake-down**
  route for distant roofs, then **Route D** light/probe/POM tuning for every route.

## Route A — Drag onto roof slopes (default, numbering restarts)
- [ ] 1. Drag the material onto your roof slopes. **Slope-aligned
  is the default**: courses stay level and run down any pitch,
  tile size is true metres, no UVs or tangents needed.
- [ ] 2. Keep the roof **static** — the pattern is world-anchored,
  so a moving mesh swims through it. Moving pieces go on Route C.
- [ ] 3. If courses don't land where you want at eave/ridge, nudge
  the mesh up/down or fit a whole number of gauges to the slope
  length (gauge = exposed row, 260 mm by default; standing seam
  gauge 2.5 m = long pans).
- [ ] 4. Pick preset/profile on the material. Duplicate the
  material per building and change **Variation seed** on each copy
  so tints/weathering differ. Projection rotation turns the
  pattern (use sparingly — courses should stay level).
- [ ] 5. Hipped/valley roofs: each slope face carries level
  courses; hide the meeting lines with ridge/hip cap logs
  (Route B step 4). A single outward plane works for a facade roof
  nobody goes behind; it is invisible from behind (backface
  culling).
- [ ] 6. Renderer settings: **Cast Shadows On** where the roof
  should shadow walls/ground (Off saves the shadow draw),
  **Receive Shadows On**, **Light Probes Blend Probes** only if
  you bake light probes for per-area ambient (one ambient per
  renderer), **Reflection Probes Blend Probes** so baked probe
  sheen blends (Route D). Colliders: Mesh Collider on large
  static roofs, **not Convex** (Builder checklist warns on convex
  large floors/walls).

## Route B — Turret cone + ridge/hip caps (numbering restarts)
- [ ] 1. Duplicate the roof material for the cone only, name it
  e.g. `Roof_Cone`. Set **Projection = Cone wrap**.
- [ ] 2. Set **Cone centre X/Z** to the cone axis world position,
  **Cone eave radius** to its base radius, **Cone eave height Y**
  to the eave height. Courses wrap around the cone side as level
  rings, joints running up to the point, whole tiles at the eave.
- [ ] 3. Set **Cone seam angle** so the one seam line sits at the
  back of the turret. If tiles bunch or mirror, the cone is still
  on slope projection (step 1) or centre/radius are wrong.
- [ ] 4. Ridge/hip caps are geometry: half-round cap logs along
  ridge and hips hiding the course meeting line. Duplicate the
  material for the logs, **Projection = UV**, unwrap U around the
  log and V along it, both in metres, **UV scale X/Y = 1**. Slope
  projection mirrors at the top of a log — do not use it there.
- [ ] 5. Match preset/seed across slope, cone and cap duplicates
  so the roof reads as one material; change seed per building,
  not per piece.
- [ ] 6. Check the cone from the ground all round: rings level,
  no seam mismatch at the back, cap logs seated over hip lines.

## Route C — UV / triplanar / hybrid (numbering restarts)
- [ ] 1. UV mode for moving/hero pieces: unwrap cleanly with even
  texel density, V running up-slope. Duplicate the material, set
  **Projection = UV**, set **UV scale X/Y** to pattern metres per
  UV unit (a 4 m slope across UV 0–1 wants UV scale 4). Pattern
  sticks when the object moves; seams where islands meet.
- [ ] 2. Triplanar only for sculpted masses with no usable unwrap
  and no clean pitch: **Projection = Triplanar**, Blend
  sharpness 6 to start (raise if smeared — also cheaper). A 45°
  roof ghosts under triplanar blend and pays 2–3 pattern
  evaluations — slope mode is the right default for roofs.
- [ ] 3. Hybrid whole world: near/hero roofs procedural
  (Routes A/B), distant roofs baked (Bake-down route below), same preset values
  so they match.
- [ ] 4. One honest limit: the procedural shader does **not
  sample Unity lightmaps/APV**. Baked lighting reaches it only as
  SH ambient per renderer plus the reflection probe. If a roof
  needs baked shadow detail on itself, bake that roof
  (Bake-down route below; URP Lit receives lightmaps) or light it realtime.
- [ ] 5. Profile in headset before shipping: stand where the most
  roofing fills both eyes, looking along a slope at a grazing
  angle (POM active), heaviest weathering on. First knobs in
  Cost / limits, in order.

## Bake-down — distant roofs to URP Lit (numbering restarts)
The bake run itself is unverified in Unity.
- [ ] 1. Work on a copy of the roof material. Set its preset,
  profile, seed and weathering first — those values are frozen
  into the bake and cannot be changed afterwards without
  rebaking.
- [ ] 2. Open **Altspace > Bake Roof Tiles**. Drag the material
  into the window's **Roof material** field — selecting it in
  the Project window does not fill the field, and the **Bake
  tileable PBR set** button stays disabled until the assigned
  material uses shader **Altspace/RoofTiles**.
- [ ] 3. Pick **Texture size** (512 / 1024 / 2048, square; 1024
  default) and **Tiles across** (2–12, 4 default). Courses up
  are worked out for you: `round(tiles across × tile width /
  gauge)`, minimum 2, so the bake covers whole tiles across
  and whole courses up.
- [ ] 4. Click **Bake tileable PBR set**. Four PNGs are written
  to `Assets/RoofBakes/` named `<Material>_Albedo.png`,
  `_Normal.png`, `_Height.png` and `_Mask.png` (spaces in the
  material name become underscores; same names are
  overwritten). The window then reports tiles × courses and
  the metres one texture repeat covers across and up-slope,
  with the URP Lit tiling for a UV 0–1 roof plane.
- [ ] 5. Check the source material afterwards: on completion
  the window restores its projection, rotation, POM steps and
  UV scales and returns hidden `_BakeMode` to 0. During the
  bake it forces UV projection, rotation 0 and POM steps 0,
  so pattern rotation and POM depth are not baked. If a bake
  is interrupted and the roof shows flat channels, `_BakeMode`
  is hidden in the Inspector — re-run the bake to completion
  to restore it.
- [ ] 6. Import the PNGs: Normal as **Normal map**, wrap
  **Repeat** on all four, albedo sRGB, mask/height with sRGB
  off (linear data). Android: Max Size ≤2048, compressed.
- [ ] 7. Make the baked material: Create > Material, Shader
  **Universal Render Pipeline/Lit**, Base Map = albedo bake,
  Normal Map = normal bake, tiling = `(roof width / bake
  width metres, slope length / bake height metres)` from the
  window report. Mask (R=roughness, G=metallic, B=occlusion):
  repack for URP Lit Metallic/Occlusion maps or set
  Metallic/Smoothness scalars by eye (see Projection / bake).
  The Height PNG is spare unless used as the Lit Height Map.
- [ ] 8. Check the repeat seam at eye height: whole
  tiles/courses make the layout repeat, but per-tile tint,
  surface noise and weathering patches are not periodic, so a
  seam can show where the texture repeats. If it does, lower
  Per-tile variation / weathering on the source copy and
  rebake, or keep that roof procedural. Baking loses live
  profile/preset/seed/weathering changes, POM overlap depth,
  and slope/triplanar/cone anchoring — the baked roof is flat
  UV tiling (normal relief only) and gains baked-lightmap/AO
  reception. Memory: roughly 1–1.9 MB per 1K ASTC set with
  mips, 4–7.5 MB at 2K (estimates).

## Route D — Light, probe and POM tuning (every route, numbering restarts)
- [ ] 1. One **Directional Light** as the sun, shadows on. This
  material receives its shadow (hard, one cascade, 1024 map on
  Quest) and casts. No shadow on roof = Receive Shadows off,
  light shadows off, or Windows screen-space shadows fallback.
- [ ] 2. Add a **Reflection Probe** over the roofs, Type
  **Baked**, bake it (Window > Rendering > Lighting). Realtime
  probes do not update on Quest and Builder flags them. Glazed,
  wet and metal-seam sheen reads this probe; flat grey sheen =
  no probe or probe not baked.
- [ ] 3. Set scene ambient/environment to sit with your sky.
  Point/spot lamps light the roof in Forward — Quest allows at
  most 4 extra lights per object and only the main directional
  casts shadows, so lamps add light but no lamp shadows.
- [ ] 4. Overlap depth first with relief: **Butt shadow** +
  **Butt lift** + **Relief strength** cost almost nothing. Then
  POM: start at defaults **POM steps 8, depth 0.03, fade 25 m**;
  look along a slope at a grazing angle — butt edges should
  occlude the course below. Steps 12 only if frame time allows;
  16–24 is PC/hero territory. Tight frame time: steps down, then
  0 (off — the march is skipped entirely; overlap occlusion
  goes, relief stays), raise Relief a little. There is no
  separate Performance toggle or `_PerfCheapPatches` in this
  Altspace version; these saved uniform values are the gates.
- [ ] 5. Weathering dials: Moss/Lichen/Soot/Efflorescence/
  Streaks/Wet/Dry are separate; amount 0 gates each layer's noise
  off entirely (uniform gate on the saved material value, not a
  keyword; Efflorescence and Wet default 0 = off, the others
  default on at small amounts). Soot has no noise of its own —
  it uses the shared weathering patch field. Weathering patch scale sizes the patches.
  Standing-seam metal: Metallic does the work — check zinc/copper
  against the probe, not just the sun.
- [ ] 6. Walk it at eye height in Play mode, close up and from
  across the space: course size against a doorway, overlap depth
  at grazing angles, no shimmer at distance (anti-alias fade is
  built in; shimmer usually means roofing far from origin or
  extreme Relief).
- [ ] 7. Duplicate materials per building/preset rather than
  editing one shared material for every roof; change Seed per
  duplicate. Each material is a separate draw per renderer —
  share where the look is identical (SRP Batcher keeps binds
  cheap, it does not merge draws).

## Preset values (type into the material if no Editor dropdown)
Defaults (Terracotta Pantile): Profile Pantile, TileWidth 0.25,
Gauge 0.26, Stagger 0, SideGap 0.004, ButtLift 0.02,
ProfileAmp 0.045, Rotation 0, Seed 7, Base #9A4A2E, Variation
#B4623C, PerTile 0.55, Mottling 0.45, Gap #2E2119, ButtShadow
0.65, Roughness 0.85, Metallic 0, Glaze 0, Relief 1, Grain 0.5,
Chips 0.15, Wobble 0.15, Moss 0.08, Lichen 0.05, Soot 0.08,
Efflorescence 0, Streaks 0.2, Wet 0, Dry 0.1, PatchScale 1,
Projection Slope-aligned, BlendSharpness 6, UVScale 2, UVScaleY
2, AntiRepeat 0.6, Cone 0/0/1/0/-110, POM Depth 0.03 Steps 8
Fade 25. Values not listed per preset = defaults. Applying a
preset in the Inspector resets profile/size/appearance values to
defaults first, then applies its list; rotation, seed,
projection, cone and POM are untouched.

- **Terracotta Pantile** — defaults.
- **Welsh Slate** — Profile Slate, Gauge 0.205, Stagger 0.5,
  ButtLift 0.006, ProfileAmp 0.002, Base #3D4653, Variation
  #55606E, PerTile 0.5, Mottling 0.35, Gap #171B20, Roughness
  0.62, Glaze 0.12, Grain 0.65, Chips 0.1, Wobble 0.08, Moss
  0.05, Lichen 0.08, Soot 0.05, Streaks 0.25, Dry 0.05.
- **Spanish Slate** — Profile Slate, Gauge 0.205, Stagger 0.5,
  ButtLift 0.005, ProfileAmp 0.002, Base #2F353C, Variation
  #454D55, PerTile 0.4, Mottling 0.3, Gap #121519, Roughness
  0.55, Glaze 0.18, Grain 0.55, Chips 0.06, Wobble 0.04, Moss
  0.02, Lichen 0.03, Streaks 0.2.
- **Fibre-Cement Slate** — Profile Slate, TileWidth 0.3, Gauge
  0.25, Stagger 0.5, SideGap 0.003, ButtLift 0.004, ProfileAmp
  0.001, Base #4A4D4F, Variation #5B5E5C, PerTile 0.25, Mottling
  0.2, Gap #1C1D1D, Roughness 0.8, Grain 0.35, Chips 0.03,
  Wobble 0.02, Moss 0.04, Lichen 0.04, Streaks 0.3,
  Efflorescence 0.05.
- **Clay Plain Red** — Profile Clay Plain, TileWidth 0.165, Gauge
  0.1, Stagger 0.5, SideGap 0.003, ButtLift 0.012, ProfileAmp
  0.004, Base #8F4230, Variation #A85A3E, PerTile 0.6, Mottling
  0.5, Gap #2C1C14, Roughness 0.88, Grain 0.55, Chips 0.18,
  Wobble 0.2, Moss 0.06, Lichen 0.05, Streaks 0.2.
- **Staffordshire Blue Plain** — Profile Clay Plain, TileWidth
  0.165, Gauge 0.1, Stagger 0.5, SideGap 0.003, ButtLift 0.011,
  ProfileAmp 0.003, Base #333A46, Variation #454F5E, PerTile
  0.35, Mottling 0.25, Gap #14181E, Roughness 0.52, Glaze 0.3,
  Grain 0.3, Chips 0.05, Wobble 0.05, Moss 0.02, Streaks 0.25.
- **Norfolk Pantile** — TileWidth 0.2, Gauge 0.27, ProfileAmp
  0.04, Base #4C3A34, Variation #63483C, Mottling 0.5, Gap
  #1E1512, Roughness 0.82, Wobble 0.18, Moss 0.12, Lichen 0.08,
  Streaks 0.3.
- **Double Roman Brown** — Profile Double Roman, TileWidth 0.3,
  Gauge 0.345, SideGap 0.005, ButtLift 0.025, ProfileAmp 0.04,
  Base #6E4530, Variation #84563C, PerTile 0.45, Mottling 0.45,
  Gap #241610, Roughness 0.86, Wobble 0.06, Moss 0.06, Lichen
  0.04, Streaks 0.25, Efflorescence 0.06.
- **Concrete Flat Grey** — Profile Concrete Flat, TileWidth 0.3,
  Gauge 0.345, Stagger 0.5, SideGap 0.005, ProfileAmp 0.004,
  Base #6D6E6C, Variation #7F807C, PerTile 0.35, Mottling 0.4,
  Gap #242524, Roughness 0.92, Grain 0.65, Chips 0.1, Wobble
  0.03, Moss 0.05, Streaks 0.35, Efflorescence 0.15.
- **Concrete Flat Red** — Profile Concrete Flat, TileWidth 0.3,
  Gauge 0.345, Stagger 0.5, SideGap 0.005, ProfileAmp 0.004,
  Base #7C4030, Variation #8F5240, PerTile 0.4, Mottling 0.45,
  Gap #281812, Roughness 0.9, Grain 0.6, Chips 0.12, Wobble
  0.03, Streaks 0.3, Efflorescence 0.12.
- **Spanish Barrel** — Profile Spanish Barrel, TileWidth 0.2,
  Gauge 0.35, SideGap 0.003, ButtLift 0.03, ProfileAmp 0.07,
  Base #A85A38, Variation #C07348, PerTile 0.6, Mottling 0.5,
  Gap #331D10, Roughness 0.84, Wobble 0.2, Moss 0.03, Dry 0.25,
  Streaks 0.12.
- **Glazed Green Pantile** — Base #1F5A4A, Variation #2A7260,
  PerTile 0.3, Mottling 0.18, Gap #0E241E, Roughness 0.2, Glaze
  1, Grain 0.12, Chips 0.04, Wobble 0.04, Moss 0.01, Streaks
  0.1, Wet 0.15.
- **Asphalt Shingle Charcoal** — Profile Asphalt Shingle,
  TileWidth 0.3, Gauge 0.14, Stagger 0.5, SideGap 0.01, ButtLift
  0.008, ProfileAmp 0.001, Base #333336, Variation #48484C,
  Mottling 0.55, Gap #101012, Roughness 0.95, Grain 0.9, Chips
  0.08, Wobble 0.03, Moss 0.03, Lichen 0.03, Streaks 0.2.
- **Cedar Shake** — Profile Cedar Shake, TileWidth 0.2, Gauge
  0.19, Stagger 0.5, SideGap 0.006, ProfileAmp 0.006, Base
  #7A5C40, Variation #947452, PerTile 0.7, Mottling 0.55, Gap
  #241A10, Roughness 0.94, Grain 0.85, Chips 0.25, Wobble 0.35,
  Moss 0.1, Lichen 0.06, Streaks 0.3, Dry 0.2.
- **Zinc Standing Seam** — Profile Standing Seam Metal, TileWidth
  0.4, Gauge 2.5, SideGap 0, ButtLift 0, ProfileAmp 0.028, Base
  #7D868C, Variation #939DA2, PerTile 0.2, Mottling 0.25, Gap
  #2C3236, Roughness 0.42, Metallic 0.85, Glaze 0.2, Grain 0.2,
  Chips 0.02, Wobble 0.01, Moss 0, Lichen 0, Soot 0.04, Streaks
  0.35, ButtShadow 0.2.
- **Copper Verdigris Seam** — Profile Standing Seam Metal,
  TileWidth 0.4, Gauge 2.5, SideGap 0, ButtLift 0, ProfileAmp
  0.028, Base #4E8A7C, Variation #6AA894, PerTile 0.45, Mottling
  0.6, Gap #1C332C, Roughness 0.55, Metallic 0.55, Glaze 0.1,
  Grain 0.35, Chips 0.05, Wobble 0.01, Moss 0.02, Streaks 0.4,
  ButtShadow 0.2.
- **Thatched** — Profile Thatch, TileWidth 0.06, Gauge 0.3,
  Stagger 0.5, SideGap 0, ButtLift 0.045, ProfileAmp 0.012, Base
  #8A6F42, Variation #A88954, PerTile 0.5, Mottling 0.6, Gap #33270F,
  Roughness 1, Grain 1, Chips 0.1, Wobble 0.4, Moss 0.15, Lichen
  0.03, Soot 0.06, Streaks 0.25, Dry 0.15, ButtShadow 0.45.
- **Mossy Old Slate** — Profile Slate, Gauge 0.205, Stagger 0.5,
  SideGap 0.005, ButtLift 0.007, ProfileAmp 0.003, Base #3A4248,
  Variation #4E5852, PerTile 0.65, Mottling 0.6, Gap #14181A,
  Roughness 0.85, Grain 0.75, Chips 0.3, Wobble 0.25, Moss 0.85,
  Lichen 0.55, Soot 0.15, Streaks 0.5, Wet 0.35, PatchScale 0.7.
- **Weathered Wet Clay** — SideGap 0.005, ButtLift 0.021, Base
  #7E3F2A, Variation #96543A, PerTile 0.7, Mottling 0.65, Gap
  #221410, Roughness 0.7, Grain 0.7, Chips 0.35, Wobble 0.3,
  Moss 0.55, Lichen 0.3, Soot 0.2, Streaks 0.6, Wet 0.7, Dry 0,
  PatchScale 0.8.

## Route — upload check (numbering restarts)
- [ ] 1. Creator SDK > Builder. Sign in if uploading (Sign in
  opens altvr.app/link). Drop your scene in, pick/create the
  world (Private by default), press **Re-check**. Clear
  **Materials** (empty slots, Built-in/pink shaders), **VR
  shaders** (eye pass-through), **Reflection probes** (realtime
  flagged; Probe Blending/Box Projection), **Scene size** and
  **Android textures** items before building.
- [ ] 2. Read the scene stats against the budgets below (~1M
  triangles / 1024 MB textures warnings). Procedural roofs are
  one forward draw per renderer (+ shadow draw if Cast Shadows
  On) and zero texture memory; baked roofs add their texture set.
  Fragment coverage, not draw count, is the procedural cost.
- [ ] 3. **Analyze bundle** (Android) for download size. Keep
  `asset.world` under **300 MB** until the 1 GiB vs 300 MB docs
  conflict resolves (see budgets).
- [ ] 4. **Build & upload** signed in (Build alone does not
  upload unless Upload after building is ticked; Upload all can
  send a stale existing `asset.world` — build first). Wait out
  the ~5-minute scene cache before judging a re-upload.
- [ ] 5. Join the world on standalone Quest. First look: roofing
  in **both eyes** (one eye only = stereo macro problem, report
  it), not pink, courses level on every pitch, cone rings level,
  overlap depth at grazing angles, sun shadow landing on slopes,
  glazed/metal sheen present (probe baked).
- [ ] 6. Frame check at the worst view: most roofing filling both
  eyes, grazing angle along a slope, heaviest weathering on. If
  it judders, first knobs in Cost / limits, in order, then
  re-upload.
- [ ] 7. Check the Windows/desktop build too if you publish for
  it: same materials; Forward there keeps lamp response (Forward+
  additional lights are not looped); screen-space shadows (if
  your Windows renderer enables them) fall back to unshadowed
  roof — stated, not a bug to chase in the material.

## Standalone Quest budgets (official docs, checked 16 Dec 2026)
- Scene warnings (not hard caps): **~1,000,000 triangles** and
  **~1,024 MB texture memory** for the whole space. Procedural
  roofs add **0 MB** for all 19 sets; baked sets are what add up
  (~4–7.5 MB per 2K ASTC set with mips, estimate). No checklist
  measures fragment coverage — that is the procedural cost.
- Android textures **≤2048 px, compressed** (uncompressed
  ≥1024 px warned). Bite only on your baked sets: bake at 1024
  unless a hero roof needs 2048.
- **Strip Unused Variants** ticked; **Probe Blending** and
  **Box Projection** on in URP assets including Android.
- Quest rendering: Forward, **at most 4 extra lights per
  object** beyond the main directional (looped in Forward),
  **only the main directional casts shadows**, hard shadows, one
  cascade, 1024 px shadow map. Realtime reflection probes do not
  update on Quest.
- File sizes: `asset.world` **300 MB plan** (Publishing docs say
  1 GiB, Troubleshooting says 300 MB — unresolved conflict, plan
  to the lower figure), `index.html`/script **10 MB** each, other
  web files **50 MB** each.
- **No official draw-call limit found** in the docs searched.
  Each material is a separate draw; SRP Batcher (CBUFFER layout)
  makes those binds cheap but does not merge them.

## Cost / limits (stated plainly)
Opaque, one forward draw per renderer (+ shadow draw if Cast
Shadows On), **zero texture taps**, roof screen coverage ×
fragment maths in both eyes. Slope/UV/cone = one pattern
evaluation: **~87 hash/pixel at defaults where moss lands**
(wobble 8, layout hash reused as per-tile h1, per-tile h2/h3 2,
mottling fbm 12, grain 4, chips 4, two weathering patch fbm 24,
moss 4 only where the moss mask is >0, lichen fbm 12, streaks 4,
dry fbm 12; vnoise = 4 hash, fbm = 12 hash); ~83 where the moss
mask is 0. Triplanar pays per blended axis
(axes under 0.4% skipped): two axes **~174**, three **~261** —
and ghosts on 45° roofs, so it is the wrong route there anyway.
POM march once on the pattern plane, gated (steps 0 / faded
depth / head-on offset under 0.5 mm skips it); default 8 steps
worst case **~9 layout evaluations ≈ 9 hash** before the colour
(the pre-step height is reused, not re-evaluated)
stack, at grazing angles within fade distance. Layers at 0 gate
their noise off (e.g. Moss+Lichen+Dry+Chips 0 saves ~32 hash).
Plus one reflection-probe sample (skipped where roughness is
exactly 1, where its weight was 0), one shadow-map sample, per
additional light a diffuse+specular evaluation (Quest max 4).
Invocation counts, not measured frame times. First knobs if
Quest frame time suffers, in order: **POM steps down then 0**
(raise Relief), weathering amounts to **0** on background roofs,
slope/UV instead of triplanar, **bake distant roofs** (Bake-down route),
smaller roof coverage. Limits: static-only slope/triplanar/cone
(moving = UV), no lightmap/APV sample, one SH ambient per
renderer, Cull Back undersides, relief/POM shading-only
(silhouettes do not move), no displacement/tessellation, ~200 m
from origin, `_BakeMode` must stay 0 in worlds.

**Optimisation pass (17 Dec 2026):** findings first — the main
cost is screen coverage in both eyes × one `shadeProj` evaluation
per pixel (slope/UV/cone) or per blended axis (triplanar), plus
the gated POM march (layout evaluations with a profile curve
each), the weathering noise stack, derivative-bump normal, and
per-light diffuse+specular (Quest max 4 extra) with one probe and
one shadow sample; ShadowCaster redraws casters and DepthOnly
runs only if the URP asset uses a depth prepass. The pass applied
output-identical early-outs and reuse only: only the selected
projection is computed (the cone `atan2` no longer runs on
slope/UV/triplanar roofs, and slope/UV/cone maths no longer all
run every pixel), rotation trig is skipped at exactly 0°, the
layout hash is reused instead of hashed twice, POM reuses its
previous height, moss detail noise runs only where the moss mask
is >0, back-facing lights return before the specular maths, the
probe sample is skipped at roughness exactly 1, and exact-zero
per-tile variation / relief skip their work. No property, range,
default, preset, route or precision changed; no half precision
added; no `_PerfCheapPatches` or other Performance toggle exists
in this Altspace version — the gates are the existing uniform
material values. The Editor GUI is unchanged and the bake-window
logic is unchanged (one header comment corrected to name the
Altspace menu). **No frame-time gain is claimed** — invocation
counts only, Quest frame time unmeasured. If an earlier build
is in use as a baseline, compare against it in the same scene
before judging the change.

## Separate pieces (not in this shader)
- Rain/wetness animation, snow settling, day/night tint changes
  are separate Altspace JS / Visual Scripting work, not included
  and unverified here. No runtime scripts; C# does not run in
  published worlds (Editor preset/bake scripts excepted).
- Baked lightmaps, APV, decals and SSAO do not land on the
  procedural material (no lightmap sample, no DepthNormals pass).
  Bake a roof to textures (Bake-down route) if you need them.
- Mirrors, scene cameras and browsers redraw the world; roof
  cost multiplies there. Few, small, disable when nobody near.

## Deviations from VRChat version (stated plainly)
- **No drastic change:** no roofing feature removed or replaced;
  preview
  look and shared controls carry over, with the VRChat
  `_PerfCheapPatches` property absent here (45 properties, not
  46). One lighting-scope change
  below (lightmaps) is stated, not hidden.
- Pipeline: Built-in surface shader (`#pragma surface surf
  Standard vertex:vert`, target 3.0) → hand-written URP HLSL
  (target 3.5, Core.hlsl + Lighting.hlsl), CBUFFER UnityPerMaterial
  (all 45 properties in Properties order, `_Preset`/`_BakeMode`
  included though only Editor scripts read them), half4 output,
  maths/constants unchanged (profileShape, roofLayout, shadeProj,
  POM march, perturbNormal copied; `[loop]` added to POM march;
  17 Dec 2026 optimisation pass added output-identical
  early-outs/reuse only — see Cost / limits).
  The original vertex tangent-frame setup is gone — perturbed
  world normal used directly (same vector, no tangents needed).
  Tags gain Queue Geometry + RenderPipeline=UniversalPipeline;
  RenderType Opaque / LOD 300 kept; Cull Back / ZWrite On
  explicit; UniversalForward pass; FallBack "Diffuse" → FallBack
  Off with explicit ShadowCaster + DepthOnly; no DepthNormals;
  scene fog via MixFog. Bake modes output unlit channels directly
  instead of via surface Emission (same channel maths).
  CustomEditor renamed `RoofShaderGUI` → `RoofAltspaceShaderGUI`,
  bake window `RoofBakeWindow` → `RoofAltspaceBakeWindow`, menu
  `Quest > Bake Roof Tiles` → `Altspace > Bake Roof Tiles`, so
  both versions coexist; logic/values identical. Baked-set
  guidance updated Standard → URP Lit with mask repack (above).
- Lighting equivalents: Standard PBS (metallic/smoothness =
  1 − roughness/occlusion) → explicit diffuse+specular (F0 0.04
  dielectric, albedo-tinted and diffuse-scaled when metallic) for
  main directional with shadow (GetMainLight(shadowCoord),
  _MAIN_LIGHT_SHADOWS/_CASCADE, no _SCREEN variant) + additional
  Forward lights (no lamp shadows; Windows Forward+ not looped)
  + SampleSH ambient + GlossyEnvironmentReflection probe
  (occlusion on indirect). Shadow receiving/casting preserved.
  **Lightmap/APV sampling is not carried over** — SH ambient per
  renderer only. Probe/ambient magnitude may differ slightly —
  retune scene ambient/probe, not a drastic change.
- Unity 6/URP performance kept in and documented above (SRP
  Batcher CBUFFER, half4, [loop], probe atlas variants, explicit
  shadow/depth passes, instancing).
- Instructions: Altspace Setup/Builder/budgets replace VRChat
  guidance; no Udon; events rerouted to JS/Visual Scripting as
  unverified separate pieces. Route/preset values unchanged.
- Everything else — maths/constants (apart from the
  output-identical optimisation early-outs above), all 45
  shared properties, 19 presets, ten profiles, four
  projections, gating thresholds, POM gates, bake channels —
  unchanged.

## Verification status (honest)
Parity and instruction labels checked 16 Dec 2026 against the
VRChat shader, preview, README and Editor scripts (45
shared properties checked, preset values audited, control counts
audited). **NOT verified:** Unity 6000.3.21f1 shader compile,
Editor GUI/bake-window compile and bake run, Altspace Builder
upload validation, in-Altspace look (incl. probe sheen, shadow
landing, lamp response), Quest frame time. Unity, Altspace and Quest testing remain to be done.

## First test checklist / likely errors
- [ ] 1. Console clean on import; material preview shows
  terracotta pantiles, not pink/flat colour. Pink = Built-in
  file, wrong pipeline, or shader error — report the first
  Console line.
- [ ] 2. Preset dropdown present and switching sets changes
  profile/size/look; rotation/seed/projection/POM untouched by
  preset switches. No dropdown = Editor folder not inside Assets.
  **Altspace > Bake Roof Tiles** menu present.
- [ ] 3. Roofing in both eyes on Quest; pattern does not swim
  when you move your head. One eye only = stereo problem.
- [ ] 4. Course size from the ground: 250 mm cover width, 260 mm
  gauge (pantile default) against a doorway. Too big/small
  everywhere = mesh not metre scale; courses misaligned at ridge
  = fit whole gauges or nudge mesh (Route A step 3).
- [ ] 5. All ten profiles read correctly (slate flat, pantile
  S-curve, barrel half-round, seam pans, thatch crown); stagger
  offsets alternate courses where set.
- [ ] 6. Overlap depth: butt shadow under each course, channels
  darker than rolls; at a grazing angle butts occlude the course
  below (POM). Flat = ButtShadow/Relief/POM depth up; swimming
  at grazing = POM depth down first, then steps.
- [ ] 7. Cone test: rings level all round, joints to the point,
  seam at the back, no bunching/mirroring. Bunching = cone still
  on slope projection or centre/radius wrong (Route B).
- [ ] 8. Cap logs seated over ridge/hips, pattern running along
  the log, no mirror line on top. Mirror = cap still on slope
  projection (Route B step 4).
- [ ] 9. Sun shadow lands on slopes and roof casts onto
  walls/ground. No shadow = Receive/Cast Shadows off, light
  shadows off, or Windows screen-space shadows fallback.
- [ ] 10. Lamp test: point/spot lights the roof in Forward
  (Quest max 4 extra/object, no lamp shadows). Dark under lamps
  on Windows = Forward+ (switch to Forward).
- [ ] 11. Glazed/wet/zinc sheen toward sun/probe; copper reads
  metallic, not grey plastic. Flat = no baked reflection probe
  or probe Type not Baked. Rebake (Route D step 2).
- [ ] 12. Weathering: moss in gaps/channels, streaks run
  down-slope (rust on metal), lichen patches, wet darkens and
  sheens. Layers at 0 fully off. Seed change per building
  visibly re-rolls tints.
- [ ] 13. Bake test: Altspace > Bake Roof Tiles, assign a
  material copy in the Roof material field, 1024, tiles across
  4, Bake tileable PBR set — four PNGs in Assets/RoofBakes,
  tiling report sane, source material restored (roof not flat
  channels). Baked URP Lit roof repeats with no obvious seam,
  normal correct way up (not inverted relief).
- [ ] 14. Worst-view frame check in headset (upload check step
  6): grazing slope, heaviest weathering, both eyes. Judder =
  POM steps down/0, layers off on background, bake distant roofs
  — in that order. Builder checklist clean: Materials, VR
  shaders, Reflection probes, Scene size, Android textures.
- [ ] 15. Windows build checked if published: not pink, sheen,
  lamp response in Forward and shadows as expected there
  (screen-space shadow fallback noted in upload check step 7).

## References
- AltspaceVR Creator SDK 4.0.46 / Unity 6000.3.21f1 / URP
  17.4.0, official docs checked 16 Dec 2026: altvr.app Creator
  docs + SideQuestVR/CreatorSDK GitHub Docs
  (installation/builder/publishing/rendering/performance).
  Additional-light loop pattern: Unity URP manual, "Render
  additional lights in a shader in URP" (Forward path; Forward+
  LIGHT_LOOP deliberately not used — Quest is Forward).
- Technique: closed-form profile curves, slope-aligned /
  triplanar / UV / cone-wrap projection, derivative-bump relief,
  gated POM overlap march, uniform-gated weathering, procedural
  preset PBR sets at zero texture memory, tileable Editor bake.
  No third-party code copied.
