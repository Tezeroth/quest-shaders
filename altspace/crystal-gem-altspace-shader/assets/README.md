# Crystal & Gem — AltspaceVR (URP port)

AltspaceVR shader #18, ported from the VRChat Crystal & Gem
shader (Quest Shader #18). In Unity this file appears in the
shader menu as `Altspace/Crystal Gem` — that is the exact menu
name in the downloaded code. Faceted
crystal and gemstone shading with no textures: facet normals from
screen-space derivatives, a procedural micro-normal for frosty/
snowy surface roughness (derivative bump mapping of a noise height
field — no normal-map texture, no UVs, no tangents), frost
clinging to facet edges/rims, and a faked interior of three
parallax noise layers (veins, cloud, glowing core). Sixteen
presets: Emerald, Amethyst, Ruby, Sapphire, Diamond, Clear Quartz,
Citrine, Opal, Obsidian, Rose Quartz, Aquamarine, Imperial Topaz,
Peridot, Garnet, Fluorite, Frosted Ice Crystal. Same original 25
properties, ranges, defaults and presets, rewritten for URP
includes and HLSL syntax, plus three opt-in Performance toggles
(default off, Inspector-only) added by the 17 Dec 2026
optimisation pass — 28 properties in total, default look
unchanged (see Cost / limits). **No GrabPass, no Scene Color, no Scene
Depth / depth texture read, no opaque texture, no textures at all,
no runtime scripts.** Two draw calls per renderer (depth pre-pass
+ colour pass, below).

**Read this first:** three things decide whether this works.
1. **The geometry must be faceted.** Facets come from the mesh's
   flat faces (derivative normals), not from a texture. Chunky
   hexagonal shards tapering to a point, or a cut-gem mesh with a
   flat table/girdle/pavilion, read correctly; a smooth high-poly
   mesh gives tiny facets and a mushy, noisy read. Merge each
   cluster into one mesh with one material.
2. **There are NO Light Volumes in AltspaceVR.** VRC Light Volumes
   (`red.sim.lightvolumes`) is a VRChat package; it does not exist
   here and this shader does not include it. The VRChat **Use Light
   Volumes / Light Volume Strength** controls are replaced by
   **Use Ambient Tint / Ambient Tint Strength** (Route E): ambient
   always comes from scene SH (`SampleSH(N)`) — exactly what the
   VRChat version used with Light Volumes **off** (the default) —
   so the default and preset look is unchanged. The fallback for
   room tint is baked Light Probes: renderer Light Probes **Blend
   Probes** + probe groups baked over each room gives each placed
   crystal its room's baked ambient (per object, not per fragment
   like Light Volumes). Do not look for a package to install;
   there isn't one, and on/off both compile.
3. **Only the front surface shades — by design.** A depth pre-pass
   lays down the front-most surface; the colour pass runs
   `ZTest Equal`, so rear shards and inner back faces can never
   draw over the front, whatever order triangles arrive in. The
   trade-off: a rear shard is **not** visible through a front one
   (the parallax interior fakes the depth instead), and other
   transparent objects that must show through the crystal need a
   render queue of **2999 or less** so they draw first.

**Not verified:** not compiled in Unity 6000.3.21f1, not Altspace
Builder upload-validated, in-Altspace look and Quest frame time
not measured (see Verification status). Verify compile, upload,
both-eyes look and frame time in your own project/headset.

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
five, in the .shader file itself, in **both** passes (the Builder
VR-shaders check reads that file, and vertex output in an include
file is not checked). Quest opaque/depth textures are OFF and
Scene Color / Scene Depth are Windows-only; this shader reads
neither (no GrabPass, no screen textures — the depth pre-pass
writes the hardware depth buffer, it does not sample a depth
texture), so that restriction does not bite — the price is no
real refraction and no see-through to rear shards (see Cost /
limits). It has **no Stencil block and does not write passthrough
stencil bit 128**. The Safe-level 15-shader `BS/Mobile/...`
restriction applies to other players' copies of custom avatars
and inventory objects, **not to world scene materials** — no
BS/Mobile replacement is needed for these world crystals. (If you
later put it on an inventory object or avatar, Safe copies would
need a BS/Mobile replacement and the crystal maths would be left
behind.) Documented support is not the same as this file having
passed upload validation — that is still untested (below). No C#
is included or needed: the mesh, material and scene objects are
what the Builder builds in. A slowly rotating floating gem needs
only an Animator rotation, no script.

## Files
- `CrystalGemAltspaceURP.shader` — Shader `Altspace/Crystal Gem`,
  Queue Transparent, two UniversalForward passes (CrystalDepth:
  ColorMask 0, ZWrite On, ZTest LEqual, Cull Back; CrystalGem:
  Blend SrcAlpha OneMinusSrcAlpha, ZWrite Off, ZTest Equal, Cull
  Back), no ShadowCaster/DepthOnly (see Deviations).
- This README. No textures are supplied or needed: the crystal is
  procedural (value noise in shader) and untextured. No mesh is
  supplied either — bring faceted shard/gem geometry (routes say
  what shape).

## Properties (23 identical to VRChat version; next two replaced; 3 Performance toggles added)
28 properties: the original 25 audited 16 Dec 2026 against
CrystalGemQuest.shader, plus 3 Performance toggles added 17 Dec
2026 (below). Of the original 25:
the first 23 Properties lines are identical (name/label/range/
default, and 5 of 6 `[Header]` lines identical); the last header
and two properties are renamed/repurposed because Light Volumes
do not exist in AltspaceVR (_UseLightVolumes → _UseAmbientTint,
_LightVolumeStrength → _AmbientTintStrength, same ranges/defaults/
off-by-default):
_Color (0.07, 0.72, 0.42) Base Colour · _DeepColor (0.016, 0.36,
0.21) Deep Colour · _ColourShift 0 (0–1 hue sweep, rotates Base
and Deep together) · _Clarity 0.8 (0–1) · _Absorption 1.0 (0–2) ·
_Opacity 0.82 (0–1) · _Banding 0 (0–1) · _OpalAmount 0 (0–1) ·
_Frost 0.15 (0–1) · _FrostScale 3 (0.5–8) ·
_SurfaceNormalStrength 0.55 (0–2) · _SurfaceNormalScale 6 (1–16)
· _FrostEdgeCling 0.45 (0–1) · _EnvIntensity 1 (0–2) ·
_FresnelStrength 1 (0–2) · _FresnelPower 2.6 (0.5–6) ·
_ParallaxDepth 0.45 (0–1) · _InclusionAmount 0.55 (0–1) ·
_InclusionScale 2.2 (0.3–6) · _Sparkle 0.9 (0–2) · _Dispersion
0.35 (0–1) · _EmissionStrength 0.18 (0–2) · _PulseAmount 0 (0–1)
· _UseAmbientTint 0 (off; replaces VRChat Use Light Volumes) ·
_AmbientTintStrength 1 (0–2; replaces Light Volume Strength;
toggle on = ambient multiplier, 1 unchanged / 0 none / 2 double)
· _UsePerfSingleInterior 0 (off; Performance: one interior layer
instead of three, flatter) · _UsePerfSimpleFrost 0 (off;
Performance: single-fbm frost height, less grain detail) ·
_UsePerfFastSparkle 0 (off; Performance: no frost grain or hard
glint). All three Performance toggles are off in every preset.

Defaults are the **Emerald** look. Preview mapping: the web
preview's big Colour Shift slider + 20 sliders + 2 colour pickers
in 5 groups (Colour 2 pickers, Body 5, Surface 8, Interior 5,
Glow 2) map to Unity properties — **23 of 28 live**. **5
Inspector-only properties**: Use Ambient Tint (toggle) and Ambient
Tint Strength, listed as Unity-only on the page exactly as the
VRChat Light Volumes pair was (the preview has no scene ambient/
probes to sample), plus the 3 Performance toggles (the preview
always shows the full-quality default look, so it cannot show
what those toggles change). **4 viewer-only form buttons** (Stalagmite
Cluster / Cut Gem / Stalactite Ceiling / Crystal Cave) swap
preview geometry/scenery, not material properties — in Unity the
form is your mesh and placement (Routes A–D). Preview load state
= shipped shader defaults exactly (Emerald preset button marked
active on load, Stalagmite Cluster form), with colour pickers as
8-bit hex approximations — Base #12b76a ≈ (0.071, 0.718, 0.416)
vs shader (0.07, 0.72, 0.42), Deep #045c36 ≈ (0.016, 0.361,
0.212) vs shader (0.016, 0.36, 0.21), used raw with no
sRGB→linear conversion, so preview tint renders brighter/less
saturated than the same numbers typed into Unity; state that, do
not silently "fix" either side. Preset buttons apply their 22
values (2 colours + 20 sliders) but do **not** reset Colour
Shift, the form, or the Inspector-only ambient/Performance toggles — Colour
Shift is 0 for every preset in the table below, so set it back to
0 by hand after sweeping hue, in preview and Unity alike.
**Drastic Altspace change, stated for the preview:** the VRChat
preview never showed Light Volumes (Unity-only pair), so there is
no spatial tint gradient to remove; the Altspace preview keeps
the pair Unity-only, relabelled Use Ambient Tint / Ambient Tint
Strength, and must never imply a Light Volumes package exists for
Altspace. With ambient tint off (load state) there is no visual
change from the VRChat version: same maths/look (pipeline/
includes changed under the hood; see Deviations). Preview is a
WebGL approximation, not a Unity URP / Quest render: fixed light
direction, fog-to-backdrop and pow-0.92 output hard-codes, rock/
cave scenery; see the page spec for the full list.

## How it works
Pass 1 writes only depth (front-most surface). Pass 2 shades only
pixels at exactly that depth. Per pixel: facet normal from
screen-space derivatives of world position (one crisp normal per
flat face, flipped to face the camera); optional frost +
micro-normal — fbm frost patches and a multi-scale noise height
field (fbm + ridged grain) turned into a perturbed normal by
derivative bump mapping, concentrated by a noise-broken edge mask
(grazing rim + facet-normal discontinuity between neighbouring
pixels, weighted to top/tip and bottom/base edges over mid-height
side edges, snowy bits on upward facets, per-object seed from the
object's world origin so duplicated clusters differ). Body colour
deepens toward the thick centre (absorption); optional banding
zones through local Y (rotate the mesh to re-aim bands); three
parallax-offset noise layers behind the surface give veins, cloud
and an emission core, sliding with view direction in object space
so clusters rotate freely. Opal play-of-colour patches shift hue
with view angle. Ambient is scene/probe SH; fresnel edge
brightening carries chromatic dispersion (three channel powers
share one log2/exp2, plus a rainbow hue sweep); a procedural
environment gradient (not a probe) reflects on facets; facet
glints from the main directional light (hard glint, broadened
specular under frost, individual frost grains); wrapped diffuse
so shadow facets are not dead black; frost scattering veil;
inner emission with optional slow pulse (sine in the vertex
stage). Alpha from Opacity + frost + grazing fresnel, pushed
toward opaque as Clarity drops. Most feature blocks are gated
on their uniform(s) at a >0.001 threshold — frost/micro-normal,
banding, parallax interior, opal, dispersion rainbow,
environment, sparkle, emission — so a gated control at 0 skips
that feature's noise/pow/trig work (uniform branch, coherent
across a draw). Two couplings: Frost 0 alone does not skip the
surface-height noise while Surface Normal Strength is above 0,
and Dispersion 0 skips the rainbow/dispersion branch while
plain fresnel still runs if Fresnel Strength is above 0. Hue-shifted colours,
per-object frost seed, emission pulse and light direction are
computed in the vertex stage; integer-exponent `pow()` calls are
multiply chains; direction vectors are half precision. Pulse and
frost seed run off each client's own clock/object placement —
players see the same crystal; pulse phase is per-client, normal
for shader glow, do not build gameplay on it.

## Bake-down (optional) / triplanar vs UV
Live crystal needs **no baking** — fresnel, dispersion, sparkle
and the parallax interior are view-dependent and are the point
of the shader. Bake-down is only for a static background crystal
where that movement will not be missed and texture memory is
cheaper than fragment noise work in your scene. **No bake script
or bake tool is included with this download** — baking is a
manual/external step in your own DCC/baker (for example Blender
or another texture baker) using your mesh and a chosen fixed
view/light setup; nothing in this README bakes anything for you.

**What can be baked:** an **albedo/base-colour map** (body
colour, banding zones, frost whitening, vein/cloud pattern and
opal patches as they appear from the bake setup, with opacity in
the alpha channel if you still want transparency), a
tangent-space **normal map** approximating the frost/micro-normal
grain so a Lit material still responds to light direction, and
an **emissive map** for the inner glow/core colour. **What is
lost:** the parallax interior no longer slides behind the
surface as you move, fresnel edge brightening and chromatic
dispersion no longer track the view, facet sparkle/glints no
longer move with the light, opal play-of-colour is frozen,
absorption depth is painted rather than view-dependent, and
Pulse does not animate. A baked crystal is a textured stone, not
a live gem — judge it at the distance it will actually be seen
from.

Bake-down route (numbering restarts at Step 1):
- [ ] 1. **Duplicate first.** Copy the crystal mesh and material
  and bake the copy; keep the live-shader original untouched so
  you can compare side by side and fall back if the bake looks
  flat.
- [ ] 2. **UV-unwrap the copy.** The live shader ignores UVs, so
  the mesh may have none worth baking to: give the copy a
  non-overlapping UV0 layout with padding/margin between islands
  so mip bleeding does not smear frost across facets. Keep the
  faceted geometry itself unchanged.
- [ ] 3. **Pick resolution by screen size, not habit.**
  Small/background crystals: 512x512 is a sensible start; larger
  or nearer: 1024x1024; reserve 2048x2048 for a close, large
  baked piece and check it against the Android texture budget
  (max 2048, compressed). Three maps at 2048 cost far more memory
  than this texture-free shader.
- [ ] 4. **Bake the three maps externally.** In your baker,
  capture albedo (with alpha if transparent), tangent-space
  normal (check the green-channel convention your baker writes —
  Unity tangent-space normals are OpenGL-style/Y+; flip green if
  the grain lights inverted) and emissive from the tuned live
  look at a representative view/light. Expect to hand-paint or
  composite: no included tool extracts these maps from the
  shader automatically.
- [ ] 5. **Import with the right settings.** Albedo and emissive:
  sRGB colour texture, mipmaps on. Normal map: texture type
  Normal map (linear/non-colour), mipmaps on. Android override:
  max size as baked (no larger than 2048), compressed format; do
  not leave Quest textures uncompressed.
- [ ] 6. **Build the post-bake material.** Create a URP **Lit**
  material (Simple Lit is the cheaper option if its lighting is
  enough): Base Map = baked albedo, Normal Map = baked normal,
  Emission = baked emissive map with emission colour set so the
  map shows, Metallic 0, Smoothness tuned for a
  polished-vs-frosty read. If the alpha channel is used, set
  Surface Type **Transparent** and accept normal transparent
  sorting — the live shader's two-pass front-surface behaviour
  is gone, so rear shards may show through or sort differently;
  if the baked crystal is effectively opaque, keep Surface Type
  **Opaque** for the cheaper, better-sorting route.
- [ ] 7. **Renderer settings and compare.** Put the baked
  material on the copy with Cast Shadows Off / Receive Shadows
  Off unless your baked look deliberately wants shadows, then
  compare live vs baked in the headset on standalone Quest, both
  eyes, at real viewing distance: check UV seams, mip shimmer on
  frost grain, alpha edges, and whether the frozen
  interior/fresnel/dispersion loss is acceptable there. Keep the
  live shader on hero crystals either way.

**Triplanar vs UV (live shader):** neither — no texture is
sampled and no UVs or tangents are read; noise fields are in
object-local space and facet normals come from derivatives, so
un-UV'd shard geometry is fine live (flat faces are what
matter), and pattern scale is in object-local units:
non-uniformly scaling a cluster stretches frost/inclusion detail
with it — adjust Frost Scale / Inclusion Scale per size. UVs
only enter the picture for the optional bake-down above.
**Integrated route — not implemented:** merging this crystal
shading into a base rock/object shader (crystal veins in stone)
would need an edited copy per base shader; separate crystal mesh
+ material embedded in rock (Route D) is the implemented route.

## Setup — common prerequisites (once)
- [ ] 1. Download `CrystalGemAltspaceURP.shader` and this README.
  No textures, no mesh, no generator, no package to install — in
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
  this crystal reads light probes only via Route E Blend Probes,
  reflection probes never). On the Android renderer, Soft Shadows
  / Screen Space Ambient Occlusion / Decal features should be off
  (Quest app has hard shadows only, no SSAO/decals) to cut
  variants — Setup/Builder guidance, do not hand-tune beyond it.
- [ ] 6. In the Project window make a folder
  `Assets/AltspaceShaders/CrystalGem/` and drag
  `CrystalGemAltspaceURP.shader` into it. Check Console (Window >
  General > Console): no shader errors. If pink/errors, stop and
  report the exact Console line.
- [ ] 7. Make the crystal material: right-click in
  `Assets/AltspaceShaders/CrystalGem/` > Create > Material, name
  it after your crystal, e.g. `Emerald`. Select it, set Shader
  (top of Inspector) to **Altspace/Crystal Gem**. You should see
  the Inspector fill with Colour / Body / Surface / Interior /
  Glow / Ambient tint fallback controls matching this page. Leave
  properties at defaults (Emerald) for now, or type in a preset
  from the preset list (colours as hex). Duplicate the material
  whenever routes/rooms need different settings; never modify a
  shared material at runtime to animate one crystal — duplicate
  first.
- [ ] 8. Pick the route: **Route A** stalagmite cluster, **Route
  B** cut gem, **Route C** stalactite ceiling, **Route D** wall /
  geode, **Route E** ambient tint fallback (optional, replaces
  VRChat Light Volumes). Remember: faceted geometry, bases buried
  in rock — never smooth high-poly, never resting on the surface.
- [ ] 9. Renderer settings on every crystal: **Cast Shadows Off**
  (no ShadowCaster pass — crystal casts nothing, and a solid
  shadow from a translucent gem reads wrong), **Receive Shadows
  Off** (shader reads no shadow map), motion vectors Off, **never
  Batching Static, never Occluder** (Occludee Static only if you
  must). **Light Probes**: Off for scene-ambient only; **Blend
  Probes** only for Route E baked-probe room tint (probe at the
  renderer's position — one ambient per placed crystal).
  **Reflection Probes Off** (environment reflection is procedural,
  not a probe). Keep on the Default layer (layers 25+ belong to
  the app). Colliders are your choice (walk-through crystal
  shards usually want none or a simple blocker, not a mesh
  collider per shard).
- [ ] 10. Scene prerequisites: Linear colour space (Setup step
  5), real metre scale (routes assume player eye height ~1.6 m),
  and one main Directional Light for facet glints (GameObject >
  Light > Directional Light if there is none) — the shader still
  reads in a dim cave via environment reflection + Emission, but
  with no light at all it will look flat. Common mistake: judging
  the crystal in an unlit scene and cranking Emission to
  compensate. Scene ambient/environment set to sit with your
  baked world if you plan Route E.

## Route A — Stalagmite cluster protruding from the ground (numbering restarts)
- [ ] 1. You need shard geometry: hexagonal prisms tapering to a
  point. In Blender, a 6-sided cylinder with the top vertices
  merged to a point is one shard; duplicate, scale and tilt copies
  into a cluster, bases below a common ground line, then export
  one FBX (one merged mesh). No Blender handy? Unity GameObject >
  3D Object > Cylinder with the top scaled down is a rough
  stand-in, but real shards look far better. Flat faces are
  essential — do not smooth-shade your way out of facets; the
  shader ignores mesh normals and derives facet normals from the
  faces themselves.
- [ ] 2. Drag the cluster FBX into the scene. Position it so the
  shard bases sit 10–20 cm **below** the ground surface —
  protruding out of the rock, not resting on it. Tilt the whole
  cluster a few degrees off vertical; perfectly upright reads as
  manufactured.
- [ ] 3. Drag your crystal material onto the cluster in the
  Hierarchy (or onto its Mesh Renderer's Materials slot in the
  Inspector). You should see faceted translucent shards with
  visible interior veins. If it is solid flat colour, check the
  mesh actually has flat faces — a smooth high-poly mesh gives
  tiny facets and a mushy read. If pink, see first-test checklist.
- [ ] 4. Scale check: a hero cluster 1–2 m tall reads well at
  player height. If you scale the cluster up a lot, raise
  Inclusion Scale (and Frost Scale) so the interior detail grows
  with it instead of turning to mush — pattern is object-local.
- [ ] 5. Duplicate the cluster (Ctrl+D) around the scene, rotating
  and non-uniformly scaling each copy so no two look identical
  (frost pattern also re-seeds per placed object). Vary Frost per
  material copy: polished points near a path, frosty raw clusters
  in corners. For frost gathering on the shard edges, raise Frost
  Edge Cling toward 0.7–0.9 and Surface Normal Strength toward 1
  — centres stay clearer so the interior still shows.
- [ ] 6. Optional rock collar: sink a dark rough rock mesh around
  the base so shards emerge from stone. The crystal shader does
  not do the rock — use your normal rock material. Renderer
  settings per prereq 9 (Cast/Receive Shadows Off, probes Off
  unless Route E). Press Play and walk past at eye height: the
  parallax interior should slide as you move.

## Route B — Cut gem (diamond, ruby, emerald…; numbering restarts)
- [ ] 1. Use a faceted gem mesh — a brilliant cut (flat table on
  top, girdle ring, pointed pavilion below) or a simple octagonal
  cone pair. Flat faces are essential; the shader facets come
  from the geometry.
- [ ] 2. Place the gem on a pedestal, in a setting, or floating
  as a pickup. A floating gem slowly rotating (a simple Animator
  rotation, no script needed) shows off dispersion and sparkle
  best.
- [ ] 3. Drag the material on. For cut gems set Frost 0, Surface
  Normal Strength 0–0.05 (polished facet, no frost grain — and
  the cheapest settings on Quest), Clarity 0.85+, Sparkle 0.8+,
  and Dispersion by stone: diamond 1.0, ruby/sapphire 0.4,
  emerald 0.3. Or type in the Diamond/Ruby/Sapphire preset.
- [ ] 4. If the gem looks like tinted glass, lower Opacity toward
  0.55 and raise Absorption — colour should come from depth
  inside the stone, not from a coloured shell. If it looks washed
  out, do the reverse.
- [ ] 5. Small gems (under 20 cm): lower Parallax Depth to ~0.15
  so the interior does not swim, and raise Sparkle so it still
  catches the eye across a room. Renderer settings per prereq 9.
  Check glints against your main directional light direction —
  sparkle comes from that one light only.

## Route C — Stalactite ceiling crystals (numbering restarts)
- [ ] 1. Take a Route A cluster, or a single shard, and rotate it
  180° on X or Z so the points hang downward. Nothing in the
  shader assumes "up" except banding direction and the snowy
  upward-facet term (which will favour the now-upward faces), so
  hanging crystals just work.
- [ ] 2. Push the bases up into the ceiling rock by 10–20 cm,
  points hanging into the room. Vary lengths; a ceiling of
  identical drops looks like a chandelier factory.
- [ ] 3. Drag the material on. Ceiling crystals read best
  slightly frostier (Frost 0.3–0.6, Frost Edge Cling ~0.6 so frost
  gathers on the hanging edges) with a touch of Emission
  (0.15–0.35) so they glow faintly in a dark cave without a real
  light per crystal — real point lights per crystal will kill
  Quest frame rate, and this shader would not read them anyway.
- [ ] 4. Mind head clearance: keep points above 2.2 m in walkable
  areas, or players will clip their view through a shard and see
  its hollow inside up close (Cull Back: from inside, faces
  vanish). Renderer settings per prereq 9.

## Route D — Crystals embedded in a cave wall / geode (numbering restarts)
- [ ] 1. Tilt a cluster roughly 60–90° so shards point out of the
  wall toward the room, bases buried in the rock. Half-buried is
  the look — only the top third of each shard showing.
- [ ] 2. For a geode, ring many small shards inside a hollowed
  rock sphere, points inward. Keep shard count sensible (see Cost
  / limits) — one merged mesh, one material, two draw calls.
- [ ] 3. Drag the material on. Amethyst and Fluorite presets suit
  geodes; raise Banding for fluorite so the purple/green zones
  show through the points.
- [ ] 4. Check from player eye height in the Game view, walking
  past: the parallax interior should slide as you move. If the
  inside looks painted on, raise Parallax Depth toward 0.6; if it
  swims or doubles, lower it toward 0.25. Renderer settings per
  prereq 9.

## Route E — Ambient tint fallback (optional, off by default; replaces VRChat Light Volumes, numbering restarts)
VRChat's Route E installed `red.sim.lightvolumes` and sampled
baked light volumes per fragment, so a blue-lit cave tinted the
crystal blue and a warm torch room tinted it warm, varying across
the crystal itself. **None of that exists in AltspaceVR.** The
fallback here: scene SH ambient always (the VRChat Light-Volumes-
off look), plus baked Light Probes for per-room tint, plus an
optional ambient multiplier. No package, no install order.
- [ ] 1. Start from a working crystal (Routes A–D) with the tint
  **off** and the colours looking right. The fallback multiplies/
  replaces ambient — it does not replace tuning Base/Deep colour,
  Emission and Environment Intensity first.
- [ ] 2. Decide the ambient source. **Scene ambient** (simplest):
  leave the crystal's Light Probes **Off**; ambient comes from
  Window > Rendering > Lighting > Environment ambient, the same
  for every crystal in the world. Set that ambient to your
  world's overall light colour first.
- [ ] 3. **Baked-probe ambient** (per-room tint): place Light
  Probe Groups covering each crystal area (blue cave, warm torch
  room), bake lighting, set each crystal's Mesh Renderer > Light
  Probes to **Blend Probes**. The probe is sampled at the
  renderer's position — one ambient for the whole placed crystal,
  however big the cluster is. A cluster straddling two rooms gets
  one room's tint; split it or accept it. This is per object, not
  per fragment like Light Volumes — that is the loss, stated
  plainly.
- [ ] 4. Select the crystal material and tick **Use Ambient
  Tint** only if you want to scale the ambient: Ambient Tint
  Strength 1 = unchanged, 0 = no ambient (crystal lit by glints/
  emission/environment only), 2 = double. No install order to get
  wrong: on/off both compile, there is no package whose absence
  makes it pink. (VRChat note: Light Volume Strength 0 meant
  "untinted, ambient unchanged"; here strength 0 with the toggle
  on means ambient removed — the maths differ, see Deviations.)
- [ ] 5. Press Play. Compare toggle off/on and Blend Probes on/
  off. A neutral white ambient correctly produces almost no
  change — that is the fallback working, not a bug. Retune
  Emission/Environment Intensity after; ambient magnitude in URP
  may differ from what you expect, and this is unverified in
  headset.
- [ ] 6. No visible change? Check in order: toggle on (if scaling
  was intended), strength not 1, scene ambient not black/white-
  neutral, Light Probes setting matches step 2/3, probes actually
  baked and covering the crystal (step 3), material is the copy
  actually on the renderer.
- [ ] 7. Cost: one SH evaluation per fragment (already paid with
  the toggle off) — free next to the noise work. What it will
  never do: vary across one crystal, react to lamps/point lights,
  or follow time-of-day unless your ambient/probes themselves
  update (realtime probes do not update on Quest). For lamp-lit
  crystal pockets, fake it: separate material copy with warmer
  Base Colour / higher Emission near the lamp.

## Preset values (type into the material)
Exact Inspector values, audited 16 Dec 2026 against the VRChat
README/preview presets. Colour Shift is 0 for every preset (use
it to sweep hue from any preset; preview preset buttons do not
reset it — set it back to 0 by hand). Use Ambient Tint OFF,
Ambient Tint Strength 1 for every preset. Colours as hex (preview
uses hex raw; Unity colour pickers are sRGB-aware — type the hex
into the picker). Start from shipped defaults (Emerald), then
apply the row; every column is listed, nothing is left to guess.

| Preset | Base | Deep | Clarity | Absorption | Opacity | Banding | Opal | Frost | FrostScale | NormalStrength | NormalScale | EdgeCling | Env | FresnelStrength | FresnelPower | Parallax | Inclusions | InclusionScale | Sparkle | Dispersion | Emission | Pulse |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| Emerald | #12b76a | #045c36 | 0.8 | 1.0 | 0.82 | 0 | 0 | 0.15 | 3 | 0.55 | 6 | 0.45 | 1 | 1 | 2.6 | 0.45 | 0.55 | 2.2 | 0.9 | 0.35 | 0.18 | 0 |
| Amethyst | #9b5de5 | #4a148c | 0.78 | 1.0 | 0.82 | 0.25 | 0 | 0.3 | 3 | 0.5 | 6 | 0.55 | 1 | 1 | 2.6 | 0.5 | 0.5 | 2.2 | 0.8 | 0.4 | 0.22 | 0 |
| Ruby | #e0113c | #6d0018 | 0.85 | 1.15 | 0.8 | 0 | 0 | 0.05 | 3 | 0.05 | 6 | 0.25 | 1.1 | 1.1 | 2.8 | 0.4 | 0.3 | 2.4 | 1.0 | 0.45 | 0.2 | 0 |
| Sapphire | #2456e6 | #0a1e6e | 0.85 | 1.1 | 0.8 | 0 | 0 | 0.05 | 3 | 0.05 | 6 | 0.25 | 1.1 | 1.1 | 2.8 | 0.4 | 0.28 | 2.4 | 1.0 | 0.45 | 0.18 | 0 |
| Diamond | #f4f8ff | #9fb6cc | 0.95 | 0.35 | 0.55 | 0 | 0 | 0 | 3 | 0 | 6 | 0.2 | 1.3 | 1.3 | 3.0 | 0.35 | 0.15 | 2.6 | 1.2 | 1.0 | 0.1 | 0 |
| Clear Quartz | #eef4f2 | #8fa5a0 | 0.88 | 0.45 | 0.62 | 0 | 0 | 0.35 | 3.5 | 0.8 | 7 | 0.7 | 1 | 1 | 2.6 | 0.55 | 0.6 | 2.0 | 0.7 | 0.5 | 0.12 | 0 |
| Citrine | #f5a623 | #8a4d00 | 0.82 | 1.0 | 0.8 | 0.15 | 0 | 0.2 | 3 | 0.4 | 6 | 0.4 | 1 | 1 | 2.6 | 0.45 | 0.45 | 2.2 | 0.85 | 0.4 | 0.22 | 0 |
| Opal | #f2ede4 | #b8c4c9 | 0.55 | 0.5 | 0.88 | 0 | 1.0 | 0.45 | 2.5 | 0.35 | 5 | 0.4 | 1 | 0.9 | 2.2 | 0.3 | 0.35 | 1.8 | 0.6 | 0.3 | 0.25 | 0 |
| Obsidian | #23262b | #050607 | 0.06 | 1.4 | 1.0 | 0 | 0 | 0.08 | 3 | 0.05 | 6 | 0.2 | 1.2 | 1.2 | 3.2 | 0.15 | 0.2 | 2.4 | 1.0 | 0 | 0.02 | 0 |
| Rose Quartz | #f7b8c4 | #c96f84 | 0.6 | 0.7 | 0.86 | 0 | 0 | 0.5 | 3 | 0.7 | 6 | 0.6 | 0.9 | 0.9 | 2.2 | 0.4 | 0.55 | 2.0 | 0.5 | 0.25 | 0.2 | 0 |
| Aquamarine | #5fd4d0 | #14707e | 0.86 | 0.8 | 0.74 | 0 | 0 | 0.1 | 3 | 0.2 | 6 | 0.35 | 1.05 | 1.05 | 2.7 | 0.45 | 0.3 | 2.3 | 0.9 | 0.45 | 0.16 | 0 |
| Imperial Topaz | #ff8c3b | #93390a | 0.84 | 1.05 | 0.8 | 0 | 0 | 0.05 | 3 | 0.05 | 6 | 0.25 | 1.1 | 1.1 | 2.8 | 0.4 | 0.3 | 2.4 | 1.0 | 0.5 | 0.2 | 0 |
| Peridot | #a8d61e | #4d7300 | 0.84 | 0.95 | 0.78 | 0 | 0 | 0.08 | 3 | 0.15 | 6 | 0.3 | 1.05 | 1.05 | 2.7 | 0.42 | 0.35 | 2.3 | 0.95 | 0.45 | 0.18 | 0 |
| Garnet | #a41226 | #42030d | 0.8 | 1.25 | 0.84 | 0 | 0 | 0.08 | 3 | 0.15 | 6 | 0.3 | 1.05 | 1.05 | 2.8 | 0.4 | 0.35 | 2.3 | 0.95 | 0.4 | 0.16 | 0 |
| Fluorite | #7fd8a4 | #5b2ea6 | 0.8 | 0.9 | 0.8 | 0.75 | 0 | 0.25 | 3 | 0.45 | 6 | 0.5 | 1 | 1 | 2.6 | 0.5 | 0.5 | 2.1 | 0.75 | 0.4 | 0.24 | 0 |
| Frosted Ice Crystal | #cfeaff | #5f93c4 | 0.7 | 0.55 | 0.78 | 0 | 0 | 0.85 | 4.5 | 1.4 | 9 | 0.85 | 1 | 1.1 | 2.4 | 0.5 | 0.65 | 2.0 | 0.65 | 0.55 | 0.2 | 0 |

## Route — upload check (numbering restarts)
- [ ] 1. Play-test in editor: crystals faceted and translucent,
  interior slides as you move, frost on edges not uniform rim,
  no pink, no Console errors. Check a rear shard behind a front
  shard is hidden (by design) and any glass/water that must show
  through is queued 2999 or less. (Flat Play cannot reveal
  one-eye stereo faults or Quest overdraw cost — headset check
  is step 6.)
- [ ] 2. Open Creator SDK > Builder (or Open Builder in Setup).
  Tabs: World / Inventory / Snippet bundles / Avatars — stay on
  World.
- [ ] 3. Sign in: Sign in opens altvr.app/link — enter the code
  shown.
- [ ] 4. Drop the .unity scene onto the drop area. Pick the world
  in the World dropdown, or Create one. Builder-created worlds
  are Private by default. Add a spawn point if the scene has none
  (GameObject > BS > Player > Spawn Point) or players land at
  origin.
- [ ] 5. Tick Upload after building if you want one press, then
  Build & upload (other buttons: Build / Upload web files /
  Upload all / Analyze bundle). Read checklist and Logs pane;
  press Re-check after fixing anything. Watch: Materials (empty
  slots, broken shaders, Built-in pipeline shaders pink), VR
  shaders (hand-written pass eye / read screen textures per eye),
  Shader stripping (Strip Unused Variants), Reflection probes
  (realtime flagged; Probe Blending/Box Projection), Scene size
  (~1M tris / 1024MB textures), Android textures <= 2048
  compressed. First build is slow (platform imports + shader
  compilation for Vulkan/GLES3 and D3D11/D3D12/Vulkan); later
  builds use the shader cache. Crystal geometry is chunky shards
  — scene size is not the crystal's problem; screen coverage and
  renderer count are.
- [ ] 6. After confirmation, visit via WORLDS > MY WORLDS or Enter
  world. Check in Altspace on PC and standalone Quest, both eyes:
  each route used, front-surface-only behaviour with overlapping
  shards, frost edge cling, ambient fallback if used, 30+
  seconds, frame time with a hero cluster filling the view. After
  a re-upload, wait/rejoin past the ~5-minute scene cache before
  judging a fix.
- [ ] 7. If upload validation rejects custom shaders/materials,
  stop and report the exact message from checklist/Logs — do not
  substitute the VRChat Built-in shader, and do not try to add a
  Light Volumes package.

## Standalone Quest budgets (official docs, checked 16 Dec 2026)
Source: SideQuestVR/CreatorSDK Docs/reference/performance.md,
building-in-unity/builder.md, publishing.md,
getting-started/installation.md, components/rendering.md.
- Build for Quest first. Quest: Forward rendering, max 4 extra
  lights per object, only the main directional light casts
  shadows (hard, 1 cascade, 1024), Vulkan with GLES3 fallback. No
  SSAO/decals on Quest; hard shadows only. This shader reads the
  main directional light only (glints/wrapped diffuse, no shadow
  receive) plus SH ambient; it spends none of the extra-light
  budget and casts/receives no shadow.
- Realtime reflection probes do not update on Quest (probe Type:
  Baked). Keep Probe Blending + Box Projection on in URP assets
  including Android, or probes will not blend/box-project in the
  app even though the app has both on. This crystal reads
  reflection probes never (procedural environment gradient), light
  probes only via Route E Blend Probes ambient.
- Scene size checklist warns above ~1,000,000 triangles or
  >1,024 MB textures for the whole world — Quest budget ceilings,
  not targets. Crystal geometry should be chunky (hundreds of
  tris per cluster, no textures); its cost is fragment coverage
  of front surfaces × noise work, which no checklist measures —
  judge in headset.
- Android textures >2048 warn; uncompressed >=1024 warn. Set
  Android Max Size <= 2048, compressed (no mandated ASTC block
  size documented; 1024×1024 is plenty for most Quest textures).
  This shader has no textures, so none of that budget is spent
  here.
- Strip Unused Variants: Project Settings > Graphics > URP >
  Additional Shader Stripping Settings. This shader declares
  instancing and four local toggle variants (ambient tint + 3
  Performance toggles, up to 16 combinations before instancing);
  stripping keeps only combinations your materials use.
- Upload limits: docs conflict on `asset.world` — **1 GiB**
  (Publishing) vs **300 MB** (Troubleshooting). **Plan to 300
  MB** until SideQuest clarifies. index/script 10MB, other web
  files 50MB each. This shader + materials are kilobytes.
- Materials checklist flags empty slots, broken shaders and
  Built-in pipeline shaders (pink); VR shaders checklist checks
  the stereo macros. Opaque/depth textures are off on Quest —
  this shader reads neither (depth pre-pass writes hardware
  depth; it samples no depth texture).
- No official draw-call limit found in the inspected docs —
  unverifiable, not invented here. No custom-shader ban; custom
  shaders are documented. Each crystal renderer is **two** draws
  (depth + colour); merge clusters into one mesh/material, share
  one material per look, keep renderer count modest, never
  Batching Static.

## Cost / limits (stated plainly)
Queue Transparent (3000), two passes per renderer: depth-only
pre-pass (vertex + depth, colour masked off) then colour at
ZTest Equal over the front surface's screen coverage, in both
eyes. Overlapping shards behind the front surface are rejected
before colour shading, so overdraw is largely designed out — the
expensive case is a hero cluster filling the view with
all-features-on settings (frost + micro-normal + banding + opal +
dispersion + sparkle: ~128 noise-hash evaluations/pixel worst
case — surface 48 + interior 48 + banding 16 + opal 16; heaviest
shipped preset ~112, diamond ~48, emerald/frosted ~96). These are
invocation counts, not measured frame times. Discipline, in order:
Frost / Surface Normal Strength 0 on background crystals (gates
the frost/micro-normal noise entirely); merge clusters, fewer
renderers; smaller screen coverage; Banding/Opal/Dispersion 0
where the stone does not need them.

**Optimisation pass 17 Dec 2026 — findings first.** Audited from
the shader code; invocation counts only, **no frame-time gain is
claimed**. If you have an earlier copy of this shader, keep it
beside this version and compare in the same scene, same crystal
coverage and same standalone Quest headset (both eyes) before
judging any difference; check the 4 toggle states match before
judging look or cost.
Cost drivers: no texture samples at all, so ALU/hash bound, not
bandwidth bound — one `noise3` = 8 `hash31` evaluations, one
`fbm` = 16; default Emerald = frost fbm 16 + surface height 32
(fbm 16 + ridged noise 8 + grain noise 8) + three interior fbm
layers 48 = ~96 hash evaluations/pixel, plus 1 glint hash when
Sparkle is on and frost has not killed the glint. Also per pixel:
facet-normal/edge-line/micro-normal screen-space derivatives and
several normalises, rim `pow(2.2)` under edge cling, body
`pow(1.4)`, variable-power specular `pow` (26–240), dispersion
shared `log2`/`exp2` plus hue-shift `sincos`/matrix (opal hue
shift likewise when on), `SampleSH(N)` per pixel — N is
micro-perturbed, so ambient cannot be hoisted to the vertex stage
without changing the look; it is the SH replacement for removed
Light Volumes, and the optional tint multiply on it is trivial.
Five interpolated varyings (world/local position, two packed
colour/seed values, light direction); vertex work trivial. Two
UniversalForward draws per renderer with stereo instancing macros
in both passes — draws are not doubled per eye, fragment coverage
is paid in both eyes; transparent alpha blending on the front
surface. No ShadowCaster/DepthOnly/motion-vector pass exists, so
URP shadow/depth renders skip this shader; no additional lights,
shadow sampling, lightmap or fog is read; no Scene Color/Depth.
Depth pre-pass + `ZTest Equal` + no discard/depth write in the
colour pass lets occluded fragments be depth-rejected before
colour shading (hardware early-depth, driver dependent,
unmeasured). Uniform feature gates are coherent across a draw;
per-pixel frost grain/glint branches and the frost-veiled interior
branch can diverge across a quad.
Applied at defaults, output-identical exact-zero/reuse only:
frost fbm skipped when Frost is exactly 0 and edge cling off;
frost/upward maths skipped at Frost exactly 0; interior base
coordinate hoisted out of the layer loop; vein/cloud vs core
terms computed only when Inclusions / Emission respectively are
above 0; grazing term computed once, reused by opal/fresnel/
alpha; pulse sine skipped at Pulse exactly 0; `SampleSH` skipped
when ambient tint is on with strength exactly 0. **No half
precision added, no precision converted** — existing half/float
split preserved. No existing property was converted between uniform
and keyword, so saved materials keep their values.
Opt-in cheaper options, all **default off**, Inspector-only,
quality-changing — use on background crystals first, preview does
not show them: **Performance: Single Interior Layer** (one
parallax fbm layer instead of three, saves 32 hash
evaluations/pixel, interior flatter with vein/cloud/core rescaled
to roughly match mean/max brightness); **Performance: Simple
Frost Height** (single-fbm surface height, saves 16, less
crystalline grain detail); **Performance: Fast Sparkle** (skips
frost-grain and hard-glint chains plus glint hash, keeps main
specular, less sparkle). All three on at Emerald settings: ~48
hash evaluations/pixel instead of ~96, by count only. Each is a
`shader_feature_local` keyword; only used combinations compile.
**Keyword toggles vs uniform gates — what is saved where.** The
4 toggles (Use Ambient Tint + the 3 Performance toggles) are
`shader_feature_local` keywords: each defaults **off**, is
**Inspector-only** (the web preview always shows the
full-quality, ambient-untinted look and cannot show what a
toggle changes), and ticking one saves that keyword choice on
that material asset, selecting a compiled variant in which the
skipped work is compiled out — Single Interior Layer skips 2 of
the 3 interior fbm layers (flatter interior), Simple Frost
Height skips the ridged + grain noise in the surface height
(less grain detail), Fast Sparkle skips the frost-grain and
hard-glint chains and the glint hash (less sparkle, main
specular kept), Use Ambient Tint adds the ambient multiplier
(strength 1 unchanged / 0 none / 2 double; Ambient Tint Strength
itself is a uniform value saved on the material, no extra
variant, and only acts while the toggle is ticked). Only
combinations your materials actually use need to compile, so
keep Strip Unused Variants on. The slider controls are
different: uniform values saved on the material with no extra
variant, branching on the value at draw time (threshold
>0.001) — setting Frost *and* Surface Normal Strength to 0, or
Banding / Opal / Sparkle / Emission to 0, skips that block's
noise work without any keyword change. No existing property was
converted between uniform and keyword in the optimisation pass,
so materials saved with an earlier copy keep their values.
Limits, plainly: no real
refraction (parallax interior is a fake — up close it slides like
a hologram, not bent light); rear shards never visible through
front shards; transparents that must show through need queue
<=2999, transparents behind at queue 3000+ depth-test against
the crystal front; Cull Back — from inside a shard you see
through its walls (keep points out of head reach, Route C);
lighting is main directional + SH ambient + procedural
environment only — lamps/point/spot lights never affect it, no
shadow receive, no Light Volumes spatial tint (VRChat-only, Route
E is the fallback); pattern is object-local (non-uniform scale
stretches detail); scene fog is not applied to the crystal (as
the original — distant crystals will not fog with the room; tint
Base Colour/Emission down for distance if needed). Forward
rendering on Quest per SDK Setup. Test in the Quest headset, both
eyes, hero cluster filling the view.

## Separate pieces (not in this shader)
A shader is only the surface. None of the following is included
or promised; each is separate work, and C# scripts / Udon do not
run in published Altspace worlds (world JavaScript or Visual
Scripting are the documented routes — all unverified here, keep
them out of the first test):
- **Spatial light tinting (true Light Volumes equivalent):** does
  not exist in AltspaceVR as far as documented; baked Light
  Probes per placed crystal (Route E step 3) are the workaround,
  not an equivalent.
- **Lamp/point-light crystal glow:** fake with a warmer material
  copy + Emission near the lamp (Route E step 7); no additional
  light is read by this shader.
- **Real refraction / see-through rear shards:** needs Scene
  Color/depth sampling, which is off on Quest — not a settings
  change, a different (Windows-only) shader. Not included.
- **Pickup / inventory gem:** putting this on an inventory object
  triggers the Safe-level BS/Mobile replacement for other
  players' copies (see Custom shaders); world-scene placement is
  the supported route here.
- **Animated growth / colour events:** driving material
  properties from world JavaScript / Visual Scripting is
  unverified; never drive a shared material — duplicate first.
  Animator rotation/position needs no script and is fine.
- **Mirror handling:** a full mirror doubles rendering and
  transparent coverage with it. Mirror off by default/toggle, or
  crystals on their own layer excluded from the mirror's Reflect
  Layers — scene setup, not shader.

## Deviations from VRChat version (stated plainly)
- **Light Volumes removed — the drastic change, fallback
  stated.** VRChat _UseLightVolumes/_LightVolumeStrength sampled
  `LightVolumeSH_L0(worldPos)` per fragment (spatially varying
  ambient, needs red.sim.lightvolumes; toggle on without the
  package was a compile error by design). Altspace has no such
  package/system. Replaced by _UseAmbientTint/
  _AmbientTintStrength: ambient is always scene/probe SH
  (`SampleSH(N)`, the VRChat Light-Volumes-off ambient), baked
  Light Probes (Blend Probes) give per-placed-crystal room tint,
  and the toggle/strength optionally multiply that ambient
  (1 unchanged / 0 none / 2 double). Lost: per-fragment spatial
  variation across one crystal, lamp-volume colour. Kept:
  off-by-default look identical to VRChat-off, presets unchanged,
  no package/install-order pink risk. Strength maths differ from
  VRChat (there, 0 = untinted ambient unchanged; here, toggle on
  + 0 = ambient removed). Preview reflects this: the pair stays
  Unity-only, relabelled ambient tint — the VRChat preview never
  showed a spatial Light Volumes gradient, so none is removed
  and none must be added (see Properties).
- Pipeline: URP Core.hlsl + Lighting.hlsl (GetMainLight +
  SampleSH), TransformObjectToHClip / TransformObjectToWorld /
  TransformWorldToObjectDir / GetCameraPositionWS, CBUFFER
  UnityPerMaterial (28 properties in Properties order), half4
  output (was fixed4), maths/constants otherwise unchanged —
  including derivative facet normals, frost edge-cling mask,
  micro-normal, parallax interior, gating thresholds, multiply-
  chain pows, shared log2/exp2 dispersion. Tags gain
  RenderPipeline=UniversalPipeline; IgnoreProjector dropped
  (Built-in projector concept, no URP equivalent); Queue
  Transparent / Blend / ZWrite / ZTest Equal / Cull Back / LOD
  100 kept in both passes. Both passes LightMode UniversalForward
  (was ForwardBase). FallBack "Transparent/Diffuse" → FallBack
  Off; no ShadowCaster/DepthOnly added (transparent original had
  neither in-shader) — crystals cast no shadows even if ticked,
  Windows depth texture has no crystal (SSAO/decals miss it;
  Quest has neither). Scene fog: none applied, as original.
- Instructions: Route E rewritten (ambient tint fallback, no
  VCC/package steps); no Udon; interaction/events rerouted to
  JS/Visual Scripting as unverified separate pieces; Altspace
  budgets replace VRChat guidance; steps updated for Unity
  6000.3.21f1. Routes A–D values unchanged.
- Everything else — maths/constants, 23 of the original 25
  properties line-identical (plus 3 default-off Performance
  toggles added 17 Dec 2026), 16 presets, forms, two-pass
  front-surface design — unchanged. The ambient-tint fallback IS a drastic
  Altspace change versus a Light-Volumes-on VRChat world, and the
  page/preview must state it as above; versus the default
  Light-Volumes-off look there is no visual change to reflect.

## Verification status (honest)
- Property/preset parity audited against CrystalGemQuest.shader,
  its README and the preview controls (big Colour Shift slider +
  20 sliders + 2 colour pickers = 23 of 28 live, 5 Inspector-only
  (ambient pair + 3 Performance toggles), 4 viewer-only form
  buttons, Emerald active on load, preset buttons do not reset
  Colour Shift), 16 Dec 2026, optimisation pass 17 Dec 2026.
  First 23 Properties lines identical; next header + two
  properties renamed/repurposed for the ambient-tint fallback;
  Performance header + 3 default-off toggles appended; 28
  properties declared in the CBUFFER in order; shading maths
  constants checked against the original; Light Volumes include/
  keyword/sample code removed, no reference to
  red.sim.lightvolumes remains in shader code.
- Instruction labels checked against Creator SDK docs listed
  above, 16 Dec 2026.
- NOT verified: Unity 6000.3.21f1 shader compile, Altspace
  Builder upload validation, in-Altspace look (including ambient-
  tint/probe magnitude and two-pass depth behaviour), Quest frame
  time.

## First test checklist / likely errors
- [ ] Pink: wrong pipeline (Built-in project / VRChat file) or
  shader compile error; copy the exact Console line. There is no
  package whose absence makes this pink — ambient tint on/off
  both compile (unlike VRChat Light Volumes).
- [ ] Solid flat colour / mushy facets: mesh is smooth high-poly
  or faces are tiny; use chunky flat-faced shards/gem (prereq 8,
  Route A step 1). Material not applied also reads solid — check
  the Materials slot.
- [ ] Rear shard invisible through front shard: by design (depth
  pre-pass + ZTest Equal). Rearrange the cluster or accept the
  parallax interior as the depth read; there is no setting for
  see-through rear shards on Quest.
- [ ] Glass/water behind crystal clipped by its silhouette:
  transparents at queue 3000+ depth-test against the crystal
  front surface. Queue what must show through at 2999 or less, or
  accept the occlusion (sorting, Cost / limits).
- [ ] Crystal invisible / hollow from inside: camera inside the
  shard (Cull Back) or renderer disabled/layer culled. Keep
  points out of head reach (Route C step 4); check Default layer
  (prereq 9).
- [ ] Too dark in cave: raise Emission (0.2–0.5) and Environment
  Intensity before adding lights (lamps do not light it). Check
  a main Directional Light exists and scene ambient is not black.
  A crystal with zero light and zero emission is a silhouette —
  correct behaviour, not a bug.
- [ ] Frost looks like white plastic: Frost too high for the
  stone, or Frost Edge Cling 0 spreading it evenly. Lower Frost,
  raise Edge Cling toward 0.6–0.9 so centres clear.
- [ ] Interior swims/doubles or looks painted on: Parallax Depth
  too high (small gems ~0.15) or too low (hero clusters toward
  0.6). Inclusion Scale mismatched to object size reads as mush
  or noise — match scale to crystal size (Route A step 4).
- [ ] Ambient tint does nothing / wrong room tint: toggle/
  strength/ambient/Light Probes setting (Route E step 6). Neutral
  ambient = correctly near-no-change. One tint per placed crystal
  is expected — do not look for Light Volumes.
- [ ] Crystal ignores lamps / room colour changes: by design
  (main directional + SH ambient only, no Light Volumes in
  Altspace); fake lamp pockets with warm material copies (Route E
  step 7).
- [ ] Frame rate drop: Frost/Surface Normal Strength 0 on
  background crystals first, then merge clusters/fewer renderers,
  then screen coverage. Judge with a hero cluster filling the
  Quest view, both eyes.
- [ ] No shadow from crystal / crystal not shadowed by rock: by
  design (no ShadowCaster pass, no shadow receive). Fake contact
  grounding with the rock collar / dark base material (Route A
  step 6).
- [ ] Builder Materials/VR shaders fail: stereo macros are in the
  .shader file (both passes); empty material slots and Built-in
  shaders are flagged. Record exact checklist/Logs message.
- [ ] Passthrough hole wrong / Safe warning: shader writes no
  stencil bit 128; Safe BS/Mobile applies to avatars/inventory,
  not this world material. Do not put it on an inventory gem
  expecting the custom shader for Safe players.
- [ ] Upload size fail: keep asset.world under 300 MB (docs
  conflict 1 GiB vs 300 MB); crystal itself is kilobytes. One eye
  only: stereo macros are in the .shader file; record Builder
  VR-shaders message; check in headset, not Play mode. Pink on
  one platform only: missing graphics-API variants — Setup
  Graphics APIs fix, rebuild. Old version after re-upload:
  ~5-minute scene cache; wait and rejoin before judging.

## References
- Technique: screen-space derivative facet normals, derivative
  bump mapping (Mikkelsen-style height-gradient normal
  perturbation) of a procedural noise height field, noise-broken
  frost edge-cling mask, three-layer parallax fbm interior,
  absorption body colour, fresnel + chromatic dispersion, opal
  hue-sweep patches, depth pre-pass + ZTest Equal front-surface
  shading, hue-sweep colour shift, implemented for this shader
  series; no third-party code copied. VRChat original optionally
  sampled VRC Light Volumes ambient (red.sim.lightvolumes,
  VRChat-only); Altspace port replaces it with scene/probe SH
  ambient + optional ambient multiplier — see Deviations. Preview
  forms, rock and cave scenery are procedural preview geometry —
  in Unity the material goes on your own faceted mesh in your own
  scene.
