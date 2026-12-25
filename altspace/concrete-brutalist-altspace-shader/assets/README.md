# Concrete Brutalist — AltspaceVR (URP port)

AltspaceVR port #20 of Quest/ConcreteBrutalist (Quest Shader #20).
One drag-and-drop triplanar concrete smart material for brutalist
worlds: a tileable 2K texture set (albedo / normal / ORM, included)
projected triplanar from world space, so walls, columns, steps and
sculpted masses need no usable UVs and no tangents — only normals.
Fourteen variations as preset values on the one material: Smooth
Poured, Board-Formed, Exposed Aggregate, Bush-Hammered, Rough Cast,
Weathered & Stained, Mossy, Cracked & Spalled, Polished, Dark
Basalt, White Concrete, Wet Concrete, Formwork Tie Holes,
Grime-Streaked — plus optional panel joints (off by default; the
material does not force panelled brutalism on you). Same 43
properties, ranges, defaults and presets, rewritten for URP
includes and HLSL syntax. **No GrabPass, no Scene Color, no Scene
Depth / depth texture read, no opaque texture, no tessellation, no
runtime scripts** — one opaque forward pass plus ShadowCaster and
DepthOnly. 1 Unity unit = 1 m; one texture tile covers Tile size
metres (default 6 m, range 0.5–30).

**Read this first:** three things decide whether this works.
1. **All three textures, exact import settings.** The material is
   the texture set plus the shader, not the shader alone. Albedo
   sRGB on; Normal as Texture Type Normal map; ORM sRGB off
   (R = occlusion, G = roughness, B = height — metallic is 0,
   concrete is not metal, so blue carries the height moss/wetness
   need). All three: Wrap Repeat, Filter Trilinear, mip maps on.
   Wrong sRGB on any one washes out or darkens the concrete; mip
   maps off makes it shimmer badly at distance. Steps are in
   common prerequisites 7–9 — do not skip them.
2. **Static architecture, triplanar by default.** The pattern is
   world-anchored in metres, so it goes straight onto big static
   masses with no UVs — and would swim across a moving object.
   Moving objects and clean-unwrap hero props need UV mode
   (Route B). A whole world usually wants the hybrid (Route C).
   Judge tile size standing at eye height, not from above.
3. **One directional light + ambient + reflection probe only.**
   Point/spot lamps never light this shader. It **receives the
   main directional light's shadow** and casts shadows. Polished
   and wet sheen comes from a baked Reflection Probe over the
   concrete; without one it falls back to the scene default
   reflection and looks flat. Ambient is scene SH (or one
   baked-probe ambient per renderer) — there is no lightmap
   sampling in the shader, so baked light/shadow detail does not
   land on the concrete itself. Plan scene lighting around that
   (Route D).

**Not verified:** not compiled in Unity 6000.3.21f1, not Altspace
Builder upload-validated, in-Altspace look and Quest frame time
not measured (see Verification status).

## Target workflow (checked 16 Dec 2026)
- Relaunched AltspaceVR Creator SDK **4.0.46** (SideQuest package
  registry, published 13 Dec 2026; checked 16 Dec 2026 against
  official altvr.app docs + SideQuestVR/CreatorSDK docs). GitHub main/docs may lag (4.0.44/4.0.45 wording) —
  installer/registry is authoritative for latest.
- Unity **6000.3.21f1** exactly, URP **17.4.0**, Universal 3D
  template.
- **Standalone Quest assumed.** The Android/Quest build is the
  limiting build; optimise and judge performance there, not on
  desktop/Steam. Desktop performance is not proof of Quest
  performance. Forward rendering on Quest (Forward suggested or
  Forward+ on Windows).
- Android Build Support (SDK/NDK/OpenJDK) + Windows Build Support
  (IL2CPP) modules — Builder builds both platforms.
- Upload with Creator SDK > Builder (Altspace Builder).
- NOT the VRChat workflow (Unity 2022.3 Built-in RP) — that file
  will not work here, and the Builder checklist flags Built-in
  pipeline shaders as pink. The texture set itself is identical
  and ports anywhere; the VRChat shader does not.
- SDK version: latest installable **4.0.46** (13 Dec 2026). Verify
  in Window > Package Manager > SideQuest Creator SDK; use Update
  if older. If Package Manager stalls at 4.0.17, your Unity patch
  version is wrong.

## Custom shaders in AltspaceVR (documented)
Custom shaders in VR are explicitly documented for this SDK:
single-pass instanced / multiview rendering. A hand-written
.shader must carry UNITY_VERTEX_INPUT_INSTANCE_ID,
UNITY_VERTEX_OUTPUT_STEREO, UNITY_SETUP_INSTANCE_ID,
UNITY_INITIALIZE_VERTEX_OUTPUT_STEREO and
UNITY_SETUP_STEREO_EYE_INDEX_POST_VERTEX — this shader has all
five, in the .shader file itself, in **all three** passes
(UniversalForward, ShadowCaster, DepthOnly; the Builder
VR-shaders check reads that file, and vertex output in an include
file is not checked). Quest opaque/depth textures are OFF and
Scene Color / Scene Depth are Windows-only; this shader reads
neither (no GrabPass, no screen textures), so that restriction
does not bite. It has **no Stencil block and does not write
passthrough stencil bit 128**. The Safe-level 15-shader
`BS/Mobile/...` restriction applies to other players' copies of
custom avatars and inventory objects, **not to world scene
materials** — no BS/Mobile replacement is needed for this world
architecture. (If you later put it on an inventory object or
avatar, Safe copies would need a BS/Mobile replacement and the
concrete maths would be left behind.) Documented support is not
the same as this file having passed upload validation — that is
still untested (below). No C# is included or needed: the mesh,
material, textures and scene objects are what the Builder builds
in.

## Files
- `ConcreteBrutalistAltspaceURP.shader` — Shader
  `Altspace/ConcreteBrutalist`, Queue Geometry (opaque), Cull
  Back, ZWrite On, UniversalForward + ShadowCaster + DepthOnly
  passes, LOD 200.
- `ConcreteBrutalist_Albedo_2K.jpg`,
  `ConcreteBrutalist_Normal_2K.jpg`,
  `ConcreteBrutalist_ORM_2K.jpg` — tileable 2048×2048 texture
  set, ORM-packed (R = occlusion, G = roughness, B = height).
  Byte-identical copies of the VRChat download's textures. No
  generator, no scripts, no mesh supplied — bring your own
  architecture (routes say what shape).
- This README.

## Properties (identical names/labels/ranges/defaults to VRChat version)
43 properties (whole Properties block line-identical to the
VRChat version, including all 7 `[Header]` lines):
_AlbedoTex (white; slot must be filled) · _NormalTex (bump) ·
_ORMTex (gray) · _TileSize 6 (0.5–30 m per repeat) · _Triplanar
1 = on · _TriplanarSharpness 6 (1–16) · _UvScale 10 (0.1–200, UV
mode only) · _ProjectionRotation 0 (−180–180 degrees, triplanar)
· _AntiRepeat 0.65 (0–1) · _Tint (1, 1, 1) · _ColourVariation
0.4 (0–1) · _VariationScale 0.12 (0.01–1 per metre) · _Seed 7
(0–50) · _DetailAmount 0.35 (0–1) · _PittingAmount 0.35 (0–1) ·
_BoardAmount 0 (0–1) · _BoardWidth 0.22 (0.08–0.6 m) ·
_AggregateAmount 0 (0–1) · _AggregateScale 14 (4–40 per metre) ·
_BushHammerAmount 0 (0–1) · _RoughCastAmount 0 (0–1) ·
_StainAmount 0 (0–1) · _PatchScale 4 (0.5–12 m per weathered
patch) · _GrimeStreaks 0 (0–1) · _MossAmount 0 (0–1) ·
_MossColor (0.23, 0.38, 0.14) · _CrackAmount 0 (0–1) ·
_SpallAmount 0 (0–1) · _TieHoles 0 (0–1) · _TieSpacing 1.2
(0.3–2.5 m) · _PanelJoints 0 (0–1) · _PanelSpacing 2.4 (0.5–6 m)
· _Wetness 0 (0–1) · _WetDarken 0.55 (0–1) · _NormalStrength 1
(0–2.5) · _RoughnessScale 1 (0.2–1.6) · _AoStrength 1 (0–2) ·
_ReflectionStrength 0.7 (0–2) · _Specular 0.6 (0–2) ·
_SunIntensity 1 (0–2) · _AmbientStrength 1 (0–2) ·
_FarFadeDistance 120 (10–400 m) · _FarColor (0.55, 0.55, 0.53).

Defaults are plain poured concrete with pitting and anti-repeat
on; no preset is exactly the defaults. Preview mapping: the web
preview's 36 sliders + 3 colour pickers + Triplanar select in
4 groups (Projection & tile 5 sliders + select, Base concrete
5 + 1 colour, Variations 16 + 1 colour, Wetness & PBR response
10 + 1 colour) map to Unity properties — **40 of 43 shown, all
40 change the preview** (the Triplanar toggle works in the
preview too; UV mode there uses metre-scaled UVs like a clean
unwrap). **3 Inspector-only properties**: the texture slots
_AlbedoTex / _NormalTex / _ORMTex (the preview loads the same
three JPGs you download). **2 viewer-only sliders**: Sun azimuth
(−180–180, default 35) and Sun elevation (5–85, default 48) — in
Unity the sun is your scene's directional light. Groups are
collapsible; Projection & tile and Base concrete start open,
Variations, Wetness & PBR response and Viewer only start
closed.
Preview load state is **Smooth Poured, active on load** (preset
applied over shipped defaults: Pitting 0, Normal 0.22, Detail
0.08, Colour Variation 0.3, Roughness 0.95) — not the shipped
defaults. Preset buttons
are **reset-then-apply**: each first resets every control to
shipped defaults, then applies only its listed values, so
switching presets leaves no leftovers and a preset reproduces
exactly from any state. Colour pickers are hex (Tint #ffffff,
Moss #3b6124 ≈ (0.231, 0.380, 0.141), Far #8c8c87 ≈ (0.549,
0.549, 0.529)); the preview sends Tint hex bytes raw (so Dark
Basalt / White Concrete HDR tint multipliers apply exactly, the
picker shows them clamped) and converts Moss/Far hex with a
pow-2.2 sRGB→linear step — so preview moss/far colours render
darker than untouched Unity defaults; typing the same hex into
Unity's sRGB-aware colour picker reproduces the preview side.
**No drastic Altspace change to reflect in the preview**: same
maths, textures and look as VRChat (pipeline/includes changed
under the hood; see Deviations) — the preview needs no
Altspace-specific visual change, only the approximation
statement. Preview is a WebGL approximation, not a Unity URP /
Quest render: it samples the actual downloadable 2K textures
over a procedural brutalist test structure with fixed
sun/ambient/reflection/fog terms and casts no shadows (Unity
material receives them); see the page spec for the full list.

## How it works
Per pixel, the texture set is sampled on each triplanar axis
carrying weight (flat wall: one axis; corners, curves and
sculpted masses blend two or three), or once through the mesh
UVs in UV mode. The base set is deliberately **hole-free** — no
baked blowholes or pin pores. **Blowhole pitting**
(_PittingAmount, default 0.35, roughly one small hole per square
metre at full amount) adds them procedurally in world metres;
Smooth Poured and Polished set it to 0 for a genuinely smooth
finish while other variations keep the bumpy stone relief.
**Anti-repeat breakup** (_AntiRepeat, default 0.65) blends a
rotated, rescaled second albedo sample in large world-anchored
patches plus macro brightness/roughness drift at two non-tiling
scales, so the repeat does not read across a facade and Tile
Size need not shrink to hide holes. **Close-up detail**
(_DetailAmount, default 0.35) re-samples the normal at a fixed
1.8 m repeat near the camera, faded 4–14 m, so a large tile
never goes blurry in your face. Variation layers run per
projection plane (board grooves + grain, aggregate pebbles,
bush-hammered pits, rough-cast coarse noise, damp blotches +
efflorescence, grime streaks, cracks, spalled patches, tie
holes with drips, panel grooves, moss mask) and write a shading
height that perturbs the normal via screen-space derivatives —
relief is shading only, silhouettes do not move. Moss then
blends globally, strongest on up-facing and in crevices (low
AO), never on undersides. Wetness darkens everywhere and pools
(smooths) most on up-facing low spots (ORM blue height). Large
colour variation and far fade melt tiling at distance. Every
layer is gated on its amount (uniform branch), so a control at
0 costs no work for that layer. Lighting: main directional
(shadow-receiving) + SH ambient + baked reflection probe, scene
fog applied.

## Baking / triplanar vs UV vs hybrid — which, and why
This material is a **hybrid already**: the poured-concrete
grain, relief and occlusion are baked into a generated tileable
2K texture set (albedo/normal/ORM) instead of computed
procedurally per pixel — that is why a flat wall is only a few
texture taps — while the variation layers (boards, pebbles,
pits, cracks, tie holes, stains, moss) are procedural overlays
in world metres, sharp and correctly scaled whatever the tile
size, and retunable per material. **Bake-down vs procedural:**
baking a finished building's whole look (triplanar concrete +
variation layers) into that building's UVs in Blender, then
switching its material to UV mode with the baked textures,
captures the current blended look at the bake resolution,
drops to one projection, and can gain baked occlusion in
corners — at the cost of that building's own
texture memory, a resolution ceiling set by unwrap + texture
size (2K over a 20 m facade is ~100 px/m, blurry up close; the
same 2K over a 1 m prop is razor sharp), lost retunability, and
seams where variation layers cross UV islands. Do not claim
procedural beats baking or the reverse without profiling the
actual view in headset: bake down only if profiling says the
blended projections are costing frames. What does **not** bake
into this shader: scene lighting. There is no lightmap sample,
so Unity lightmap bakes do not land on it; baked inputs it can
read are scene ambient / light probes (SH ambient, one per
renderer), the baked reflection probe, and occlusion you bake
into the ORM red channel yourself (Route B/C).
**Triplanar vs UV:** triplanar (default) for big static
architecture with no usable UVs — world-metre projection,
pattern scale independent of mesh UVs, no seams, one shared
texture set for the whole world (~4–7.5 MB ASTC estimate however
many buildings), board rows/streaks align to world height for
free; cost scales with blended axes (flat wall one axis, angled/
curved areas more) and it cannot move. UV mode for clean
authored UVs, hero props or anything that moves — one axis,
cheapest per pixel (3 base taps always), pattern sticks,
baked/painted per-mesh maps possible; costs unwrap time, seam
management, and a texture set per uniquely baked mesh (ten
baked 2K props can cost more memory than the whole triplanar
architecture — bake small pieces at 1K or 512).
**Hybrid (Route C, best for a whole world):** triplanar
architecture + UV objects, same shader, materials duplicated
per variation/seed; the two read as the same concrete if Tile
size / UV scale agree. Split by surface, not by dogma, and
count screen coverage, not mesh count, when budgeting.

### Bake-down route (optional, numbering restarts)

The base concrete is already textured: grain, relief and
occlusion are baked into the supplied tileable 2K set, so no
bake is needed for a plain wall. Bake-down is only for freezing
one finished building's blended triplanar look — variation,
panel joints, tie holes, weathering, moss and staining included
— into that building's own UV maps. **No bake script or bake
tool is included in this download** (shader, three textures and
this README only); baking is a manual/external step in Blender
or another baker of your choice.

- [ ] 1. Profile first: bake down only if the blended
  projections are measurably costing frames in the headset view
  that matters. No frame-time gain is assumed.
- [ ] 2. Freeze the look: preset values, Pattern seed, Tile
  size, Projection rotation and every amount. After baking, the
  live triplanar projection, preset and seed no longer move the
  pattern — changing them afterwards does not change the baked
  maps, and retuning means rebaking.
- [ ] 3. Unwrap the building with non-overlapping UVs, even
  texel density, padding between islands, and V running up
  walls. Keep tangents (Tangents = Calculate Mikktspace) if the
  baked material stays on this shader.
- [ ] 4. Bake externally: blended albedo (tint, staining,
  moss, grime and panel/tie-hole darkening included), a
  tangent-space normal map (procedural derivative-bump relief
  is approximated here; silhouettes do not move), and ORM/AO
  (R = occlusion, G = roughness, B = height, if staying on this
  shader). Sun, shadows, specular sheen, fog and far fade are
  lighting/view effects and do not bake into these maps.
- [ ] 5. Choose resolution by screen size and texel density
  (512 / 1K / 2K; 2K over a 20 m facade is ~100 px/m). Every
  uniquely baked building carries its own texture set and its
  own ASTC memory on Quest (a 2K set is roughly 4–7.5 MB
  estimated; 1K roughly a quarter); Android textures must stay
  ≤2048 px compressed. Import baked maps like the supplied set
  (albedo sRGB on, Normal map type, ORM sRGB off, Trilinear,
  mip maps on, Aniso 4–8), except Wrap Mode **Clamp** for
  unique non-tiling maps.
- [ ] 6. Post-bake material, two options. **Stay on this
  shader:** duplicate the material, untick Triplanar (UV
  mode), assign the baked albedo/normal/ORM, and set the baked
  variation amounts (board, aggregate, bush-hammered, rough
  cast, stain, grime, moss, crack, spall, tie holes, panel
  joints, wetness) to 0 so they are not applied twice; PBR,
  far-fade and lighting controls stay live. **Or URP Lit:**
  assign the baked albedo as Base Map and the normal map, put
  occlusion in the Occlusion slot and repack smoothness
  (1 − roughness) into the Metallic/Smoothness map's alpha
  with metallic 0 — the packed ORM does not drop into Lit
  unchanged, and its blue height channel has no direct Lit
  slot. Lit loses triplanar projection, seed/preset retuning,
  far fade, wet pooling and every procedural layer.
- [ ] 7. Compare baked against live in the headset (seams,
  close-up resolution, sheen, frame time at the worst view)
  and keep the live material until the baked version is
  verified in place.

## PBR textures — exact Unity import settings
Download all three JPGs with the shader and drag them into
Assets with it. Select each texture in the Project window and
set, in the Inspector:

**ConcreteBrutalist_Albedo_2K.jpg**
- Texture Type: **Default**
- sRGB (Color Texture): **ON**
- Wrap Mode: **Repeat** · Filter Mode: **Trilinear**
- Generate Mip Maps: **ON**
- Aniso Level: **4–8**
- Compression: **Normal Quality**; Android tab: Max Size **2048**
  (as supplied) or **1024** for the memory fallback, compressed —
  no mandated ASTC block size is documented for AltspaceVR;
  ≤2048 compressed is the documented Android rule.
- Click **Apply**.

**ConcreteBrutalist_Normal_2K.jpg**
- Texture Type: **Normal map** (sRGB off for you — correct)
- Wrap Mode: **Repeat** · Filter Mode: **Trilinear**
- Generate Mip Maps: **ON**
- Aniso Level: **4–8**
- Compression: **Normal Quality**; Android Max Size as albedo.
- Click **Apply**. If Unity asks to fix the normal map on
  import, accept.

**ConcreteBrutalist_ORM_2K.jpg**
- Texture Type: **Default**
- sRGB (Color Texture): **OFF** (unticked — this is data, not
  colour; R = occlusion, G = roughness, B = height)
- Wrap Mode: **Repeat** · Filter Mode: **Trilinear**
- Generate Mip Maps: **ON**
- Aniso Level: **4–8**
- Compression: **Normal Quality**; Android Max Size as albedo.
- Click **Apply**.

## Setup — common prerequisites (once)
- [ ] 1. Download `ConcreteBrutalistAltspaceURP.shader`, all
  three `ConcreteBrutalist_*_2K.jpg` textures and this README.
  No mesh, no generator, no package to install.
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
  or Forward+ on Windows), Graphics APIs and Linear color space
  — leave every item green/ticked before continuing. Keep
  **Strip Unused Variants** ticked (Project Settings > Graphics
  > URP > Additional Shader Stripping Settings) and keep **Probe
  Blending** and **Box Projection** enabled in the URP assets
  including the Android asset (polished/wet sheen reads the
  baked reflection probe through them). On the Android renderer,
  Soft Shadows / Screen Space Ambient Occlusion / Decal
  features should be off (Quest app has hard shadows only, no
  SSAO/decals) to cut variants — Setup/Builder guidance, do not
  hand-tune beyond it.
- [ ] 6. In the Project window make a folder
  `Assets/AltspaceShaders/ConcreteBrutalist/` and drag the
  shader and all three JPGs into it. Wait for the import spinner
  to stop. Check Console (Window > General > Console): no shader
  errors. If pink/errors, stop and note the exact Console
  line before changing anything.
- [ ] 7. Click `ConcreteBrutalist_Albedo_2K`: Texture Type
  **Default**, **sRGB ticked**, Wrap **Repeat**, Filter
  **Trilinear**, **Generate Mip Maps ticked**, Aniso Level
  **4–8**, Android tab Max Size **2048** compressed (or 1024 —
  decide once for all three, step 9). Click **Apply**.
- [ ] 8. Click `ConcreteBrutalist_Normal_2K`: Texture Type
  **Normal map**, Wrap **Repeat**, Filter **Trilinear**,
  **Generate Mip Maps ticked**, Aniso Level **4–8**, Android Max
  Size as step 7. Click **Apply**. (Normal map type turns sRGB
  off for you — that is correct.)
- [ ] 9. Click `ConcreteBrutalist_ORM_2K`: Texture Type
  **Default**, **sRGB unticked**, Wrap **Repeat**, Filter
  **Trilinear**, **Generate Mip Maps ticked**, Aniso Level
  **4–8**, Android Max Size as step 7. Click **Apply**. Size
  decision, plainly: 2048 on all three is the full 2K set
  (roughly 4–7.5 MB ASTC on Quest, estimate); 1024 on all three
  is roughly a quarter of that (1–1.9 MB) with softer close-ups.
  Use 2K where the concrete is the point of the world, 1K where
  it is background. Never mix sizes across the set.
- [ ] 10. Make the material: right-click in
  `Assets/AltspaceShaders/ConcreteBrutalist/` > Create >
  Material, name it `Concrete_Wall`. Select it, set Shader (top
  of Inspector) to **Altspace/ConcreteBrutalist**, then drag the
  three textures into their slots — **Albedo**, **Normal**, **ORM
  packed**. All three slots must be filled. You should see the
  Texture set / Projection / Base concrete / Variations /
  Wetness / PBR response / Distance fade controls matching this
  page. Leave properties at defaults for now, or type in a
  preset from Preset values. Scene prerequisites before judging
  the look: Linear colour space (step 5), real metre scale
  (player eye height ~1.6 m), one main Directional Light as the
  sun, and a spawn point (GameObject > BS > Player > Spawn
  Point) so play-test/upload checks start in the world. Pick the
  route: **Route A** triplanar architecture (default), **Route
  B** UV mode, **Route C** hybrid for a whole world, then
  **Route D** light/probe/tuning for every route. Keep concrete
  on the Default layer (layers 25+ belong to the app).

## Route A — Triplanar architecture (default, numbering restarts)
- [ ] 1. Drag the material onto your static environment mesh —
  wall, column, steps, whole building mass. UVs don't matter and
  no tangents are needed; concrete is projected in world metres.
  Normals are required; keep smooth normals on curved masses.
- [ ] 2. Select the material. Under **Projection**, confirm
  **Triplanar** is ticked — it is on by default. The pattern is
  world-anchored: static geometry only, it would swim on
  anything that moves.
- [ ] 3. Set **Tile size** for the structure: 4–6 m for rooms
  and plinths (6 is the default), 6–12 m for big facades. Leave
  **Anti-repeat breakup** on (0.65) and the repeat stays hidden
  at those sizes — if holes read too strong, turn **Blowhole
  pitting** down towards 0 rather than shrinking the tile. Board
  rows, tie holes and grime streaks align to world height
  automatically. Building at an angle to the world axes? Set
  **Projection rotation** so tie holes/panel joints align to it
  (board rows stay level; free at 0).
- [ ] 4. Pick a variation in Route D. For a second building,
  duplicate the material and change **Pattern seed** so stains,
  cracks and moss don't repeat between structures.
- [ ] 5. Leave **Triplanar blend sharpness** at 6 unless corners
  look smeared (raise it) or hard-edged (lower it). Higher is
  also cheaper on Quest — fewer blended projections.
- [ ] 6. Renderer settings: **Cast Shadows On** where the mass
  should shadow other surfaces (Off saves the shadow draw on
  flat ground slabs), **Receive Shadows On** (this shader reads
  the main light's shadow map — Off loses sun shadows on the
  concrete), **Light Probes Blend Probes** only if you bake
  light probes for per-area ambient (one ambient per renderer —
  split big meshes per area if rooms need different ambient;
  otherwise scene ambient is fine), **Reflection Probes Blend
  Probes** so the baked probe sheen blends (Route D). Motion
  vectors Off. Colliders: Mesh Collider on large static
  architecture, **not Convex** (Builder checklist warns on
  convex large floors/walls). Do **not** use this route on
  anything that moves — moving concrete goes on Route B.

## Route B — UV mode with baked PBR/ORM (cheapest per pixel, numbering restarts)
- [ ] 1. Unwrap the mesh (Blender or Unity) with even texel
  density and as few seams as you can, ideally hidden in
  corners. The mesh also needs **tangents**: in the model import
  settings, Tangents = Calculate Mikktspace.
- [ ] 2. Optional but where this route earns its keep: bake your
  own maps for this mesh — ambient occlusion into the ORM **red**
  channel, roughness variation into **green**, height into
  **blue** — or paint stains and edge wear straight into a copy
  of the albedo. Keep the same import settings from common
  prerequisites 7–9.
- [ ] 3. Duplicate the material for this mesh. Under
  **Projection**, **untick Triplanar**. The pattern now follows
  the UVs and sticks to the surface, so moving objects are fine.
- [ ] 4. Set **UV scale** so the concrete reads at the right
  size: it is how many metres one full UV unit (0–1) covers. A
  4 m wall unwrapped across the whole UV square wants UV scale 4
  with Tile size 4, i.e. one texture repeat across the wall.
- [ ] 5. Check the seams at glancing angles. Board rows, tie
  holes and streaks follow the UVs in this mode, so V must run
  up the wall or they will lie sideways — fix the unwrap, not
  the material. Normal detail mirrored on a negatively scaled
  mesh is the kept original bitangent formula (see Deviations);
  fix the mesh scale or use triplanar.
- [ ] 6. Watch texture memory: every uniquely baked mesh
  carries its own texture set. A 2K set per prop adds up fast on
  Quest — bake at 1K or 512 for small pieces.

## Route C — Hybrid for a whole world (numbering restarts)
- [ ] 1. Split your concrete into two piles: **architecture**
  (walls, masses, steps, terrain-like structures — static,
  large) and **objects** (props, furniture, moving pieces, hero
  details).
- [ ] 2. Architecture goes on **Route A**: one shared triplanar
  material (duplicates only for different variations or seeds).
  No unwrapping, no seams, one texture set for the whole world.
- [ ] 3. Objects go on **Route B**: UV mode, baked or painted
  maps where they earn it, texture size matched to the object's
  screen size.
- [ ] 4. Optional bake-down for a finished hero building: in
  Blender, bake the triplanar concrete (albedo, normal, ORM/AO)
  into that building's UVs, then switch its material to UV mode
  with the baked textures assigned. You capture the current blended look at the bake resolution,
  drop to one projection, and can gain baked occlusion in corners —
  at the cost of that building's own texture memory. Only if
  profiling says its blended projections are actually costing
  frames (see Baking section).
- [ ] 5. One honest limit: this shader does **not sample Unity
  lightmaps**. If your world relies on baked lighting, bake
  occlusion into the ORM red channel (Route B/C bake-down) and
  let the directional light plus reflection probe do the rest,
  or keep lightmapped surfaces on a different material.
- [ ] 6. Profile in headset before shipping: stand where the
  most concrete fills the screen with your heaviest variation
  layers on, and check frame time there — that view, not the
  editor, is the budget that counts.

## Route D — Light, probe and tuning (every route, numbering restarts)
- [ ] 1. Make sure the scene has **one directional light** as
  the sun (GameObject > Light > Directional Light if there is
  none), shadows enabled if you want sun shadows on the concrete
  (hard shadows, one cascade, 1024 map on Quest). Extra
  point/spot lights do not light this shader; do not add lamps
  expecting the concrete to respond.
- [ ] 2. Add a **Reflection Probe** over the concrete
  (GameObject > Light > Reflection Probe), size its box to cover
  it, set **Type = Baked**, then bake lighting (Window >
  Rendering > Lighting > Generate Lighting). Polished and wet
  variations read flat without one. Realtime probes do not
  update on Quest — Baked is not optional there.
- [ ] 3. Set scene ambient/environment to sit with your sky
  (Window > Rendering > Lighting > Environment) and scene fog to
  a colour close to your **Far concrete colour**, so concrete,
  far fade and fog agree at distance. Remember the shader
  samples no lightmap: baked shadow detail will not appear on
  the concrete, so judge the baked scene by ambient/probe
  balance plus the realtime sun shadow.
- [ ] 4. Start from a preset: set the values in Preset values
  on your material (reset-then-apply, as the preview does).
  Everything not listed stays at amount 0, white tint, Roughness
  Scale 1, Normal Strength 1, Tile Size 6, Anti-repeat 0.65,
  Pitting 0.35, Wetness 0. Mix layers freely — board-formed plus
  tie holes plus grime streaks is classic formwork concrete;
  moss over cracked and spalled is a ruin. Any amount at **0 is
  skipped entirely** and costs nothing.
- [ ] 5. On Quest, keep the **voronoi layers** (exposed
  aggregate, bush-hammered, cracked) to **one at a time** on big
  screen-filling surfaces; they are the expensive ones. Tune
  scale in metres, not by eye alone: board width 0.22 m, tie
  spacing 1.2 m and panel spacing 2.4 m are real-world sizes.
  Set **Far fade distance** beyond your longest sightline and
  **Far concrete colour** near your preset's average tint.
- [ ] 6. Walk it at eye height in Play mode, close up and from
  across the world: tile repeat, hole density, corner blending,
  wet/polished sheen toward the sun, shadow landing. Fix tiling
  by raising Anti-repeat, Colour variation or Tile size — a
  **Seed** change re-rolls every pattern. Judge finally in the
  Quest headset (upload check), not desktop Play.

## Preset values (type into the material)
Exact Inspector values matching the preview presets. Presets are **reset-then-apply** (preview
behaviour kept): reset every control to shipped defaults, then
apply the row — every value the preset sets is listed, unlisted
controls stay at defaults (amounts 0, Tint white, Roughness
Scale 1, Normal Strength 1, Tile Size 6, Anti-repeat 0.65,
Pitting 0.35, Wetness 0, Far Fade 120, Far Colour #8c8c87).
**Smooth Poured is active on preview load**; shipped defaults
are not a preset. Tint values are exact multipliers (White
Concrete HDR > 1 — type the numbers, the picker clamps). Far
Colour hex is listed where the preview preset sets it.

| Preset | Settings (everything else = shipped defaults) |
|---|---|
| Smooth Poured | Pitting 0, Normal 0.22, Detail 0.08, Colour Variation 0.3, Roughness Scale 0.95 |
| Board-Formed | Board-Formed 1, Normal 1.1 (Board Width 0.22 default) |
| Exposed Aggregate | Aggregate 1, Roughness Scale 0.9 (Aggregate Scale 14 default) |
| Bush-Hammered | Bush-Hammered 0.85, Normal 1.2, Pitting 0.15 |
| Rough Cast | Rough Cast 1, Normal 1.3, Colour Variation 0.5 |
| Weathered & Stained | Stained 0.9, Patch Size 5.5 m, Grime Streaks 0.5, Colour Variation 0.6 |
| Mossy | Moss 0.9, Stained 0.4, Patch Size 4.5 m, Wetness 0.25, Far Colour #6a6f5e |
| Cracked & Spalled | Cracked 0.9, Spalled 0.8, Stained 0.4 |
| Polished | Roughness Scale 0.32, Normal 0.35, Detail 0.1, Pitting 0, Reflection 1.2, Colour Variation 0.2 |
| Dark Basalt | Tint (0.32, 0.33, 0.36), Roughness Scale 0.85, Normal 1.1, Far Colour #2e2f33 |
| White Concrete | Tint (1.45, 1.44, 1.40) HDR, Colour Variation 0.2, Pitting 0.1, Normal 0.7, Far Colour #d8d6d0 |
| Wet Concrete | Wetness 0.9, Wet Darkening 0.6, Reflection 1.1, Pitting 0.15, Normal 0.8, Far Colour #55534f |
| Formwork Tie Holes | Tie Holes 1, Tie Spacing 1.2, Board-Formed 0.35 |
| Grime-Streaked | Grime Streaks 1, Stained 0.6, Patch Size 5 m, Wetness 0.2 |

Optional on any preset: **Panel Joints 0.8 / Panel Spacing
2.4** for panelled facades, **Seed** to shift patterns per
building, **Projection Rotation** to align tie holes/panels to
an angled building. Mixes worth trying: board-formed + tie
holes + streaks (formwork wall), mossy + cracked (ruin),
polished + aggregate (terrazzo-ish floor), dark basalt + wet
(night plaza).

## Route — upload check (numbering restarts)
- [ ] 1. Creator SDK > Builder. Drop your scene in, press
  **Re-check**. Clear **Materials** (empty slots, Built-in/pink
  shaders), **VR shaders** (eye pass-through), **Reflection
  probes** (realtime flagged; Probe Blending/Box Projection),
  **Scene size** and **Android textures** items before building.
- [ ] 2. Read the scene stats against the budgets below
  (~1M triangles / 1024 MB textures warnings). This material is
  one forward draw per concrete renderer (+ shadow draw if Cast
  Shadows On); fragment coverage, not draw count, is its cost.
- [ ] 3. **Analyze bundle** (Android) for download size. Keep
  `asset.world` under **300 MB** until the 1 GiB vs 300 MB docs
  conflict resolves (see budgets).
- [ ] 4. Build, then **Upload all** signed in (Build alone does
  not upload unless Upload after building is ticked; Upload all
  can send a stale existing `asset.world` — build first).
- [ ] 5. Join the world on standalone Quest. First look: concrete
  in **both eyes** (one eye only = stereo macro problem), not pink, tile scale right at eye height, board rows/tie
  holes level, sun shadow landing on walls, polished/wet sheen
  present (probe baked).
- [ ] 6. Frame check at the worst view: most concrete filling
  both eyes, heaviest variation layers on, close to a curved/
  angled surface. If it judders, first knobs in Cost / limits,
  in order, then re-upload.
- [ ] 7. Check the Windows/desktop build too if you publish for
  it: same material, Forward+ allowed there; screen-space
  shadows (if your Windows renderer enables them) fall back to
  unshadowed concrete in this shader — stated, not a bug to
  chase in the material.

## Standalone Quest budgets (official docs, checked 16 Dec 2026)
- Scene warnings (not hard caps): **~1,000,000 triangles** and
  **~1,024 MB texture memory** for the whole space. The 2K set
  (~4–7.5 MB ASTC estimate) is small against the texture budget
  and shared by every concrete surface on Route A/C; uniquely
  baked Route B sets are what add up. No checklist measures
  fragment coverage — that is this shader's real cost.
- Android textures **≤2048 px, compressed** (uncompressed
  ≥1024 px warned). This set is exactly 2048 — at the limit;
  1024 fallback quarters memory. "1024×1024 is plenty for most
  Quest textures" per docs.
- **Strip Unused Variants** ticked; **Probe Blending** and
  **Box Projection** on in URP assets including Android
  (polished/wet sheen reads the baked reflection probe; light
  probes only as per-renderer SH ambient).
- Quest rendering: Forward, **at most 4 extra lights per object**
  beyond the main directional (this shader spends none — lamps
  never light it), **only the main directional casts shadows**,
  hard shadows, one cascade, 1024 px shadow map. Realtime
  reflection probes do not update on Quest.
- File sizes: `asset.world` **300 MB plan** (Publishing docs say
  1 GiB, Troubleshooting says 300 MB — unresolved conflict, plan
  to the lower figure), `index.html`/script **10 MB** each, other
  web files **50 MB** each.
- **No official draw-call limit found** in the docs searched.
  Each material is a separate draw; one shared concrete material
  per variation is the cheap shape.

## Performance — optimisation notes (findings first)

Target: SideQuest Creator SDK 4.0.46, Unity
6000.3.21f1, URP 17.4.0, standalone Quest assumed explicitly.
AltspaceVR only; not interchangeable with the VRChat Built-in
shader. **No frame-time gain is claimed.** If an earlier build
was measured on Quest, only a like-for-like measurement of the
same scene in the same view can support a before/after
comparison; without that baseline measurement, treat the
changes below as cost-structure notes, not a measured gain.
The three texture downloads are byte-identical to the VRChat
set.

### Findings — where the cost actually is (from the code)

- **Texture taps / projections.** Per blended triplanar axis
  (weight > 0.01): 3 base taps (albedo, ORM, normal) + 1
  anti-repeat albedo tap while Anti-repeat > 0 (default 0.65)
  + 1 detail normal tap within the 4–14 m fade while Detail > 0
  (default 0.35). Flat wall near camera at defaults: 5 taps;
  two axes 10, three axes 15, before probe and shadow samples.
  UV mode is one axis: 3 base (+1 anti-repeat, +1 detail near).
  Hybrid (Route C) pays triplanar only where you assign it.
- **Noise.** Defaults on a flat wall ≈ 52 hash evaluations/pixel
  (anti-repeat patch fbm 8/axis + pitting 4/axis + colour
  variation 16 + macro breakup 24; counts, not frame times).
  Variation layers run **per blended axis**: board/grime ≈8
  hash/axis, rough-cast ≈12, stained ≈16, spalled ≈12, moss
  ≈12 + 4 global; tie holes / panel joints / pitting are cheap
  ALU. The voronoi layers (aggregate, bush-hammered, cracked)
  are a 9-cell search, ≈27 hash/axis each before extra noise —
  stacking all three on a screen-filling curved wall is the
  worst case in this shader. Every layer is already gated on
  its amount (uniform branch, coherent across the draw): 0 =
  skipped, not multiplied by zero.
- **Normal / PBR / probe.** Whiteout triplanar normal blend per
  axis (skipped axes still contribute weight × geometric normal,
  so that blend cannot simply drop them), derivative-bump
  perturb when procedural height is non-trivial, then one main
  directional with shadow-map sample (`GetMainLight`), SH
  ambient (`SampleSH`), a simple power specular (not GGX, no
  metallic), and one baked reflection-probe sample
  (`GlossyEnvironmentReflection`; blending/box-projection/atlas
  variants add work only when the URP asset enables them).
  No additional lights, no lightmap/APV sample, no Scene
  Color/Depth or opaque-texture read.
- **Branches / variants / passes.** Amount gates are uniform
  branches; axis-weight, procedural-height and detail-fade
  branches vary per pixel but are coherent on flat architecture.
  Variants: instancing, fog, main-light shadows (3), probe
  blending/box/atlas — strip unused variants in the build.
  Passes: UniversalForward (one opaque draw per renderer,
  Cull Back, ZWrite On, Queue Geometry so front-to-back sorting
  helps early-Z; cost is fragment coverage × taps in both eyes,
  i.e. overdraw of concrete on screen), ShadowCaster only when
  Cast Shadows is on, DepthOnly only for a Windows depth
  texture (unused on Quest). No DepthNormals pass. Tangent/
  bitangent varyings are interpolated even in triplanar mode
  because UV mode is a runtime branch in the same shader;
  removing them would need a keyword variant, which was **not**
  done — converting the Triplanar toggle (or any existing
  toggle) to a keyword could break saved materials.
- **Bake vs live.** The 2K tileable set is already baked
  (albedo/normal/ORM); the variation layers, anti-repeat,
  colour variation and macro breakup are live procedural work
  per pixel per axis. Baking a finished look down (Route B UV
  mode with unique baked maps) removes the per-axis pattern and
  noise cost and drops to 3–5 taps on one axis, at the price of
  clean UVs, per-building texture memory, seams, and losing
  world-space scale/rotation. Triplanar keeps any static shape
  mapped with one shared set; hybrid spends triplanar on hero
  architecture and UV/baked on the rest. Neither is claimed
  faster on Quest without an on-device comparison of the same
  scene.

### Optimisation changes (output-identical only)

Exact-zero / early-out / reuse, default look and behaviour
preserved, all 43 properties/ranges/defaults/presets unchanged:
camera position fetched once instead of twice; triplanar
weights at the default sharpness 6 by multiplication instead
of `pow()` (other sharpness values keep the original `pow`
path); Normal Strength at/above the existing saturate clamp of
1 (the default) skips the identity lerp + renormalise; far
fade skipped inside 45% of Far Fade Distance where its mix is
exactly 0; Fresnel ^5 by multiplication; sun/shadow fetch,
specular, SH ambient and reflection-probe sample skipped only
when Sun Intensity / Specular / Ambient / Reflection Strength
is exactly 0 (all run at defaults); AO skipped only at exactly
0; ORM/moss accumulation skipped when wetness/moss are off
(their only readers); detail-normal rotation skipped when
detail is off. **No half precision added, no blanket precision
conversion, existing precision preserved** (float maths, half4
output as before). No new properties and no new toggles, so
the preview, its 3 Inspector-only texture slots, and saved
materials are untouched. Texture downloads byte-identical;
sizes and SHA-256 hashes for every file are listed on the
page.

### Gated options — what is off by default, and what is not here

There is **no single-axis toggle and no cheap-noise toggle**
in this Altspace shader, and no new toggle was added by the
optimisation changes. The gated options are the existing
amount controls, and they are **uniform branches, not shader
keywords**: no variant is compiled per layer, and saved
materials keep their values when an amount changes. The
Triplanar toggle is likewise a uniform float, not a keyword.

- **Gated, default off (amount 0):** Board-formed, Exposed
  aggregate, Bush-hammered, Rough cast, Weathered / stained,
  Grime streaks, Moss, Cracked, Spalled, Formwork tie holes,
  Panel joints and Wetness, plus Projection rotation at 0.
  At 0 (the code threshold is amount ≤ 0.001) the layer is
  skipped entirely, not multiplied by zero. Raising an amount
  is opt-in: it adds that look in both the Inspector and the
  web preview, and adds its per-blended-axis cost — the
  voronoi layers (aggregate, bush-hammered, cracked) are the
  expensive ones. Presets may turn these on; shipped defaults
  do not.
- **Gated, default on (opt out by setting 0):** Anti-repeat
  breakup 0.65, Close-up detail 0.35, Blowhole pitting 0.35
  and Large colour variation 0.4. Setting one to 0 skips its
  tap/noise and changes the look (visible repeat, softer
  close-ups, no blowholes, flatter colour). Sun Intensity,
  Specular, Ambient, Reflection Strength and AO Strength also
  skip their work only at exactly 0, and all run at defaults.

### Cheaper options — existing opt-in knobs, quality-changing

None applied for you; each changes the look and is your call
per surface: UV mode (Route B) instead of triplanar on
UV-mapped or moving geometry; Anti-repeat 0 and/or Close-up
detail 0 on background concrete (each removes its tap and its
noise); Triplanar sharpness up (fewer blended axes on
corners/curves); one voronoi layer at a time on screen-filling
surfaces; 1024 Max Size on all three textures (~quarter
memory); Cast Shadows off on concrete that need not cast;
smaller concrete coverage in both eyes. First knobs in order
are also in Cost / limits below.

**Unverified:** Unity 6000.3.21f1 compile, Altspace Builder
upload, Quest frame time, and both-eyes stereo on device have
not been tested.

## Cost / limits (stated plainly)
Opaque, one forward draw per renderer (+ shadow draw if Cast
Shadows On), concrete screen coverage × texture taps in both
eyes. Flat wall near camera at defaults: **5 taps** (3 base +
1 anti-repeat albedo + 1 detail normal); **3 taps** with
anti-repeat + detail off; diagonal/curved faces pay per extra
axis — two axes **10 taps**, three axes **15 taps** at defaults,
before the reflection-probe and shadow-map samples. UV mode:
3 base taps always (+1 anti-repeat, +1 detail near camera).
Noise at defaults on a flat wall is roughly **52 hash
evaluations/pixel** (anti-repeat patch fbm 8 + pitting 4 +
colour-variation 16 + macro breakup 24; invocation counts, not
measured frame times). Variation layers run **per blended
axis**: voronoi layers (aggregate / bush-hammered / cracked)
are a 9-cell search, ~27 hash evaluations each per axis before
their extra noise — stacking all three on a screen-filling
curved wall is the worst case in this shader. Board/grime noise
~8 hash/axis, rough-cast ~12, stained ~16, spalled ~12, moss
~12 + 4 global; tie holes/panel joints/pitting are cheap ALU.
Texture memory plainly: ~64 MiB uncompressed editor figure vs
~4–7.5 MB ASTC estimate on Quest, 1K fallback ~1–1.9 MB —
estimates, no mandated ASTC block size documented. First knobs
if Quest frame time suffers, in order: drop to **one voronoi
layer** on screen-filling surfaces, raise **Triplanar
sharpness** (fewer blended axes), **Anti-repeat 0** and/or
**Close-up detail 0** on background concrete (each gates its
tap off), smaller concrete coverage. Limits: static-only
triplanar (moving = UV mode), one directional light only, no
lightmap/APV sample, one SH ambient per renderer, Cull Back
undersides, derivative-bump relief (silhouettes do not move),
no displacement/tessellation.

## Separate pieces (not in this shader)
- Weather/wetness events (rain turning concrete wet over time),
  animated stains, or day/night tint changes are separate
  Altspace JS / Visual Scripting work, not included and
  unverified here. This shader has no runtime scripts; C# does
  not run in published worlds.
- Baked lightmaps, APV, decals and SSAO do not land on this
  material (no lightmap sample, no DepthNormals pass). Bake
  occlusion into ORM red (Route B/C) if you need it.
- Mirrors, scene cameras and browsers redraw the world; concrete
  cost multiplies there. Few, small, disable when nobody near.

## Deviations from VRChat version (stated plainly)
- **No drastic change:** no feature removed or replaced; preview
  look/controls carry over unchanged, and there is no
  Altspace-only visual difference to learn.
- Pipeline: URP Core.hlsl + Lighting.hlsl (GetMainLight with
  shadow coordinate + SampleSH + GlossyEnvironmentReflection),
  TransformObjectToWorld / TransformWorldToHClip /
  TransformObjectToWorldNormal / TransformObjectToWorldDir /
  TransformObjectToHClip / TransformWorldToShadowCoord /
  GetCameraPositionWS, CBUFFER UnityPerMaterial (40 non-texture
  properties in Properties order), half4 output (was fixed4),
  float maths (was half in places), maths/constants unchanged.
  Tags gain RenderPipeline=UniversalPipeline; Queue Geometry /
  RenderType Opaque / LOD 200 kept; Cull Back / ZWrite On
  explicit (were defaults); UniversalForward (was ForwardBase);
  FallBack "Diffuse" → FallBack Off with explicit ShadowCaster +
  DepthOnly passes; no DepthNormals pass (Windows SSAO/decals
  get no concrete normals; Quest has neither); scene fog via
  MixFog (was UNITY_APPLY_FOG).
- Lighting equivalents: sun + shadow → GetMainLight(shadowCoord)
  with _MAIN_LIGHT_SHADOWS / _CASCADE variants (guarded
  zero-sun; no _MAIN_LIGHT_SHADOWS_SCREEN variant — Windows
  screen-space shadows fall back to unshadowed), ShadeSH9 →
  SampleSH, unity_SpecCube0/DecodeHDR LOD rough×6 →
  GlossyEnvironmentReflection perceptual roughness = rough +
  blending/box-projection/atlas variants (probe magnitude may
  differ slightly — retune Reflection strength; not drastic).
  Shadow receiving and casting preserved in both versions. No
  lightmap sample in either version.
- Sampling: tex2D → SAMPLE_TEXTURE2D, UnpackNormal →
  UnpackNormalmapRGorAG (platform normal packing, Z
  reconstructed); two reversed smoothsteps (bush-hammered pit,
  tie-hole drip) rewritten identically; original bitangent
  formula kept (negative-scale UV-mode mirroring as VRChat).
- Instructions: Altspace Setup/Builder/budgets replace VRChat
  guidance; no Udon; events rerouted to JS/Visual Scripting as
  unverified separate pieces; steps updated for Unity
  6000.3.21f1. Route/preset/import values unchanged.
- Everything else — maths/constants, all 43 properties
  line-identical, 14 presets, texture set byte-identical,
  gating thresholds, triplanar/UV modes — unchanged.

## Verification status (honest)
Parity and instruction labels checked against the VRChat
shader, preview and README (Properties block line-identical,
preset values matched, texture hashes matched).
**NOT verified:** Unity 6000.3.21f1 shader compile, Altspace
Builder upload validation, in-Altspace look (incl. probe sheen
magnitude, normal unpack on Android/Windows, shadow landing),
Quest frame time and both-eyes stereo on device have not been
tested. No frame-time gain is claimed for the optimisation
changes without a like-for-like baseline measurement (see
Performance).

## First test checklist / likely errors
- [ ] 1. Console clean on import; material preview shows poured
  concrete, not pink/white. Pink = Built-in file, wrong
  pipeline, or shader error — note the first Console line.
- [ ] 2. All three texture slots filled; albedo sRGB on, normal
  Normal map type, ORM sRGB off. Washed out / too dark = sRGB
  wrong on one of them (prerequisites 7–9), click Apply.
- [ ] 3. Concrete in both eyes on Quest; pattern does not swim
  when you move your head. One eye only = stereo problem.
- [ ] 4. Tile scale at eye height: default 6 m repeat reads as
  poured concrete, not wallpaper. Too many holes = Pitting down
  (Smooth Poured/Polished already 0); repeat showing = Anti-
  repeat up towards 1, Tile Size 6 m or larger, Seed per
  building — do not shrink the tile to hide holes.
- [ ] 5. Board rows, tie holes, grime streaks level on side
  walls (triplanar) — sideways means UV mode with V not up;
  fix the unwrap. Angled building: Projection rotation.
- [ ] 6. Sun shadow lands on the concrete and moves with the
  directional light; concrete casts onto ground/props. No
  shadow = Receive/Cast Shadows off on the renderer, light
  shadows off, or Windows screen-space shadows fallback.
- [ ] 7. Polished/wet sheen present toward the sun. Flat grey =
  no baked reflection probe, probe Type not Baked, or
  Reflection Strength 0. Rebake (Route D step 2).
- [ ] 8. Close-up crispness: detail layer visible within a few
  metres, no shimmer at distance. Blurry = Tile Size too large
  for the distance or Detail 0; shimmer = mip maps off or Aniso
  below 4.
- [ ] 9. Corners/curves blend without hard seams or smearing;
  adjust Triplanar Sharpness (up = harder/cheaper, down =
  softer/pricier).
- [ ] 10. Moving object test (if any): UV mode sticks,
  triplanar swims — expected; route moving concrete to Route B.
- [ ] 11. White Concrete not blown out in sun (HDR tint);
  Dark Basalt still reads as concrete, not void. Retune Tint /
  Sun / Ambient in Unity — preview brightness is approximate.
- [ ] 12. Far facade melts into Far Colour without visible
  tiling; fog colour agrees. Mismatch = Far Colour / fog /
  Far Fade Distance retune (Route D step 5).
- [ ] 13. Worst-view frame check in headset (upload check step
  6): heaviest layers, most coverage, both eyes. Judder = one
  voronoi layer, sharpness up, anti-repeat/detail off on
  background — in that order.
- [ ] 14. Builder checklist clean: Materials, VR shaders,
  Reflection probes, Scene size, Android textures. Note any
  item that will not clear, with its exact wording.
- [ ] 15. Windows build checked if published: not pink, sheen
  and shadows as expected there (screen-space shadow fallback
  noted in upload check step 7).

## References
- AltspaceVR Creator SDK 4.0.46 / Unity 6000.3.21f1 / URP
  17.4.0, official docs checked 16 Dec 2026: altvr.app Creator
  docs + SideQuestVR/CreatorSDK GitHub Docs
  (installation/builder/publishing/rendering/performance).
- Technique: triplanar whiteout normal blend, anti-repeat
  rotated/rescaled albedo breakup + macro drift, derivative-
  bump procedural relief, gated variation layers, ORM-packed
  height for moss/wetness, far fade. Texture set generated
  tileable, reference scans CC Attribution judged against, not
  lifted; no third-party code copied.
