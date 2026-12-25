# Brick — AltspaceVR (URP port)

AltspaceVR port #21 of Quest/Brick (Quest Shader #21). One
drag-and-drop procedural brickwork smart material: seventeen
brick PBR sets (Red, Staffordshire Blue, London Stock,
Engineering, Reclaimed, White Painted, Black, Handmade, Tumbled,
Glazed, Weathered / Mossy, Soot, Accrington Nori, Ruabon Red,
Cheshire Handmade, Red Rubber, Gault Buff), five bonds
(Stretcher, Flemish, English, Stack, Herringbone), per-brick
variation, mortar recess with normal relief plus gated parallax
occlusion mapping (POM), paint, and weathering (moss, soot,
efflorescence, rain streaks, damp, dry patches). Projected
triplanar from world space by default, so walls, columns, steps
and sculpted masses need no usable UVs and no tangents — only
normals. **Fully procedural: no textures at all, zero texture
memory.** Same 38 properties, ranges, defaults and 17 presets as
the VRChat version, rewritten for URP includes and HLSL syntax.
**No GrabPass, no Scene Color, no Scene Depth / depth texture
read, no opaque texture, no tessellation, no runtime scripts** —
one opaque forward pass plus ShadowCaster and DepthOnly.
1 Unity unit = 1 m; default brick is UK standard
215 × 65 mm with a 10 mm joint (course height 75 mm).

**Read this first:** three things decide whether this works.
1. **Static architecture, triplanar by default.** The pattern is
   world-anchored in true metres, so it goes straight onto big
   static masses with no UVs — and would swim across a moving
   object. Moving objects and clean-unwrap hero pieces need UV
   mode (Route B). A whole world usually wants the hybrid
   (Route C). Judge brick size standing at eye height, not from
   above. Keep brickwork within ~200 m of the world origin
   (world-space hashing loses precision far out).
2. **Keep the Editor folder.** `Editor/BrickAltspaceShaderGUI.cs`
   adds the **Preset PBR Set** popup (Custom + seventeen sets) to
   the material Inspector — that popup is its only control; there
   is no bake menu, bake button or texture output in these
   downloads. It is editor-only: C# does not run in published
   Altspace worlds, but the values it writes live in the material
   and upload with it. Without it the shader still works, but the
   **Preset** enum shown in the Inspector is inert (only the
   Editor script reads it) — type preset values from Preset
   values below. It must sit in a folder named `Editor` inside
   `Assets`.
3. **Lighting is main directional + additional lights + ambient
   + reflection probe.** It **receives the main directional
   light's shadow** and casts shadows. Point/spot lamps light it
   in Forward (Quest: at most 4 extra lights per object, only
   the main directional casts shadows). Glazed/wet sheen comes
   from a baked Reflection Probe over the brick; without one it
   falls back to the scene default reflection and looks flat.
   Ambient is scene SH (or one baked-probe ambient per
   renderer) — there is **no lightmap sampling** in this shader
   (a stated deviation from the Built-in surface original), so
   baked light/shadow detail does not land on the brick itself.
   Plan scene lighting around that (Route D).

**Not verified:** not compiled in Unity 6000.3.21f1, not Altspace
Builder upload-validated, in-Altspace look and Quest frame time
not measured (see Verification status).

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
  in Windows Forward+ lamps will not light the brick (main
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
(including the VRChat `Quest/Brick` file) render **pink** in URP
and are flagged by the Builder Materials check — do not drop the
VRChat file into an Altspace project. C# scripts do not run in
published worlds; the Editor preset script is the exception that
proves it — it only writes material values in the editor.
Keep **Strip Unused Variants** ticked and **Probe Blending** /
**Box Projection** on in URP assets including Android, or baked
probes will not blend/box-project even though the app has both
on. Your project's URP assets decide which shader variants the
world carries.

## Files
- `BrickAltspaceURP.shader` — Shader `Altspace/Brick`. No texture
  slots.
- `Editor/BrickAltspaceShaderGUI.cs` — Preset PBR Set popup only;
  no bake menu, button or texture output. Keep in an `Editor`
  folder inside Assets. Renamed from the VRChat
  `BrickShaderGUI` so both can sit in one project; preset
  names/values/logic identical.
- `README.md` — this file.
- No textures, no mesh, no generator, no zip required.

## Properties (identical names/labels/ranges/defaults to VRChat version)
38 properties, Properties block line-identical to the VRChat
original (script-checked 16 Dec 2026), including the
`[Enum(...)]` preset/bond attributes and `[Toggle]` triplanar.

| Property | Label | Range | Default |
|---|---|---|---|
| _Preset | Preset (applies set, then tweak freely) | Custom + 17 sets | 1 (Red) |
| _Bond | Bond | Stretcher/Flemish/English/Stack/Herringbone | 0 Stretcher |
| _BrickLength | Brick Length (m) | 0.1–0.4 | 0.215 |
| _BrickHeight | Brick Height (m) | 0.03–0.15 | 0.065 |
| _MortarWidth | Mortar Width (m) | 0–0.03 | 0.01 |
| _Rotation | Projection Rotation (deg) | -90–90 | 0 |
| _Seed | Variation Seed | 0–100 | 7 |
| _BaseColor | Base Colour | colour | (0.49, 0.21, 0.13) #7E3520 |
| _VarColor | Variation Colour | colour | (0.55, 0.25, 0.14) #9C4C30 |
| _PerBrickVariation | Per-Brick Variation | 0–1 | 0.55 |
| _Mottling | Within-Brick Mottling | 0–1 | 0.45 |
| _MortarColor | Mortar Colour | colour | (0.62, 0.58, 0.50) #9E9480 |
| _MortarRecess | Mortar Recess | 0–1 | 0.65 |
| _MortarRoughness | Mortar Roughness | 0–1 | 0.95 |
| _Roughness | Brick Roughness | 0–1 | 0.82 |
| _Glaze | Glaze / Sheen | 0–1 | 0 |
| _Relief | Relief Strength (normal) | 0–2 | 1 |
| _EdgeRound | Edge Rounding | 0–1 | 0.35 |
| _Grain | Surface Grain | 0–1 | 0.5 |
| _Pitting | Pitting / Blowholes | 0–1 | 0.15 |
| _Wobble | Handmade Wobble | 0–1 | 0.1 |
| _PaintColor | Paint Colour | colour | (0.85, 0.84, 0.80) #E8E4DA |
| _PaintAmount | Paint Amount | 0–1 | 0 |
| _PaintWear | Paint Wear | 0–1 | 0.5 |
| _Moss | Moss | 0–1 | 0 |
| _Soot | Soot / Grime | 0–1 | 0.08 |
| _Efflorescence | Efflorescence (salt) | 0–1 | 0.05 |
| _Streaks | Rain Streaks | 0–1 | 0.15 |
| _Damp | Water Damage / Damp | 0–1 | 0 |
| _Dry | Dry Patches | 0–1 | 0 |
| _PatchScale | Weathering Patch Scale | 0.2–3 | 1 |
| _Triplanar | Triplanar (off = UV) | toggle | 1 on |
| _BlendSharpness | Triplanar Blend Sharpness | 1–16 | 6 |
| _UVScale | UV Scale (UV mode, pattern metres per UV unit) | 0.1–20 | 1 |
| _AntiRepeat | Anti-Repeat Macro Variation | 0–1 | 0.6 |
| _POMDepth | POM Depth (m) | 0–0.04 | 0.012 |
| _POMSteps | POM Steps (0 = off, Quest-safe gate) | 0–24 | 8 |
| _POMFadeDistance | POM Fade Distance (m) | 2–60 | 25 |

## How it works
Bond layout is closed-form maths in the projection plane:
stretcher/stack rows, Flemish stretcher+header, English
alternating courses, herringbone 2:1 units at 45° (length =
2×(height+mortar)−mortar; scale herringbone with Brick Height —
Brick Length is ignored there by design). Header face width =
(length − mortar)/2, as real brickwork. Each brick hashes its
identity for per-brick tint/value/hue jitter; mottling, grain
and pitting break up the face; handmade wobble warps the joints;
edge rounding softens the arris. Mortar gets sandy speckle, a
recessed heightfield, derivative-bump normal relief, and gated
POM that marches the joint heightfield on the dominant plane so
bricks occlude joints at grazing angles. Paint covers brick and
mortar and wears at edges/patches. Moss prefers joints and
up-facing surfaces; efflorescence salts the mortar; soot and
rain streaks are world-anchored; damp darkens/saturates/wets low
patches (roughness drops, so they sheen); dry patches pale and
dust back up. Anti-repeat macro variation plus Variation Seed
mean two buildings with the same preset never read as copies.
Every optional layer is uniform-gated, not keyword-gated: at
amount 0 (in code at or below 0.001 for most layers; Glaze and
Per-Brick Variation use an exact > 0 test) its noise is skipped,
and the value is an ordinary saved material property — changing
it adds no shader variant and needs no recompile. Glaze, Paint
Amount, Moss, Damp and Dry ship at 0 (opt-in); Wobble, Mottling,
Grain, Pitting, Soot, Efflorescence, Streaks, Anti-Repeat and
POM (8 steps) ship on and can be gated off the same way. No
Voronoi pattern anywhere.

## Baking / triplanar vs UV vs hybrid — which, and why
Plainly, the three projection routes and the bake choice:

| | Triplanar (default, Route A) | UV (Route B) | Hybrid (Route C) |
|---|---|---|---|
| Best for | Static architecture, sculpted/curved masses, no usable unwrap | Moving objects, props, hero pieces with planned unwrap | A whole world |
| Setup cost | None: drag material on, true-metre bricks | Unwrap time per mesh, UV Scale per mesh | Both, split by object type |
| Shading cost | Pattern per contributing axis (flat wall usually 1, corners/curves 2–3; axes under 0.4% skipped) | Pattern once — cheapest per pixel | Architecture triplanar cost, objects UV cost |
| Gains | Courses flow over corners/curves/between meshes, no seams; weathering world-anchored; seed per building | Pattern sticks when object moves; seams where islands meet | Each surface on its cheapest correct route |
| Watch out | World-anchored: moving meshes swim; 45° blend zones soften (raise Blend Sharpness) | Stretched UVs stretch bricks; V must run up walls | Two materials to keep matched (same values) |

**Bake-down vs procedural:** this shader is procedural — all 17
sets cost zero texture memory (each material is a few hundred
bytes of parameters), bond/size/mortar/colour/weathering stay
live, and the cost is fragment maths (see Cost / limits). There
is no bake tool in the downloads: baking means recreating an
equivalent brick material in Blender or another external baker
(Blender cannot bake this Unity shader directly), baking that to
maps for a plain URP Lit material, and accepting that bond,
size, preset, seed, weathering, triplanar projection and POM are
frozen or lost (bake-down route below). A 2K baked set in ASTC
with mips is roughly 4–10 MB depending on map count and block
size (estimate); 17 unique sets would be roughly 68–170 MB.
Neither route is claimed to beat the other in frame time without
profiling the scene in headset — procedural spends maths, baked
spends memory and bandwidth. The gated POM and layer gates exist
so the procedural route can be dialled down before baking is
needed. Note this shader does not sample lightmaps, so an
external bake is also the route if baked AO/contact shadow on
the brick itself is essential.

## Setup — common prerequisites (once)
- [ ] 1. Download `BrickAltspaceURP.shader`,
  `BrickAltspaceShaderGUI.cs` and this README. No textures, no
  mesh, no generator, no package to install.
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
  want lamp response on brick), Graphics APIs, Linear color
  space, .NET Standard 2.1 and Active Input Handling Both
  (restart Unity if it changed) — leave every item green/ticked
  before continuing. Keep **Strip Unused Variants** ticked
  (Project Settings > Graphics > URP > Additional Shader
  Stripping Settings) and keep **Probe Blending** and **Box
  Projection** enabled in the URP assets including the Android
  asset (glazed sheen reads the baked reflection probe through
  them). On the Android renderer, Soft Shadows / Screen Space
  Ambient Occlusion / Decal features should be off (Quest app
  has hard shadows only, no SSAO/decals) to cut variants —
  Setup/Builder guidance, do not hand-tune beyond it.
- [ ] 6. In the Project window make a folder
  `Assets/AltspaceShaders/Brick/` and drag the shader into it.
  Make `Assets/AltspaceShaders/Brick/Editor/` and drag
  `BrickAltspaceShaderGUI.cs` into that Editor folder. Wait for
  the import spinner to stop. Check Console (Window > General >
  Console): no shader or script errors. If pink/errors, stop and
  report the exact Console line.
- [ ] 7. Make the material: right-click in
  `Assets/AltspaceShaders/Brick/` > Create > Material, name it
  `Brick_Red`. Select it, set Shader (top of Inspector) to
  **Altspace/Brick**. Red stretcher-bond brickwork should appear
  immediately — there are no texture slots to fill.
- [ ] 8. Pick a starting look from the **Preset PBR Set** popup
  at the top of the material Inspector — Custom plus seventeen
  sets, applied instantly; tweak any value afterwards and it
  stays tweaked (the popup does not switch to Custom by itself,
  and choosing Custom applies nothing). Applying a set resets
  the 28 appearance values to defaults first, then applies the
  set; bond, rotation, seed, projection (Triplanar / Blend
  Sharpness / UV Scale) and POM are left alone. If the popup is
  missing, the Editor folder is not inside Assets (step 6): the
  shader still works, but the **Preset** enum that then shows in
  the Inspector is inert — changing it applies nothing, because
  only the Editor script reads it. Type values from Preset
  values instead.
- [ ] 9. Scene prerequisites before judging the look: Linear
  colour space (step 5), real metre scale (player eye height
  ~1.6 m), one main Directional Light as the sun, and a spawn
  point (GameObject > BS > Player > Spawn Point) so
  play-test/upload checks start in the world. Keep brick
  architecture within ~200 m of the origin and on the Default
  layer (layers 25+ belong to the app).
- [ ] 10. Pick the route: **Route A** drag onto static
  architecture (default, start here), **Route B** UV mode for
  moving/hero pieces, **Route C** hybrid for a whole world (plus the separate
  optional external bake-down route, only if a finished hero
  surface needs textures), then **Route D** light/probe/POM tuning for
  every route.

## Route A — Drag onto a wall (default, numbering restarts)
- [ ] 1. Drag the material onto your wall, building, block,
  column or object. **Triplanar is on by default**: brick size
  is true metres from world space (215 mm brick = 215 mm
  everywhere), courses wrap corners, curves and the top face,
  and no UVs or tangents are needed.
- [ ] 2. Keep the object **static** — the pattern is
  world-anchored, so a moving mesh swims through it. Moving
  pieces go on Route B.
- [ ] 3. If courses don't sit where you want them, nudge the
  mesh up/down or fit a whole number of courses to the wall
  height (course height = Brick Height + Mortar Width, 75 mm by
  default).
- [ ] 4. Pick bond and preset on the material. Herringbone
  scales with Brick Height (2:1 units); Projection Rotation
  turns any bond. Duplicate the material per building and change
  **Variation Seed** on each copy so tints/weathering differ.
- [ ] 5. Leave **Triplanar Blend Sharpness** at 6 unless corners
  look smeared (raise it — also cheaper) or hard-edged (lower
  it).
- [ ] 6. Renderer settings: **Cast Shadows On** where the mass
  should shadow other surfaces (Off saves the shadow draw on
  flat ground slabs), **Receive Shadows On** (Off loses sun
  shadows on the brick), **Light Probes Blend Probes** only if
  you bake light probes for per-area ambient (one ambient per
  renderer — split big meshes per area if rooms need different
  ambient; otherwise scene ambient is fine), **Reflection
  Probes Blend Probes** so baked probe sheen blends (Route D).
  Colliders: Mesh Collider on large static architecture, **not
  Convex** (Builder checklist warns on convex large
  floors/walls). Short alternative, outside wall only: apply to
  an outward-facing plane or material slot — a single-sided
  plane is invisible from behind, fine for a facade nobody goes
  behind; otherwise use a sealed object.

## Route B — UV mode (moving / hero, numbering restarts)
- [ ] 1. Unwrap the mesh (Blender or Unity) cleanly with even
  texel density; V must run up walls or courses lie sideways.
  Tangents are not required.
- [ ] 2. Duplicate the material for this mesh. Under
  **Projection**, **untick Triplanar**. The pattern now follows
  the UVs and sticks to the surface, so moving objects are fine.
- [ ] 3. Set **UV Scale** to pattern metres per UV unit: a 4 m
  wall across UV 0–1 wants UV Scale 4. Brick Length/Height stay
  in metres inside that pattern space.
- [ ] 4. Check seams where islands meet and at glancing angles;
  fix the unwrap, not the material. Stretched UVs stretch
  bricks.
- [ ] 5. Weathering/soot/streaks still use world position for
  patch fields, so a moving UV piece keeps world-anchored
  grime while its bond sticks — usually unnoticeable at patch
  scale; set weathering amounts to 0 on fast-moving props if it
  reads wrong.
- [ ] 6. UV mode evaluates the pattern once — cheapest route.
  Prefer it for large flat walls filling the view if frame time
  is tight and the unwrap is already clean.

## Route C — Hybrid (whole world, numbering restarts)
- [ ] 1. Split brickwork into two piles: **architecture**
  (static, large) and **objects** (moving, props, hero).
- [ ] 2. Architecture on Route A: one shared triplanar material
  per preset/seed. No unwrapping, no seams, zero texture
  memory for the whole world.
- [ ] 3. Objects on Route B: UV mode, same property values so
  they match the architecture.
- [ ] 4. Optional bake-down for a finished hero building is a
  separate external route (next section, numbering restarts at
  1). It is not a button in Unity or in these downloads, and
  Blender cannot bake this Unity shader directly.
- [ ] 5. One honest limit: this shader does **not sample Unity
  lightmaps/APV**. Baked lighting reaches it only as SH ambient
  per renderer (light probes) plus the reflection probe. If a
  room needs baked shadow detail on the brick itself, use the
  external bake-down route below for that surface, or light it
  with realtime/additional lights.
- [ ] 6. Profile in headset before shipping: stand where the
  most brickwork fills both eyes, at a grazing angle along a
  wall (POM active), heaviest weathering on. First knobs in
  Cost / limits, in order.

## Optional bake-down — external, no bake tool in the downloads (numbering restarts)
This route has not been run or verified.
- [ ] 1. **Check what you actually have first.**
  `BrickAltspaceShaderGUI.cs` adds exactly one control, the
  **Preset PBR Set** popup at the top of the material Inspector.
  It has no bake menu, no bake button, no resolution setting and
  no texture output, and neither does the shader. Keep the
  procedural material and its values as the reference and
  fallback; baking is a one-way copy of a look, not a conversion
  of this shader.
- [ ] 2. **Recreate the look in Blender (or another baker).**
  Build an equivalent brick material there — bond, brick/mortar
  size and colours, roughness, paint and weathering matched by
  eye to the procedural material. The live bond, preset,
  Variation Seed, weathering amounts, Weathering Patch Scale,
  triplanar projection and POM settings do not transfer
  automatically, so the baked result will differ in detail from
  the procedural wall beside it.
- [ ] 3. **Choose the UV layout before baking.** For one finished
  building, use a clean non-overlapping unwrap with
  padding/dilation around islands so mip levels do not bleed
  across seams; that bake is unique to that mesh and does not
  tile onto other buildings. For a repeatable tile instead, the
  bond and weathering must wrap exactly at the tile edges or the
  repeat and seams will show. Stretched UVs stretch the baked
  bricks, and normal-map seams can show at island borders.
- [ ] 4. **Bake and export the maps.** Albedo, tangent-space
  normal and roughness/occlusion data at 1024 or 2048 px
  (Android textures in Altspace should be ≤2048 px and
  compressed). Unity URP Lit does not take a single ORM map:
  repack for its slots — Base Map (albedo, sRGB), Normal Map
  (linear), Metallic Map (metallic in R, smoothness in A —
  invert roughness to smoothness; metallic is 0 for brick) and
  Occlusion Map (occlusion in G, linear). A Height Map can drive
  URP Lit parallax, but that is not this shader's POM march:
  there are no POM Steps, Depth or Fade controls on the baked
  material and the grazing-angle look differs.
- [ ] 5. **Import and build the post-bake material.** Set Base
  Map to sRGB and the data maps to linear (normal map type for
  the normal map), enable mipmaps, use Repeat wrap only for a
  tiling set and Clamp for a unique building bake, and let
  Android compression (ASTC) apply. Create a plain **URP Lit**
  material, assign the maps, set smoothness/occlusion strength
  to match, and put it on the hero mesh only — keep the
  procedural material everywhere else.
- [ ] 6. **Check seams, repeat and scale in the scene.** Look at
  island borders, corners and grazing angles, and at the join
  against procedural brickwork. A unique bake cannot be
  re-seeded or resized per building; a tiling bake repeats
  visibly if the tile is small. Fix UVs, padding or the external
  material and rebake — there is no live slider to adjust
  afterwards.
- [ ] 7. **What is lost, and the memory cost.** After baking,
  bond, brick size, preset switching, seed, paint wear,
  weathering amounts and patch scale, world-anchored
  soot/streaks/damp, triplanar projection and POM are frozen
  into the maps; any change means rebaking. A 2K set is roughly
  4–10 MB with mips depending on map count and ASTC block size
  (estimate, not measured), paid per unique baked building,
  against zero texture memory for the procedural sets. Neither
  route is claimed faster without profiling the scene in
  headset, and this bake route itself is unverified.

## Route D — Light, probe and POM tuning (every route, numbering restarts)
- [ ] 1. One **Directional Light** as the sun, shadows on. This
  material receives its shadow (hard, one cascade, 1024 map on
  Quest) and casts. No shadow on brick = Receive Shadows off,
  light shadows off, or Windows screen-space shadows fallback
  (stated in upload check).
- [ ] 2. Add a **Reflection Probe** over the brick, Type
  **Baked**, bake it (Window > Rendering > Lighting). Realtime
  probes do not update on Quest and Builder flags them. Glazed
  and damp sheen reads this probe; flat grey sheen = no probe
  or probe not baked.
- [ ] 3. Set scene ambient/environment to sit with your sky;
  interiors may want light probes for per-area ambient (one SH
  ambient per renderer). Point/spot lamps light the brick in
  Forward — Quest allows at most 4 extra lights per object and
  only the main directional casts shadows, so lamps add light
  but no lamp shadows.
- [ ] 4. Mortar depth first with relief: **Mortar Recess** +
  **Edge Rounding** + **Relief Strength** cost almost nothing.
  Then POM: start at defaults **POM Steps 8, Depth 0.012,
  Fade 25 m**; look along a wall at a grazing angle — brick
  edges should occlude joints. Steps 12 only if frame time
  allows; 16–24 is PC/hero territory. Tight frame time: steps
  down, then 0 (off), raise Relief a little.
- [ ] 5. Weathering dials: Moss/Soot/Efflorescence/Streaks/
  Damp/Dry are separate uniform-gated layers (no keyword
  toggles): at amount 0 (in code, at or below 0.001) that
  layer's noise is skipped; Moss, Damp and Dry ship at 0,
  Soot/Efflorescence/Streaks ship on. **Weathering Patch Scale**
  is a frequency: a larger value makes patches smaller and
  denser, a smaller value makes them larger (Weathered / Mossy
  uses 0.7 for larger patches). Paint Amount gates the paint
  layer (ships at 0; Paint Wear alone does nothing until Paint
  Amount is above 0). Glaze likewise ships at 0. All of these
  are ordinary saved material values.
- [ ] 6. Walk it at eye height in Play mode, close up and from
  across the space: course size against a doorway, joint depth
  at grazing angles, no shimmer at distance (anti-alias fade is
  built in; shimmer usually means brickwork far from origin or
  extreme Relief).
- [ ] 7. Duplicate materials per building/preset rather than
  editing one shared material for every wall; change Seed per
  duplicate. Each material is a separate draw per renderer —
  share where the look is identical.

## Preset values (type into the material if the Editor popup is missing)
Without the Editor script the Preset enum in the Inspector is
inert — changing it applies nothing.
Defaults (Red): Bond Stretcher, Length 0.215, Height 0.065,
Mortar Width 0.01, Rotation 0, Seed 7, Base #7E3520, Variation
#9C4C30, Per-Brick 0.55, Mottling 0.45, Mortar #9E9480, Recess
0.65, Mortar Roughness 0.95, Roughness 0.82, Glaze 0, Relief 1,
Edge Rounding 0.35, Grain 0.5, Pitting 0.15, Wobble 0.1, Paint
#E8E4DA Amount 0 Wear 0.5, Moss 0, Soot 0.08, Efflorescence
0.05, Streaks 0.15, Damp 0, Dry 0, Patch Scale 1, Triplanar on,
Blend Sharpness 6, UV Scale 1, Anti-Repeat 0.6, POM Depth
0.012, POM Steps 8, POM Fade 25. Values not listed per preset =
defaults. Applying a preset with the Preset PBR Set popup resets
the 28 appearance values to defaults first, then applies its
list; bond, rotation, seed, projection (Triplanar / Blend
Sharpness / UV Scale) and POM are untouched. Choosing Custom
applies nothing, and later tweaks do not switch the popup to
Custom by themselves. Weathering Patch Scale is a frequency:
larger = smaller, denser patches; smaller = larger patches.

- **Red** — defaults.
- **Staffordshire Blue** — Base #2E3440, Variation #454E5E,
  Per-Brick 0.35, Mottling 0.25, Mortar #8D8574, Recess 0.5,
  Roughness 0.55, Glaze 0.25, Grain 0.25, Pitting 0.05, Wobble
  0.03, Edge Rounding 0.2.
- **London Stock** — Base #B08D57, Variation #C4A26B, Per-Brick
  0.5, Mottling 0.6, Mortar #A99E88, Soot 0.35, Streaks 0.4,
  Efflorescence 0.1, Roughness 0.9, Grain 0.6, Pitting 0.2,
  Wobble 0.2.
- **Engineering** — Base #6E2F22, Variation #7D3A28, Per-Brick
  0.25, Mottling 0.2, Mortar #7E7668, Recess 0.4, Roughness
  0.45, Glaze 0.15, Grain 0.2, Pitting 0.02, Wobble 0.02, Edge
  Rounding 0.15, Soot 0.05.
- **Reclaimed** — Base #7C3A28, Variation #9C5A3A, Per-Brick
  0.9, Mottling 0.7, Mortar #B3A68C, Recess 0.8, Roughness
  0.95, Grain 0.8, Pitting 0.5, Wobble 0.45, Moss 0.15, Soot
  0.15, Streaks 0.25, Edge Rounding 0.6, Damp 0.3, Dry 0.3.
- **White Painted** — Paint #E8E4DA, Paint Amount 0.92, Paint
  Wear 0.45, Roughness 0.8, Grain 0.4.
- **Black** — Base #232323, Variation #33302C, Per-Brick 0.4,
  Mottling 0.35, Mortar #4A4741, Roughness 0.7, Glaze 0.1, Soot
  0.2, Grain 0.4.
- **Handmade** — Base #9A4A30, Variation #B46A42, Per-Brick
  0.75, Mottling 0.65, Wobble 0.85, Grain 0.75, Pitting 0.35,
  Edge Rounding 0.55, Recess 0.75, Mortar #B0A28A, Roughness
  0.92, Length 0.22, Height 0.07, Mortar Width 0.012.
- **Tumbled** — Base #8F4630, Variation #A86A48, Per-Brick
  0.65, Mottling 0.55, Wobble 0.5, Edge Rounding 0.95, Grain
  0.6, Pitting 0.3, Recess 0.7, Mortar #A89A80, Roughness 0.9.
- **Glazed** — Base #1F5F5B, Variation #2A7A72, Per-Brick 0.3,
  Mottling 0.15, Roughness 0.18, Glaze 1, Grain 0.1, Pitting
  0.02, Wobble 0.02, Recess 0.45, Mortar #CFC8B8, Edge Rounding
  0.2, Soot 0.02, Streaks 0.05.
- **Weathered / Mossy** — Base #7A3C2A, Variation #8F5A3C,
  Per-Brick 0.65, Mottling 0.6, Moss 0.8, Streaks 0.55,
  Efflorescence 0.35, Soot 0.25, Patch Scale 0.7, Recess 0.8,
  Grain 0.8, Pitting 0.4, Mortar #8F8672, Roughness 0.95, Damp
  0.55, Dry 0.15.
- **Soot** — Base #5A3428, Variation #6E4232, Per-Brick 0.5,
  Mottling 0.5, Soot 0.85, Streaks 0.7, Efflorescence 0.05,
  Mortar #6B6257, Roughness 0.95, Grain 0.65, Pitting 0.25,
  Damp 0.25.
- **Accrington Nori** — Base #7E2F1E, Variation #93402A,
  Per-Brick 0.3, Mottling 0.2, Mortar #8A8072, Recess 0.45,
  Roughness 0.42, Glaze 0.2, Grain 0.18, Pitting 0.02, Wobble
  0.02, Edge Rounding 0.12, Soot 0.04.
- **Ruabon Red** — Base #9C4630, Variation #B05A3C, Per-Brick
  0.4, Mottling 0.35, Mortar #A79A84, Roughness 0.72, Grain
  0.35, Pitting 0.06, Wobble 0.05, Edge Rounding 0.2.
- **Cheshire Handmade** — Base #96452E, Variation #B06A44,
  Per-Brick 0.8, Mottling 0.65, Mortar #B3A68C, Recess 0.75,
  Roughness 0.92, Grain 0.7, Pitting 0.3, Wobble 0.6, Edge
  Rounding 0.5, Length 0.23, Height 0.07, Mortar Width 0.012,
  Dry 0.2.
- **Red Rubber** — Base #A04A34, Variation #AC5A40, Per-Brick
  0.35, Mottling 0.3, Mortar #C2B49A, Mortar Width 0.004,
  Recess 0.3, Roughness 0.78, Grain 0.55, Pitting 0.08, Wobble
  0.25, Edge Rounding 0.3.
- **Gault Buff** — Base #C9B18A, Variation #D8C49C, Per-Brick
  0.45, Mottling 0.5, Mortar #B8AB90, Roughness 0.88, Grain
  0.55, Pitting 0.15, Wobble 0.15, Soot 0.12, Streaks 0.2, Dry
  0.25.

## Route — upload check (numbering restarts)
- [ ] 1. Creator SDK > Builder. Sign in if uploading (Sign in
  opens altvr.app/link). Drop your scene in, pick/create the
  world (Private by default), press **Re-check**. Clear
  **Materials** (empty slots, Built-in/pink shaders), **VR
  shaders** (eye pass-through), **Reflection probes** (realtime
  flagged; Probe Blending/Box Projection), **Scene size** and
  **Android textures** items before building.
- [ ] 2. Read the scene stats against the budgets below (~1M
  triangles / 1024 MB textures warnings). This material is one
  forward draw per brick renderer (+ shadow draw if Cast Shadows
  On) and zero texture memory; fragment coverage, not draw
  count or memory, is its cost.
- [ ] 3. **Analyze bundle** (Android) for download size. Keep
  `asset.world` under **300 MB** until the 1 GiB vs 300 MB docs
  conflict resolves (see budgets).
- [ ] 4. **Build & upload** signed in (Build alone does not
  upload unless Upload after building is ticked; Upload all can
  send a stale existing `asset.world` — build first). Wait out
  the ~5-minute scene cache before judging a re-upload.
- [ ] 5. Join the world on standalone Quest. First look:
  brickwork in **both eyes** (one eye only = stereo macro
  problem, report it), not pink, course size right at eye
  height, joints deep at grazing angles, sun shadow landing on
  walls, glazed sheen present (probe baked).
- [ ] 6. Frame check at the worst view: most brickwork filling
  both eyes, grazing angle along a wall, heaviest weathering
  on. If it judders, first knobs in Cost / limits, in order,
  then re-upload.
- [ ] 7. Check the Windows/desktop build too if you publish for
  it: same material; Forward there keeps lamp response
  (Forward+ additional lights are not looped by this shader);
  screen-space shadows (if your Windows renderer enables them)
  fall back to unshadowed brick — stated, not a bug to chase in
  the material.

## Standalone Quest budgets (official docs, checked 16 Dec 2026)
- Scene warnings (not hard caps): **~1,000,000 triangles** and
  **~1,024 MB texture memory** for the whole space. This shader
  adds **0 MB** texture memory for all 17 sets; uniquely baked external
  sets are what add up. No checklist measures fragment
  coverage — that is this shader's real cost.
- Android textures **≤2048 px, compressed** (uncompressed
  ≥1024 px warned). Nothing to import here; the rule bites only
  on your own baked sets.
- **Strip Unused Variants** ticked; **Probe Blending** and
  **Box Projection** on in URP assets including Android (glazed
  sheen reads the baked reflection probe; light probes only as
  per-renderer SH ambient).
- Quest rendering: Forward, **at most 4 extra lights per
  object** beyond the main directional (this shader loops them
  in Forward), **only the main directional casts shadows**, hard
  shadows, one cascade, 1024 px shadow map. Realtime reflection
  probes do not update on Quest.
- File sizes: `asset.world` **300 MB plan** (Publishing docs say
  1 GiB, Troubleshooting says 300 MB — unresolved conflict, plan
  to the lower figure), `index.html`/script **10 MB** each,
  other web files **50 MB** each.
- **No official draw-call limit found** in the docs searched.
  Each material is a separate draw; one shared brick material
  per preset/seed is the cheap shape.

## Cost / limits (stated plainly)
Opaque, one forward draw per renderer (+ shadow draw if Cast
Shadows On), **zero texture taps**, brick screen coverage ×
fragment maths in both eyes. Optimisation pass 17 Dec 2026:
output-identical reuse / exact-zero skips only — world-anchored
weathering fields (two patch fbm, streaks, damp/dry masks, soot
factor) computed once per fragment and shared by every
triplanar axis instead of once per axis; mortar speckle skipped
where the mortar mask is exactly 0 (brick face) and the brick
stack where it is exactly 1 (joint centre); POM reuses the
previous layer height instead of re-evaluating the layout. No
half precision added, existing precision preserved, no property,
range, default or preset changed, Editor GUI unchanged, no new properties or toggles.
**No frame-time gain is claimed** and no baseline headset test
has been run: an earlier shader file was 37582 bytes, SHA-256
`fd3309e745f86dc332930b2c097993b0e3d60ef559175bd6560c26d352cc98f7`.
If an earlier copy is available locally, keeping it allows a
before/after headset comparison; a first test on the current
file alone is not a before/after pair.

**Gated options — exact behaviour.** No new gated toggles exist:
the optimisation added no properties and no toggles, and the
38-property set is unchanged. Every gate is an existing saved
material value tested by a uniform branch — not a shader
keyword, so changing a value adds no variant, needs no recompile,
and is stored in the material. Opt-in layers that ship off
(default 0): Glaze / Sheen, Paint Amount, Moss, Water Damage /
Damp and Dry Patches; at 0 their noise/terms are skipped (Paint/
Moss/Damp/Dry at or below 0.001 in code, Glaze by an exact > 0
test), and raising any of them changes the look and adds its
noise cost. Paint Wear and Paint Colour alone do nothing until
Paint Amount is above 0. Gated layers that ship on: Handmade
Wobble 0.1, Within-Brick Mottling 0.45, Surface Grain 0.5,
Pitting 0.15, Per-Brick Variation 0.55, Soot 0.08,
Efflorescence 0.05, Rain Streaks 0.15, Anti-Repeat 0.6 and POM
Steps 8; setting any amount to 0 gates that layer off, and POM
Steps 0 skips the march entirely. Triplanar axis skipping,
mortar/brick exact-mask skips and the shared weathering fields
are automatic code paths with no Inspector control. The Editor
GUI is preset-only — there is no bake tool in these downloads. Per blended triplanar axis at
defaults: **~51 hash evaluations/pixel** (wobble 8, per-brick
3, mottling fbm 12, grain 4, grain-height fbm 12, pitting 4,
mortar speckle 8 only where mortar shows) **+ 28 hash once**
(two weathering patch fbm 24, streaks 4; vnoise = 4 hash,
fbm = 12 hash). Flat wall usually pays one axis (~79 hash
before the mortar-face skip, ~71 on the face; axes under 0.4%
weight skipped); diagonal/curved faces pay two axes **~130** or
three **~181** hash before that skip. UV mode pays one axis. POM
march is once on the dominant plane and gated (steps 0 / faded
depth / head-on offset under 0.5 mm skips it); at default 8
steps worst case **~9 layout evaluations ≈ 72 hash** (wobble
on) before the colour stack, at grazing angles within fade
distance. All-on weathering/paint adds roughly **+20 hash/axis**
(moss 4, paint fbm+vnoise 16; dry fbm 12 is now once per
fragment, not per axis). Plus one reflection-probe sample
(skipped only at roughness exactly 1, where its term is exactly
0), one shadow-map sample, and per additional light a
diffuse+specular evaluation (Quest max 4). Invocation counts,
not measured frame times. First knobs if
Quest frame time suffers, in order: **POM Steps down then 0**
(raise Relief to compensate), **Blend Sharpness up** (fewer
blended axes), weathering/paint amounts to **0** on background
brick (each gates its noise off), UV mode for large flat walls,
smaller brick coverage. Limits: static-only triplanar (moving =
UV mode), no lightmap/APV sample, one SH ambient per renderer,
Cull Back undersides, derivative-bump + POM relief (silhouettes
do not move), no displacement/tessellation, ~200 m from origin.

## Separate pieces (not in this shader)
- Weather events (rain darkening brick over time), animated
  damp, or day/night tint changes are separate Altspace JS /
  Visual Scripting work, not included and unverified here. This
  shader has no runtime scripts; C# does not run in published
  worlds (Editor preset script excepted, editor-only).
- Baked lightmaps, APV, decals and SSAO do not land on this
  material (no lightmap sample, no DepthNormals pass). Use the
  external bake-down route for a hero surface if you need them.
- Mirrors, scene cameras and browsers redraw the world; brick
  cost multiplies there. Few, small, disable when nobody near.

## Deviations from VRChat version (stated plainly)
- **No drastic change:** no feature removed or replaced;
  preview look/controls carry over unchanged. One
  lighting-scope change below (lightmaps) is stated, not
  hidden.
- Pipeline: Built-in surface shader (`#pragma surface surf
  Standard`, target 3.0) → hand-written URP HLSL (target 3.5,
  Core.hlsl + Lighting.hlsl), CBUFFER UnityPerMaterial (all 38
  properties in Properties order, `_Preset` included though only
  the Editor GUI reads it), half4 output, maths/constants
  unchanged (bond layout, shadeProj stack, POM march copied;
  one reversed smoothstep in the damp term rewritten
  identically as `1 - smoothstep(0.15, 2.4, wp.y)`; perturbed
  world normal used directly instead of via the original's
  tangent-frame round-trip — same vector). Tags gain
  Queue Geometry + RenderPipeline=UniversalPipeline; RenderType
  Opaque / LOD 300 kept; Cull Back / ZWrite On explicit (were
  defaults); UniversalForward pass; FallBack "Diffuse" →
  FallBack Off with explicit ShadowCaster + DepthOnly passes;
  no DepthNormals pass (Windows SSAO/decals get no brick
  normals; Quest has neither); scene fog via MixFog. CustomEditor
  renamed `BrickShaderGUI` → `BrickAltspaceShaderGUI` (file
  renamed to match) so both versions coexist; GUI logic/values
  identical.
- Lighting equivalents: Standard PBS (metallic 0, smoothness =
  1 − roughness, mortar occlusion) → explicit dielectric
  diffuse+specular (F0 0.04) for main directional with shadow
  (GetMainLight(shadowCoord), _MAIN_LIGHT_SHADOWS/_CASCADE, no
  _SCREEN variant — Windows screen-space shadows fall back to
  unshadowed) + additional Forward lights (GetAdditionalLight
  loop, _ADDITIONAL_LIGHTS; no additional-light shadows, Quest
  main-directional-only; Windows Forward+ additional lights not
  looped) + SampleSH ambient + GlossyEnvironmentReflection
  probe (perceptual roughness = computed roughness, occlusion on
  indirect). Shadow receiving and casting preserved.
  **Lightmap/APV sampling is not carried over** — the Built-in
  surface original received baked lightmaps; this port reads SH
  ambient per renderer only. Probe/ambient magnitude may differ
  slightly from VRChat — retune scene ambient/probe, not a
  drastic change.
- Instructions: Altspace Setup/Builder/budgets replace VRChat
  guidance; no Udon; events rerouted to JS/Visual Scripting as
  unverified separate pieces; steps updated for Unity
  6000.3.21f1. Route/preset values unchanged.
- Everything else — maths/constants, all 38 properties
  line-identical, 17 presets, five bonds, gating thresholds,
  triplanar/UV modes, POM gates — unchanged.

## Verification status (honest)
Properties, preset values and control counts checked against the
shader, preview, README and Editor GUI. Optimisation:
output-identical reuse/exact-zero skips only, Properties block
and CBUFFER unchanged, no half precision added, no new
properties or toggles, no frame-time gain claimed; no baseline
headset test has been run. **NOT verified:** Unity 6000.3.21f1
shader compile, Editor GUI compile, Altspace Builder upload
validation, in-Altspace look (incl. probe sheen magnitude, shadow
landing, lamp response), Quest frame time, both-eyes stereo, and
the external bake-down route.

## First test checklist / likely errors
- [ ] 1. Console clean on import; material preview shows red
  stretcher brickwork, not pink/flat colour. Pink = Built-in
  file, wrong pipeline, or shader error — report the first
  Console line.
- [ ] 2. **Preset PBR Set** popup present at top of material
  Inspector and switching sets changes the look;
  bond/rotation/seed/projection/POM untouched by preset
  switches, and tweaking afterwards does not switch the popup to
  Custom by itself. Popup missing (only an inert Preset enum
  showing) = Editor folder not inside Assets (prerequisites
  step 6).
- [ ] 3. Brickwork in both eyes on Quest; pattern does not swim
  when you move your head. One eye only = stereo problem.
- [ ] 4. Course size at eye height: 215 × 65 mm bricks, 75 mm
  courses against a doorway. Too big/small everywhere = mesh
  not metre scale; courses misaligned at wall top = fit whole
  courses or nudge mesh (Route A step 3).
- [ ] 5. All five bonds read correctly; herringbone 2:1 units
  at 45° and scales with Brick Height. Herringbone ignoring
  Brick Length is by design.
- [ ] 6. Mortar depth: joints recessed in raking light; at a
  grazing angle bricks occlude joints (POM). Flat joints =
  Recess/Relief/POM Depth up; swimming at grazing = POM Depth
  down first, then steps.
- [ ] 7. Sun shadow lands on the brick and moves with the
  directional light; brick casts onto ground/props. No shadow =
  Receive/Cast Shadows off, light shadows off, or Windows
  screen-space shadows fallback.
- [ ] 8. Lamp test: point/spot lights the brick in Forward
  (Quest max 4 extra/object, no lamp shadows). Dark under lamps
  on Windows = Forward+ (switch to Forward) or lamps beyond
  per-object limit.
- [ ] 9. Glazed preset sheens toward sun/probe; damp patches
  sheen wet. Flat = no baked reflection probe or probe Type not
  Baked. Rebake (Route D step 2).
- [ ] 10. Corners/curves blend without hard seams or smearing;
  adjust Blend Sharpness (up = harder/cheaper, down =
  softer/pricier). Moving object test: UV mode sticks,
  triplanar swims — expected.
- [ ] 11. Weathering: moss in joints/up-facing, streaks run
  down walls, salt in mortar, paint wears at edges. Layers at
  0 fully off. Seed change per building visibly re-rolls tints.
- [ ] 12. Far walls: no shimmer, POM faded out, anti-repeat
  hides tiling. Shimmer = brickwork far from origin or Relief
  extreme; tiling read = Anti-Repeat up, Seed per building.
- [ ] 13. Worst-view frame check in headset (upload check step
  6): grazing wall, heaviest weathering, both eyes. Judder =
  POM steps down/0, sharpness up, layers off on background —
  in that order.
- [ ] 14. Builder checklist clean: Materials, VR shaders,
  Reflection probes, Scene size, Android textures. Report any
  item that will not clear, with its exact wording.
- [ ] 15. Windows build checked if published: not pink, sheen,
  lamp response in Forward and shadows as expected there
  (screen-space shadow fallback noted in upload check step 7).

## References
- AltspaceVR Creator SDK 4.0.46 / Unity 6000.3.21f1 / URP
  17.4.0, official docs checked 16 Dec 2026: altvr.app Creator
  docs + SideQuestVR/CreatorSDK GitHub Docs
  (installation/builder/publishing/rendering/performance).
  Additional-light loop pattern: Unity URP manual, "Render
  additional lights in a shader in URP" (multi_compile
  _ADDITIONAL_LIGHTS, GetAdditionalLightsCount /
  GetAdditionalLight) — Forward path used here; Forward+
  LIGHT_LOOP pattern deliberately not used (Quest is Forward,
  Windows Forward suggested).
- Technique: closed-form bond layout, triplanar world-space
  projection with axis skipping, derivative-bump relief, gated
  POM heightfield march, uniform-gated weathering layers,
  procedural preset PBR sets at zero texture memory. No
  third-party code copied.
