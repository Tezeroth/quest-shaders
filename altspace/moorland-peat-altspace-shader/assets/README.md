# Moorland Peat — AltspaceVR (URP port)

AltspaceVR port #19 of Quest/MoorlandPeat (Quest Shader #19). A
grassy peat moorland smart material in one drag-and-drop material:
tufty moor grass in olive, straw and russet over dark wet peat,
sphagnum moss patches, heather bloom tint, wetness darkening and
sheen in the peat hollows, puddle glints, slope peat on steep
faces, and a far-distance fade that melts the tiling into one moor
colour at the horizon. A tileable 2K texture set (albedo / normal /
ORM, included) is projected triplanar from world space, so the mesh
needs no usable UVs and no tangents — only normals. Five presets:
Dry summer moor, Wet winter peat, Heather bloom, Burnt moor, Boggy
sphagnum. Same 32 properties, ranges, defaults and presets,
rewritten for URP includes and HLSL syntax. **No GrabPass, no Scene
Color, no Scene Depth / depth texture read, no opaque texture, no
tessellation, no runtime scripts** — one opaque forward pass plus
ShadowCaster and DepthOnly. 1 Unity unit = 1 m; one texture tile
covers Tile size metres (default 20 m).

**Read this first:** three things decide whether this works.
1. **All three textures, exact import settings.** The material is
   the texture set plus the shader, not the shader alone. Albedo
   sRGB on; Normal as Texture Type Normal map; ORM sRGB off
   (R = occlusion, G = roughness, B = tuft mask — metallic is 0,
   peat is not metal, so blue carries the mask the grass/wetness
   logic needs). All three: Wrap Repeat, Filter Trilinear, mip
   maps on. Wrong sRGB on any one washes out or darkens the moor;
   mip maps off makes it shimmer badly at distance. Steps are in
   common prerequisites 7–9 — do not skip them.
2. **Static ground mesh, triplanar by default.** The pattern is
   world-anchored in metres, so it goes straight onto terrain
   meshes, banks and peat hags with no UVs — and would swim across
   a moving object. Moving objects need UV mode (Route B). Use a
   ground **mesh**: putting this custom shader in a Unity Terrain
   component's material slot is unverified (the Terrain system
   expects its own splat-layer passes) — export your terrain to a
   mesh first. Judge tile size standing at eye height, not from
   above.
3. **One directional light + ambient + reflection probe only.**
   Point/spot lamps never light this shader, and it receives no
   shadows (it casts them). The wet sheen comes from a baked
   Reflection Probe over the moor; without one it falls back to
   the scene default reflection and looks flatter. Ambient is
   scene SH (or one baked-probe ambient per renderer) — there is
   no lightmap sampling in the shader, so baked light/shadow
   detail does not land on the ground itself. Plan the scene
   lighting around that (Route C).

**Not verified:** not compiled in Unity 6000.3.21f1, not Altspace
Builder upload-validated; in-Altspace look, Quest frame time and
both-eyes stereo are not measured (see Verification status).

## Target workflow
- Relaunched AltspaceVR Creator SDK **4.0.46** (SideQuest package
  registry, published 13 Dec 2026). GitHub main/docs may lag
  (4.0.44/4.0.45 wording) — installer/registry is authoritative
  for latest.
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
ground. (If you later put it on an inventory object or avatar,
Safe copies would need a BS/Mobile replacement and the moor maths
would be left behind.) Documented support is not the same as this
file having passed upload validation — that is still untested
(below). No C# is included or needed: the mesh, material,
textures and scene objects are what the Builder builds in.

## Files
- `MoorlandPeatAltspaceURP.shader` — Shader `Altspace/MoorlandPeat`,
  Queue Geometry (opaque), Cull Back, ZWrite On, UniversalForward
  + ShadowCaster + DepthOnly passes, LOD 200.
- `MoorlandPeat_Albedo_2K.jpg`, `MoorlandPeat_Normal_2K.jpg`,
  `MoorlandPeat_ORM_2K.jpg` — tileable 2048×2048 texture set,
  ORM-packed (R = occlusion, G = roughness, B = tuft mask).
  Byte-identical copies of the VRChat download's textures. No
  generator, no scripts, no mesh supplied — bring your own ground
  mesh (routes say what shape).
- This README.

## Properties (identical names/labels/ranges/defaults to VRChat version)
32 properties (whole Properties block line-identical to the
VRChat version, including all 8 `[Header]` lines):
_AlbedoTex (white; slot must be filled) · _NormalTex (bump) ·
_ORMTex (gray) · _TileSize 20 (15–60 m per repeat) ·
_Triplanar 1 = on · _TriplanarSharpness 6 (1–16) · _UvScale 40
(0.1–200, UV mode only) · _GrassAmount 1 (0–1.6) · _TuftMerge
0.45 (0–1) · _ClumpHeight 0.5 (0–1) · _DetailAmount 0.65 (0–1) ·
_GrassTint (1, 1, 1) · _PeatColor (0.16, 0.10, 0.06) ·
_SlopePeat 0.7 (0–1) · _OverallTint (1, 1, 1) · _HeatherAmount
0.25 (0–1) · _HeatherColor (0.49, 0.29, 0.48) · _HeatherScale
0.16 (0.02–2 per metre) · _ColourVariation 0.45 (0–1) ·
_VariationScale 0.07 (0.01–1 per metre) · _Seed 7 (0–50) ·
_Wetness 0.45 (0–1) · _WetDarken 0.55 (0–1) · _PuddleAmount 0.25
(0–1) · _NormalStrength 1 (0–2.5) · _RoughnessScale 1 (0.2–1.6) ·
_ReflectionStrength 0.7 (0–2) · _Specular 0.6 (0–2) ·
_SunIntensity 1 (0–2) · _AmbientStrength 1 (0–2) ·
_FarFadeDistance 90 (10–400 m) · _FarColor (0.36, 0.36, 0.22).

Defaults are the default starting look (no preset is exactly the
defaults; Dry summer moor is closest). Preview mapping: the web
preview's 23 sliders + 5 colour pickers + Triplanar select in
7 groups (Texture & projection 3 sliders + select, Grass peat &
moss 5 sliders + 3 colours, Heather bloom 2 + 1, Colour variation
3, Wetness 3, PBR response 6, Distance fade 1 + 1) map to Unity
properties — **29 of 32 shown**. Of those, **27 actually change
the preview**: the preview is always triplanar, so the Triplanar
toggle and UV scale are shown for completeness but only take
effect in Unity. **3 Inspector-only properties**: the texture
slots _AlbedoTex / _NormalTex / _ORMTex (the preview loads the
same three JPGs you download). **2 viewer-only sliders**: Sun
azimuth (−180–180, default −35) and Sun elevation (4–80, default
32) — in Unity the sun is your scene's directional light, so
preset sun elevations below mean "rotate your directional light
to roughly that elevation", not a material value. Groups are
collapsible; the first two start open. Preview load state =
shader defaults for every slider, **no preset button
active**, with colour pickers as hex whose bytes equal the shader
numbers (Grass tint #ffffff, Peat #291a0f, Overall #ffffff,
Heather #7d4a7a, Far #5c5c38) converted with a pow-2.2
sRGB→linear step in the preview — so preview peat/heather/far
colours render darker and more saturated than the untouched
shader defaults in Unity; typing the same hex into Unity's
sRGB-aware colour picker reproduces the preview side. Preset
buttons are **partial**:
each applies only its listed values (12–13 preview controls:
11–12 material values plus the viewer sun elevation) and does
**not** reset anything else, so switching presets in the preview
leaves leftovers from the previous one. To reproduce a preset
exactly, in preview or Unity: start from shader defaults, then
apply the row in Preset values. **No drastic Altspace change to
reflect in the preview**: same maths, textures and look as VRChat
(pipeline/includes changed under the hood; see Deviations) — the
preview needs no Altspace-specific visual change, only the
approximation statement. Preview is a WebGL approximation, not a
Unity URP / Quest render: it samples the actual downloadable 2K
textures triplanar over a procedural rolling-moor heightfield
with a procedural sky, fixed sun/ambient/reflection/fog terms;
see the page spec for the full list.

## How it works
Per pixel, the texture set is sampled on each triplanar axis
carrying weight (flat ground: the Y axis only; steep hag faces
blend in a side axis and shed their grass to bare peat via
_SlopePeat), or once through the mesh UVs in UV mode. Tuft clumps
are irregular and domain-warped in the textures so the repeat does
not read as a grid; large-scale colour-variation and heather noise
patches (world XZ, seed-rolled) break the repeat up further at
middle distance, and the far fade melts detail into _FarColor so
tiling never shows across a big terrain. **Tuft merge**
(_TuftMerge, default 0.45) mixes a mip-biased blurred sample of
albedo + ORM in only around tuft edges and the gaps between tufts,
expands the tuft mask into those bridges (so wetness/heather/
grass-amount treat them as grass) and softens tuft-rim normals —
tuft centres keep their sharp detail; 0 = separate tufts over
dark peat channels, 1 = one continuous moor; tileable, **gated**:
at 0 (threshold ≤0.001) its blurred taps and merge maths are
skipped by a uniform branch, leaving separate tufts. **Clump height** (_ClumpHeight, default 0.5) exaggerates
clump slopes in the normal in proportion to the tuft mask, deepens
occlusion in the gaps, and lifts/slightly smooths clump tops —
shading only, silhouettes do not move, no extra taps, **gated**
at ≤0.001 (uniform branch).
**Close-up detail** (_DetailAmount, default 0.65) re-samples the
grassy strand normal at a fixed 2 m repeat whatever the tile size,
blended into the normal plus a little albedo breakup, strongest on
the tufts, faded out between 6 m and 18 m so it never shimmers at
distance — that is what keeps close-ups crisp even at a 60 m tile;
**gated**: at 0 (≤0.001) the detail tap is skipped; while on
it adds +1 tap per weighted axis inside the fade range. Grassy
strand noise is baked into the texture set itself (directional
elongated strands in the normal map, matching albedo/roughness
detail, generated periodically so the set stays tileable with no
seam) and costs nothing at runtime. _GrassAmount scales the tuft
mask: below 1 tufts thin back to _PeatColor (bare/burnt moor),
above 1 they close over. _Wetness darkens and smooths peat
between tufts first, grass last; _PuddleAmount adds near-mirror
glints in the lowest, darkest hollows (AO-driven) — keep it low
unless the moor is flooded. Lighting: main directional + SH
ambient + baked reflection probe, scene fog applied. The
expensive blocks are **gated** on their amounts by uniform
branches (not shader keywords): merge/detail/variation/heather/
clump/wetness/puddles at ≤0.001 and slope peat / ambient /
specular / reflection at exactly 0 skip their guarded taps or
maths. That is a code-level skip, not a measured frame-time
gain. There are **no gated opt-in Performance toggles** in this
shader — the existing sliders are the gates (see Performance).

## Bake-down / triplanar vs UV vs hybrid — which, and why
**Already textured, either way.** The live material is not
procedural per pixel: tufts, strands, moss and peat detail are
baked into the tileable 2K texture set (albedo/normal/ORM), and
the shader projects that set **triplanar** from world space
(default, static ground, no usable UVs needed) or through mesh
**UVs** (UV mode, clean authored UVs or moving objects, tangents
needed). The live part is the large-scale overlays and mask logic
a fixed bake cannot retune: grass amount, tuft merge, clump
height, close-up detail, slope peat, colour variation, heather,
wetness, puddles, seed and far fade. **Hybrid** is both live
copies in one world — triplanar on the static moor, UV copy on
moving props/paths/authored-UV banks — reading as the same moor
if Tile size / UV scale agree. The set is ~4–7.5 MB of the
texture budget at 2K (estimate — see Cost / limits).

**Bake-down alternative (optional).** Baking down means rendering
one chosen look into unique, non-tiling textures for one specific
mesh and UV layout, then using a plain **URP Lit** material
instead of this shader. It suits a fixed background moor where
texture memory is cheaper than the live fragment work in that
scene; it is not needed for the normal route and no frame-time
gain is claimed for it. **No bake script or bake tool is included
with this download** — baking is a manual/external step. A DCC
texture baker cannot run this custom URP shader by itself, so
either use a Unity material-to-texture baking tool of your choice
(not supplied and not verified in an Altspace Creator SDK project
here) or recreate the blend in your baker from the supplied
texture set and masks.

**What would be baked:** the blended **albedo** (grass/peat/
heather/variation/wet darkening at the chosen preset, tile size
and seed), a tangent-space **normal** approximating the triplanar
whiteout blend plus merge/clump/detail normal shaping, and
**AO + roughness** derived from the ORM channels and the
wetness/puddle/slope/clump adjustments, repacked for Lit (route
step 5). **What is lost:** live triplanar projection (the bake is
tied to that mesh and UV layout; reshaping, moving or retiling
means rebaking), every slider and preset, seed re-rolls of
variation/heather, wetness/puddle changes, the distance-based far
fade and 6–18 m detail layer as live effects, and this shader's
exact sun/probe response — Lit lights differently (it also gains
additional lights, shadow receiving and lightmap support this
shader does not have). Slope peat, heather patches and variation
are frozen where they were baked. Scene lighting does not bake
into these maps either way: this shader samples no lightmap, so
Unity lightmap bakes do not land on the live moor; its baked
inputs are scene ambient / light probes (SH, one per renderer)
and the baked reflection probe. If your world relies on baked
shadow detail on the ground, the live shader will not show it —
a stated limit, not a settings mistake.

**Resolution and memory, plainly:** a unique bake spreads its
pixels over the whole ground. 2048 over a 40 m moor is about 51
pixels per metre, against about 102 pixels per metre for the
live 2048 set repeating every 20 m — close-up strand detail
softens unless the ground is split into sections, each with its
own bake. Android textures must stay ≤2048 compressed, so one
4096 bake is not the answer on Quest. Three 2048 baked maps cost
roughly the same ASTC memory as the live set (about 4–7.5 MB
with mipmaps, estimate); keeping both live and baked versions in
one world pays for both. At 1024 the bake is roughly a quarter of
that (about 1–1.9 MB) and softer again.

### Bake-down route (optional, numbering restarts)
- [ ] 1. **Duplicate first.** Copy the ground mesh and the
  `MoorlandPeat` material and bake the copy; keep the live
  triplanar/UV version untouched as the fallback. Record the
  exact look being frozen: preset or every changed value, Tile
  size, UV scale if in UV mode, and Seed.
- [ ] 2. **Decide scope and resolution.** Measure the ground in
  metres and work out pixels per metre at 2048 (or 1024). If
  close-ups would go soft, split the ground into sections with a
  bake each, or stay on the live material — do not exceed 2048
  on Android.
- [ ] 3. **Prepare UVs.** Give the bake copy unique,
  non-overlapping UVs (UV0) with padding between islands so mip
  levels do not bleed across seams; keep smooth normals and
  calculated tangents for the normal map. If the Lit version will
  also use lightmaps, it needs its own lightmap UVs as well.
- [ ] 4. **Bake the three maps externally.** Bake blended albedo,
  tangent-space normal, and AO + roughness at the recorded
  settings. Exclude scene lighting, sun specular,
  reflection-probe sheen and far fade from the maps — those are
  view/distance effects, not surface colour. No tool for this is
  included (see above).
- [ ] 5. **Repack for URP Lit.** Lit does not read this shader's
  ORM packing: albedo goes to Base Map, the normal to Normal Map,
  roughness inverted to smoothness (1 − roughness) in the alpha
  channel of the Metallic Map with metallic 0 in red, and AO to
  the Occlusion Map. The ORM blue tuft mask has no Lit slot —
  keep it only if another material or tool needs it.
- [ ] 6. **Import the baked maps.** Albedo: Default type, sRGB
  on. Normal: Texture Type Normal map. Metallic/smoothness and
  occlusion: Default type, sRGB off. Unique (non-tiling) bakes
  use Wrap **Clamp**, not Repeat; Filter Trilinear, Generate Mip
  Maps on, Aniso Level 4–8, Android Max Size 2048 or 1024
  compressed (ASTC), then Apply on each.
- [ ] 7. **Make the Lit material.** Create a material with Shader
  **Universal Render Pipeline/Lit**, assign Base Map, Normal Map,
  Metallic Map and Occlusion Map, set Metallic 0 and Smoothness
  to read the metallic map alpha, and apply it to the duplicated
  ground. Expect a different light response from the live shader
  — retune sun, ambient and probe balance for Lit rather than
  copying values across.
- [ ] 8. **Compare before keeping it.** Check the baked copy
  against the live version at eye height and grazing angle, close
  up and at the horizon, in Altspace on PC and standalone Quest,
  both eyes. If strand detail, heather/variation placement or wet
  sheen reads worse at the distance it will actually be seen
  from, keep the live material — the bake is an alternative, not
  an upgrade by default.

## PBR textures — exact Unity import settings
Download all three JPGs with the shader and drag them into Assets
with it. Select each texture in the Project window and set, in
the Inspector:

**MoorlandPeat_Albedo_2K.jpg**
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

**MoorlandPeat_Normal_2K.jpg**
- Texture Type: **Normal map** (this turns sRGB off — correct)
- Wrap Mode: **Repeat** · Filter Mode: **Trilinear**
- Generate Mip Maps: **ON**
- Aniso Level: **4–8**
- Compression / Android Max Size: as albedo (2048, or 1024 with
  the others — keep all three the same size).
- Click **Apply**. If Unity offers to fix the texture type when
  you assign it to the Normal slot, accept — it is this setting.

**MoorlandPeat_ORM_2K.jpg**
- Texture Type: **Default**
- sRGB (Color Texture): **OFF** (unticked — this is data, not
  colour: R occlusion, G roughness, B tuft mask)
- Wrap Mode: **Repeat** · Filter Mode: **Trilinear**
- Generate Mip Maps: **ON**
- Aniso Level: **4–8**
- Compression / Android Max Size: as albedo.
- Click **Apply**.

Do not turn mip maps off on any of the three: without them the
moor shimmers badly at distance in the headset. Trilinear +
mipmaps + aniso is what stops the repeat crawling at grazing
angles. The JPGs are the source format as supplied; Unity
recompresses on import for each platform, so download size is not
headset texture memory (see Cost / limits for both figures).

## Setup — common prerequisites (once)
- [ ] 1. Download `MoorlandPeatAltspaceURP.shader`, all three
  `MoorlandPeat_*_2K.jpg` textures and this README. No mesh, no
  generator, no package to install.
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
  including the Android asset (the wet sheen reads the baked
  reflection probe through them). On the Android renderer, Soft
  Shadows / Screen Space Ambient Occlusion / Decal features
  should be off (Quest app has hard shadows only, no
  SSAO/decals) to cut variants — Setup/Builder guidance, do not
  hand-tune beyond it.
- [ ] 6. In the Project window make a folder
  `Assets/AltspaceShaders/MoorlandPeat/` and drag the shader and
  all three JPGs into it. Wait for the import spinner to stop.
  Check Console (Window > General > Console): no shader errors.
  If pink/errors, stop and record the exact Console line before
  changing anything.
- [ ] 7. Click `MoorlandPeat_Albedo_2K`: Texture Type **Default**,
  **sRGB ticked**, Wrap **Repeat**, Filter **Trilinear**,
  **Generate Mip Maps ticked**, Aniso Level **4–8**, Android tab
  Max Size **2048** compressed (or 1024 — decide once for all
  three, step 9). Click **Apply**.
- [ ] 8. Click `MoorlandPeat_Normal_2K`: Texture Type **Normal
  map**, Wrap **Repeat**, Filter **Trilinear**, **Generate Mip
  Maps ticked**, Aniso Level **4–8**, Android Max Size as step 7.
  Click **Apply**. (Normal map type turns sRGB off for you — that
  is correct.)
- [ ] 9. Click `MoorlandPeat_ORM_2K`: Texture Type **Default**,
  **sRGB unticked**, Wrap **Repeat**, Filter **Trilinear**,
  **Generate Mip Maps ticked**, Aniso Level **4–8**, Android Max
  Size as step 7. Click **Apply**. Size decision, plainly: 2048
  on all three is the full 2K set (roughly 4–7.5 MB ASTC on
  Quest, estimate); 1024 on all three is roughly a quarter of
  that (1–1.9 MB) with softer close-ups. Use 2K where the moor is
  the point of the world, 1K where it is background. Never mix
  sizes across the set.
- [ ] 10. Make the material: right-click in
  `Assets/AltspaceShaders/MoorlandPeat/` > Create > Material,
  name it `MoorlandPeat`. Select it, set Shader (top of
  Inspector) to **Altspace/MoorlandPeat**, then drag the three
  textures into their slots — **Albedo**, **Normal**, **ORM
  packed**. All three slots must be filled. You should see the
  Texture set / Projection / Grass peat moss / Heather bloom /
  Colour variation / Wetness / PBR response / Distance fade
  controls matching this page. Leave properties at defaults for
  now, or type in a preset from Preset values (colours as hex).
  Scene prerequisites before judging the look: Linear colour
  space (step 5), real metre scale (player eye height ~1.6 m),
  one main Directional Light as the sun, and a spawn point
  (GameObject > BS > Player > Spawn Point) so play-test/upload
  checks start in the world. Pick the route: **Route A**
  triplanar ground mesh (default), **Route B** UV mode, then
  **Route C** light/probe/tuning for every route. Keep ground on
  the Default layer (layers 25+ belong to the app).

## Route A — Triplanar on terrain mesh / environment (default, numbering restarts)
- [ ] 1. Bring a static ground **mesh** (exported terrain, banks,
  peat hags, paths) into the scene at real metre scale. Do not
  put this material in a Unity Terrain component's material slot
  expecting splat layers — that is unverified; export the terrain
  to a mesh. UVs do not matter in this route and no tangents are
  needed; normals are required, so keep smooth normals on rolling
  ground.
- [ ] 2. Drag the `MoorlandPeat` material onto the mesh (or into
  its Mesh Renderer > Materials slot). You should see tufty grass
  over dark peat immediately. White/flat grey = a texture slot is
  empty (prerequisite 10). Pink = wrong pipeline/file (first-test
  checklist).
- [ ] 3. Select the material. Under **Projection**, confirm
  **Triplanar** is ticked — it is on by default. The pattern is
  projected in world metres and anchored to the world: static
  geometry only, it would swim on anything that moves.
- [ ] 4. Set **Tile size** to taste: 15–60 metres per repeat,
  default 20 (hummock clumps roughly 2 m across). Larger = bigger
  clumps, calmer pattern, less obvious repeat. Close-up sharpness
  at these scales comes from **Close-up detail** (Route C), not
  from shrinking the tile. Judge standing at eye height in the
  Game view, not from above in the Scene view.
- [ ] 5. Renderer settings: **Cast Shadows On** if the ground
  should shadow lower ground/props (it can cast; a flat ground
  plane usually gains nothing — Off saves the shadow draw),
  **Receive Shadows** makes no difference (shader reads no shadow
  map — leave Off so nobody expects baked/realtime shadow detail
  on the moor), **Light Probes Blend Probes** only if you bake
  light probes for per-area ambient (one ambient per renderer —
  split the ground mesh per area if rooms/valleys need different
  ambient; otherwise scene ambient is fine), **Reflection Probes
  Blend Probes** so the baked probe sheen blends (Route C).
  Motion vectors Off; Batching Static is fine for static ground
  but one big ground mesh is already one draw — do not split it
  without a reason. Colliders: Mesh Collider on large static
  ground, **not Convex** (Builder checklist warns on convex large
  floors/walls).

## Route B — UV mode (clean UVs, or a moving object, numbering restarts)
- [ ] 1. Drag the `MoorlandPeat` material onto the mesh as in
  Route A step 2. Use this route for authored-UV banks/props or
  anything that moves — the pattern sticks to the surface.
- [ ] 2. On the material, under **Projection**, **untick
  Triplanar**. (Duplicate the material first if the static moor
  keeps its triplanar copy — hybrid use, see Baking section.)
- [ ] 3. Set **UV scale** so UV units read as metres: a 40 m plane
  with UV 0–1 wants UV scale 40. Tile size still sets metres per
  repeat. Check the mesh import calculates **tangents** — UV mode
  needs them for the normal detail.
- [ ] 4. If the pattern stretches or smears, the UVs are the
  problem — tick Triplanar back on and use Route A. If normal
  detail looks inverted/wrong on a negatively scaled mesh, that
  is the kept original bitangent formula (see Deviations); fix
  the mesh scale or use triplanar.

## Route C — Light, probe and tuning (every route, numbering restarts)
- [ ] 1. Make sure the scene has **one directional light** as the
  sun (GameObject > Light > Directional Light if there is none),
  rotated to your preset's sun elevation if you are following one
  (Dry 48°, Wet winter 14°, Heather 36°, Burnt 28°, Boggy 24° —
  viewer-only numbers in the preview, light rotation in Unity).
  Extra point/spot lights do not light this shader; do not add
  lamps expecting the moor to respond.
- [ ] 2. Add a **Reflection Probe** over the moor (GameObject >
  Light > Reflection Probe), size its box to cover the ground,
  set **Type = Baked**, then bake lighting (Window > Rendering >
  Lighting > Generate Lighting). The wet peat sheen and puddle
  glints come from this probe; without one the shader falls back
  to the scene default reflection and looks flatter. Realtime
  probes do not update on Quest — Baked is not optional there.
- [ ] 3. Set scene ambient/environment to sit with your sky
  (Window > Rendering > Lighting > Environment) and scene fog to
  a colour close to your **Far moor colour**, so ground, far fade
  and fog agree at the horizon. Remember the shader samples no
  lightmap: baked shadow detail will not appear on the moor, so
  judge the baked scene by ambient/probe balance, not by expecting
  the ground to pick up baked occlusion.
- [ ] 4. Pick a starting look from Preset values (start from
  shader defaults, then apply the row) or tune in this order:
  **Grass amount** (coverage), **Tuft merge** (0 separate tufts,
  1 fully merged), **Clump height** (how raised the green patches
  look), **Close-up detail** (strand crispness near the camera —
  raise toward 1 if close-ups look blurry at your tile size),
  **Wetness + Puddle glints** (how boggy), **Heather bloom**,
  then **Far fade distance / Far moor colour** so the horizon
  melts into your sky/fog colour.
- [ ] 5. Walk the moor at eye height in Play mode: close-up tuft
  scale, peat channels between tufts, steep-face slope peat,
  horizon tiling, wet sheen toward the sun. Fix tiling by
  lowering Far fade distance, matching Far moor colour to fog,
  raising Colour variation, or increasing Tile size — a **Seed**
  change re-rolls the variation/heather patches.
- [ ] 6. Frame-cost check before upload: with the moor filling
  the view, the expensive knobs are screen coverage × texture
  taps. First cuts if needed, in order: **Tuft merge 0** and/or
  **Close-up detail 0** on background ground (each gates its taps
  off entirely), raise **Triplanar sharpness** (fewer blended
  axes on diagonal faces), Max Size 1024 textures (memory, not
  frame time). Judge finally in the Quest headset (upload check
  step 6), not desktop Play.

## Preset values (type into the material)
Exact Inspector values. Presets are **partial**:
start from shader defaults, then apply the row — every value the
preset sets is listed, unlisted controls stay at defaults. In the
preview, preset buttons do not reset unlisted controls either, so
switching presets there leaves leftovers; reload/reset to defaults
before comparing. Colours as hex (type into Unity's colour
picker; preview converts hex with pow 2.2 — see Properties).
**Sun elevation is viewer-only**: rotate your directional light
to roughly that elevation; it is not a material value. Triplanar
on, Tile size 20, Sharpness 6, Slope peat 0.7, Colour variation
0.45, Variation scale 0.07, Seed 7, Normal strength 1, Roughness
scale 1, Reflection strength 0.7, Specular 0.6, Sun intensity 1,
Far fade distance 90 for every preset unless the row says
otherwise (none do).

| Preset | Grass | Merge | Clump | Detail | GrassTint | Peat | Overall | Heather | HeatherScale | Wet | WetDarken | Puddle | Ambient | FarColor | SunElev (light) |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| Dry summer moor | 1.05 | 0.45 | 0.5 | 0.65 | #f2e2b8 | default | #ffffff | 0.2 | default | 0.12 | default | 0.05 | 1.05 | #6b6a42 | 48° |
| Wet winter peat | 0.8 | 0.55 | 0.35 | 0.6 | #c9c4a8 | default | #b8bcc2 | 0.03 | default | 0.9 | 0.7 | 0.65 | 0.8 | #45443a | 14° |
| Heather bloom | 1 | 0.45 | 0.55 | 0.65 | #e8dcc0 | default | #fff2e2 | 0.95 | 0.11 | 0.3 | default | 0.12 | default | #5e5248 | 36° |
| Burnt moor | 0.28 | 0.2 | 0.25 | 0.55 | #9a8f80 | #17100b | #8a8078 | 0 | default | 0.25 | default | 0.08 | default | #3a352e | 28° |
| Boggy sphagnum | 0.9 | 0.65 | 0.45 | 0.65 | #cfe0a8 | default | #eef2e2 | 0.12 | default | 1 | 0.6 | 0.85 | default | #4c5638 | 24° |

"default" = shader default (Peat #291a0f in preview hex /
(0.16, 0.10, 0.06) shader default — see the colour note in
Properties; HeatherScale 0.16; WetDarken 0.55; Ambient 1).
Heather colour stays default #7d4a7a in every preset. Dry summer
moor: straw-heavy, low wetness, a little heather — the bright
hangout-world starting point. Wet winter peat: dark, saturated,
puddle glints up, grass thinned, cold under a low sun. Heather
bloom: August purple patches, keep the sun warm. Burnt moor:
grass low so bare peat shows, tint darkened, no heather, tufts
separate — managed-burn or eroded peat. Boggy sphagnum: wetness
and puddles high, greener tint, continuous boggy mat — flushes
and bog-pool edges.

## Route — upload check (numbering restarts)
- [ ] 1. Play-test in editor: moor reads at eye height, tufts/
  peat/heather as tuned, wet sheen toward the sun, horizon melts
  into fog, no pink, no Console errors. (Flat Play cannot reveal
  one-eye stereo faults or Quest fill cost — headset check is
  step 6.)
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
  texture slots, broken shaders, Built-in pipeline shaders pink),
  VR shaders (hand-written pass eye / read screen textures per
  eye), Shader stripping (Strip Unused Variants), Reflection
  probes (realtime flagged; Probe Blending/Box Projection),
  Scene size (~1M tris / 1024MB textures), Android textures
  <= 2048 compressed (this set is exactly 2048 — at the limit,
  not over it; 1024 fallback if scene size warns), Terrains
  check if you kept a Terrain component anywhere. First build is
  slow (platform imports + shader compilation for Vulkan/GLES3
  and D3D11/D3D12/Vulkan); later builds use the shader cache.
- [ ] 6. After confirmation, visit via WORLDS > MY WORLDS or Enter
  world. Check in Altspace on PC and standalone Quest, both eyes:
  close-up tuft scale and strand detail, tuft merge read, slope
  peat on steep faces, puddle glints, horizon tiling/fog match,
  30+ seconds, frame time with the moor filling the view looking
  along the ground at grazing angle. After a re-upload,
  wait/rejoin past the ~5-minute scene cache before judging a fix.
- [ ] 7. If upload validation rejects custom shaders/materials,
  stop and record the exact message from checklist/Logs — do not
  substitute the VRChat Built-in shader.

## Standalone Quest budgets (official docs)
Source: SideQuestVR/CreatorSDK Docs/reference/performance.md,
building-in-unity/builder.md, publishing.md,
getting-started/installation.md, components/rendering.md.
- Build for Quest first. Quest: Forward rendering, max 4 extra
  lights per object, only the main directional light casts
  shadows (hard, 1 cascade, 1024), Vulkan with GLES3 fallback. No
  SSAO/decals on Quest; hard shadows only. This shader reads the
  main directional light only plus SH ambient and the baked
  reflection probe; it spends none of the extra-light budget,
  casts shadows, receives none.
- Realtime reflection probes do not update on Quest (probe Type:
  Baked). Keep Probe Blending + Box Projection on in URP assets
  including Android, or probes will not blend/box-project in the
  app even though the app has both on. This moor reads the baked
  reflection probe for wet sheen; light probes only as one SH
  ambient per renderer if Blend Probes is set.
- Scene size checklist warns above ~1,000,000 triangles or
  >1,024 MB textures for the whole world — Quest budget ceilings,
  not targets. The 2K set's ~4–7.5 MB (ASTC estimate, below) is
  small against 1024 MB; its real cost is fragment coverage ×
  texture taps with the ground filling both eyes, which no
  checklist measures — judge in headset.
- Android textures >2048 warn; uncompressed >=1024 warn. Set
  Android Max Size <= 2048, compressed (no mandated ASTC block
  size documented; 1024×1024 is plenty for most Quest textures —
  this ground set is the exception, with the
  1024 fallback in prerequisite 9). Lightmaps count as textures
  in the scene-size figure.
- Strip Unused Variants: Project Settings > Graphics > URP >
  Additional Shader Stripping Settings. This shader declares
  instancing, fog and reflection-probe variants; stripping keeps
  only combinations your materials/scene use.
- Upload limits: docs conflict on `asset.world` — **1 GiB**
  (Publishing) vs **300 MB** (Troubleshooting). **Plan to 300
  MB** until SideQuest clarifies. index/script 10MB, other web
  files 50MB each. Shader + textures + README are ~2.7 MB as
  downloaded; built size depends on import compression.
- Materials checklist flags empty slots, broken shaders and
  Built-in pipeline shaders (pink); VR shaders checklist checks
  the stereo macros. Opaque/depth textures are off on Quest —
  this shader reads neither.
- No official draw-call limit is stated in the Creator SDK docs
  referenced here — unverifiable, not invented here. No custom-shader ban; custom
  shaders are documented. One ground mesh + one material = one
  forward draw (+ shadow draw if Cast Shadows On); share one
  material per look, keep renderer count modest.

## Cost / limits (stated plainly)
Opaque, one forward draw per renderer (+ ShadowCaster draw if
Cast Shadows On; DepthOnly only where the Windows depth texture
is drawn). **Texture memory, plainly:** three 2048×2048 textures,
about **64 MiB** uncompressed with mipmaps — the editor figure,
not what the headset pays. On Quest, Unity compresses to ASTC:
roughly **4–7.5 MB** for all three depending on ASTC block size
(8×8 to 6×6), mipmaps included (VRChat-version estimate; no
mandated Altspace block size documented). That is the biggest single texture-memory cost of this
material. **1K fallback:** Max Size 1024 on all three, roughly
**1–1.9 MB** compressed, close-up tuft detail softens — at normal
standing distance most people will not notice. **Sampling:** 3
taps per triplanar axis with weight > 0.01, +2 blurred taps per
axis while Tuft merge > 0.001 (default 0.45), +1 detail tap per
axis within 6–18 m while Close-up detail > 0.001 (default 0.65) — flat
ground near the camera pays **6 taps at defaults**, 3 with merge
and detail off; diagonal faces pay per extra axis (two axes =
12 taps, three axes = 18 taps at defaults, before the probe
sample — tap counts, not measured frame times). Colour-variation
and heather noise each cost one 2-octave fbm (8 hash evals) per
pixel when on, 16 together at defaults. Raising
Triplanar sharpness shrinks blend zones and cuts cost. Heather/
colour-variation noise, wetness and puddles are gated at ≤0.001;
clump height adds no taps at any value. Filtering:
trilinear + mipmaps required, aniso 4–8 recommended — ground at
grazing angles needs it, and aniso is not free on Quest; judge in
headset. Limits, plainly: **no real grass blades** (tufts are
texture/normal/mask — pair with a grass-blade system for
silhouette grass near paths); **static geometry in triplanar
mode** (moving objects need UV mode); **one directional light**
(point/spot never affect it, no shadow receiving, no lightmap
sampling — baked shadow detail does not land on the moor);
ambient is one SH per renderer, so a single huge ground mesh gets
one ambient everywhere; Cull Back — undersides/open-geometry
interiors do not draw; clump height is shading only, silhouettes
stay flat at grazing angles. Forward rendering on Quest per SDK
Setup. Test in the Quest headset, both eyes, moor filling the
view at grazing angle.

## Performance — cost, gated options & optimisation

Cost findings from the shader code, not measured on a headset.
**No frame-time gain is claimed** for the optimisation below, for
the gated settings, or for bake-down: each would need an
on-device comparison of the same scene, moor filling the view,
measuring frame time in both eyes. If an earlier build of this
shader is available for comparison, the optimisation is intended
to be output-identical at the same settings — a look change at
identical values would be a defect, not a tuning difference.

Cost drivers, in order:

1. **Texture taps × screen coverage, both eyes** — the real cost.
   3 taps per triplanar axis with weight > 0.01 (albedo/normal/
   ORM), +2 mip-bias blurred taps per axis while Tuft merge
   > 0.001 (default 0.45), +1 detail-normal tap per axis inside
   the 6–18 m fade while Close-up detail > 0.001 (default 0.65),
   +1 reflection-probe cubemap tap while Reflection probe
   strength is not 0. Flat ground near camera at defaults: 7 taps
   including probe; two-axis diagonal 13; three-axis corner 19.
   Beyond 18 m detail drops out (6 / 11 / 16). UV mode = flat-
   ground counts. Aniso 4–8 multiplies effective tap cost at
   grazing angles. Raising Triplanar sharpness shrinks blend
   zones, so fewer pixels pay for extra axes.
2. **Procedural noise ALU** — colour variation and heather each
   run a 2-octave value-noise fbm (8 hash evaluations) per pixel
   while their amount > 0.001; both on at defaults = 16 hashes.
   They use different scales/offsets, so neither can reuse the
   other. Clump height, wetness, puddles, slope peat, grass mask
   and far fade are ALU only, no taps.
3. **Branches** — the per-axis weight > 0.01 tests are per-pixel
   (divergent on diagonal faces, exactly where the extra taps
   are); feature gates are material-uniform branches, so
   coherent. No gate is a shader keyword: nothing is compiled
   out per material, and no keyword is saved on the material.
4. **Passes / overdraw** — Tags Queue Geometry, RenderType
   Opaque, RenderPipeline UniversalPipeline, LOD 200; Cull Back,
   ZWrite On, no Blend state (opaque). One UniversalForward draw
   per renderer, plus ShadowCaster if Cast Shadows On (ZWrite
   On, ZTest LEqual, ColorMask 0, Cull Back), DepthOnly only
   where the Windows depth texture is drawn (ZWrite On, ColorMask
   R, Cull Back; not Quest). Fog is scene fog via
   multi_compile_fog, ComputeFogFactor and MixFog. No
   DepthNormals pass, no Scene Color/Depth read, no GrabPass, no
   Stencil block — nothing depends on screen textures that are
   off on Quest. Overdraw is ground coverage in both eyes; a full
   mirror doubles it. Stereo macros are present in every pass.
5. **Precision** — fragment maths is float with half4 output in
   this URP port (the VRChat Built-in original used half in
   places). No half precision was added and no blanket conversion
   made — precision changes are scoped per shader, because blind
   half conversion is a known banding risk on sky/ground
   gradients.

### Gated options — what is skipped, what changes, how each is saved
**There are no gated opt-in Performance toggles in this shader.**
The optimisation added no new toggles, and none should be looked
for in the Inspector: every expensive feature already gates off
at its own existing slider, so duplicate toggles would only add
properties. The only Inspector toggle is **Triplanar** (default
**on**, not opt-in): it is a `[Toggle]` float saved on the
material and read as a uniform branch (`_Triplanar > 0.5`), with
no shader_feature keyword and no compiled variant per setting.
In the preview its select is inert (preview is always triplanar)
and saves nothing.

All gates below are **uniform branches**: the value is saved on
the Unity material, the guarded code is skipped at runtime when
the threshold is met, and no keyword or variant is saved. In the
WebGL preview the same sliders set uniforms only — nothing is
saved, presets are partial and do not reset gates they do not
list, and the preview is not a Quest/Altspace render. Turning a
gate off always changes the look named; none of these is a free
quality switch, and the saving is unmeasured.

- **Tuft merge** (default 0.45, gated at ≤0.001): skips 2 blurred
  taps per weighted axis plus merge maths. Look at 0: separate
  tufts over dark peat channels, no bridges.
- **Close-up detail** (default 0.65, gated at ≤0.001, and beyond
  the 18 m fade): skips 1 detail-normal tap per weighted axis.
  Look at 0: close-ups soften, especially at large Tile size.
- **Colour variation** (default 0.45, gated at ≤0.001): skips its
  8-hash fbm. Look at 0: no large warm/cool patches; tiling
  reads sooner.
- **Heather bloom** (default 0.25, gated at ≤0.001): skips its
  8-hash fbm. Look at 0: no heather patches. (Burnt moor preset
  sets this to 0.)
- **Clump height** (default 0.5, gated at ≤0.001): skips clump
  normal/occlusion ALU, no taps either way. Look at 0: tufts read
  flatter.
- **Wetness** (default 0.45, gated at ≤0.001): skips wet
  darkening/smoothing and also disables puddle glints. Look at
  0: dry moor, no puddles at any Puddle value.
- **Puddle glints** (default 0.25, gated at ≤0.001 or Wetness
  ≤0.001): skips puddle ALU. Look at 0: no near-mirror hollows.
- **Slope peat** (default 0.7, gated at exactly 0): skips the
  slope-peat blend. Look at 0: steep faces stay grassy. Small
  non-zero values still run the block.
- **Reflection probe strength** (default 0.7, gated at exactly
  0): skips the probe cubemap tap and fresnel term. Look at 0:
  no probe sheen; wet peat reads flatter.
- **Sun specular** (default 0.6, gated at exactly 0): skips the
  specular term. Look at 0: no sun glint, including puddle glint
  highlight.
- **Ambient (SH) strength** (default 1, gated at exactly 0):
  skips the SampleSH ambient term. Look at 0: ambient
  contribution removed; only sun/specular/probe remain.
- Distance/axis gates need no setting: triplanar axes with
  weight ≤0.01 are not sampled, the detail layer fades out by
  18 m, and the far-fade block is skipped while its mix is
  exactly 0 near the camera.

### What the optimisation changed
Output-identical reuse / exact-zero early-outs only: camera
vector computed once and reused for distance + view direction;
tuft-bridge mask and slope-peat blend factor computed once
instead of twice; far-fade block skipped while its mix is
exactly 0; triplanar normal-strength blend skipped at strength
≥ 1 (normal already normalised); slope-peat, ambient (SampleSH),
sun specular and reflection-probe blocks skipped at exactly 0
strength (the probe skip also saves its cubemap tap); fresnel
pow(x, 5) written as multiplies. **No new Performance toggles
were added** (see gated options above), no property, range,
default or preset changed, and the texture downloads are
unchanged. First cuts if frame cost bites, in order: Tuft merge
0 and/or Close-up detail 0 on background ground, Heather /
Colour variation 0 where the look allows, UV mode or higher
Triplanar sharpness for axis count, texture Max Size 1024 for
memory (not frame time).

Still unverified: Unity 6000.3.21f1 compile, Altspace Builder
upload, Quest frame time, both-eyes stereo and the in-headset
look. Judge any change with the moor filling the view at grazing
angle, both eyes, on standalone Quest — desktop performance is
not proof of Quest performance.

## Separate pieces (not in this shader)
A shader is only the surface. None of the following is included
or promised; each is separate work, and C# scripts / Udon do not
run in published Altspace worlds (world JavaScript or Visual
Scripting are the documented routes — all unverified here, keep
them out of the first test):
- **Real grass blades / heather plants:** silhouette geometry is a
  separate grass system (see the Grass & Foliage Wind shader in
  this series); this material is the ground under it.
- **Baked shadow/lightmap detail on the ground:** needs a shader
  that samples lightmaps/APV; this one does not, matching the VRChat original. Fake contact grounding with darker
  material copies / AO in your mesh vertex colours is not read
  either — vertex colours are ignored.
- **Lamp/point-light pools on the moor:** fake with a warmer/
  brighter material copy near the lamp; no additional light is
  read by this shader.
- **Animated wetness / weather events:** driving material
  properties from world JavaScript / Visual Scripting is
  unverified; never drive a shared material — duplicate first.
- **Unity Terrain splat painting:** unverified with this custom
  shader (Read this first, point 2); the supported route is a
  ground mesh. Terrain-component worlds need their own test.
- **Mirror handling:** a full mirror doubles rendering and ground
  coverage with it. Mirror off by default/toggle, or ground on
  its own layer excluded from the mirror's Reflect Layers —
  scene setup, not shader.

## Deviations from VRChat version (stated plainly)
- Pipeline: URP Core.hlsl + Lighting.hlsl (GetMainLight +
  SampleSH + GlossyEnvironmentReflection),
  TransformObjectToWorld / TransformWorldToHClip /
  TransformObjectToWorldNormal / TransformObjectToWorldDir /
  TransformObjectToHClip / GetCameraPositionWS, CBUFFER
  UnityPerMaterial (29 non-texture properties in Properties
  order; 3 texture slots outside), half4 output (was fixed4),
  float maths (was half in places), maths/constants otherwise
  unchanged. Tags gain RenderPipeline=UniversalPipeline; Queue
  Geometry / RenderType Opaque / LOD 200 kept; Cull Back and
  ZWrite On made explicit (were Unity defaults). Pass LightMode
  UniversalForward (was ForwardBase). FallBack "Diffuse" →
  FallBack Off, with explicit ShadowCaster + DepthOnly passes
  replacing the fallback caster/depth behaviour; no DepthNormals
  pass (Windows SSAO/decals get no moor normals; Quest has
  neither). Scene fog via MixFog/ComputeFogFactor (was
  UNITY_APPLY_FOG).
- Lighting equivalents: _WorldSpaceLightPos0/_LightColor0 →
  GetMainLight (guarded zero-sun when no main light: ambient/
  probe remain, sun term zero); ShadeSH9 → SampleSH (scene/probe
  SH ambient, one per renderer); unity_SpecCube0 + DecodeHDR
  probe LOD rough×6 → GlossyEnvironmentReflection with perceptual
  roughness = rough, occlusion applied outside as original, plus
  reflection-probe blending/box-projection/atlas variants. Probe
  magnitude may differ slightly from VRChat — retune Reflection
  probe strength in Unity; this is not a drastic look change and
  the preview does not need to reflect it beyond the approximation
  statement. No shadow receiving in either version (original
  declared multi_compile_fwdbase but sampled no shadow map);
  casts shadows in both.
- Texture sampling: tex2D → SAMPLE_TEXTURE2D, tex2Dbias →
  SAMPLE_TEXTURE2D_BIAS; BIRP UnpackNormal →
  UnpackNormalmapRGorAG (URP platform normal packing, Z
  reconstructed — import Normal as Normal map type). Reversed
  puddle smoothstep(0.42, 0.18, ao) rewritten as
  1 − smoothstep(0.18, 0.42, ao), identical maths, defined in
  GLSL. Bitangent formula kept from the original (no
  negative-scale handedness flip) — UV mode on negatively scaled
  meshes may mirror normal detail, as in VRChat.
- Instructions: Altspace Setup/Builder/budgets replace VRChat
  SDK/VCC guidance; ground-mesh route stated plainly (Unity
  Terrain material slot unverified); no Udon; events rerouted to
  JS/Visual Scripting as unverified separate pieces; steps
  updated for Unity 6000.3.21f1. Route values, texture import
  settings and preset values unchanged.
- Everything else — maths/constants, all 32 properties
  line-identical, 5 presets, texture set byte-identical, gating
  thresholds, triplanar/UV modes — unchanged. **No drastic
  Altspace visual change**: no feature was removed or replaced
  (no Light Volumes or screen-texture dependence existed in the
  original), so the preview look carries over as-is.

## Verification status
- Checked against the downloadable shader code: all 32
  properties (names, labels, ranges, defaults, 8 Inspector
  headers, 29 non-texture properties in the CBUFFER), preview
  mapping (23 sliders + 5 colours + Triplanar select = 29 of 32
  shown, 27 affecting the always-triplanar preview, 3
  Inspector-only texture slots, 2 viewer-only sun sliders, no
  preset active on load, partial presets), tap counts (7 / 13 /
  19 near, 6 / 11 / 16 far, including probe), 16 noise hashes at
  defaults, one UniversalForward pass plus ShadowCaster and
  DepthOnly, stereo macros in all three passes, and no Scene
  Color / Scene Depth / GrabPass / Stencil use. Texture JPGs are
  byte-identical copies of the VRChat download set.
- Gated options checked in code: no gated opt-in Performance
  toggles exist and none were added; the existing uniform-branch
  gates and thresholds are listed under Performance and flagged
  at the preview controls. No gate is a shader keyword.
  Bake-down route checked for consistency with the live
  triplanar/UV material: no bake script or tool is included, and
  the route states that plainly.
- Preview differences are flagged at the controls (Triplanar / UV
  scale inert in preview, colour hex nearest-byte + preview
  darkening, Normal strength clamped at 1 in triplanar, puddles
  gated by Wetness, fixed preview reflection, viewer-only sun).
  The preview is a WebGL approximation, not a Unity URP, Altspace
  or Quest render.
- NOT verified: Unity 6000.3.21f1 shader compile, Altspace
  Builder upload validation, in-Altspace look (including probe
  sheen magnitude and normal-map unpack on Android ASTC vs
  Windows), Unity Terrain material-slot use, Quest frame time,
  both-eyes stereo in headset, and any frame-time effect of the
  gated settings, optimisation or bake-down.

## First test checklist / likely errors
- [ ] Pink: wrong pipeline (Built-in project / VRChat file) or
  shader compile error; copy the exact Console line. Check the
  shader is inside Assets and the material Shader is
  Altspace/MoorlandPeat.
- [ ] Ground white or flat grey: a texture slot is empty. Fill
  all three — Albedo, Normal, ORM (prerequisite 10).
- [ ] Colours washed out or too dark: import sRGB wrong — Albedo
  sRGB ticked, ORM sRGB unticked, Normal type Normal map
  (prerequisites 7–9), click Apply on each.
- [ ] Moor shimmers/crawls at distance: mip maps off or Filter
  not Trilinear on a texture; raise Aniso Level 4–8. Check all
  three, not one.
- [ ] Tufts separate blobs / too merged and washed out: Tuft
  merge — raise toward 1 to blend, lower toward 0 for separate
  tufts; if bridges look too smooth, let Grass amount carry
  coverage instead.
- [ ] Clumps flat/painted on: raise Clump height (and Normal
  strength if needed); shading only — silhouette stays flat,
  pair with real grass blades near paths. Too harsh/crunchy:
  lower Clump height or Normal strength.
- [ ] Close up blurry: raise Close-up detail toward 1; check mip
  maps on, Trilinear, Aniso 4–8; Max Size 1024 softens close-ups
  whatever you do. Do not shrink Tile size to fix blur.
- [ ] Repeat tiling visible: lower Far fade distance, match Far
  moor colour to fog, raise Colour variation, increase Tile
  size, change Seed. Judge at eye height, not from above.
- [ ] Pattern swims when object moves: triplanar is
  world-anchored — untick Triplanar, UV mode (Route B), for
  anything that moves.
- [ ] Wet sheen/puddle glints missing: no baked reflection probe
  covering the ground, probe not Baked, or lighting not baked
  (Route C step 2); raise Reflection probe strength / Puddle
  glints. Realtime probe = frozen/absent on Quest.
- [ ] Moor ignores lamps / no shadows fall on it / baked shadows
  absent: by design (main directional + SH ambient + probe only,
  no shadow receive, no lightmap sample). Fake lamp pools with
  material copies; do not chase lightmap settings for this
  material.
- [ ] Steep faces grassy when they should be peat (or peat on
  flat ground): Slope peat amount, and check mesh normals — slope
  is read from the world normal; broken/flat normals on rolling
  ground break the read.
- [ ] Frame rate drop: Tuft merge 0 / Close-up detail 0 on
  background ground first, then Triplanar sharpness up, then
  coverage. Judge with moor filling the Quest view at grazing
  angle, both eyes.
- [ ] Builder Materials/VR shaders/Android textures fail: empty
  slots, Built-in shaders, stereo macros are in the .shader file
  (all three passes), textures exactly 2048 compressed pass the
  ≤2048 rule — record the exact checklist/Logs message.
- [ ] Upload size fail: keep asset.world under 300 MB (docs
  conflict 1 GiB vs 300 MB). One eye only: stereo macros are in
  the .shader file; record Builder VR-shaders message; check in
  headset, not Play mode. Pink on one platform only: missing
  graphics-API variants — Setup Graphics APIs fix, rebuild. Old
  version after re-upload: ~5-minute scene cache; wait and
  rejoin before judging.

## References
- Technique: triplanar texture projection with whiteout normal
  blend, mip-bias blurred-sample tuft merging, mask-driven clump
  height shading, fixed-repeat distance-faded detail normal,
  AO-driven puddle glints, slope-peat masking, large-scale noise
  colour variation/heather, far-colour fade, implemented for this
  shader series; texture set generated tileable (periodic strand
  noise) for this series. Reference scans used as visual reference on the
  VRChat page (peat pile, black soil/peat turf heap, Dartmoor
  moorland outcrop photogrammetry on Sketchfab, CC Attribution) —
  textures generated to be tileable rather than lifted from those
  scans, so no licence issue and no visible repeat seam. No
  third-party code copied. Preview terrain/sky are procedural
  preview geometry — in Unity the material goes on your own
  ground mesh in your own scene.
