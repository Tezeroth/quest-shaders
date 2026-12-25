# Lava — AltspaceVR (URP port)

AltspaceVR port #15 of Quest/Lava. Same flowing molten rock with a
glowing, cracking crust: emissive lava channels cooling into dark
basalt at the edges, for volcano scenes, forges and hellscapes.
Irregular crust plates drift slowly along the flow direction;
cracks widen into open molten pools where it is hottest and close
to hairline seams where the crust has set, the heat breathes per
plate, and warm glow spills from the cracks onto the surrounding
rock. Same 31 original properties, ranges, defaults, modes (Bubbly /
Settled / Flowing) and presets, rewritten for URP includes and
HLSL syntax. **No GrabPass, no Scene Color, no Scene Depth /
depth texture read, no opaque texture, no tessellation, no
scripts** — one opaque forward pass plus ShadowCaster and
DepthOnly. PBR basalt texture set included (512×512, tileable).
1 Unity unit = 1 m; pattern scale is plates per metre.

**Read this first:** three things decide whether this works.
1. **Pattern coordinates:** by default the pattern follows the
   mesh UVs directly (author UVs at roughly 1 unit per metre, or
   raise Pattern scale for 0..1 UVs). Tick **World-space pattern**
   for a flat lake you scale freely — pattern from world XZ
   metres, UVs ignored. World-space mode stretches on steep or
   vertical geometry; use UV mode there (Route C).
2. **Vertex displacement needs vertices:** the wobble is
   per-vertex, so a subdivided mesh (a vertex every 0.5–1 m) is
   needed where it should read. On a flat unsubdivided mesh turn
   **Vertex displacement** off (Route A step 9) — everything else
   works identically.
3. **It emits no real light:** the melt glows in the shader only.
   Add a baked or real-time orange point light above the lava if
   nearby objects should glow. That light will not light the lava
   itself — the crust is lit by the main directional + ambient
   only, as in the original.

**Not verified:** not compiled in Unity 6000.3.21f1, not Altspace
Builder upload-validated, in-Altspace look and Quest frame time
not measured (see Verification status). Unity compile,
Altspace upload, in-headset look (both eyes) and Quest frame
time all remain to be checked in Unity / Altspace / a headset.

## Target workflow (checked 16 Dec 2026)
- Relaunched AltspaceVR Creator SDK **4.0.46** (SideQuest package
  registry, published 13 Dec 2026; checked 16 Dec 2026 against
  official altvr.app docs + SideQuestVR/CreatorSDK docs).
  GitHub main/docs may lag (4.0.44/4.0.45 wording) —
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
lava. (If you later put it on an inventory object or avatar, Safe
copies would need a BS/Mobile replacement and the lava maths
would be left behind.) Documented support is not the same as this
file having passed upload validation — that is still untested
(below).

## Files
- `LavaAltspaceURP.shader` — Shader `Altspace/Lava`, Queue
  Geometry (opaque), Cull Back, ZWrite On, UniversalForward +
  ShadowCaster + DepthOnly passes, vertex displacement applied
  in all three.
- `LavaBasalt_Albedo.png`, `LavaBasalt_Normal.png`,
  `LavaBasalt_ORM.png` — PBR basalt texture set, 512×512
  tileable, ORM-packed (R=Ambient Occlusion, G=Roughness,
  B=Metalness). In the supplied ORM file the blue channel is
  0 everywhere, so metalness is 0 and the specular-tint factor
  is 0 with this set. No generator, no scripts, and no bake
  script or bake tool (see Baking).
- This README.

## Properties (original 31 identical to VRChat version, plus 2 Performance toggles)
33 properties: the original 31, checked against the VRChat
version, plus 2 opt-in Performance toggles (both default off,
Inspector-only, at the end of the Inspector): _PerfFastCracks
(single-scale crack field, skips 1 of the 11 fbm fields — 3
value-noise / ~12 hash calls per pixel — and changes the crack
pattern) and _PerfSkipBumpDetail (skips the 2 bump-gradient
fbm taps — 6 value-noise / ~24 hash calls per pixel — and
changes crust relief; the normal map still applies). Both on:
8 fbm fields remain, plus grain. Default look is unchanged
with both off, and the web preview always shows that
full-quality off look. Gate mechanism: both are [Toggle]
Float material properties read as uniform branches. There is
no shader_feature or multi_compile keyword for either, so
ticking one creates no shader variant and both code paths
stay in the compiled shader; the decision is uniform for the
whole material and a GPU may skip the block, but no frame
saving is guaranteed or measured. Existing property
names/types are unchanged, so saved material values carry
over; a material with no stored value for the two new toggles
uses their shader default (off).
(whole Properties block line-identical, no headers in either):
_Mode 2 = Flowing (0 Bubbly, 1 Settled, 2 Flowing) ·
_AlbedoMap (white) · _NormalMap (bump) · _ORMMap (white) ·
_TextureScale 2 (0.1–8 repeats/plate) · _NormalStrength 1 (0–2)
· _HotColor (1, 0.95, 0.62) · _MidColor (1, 0.42, 0.02) ·
_CoolColor (0.45, 0.05, 0) · _CrustColor (1, 0.96, 0.92) ·
_CrustColor2 (0.55, 0.48, 0.42) · _FlowSpeed 0.12 (0–1 m/s) ·
_FlowAngle 35 (0–360°) · _PatternScale 0.55 (0.1–4 plates/m) ·
_CrustCoverage 0.62 (0–1) · _CrackWidth 0.10 (0.01–0.4) ·
_HeatIntensity 2.0 (0–4) · _ColourShift 0 (0–1) ·
_PulseSpeed 0.6 (0–3) · _PulseAmount 0.25 (0–1) ·
_WarpAmount 0.9 (0–1.5) · _DetailAmount 0.9 (0–1) ·
_EdgeCooling 0.35 (0–1) · _EdgeRadius 8 (0.5–50 m) ·
_GlowAmount 0.7 (0–2) · _BumpStrength 0.8 (0–2) ·
_Specular 0.6 (0–2) · _WorldSpace 0 (off) ·
_VertexDisplacement 1 (on) · _DisplacementAmount 0.12 (0–1 m) ·
_DisplacementSpeed 0.5 (0–3).

Defaults are the **Volcano Lake** look. Preview mapping: the web
preview's mode selector (Bubbly / Settled / Flowing), big Lava
colour slider, 19 sliders + 5 colour pickers in 6 groups
(Colours 5 pickers, Flow & pattern 4, Heat & crust 6, PBR basalt
textures 2, Edges & light 5, Vertex displacement 2 sliders + 1
on/off checkbox) map to Unity properties — **27 of 33 live, 0
preview-only controls** (the three Motion sliders at the top —
flow direction, flow rate, wobble — are duplicates of Flow
direction / Flow speed / Displacement amount in the full
controls, kept in sync). **6 Inspector-only properties** have no
preview control: _AlbedoMap, _NormalMap, _ORMMap (texture slots;
the preview loads the same three PNGs you download),
_WorldSpace (the preview lake is already in world space; the
toggle chooses UV vs world XZ in Unity), and the 2 Performance
toggles (preview always shows the full-quality default, which is
what Unity renders with both toggles off). Preview slider/colour
defaults equal the shipped shader defaults exactly (colour
pickers are 8-bit hex approximations — Hot #fff29e ≈ (1, 0.949,
0.620) vs shader (1, 0.95, 0.62), Mid #ff6b05 ≈ (1, 0.420,
0.020), Cool #730d00 ≈ (0.451, 0.051, 0), Crust #fff5eb ≈ (1,
0.961, 0.922), Crust 2 #8c7a6b ≈ (0.549, 0.478, 0.420) — used
raw with no sRGB→linear conversion, so preview tint renders
brighter/less saturated than the same numbers typed into Unity;
so exact preview tint differs from Unity). The preview
loads on shipped defaults with the **Volcano Lake** preset
button marked active (it is exactly the defaults). Preset
buttons first reset every control to the preview load defaults,
then apply their overrides — same as Unity: start from shipped
defaults, then apply. Preview is a WebGL approximation, not a
Unity URP / Quest render: flat lake plane in world metres (parallax offset, not a
raymarched volume),
fixed light, night sky / ridge / drifting embers are preview
scenery only; see the page spec for the full list.

## Modes — Bubbly / Settled / Flowing
The `Mode` property at the top of the Inspector selects the
behaviour (the web preview has the same selector):
- **Bubbly** — slow swelling bubble domes grow in the molten
  surface and burst into bright rings; crust coverage drops
  (−0.12), flow slows to a creep (×0.25), and with vertex
  displacement on the domes physically swell out of the surface.
- **Settled** — mostly still, cooling crust with glowing cracks:
  flow (×0.05) and displacement (×0.15) nearly stop, crust
  coverage rises (+0.18), heat pulse (×0.3) and emission (×0.85)
  calm down. Minimal movement.
- **Flowing** (default) — crust plates drift in the flow
  direction with emissive channels between them, at the full
  Flow speed.

## PBR textures — exact Unity import settings
Download all three PNGs with the shader and drag them into
Assets with it. Select each texture in the Project window and
set, in the Inspector:

**LavaBasalt_Albedo.png**
- Texture Type: **Default**
- sRGB (Color Texture): **ON**
- Wrap Mode: **Repeat** · Filter Mode: **Bilinear** (Trilinear
  also fine)
- Generate Mip Maps: **ON**
- Compression: **Normal Quality**; Android tab: Max Size 512
  (as supplied), compressed — **ASTC 6x6** override is fine
  (no mandated ASTC block size documented; ≤2048 compressed is
  the Altspace rule, and 512 is well inside it)

**LavaBasalt_Normal.png**
- Texture Type: **Normal map** (this also turns sRGB off — leave
  it off)
- Create from Grayscale: **OFF**
- Wrap Mode: **Repeat** · Filter Mode: **Bilinear**
- Generate Mip Maps: **ON**
- Compression: **Normal Quality**; Android tab: Max Size 512,
  override **ASTC 6x6**

**LavaBasalt_ORM.png** (R = Ambient Occlusion, G = Roughness,
B = Metalness; B is 0 everywhere in the supplied file, so
metalness is 0)
- Texture Type: **Default**
- sRGB (Color Texture): **OFF** — this is data, not colour;
  leaving sRGB on will corrupt the roughness and occlusion
  values
- Wrap Mode: **Repeat** · Filter Mode: **Bilinear**
- Generate Mip Maps: **ON**
- Compression: **Normal Quality**; Android tab: Max Size 512,
  override **ASTC 6x6**

Then on the material, drag each texture into its slot: **Basalt
albedo**, **Basalt normal map**, **ORM packed**. The crust is
shaded from the albedo (tinted by the two crust tint colours),
normal detail comes from the normal map, ambient occlusion and
crust roughness come from the ORM map, and roughness drops to
near-mirror on the molten channels so the melt glints while the
crust stays matte. Emission is driven through the
cracks/channels by the temperature ramp, not by a texture.
Inspector tiling/offset on the texture slots has no effect (as
in the original) — use **Texture scale** on the material.

## How it works
An irregular ridged-noise crack network forms the crust —
deliberately not a Voronoi cell pattern: no regular plates, no
uniform crack widths. Cracks widen inside low-frequency heat
zones, so open molten pools form where it is hottest and thin
glowing seams where the crust has mostly closed. Temperature
drives a cool → mid → hot emissive ramp, pulses slowly per
plate, and cools toward the edge of the object (`Edge cooling`,
radial from the object origin). Crust plates get procedural
basalt detail, a noise-gradient bump, the main directional light
plus ambient, warm glow spilling from the cracks onto nearby
crust, and a specular sheen that is strongest on the melt and
weaker (×0.3 factor, high roughness) on the crust. The whole pattern
drifts along `Flow direction` at `Flow speed`, so the crust skin
appears to be dragged by the flow beneath. The big **Lava
colour** slider sweeps the whole melt ramp and glow spill
through red → purple → blue → green → yellow and back to natural
orange at 1; crust colours are untouched.

## Setup — common prerequisites (once)
- [ ] 1. Download `LavaAltspaceURP.shader`, the three texture
  PNGs (`LavaBasalt_Albedo.png`, `LavaBasalt_Normal.png`,
  `LavaBasalt_ORM.png`) and this README. No generator — the
  material goes on your own lake/channel/rock geometry.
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
  this lava reads no probe). On the Android renderer, Soft
  Shadows / Screen Space Ambient Occlusion / Decal features
  should be off (Quest app has hard shadows only, no
  SSAO/decals) to cut variants — Setup/Builder guidance, do not
  hand-tune beyond it.
- [ ] 6. In the Project window make a folder
  `Assets/AltspaceShaders/Lava/` and drag
  `LavaAltspaceURP.shader` and the three PNGs into it. Set each
  texture's import settings exactly as in "PBR textures — exact
  Unity import settings" above (albedo sRGB ON; normal map type
  Normal map; ORM sRGB OFF; all Repeat wrap, mip maps on, ASTC
  6x6 Android override). Check Console (Window > General >
  Console): no shader errors. If pink/errors, stop and note
  the exact Console line before changing anything.
- [ ] 7. Make the lava material: right-click in
  `Assets/AltspaceShaders/Lava/` > Create > Material, name it
  e.g. `LavaLake`. Select it, set Shader (top of Inspector) to
  **Altspace/Lava**, drag the three textures into **Basalt
  albedo**, **Basalt normal map**, **ORM packed**. Leave every
  other property at its default for now (Mode = Flowing), or
  type in a preset from the preset list. Duplicate the material
  only when lake/channel/rock need different settings; never
  modify a shared material at runtime to animate one lava —
  duplicate first.
- [ ] 8. Pick the route before building anything: **Route A**
  lava lake / pool (flat plane, world-space pattern), **Route B**
  lava channel / river (elongated strip), **Route C** crusted
  rock / volcano cone (UV mesh), then **Route D** displacement
  mesh + tuning for any of them.
- [ ] 9. Renderer settings on every lava renderer: **Cast
  Shadows On** if the lava should shadow its banks (channel /
  crusted rock; a flat lake usually Off — it has nothing to cast
  onto and saves the shadow-map draw), **Receive Shadows On**
  (the crust receives the main directional's shadow; the melt is
  emissive and unaffected), **Light Probes** and **Reflection
  Probes** have no effect on this shader (it reads neither —
  ambient is SH from the scene environment) but leave them as
  your scene standard. Keep it on the Default layer (layers 25+
  belong to the app). Keep/add a Collider if players should not
  fall through the lake — the shader is only the surface.
- [ ] 10. Scene prerequisites: Linear colour space (Setup step
  5), a main directional light if the crust should be sun-lit
  (no main light = ambient-only crust, melt still glows), and
  real metre scale: Pattern scale 0.55 is ~1.8 m plates; a
  10×-scaled lake in UV mode needs Pattern scale raised to match
  (or tick World-space pattern, Route A).

## Route A — Lava lake / pool (flat plane, numbering restarts)
- [ ] 1. In the Hierarchy, right-click → 3D Object → Plane.
  Name it `LavaLake`.
- [ ] 2. Scale it to your pool size (e.g. Scale X 4, Z 4 = a
  40 m × 40 m lake, since Unity's plane is 10 m × 10 m).
  Position it at your lava height.
- [ ] 3. Drag the `LavaLake` material onto the plane.
- [ ] 4. Select the material and tick **World-space pattern**,
  so plate size stays in real metres no matter how you scale
  the plane.
- [ ] 5. Set **Pattern scale** to about **0.55** (plates ≈ 1.8 m
  across). Raise it for smaller, busier plates; lower it for
  huge slabs.
- [ ] 6. Set **Edge cooling radius** to roughly half your lake's
  width in local object units, and **Edge cooling amount** to about **0.35**,
  so the rim cools into dark crust where it meets the rock.
  (Edge cooling is measured from the object origin in local
  space: on a scaled plane, local XZ is unscaled, so a 40 m
  lake at Scale 4 has local radius 5 — set Edge cooling radius
  near 5, not 20, or the rim never cools.)
- [ ] 7. Set **Flow direction** so the drift runs the way your
  lake should creep (0° = +X, 90° = +Z), and keep **Flow speed**
  slow (0.05–0.2 m/s) — lava is viscous.
- [ ] 8. Vertex displacement is on by default and the standard
  Plane's 10×10 grid will show a gentle wobble at this size. If
  you scaled the plane up a lot and the wobble looks faceted,
  either use a subdivided plane mesh (Route D) or untick
  **Vertex displacement** (step 9).
- [ ] 9. **Flat unsubdivided surface variant:** if your lava
  surface is a single quad or any mesh without interior
  vertices, untick **Vertex displacement** and set
  **Displacement amount** to 0. The crust, flow, emission and
  edge cooling are unaffected — only the surface wobble goes
  away.
- [ ] 10. Press Play and look. Tune **Crust coverage** and
  **Crack width** first, then **Heat intensity**. To start from
  a look, pick a preset in the web preview and copy its slider
  values into the material.

## Route B — Lava channel / river (elongated strip, numbering restarts)
- [ ] 1. Create or import your channel mesh (a long, slightly
  dished strip), or use a Plane scaled long and thin (e.g.
  Scale X 0.6, Z 6).
- [ ] 2. Drag the `LavaLake` material onto it (make a second
  material, `LavaChannel`, if the lake already uses the first).
- [ ] 3. If the mesh has sensible UVs running along the channel,
  leave **World-space pattern** off; otherwise tick it on.
- [ ] 4. Set **Flow direction** to point **along** the channel
  (0° = +X, 90° = +Z in world mode; in UV mode, along +U at 0°).
- [ ] 5. Raise **Flow speed** to about **0.3–0.5** so the crust
  visibly travels downstream, and lower **Crust coverage** to
  about **0.35** so the channel stays mostly molten.
- [ ] 6. Set **Edge cooling amount** to **0** unless the channel
  should crust over at its far end — edge cooling is measured
  from the object's origin, so it cools both ends equally.
- [ ] 7. Press Play and check the flow runs the right way; if it
  runs backwards, add 180° to **Flow direction**.

## Route C — Crusted rock / volcano cone (UV mesh, numbering restarts)
- [ ] 1. Select your rock or cone mesh. It needs UVs — any
  non-overlapping unwrap works; roughly even texel density keeps
  plate size even. It also needs tangents for the normal map
  (Unity generates them on import by default; if the crust
  normal detail looks wrong, check the model's Tangent setting).
- [ ] 2. Drag a copy of the material onto it. Leave
  **World-space pattern** off, so the pattern follows the
  surface instead of stretching down steep faces.
- [ ] 3. If the UVs span 0..1 across a large mesh, raise
  **Pattern scale** until plates are the size you want (a 20 m
  cone with 0..1 UVs needs Pattern scale around 10 for ~2 m
  plates — the slider stops at 4, so for very large 0..1-UV
  meshes either author UVs nearer 1 unit per metre or accept
  larger plates; the range is the original's, unchanged).
- [ ] 4. Raise **Crust coverage** to about **0.75** and lower
  **Crack width** to about **0.05**, so it reads as solid rock
  with glowing seams.
- [ ] 5. Set **Flow speed** to **0** for a static crust, or
  leave a very slow creep (0.02) for a living volcano.
- [ ] 6. Set **Edge cooling amount** to **0** — on a rock there
  is no pool edge to cool toward. Untick **Vertex displacement**
  unless the rock is densely subdivided (Route D).
- [ ] 7. Press Play and orbit it. If seams stretch on steep
  faces, the UVs are stretched there; fix the unwrap, not the
  shader.

## Route D — Displacement mesh + tuning (numbering restarts)
- [ ] 1. Displacement is per-vertex: for a big lake use a
  subdivided plane (e.g. imported from Blender, a vertex every
  0.5–1 m where the wobble should read) or keep the lake modest
  in size. Count the triangles against the scene budget below —
  a 40 m lake at 0.5 m spacing is ~12.8k tris, fine; at 0.25 m
  it is ~51k, still fine alone but adds up across a world.
- [ ] 2. **Displacement amount** is the wave height in metres
  (0.12 default), **Displacement speed** how fast the waves
  travel; direction is the same **Flow direction** as the crust
  drift, so surface and pattern move together. In Bubbly mode
  the domes add up to ~1.6× the amount on top — leave headroom
  below banks/rim geometry so swells do not poke through.
- [ ] 3. The displaced surface does not recompute normals (as in
  the original): shading comes from the crust bump/normal map,
  so keep Displacement amount modest or the silhouette wobbles
  more than the lighting suggests.
- [ ] 4. Mode tuning: **Bubbly** for a boiling pool (coverage
  drops, domes burst into bright rings), **Settled** for a
  cooling flow (nearly still, hairline seams), **Flowing** for a
  drifting lake/channel. The mode multiplies Flow speed /
  coverage / pulse / heat / displacement — set the base sliders
  for Flowing, then check the other two modes still read.
- [ ] 5. Colour tuning order: **Heat intensity** (how hard the
  channels glow) → **Lava colour** big slider (0 natural orange,
  sweep to alien colours) → Hot/Mid/Cool colours → Crust tints.
  Crust texture amount 0 = flat tinted crust: the albedo and
  normal samples are skipped at exactly 0 and the ORM
  occlusion/roughness are blended out, but the ORM map is
  still sampled for its blue-channel specular tint (0 in the
  supplied ORM, so no tint with this set; a replacement ORM
  with B > 0 would tint the specular).
- [ ] 6. Real light: add a baked or real-time orange point light
  above the lava if banks/nearby objects should glow. It counts
  toward the 4-extra-lights-per-object Quest limit for the
  objects it touches, casts no Quest shadow, and does not change
  the lava surface itself.
- [ ] 7. Presets: type a preset from the list below into the
  material to start from Volcano Lake / Forge Channel / Fresh
  Eruption / Cooling Flow / Hellscape / Alien Magma, then tune.
  Start from the shipped defaults first (preview preset buttons
  reset to preview load defaults, then apply their overrides;
  in Unity reset to shipped defaults, then apply).

## Preset values (type into the material)
The values behind the six preview preset buttons. Start
from the shipped defaults, then apply the overrides listed;
every property not listed keeps the shipped default (Properties
above). Colours are given as shader RGB values — type them into
the colour picker (hex approximations in brackets differ
slightly; preview uses hex raw, Unity pickers are sRGB-aware).
No preset sets World-space pattern or the texture slots — set
those for your geometry (Routes A–C); the preview lake is
already world-space with the basalt set loaded. No preset sets
the two Performance toggles either: leave both off for the
look as previewed, and leave Vertex displacement on (the
default) unless a route says otherwise.

- **Volcano Lake** — no overrides: exactly the shipped defaults
  (Mode Flowing).
- **Forge Channel** — Flow speed 0.45 · Flow direction 90 ·
  Pattern scale 0.8 · Crust coverage 0.3 · Crack width 0.14 ·
  Heat intensity 2.2 · Edge cooling amount 0 · Crack glow spill
  0.9 · Displacement amount 0.06 · Displacement speed 0.9.
- **Fresh Eruption** — Mode Bubbly · Crust coverage 0.18 ·
  Crack width 0.2 · Heat intensity 2.8 · Flow speed 0.25 ·
  Crack glow spill 1.2 · Displacement amount 0.2 ·
  Displacement speed 0.8.
- **Cooling Flow** — Mode Settled · Crust coverage 0.88 ·
  Crack width 0.05 · Heat intensity 1.1 · Heat pulse amount
  0.1 · Flow speed 0.03 · Edge cooling amount 0.6 ·
  Displacement amount 0.04 · Displacement speed 0.25.
- **Hellscape** — Crust coverage 0.72 · Crack width 0.16 ·
  Heat intensity 2.4 · Pattern scale 0.4 · Domain warp amount
  0.8 · Crust tint (0.80, 0.71, 0.62) [#ccb59e] · Crust tint 2
  (0.34, 0.27, 0.23) [#57453b] · Mid colour (0.91, 0.24, 0)
  [#e83d00] · Cool colour (0.30, 0.02, 0) [#4d0500].
- **Alien Magma** — Lava colour 0.62 · Crust coverage 0.4 ·
  Heat intensity 2.4 · Crack glow spill 1.0.

## Baking — usually don't; optional bake-down tick route
Live lava needs **no baking**: it is animated (flow drift, heat
pulse, bubble domes, displacement), and the emissive channels
are the point. **No bake script or bake tool ships with this
download** — there is no generator, no editor script and no
separate albedo/emissive/normal/ORM output mode in the shader.
Baking is a manual/external job (your own capture setup,
Blender, or an edited shader copy you make and test yourself),
and a plain capture of the surface mixes lit crust, emissive
melt, glow spill and specular together; it does not separate
cleanly into albedo + emissive + normal + ORM. Bake only if
profiling on standalone Quest shows the procedural cost
matters over a huge area and a static crust with emissive
cracks on a URP Lit material is acceptable. Tick each step:

- [ ] 1. **Freeze and compare first.** Duplicate the live
  material/scene so the live version stays available. Profile
  the live version on standalone Quest (both eyes, lava
  filling the view) before baking; without that, no gain can
  be shown afterwards. Settled mode at Flow speed 0 is the
  closest live equivalent to a bake. What a bake loses: the
  domain-warped crack network stops drifting/flowing, heat
  zones stop widening into pools, the per-plate heat pulse
  stops, Bubbly bubble domes stop swelling/bursting, the
  Cool/Mid/Hot emissive ramp and Lava colour sweep freeze at
  one moment, glow spill and specular sheen freeze or change
  to URP Lit's, edge cooling becomes a fixed darkening (if
  captured at all), and vertex displacement/wobble is gone
  unless the geometry itself is pre-displaced statically.
- [ ] 2. **UVs.** Baked maps need a non-overlapping UV0 unwrap
  with even texel density and padding/dilation around islands
  for mip seams. The live pattern-space tiling (Texture scale
  repeats per plate) and world-XZ pattern do not carry over:
  a bake is fixed to this mesh's UVs, so plate size, crack
  placement and basalt detail are frozen per object and seams
  appear where the unwrap cuts.
- [ ] 3. **Author the maps externally.** With external tools,
  produce: a base/albedo map (crust colour and scorch, without
  the glow), an emissive map (frozen crack/pool emission;
  values above 1 from Heat intensity clip in an LDR PNG, so
  plan the URP Lit emission intensity to compensate), a
  tangent-space normal map (combined basalt normal + procedural
  bump, if your external setup can capture both — the supplied
  basalt normal alone tiles in pattern space, not object UVs),
  and occlusion/roughness/metalness data. None of this is
  generated by the download; check each map against the live
  look and expect differences.
- [ ] 4. **Repack ORM for URP Lit — do not drop it in as-is.**
  The supplied ORM packing (R = AO, G = Roughness,
  B = Metalness, with B = 0) is not URP Lit's metallic-map
  packing. Repack externally into a Metallic map with
  R = Metalness (0 from the supplied ORM), G = Occlusion
  (from ORM R), B = Detail mask (0; no detail maps), and
  A = Smoothness (1 − Roughness, from ORM G). Alternatively
  supply a separate Occlusion map (occlusion in G). Dropping
  the ORM file straight into Lit's Metallic slot would read
  AO as metalness and roughness as occlusion — wrong.
- [ ] 5. **Resolution, memory vs hash cost.** Pick a size per
  object (1024 or 2048 are typical starting points; larger is
  not automatically better on Quest). At ASTC 6x6 with mip
  maps, one map is roughly 0.59 MiB at 1024×1024 or 2.37 MiB
  at 2048×2048, so four baked maps (base, normal, metallic,
  emissive) are roughly 2.4 MiB or 9.5 MiB per baked object,
  before other platform variants. The live shader instead
  shares three 512×512 maps (roughly 0.44 MiB total at ASTC
  6x6 with mips) and pays per pixel: 11 three-octave fbm
  fields (33 value-noise / ~132 hash calls) plus grain, and
  three texture taps. A baked URP Lit material pays no crack
  fbm/hash, but samples up to four maps and runs Lit lighting
  (which, unlike this shader, responds to additional lights,
  lightmaps/APV and reflection probes if enabled). No frame
  gain is claimed either way — profile the same scene.
- [ ] 6. **Import the baked maps.** Base and emissive: Texture
  Type Default, sRGB ON. Normal: Texture Type Normal map
  (sRGB off), Create from Grayscale OFF. Metallic/occlusion:
  Default, sRGB OFF. All: Wrap Clamp for a non-tiling object
  bake (Repeat only if the bake was authored to tile), Filter
  Bilinear or Trilinear, Generate Mip Maps ON, Compression
  Normal Quality, Android Max Size set to the baked size with
  ASTC 6x6 override.
- [ ] 7. **Build the URP Lit material.** Create a material with
  shader Universal Render Pipeline/Lit, Surface Type Opaque,
  Workflow Metallic. Assign Base Map, Normal Map, Metallic Map
  (and Occlusion Map if separate), and Emission Map with
  Emission enabled; set Metallic and Smoothness sliders to 1
  if the metallic map encodes them (the sliders multiply the
  map), Normal scale 1, and emission colour/intensity to match
  the frozen heat. Remember Lit lighting differs: additional
  lights, probes and lightmaps now affect the surface, and
  there is no flow, pulse, bubble or displacement animation.
- [ ] 8. **Swap on a duplicate and test.** Apply the Lit
  material to a duplicate mesh/scene, keep the live lava
  version for iteration, then check in the editor and in
  Altspace on standalone Quest, both eyes, and profile frame
  time and texture memory against step 1. If it is not faster
  or the frozen look is worse, revert to the live shader.

**Integrated route — not implemented:** merging lava cracks
into a base rock shader would keep the base lighting under the
effect but needs an edited copy per base shader; this package
does not do that — the replacement-material route (lava
material on the lake/channel/rock mesh) is the implemented
one. **Triplanar vs UV:** this shader is UV or world-XZ only,
no triplanar — world-XZ suits flat lakes, UV suits steep rock;
a triplanar lava would be a different, costlier shader and is
not included. **Bake-down vs procedural:** crust detail is
procedural noise plus the basalt set sampled in pattern space;
there is no baked crack texture to swap in, because the crack
network must drift, widen in heat zones and pulse.

## Route — upload check (numbering restarts)
- [ ] 1. Play-test in editor: lava visible on every intended
  renderer, crust drifting the right way, cracks glowing, no
  pink, no Console shader errors. (Flat-screen Play mode cannot
  reveal one-eye stereo faults or Quest fill cost — headset
  check is step 6.)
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
  Upload all / Analyze bundle). Read the checklist and Logs pane;
  press Re-check after fixing anything. Watch: Materials (empty
  slots, broken shaders, Built-in pipeline shaders pink), VR
  shaders (hand-written pass eye / read screen textures per eye),
  Shader stripping (Strip Unused Variants), Reflection probes
  (realtime flagged; Probe Blending/Box Projection), Scene size
  (~1M tris / 1024MB textures), Android textures <= 2048
  compressed. First build is slow (platform imports + shader
  compilation for Vulkan/GLES3 and D3D11/D3D12/Vulkan); later
  builds use the shader cache.
- [ ] 6. After the confirmation, visit via WORLDS > MY WORLDS or
  Enter world. Check in Altspace on PC and standalone Quest, both
  eyes: lake/channel/rock routes, flow direction, edge cooling
  rim, bubble domes in Bubbly, crust shadowed by banks, glow
  light on nearby objects, 30+ seconds, and frame time with the
  lava filling the view. After a re-upload, wait/rejoin past the
  ~5-minute scene cache before judging a fix.
- [ ] 7. If upload validation rejects custom shaders/materials,
  stop and note the exact message from the checklist/Logs — do
  not substitute the VRChat Built-in shader.

## Standalone Quest budgets (official docs, checked 16 Dec 2026)
Source: SideQuestVR/CreatorSDK Docs/reference/performance.md,
building-in-unity/builder.md, publishing.md,
getting-started/installation.md, components/rendering.md.
- Build for Quest first. Quest: Forward rendering, max 4 extra
  lights per object, only the main directional light casts
  shadows (hard, 1 cascade, 1024), Vulkan with GLES3 fallback. No
  SSAO/decals on Quest; hard shadows only. This shader reads the
  main directional + its shadow and SH ambient only; it spends
  none of the extra-light budget (an orange glow point light you
  add spends budget on the objects it touches, not on the lava).
- Realtime reflection probes do not update on Quest (probe Type:
  Baked). Keep Probe Blending + Box Projection on in URP assets
  including Android, or probes will not blend/box-project in the
  app even though the app has both on. This lava reads no probe;
  other materials may.
- Scene size checklist warns above ~1,000,000 triangles or
  >1,024 MB textures for the whole world — Quest budget ceilings,
  not targets. The lava geometry counts once; a subdivided lake
  for displacement is the tri cost to watch (Route D step 1).
  The three 512×512 basalt maps count toward the texture budget
  (small; ASTC-compressed on Android).
- Android textures >2048 warn; uncompressed >=1024 warn. Set
  Android Max Size <= 2048, compressed (no mandated ASTC block
  size documented; 1024×1024 is plenty for most Quest textures).
  The supplied 512×512 set is already inside the rule.
- Strip Unused Variants: Project Settings > Graphics > URP >
  Additional Shader Stripping Settings. This shader declares
  instancing, fog and main-light-shadow variants; stripping
  keeps only the ones your project settings use.
- Upload limits: docs conflict on `asset.world` — **1 GiB**
  (Publishing) vs **300 MB** (Troubleshooting). **Plan to 300 MB**
  until SideQuest clarifies. index/script 10MB, other web files
  50MB each.
- Materials checklist flags empty slots, broken shaders and
  Built-in pipeline shaders (pink); VR shaders checklist checks
  the stereo macros. Opaque/depth textures are off on Quest —
  this shader reads neither.
- No official draw-call limit found in the inspected docs —
  unverifiable, not invented here. No custom-shader ban; custom
  shaders are documented. Each lava object is one forward draw
  per material slot (plus shadow-map draw if Cast Shadows On):
  share one material across lavas with the same look.

## Performance — findings first
**Findings, from the code.** The dominant cost is per-pixel
procedural noise, paid in both eyes over every lava pixel:
11 three-octave fbm fields per pixel in Flowing/Settled at the
defaults (domain warp x2, crack field at two scales, crack
erosion, plate id, heat zone, pool, crust detail + 2
bump-gradient taps = 33 value-noise evaluations, ~132 hash21
calls) plus one grain value-noise (4 more hash21 calls). Next:
three texture taps (albedo, ORM, normal) at Crust texture
amount above 0, at
one pattern-space projection — there is **no triplanar** (single
UV or world-XZ projection), so no 3x texture cost. PBR/emissive
work is comparatively light: one main-light shadow lookup,
SampleSH ambient, two pow (temperature, specular) and one exp
(glow) at the defaults. The hue-shift function is called twice
per pixel (melt + glow spill) but returns immediately at Lava
colour 0 — the default — so no hue rotation runs at defaults.
Branches are mostly uniform
(material properties / mode), so they gate per wavefront, not
per pixel; Bubbly's 3x3 bubble search is the one mode-gated
heavy block (fragment, plus vertex when displacement is on).
Passes/overdraw: one opaque forward pass (Queue Geometry,
RenderType Opaque, no Blend state, ZWrite On, Cull Back, ZTest
default LEqual, fog in this pass only), early-Z friendly, no
transparency overdraw. ShadowCaster (ZWrite On, ZTest LEqual,
ColorMask 0, Cull Back) re-runs vertex displacement when the
renderer casts shadows; DepthOnly (ZWrite On, ColorMask R,
Cull Back) re-runs it only when a depth-texture pass runs
(Windows; Quest opaque/depth textures are off). So a
subdivided lake pays displacement vertex fbm in the forward
pass, again for shadow casting if enabled, and again for a
depth pass where one runs — not automatically three times on
Quest. No Scene Color/Depth dependence anywhere, and no
DepthNormals or Meta pass (emissive does not bake into
lightmaps/probes).

**Gates.** Output-identical exact-zero early-outs and reuse,
plus two opt-in toggles default off. All of these are uniform
branches on material properties, not keywords:
- Exact-zero (look cannot change): hue rotation skipped at
  Lava colour 0 (the default — saves 2 sin/cos rotations per
  pixel at defaults); domain warp skipped at Warp amount 0;
  pulse sine at Pulse amount 0; edge-cooling length at Edge
  cooling 0; glow exp/hue at Glow amount 0; specular pow at
  Specular 0; bump-gradient fbm taps at Bump strength 0;
  albedo/normal texture samples at Crust texture amount 0
  (ORM still sampled — its B channel tints specular regardless;
  B is 0 in the supplied ORM, so no tint with this set).
  Shared (1-lavaMask), edge-cooling factor and mode factors are
  computed once. At shipped defaults only the hue early-out and
  the reuse fire; the rest help only when you zero those sliders.
- Opt-in Performance toggles (Inspector, end of list, both
  **off by default**, ticking either **changes the look**):
  **Performance: fast cracks** — single-scale crack field,
  skips 1 of the 11 fbm fields (3 value-noise / ~12 hash calls
  per pixel), finer crack detail goes;
  **Performance: skip crust bump detail** — skips the 2
  bump-gradient fbm taps (6 value-noise / ~24 hash calls per
  pixel), procedural relief flattens (normal map still
  applies). Both on: 8 fbm fields remain, plus grain. The
  preview does not show either toggle; it always shows the
  full-quality look Unity renders with both off. Try them only
  if profiling shows the lava is the bottleneck over a large
  area.
- Gate mechanism, plainly: both toggles are [Toggle] Float
  material properties stored on the material and read as
  uniform branches. No shader_feature or multi_compile keyword
  exists for either, so ticking one creates no shader variant
  and both code paths stay in the compiled shader. Uniform
  means one decision for every pixel of that material, so a
  GPU may skip the block — but that is not a compile-time
  exclusion and no frame saving is guaranteed or measured.
  Existing property names/types are unchanged, so saved
  material values carry over; a material with no stored value
  for the two new toggles uses their shader default (off).
- No half-precision maths: all maths is float; the only half
  type is the half4 fragment return type in each pass.

**Earlier version / baseline, plainly:** no measured
before/after comparison exists and **no frame-time gain is
claimed** for the gates above. If comparing against an earlier
version of this shader, keep a copy of that earlier shader and
material, profile both in the same scene on standalone Quest
(both eyes, lava filling the view), and compare frame time
there; a file hash alone is not a baseline measurement.

## Cost / limits (opaque procedural surface — stated plainly)
Queue Geometry, opaque, no Blend state, Cull Back, ZWrite On,
ZTest default (LEqual): no transparency, no overdraw beyond
the surface itself, early-Z friendly. The cost is per-pixel
maths: 11 3-octave value-noise fbm fields at the defaults
(domain warp x2, crack field at two scales, erosion, plate
id, heat zone, pool, crust detail + two bump-gradient taps =
33 value-noise / ~132 hash calls, plus grain value-noise /
4 hash calls) and three texture samples (albedo, ORM, normal
at Crust texture amount above 0; albedo/normal skipped at
exactly 0, ORM still sampled for its blue-channel specular
tint, which is 0 in the supplied ORM).
Bubbly mode adds a 3x3 bubble search per pixel (and per vertex
when displacement is on). Vertex displacement adds fbm per
vertex in the forward pass, in ShadowCaster when the renderer
casts shadows, and in DepthOnly only where a depth-texture
pass runs (Windows, not Quest). **Gating:**
displacement skips when the toggle is off or amount is 0; bubble
search runs only in Bubbly mode; exact-zero early-outs and the
two default-off Performance toggles are listed under Performance
above — GPU branches gate per wavefront/tile, not per pixel. Discipline, in order of effect:
smaller lava coverage (do not cover every surface in a world
with it); Cast Shadows Off on flat lakes; coarser displacement
mesh; Settled/Flowing instead of Bubbly over huge areas. Limits,
plainly: the surface is flat-shaded crust with bump, not real
height — silhouettes stay smooth except for vertex displacement;
displacement needs a subdivided mesh and does not recompute
normals; world-space mode stretches on steep/vertical faces
(use UV mode there); edge cooling is radial from the object
origin in local space, not distance to the mesh edge, so
irregular pools cool in a circle and scaled planes need the
radius set in local units (Route A step 6); one directional
light plus ambient — extra point/spot lights do not light the
crust, no lightmap/APV/probe response, so lava in baked shade
still glows by emission and its crust follows the main light,
not the bake; it emits no real light into the scene (add your
own glow light, Route D step 6); pattern-scale slider stops at
4, so very large 0..1-UV meshes cannot reach small plates
without better UVs (Route C step 3); seams can shimmer at
distance (procedural pattern, no mip-mapped crack texture —
lower Pattern scale or Detail amount on distant surfaces).
Forward rendering on Quest per SDK Setup. Test in the Quest
headset, both eyes, lava filling the view.

## Separate pieces (not in this shader)
A shader is only the surface. None of the following is included
or promised; each is separate work, and C# scripts / Udon do not
run in published Altspace worlds (world JavaScript or Visual
Scripting are the documented routes — all unverified here, keep
them out of the first test):
- **Real glow light:** an orange point/spot light above the lava
  lighting banks and players (Route D step 6) — scene lighting
  work, not a shader feature. Animated flicker on that light is
  JS/Visual Scripting work.
- **Embers, smoke, steam:** particles above the surface (the
  preview's drifting embers are preview scenery only).
- **Animated heat / eruption events:** driving Heat intensity,
  Mode or Flow speed from world JavaScript / Visual Scripting
  is unverified; never drive a shared material.
- **Damage / respawn on touch:** collider + world logic, not
  the material.
- **Integrated lava inside a base rock shader:** not implemented
  (see Baking); replacement-material route only.

## Deviations from VRChat version (stated plainly)
- Pipeline: URP Core.hlsl + Lighting.hlsl (GetMainLight with
  shadow coordinate, SampleSH), HLSLINCLUDE shared by all three
  passes (displacement + noise helpers), TransformObjectToWorld /
  TransformWorldToHClip / TransformObjectToWorldNormal /
  TransformObjectToWorldDir, GetCameraPositionWS, CBUFFER
  UnityPerMaterial (30 properties in Properties order; the three
  textures are TEXTURE2D/SAMPLER pairs with no _ST in the
  CBUFFER, as the original ignored Inspector tiling/offset),
  half4 output (was fixed4), float maths unchanged. Tags gain
  RenderPipeline=UniversalPipeline; Cull Back / ZWrite On made
  explicit (Unity defaults in the original); LOD 200 kept.
  FallBack "Diffuse" becomes FallBack Off with explicit
  ShadowCaster + DepthOnly passes.
- Shadow receiving: preserved — GetMainLight(shadowCoord) +
  _MAIN_LIGHT_SHADOWS / _MAIN_LIGHT_SHADOWS_CASCADE variants
  replace SHADOW_ATTENUATION. No _MAIN_LIGHT_SHADOWS_SCREEN
  variant and no soft-shadow keyword (Quest shadows are hard,
  one cascade, 1024): if the project enables screen-space
  shadows, this material falls back to unshadowed crust rather
  than failing. Specular sheen is not shadow-attenuated, as in
  the original.
- Displacement in shadow/depth: the original's shadow caster
  ignored vertex displacement; this port applies the same
  displacement in ShadowCaster and DepthOnly so cast shadow and
  Windows depth texture match the displaced surface. Slight
  extra vertex cost; silhouette now agrees.
- Fog: scene fog via MixFog/ComputeFogFactor, as the original
  applied UNITY_APPLY_FOG. No look change intended.
- Ambient/light: SampleSH replaces ShadeSH9; main-light colour/
  direction replace _LightColor0/_WorldSpaceLightPos0, with a
  guarded zero-sun when the scene has no main light (ambient +
  emissive remain). Additional lights, lightmaps/APV and
  reflection probes are not read, matching the original.
- Normal unpack: URP UnpackNormal on the sampled normal map,
  then _NormalStrength scales XY exactly as the original did.
  Tangent sign passed through as authored, as the original.
- Instructions: no Udon; animated heat/glow-light flicker
  rerouted to JS/Visual Scripting as unverified separate pieces;
  basalt texture Android budgets stated; two instruction
  corrections against the VRChat text, both from the code:
  Edge cooling radius is in local object units (scaled plane:
  set it near the local radius, Route A step 6), and Pattern
  scale cannot exceed its 0.1–4 slider range for large 0..1-UV
  meshes (Route C step 3). Steps updated for Unity 6000.3.21f1.
- Maths, constants, original 31 properties, modes, presets, gating
  thresholds (displacement toggle/amount, Bubbly bubble search),
  opaque single-forward-pass design unchanged. No drastic
  Altspace visual change to reflect in the preview.

## Verification status (honest)
- Property/preset parity checked against the VRChat version
  and the preview controls (mode selector + big colour
  slider + 19 sliders + 5 colour pickers + 1 checkbox = 27 of
  33 live, 0 preview-only controls, 6 Inspector-only properties,
  load defaults = shipped defaults, Volcano Lake active on
  load), 16 Dec 2026. Original 31 properties unchanged; 30
  properties declared in the CBUFFER in order plus 3 textures;
  fragment/vertex maths constants checked against the original;
  texture PNGs are the supplied 512×512 set (ORM blue = 0).
- Instruction labels checked against Creator SDK docs listed
  above, 16 Dec 2026.
- NOT verified: Unity 6000.3.21f1 compile, Altspace Builder
  upload validation, in-Altspace look, Quest frame time.

## First test checklist / likely errors
- [ ] Pink: wrong pipeline (Built-in project / VRChat file) or
  shader compile error; copy the exact Console line.
- [ ] Plates enormous / microscopic: Pattern scale vs your UVs.
  In UV mode the pattern follows UV units; raise/lower Pattern
  scale, or tick World-space pattern for metre-true sizing on
  flat geometry.
- [ ] Pattern stretches down a slope: you are in World-space
  mode on steep geometry. Switch to UV mode (Route C).
- [ ] Flow runs backwards: add 180° to Flow direction.
- [ ] Whole surface glowing, no crust: Crust coverage too low
  or Crack width too high. Raise coverage toward 0.7, lower
  crack width. Check Mode is not Bubbly with coverage already
  low (Bubbly subtracts a further 0.12).
- [ ] Crust pitch black: the scene has no main directional
  light/ambient, or crust colours are near black. The melt is
  emissive and unaffected; add scene lighting for the crust.
- [ ] Crust not shadowed by banks/rock: Receive Shadows On, the
  occluder casts, main directional casts shadows; screen-space
  shadows enabled in the project = unshadowed fallback by design
  (see Deviations).
- [ ] Rim never cools / whole lake cooled: Edge cooling radius
  is in local object units — on a scaled plane set it near the
  local radius (Route A step 6), not world metres.
- [ ] Wobble faceted or invisible: mesh not subdivided enough
  (Route D step 1), or Vertex displacement unticked / amount 0.
  Single quad = no wobble, by design (Route A step 9).
- [ ] Bubble domes poke through banks: Bubbly displacement adds
  ~1.6× Displacement amount on top; lower amount or raise banks.
- [ ] Crust texture smeared/wrong scale: Texture scale is
  repeats per plate in pattern space; Inspector tiling/offset
  does nothing. Check ORM sRGB is OFF and normal map type is
  Normal map.
- [ ] Seams shimmer at distance: procedural pattern with no
  mip-mapped crack texture. Lower Pattern scale or Detail amount
  on distant surfaces.
- [ ] Nearby objects do not glow orange: the shader emits no
  real light. Add your own glow light (Route D step 6).
- [ ] Point/spot lights do not light the crust: by design, main
  directional + ambient only, as in the original.
- [ ] Frame time spikes with lava filling view: per-pixel fbm
  cost, both eyes. Smaller coverage first, then Cost section
  order; Bubbly over a huge lake is the worst case.
- [ ] Builder Materials/VR shaders fail: stereo macros are in
  the .shader file (all three passes); empty material slots and
  Built-in shaders are flagged. Record the exact checklist/Logs
  message.
- [ ] Passthrough hole wrong / Safe warning: shader writes no
  stencil bit 128; Safe BS/Mobile applies to avatars/inventory,
  not this world material.
- [ ] Upload size fail: keep asset.world under 300 MB (docs
  conflict 1 GiB vs 300 MB). One eye only: stereo macros are in
  the .shader file; record Builder VR-shaders message; check in
  headset, not Play mode. Pink on one platform only: missing
  graphics-API variants — Setup Graphics APIs fix, rebuild. Old
  version after re-upload: ~5-minute scene cache; wait and
  rejoin before judging.

## References
- Technique: domain-warped ridged-noise crack network at two
  scales (deliberately not Voronoi cells), heat-zone crack
  widening with molten pools, temperature emissive ramp with
  per-plate pulse and radial edge cooling, hue-rotation colour
  sweep, noise-gradient crust bump + normal-mapped PBR basalt
  set (albedo/normal/ORM), crack glow spill, molten specular
  sheen, selectable vertex displacement with Bubbly bubble
  domes, implemented for this shader series; no third-party code
  copied. Preview night sky, ridge silhouette and drifting
  embers are procedural preview scenery — in Unity the material
  goes on your own lake/channel/rock geometry.
