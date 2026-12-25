# Ground Fog — AltspaceVR (URP port)

AltspaceVR port #17 of Quest/GroundFog. One shader, two modes.
**Volume**: low-lying fog hugging the floor inside a placed volume —
drifting mist for graveyards, swamps, caves, dawn scenes.
**Seamless Floor**: floor fog dissolving seamlessly into the floor —
no hard clip or sharp edge at the intersection, thickest at floor
level thinning with height, world-space height falloff, soft alpha
fade at the floor. No full-screen fog pass either way. Same 22
properties, ranges, defaults, modes and presets, rewritten for URP
includes and HLSL syntax. **No GrabPass, no Scene Color, no Scene
Depth / depth texture read, no opaque texture, no textures at all,
no runtime scripts** — one transparent draw call per volume.
1 Unity unit = 1 m; heights, fades and drift speed are in metres.

**Read this first:** three things decide whether this works.
1. **The material goes on a scaled Cube, and the cube IS the fog
   volume.** Density is thickest at the cube's bottom face, so sink
   the bottom ~0.1 m **below** the floor (Volume mode) or straddle
   the floor and set **Floor level Y** exactly (Seamless Floor).
   Fog on a Plane, or a bottom face sitting on the floor, gives a
   hard line or nothing — routes below give exact numbers.
2. **There are NO Light Volumes in AltspaceVR.** VRC Light Volumes
   (`red.sim.lightvolumes`) is a VRChat package; it does not exist
   here and this shader does not include it. The VRChat **Use Light
   Volumes / Light Volume strength** controls are replaced by
   **Use ambient tint / Ambient tint strength** (Route E): off
   (default) = the original fixed fog colour, identical to VRChat
   with Light Volumes off; on = fog colour multiplied by the scene
   SH ambient, uniform across the whole volume. What you lose: the
   tint no longer varies across the volume or room-to-room inside
   one volume — use separate volumes/materials per room. Do not
   look for a package to install; there isn't one.
3. **Cost is transparent overdraw, stated plainly.** Faces draw
   with Cull Off (fog still works when a player walks inside), so
   up to two layers of fragments cover the screen area the cube
   occupies, each running the step loop, in both eyes. Keep the
   volume no bigger than the area needing fog; keep **Quality
   steps 8** on Quest unless the volume is small on screen. A
   whole-screen volume at Steps 16 is the expensive case.

**Not verified:** not compiled in Unity 6000.3.21f1, not Altspace
Builder upload-validated, in-Altspace look, both-eyes stereo and
Quest frame time not measured (see Verification status).

## Target workflow (checked 16 Dec 2026)
- Relaunched AltspaceVR Creator SDK **4.0.46** (SideQuest package
  registry, published 13 Dec 2026; deep-research recheck 16 Dec
  2026 against official altvr.app docs + SideQuestVR/CreatorSDK
  docs). GitHub main/docs may lag (4.0.44/4.0.45 wording) —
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
  pipeline shaders as pink. The VRChat Light Volumes package also
  does not come across (see Read this first, point 2).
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
that restriction does not bite — the price is no depth fade where
objects poke through the fog (see Cost / limits). It has **no
Stencil block and does not write passthrough stencil bit 128**.
The Safe-level 15-shader `BS/Mobile/...` restriction applies to
other players' copies of custom avatars and inventory objects,
**not to world scene materials** — no BS/Mobile replacement is
needed for this world fog. (If you later put it on an inventory
object or avatar, Safe copies would need a BS/Mobile replacement
and the fog maths would be left behind.) Documented support is
not the same as this file having passed upload validation — that
is still untested (below). No C# is included or needed: the cube,
material and scene objects are what the Builder builds in.

## Files
- `GroundFogAltspaceURP.shader` — Shader `Altspace/Ground Fog`,
  Queue Transparent, Blend SrcAlpha OneMinusSrcAlpha, ZWrite Off,
  ZTest LEqual, Cull Off, single UniversalForward pass, no
  ShadowCaster/DepthOnly (see Deviations).
- This README. No textures are supplied or needed: the fog is
  procedural (value noise in shader) and untextured.

## Properties (20 identical to VRChat version; last two replaced)
22 properties, audited 16 Dec 2026 against GroundFogQuest.shader:
the first 20 Properties lines are identical (name/label/range/
default, no headers in either version); the last two are renamed/
repurposed because Light Volumes do not exist in AltspaceVR
(_UseLightVolumes → _UseAmbientTint, _LightVolumeStrength →
_AmbientTintStrength, same ranges/defaults/off-by-default):
_Mode 0 Volume (1 = Seamless Floor) · _FloorLevel 0 (world Y,
Seamless Floor only) · _FloorFade 0.18 (0.01–1 m, Seamless Floor
only) · _FogColor (0.62, 0.68, 0.78) · _ColourShift 0 (0–1 hue
sweep) · _Density 0.55 (0–2) · _Height 0.9 (0.1–4 m falloff) ·
_Softness 0.6 (0–1 top softness) · _EdgeFade 2.5 (0–6 m side
fade) · _NoiseScale 0.16 (0.02–1.5) · _NoiseAmount 0.65 (0–1
patchiness) · _DriftDirection 40 (0–360°, 0 = +X, 90 = +Z) ·
_DriftSpeed 0.12 (0–1.5 m/s) · _BillowSpeed 0.25 (0–1) ·
_Brightness 1 (0–2) · _GlowColor (0.85, 0.9, 1) · _GlowAmount
0.35 (0–1) · _MaxAlpha 0.96 (0.1–1) · _Steps 8 (4–16) ·
_PerformanceMode 0 (off; on caps steps at 6, single-octave
noise) · _UseAmbientTint 0 (off; replaces VRChat Use Light
Volumes) · _AmbientTintStrength 1 (0–2; replaces Light Volume
strength).

Defaults are the **Graveyard** look. Preview mapping: the web
preview's big Colour-shift slider + 17 sliders + 2 colour pickers
in 5 groups (Mode & floor 3, Fog body 6, Banks & drift 5, Colour
& quality 2 sliders + 2 pickers, Performance & ambient tint 1) +
2 mode buttons (Volume / Seamless Floor) + 2 toggle buttons
(Performance mode, Ambient tint) map to Unity properties — **all
22 of 22 live, 0 Inspector-only**. **1 viewer-only control**:
Volume height = cube Scale Y (1–6 m, loads 3) is scene geometry,
not a material property — in Unity it is the cube's Transform
Scale Y (routes give values). Preview load state = shipped
shader defaults exactly (Graveyard preset button marked active
on load), with colour pickers as 8-bit hex approximations — Fog
#9eafc7 ≈ (0.620, 0.686, 0.780) vs shader (0.62, 0.68, 0.78),
Glow #d9e6f5 ≈ (0.851, 0.902, 0.961) vs shader (0.85, 0.9, 1.0),
used raw with no sRGB→linear conversion, so preview tint renders
brighter/less saturated than the same numbers typed into Unity;
state that, do not silently "fix" either side. Preset buttons
apply their overrides and reset Colour shift / Performance mode /
Ambient tint / Ambient tint strength to load values; they do
**not** reset Floor level Y (it stays where you put it — in Unity
set it for your floor, presets never touch it) and each preset
also recolours the preview scenery (sky/moon/ground), which is
not part of the download. **Drastic Altspace change reflected in
the preview:** the VRChat preview's Light Volumes toggle showed a
spatial blue-to-warm tint gradient across the volume; the
Altspace preview's Ambient tint toggle shows a **uniform** scene-
ambient tint with no variation across the volume, because that is
what the Altspace shader does. Preview is a WebGL approximation,
not a Unity URP / Quest render: fixed moon/sky/tombstone scenery,
preview step count hard-coded (20 desktop / 14 phone / 10 weak
GPU, Performance mode caps preview at 8 — the Quality steps
slider records the Unity value, it does not change preview
stepping; Unity Performance mode caps at 6); see the page spec
for the full list.

## How it works
For each pixel the shader works out how far the view ray travels
inside the cube (slab intersection in object space) and integrates
fog density along that path in Quality steps (default 8,
adjustable 4–16): exponential height falloff from the floor line,
a soft fade before the top face (Volume) or by height alone
(Seamless Floor, no ceiling plane at all), a side edge fade in
metres, the Seamless Floor dissolve over the last FloorFade
metres above the floor, and two octaves of drifting noise eroding
density into banks and clearings (one octave in Performance
mode). Upper fog blends toward Top glow colour; Colour shift
sweeps both colours through all hues together. Per-pixel jitter
hides step banding; an upper-bound alpha test skips the loop
where fog cannot be visible; the exponential is one exp() per
fragment then a multiply per step. Cull Off draws front and back
faces; each layer carries alpha split so two layers compose back
to the integrated alpha, and one layer (camera inside, or an
object occluding the far face) reads slightly thinner, naturally.
Drift/billow run off each client's own clock — players do not
see banks in exactly the same place at the same moment. Normal
for shader fog; do not build gameplay on it.

## Baking / triplanar vs UV — neither applies
Live fog needs **no baking**: drift, billow and height falloff
are the point, and there is no surface to bake onto — the volume
is empty space inside a cube. Baking a fog texture onto the floor
would be a different, static effect (a ground material choice,
not this shader). **Triplanar vs UV:** neither — no texture is
sampled and no UVs are read; noise is procedural in world XZ with
a height shear, so badly-UV'd or un-UV'd geometry does not matter
(the cube's own UVs are ignored). **Bake-down vs procedural:**
fully procedural, nothing to swap in; the only baked inputs it
can optionally read are scene ambient / baked light probes via
the ambient tint (Route E), and even then only as one uniform
tint per volume. **Integrated route — not implemented:** merging
this height-fog integration into a base ground/object shader
would fog every surface by height, but needs an edited copy per
base shader; this package deliberately does not do that — the
placed-volume route (material on a cube) is implemented.

**Bake-down alternative (manual/external, not equivalent):** this
shader has no bake-down mode and the download includes **no bake
script or tool**. The volume cannot be baked equivalently — it is
empty space, not a surface. The only alternative is painting or
baking a fog-coloured tint and soft patches into the ground's
albedo texture or lightmap by hand, then removing the live volume
there. Lost: height falloff above the ground (object bases, walls
and players get no fog around them), parallax and thickening when
walking inside, drift/billow, top glow, the Seamless Floor
floor-intersection dissolve, and response to ambient-tint changes.
What remains is a static pale patch that reads as mist only from a
distance at grazing angles. Baking light probes for Route E is
separate — that bakes lighting input for the live volume.
- [ ] Decide per area: live volume where players walk through fog
  or see it against objects; baked tint only for distant,
  never-entered ground.
- [ ] Check ground UVs: albedo baking needs usable non-overlapping
  UVs at enough texel density for soft patches; lightmap baking
  needs clean UV2 with padding, and lightmap resolution decides
  softness (low resolution = blocky edges, seam bleed). A single
  small tiling texture has nowhere to bake area-specific tint —
  use an overlay/decal texture or keep the live volume.
- [ ] Paint/bake externally (image editor, Blender, lightmapping):
  soft low-contrast patches in the fog colour, feathered, stronger
  in dips, fading where live fog would thin. Keep contrast lower
  than live fog — a baked patch cannot thin with viewing angle.
- [ ] Apply as an ordinary ground material (baked albedo/lightmap
  on the existing ground shader); no fog cube, no transparent
  overdraw for that area — that saving is the trade.
- [ ] Compare in headset, both eyes, player height and closest
  reachable point: if it reads as paint, shows texel steps/seams,
  or objects in it look unfogged, reduce tint or restore a smaller
  live volume (or Performance mode) instead.
- [ ] Only then remove/disable the fog cube for that area; keep the
  setup documented so live fog can be restored. Re-bake if ground
  layout, lighting or fog colour changes.

## Setup — common prerequisites (once)
- [ ] 1. Download `GroundFogAltspaceURP.shader` and this README.
  No textures, no generator, no package to install — in
  particular do **not** look for VRC Light Volumes; it is
  VRChat-only and not used here (Route E is the fallback).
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
  this fog reads probes only via the optional ambient tint). On
  the Android renderer, Soft Shadows / Screen Space Ambient
  Occlusion / Decal features should be off (Quest app has hard
  shadows only, no SSAO/decals) to cut variants — Setup/Builder
  guidance, do not hand-tune beyond it.
- [ ] 6. In the Project window make a folder
  `Assets/AltspaceShaders/GroundFog/` and drag
  `GroundFogAltspaceURP.shader` into it. Check Console (Window >
  General > Console): no shader errors. If pink/errors, stop and
  note the exact Console line before changing anything.
- [ ] 7. Make the fog material: right-click in
  `Assets/AltspaceShaders/GroundFog/` > Create > Material, name
  it e.g. `GroundFog`. Select it, set Shader (top of Inspector)
  to **Altspace/Ground Fog**. Leave properties at defaults for
  now, or type in a preset from the preset list. Duplicate the
  material whenever routes/rooms need different settings (Route D
  Seamless Floor and per-room ambient tints each need their own
  copy); never modify a shared material at runtime to animate one
  volume — duplicate first.
- [ ] 8. Pick the route: **Route A** graveyard/swamp ground mist,
  **Route B** cave/corridor mist, **Route C** dawn field/lake
  mist, **Route D** seamless floor fog (whole-map layer),
  **Route E** ambient tint (optional, replaces VRChat Light
  Volumes). Remember: material on a scaled **Cube**, bottom sunk
  below the floor — never fog material on a Plane.
- [ ] 9. Renderer settings on every fog cube: delete its Box
  Collider (players must not collide with fog), **Cast Shadows
  Off** (no ShadowCaster pass — fog casts nothing, and must never
  cast a cube shadow), **Receive Shadows Off**, motion vectors
  Off, **never Batching Static, never Occluder** (Occludee
  Static only if you must). **Light Probes**: Off for fixed
  colour / scene-ambient tint; **Blend Probes** only for Route E
  baked-probe tint (probe at cube centre — one tint per volume).
  **Reflection Probes Off**. Keep on the Default layer (layers
  25+ belong to the app).
- [ ] 10. Scene prerequisites: Linear colour space (Setup step
  5), real metre scale (routes assume a floor at Y 0 — adjust
  positions/Floor level Y to your floor), and scene
  ambient/environment set to sit with your baked world if you
  plan to use the ambient tint (Route E). No main light is
  required by this shader; lamps do not light the fog.

## Route A — Graveyard / swamp ground mist (big flat volume, numbering restarts)
- [ ] 1. Hierarchy → right-click → 3D Object → Cube. Name it
  `FogVolume`.
- [ ] 2. Delete its Box Collider (Inspector → Box Collider → ⋮ →
  Remove Component) so players don't collide with fog. You
  should see the collider gone.
- [ ] 3. Drag the `GroundFog` material onto the cube. It turns
  pale blue-grey and semi-transparent. If it stays solid white,
  the material didn't apply; if pink, see first-test checklist.
- [ ] 4. Set Scale to cover the area, e.g. X 24, Y 3, Z 24. Y is
  the fog ceiling (preview Volume height slider = this number).
- [ ] 5. Position it so the bottom face sits ~0.1 m **below** the
  floor: floor at Y 0, scale Y 3 → Position Y 1.4. Fog is
  thickest at the bottom face, so it must start under the floor,
  not on it.
- [ ] 6. Turn off shadows/probes: Mesh Renderer → Cast Shadows
  **Off**, Receive Shadows **Off**, Light Probes **Off**,
  Reflection Probes **Off** (prereq 9).
- [ ] 7. Press Play. You should see mist pooling around objects,
  thinning upward, drifting slowly, no visible box edges. Walk
  into it — it should thicken around you, not vanish.
- [ ] 8. Tune: Density for thickness, Height falloff for how low
  it hugs, Side edge fade ≈ 10% of the volume width so sides
  dissolve. Keep Quality steps 8 on Quest.

## Route B — Cave / corridor mist (long low volume, numbering restarts)
- [ ] 1. Cube → name `FogVolume`, delete Box Collider, apply
  material (Route A steps 1–3).
- [ ] 2. Scale long and low, e.g. X 30, Y 1.6, Z 6. Yaw-rotate to
  match the corridor (rotation around Y only — do not tilt it;
  tilting tilts the height falloff).
- [ ] 3. Bottom face 0.1 m below the cave floor (floor 0, scale
  Y 1.6 → Position Y 0.7).
- [ ] 4. Cast/Receive Shadows Off, probes Off (prereq 9).
- [ ] 5. Lower Height falloff to ~0.5 and raise Density to ~0.8
  for a dense layer you wade through. Side edge fade ~2 m so the
  ends dissolve.
- [ ] 6. Press Play and walk the corridor: mist should pool in
  the low layer and clear above head height.

## Route C — Dawn field / lake mist (wide, warm, thin, numbering restarts)
- [ ] 1. Cube → name `FogVolume`, delete Box Collider, apply
  material (Route A steps 1–3).
- [ ] 2. Scale wide, e.g. X 60, Y 4, Z 60. Bottom 0.1 m below
  ground/water level (floor 0 → Position Y 1.9).
- [ ] 3. Cast/Receive Shadows Off, probes Off (prereq 9).
- [ ] 4. Set Fog colour warm pale gold, Top glow colour brighter
  gold, Top glow amount ~0.6, Density ~0.3, Height falloff
  ~1.4, Drift speed ~0.2 (or type in the Dawn Field preset —
  note it also switches Mode to Seamless Floor; set Mode back to
  Volume for this route, or follow Route D instead).
- [ ] 5. Side edge fade ~6 m. Press Play: a thin warm layer with
  a lit top surface.
- [ ] 6. Big volumes cost overdraw when they fill the screen —
  if frame rate drops on Quest, shrink the volume before
  touching anything else, then Steps/Performance mode.

## Route D — Seamless floor fog (whole-map floor layer, numbering restarts)
- [ ] 1. Duplicate the material (Ctrl+D), name it `FloorFog`,
  set Mode (top of Inspector) to **Seamless Floor**. Don't flip
  the shared material.
- [ ] 2. Cube → name `FloorFogSlab`, delete Box Collider, apply
  `FloorFog` (Route A steps 1–3).
- [ ] 3. Scale bigger than the play area (e.g. 80×3×80 for a
  60 m map), centred; edges must end outside walls / beyond
  sight. Cast/Receive Shadows Off, probes Off (prereq 9).
- [ ] 4. Position Y so the slab straddles the floor (floor 0,
  scale Y 3 → Position Y 1.0).
- [ ] 5. Set **Floor level Y** to your floor's world height
  (usually 0). Wrong number = fog pooled under the floor or
  floating. This is the big one. Presets never set it for you.
- [ ] 6. Floor intersection fade ~0.18, Height falloff ~0.7,
  Density ~0.7, Side edge fade 0.
- [ ] 7. Play, look along the floor at player height: thickest
  at floor level, thinning upward, meeting ground and object
  bases with no hard line.
- [ ] 8. Line visible → Floor intersection fade up toward 0.3.
  Floaty → down toward 0.08. Whole-map slab is always on
  screen: Quality steps 8 or below, Performance mode if needed.

## Route E — Ambient tint (optional, off by default; replaces VRChat Light Volumes, numbering restarts)
VRChat's Route E installed `red.sim.lightvolumes` and sampled
baked light volumes per fragment. **None of that exists in
AltspaceVR.** The fallback here: one uniform scene-ambient tint
per volume, same strength maths. No package, no bake required
for the basic version.
- [ ] 1. Start from a working fog volume (Routes A–D) with the
  tint **off** and the fixed colour looking right. The tint
  multiplies that colour — it does not replace tuning it.
- [ ] 2. Decide the ambient source. **Scene ambient** (simplest):
  leave the cube's Light Probes **Off**; tint comes from
  Window > Rendering > Lighting > Environment ambient. Set that
  ambient to your world's overall light colour first.
- [ ] 3. **Baked-probe ambient** (per-room tint): place Light
  Probe Groups covering each fog area, bake lighting, set the
  cube's Mesh Renderer → Light Probes to **Blend Probes**. The
  tint is sampled at the cube's centre — one tint for the whole
  volume, however big it is. Big multi-room volumes will not
  change tint as you walk; split them per room (own cube +
  material copy each) if rooms differ.
- [ ] 4. Select the fog material and tick **Use ambient tint**.
  No install order to get wrong: on/off both compile, there is
  no package whose absence makes it pink.
- [ ] 5. Set **Ambient tint strength** to 1. Press Play. Fog
  should pick up the ambient colour uniformly. Toggle off/on to
  compare; strength 0 = untinted, 2 = exaggerated. Retune Fog
  colour/Brightness after — ambient magnitude in URP may differ
  from what you expect, and this is unverified in headset.
- [ ] 6. No visible change? Check in order: toggle on, strength
  above 0, scene ambient not black/white-neutral, Light Probes
  setting matches step 2/3, probes actually baked (step 3).
  A neutral white ambient correctly produces almost no change —
  that is the fallback working, not a bug.
- [ ] 7. Cost: one SH evaluation in the vertex shader — free
  next to the step loop. What it will never do: vary across the
  volume, react to lamps/point lights, or follow time-of-day
  unless your ambient/probes themselves update (realtime probes
  do not update on Quest). For lamp-lit fog pockets, fake it:
  separate small volume with warm Fog colour over the lamp area.

## Preset values (type into the material)
Values below match the preview presets. Start
from shipped defaults, then apply overrides; unlisted properties
keep shipped defaults, and Colour shift / Performance mode /
Ambient tint / Ambient tint strength reset to 0 / off / off / 1
for every preset (as preview preset buttons do). **Floor level Y
is never set by a preset** — set it for your floor (Route D).
Volume height is the cube's Scale Y, not a material property.
Colours as shader RGB (hex in brackets; preview uses hex raw,
Unity pickers sRGB-aware). Preview presets also recolour preview
scenery (sky/moon/ground) — not part of the download; match your
world lighting separately.

- **Graveyard** — no overrides: shipped defaults (preview load
  state, active on load). Volume height (Scale Y) 3.
- **Seamless Floor** — Mode Seamless Floor · Fog colour
  (0.659, 0.722, 0.800) [#a8b8cc] · Top glow colour
  (0.886, 0.925, 0.973) [#e2ecf8] · Density 0.7 · Height
  falloff 0.7 · Side edge fade 0 · Noise scale 0.13 · Noise
  amount 0.55 · Drift direction 25 · Drift speed 0.08 · Billow
  speed 0.2 · Brightness 1.02 · Top glow amount 0.4 · Maximum
  opacity 0.97. Scale Y 3, Floor intersection fade 0.18
  (default). Set Floor level Y yourself.
- **Swamp** — Fog colour (0.490, 0.580, 0.471) [#7d9478] · Top
  glow colour (0.725, 0.812, 0.643) [#b9cfa4] · Density 0.75 ·
  Height falloff 0.65 · Top softness 0.7 · Side edge fade 3 ·
  Noise scale 0.11 · Noise amount 0.8 · Drift direction 110 ·
  Drift speed 0.07 · Billow speed 0.35 · Brightness 0.92 · Top
  glow amount 0.3 · Maximum opacity 0.97. Scale Y 2.6.
- **Cave** — Fog colour (0.365, 0.420, 0.502) [#5d6b80] · Top
  glow colour (0.576, 0.655, 0.761) [#93a7c2] · Density 0.85 ·
  Height falloff 0.5 · Top softness 0.5 · Side edge fade 2 ·
  Noise scale 0.2 · Noise amount 0.6 · Drift direction 200 ·
  Drift speed 0.05 · Billow speed 0.15 · Brightness 0.8 · Top
  glow amount 0.18. Scale Y 1.8.
- **Dawn Field** — Mode Seamless Floor · Fog colour
  (0.851, 0.706, 0.561) [#d9b48f] · Top glow colour
  (1.000, 0.890, 0.690) [#ffe3b0] · Density 0.32 · Height
  falloff 1.4 · Top softness 0.75 · Side edge fade 0 · Noise
  scale 0.09 · Noise amount 0.5 · Drift direction 70 · Drift
  speed 0.2 · Billow speed 0.3 · Brightness 1.08 · Top glow
  amount 0.65 · Maximum opacity 0.94 · Floor intersection fade
  0.25. Scale Y 4. Set Floor level Y yourself.
- **Pea-Souper** — Fog colour (0.706, 0.737, 0.761) [#b4bcc2] ·
  Top glow colour (0.902, 0.918, 0.925) [#e6eaec] · Density 1.5 ·
  Height falloff 1.8 · Top softness 0.8 · Side edge fade 3.5 ·
  Noise scale 0.14 · Noise amount 0.45 · Drift direction 40 ·
  Drift speed 0.16 · Billow speed 0.4 · Brightness 1.05 · Top
  glow amount 0.25 · Maximum opacity 0.99. Scale Y 4. Thick:
  check Quest frame time with it filling the view.

## Route — upload check (numbering restarts)
- [ ] 1. Play-test in editor: fog visible in each volume, walk
  inside it (thickens, does not vanish), no hard floor/ceiling/
  side lines, no pink, no Console errors. (Flat Play cannot
  reveal one-eye stereo faults or Quest overdraw cost — headset
  check is step 6.)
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
  D3D11/D3D12/Vulkan); later builds use the shader cache. Fog
  cubes are 12 triangles each — scene size is not the fog's
  problem; fill rate is.
- [ ] 6. After confirmation, visit via WORLDS > MY WORLDS or
  Enter world. Check in Altspace on PC and standalone Quest,
  both eyes: each route used, inside-volume behaviour, floor
  intersection line, ambient tint if used, 30+ seconds, frame
  time with fog filling the view and looking along the floor
  layer. After a re-upload, wait/rejoin past the ~5-minute
  scene cache before judging a fix.
- [ ] 7. If upload validation rejects custom shaders/materials,
  stop and note the exact message from checklist/Logs — do
  not substitute the VRChat Built-in shader, and do not try to
  add a Light Volumes package.

## Standalone Quest budgets (official docs, checked 16 Dec 2026)
Source: SideQuestVR/CreatorSDK Docs/reference/performance.md,
building-in-unity/builder.md, publishing.md,
getting-started/installation.md, components/rendering.md.
- Build for Quest first. Quest: Forward rendering, max 4 extra
  lights per object, only the main directional light casts
  shadows (hard, 1 cascade, 1024), Vulkan with GLES3 fallback.
  No SSAO/decals on Quest; hard shadows only. This shader reads
  no light at all (optional uniform SH ambient tint only); it
  spends none of the extra-light budget and casts/receives no
  shadow.
- Realtime reflection probes do not update on Quest (probe
  Type: Baked). Keep Probe Blending + Box Projection on in URP
  assets including Android, or probes will not blend/
  box-project in the app even though the app has both on. This
  fog reads reflection probes never, light probes only via
  Route E Blend Probes tint.
- Scene size checklist warns above ~1,000,000 triangles or
  >1,024 MB textures for the whole world — Quest budget
  ceilings, not targets. Fog geometry is negligible (12 tris
  per cube, no textures); its cost is fragment overdraw, which
  no checklist measures — judge in headset.
- Android textures >2048 warn; uncompressed >=1024 warn. Set
  Android Max Size <= 2048, compressed (no mandated ASTC block
  size documented; 1024×1024 is plenty for most Quest
  textures). This shader has no textures, so none of that
  budget is spent here.
- Strip Unused Variants: Project Settings > Graphics > URP >
  Additional Shader Stripping Settings. This shader declares
  instancing and two local toggle variants; stripping keeps
  only combinations your materials use.
- Upload limits: docs conflict on `asset.world` — **1 GiB**
  (Publishing) vs **300 MB** (Troubleshooting). **Plan to
  300 MB** until SideQuest clarifies. index/script 10MB, other
  web files 50MB each. This shader + materials are kilobytes.
- Materials checklist flags empty slots, broken shaders and
  Built-in pipeline shaders (pink); VR shaders checklist
  checks the stereo macros. Opaque/depth textures are off on
  Quest — this shader reads neither.
- No official draw-call limit found in the inspected docs —
  unverifiable, not invented here. No custom-shader ban;
  custom shaders are documented. Each fog volume is one
  transparent draw; share one material per look, keep volume
  count and screen coverage modest, never Batching Static.

## Cost / limits (transparent overdraw — stated plainly)
Queue Transparent (3000), Blend SrcAlpha OneMinusSrcAlpha,
ZWrite Off, ZTest LEqual, Cull Off: up to **two fragment layers**
(front + back faces) over the cube's screen area, each running
up to Quality steps (8 default, 16 max, 6 capped in Performance
mode) with noise per step where density is non-negligible, in
both eyes. Worst case per covered pixel per eye, before
early-outs: default Steps 8 = 2 layers × 8 raymarch steps, each
step 2-octave value noise = 8 hash evaluations, so 16 steps /
128 hashes; Steps 16 doubles that to 32 steps / 256 hashes;
Performance mode (steps capped 6, single octave = 4 hashes/step)
is 12 steps / 48 hashes. Noise amount 0 skips noise entirely.
These are invocation counts, not measured Quest frame times.
Early-outs help (invisible-segment discard, noise
skip, alpha saturation break) but a big volume filling the view
at Steps 16 is still the expensive case. Discipline, in order:
shrink the volume to the area needing fog; Steps 8 (6 /
Performance mode for whole-map slabs); avoid overlapping volumes
and other transparents over the same screen area; Maximum
opacity/Density down does not save fill. Limits, plainly: not
scene fog (only exists inside the cube — outside it, no fog); no
depth texture, so where a tombstone pokes through, the
intersection is softened by noise/floor fade but not depth-faded
— up close you may see the fog line against the stone (the
Quest-cheap trade, same as VRChat); lighting is fixed colour
unless ambient tint is on, and even then one uniform tint per
volume — no directional shading, no shadows on the fog, lamps
and point/spot lights never affect it, no Light Volumes spatial
tint (VRChat-only, Route E is the fallback); yaw rotation only;
transparent sorting vs glass/water (queues after 3000 draw over
fog); drift/billow per-client unsynced; scene fog is not applied
to this volume (it IS fog — tint via Fog colour). Forward
rendering on Quest per SDK Setup. Test in the Quest headset,
both eyes, fog filling the view.

## Performance — cost findings and gated options

Findings first, from the shader code. The dominant cost is
transparent overdraw, not arithmetic variety: one
UniversalForward pass, Cull Off, so up to two fragment layers
(front + back faces) over the cube's screen area, in both eyes,
each layer raymarching up to Quality steps (default 8, range
4–16). Per step at defaults: 2-octave value noise = 8 hash
evaluations, plus one exp() for the step alpha (the height
falloff itself is already one exp() per fragment, then a
multiply per step). Worst case per covered pixel per eye before
early-outs: Steps 8 = 16 raymarch steps / 128 noise hashes;
Steps 16 = 32 / 256 (plus one jitter hash per layer fragment;
noise hashes only where a step's optical depth exceeds 0.0005). Seamless Floor mode costs the same per pixel as
Volume mode — its risk is coverage (a whole-map slab can fill
the view), not extra maths; its only extra per-step work is the
floor-intersection softstep. Volume mode's risk is a big or
overlapping pocket filling the view. The uniform ambient tint
that replaces VRChat Light Volumes is keyword-gated and
evaluated once per vertex (SampleSH up-vector); with the toggle
off (default) SampleSH and the tint maths are compiled out
(only the white ambient varying is still passed), and with it
on it is
one uniform tint per volume, never per-pixel spatial lighting.
Branches are mostly uniform (mode, edge fade on/off, noise
on/off) so they are coherent across the draw; the per-fragment
branches are the existing early-outs (invisible segment,
negligible density skipping noise, alpha-saturation break).
There is no Scene Color or Scene Depth read, no
ShadowCaster/DepthOnly pass, no additional-lights loop, and no
texture fetch anywhere — URP pass cost is the single forward
transparent pass plus sorting/blending of its coverage.

Output-identical early-outs and reuse in the current shader: a segment wholly above the soft-top fade end (or,
in Seamless Floor mode, wholly at/below Floor level Y) now
discards before the loop instead of integrating zero density;
Maximum opacity below the existing 0.002 visibility discard
exits immediately; segment vectors and per-step optical depth
are computed once and reused; Top glow accumulation is skipped
only when Top glow amount is exactly 0, where its final mix is
exactly 0 either way. No property, range, default, preset,
mode or precision is involved; half precision is limited to the
ambient varying and the fragment output, everything else is
float. Both toggles are keyword toggles (below); neither is
driven by its float value alone.

Gated options — what is skipped, what changes, how each is saved.
Two options are keyword toggles in Unity ([Toggle(...)] +
shader_feature_local): ticking one in the Inspector saves that
keyword on the material and compiles that variant. The matching
float property is also stored but the shader code never reads
it — setting the float alone (e.g. from a script) without the
keyword changes nothing. In the WebGL preview both are plain
on/off buttons (uniforms): nothing is saved, presets reset both
to off, and the preview is not a Quest/Altspace render.
- **Performance mode — default OFF, opt-in.** Off: Quality steps
  as set (4–16, default 8), 2-octave noise (8 noise hashes/step);
  worst case 16 steps / 128 noise hashes per covered pixel per
  eye at Steps 8, 32 / 256 at Steps 16. On (keyword
  _GROUND_FOG_PERFORMANCE): steps capped at 6, second noise
  octave compiled out (single octave, 4 hashes/step); worst case
  12 steps / 48 noise hashes. Look: more banding, simpler banks;
  if steps is already 6 or below, only the simpler noise applies.
  Preview mismatch: preview caps its hard-coded steps at 8, not
  6, so it looks smoother than Unity with Performance mode on.
  Turn it on only if Quest frame rate needs it; off = default
  look untouched.
- **Use ambient tint — default OFF.** Off: SampleSH and tint
  maths compiled out, fixed fog colour. On (keyword
  _GROUND_FOG_AMBIENT_TINT): scene SH ambient sampled once per
  vertex, one uniform tint per volume, no spatial gradient —
  unlike VRChat Light Volumes (removed here; no Light Volumes
  route exists in AltspaceVR). Strength 0 = untinted. Preview
  tints from its own scenery ambient at an arbitrary magnitude;
  retune strength in Unity (Route E).
- **Uniform gates** (no keyword; the value itself is the gate):
  Noise amount <= 0.001 skips noise (smooth fog); Top glow
  amount exactly 0 skips glow accumulation; Colour shift
  <= 0.001 skips the hue sweep; Side edge fade <= 0.001 skips
  the edge fade (hard side walls in Volume mode); Ambient tint
  strength <= 0.001 skips tint maths even with the keyword on
  (SampleSH still runs per vertex); Density <= 0 or Maximum
  opacity < 0.002 discards the volume. Per step, noise and the
  step exp() run only where optical depth > 0.0005; the loop
  breaks once alpha > 0.995.

If an earlier version of this shader was used as a baseline, no
measured before/after frame-time comparison is available here
and no frame-time gain is claimed for the early-outs above;
output-identical by construction is a code property, not a
measured Quest result. If the look on Quest differs from this
description, treat the headset result as the reference and
re-tune from there. Unity compile, Altspace upload, in-Altspace
look, Quest frame time and both-eyes stereo remain unverified.

## Separate pieces (not in this shader)
A shader is only the surface. None of the following is included
or promised; each is separate work, and C# scripts / Udon do
not run in published Altspace worlds (world JavaScript or
Visual Scripting are the documented routes — all unverified
here, keep them out of the first test):
- **Spatial light tinting (true Light Volumes equivalent):**
  does not exist in AltspaceVR as far as documented; per-room
  volumes with own materials/tints (Route E step 3) are the
  workaround, not an equivalent.
- **Lamp/point-light fog glow:** fake with a small warm volume
  over the lamp (Route E step 7), or separate additive sprite;
  no light is read by this shader.
- **Player disturbance / parting fog:** needs a position feed
  into the shader (JS/Visual Scripting driving material
  properties is unverified; never drive a shared material).
- **Animated density/weather events:** driving Density/Drift
  from world JavaScript / Visual Scripting is unverified.
- **Height fog inside a base ground shader:** not implemented
  (see Baking); placed-volume route only.
- **Mirror handling:** a full mirror doubles rendering and
  transparent overdraw with it. Mirror off by default/toggle,
  or fog cubes on their own layer excluded from the mirror's
  Reflect Layers — scene setup, not shader.

## Deviations from VRChat version (stated plainly)
- **Light Volumes removed — the drastic change.** VRChat
  _UseLightVolumes/_LightVolumeStrength sampled
  `LightVolumeSH_L0` once per fragment at the fog's
  alpha-weighted centroid (spatially varying tint, needs
  red.sim.lightvolumes). Altspace has no such package/system.
  Replaced by _UseAmbientTint/_AmbientTintStrength: scene SH
  ambient (SampleSH up-vector) evaluated once in the vertex
  shader, uniform across the volume, same tint maths
  (lerp toward ambient by saturated strength, × max(strength,
  1)). Lost: spatial variation inside one volume, per-room
  change while walking, lamp-volume colour. Kept: off-by-
  default fixed colour identical to VRChat-off look; strength
  behaviour familiar; no package/install-order pink risk.
  Preview reflects this: uniform ambient tint replaces the
  VRChat preview's spatial gradient (see Properties).
- Pipeline: URP Core.hlsl + Lighting.hlsl (SampleSH only),
  TransformObjectToHClip / TransformWorldToObject /
  TransformObjectToWorld, GetCameraPositionWS, CBUFFER
  UnityPerMaterial (22 properties in Properties order), half4
  output (was fixed4), maths/constants otherwise unchanged —
  including ray/box integration, height falloff, floor/edge/top
  fades, noise, jitter, layer-alpha split, gating thresholds.
  Tags gain RenderPipeline=UniversalPipeline; IgnoreProjector
  dropped (Built-in projector concept, no URP equivalent);
  Queue Transparent / Blend / ZWrite Off / ZTest LEqual /
  Cull Off / LOD 100 kept. FallBack Off kept. Single
  UniversalForward pass (was LightMode Always); no
  ShadowCaster/DepthOnly added (original had neither) — fog
  casts no shadows even if ticked, Windows depth texture has
  no fog volume (SSAO/decals miss it; Quest has neither).
  Scene fog: none applied, as original.
- Instructions: Route E rewritten (ambient tint fallback, no
  VCC/package steps); no Udon; interaction/weather events
  rerouted to JS/Visual Scripting as unverified separate
  pieces; Altspace budgets replace VRChat guidance; steps
  updated for Unity 6000.3.21f1. Routes A–D values unchanged.
- Everything else — maths/constants, 20 of 22 properties
  line-identical, modes, presets, Performance mode, two-mode
  single-pass design — unchanged. The ambient-tint fallback IS
  a drastic Altspace visual change when the tint is on, and the
  preview must show it as uniform (above); with tint off there
  is no visual change to reflect.

## Verification status (honest)
- Property/preset parity audited against GroundFogQuest.shader,
  its README and the preview controls (big colour-shift slider
  + 17 sliders + 2 colour pickers + 2 mode buttons + 2 toggle
  buttons = all 22 live, 1 viewer-only Volume height, 0
  Inspector-only, Graveyard active on load, Floor level Y not
  preset-reset), 16 Dec 2026. First 20 Properties lines
  identical; last two renamed/repurposed for the ambient-tint
  fallback; 22 properties declared in the CBUFFER in order;
  integration maths constants checked against the original;
  Light Volumes include/keyword/centroid code removed, no
  reference to red.sim.lightvolumes remains in shader code.
- Instruction labels checked against Creator SDK docs listed
  above, 16 Dec 2026.
- NOT verified: Unity 6000.3.21f1 shader compile, Altspace
  Builder upload validation, in-Altspace look (including
  ambient-tint magnitude), Quest frame time.

## First test checklist / likely errors
- [ ] Pink: wrong pipeline (Built-in project / VRChat file) or
  shader compile error; copy the exact Console line. There is
  no package whose absence makes this pink — ambient tint
  on/off both compile.
- [ ] Solid cube: material not applied, or Density/Maximum
  opacity at extremes with a huge volume. Check material slot
  first, then Density 0.55 / Maximum opacity 0.96 defaults.
- [ ] Hard line at the floor: Volume bottom face above the
  floor — sink it 0.1 m (Route A step 5); Seamless Floor:
  Floor level Y wrong or Floor intersection fade too low
  (Route D steps 5/8).
- [ ] Visible ceiling plane: raise Top softness, or raise
  Scale Y. Visible side walls: raise Side edge fade, or push
  slab edges beyond sight (Route D).
- [ ] Fog vanishes inside: Cull changed (don't — shader is
  Cull Off), cube renderer disabled, or layer culled by the
  camera. Check Default layer (prereq 9).
- [ ] Fog pooled under floor / floating slab: Floor level Y
  does not match floor world height; presets never set it.
- [ ] Too thick to see through at spawn: lower Density or
  Maximum opacity; Pea-Souper preset is deliberately thick.
- [ ] Ambient tint does nothing: toggle/strength/ambient/
  Light Probes setting (Route E step 6). Neutral ambient =
  correctly near-no-change. Tint uniform across a big volume
  is expected — split per room, do not look for Light Volumes.
- [ ] Fog ignores lamps / room colour changes: by design (no
  light read, no Light Volumes in Altspace); fake lamp pockets
  with warm volumes (Route E step 7).
- [ ] Frame rate drop: shrink volume first, then Steps 6 /
  Performance mode, check overlapping transparents/mirror.
  Judge with fog filling the Quest view, both eyes.
- [ ] Glass/water veiled by fog: raise their render queue
  above 3000, or accept the veil (sorting, Cost / limits).
- [ ] Builder Materials/VR shaders fail: stereo macros are in
  the .shader file (single pass); empty material slots and
  Built-in shaders are flagged. Record exact checklist/Logs
  message.
- [ ] Passthrough hole wrong / Safe warning: shader writes no
  stencil bit 128; Safe BS/Mobile applies to avatars/
  inventory, not this world material.
- [ ] Upload size fail: keep asset.world under 300 MB (docs
  conflict 1 GiB vs 300 MB); fog itself is kilobytes. One eye
  only: stereo macros are in the .shader file; record Builder
  VR-shaders message; check in headset, not Play mode. Pink on
  one platform only: missing graphics-API variants — Setup
  Graphics APIs fix, rebuild. Old version after re-upload:
  ~5-minute scene cache; wait and rejoin before judging.
- [ ] Banding in thick fog: raise Quality steps (costs fill),
  or accept Performance-mode banding trade; jitter already
  hides most of it at Steps 8.

## References
- Technique: analytic ray/box segment integration of exponential
  height-falloff density with soft top/side/floor fades,
  two-octave drifting value-noise bank erosion, per-pixel start
  jitter, geometric-progression falloff, layer-alpha split for
  Cull Off two-face composition, hue-sweep colour shift,
  implemented for this shader series; no third-party code
  copied. VRChat original optionally sampled VRC Light Volumes
  ambient (red.sim.lightvolumes, VRChat-only); Altspace port
  replaces it with uniform scene SH ambient tint — see
  Deviations. Preview sky, moon, ground and tombstones are
  procedural preview scenery — in Unity the material goes on
  your cube over your own floor/objects.
