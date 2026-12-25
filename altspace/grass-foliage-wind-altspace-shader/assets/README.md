# Grass & Foliage Wind — AltspaceVR (URP port)

AltspaceVR port #16 of Quest/Grass Foliage Wind. Same untextured
grass blades, **one triangle each** (3 vertices: root pair + tip),
moving in the wind, with drifting cloud shadows projected across
the whole plain, plus a foliage-sway mode for existing leaf/bush
meshes. Same 32 original properties, ranges, defaults, modes and
presets, plus one opt-in Performance toggle added 17 Dec 2026
(_PerfCheapCloud, default off; 33 properties total),
rewritten for URP includes and HLSL syntax. **No GrabPass, no
Scene Color, no Scene Depth / depth texture read, no opaque
texture, no tessellation, no alpha test, no transparency, no
runtime scripts** — one opaque forward pass, no ShadowCaster
(grass casts no shadows) and no realtime shadow receiving: cloud
shadow + baked per-blade tint are the shadow system. The editor
generator that builds the blade meshes is included. 1 Unity unit
= 1 m; blade heights/widths and wind bend are in metres.

**Read this first:** three things decide whether this works.
1. **You do NOT drag the grass material onto a Unity Plane.** A
   plane has no blades; you would get a flat green plane. The
   generator (or your FBX/foliage mesh) makes the blades → grass
   material on the blades → ordinary ground underneath with your
   normal ground material.
2. **Density is baked in.** Generator blade-count sliders set the
   **maximum** blades in the mesh. Material **Grass density**
   (0–1, default 1) only thins below that maximum live — it can
   never add blades. Denser = raise the generator count and
   regenerate. Thinned blades are still submitted (fill saved,
   most vertex maths early-outs, submitted vertices remain).
3. **Lighting is main directional + ambient + cloud shadow +
   baked tint only.** Point/spot lights, lightmaps, APV and
   light/reflection probes do not affect this grass, and it
   casts/receives no realtime shadows. Match scene
   ambient/environment and Root/Tip colours to your baked ground.

**Not verified:** not compiled in Unity 6000.3.21f1, generator not
run there, not Altspace Builder upload-validated, in-Altspace
look and Quest frame time not measured (see Verification
status).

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
  pipeline shaders as pink.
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
five, in the .shader file itself, in its single UniversalForward
pass (the Builder VR-shaders check reads that file, and vertex
output in an include file is not checked). Quest opaque/depth
textures are OFF and Scene Color / Scene Depth are Windows-only;
this shader reads neither (no GrabPass, no screen textures), so
that restriction does not bite. It has **no Stencil block and
does not write passthrough stencil bit 128**. The Safe-level
15-shader `BS/Mobile/...` restriction applies to other players'
copies of custom avatars and inventory objects, **not to world
scene materials** — no BS/Mobile replacement is needed for this
world grass. (If you later put it on an inventory object or
avatar, Safe copies would need a BS/Mobile replacement and the
wind maths would be left behind.) Documented support is not the
same as this file having passed upload validation — that is
still untested (below). The generator .cs is **editor-only**
(wrapped in UNITY_EDITOR): C# does not run in published Altspace
worlds and the file is not uploaded — the generated mesh assets,
material and scene objects are what the Builder builds in.

## Files
- `GrassFoliageWindAltspaceURP.shader` — Shader
  `Altspace/Grass Foliage Wind`, Queue Geometry (opaque),
  Cull Off, ZWrite On, no Blend/ZTest statements (Unity
  defaults), LOD 100, FallBack Off, single UniversalForward
  pass, no ShadowCaster/DepthOnly (see Deviations). Put it in
  `Assets/AltspaceShaders/Grass/` (folder name is a convention;
  the shader name is what Unity uses).
- `GrassAltspacePatchGenerator.cs` — editor generator (patch /
  LOD ring set / scatter on ground mesh with exclusion zones),
  menu **Tools > Altspace Grass > Grass Patch Generator**. Put
  it in `Assets/Editor/` (the placement these instructions use;
  the file is also wrapped in UNITY_EDITOR, so it stays
  editor-only). Renamed class/menu vs the VRChat generator so
  both can live in one project.
- This README. No textures are supplied: grass mode is
  untextured; foliage texture and cloud texture are your own
  optional textures (import settings below).

## Properties (original 32 identical to VRChat version, plus 1 opt-in Performance toggle)
33 properties in 8 headers (Mode / Grass density / Colour /
Wind / Blade shape and random variation / Cloud shadows /
Distance fade / Performance opt in). The original 32 were
audited 16 Dec 2026 against GrassFoliageWindQuest.shader
(whole Properties block line-identical incl. headers then);
_PerfCheapCloud was added 17 Dec 2026, default off:
_FoliageMode 0 (off) · _UseUVHeight 0 (off) · _MeshScatterMode
0 (off, Route E only) · _MainTex (white, foliage only) ·
_GrassDensity 1 (0–1 fraction of baked blades shown) ·
_RootColor (0.05, 0.14, 0.03) · _TipColor (0.35, 0.62, 0.16) ·
_ColourVariation 0.35 (0–1) · _GradientCurve 1.4 (0.3–3) ·
_HueShift 0 (0–1 colour sweep) · _BacklightAmount 0.6 (0–2) ·
_WindDirection 35 (0–360°, 0 = +X, 90 = +Z) · _WindStrength
0.35 (0–1.5 m tip bend) · _GustSpeed 3.5 (0–12 m/s) ·
_GustScale 0.08 (0.01–1 waves/m) · _GustAmount 0.75 (0–1) ·
_BladeStiffness 0.35 (0–1) · _FlutterAmount 0.03 (0–0.2) ·
_FlutterSpeed 7 (0–20) · _BladeHeight 1 (0.2–3 scale) ·
_BladeWidth 1 (0.2–3, generator meshes) · _SizeVariation 0.3
(0–1) · _HeightVariation 0.55 (0–1) · _ThicknessVariation 0.55
(0–1, generator meshes) · _CloudSource 0 (Procedural; 1 =
Texture) · _CloudTex (white) · _CloudScale 0.035 (0.005–0.5
features/m) · _CloudSpeed 1.6 (0–10 m/s) · _CloudDarkness 0.45
(0–0.9) · _CloudCoverage 0.5 (0–1) · _FadeStart 40 (1–200 m) ·
_FadeEnd 60 (2–300 m) · _PerfCheapCloud 0 (off; opt-in
keyword toggle, on skips the second procedural-cloud octave,
changes cloud look — see Performance).

Defaults are the **Meadow Breeze** look — with one stated
exception in the preview (below). Preview mapping: the web
preview's big Grass density slider + big Colour shift slider +
24 sliders + 2 colour pickers in 6 groups (Colour 4 sliders + 2
pickers, Wind 8, Grass density 1, Blade shape & random
variation 5, Cloud shadows 4, Distance fade 2) map to Unity
properties — **26 of 33 live, 0 preview-only controls** (the two
big sliders are duplicates of Grass density / Colour shift in
the full controls, kept in sync). **7 Inspector-only
properties** have no preview control: _FoliageMode,
_UseUVHeight, _MeshScatterMode (mode toggles — preview is
always generated-blade grass), _MainTex (foliage texture),
_CloudSource + _CloudTex (preview cloud is always procedural),
_PerfCheapCloud (preview always uses the full two-octave cloud).
Preview load divergence, stated not silently fixed: **Grass
density loads at 0.125 in the preview vs shader default 1** —
the preview bakes a 270,000-blade maximum (small phones cap
lower) and density selects from it, so 0.125 ≈ 33,750 blades
shown, near the 34,000-blade default ring plain; in Unity,
density 1 = every blade your generator baked. Every other
preview default equals the shipped shader default (colour
pickers are 8-bit hex approximations — Root #0d2408 ≈ (0.051,
0.141, 0.031) vs shader (0.05, 0.14, 0.03), Tip #599e29 ≈
(0.349, 0.620, 0.161) vs (0.35, 0.62, 0.16) — used raw with no
sRGB→linear conversion, so preview tint renders
brighter/less saturated than the same numbers typed into Unity;
The preview
loads with the **Meadow Breeze** preset button marked active
(it is the preview load state; in Unity start from shipped
defaults and set Grass density 1 for the same look at your
baked count). Preset buttons first reset every control to the
preview load defaults, then apply their overrides — same as
Unity: start from shipped defaults, then apply (noting the
density exception: Dense Meadow sets density 0.95, which in
Unity thins your baked maximum to 95%). Preview is a WebGL
approximation, not a Unity URP / Quest render: fixed sun, sky /
hills / ground scenery, per-fragment colour/cloud/backlight
with fixed lighting and exponential fog (Unity: per-vertex,
main light + SH ambient, URP fog), scaled ring counts
(150k/96k/24k desktop, halved on small-screen phones; 16
preview sectors per ring vs 8/12/8 in Unity) and density as a
shuffled sector fraction rather than per-blade hash collapse;
the preview ground also shows cloud shadows and Colour shift,
which a Unity ground material does not unless it implements
them. See the preview notes on the download page.

## Why this is cheap on Quest (the "particle system" question)
The efficient trick is to treat blades **like particles but bake
them into static merged meshes**: thousands of little triangles,
one material, **one draw call per chunk** (one per patch at
default counts; over 21,845 blades splits into chunks; ring set
= 28 sector chunks at defaults, roughly half visible at once),
and **all motion in the vertex shader** — root vertices anchored
(weight 0), tip displaced most (weight 1), gusts/flutter being
that tip displacement varying across the field and per blade. No
bones, no CPU update, ever. GPU vertex cost is 3 vertices / 1
triangle per blade — the cheapest blade there is; fragment cost
is a flat colour gradient — no texture fetch (grass mode), no
alpha test, no transparency sorting. A Unity Particle System
simulates every blade on CPU each frame and billboards face the
camera, which grass should not do. Alpha-tested textured cards
pay cutout overdraw on Quest tile GPUs. GPU instancing per
blade is possible in plain Unity but adds instance-data setup
with no speed win over a merged static field. Compute/indirect
draw and geometry/tessellation are not used (poor fit / not
available to this content route). Honest trade-off: with no mid
joint the blade cannot curve — wind displaces the tip and the
straight triangle leans/pivots from its root: **tip sway, not a
curved blade**.

## Density, memory and optimisation — honest numbers
**Maximum blades are baked in; material density only thins.**
Generator: patch 500–400,000; near ring up to 300,000; mid/far
rings up to 240,000 each; mesh-scatter up to 300,000. Buttons
are shortcuts; sliders are continuous. **Plain Quest warning:**
the top of those ranges is an option, not a recommendation. A
400,000-blade patch is 400,000 triangles in 19 chunks; maxed
rings are 780,000 blades/triangles in 44 sector chunks. Either
will likely miss Quest frame rate in a real world (vertex cost
paid in both eyes) and eats most of the Altspace ~1M-triangle
scene warning budget before anything else exists. Defaults
(15k patch; 19k/12k/3k rings = 34k plain) are the Quest
starting point — go above knowingly, judge by headset frame
time. The generator window shows the same warning at high
counts.

Per blade ≈ **102 bytes** uncompressed mesh data after packing
(positions 36 + tangents 48 + vertex colour 12 + 16-bit indices
6; no normals, no UVs on flat routes; mesh-scatter adds one UV
channel ≈126 B/blade), ~66% less than a 3-triangle blade with
normals/UVs. 15k patch ≈1.5 MB / 1 draw; 34k ring plain
≈3.5 MB / 28 sector chunks; 40k hero ≈4.1 MB / 2 draws; 80k
≈8.2 MB / 4; 400k patch max ≈40.8 MB / 19; 780k rings max
≈79.6 MB / 44. Generated meshes are non-readable (no CPU copy
in RAM), bounds padded for wind. **Never tick Batching Static
on chunks** — it merges them and throws sector culling away
(non-readable meshes cannot be read for it anyway). Occludee
Static only, never Occluder. At sensible densities RAM is not
the issue; **vertex processing + fill rate every frame, in both
eyes**, is. Dense near patches are fill-bound; thinning saves
fill and most per-vertex maths for collapsed blades,
regenerating lower saves submitted vertices and memory.

Ring density falls off radially inside each ring (**1.8× ring
average at inner edge → 0.2× at outer**, eased flat at edges;
generator Radial density falloff default 1, 0 = uniform) and
blade size grows continuously with radius (×1 centre, ~×1.2 at
12 m, ×1.7 ~20 m, ~×1.9 at 30 m, ×2.8 far edge) instead of
stepping per ring, so no ring boundary shows in count, size or
slope. Defaults average ~42 / 5.1 / 0.60 blades/m² (near/mid/
far), ~76/m² at centre thinning to ~0.12/m² at the 50 m edge,
boundaries meeting (~8.4 vs 9.1/m² at 12 m; ~1.0 vs 1.1 at
30 m). Square patches stay uniform so tiled patches have no
sparse-edge seams. Beyond the far ring: ground colour only
(cloud shadow continues only if your ground material projects
it — not included).

Optimisations used: merged static chunk meshes; one-triangle
untextured blades; no alpha test/transparency; LOD rings +
radial falloff + distance fade (hash-thin then shrink, width
narrows to 40% across fade — less shimmer); hash thinning;
attribute packing (position/tangent/colour only); 16-bit
indices in spatial chunks (≤21,845 blades) with tight bounds;
colour in vertex shader, near-empty fragment (collapsed-blade
early-out, roots skip gust/flutter, analytic gusts, hue trig
skipped at zero, no per-fragment normalize/noise/discard);
variant hygiene (no lightmap/probe/additional-light keywords,
shader_feature_local modes, FallBack Off); baked tint in vertex
colour A; sector/cell frustum culling; cloud shadows in world
XZ (no shadow map).

## Random blade size, height and thickness
Generator (baked): height spread Min/Max blade height narrowed
by **Baked random height variation** (0 = mean, 1 = full
spread); thickness 0.7×–1.3× via **Baked random thickness
variation**. Material (live): **Random size variation** 0.3,
**Random height variation** 0.55, **Random thickness
variation** 0.55, per-blade hashes of vertex colour G/B
multiplying baked sizes. Defaults already break uniformity; 0
on all three shows baked sizes exactly. Thickness/width need
generator tangent data; height/size work on any mesh with
per-blade G/B randoms.

## Cloud shadows — the trilinear cloud texture technique
A soft cloud pattern projects straight down in **world XZ**,
scrolling along wind, darkening grass as shadows drift.
**Cloud source: Procedural** (default) = value-noise fbm in
shader, no texture. **Texture** = your soft greyscale texture,
red channel read, sampled in world XZ with a camera-distance
mip level and trilinear blending (soft, less shimmer at grazing
angles). Import that texture exactly: **Wrap Mode Repeat ·
Generate Mip Maps ON · Filter Mode Trilinear · sRGB (Color
Texture) OFF** (data, not colour) · **Compression None** in the
original guidance; on Android keep it ≤2048 and compressed per
Altspace rule if Builder warns (512 Max Size is plenty; ASTC
override fine — see Budgets; if compression banding shows in
the soft shadow, that is the trade to judge in headset).
**Cloud coverage** = fraction under cloud; higher = more
shadow. Alignment with a ground/wheat cloud projection is
exact only while the Performance single-octave toggle is off
and direction and values match: this shader has no
_CloudDirection of its own — drift follows _WindDirection,
with _CloudScale, _CloudSpeed, _CloudDarkness and
_CloudCoverage setting size, speed, depth and coverage. Your ground material will not show the same shadows
unless it includes the same world-XZ projection (not included).

## Foliage texture — exact Unity import settings (Route D only)
Grass mode needs no texture. For foliage sway with a leaf
texture: **Texture Type Default · sRGB (Color Texture) ON ·
Wrap Repeat · Filter Bilinear · Generate Mip Maps ON ·
Compression Normal Quality; Android Max Size ≤2048 compressed
(ASTC 6x6 override fine)**. Opaque only — this shader does no
alpha test, so use solid leaf geometry, not cutout cards.
Inspector tiling/offset on either texture slot has no effect
(as in the original).

## How it works
Vertex colour R (0 root → 1 tip) drives both the free
root-to-tip gradient (GPU interpolates it; fragment mixes Root
→ Tip through the **Gradient curve** — a gradient texture would
be strictly worse: fetch per pixel + mip shimmer) and wind
weight (tip bends most, roots planted, slight height drop as
it leans). Analytic gust bands travel along **Wind direction**
at **Gust speed**, modulated across the wind; **Flutter** adds
per-blade shiver from phase (vertex colour B). Per-blade
variation yellows/deepens some blades; **Colour shift** sweeps
the whole field through all colours (hue rotation, trig
skipped at 0); tip **backlight** glows looking toward the sun.
Distance fade hash-thins then shrinks blades into the ground
colour. Foliage mode: R is sway weight on your leaf/bush mesh,
colour is Tip-based (root 0.55×, tip 1.15×) × optional foliage
texture; density thinning, fade, blade-shape controls, Root
colour, colour variation, Gradient curve and Colour shift are
disabled there (bushes should not vanish/thin — use LODs);
wind, flutter, cloud shadow and backlight still apply.

## Setup — common prerequisites (once)
- [ ] 1. Download `GrassFoliageWindAltspaceURP.shader`,
  `GrassAltspacePatchGenerator.cs` and this README. No textures
  supplied (grass is untextured; foliage/cloud textures are
  your own, optional).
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
  or Forward+ on Windows), Graphics APIs and Linear color space —
  leave every item green/ticked before continuing. Keep **Strip
  Unused Variants** ticked (Project Settings > Graphics > URP >
  Additional Shader Stripping Settings) and keep **Probe
  Blending** and **Box Projection** enabled in the URP assets
  including the Android asset (other materials may need them;
  this grass reads no probe). On the Android renderer, Soft
  Shadows / Screen Space Ambient Occlusion / Decal features
  should be off (Quest app has hard shadows only, no
  SSAO/decals) to cut variants — Setup/Builder guidance, do not
  hand-tune beyond it.
- [ ] 6. In the Project window make a folder
  `Assets/AltspaceShaders/Grass/` and drag
  `GrassFoliageWindAltspaceURP.shader` into it. Make a folder
  `Assets/Editor/` (if the project does not already have one)
  and drag `GrassAltspacePatchGenerator.cs` into it — it is
  editor-only C# (also wrapped in UNITY_EDITOR): it runs in the
  Unity editor to build the grass mesh, and does not run in, or
  get uploaded with, the published world. Check Console
  (Window > General > Console): no shader/script errors, and
  menu **Tools > Altspace Grass > Grass Patch Generator**
  exists. If pink/errors, stop and record the exact Console
  line.
- [ ] 7. Make the grass material: right-click in
  `Assets/AltspaceShaders/Grass/` > Create > Material, name it
  e.g. `GrassField`. Select it, set Shader (top of Inspector)
  to **Altspace/Grass Foliage Wind**. Leave properties at
  defaults for now, or type in a preset from the preset list.
  Duplicate the material only when routes need different
  settings (Route D foliage and Route E mesh-scattered each
  need their own copy — their mode ticks must be OFF for flat
  grass); never modify a shared material at runtime to animate
  one field — duplicate first.
- [ ] 8. Pick the route before generating anything: **Route A**
  LOD ring plain to horizon (recommended), **Route B** single/
  tiled patch, **Route C** your own FBX blades, **Route D**
  foliage sway on leaf/bush mesh, **Route E** scatter on ground
  mesh with building holes. Remember: generator/mesh makes
  blades, material goes on blades, ground underneath keeps its
  normal material — never grass material on a Plane.
- [ ] 9. Renderer settings on every grass renderer (generator
  sets these; check FBX/foliage by hand): **Cast Shadows Off**
  (no ShadowCaster pass — grass casts nothing), **Receive
  Shadows Off** (no shadow-receiving code; cloud + baked tint
  are the system), **Light Probes Off**, **Reflection Probes
  Off**, motion vectors Off, Occludee Static only — **never
  Batching Static, never Occluder**. Keep on the Default layer
  (layers 25+ belong to the app). Grass has no collider —
  ground/buildings provide collision as normal.
- [ ] 10. Scene prerequisites: Linear colour space (Setup step
  5), a main directional light + scene ambient/environment set
  to sit with your baked ground (no main light = ambient +
  cloud only), and real metre scale (default blades
  0.35–0.75 m tall, 0.06 m wide; fade 40/60 m).

## Route A — Grass plain to the horizon (LOD ring set, recommended, numbering restarts)
- [ ] 1. Menu **Tools > Altspace Grass > Grass Patch
  Generator**. This creates the grass: **you do not select a
  Plane and put the material on it** — the generator builds
  one-triangle blades (LOD rings), material goes on that mesh,
  separate ground underneath (step 6) keeps your ground
  material.
- [ ] 2. Drag your `GrassField` material into the generator's
  **Grass material** slot.
- [ ] 3. Leave LOD ring defaults: near **12 m / 19,000**, mid
  **30 m / 12,000**, far **50 m / 3,000**, **Radial density
  falloff 1**, and blade sliders at defaults (Min/Max height
  0.35/0.75 m, width 0.06 m — ring size scales continuously
  ×1 centre to ×2.8 far edge). **Ring sliders set the maximum
  baked in; material Grass density only thins below it —
  raise counts here and regenerate to go denser.** Maxima
  300k/240k/240k (780k tris, 44 chunks) will likely miss Quest
  frame rate.
- [ ] 4. Click **Generate LOD ring set (plain to horizon)**. A
  `GrassPlain_LODRings` object appears with three ring objects,
  each holding sector chunks (8/12/8 — correct; do not merge,
  do not tick Batching Static). Mesh assets save in
  `Assets/GrassPatches`. Bright pink = material slot empty —
  drag `GrassField` onto the chunk objects (Shift-click all).
- [ ] 5. Move `GrassPlain_LODRings` so its origin is where the
  player mostly stands and Y is at ground level. Rings are
  static and centred where generated — they do not follow the
  player.
- [ ] 6. Add ground underneath: **GameObject > 3D Object >
  Plane**, scaled 200 m+, with **your normal ground material**
  coloured like the root colour — not the grass material.
  Beyond the far ring you get ground colour (cloud shadows
  continue only if your ground projects them — not included).
- [ ] 7. Select `GrassField`, check **Distance fade start 40**,
  **end 60** (defaults).
- [ ] 8. Press Play. **Grass density** (default 1) thins below
  the generated maximum live; it cannot go denser than step 3.
  Tune Wind strength / Gust amount first, then Cloud darkness
  and random variation sliders.
- [ ] 9. If it runs badly on Quest, pull LOD in first:
  regenerate far **1,500 / 40 m**, mid **7,000**, near
  **13,000**, fade **32 / 48** (34k → 21.5k blades, ~37% fewer
  triangles, near look kept).

## Route B — Single grass patch / tiled patches (numbering restarts)
- [ ] 1. Menu **Tools > Altspace Grass > Grass Patch
  Generator** (material on generated blades, ground underneath
  — never grass material on a Plane, as Route A step 1).
- [ ] 2. Patch size 10 m, set **Grass density — max blades
  baked in** (500–400,000). **15,000** is the sensible Quest
  default (45,000 vertices, 15,000 triangles, 1 draw call).
  **This sets the baked maximum; material density only thins
  below it — denser = raise here and regenerate.** Set **Baked
  random height / thickness variation** too (0 uniform, 1 full
  spread). Patches scatter uniformly (no radial falloff) so
  tiling has no sparse seams.
- [ ] 3. Drag `GrassField` into the generator's material slot.
- [ ] 4. Click **Generate grass patch** (leave **Save mesh as
  asset** ticked). Patch appears at origin; mesh asset in
  `Assets/GrassPatches`.
- [ ] 5. Move patch so its base sits on your ground (origin =
  ground level, blades grow +Y).
- [ ] 6. Duplicate (Ctrl+D) to tile. Rotate copies 90/180/270°
  and generate 2–3 seed variants so tiling does not show. Each
  patch is one draw call per chunk (one at 15k); 3×3 plain =
  9 draw calls, fine. Alternative: Unity LODGroup on tiled
  patches (15k/5k/1.5k as LOD 0/1/2, transitions 60%/25%/8%,
  Animate Cross-fading OFF — cross-fade needs shader support
  this shader does not include; distance fade softens the far
  end). Rings still recommended for a plain.
- [ ] 7. Ground plane under grass coloured like root colour
  (dark green-brown); at distance blades fade and ground
  carries colour — plain, not rug.
- [ ] 8. Press Play. Density guide (10×10 m): **5k** light/
  background, **15k** default, **40k** hero near spawn only,
  **80k–400k** limit-testing (expect Quest frame risk; judge
  by headset). Tune wind/gust/cloud, then random variation if
  blades look uniform.

## Route C — Your own scattered blades (FBX / Blender, numbering restarts)
- [ ] 1. Model each blade as **one triangle** (root pair + tip;
  no mid joint, tip sway not curve). Join/scatter into **one
  mesh object** before export — one object = one draw call.
- [ ] 2. Vertex-paint/script colours: **R = height factor**
  (0 root → 1 tip), **G = per-blade random**, **B = per-blade
  phase**, A = baked tint (1 full light). In Blender, Geometry
  Nodes storing attribute from position Z / blade height is
  the practical route for R.
- [ ] 3. Simpler alternative: **UV.y = 0 root, 1 tip** and tick
  **Use UV.y as height**. Without per-blade vertex-colour G/B
  randoms you lose per-blade colour/size variation, density
  thinning becomes all-or-nothing, and distance fade only
  shrinks blades instead of hash-thinning them out; wind/cloud
  still work. (If the mesh does carry per-blade G/B, those
  still apply — only the height source changes.)
- [ ] 4. Export FBX, drag into Assets. **Before** placing:
  click FBX in Project, Inspector **Model** tab: **Mesh
  Compression High**, **Read/Write OFF**, **Optimize Mesh
  Everything**, **Apply**, wait for reimport. Then drag into
  scene, drag `GrassField` onto blade mesh — not a plane —
  renderer Cast/Receive Shadows Off, probes Off (prereq 9).
- [ ] 5. Blade width scale / Random thickness variation need
  generator tangent data — FBX blades keep baked width.
  Blade height scale works where roots sit at local Y = 0.
  **FBX blade count is the baked maximum; material density
  only thins — denser = scatter more in Blender, re-export.**

## Route D — Foliage sway on existing leaf/bush meshes (numbering restarts)
- [ ] 1. Select bush/tree-canopy mesh. It needs vertex colour
  **R painted as sway weight**: 0 trunk/branch base (pinned),
  1 leaf tips.
- [ ] 2. Duplicate material, tick **Foliage sway mode** on the
  copy (must stay OFF for grass routes).
- [ ] 3. Optionally assign leaf texture to **Foliage texture**
  (import settings above; opaque solid geometry only, no
  alpha test/cutout cards), set **Tip colour** white if
  texture already coloured (texture × Tip colour).
- [ ] 4. Lower Wind strength (0.1–0.2), raise Blade stiffness
  (0.6+) so branches sway not fold. Flutter = leaf shiver.
- [ ] 5. Distance fade, Grass density, Blade height/width,
  random variation, Root colour, Per-blade colour variation,
  Gradient curve and Colour shift are disabled in foliage
  mode by design (colour is Tip-based, root 0.55× / tip
  1.15×). Wind, flutter, cloud shadow and Tip backlight still
  work. Use LODs for far foliage. Density is modelled leaf
  geometry — no slider adds leaves.

## Route E — Grass on your ground mesh, with holes for buildings (numbering restarts)
- [ ] 1. Prerequisites done (material exists, generator menu
  present, Console clean).
- [ ] 2. Click ground object: must have Mesh Filter + Mesh
  Renderer. Unity Terrain cannot be read — convert to mesh
  first, or use Route A/B.
- [ ] 3. Click ground model file in Project > Inspector Model
  tab > tick **Read/Write** > **Apply** (only so editor
  generator can read ground).
- [ ] 4. **Tools > Altspace Grass > Grass Patch Generator**,
  scroll to **Route E**.
- [ ] 5. Drag ground object into **Ground mesh object**. Drag
  `GrassField` into shared **Grass material** slot.
- [ ] 6. On material tick **Mesh-scattered grass** (Mode group,
  third tick). Use a duplicated material if you also have flat
  grass — tick must be OFF for flat routes.
- [ ] 7. Per building/path/pad: **Add exclusion zone**, drag
  building object into Zone slot. Circle unticked = rectangle
  from bounds (rotated buildings clear slightly bigger
  rectangle — safe). Circle only for trees/rocks/round pads.
  Never drag ground into a Zone slot — excludes everything.
- [ ] 8. Blade count: start 20,000 (baked maximum; material
  slider thins below). Visible-grass guide ~40k–80k blades
  Quest 2, ~80k–150k Quest 3 alongside everything else
  (derived estimates, not headset measurements).
- [ ] 9. Leave defaults first time: Max slope 35°, feather
  0.5 m (thins/shortens approaching building, no hard bald
  line), clearance 0.15 m, sink 0.02 m, baked slope tint 1.
  Tick ground vertex-colour tint only if you painted ground
  colours as light/shadow (white = full light).
- [ ] 10. **Generate grass on ground mesh.** `GrassOnMesh_...`
  object with 8 m cell chunks (correct — do not merge, never
  Batching Static), clear footprints, Console message with
  real placed count (below slider normal when ground
  excluded/steep/holes).
- [ ] 11. Do NOT move/rotate/scale result — baked in world
  space matched to ground/buildings. Ground/building moves =
  delete and regenerate (same seed = same field).
- [ ] 12. Check building edge: no blades inside, thinning
  over ~0.5 m outside, full grass beyond. Inside = missing/
  wrong Zone. Hard bald line = feather 0.
- [ ] 13. Play, tune wind/gust/cloud. Point lights, lightmaps
  and probes do not affect grass; match ambient + Root/Tip.
- [ ] 14. Runs badly: regenerate fewer blades first, then pull
  fade in. Never Batching Static.

## Preset values (type into the material)
Start from shipped defaults, then apply overrides; unlisted
properties keep shipped defaults. Colours as shader RGB (hex
in brackets; preview uses hex raw, Unity pickers sRGB-aware).
No preset sets mode toggles or texture slots — set those for
your route. **Density exception:** preview loads density
0.125 (of its 270k baked max on desktop, 135k on
small-screen phones); Unity shipped default is 1 (of
your baked max). Meadow Breeze below is shipped defaults;
Dense Meadow density 0.95 thins your baked max to 95% in Unity
(it does not add blades — regenerate denser for a denser field).

- **Meadow Breeze** — no overrides: shipped defaults (preview
  load state, active on load; density 1 in Unity vs 0.125 in
  preview, see above).
- **Storm Front** — Wind strength 0.95 · Gust speed 8 · Gust
  amount 1 · Gust scale 0.05 · Flutter amount 0.07 · Cloud
  shadow darkness 0.65 · Cloud coverage 0.65 · Cloud drift
  speed 4 · Blade stiffness 0.15.
- **Still Dawn** — Wind strength 0.08 · Gust speed 1.2 · Gust
  amount 0.4 · Flutter amount 0.012 · Cloud darkness 0.25 ·
  Cloud drift speed 0.5 · Tip backlight 1.4 · Gradient curve
  0.9.
- **Golden Dry** — Root colour (0.165, 0.110, 0.020)
  [#2a1c05] · Tip colour (0.788, 0.651, 0.227) [#c9a63a] ·
  Per-blade colour variation 0.5 · Gradient curve 1.1 · Wind
  strength 0.45 · Cloud darkness 0.35.
- **Cloud Shadows** — Cloud darkness 0.8 · Cloud coverage
  0.62 · Cloud scale 0.018 · Cloud drift speed 2.6 · Wind
  strength 0.3.
- **Alien Violet** — Colour shift 0.55 · Gradient curve 0.8 ·
  Tip backlight 1.1 · Cloud darkness 0.55.
- **Dense Meadow** — Grass density 0.95 (thins baked max;
  preview shows 95% of its 270k desktop / 135k small-screen
  baked max) · Random height variation 0.7 ·
  Random thickness variation 0.7 · Random size variation 0.4.
  For a genuinely denser Unity field, regenerate with higher
  generator counts instead.

## Baking — usually don't
Live grass needs **no baking**: wind/gust/flutter/cloud drift
are the point, and blade colour is already vertex-baked
gradient + tint. Baking would freeze one frame, need clean
UVs (generator blades store no UVs on the flat routes; Route
E stores only root height in uv.x), and lose motion. Bake
only the **ground** as usual (your ground material/lightmaps
are separate; grass itself reads no lightmap — match it via
ambient + Root/Tip + generator baked tint).

**Plainly: there is no bake function in this package.**
`GrassAltspacePatchGenerator.cs` is an editor generator tool,
not a bake script — it has no bake menu or button, and
neither does the shader. The only bake-down already done is
blade placement/size/tint baked into the generated mesh.
Anything below is a manual route in your own editor tools
(Blender / Unity editor), not a supplied feature.

Optional manual route — bake distant grass colour into a
ground texture (numbering restarts):
- [ ] 1. Decide the baked area first: keep live blades near
  the player (inside the distance fade / far ring) and bake
  only beyond it, or a distant static patch nobody walks
  through. Duplicate the ground material and texture first
  so the live version can be restored.
- [ ] 2. In Blender or the Unity editor (your own tools — the
  generator does not do this), give the ground mesh in the
  baked area non-overlapping UVs covering that area.
  Resolution sets the detail limit: a 2048 texture spread
  over 200 m is about 10 cm per texel, so individual blades
  will not read — only grass colour, patchiness and frozen
  cloud darkening survive. Keep Android textures at or under
  2048, compressed.
- [ ] 3. Bake or paint the static grass colour (root/tip mix,
  patch variation, and optionally one frozen cloud-shadow
  pattern) into that ground texture. This freezes one
  moment: no wind, flutter, backlight, density thinning or
  distance fade in the baked area afterwards.
- [ ] 4. Put the baked texture on the normal ground material
  (colour texture, sRGB on) — never the grass material,
  which needs blade geometry. If cloud darkening is frozen
  into the texture, do not also project live cloud shadows
  onto that same ground area, or the two will double up and
  drift apart: a frozen cloud cannot stay aligned with the
  live cloud on the grass, wheat or ground.
- [ ] 5. Remove or disable the live blade chunks only in the
  baked area. Trade-off: those sector/cell chunks, their draw
  calls and their submitted vertices go away, replaced by
  ground texture memory; you also lose sector culling
  granularity there because the ground is drawn as ground.
  Keep the near rings/sectors live so the seam sits beyond
  the fade.
- [ ] 6. Check the seam in the headset, both eyes, looking
  across the boundary: colour match, frozen-vs-live cloud
  mismatch, and the fade handing over to ground colour. If
  the seam shows, move it further out or keep that area live
  instead.

- **Static merged mesh instead?** The generator already
  produces static merged chunk meshes; freezing a wind pose
  into them would need external mesh editing, and this shader
  would still animate the result unless the material is
  replaced — a plain replacement material loses the gradient,
  cloud shadow and wind, and generator blades have no UVs for
  a textured material to map with. Keeping the live chunks is
  normally cheaper than it looks: the fragment shader is
  near-empty and the cost is submitted vertices, which
  regenerating fewer blades already controls.
- **Far-field impostor:** ground colour (+ cloud projection
  if your ground shader has it) to horizon, as Route A step 6.
**Integrated route — not implemented:** merging wind sway into
a base foliage/ground shader would keep base lighting under
the effect but needs an edited copy per base shader; this
package does not do that — replacement-material route (grass
material on blade/foliage mesh) is implemented.
**Triplanar vs UV:** neither for the blades — untextured
geometry with vertex-colour gradient; foliage mode samples
your texture by mesh UVs directly, cloud shadows project in
world XZ. Triplanar grass would be a different, costlier
shader. UVs matter only for the manual ground-texture bake
above.
**Bake-down vs procedural:** blade placement/size/tint are
baked into the mesh by the generator (that is the bake-down);
wind/cloud/colour variation stay procedural in the vertex
shader because they must move. There is no baked blade
texture to swap in.

## Route — upload check (numbering restarts)
- [ ] 1. Play-test in editor: blades visible on every intended
  chunk, wind/cloud drifting, no pink, no Console errors,
  ground underneath (not grass material on plane). (Flat Play
  cannot reveal one-eye stereo faults or Quest vertex/fill
  cost — headset check is step 6.)
- [ ] 2. Open Creator SDK > Builder (or Open Builder in
  Setup). Tabs: World / Inventory / Snippet bundles / Avatars
  — stay on World.
- [ ] 3. Sign in: Sign in opens altvr.app/link — enter the code
  shown.
- [ ] 4. Drop the .unity scene onto the drop area. Pick the
  world in the World dropdown, or Create one. Builder-created
  worlds are Private by default. Add a spawn point if the scene
  has none (GameObject > BS > Player > Spawn Point) or players
  land at origin.
- [ ] 5. Tick Upload after building if you want one press, then
  Build & upload (other buttons: Build / Upload web files /
  Upload all / Analyze bundle). Read checklist and Logs pane;
  press Re-check after fixing anything. Watch: Materials
  (empty slots, broken shaders, Built-in pipeline shaders
  pink), VR shaders (hand-written pass eye / read screen
  textures per eye), Shader stripping (Strip Unused Variants),
  Reflection probes (realtime flagged; Probe Blending/Box
  Projection), Scene size (~1M tris / 1024MB textures),
  Android textures <= 2048 compressed. First build is slow
  (platform imports + shader compilation for Vulkan/GLES3 and
  D3D11/D3D12/Vulkan); later builds use the shader cache.
  Generated grass meshes count toward scene triangles/memory
  (34k default plain is small; maxed sliders are not).
- [ ] 6. After confirmation, visit via WORLDS > MY WORLDS or
  Enter world. Check in Altspace on PC and standalone Quest,
  both eyes: routes used, wind direction, cloud shadows,
  density/fade, building holes (Route E), foliage sway
  (Route D), 30+ seconds, frame time with grass filling view
  and looking across the plain. After a re-upload, wait/rejoin
  past the ~5-minute scene cache before judging a fix.
- [ ] 7. If upload validation rejects custom shaders/materials,
  stop and record the exact message from checklist/Logs — do
  not substitute the VRChat Built-in shader.

## Standalone Quest budgets (official docs, checked 16 Dec 2026)
Source: SideQuestVR/CreatorSDK Docs/reference/performance.md,
building-in-unity/builder.md, publishing.md,
getting-started/installation.md, components/rendering.md.
- Build for Quest first. Quest: Forward rendering, max 4 extra
  lights per object, only the main directional light casts
  shadows (hard, 1 cascade, 1024), Vulkan with GLES3 fallback.
  No SSAO/decals on Quest; hard shadows only. This shader reads
  main directional (no shadow) + SH ambient only; it spends
  none of the extra-light budget and casts/receives no shadow.
- Realtime reflection probes do not update on Quest (probe
  Type: Baked). Keep Probe Blending + Box Projection on in URP
  assets including Android, or probes will not blend/
  box-project in the app even though the app has both on. This
  grass reads no probe; other materials may.
- Scene size checklist warns above ~1,000,000 triangles or
  >1,024 MB textures for the whole world — Quest budget
  ceilings, not targets. Grass triangles = blade count (34k
  default plain; 400k/780k slider maxima eat the budget).
  Generated mesh memory ~102 B/blade (126 B mesh-scatter)
  counts toward bundle/world size, not texture budget.
- Android textures >2048 warn; uncompressed >=1024 warn. Set
  Android Max Size <= 2048, compressed (no mandated ASTC block
  size documented; 1024×1024 is plenty for most Quest
  textures). Only your optional foliage/cloud textures count;
  grass mode has none.
- Strip Unused Variants: Project Settings > Graphics > URP >
  Additional Shader Stripping Settings. This shader declares
  instancing, fog and local mode variants; stripping keeps
  only combinations your materials use.
- Upload limits: docs conflict on `asset.world` — **1 GiB**
  (Publishing) vs **300 MB** (Troubleshooting). **Plan to
  300 MB** until SideQuest clarifies. index/script 10MB, other
  web files 50MB each. Maxed grass meshes (~41–80 MB
  uncompressed) count against this.
- Materials checklist flags empty slots, broken shaders and
  Built-in pipeline shaders (pink); VR shaders checklist
  checks the stereo macros. Opaque/depth textures are off on
  Quest — this shader reads neither.
- No official draw-call limit is stated in those docs. No custom-shader ban;
  custom shaders are documented. Each grass chunk is one
  forward draw (28 ring chunks at defaults, ~half visible;
  44 maxed): share one material per route, keep visible grass
  draw calls modest, never Batching Static.

## Cost / limits (vertex-heavy opaque blades — stated plainly)
Queue Geometry, RenderType Opaque, Cull Off, ZWrite On, no
Blend statement (default opaque replace) and no ZTest
statement (default depth test), LOD 100, FallBack Off, fog
applied in the fragment shader: no transparency, no sorting,
no alpha-test overdraw beyond blade overlap.
Cull Off is required (single triangles seen from both sides).
Cost inverts the usual rule: fragment is near-empty (gradient
mix + fog; foliage mode adds one texture sample), **vertex**
is the bill — 3 vertices/blade, shaded in both eyes
(single-pass instanced/multiview runs the vertex shader per
eye), colour/cloud/gust maths per vertex (collapsed blades
early-out after the density/fade hash; roots skip gust/flutter
but still pay cloud + colour; procedural cloud is two
value-noise evaluations = 8 hashes per surviving vertex,
texture cloud is one LOD sample instead). Submitted-vertex
arithmetic, before sector culling: default 34k-blade plain =
102k vertices per eye (204k vertex invocations/frame both
eyes if every chunk were visible; sector culling roughly
halves that in a typical view, ~51k/eye); 15k patch = 45k/eye;
400k patch max = 1.2M/eye; 780k maxed rings = 2.34M/eye.
Those are invocation counts, not measured frame times —
Quest frame time is unverified. Dense near grass is also
fill-bound (many small triangles overlapping). **Gating:**
density/fade collapse, foliage mode skips density/fade/shape/
colour-variation/hue/gradient, hue trig skipped at 0, cloud
texture only in Texture source, exact-zero uniform branches
(cloud/wind/flutter/gust/variation/backlight/shape hashes at
exactly 0), and the opt-in keyword toggle _PerfCheapCloud
(default off; on skips the second procedural-cloud octave and
changes the cloud look) — GPU branches gate per wavefront/
tile, not per vertex. Discipline, in order:
regenerate fewer blades (only real vertex/memory saving);
pull fade/ring radii in; material density thinning for fill
and collapsed-blade maths (submitted vertices remain);
smaller near coverage. Limits, plainly: tip sway not curved
bend (one triangle); no realtime shadow cast/receive (cloud +
baked tint only — building shadows will not fall on grass
unless baked tint/exclusion feather fakes it); point/spot/
lightmap/probe do not light it (match ambient/Root/Tip);
ground does not get cloud shadows from this shader; density
slider cannot add blades; width/thickness controls need
generator tangents; UV.y route loses variation/thinning;
rings/scatter are static (do not follow player); gusts/cloud
are per-client clock (not synced); distant blades can shimmer
(width-shrink + fade mitigate, not eliminate); Windows depth
texture contains no grass (no DepthOnly — SSAO/decals miss it,
Quest has neither). Forward rendering on Quest per SDK Setup.
Test in the Quest headset, both eyes, grass filling the view.

## Performance (optimisation pass, 17 Dec 2026 — findings first)

Earlier version: before the 17 Dec 2026 optimisation pass
the shader was GrassFoliageWindAltspaceURP.shader 22,692
bytes, SHA-256
50589c9db048c4cc49dab2bbc30963ae05b28ff5ff97a8d00494763f90915c05;
the generator was unchanged by that pass (43,870 bytes,
SHA-256
413b70676de3f77078c6aa132e2f18261a7995f90f9e9fc6371587e9233ab5fa).
If comparing results between versions, quote the SHA-256 of
the shader actually tested — results for one file do not
automatically transfer to another. No frame-time gain is
claimed; nothing here was measured on Quest.

Findings, from the code, in cost order:

1. **Geometry / vertex count is the bill.** One triangle per
   blade, 3 unshared vertices, shaded per eye (stereo). Default
   LOD-ring plain: 19,000 + 12,000 + 3,000 = 34,000 blades =
   34,000 triangles / 102,000 submitted vertices per eye before
   sector culling, in 28 chunks (near 8 / mid 12 / far 8 sectors;
   roughly half culled in a typical view — an estimate, not a
   measurement). Square patch default 15,000 blades (45,000
   vertices/eye); mesh-scatter default 20,000 (60,000/eye).
   Generator maxima are far heavier (400k patch; 780k maxed
   rings) and are not Quest-realistic whole-world counts.
2. **Vertex maths per surviving vertex.** Grass mode transforms
   object→world twice (once for camera distance/fade, once after
   shaping), a distance() for fade, three shape hashes, colour
   variation, main-light + SH ambient (uniform values, still
   evaluated per vertex), backlight normalize, and cloud shadow.
   Wind gust/flutter (two nested sines + flutter sine) runs only
   on the tip vertex — the two root vertices skip it. Procedural
   cloud is the largest single block: two value-noise evaluations
   = 8 hash21 calls per surviving vertex, roots included, both
   eyes; its world-XZ maths is deliberately aligned with the
   Textured Grass Ground / Wheat cloud projection and was not
   changed. Texture cloud is one LOD sample instead. Hue trig is
   already skipped at the default 0. Collapsed blades (density
   thinning / distance fade) already early-out before
   gust/cloud/colour, but their vertices are still submitted.
3. **Fragment is near-empty.** Opaque, Cull Off (required —
   single triangles seen from both sides), ZWrite On, no alpha
   test, no cutout, no transparency, no discard: gradient mix +
   fog only (foliage mode adds one texture sample). Overdraw is
   blade overlap only, worst in dense near grass filling the
   view, in both eyes. There is no per-blade sorting.
4. **Generator: editor vs runtime.** The generator is editor-only
   C#; it does not run in or upload with the published world —
   generated meshes, material and scene objects do. The "LOD
   rings" are static distance rings baked at generation, not
   Unity LODGroup switching. Sector/8 m-cell chunks give frustum
   culling (bounds padded for wind displacement); chunks cap at
   21,845 blades (65,535 vertices, 16-bit indices), meshes are
   non-readable, renderers Occludee Static only — never Batching
   Static, which would merge chunks and throw culling away.
   Material density only thins below the baked maximum;
   regenerating fewer blades is the only way to cut submitted
   vertices.
5. **URP passes.** One UniversalForward pass; no ShadowCaster, no
   DepthOnly (a second vertex pass would double the main cost),
   no Scene Color / Scene Depth dependence, no additional-light /
   lightmap / probe keywords. Fog + instancing variants stay;
   mode toggles are shader_feature_local so only used
   combinations compile; CBUFFER UnityPerMaterial keeps SRP
   Batcher compatibility. Stereo macros are in the vertex and
   fragment stages.

Applied in this pass (default look/behaviour, all original
properties/ranges/defaults/presets unchanged):

- Exact-zero early-outs, output-identical: Cloud shadow darkness
  0 skips the cloud noise/texture work (factor is exactly 1);
  Wind strength 0 skips gust waves, Flutter amount 0 skips the
  flutter sine, Gust amount 0 skips gust waves (gust exactly 1);
  Per-blade colour variation 0 skips the variation multiply
  (exactly 1); Tip backlight 0 skips the per-vertex normalize;
  each random size/height/thickness variation at 0 skips its
  hash. None of these exact-zero gates trigger at shipped
  defaults (the hue-shift trig skip at the default Colour
  shift 0 is pre-existing); they apply only where a preset or
  a material value sets that exact zero. These gates are
  uniform-value branches in the shader code, not keywords —
  nothing extra is saved on the material.
- Reuse/deferral, output-identical: wind-direction cos/sin and
  flutter phase are computed after the density/fade early-out,
  so collapsed blades no longer pay them; the wind perpendicular
  is computed once and reused; the fragment gradient computes
  only the curve side the uniform selects.
- One opt-in Performance toggle, default off: **Performance:
  single-octave cloud shadow** (_PerfCheapCloud, Inspector-
  only; preview always shows the full two-octave cloud, so the
  preview cannot show the on look). Off = two octaves, 8
  hashes per surviving vertex, nothing skipped. On = second
  octave skipped, one octave (4 hashes per vertex). This
  **changes the cloud pattern/coverage look** and breaks exact
  cloud alignment with Textured Grass Ground/Wheat while on;
  Texture cloud source is unaffected. It is a keyword toggle
  (_PERF_CHEAP_CLOUD, shader_feature_local_vertex), so the
  state is saved per material copy; a material saved before
  this property existed loads with it off, keeping the full
  cloud. Alignment also needs matching direction/values:
  there is no _CloudDirection here — drift follows
  _WindDirection with _CloudScale / _CloudSpeed /
  _CloudDarkness / _CloudCoverage.
- No half precision added and no blanket precision conversion;
  existing float/half declarations are preserved. The generator
  download is unchanged in that pass (same size and SHA-256
  as the earlier version). New shader:
  26,241 bytes, SHA-256
  f18aec5ffae4c979ac5c81a5c83d0f45e4d99b06e064f5d97bb76a889125b1e9
  (README/page hashes are listed on the download page).

Unverified: Unity 6000.3.21f1 compile, generator execution,
Altspace Builder upload, Quest frame time, and both-eyes stereo
in headset.

## Separate pieces (not in this shader)
A shader is only the surface. None of the following is included
or promised; each is separate work, and C# scripts / Udon do
not run in published Altspace worlds (world JavaScript or
Visual Scripting are the documented routes — all unverified
here, keep them out of the first test):
- **Ground cloud shadows:** same world-XZ projection in your
  ground material, so shadows continue beyond the blades.
- **Player/vehicle grass interaction:** blades bending away
  from feet/wheels needs a position feed into the shader
  (JS/Visual Scripting driving material properties is
  unverified; never drive a shared material).
- **Animated wind events:** driving Wind strength/Gust amount
  from world JavaScript / Visual Scripting is unverified.
- **Mowing / growing / seasonal colour events:** material or
  mesh swaps via world logic, not the shader.
- **Integrated wind inside a base foliage shader:** not
  implemented (see Baking); replacement-material route only.
- **Mirror handling:** a full mirror doubles rendering and
  sector culling does not work in reflections. Mirror off by
  default/toggle, or grass chunks on their own layer excluded
  from the mirror's Reflect Layers — scene setup, not shader.

## Deviations from VRChat version (stated plainly)
- Pipeline: URP Core.hlsl + Lighting.hlsl (GetMainLight with
  no shadow coordinate, SampleSH), TransformObjectToWorld /
  TransformWorldToHClip, GetCameraPositionWS, CBUFFER
  UnityPerMaterial (31 properties in Properties order;
  _MainTex/_CloudTex as TEXTURE2D/SAMPLER with no _ST in
  CBUFFER — Inspector tiling/offset ignored as original),
  half4 output (was fixed4), maths/constants unchanged. Tags
  gain RenderPipeline=UniversalPipeline; Cull Off/ZWrite On/
  LOD 100 kept. FallBack Off kept. Single UniversalForward
  pass; **no ShadowCaster and no DepthOnly added** (original
  had neither): grass casts no shadows even if Cast Shadows
  is ticked, and the Windows depth texture contains no grass
  (SSAO/decals miss it; Quest opaque/depth OFF, neither
  exists there) — a second vertex pass would double the
  vertex cost this design exists to avoid.
- Lighting: SampleSH(float3(0,1,0)) replaces unity_AmbientSky
  (up-vector ambient, closest equivalent; exact ambient tint
  may differ slightly from Built-in — retune Root/Tip/ambient
  in Play if needed); main-light colour/direction replace
  _LightColor0/_WorldSpaceLightPos0, guarded zero-sun with no
  main light. No shadow receiving, additional lights, lightmap/
  APV/probes not read, matching original. Fog MixFog/
  ComputeFogFactor replaces UNITY_APPLY_FOG. Cloud texture
  SAMPLE_TEXTURE2D_LOD replaces tex2Dlod; foliage texture
  SAMPLE_TEXTURE2D replaces tex2D.
- Generator: renamed class `GrassAltspacePatchGenerator`,
  menu Tools > Altspace Grass > Grass Patch Generator, window
  title and material-slot label updated to Altspace shader,
  UNITY_EDITOR-wrapped (instructions place it in
  Assets/Editor/), VRChat ~250k-triangle guidance in two help boxes
  replaced with Altspace ~1M scene-warning + both-eyes vertex
  caution. Mesh contract, routes, counts, defaults, chunking,
  renderer defaults and all generation maths unchanged.
- Instructions: no Udon; wind/interaction events rerouted to
  JS/Visual Scripting as unverified separate pieces; texture
  Android budgets stated; VRChat whole-world ~250k guidance
  replaced with Altspace budgets above (comfortable visible
  grass estimates kept, labelled estimates). Steps updated
  for Unity 6000.3.21f1.
- Maths, constants, original 32 properties, modes, presets, gating
  thresholds (density/fade collapse, foliage disables, hue
  skip), opaque single-pass design unchanged. No drastic
  Altspace visual change to reflect in the preview (ambient
  source change is a tint retune, not a look redesign).

## Verification status (honest)
- Property/preset parity audited against
  GrassFoliageWindQuest.shader, its README/generator and the
  preview controls (big density + big colour-shift duplicates
  + 24 sliders + 2 colour pickers = 26 of 33 live, 0
  preview-only controls, 7 Inspector-only properties, density
  load 0.125 vs shader 1 stated, Meadow Breeze active on
  load), 16 Dec 2026, plus _PerfCheapCloud added 17 Dec 2026
  (Inspector-only, default off). 31 properties declared in
  the CBUFFER in order plus 2 textures;
  vertex/fragment maths constants checked against the
  original; generator diff limited to header/class/menu/labels/
  budget wording (generation logic unchanged).
- Instruction labels checked against Creator SDK docs listed
  above, 16 Dec 2026.
- NOT verified: Unity 6000.3.21f1 shader compile, generator
  run, Altspace Builder upload validation, in-Altspace look,
  Quest frame time.

## First test checklist / likely errors
- [ ] Pink: wrong pipeline (Built-in project / VRChat file),
  shader compile error, or generator material slot empty;
  copy the exact Console line / assign GrassField to chunks.
- [ ] Flat green plane, no blades: grass material on a Plane.
  Material goes on generated/FBX/foliage blades; plane keeps
  ground material (prereq 8).
- [ ] Density slider will not go denser: it only thins below
  baked maximum. Raise generator count, regenerate.
- [ ] No Quest menu / generator missing: file not in Assets,
  or Console script errors. Menu is Tools > Altspace Grass >
  Grass Patch Generator; check Console first.
- [ ] Floating/sunk grass: move generated object Y to ground
  (Route A/B); Route E result must not be moved — regenerate.
- [ ] Grass inside building / hard bald line (Route E):
  missing/wrong exclusion Zone / feather 0 (Route E step 12).
- [ ] Whole field thins/vanishes at once: UV.y route without
  per-blade G/B randoms (all-or-nothing hash), or Grass
  density near 0, or fade end closer than you stand.
- [ ] Blades uniform / width controls do nothing: random
  variation at 0, or FBX mesh without generator tangents
  (width/thickness need them; Route C step 5).
- [ ] Foliage bushes vanish/thin or grass will not fade:
  Foliage sway mode tick on wrong material copy. Duplicate
  per route (prereq 7).
- [ ] Mesh-scattered height wrong / flat grass stretched:
  Mesh-scattered grass tick mismatch (Route E only, own
  material copy).
- [ ] Cloud shadows missing/shimmering/wrong scale: Cloud
  source, scale/coverage/darkness; texture source needs
  Repeat + mips + Trilinear + sRGB OFF. Ground will not show
  them without its own projection (separate piece).
- [ ] Grass too dark/bright vs baked ground: ambient/
  environment + Root/Tip retune; point/spot/lightmap/probe
  do not light it by design. Building shadow not on grass:
  no realtime receiving — baked tint/feather only.
- [ ] Tips pop at screen edge in wind: bounds padding too
  small for extreme Wind strength/Blade height — raise
  Bounds padding in generator, regenerate.
- [ ] Frame time spikes looking across plain: vertex + fill,
  both eyes. Regenerate fewer blades first, then fade/rings
  in (Route A step 9); density thinning saves fill and most
  per-vertex maths, not submitted vertices.
  Mirror on = double render; exclude grass layer or toggle
  mirror off.
- [ ] Builder Materials/VR shaders fail: stereo macros are in
  the .shader file (single pass); empty material slots and
  Built-in shaders are flagged. Record exact checklist/Logs
  message.
- [ ] Passthrough hole wrong / Safe warning: shader writes no
  stencil bit 128; Safe BS/Mobile applies to avatars/
  inventory, not this world material.
- [ ] Upload size fail: keep asset.world under 300 MB (docs
  conflict 1 GiB vs 300 MB); maxed grass meshes are tens of
  MB. One eye only: stereo macros are in the .shader file;
  record Builder VR-shaders message; check in headset, not
  Play mode. Pink on one platform only: missing graphics-API
  variants — Setup Graphics APIs fix, rebuild. Old version
  after re-upload: ~5-minute scene cache; wait and rejoin
  before judging.

## References
- Technique: merged one-triangle-per-blade static chunk meshes
  with vertex-shader wind (analytic gust bands + per-blade
  flutter), vertex-colour root-to-tip gradient + baked tint,
  hash density thinning / distance fade, LOD rings with radial
  density falloff and continuous blade-size growth, sector/cell
  frustum culling, world-XZ procedural/trilinear-texture cloud
  shadow projection, foliage sway-weight mode, implemented for
  this shader series; no third-party code copied. Preview sky,
  sun, hills and ground are procedural preview scenery — in
  Unity the material goes on generated/FBX/foliage blades over
  your own ground.
