# Waterfall — AltspaceVR (URP port)

Unity **6000.3.21f1** · **URP 17.4.0** · Creator SDK **4.0.46**
(13 Dec 2026) · standalone Quest assumed, Forward rendering.
Port of the VRChat Quest waterfall (#25 in the Quest Shaders
series: Unity 2022.3.22f1 / Built-in RP / VRChat Worlds SDK
3.10.6). The VRChat files will not work here — these are the URP
versions. Same properties (all three Properties blocks
line-identical), same flow/foam/pool/mist maths and constants,
same builder geometry, materials, queues and audio placement.

**Five objects, three shader files, one reflection probe, three
audio sources — the core setup:**

1. **Cliff** — your rock + channel notch (your Altspace Rock &
   Moss port, URP Lit, or the included demo rock for preview).
2. **River+fall** — ONE ribbon river→lip→pool,
   `Altspace/Waterfall`, queue 3010.
3. **Foam cone** — wide flat cone on the pool,
   `Altspace/Waterfall Foam Pool` Mode 0, queue 3000.
4. **Mist** — 3 open cylinders on the impact, same shader
   Mode 2, queue 3020.
5. **Pool** — flat disc, same shader Mode 1, queue 2990.

Mode is whole numbers only: exactly 0, 1 or 2. Fastest route:
the editor builder (Route A) builds the whole preview scene.
Manual route: Routes B–F. The builder is an Editor script: it
does not run in a published Altspace world; the generated
meshes, materials and objects are what upload.

## Read this first

1. **One ribbon, not two.** River is NOT a separate strip. A
   separate overlapping river plane = broken merge at the lip.
   One mesh, one material, one flow phase river→lip→pool.
2. **No drastic Altspace change.** Nothing was removed or
   replaced: the VRChat original had no Light Volumes, no
   GrabPass / Scene Color / Scene Depth dependence and no
   screen textures, so there is no VRChat-only feature to
   lose. The change is the URP pipeline underneath (probe
   sampling via URP, stereo macros, CBUFFER — see Deviations).
   The web preview look and controls carry over unchanged.
   Two platform substitutions are stated plainly: audio is a
   plain Unity AudioSource (there is no VRC Spatial Audio
   Source in Altspace; volumetric radius has no equivalent
   here), and Bakery does not apply (Altspace uses Unity/URP
   baked lighting + baked reflection probes).
3. **Lighting, honestly.** All three shaders are unlit
   pass-through, as the originals. Water colour is the pale
   Deep/Shallow base blended toward the **baked reflection
   probe** by Fresnel, plus foam colour and a fixed
   `_SunColor` glint (not the scene sun). No lamp, ambient,
   light-probe, lightmap or shadow response on the water; a
   dark room does not darken the falls and a lamp beside
   them does not light them. Match Deep/Shallow (keep them
   pale — the probe carries the colour), Foam and Sun colour
   to your baked world by eye, and bake the probe from your
   scene. Demo rock is fake-sun unlit. Scene fog: the
   shaders take URP fog (MixFog), as the surface originals
   took Built-in fog.
4. **Transparent overdraw is the cost — stated plainly.**
   Four transparent layers stack at the impact point (pool
   2990, foam 3000, sheet 3010, mist 3020), all double-sided
   (Cull Off), ZWrite Off, in **both eyes**. Hash evaluations
   per covered pixel per eye: sheet 80, foam cone 36, pool
   84, mist 24 per shell layer (3 shells × 2 faces can stack
   6 layers). Optional sheet shells are OFF by default for
   exactly this reason. Invocation counts, not frame times.
   Falls filling the view in a busy world is the worst case;
   first knobs: shells off → one mist shell → smaller pool
   disc → barrier keeping visitors back from the sheet.
5. **No depth fade.** Opaque/depth textures are OFF on Quest
   in AltspaceVR and these shaders read neither, so shore
   foam is a manual UV radial mask and intersections clip
   hard. Sorting is by render queue then object centre; keep
   other transparents (glass, particles) out of the pool
   area, and keep visitors in front of the sheet (barrier /
   rocks) — behind or through it, it reads as a curtain.

## Target workflow (checked 16 Dec 2026)
- Relaunched AltspaceVR Creator SDK **4.0.46** (SideQuest
  package registry, published 13 Dec 2026; deep-research
  recheck 16 Dec 2026 against official altvr.app docs +
  SideQuestVR/CreatorSDK docs). GitHub main/docs may lag
  (4.0.44/4.0.45 wording) — installer/registry is
  authoritative for latest.
- Unity **6000.3.21f1** exactly, URP **17.4.0**, Universal 3D
  template.
- **Standalone Quest assumed.** The Android/Quest build is
  the limiting build; judge performance there, not desktop.
  Forward rendering on Quest (Forward suggested or Forward+
  on Windows).
- Android Build Support (SDK/NDK/OpenJDK) + Windows Build
  Support (IL2CPP) modules — Builder builds both platforms.
- Upload with Creator SDK > Builder (Altspace Builder).
- NOT the VRChat workflow (Unity 2022.3 Built-in RP) — those
  files will not work here, and the Builder checklist flags
  Built-in pipeline shaders as pink.
- Verify SDK in Window > Package Manager > SideQuest Creator
  SDK; use Update if older. If Package Manager stalls at
  4.0.17, your Unity patch version is wrong.

## Custom shaders in AltspaceVR (documented)
Custom shaders in VR are explicitly documented for this SDK:
single-pass instanced / multiview rendering. A hand-written
.shader must carry UNITY_VERTEX_INPUT_INSTANCE_ID,
UNITY_VERTEX_OUTPUT_STEREO, UNITY_SETUP_INSTANCE_ID,
UNITY_INITIALIZE_VERTEX_OUTPUT_STEREO and
UNITY_SETUP_STEREO_EYE_INDEX_POST_VERTEX — all three shaders
here have all of them, in the .shader files themselves, in
every pass (the Builder VR-shaders check reads those files).
Quest opaque/depth textures are OFF and Scene Color / Scene
Depth are Windows-only; these shaders read neither (no
GrabPass, no screen textures). They have **no Stencil block
and do not write passthrough stencil bit 128**. The
Safe-level 15-shader `BS/Mobile/...` restriction applies to
other players' copies of custom avatars and inventory
objects, **not to world scene materials** — no BS/Mobile
replacement is needed. Documented support is not the same as
these files having passed upload validation — untested
(below). The builder C# is editor-only; no runtime C# is
needed or included.

## Files
- `WaterfallAltspaceURP.shader` — `Altspace/Waterfall`,
  Queue Transparent+10, Blend SrcAlpha OneMinusSrcAlpha,
  ZWrite Off, Cull Off, single UniversalForward pass, no
  ShadowCaster/DepthOnly. 19 properties.
- `WaterfallFoamPoolAltspaceURP.shader` —
  `Altspace/Waterfall Foam Pool`, Queue Transparent (builder
  materials override to 2990/3000/3020), same blend/cull,
  single UniversalForward pass. 20 properties.
- `WaterfallDemoRockAltspaceURP.shader` —
  `Altspace/Waterfall Demo Rock`, opaque Queue Geometry,
  Cull Off, UniversalForward + ShadowCaster + DepthOnly.
  3 properties. Preview scenery only.
- `WaterfallAltspaceBuilder.cs` — editor-only builder
  (Tools > Waterfall Altspace). Place in an Editor folder.
- `waterfall-impact.ogg`, `waterfall-hiss.ogg`,
  `pool-lap.ogg` — three mono Vorbis loops, 10.5 s each,
  byte-identical to the VRChat package/page files. No
  third-party licence document was present in the source
  package; they are included as the series' own shipped
  assets — provenance/licence beyond that is **not verified**
  (see Verification). No textures are supplied or needed:
  all three shaders are procedural. Zero texture memory
  (the baked probe cubemap is scene data, not a download).

## Properties

### Altspace/Waterfall (19, identical to VRChat Quest/Waterfall)
| Property | Range / type | Default | What it does |
|---|---|---|---|
| `_MainTex` | 2D, hidden | white | Unused (UV source only); never sampled |
| Deep colour `_DeepColor` | Color | (0.05,0.11,0.13) | Keep pale, probe carries colour |
| Shallow colour `_ShallowColor` | Color | (0.36,0.49,0.52) | Keep pale |
| Clarity `_Clarity` | 0–1 | 0.55 | Lower = clearer (alpha scale) |
| Reflection strength `_ReflectionStrength` | 0–2 | 1 | Probe blend strength |
| Reflection roughness `_Roughness` | 0–1 | 0.12 | Probe mip / perceptual roughness |
| Sun glint `_SunGlint` | 0–4 | 1.6 | Fixed-sun sparkle strength |
| Sun colour `_SunColor` | Color | (1,0.88,0.66) | Glint colour |
| Fresnel power `_FresnelPower` | 1–8 | 5 | Edge reflection falloff |
| Fresnel strength `_FresnelStrength` | 0–2 | 1 | Edge reflection amount |
| Foam amount `_FoamAmount` | 0–2 | 1.1 | Lip/bank/aeration foam |
| Foam colour `_FoamColor` | Color | (0.96,0.98,0.99) | Foam + hole rims |
| Overall opacity `_Opacity` | 0–1 | 1 | Whole-sheet alpha (shells 0.45/0.40) |
| Flow speed `_FlowSpeed` | 0–3 | 1.1 | Streak scroll speed |
| Lip curve `_LipCurve` | 0–2 | 0 | Vertex bend (0 if mesh pre-bent) |
| Tube narrowing `_TubeNarrow` | 0–0.9 | 0 | Lip pinch (0 if pre-shaped) |
| Fall spread `_FallSpread` | 0–1 | 0 | Extra width (0 if pre-shaped) |
| River width `_RiverWidth` | 0.5–2 | 1 | River width (1 if pre-shaped) |
| Lip position V `_LipV` | 0.05–0.95 | 0.62 | River above, fall below (builder sets from mesh) |

Shared names/values with the Altspace Water port: copy
Deep/Shallow/Clarity/Reflection/Roughness/Fresnel/Foam across
so falls and pool match a lake/river using that shader.

### Altspace/Waterfall Foam Pool (20, identical to VRChat)
| Property | Range / type | Default | What it does |
|---|---|---|---|
| `_MainTex` | 2D, hidden | white | Unused (UV source only) |
| Deep / Shallow / Clarity / Reflection / Roughness | as sheet | as sheet | Shared water values |
| Fresnel power / strength | 1–8 / 0–2 | 5 / 1 | Probe blend (foam ×0.35, mist fixed 0.3×) |
| Foam amount / colour | 0–2 / Color | 1.1 / (0.96,0.98,0.99) | Foam flecks, shore foam, mist tint |
| Overall opacity `_Opacity` | 0–1 | 1 | Per-mode alpha scale |
| Mode `_Mode` | 0–2 | 0 | 0 Foam Cone, 1 Pool, 2 Splash Mist — whole numbers only |
| Mist amount `_MistAmount` | 0–2 | 0.5 | Mode 2, for 3 shells |
| Mist rise `_MistRise` | 0–4 | 1.6 | Mode 2 upward drive |
| Ripple strength `_RippleStrength` | 0–2 | 0.8 | Impact rings (Modes 0/1) |
| Edge fade `_EdgeFade` | 0.05–1 | 0.45 | Foam cone rim fade |
| Impact centre `_ImpactCentre` | Vector | (0.5,0.5,0,0) | UV where falls land (builder pool: 0.5,0.44) |
| Flow speed `_FlowSpeed` | 0–3 | 1 | Foam/mist time |
| Pool speed `_PoolSpeed` | 0–3 | 1 | Pool time, separate from fall |
| Shore foam width `_ShoreFoam` | 0.01–0.4 | 0.16 | Manual-UV shoreline band |

### Altspace/Waterfall Demo Rock (3, identical to VRChat)
| Property | Range / type | Default | What it does |
|---|---|---|---|
| Tint `_Tint` | Color | (1,1,1) | × vertex colour (ground/boulder tints in builder) |
| Sun direction `_SunDir` | Vector | (0.55,0.75,0.45,0) | Fake sun |
| Brightness `_Brightness` | 0–2 | 1 | Overall level |

## How it works
Sheet: one flow phase scrolls streak noise river→lip→fall,
stretching and accelerating as it drops (per-strand speed,
domain warp); river pattern crossfades in above the lip;
aeration whitens the fall downward; foam gathers at lip,
banks and base; breakup holes get white rims; alpha breaks
the fall into strands while the river stays solid — no seam
because it is one mesh/material/pattern. Vertex shaping
(lip curve, tube narrowing, fall spread, river width) is
opt-in for straight planes; defaults leave a modelled ribbon
exactly as modelled; the base flutters, the lip stays pinned.
Foam cone: polar churn + impact core, gone before the rim.
Pool: dual-panning current flowing downstream (+V), impact
flecks, manual-UV shore foam, rim dissolves. Mist: noise on
a circle in U (no wrap seam), density killed at shell
silhouettes by |dot(view, normal)| so no card edge shows.
Reflection: URP GlossyEnvironmentReflection from the baked
probe (box projection/blending by URP keywords), blended
over the pale base — not added onto saturated colour.
Time is wrapped (fmod 240 s) and the noise lattice wrapped,
so long sessions do not degrade. No baking in the shaders
themselves, no UV/triplanar choice: UVs are the contract
above; nothing is textured.

## Setup — common prerequisites (once)
- [ ] 1. Download the three `.shader` files,
  `WaterfallAltspaceBuilder.cs`, the three `.ogg` clips and
  this README. No textures, no package to install.
- [ ] 2. Unity Hub: install/open exactly Unity 6000.3.21f1
  with Android Build Support (SDK/NDK/OpenJDK) and Windows
  Build Support (IL2CPP).
- [ ] 3. Create/open a Universal 3D (URP) project in your
  Altspace world project (one scene per project recommended,
  spawn point present). Do not use a Built-in RP project.
  Duplicate/back up the scene before importing anything.
- [ ] 4. Install the Creator SDK: download
  `Install-com.sidequest.creator-sdk-latest.unitypackage`,
  double-click it with the project open, or Assets > Import
  Package > Custom Package... and import everything.
  Updates: Window > Package Manager > SideQuest Creator SDK
  > Update (4.0.46).
- [ ] 5. Run Setup: Creator SDK > Setup, press Fix All.
  Leave every item green: Universal Render Pipeline (Forward
  on Quest; Forward suggested or Forward+ on Windows),
  Graphics APIs, Linear colour space. Keep **Strip Unused
  Variants** ticked and **Probe Blending + Box Projection**
  enabled in the URP assets **including the Android asset**
  — without them the falls' probe will not blend/box-project
  in the app. Android renderer: Soft Shadows / SSAO / Decal
  off (Quest guidance); do not hand-tune beyond Setup.
- [ ] 6. Make folders `Assets/WaterfallAltspace/Shaders/`,
  `.../Audio/`, `.../Editor/`. Drag the three shaders into
  Shaders, the three oggs into Audio, the builder .cs into
  Editor (editor-only — it must not sit in a runtime folder).
  Wait for compile; Console (Window > General > Console):
  no red errors. Pink/errors: stop, report the exact line.
- [ ] 7. Pick the route: **Route A** builder preview scene
  (fastest, whole falls out of the box), or manual
  **Routes B–F** (cliff+probe, sheet, foam+mist, pool,
  sound), then **Route G** performance and the upload check
  either way.
- [ ] 8. Renderer settings on every water object (sheet,
  shells, foam, mist, pool): **Cast Shadows Off, Receive
  Shadows Off** (Cast On = solid waterfall shadow on the
  pool), Light Probes Off, Reflection Probes **Blend
  Probes** with the falls probe in **Anchor Override**,
  motion vectors Off, never Batching Static / Occluder, not
  Static. Keep on Default layer (layers 25+ belong to the
  app). Demo cliff/ground/boulders: Cast/Receive On as the
  builder sets, Reflection Probes Off.
- [ ] 9. Render queues are set on the materials, not left to
  sorting luck: pool **2990**, foam **3000**, sheet **3010**
  (optional inner/outer shells 3005/3015, off by default),
  mist **3020**. Manual route: set each material's Render
  Queue in the Inspector to match.
- [ ] 10. Real metre scale, Linear colour space. No main
  light is required for the falls to appear (unlit + probe),
  but your baked lighting/probe must match the scene the
  falls sit in — re-bake after moving them.

## Route A — builder preview scene (numbering restarts)
- [ ] 1. **Tools > Waterfall Altspace > Build Preview
  Scene.** It builds demo cliff + skirt, ground, 10 boulders,
  river+fall ribbon (140×28), optional inner/outer shells
  (switched OFF), foam cone, 3 mist shells, pool disc,
  3 audio sources, baked reflection probe (water hidden
  during bake) and a visitor barrier, and saves
  `Assets/WaterfallAltspace/WaterfallAltspacePreview.prefab`.
- [ ] 2. Check Console: no red. Falls running in Scene view,
  prefab saved. Red error: send the exact line, do not
  substitute the VRChat shaders/builder.
- [ ] 3. Drag/rotate the `WaterfallAltspacePreview` root to
  where the falls belong. Scale the root **uniformly only**
  if bigger. Aim by rotating the root, never by remodelling.
- [ ] 4. Moved it, or changed sky/lighting? **Tools >
  Waterfall Altspace > Bake Reflection Probe (hides water)**
  with the root selected. The probe must capture your scene,
  not the demo. Order: bake world lighting first, probe
  second, always.
- [ ] 5. Verify the 3 audio objects: plain AudioSource,
  Loop + Play On Awake on, Spatial Blend 1, Doppler 0,
  Logarithmic, volumes 0.9/0.45/0.3, Max Distance 30/18/14.
  There is no VRC component to add in Altspace.
- [ ] 6. DemoCliff / DemoGround / DemoBoulders are preview
  scenery (demo rock shader, unlit, no lightmaps). Swap in
  your rock material/cliff or delete them in a real world.
  Sheet shells stay OFF unless the fall looks thin and
  frame rate allows (Route G).
- [ ] 7. Re-running Build **resets generated materials/
  meshes** — duplicate the WaterfallAltspace folder first if
  you have tweaks to keep.
- [ ] 8. Checkpoint: unbroken flow river→pool, foam at the
  strike point with no hard ring, mist with no seam or shell
  edges, pool current flowing away from the cliff. Then
  Route G + upload check.

## Route B — manual cliff + probe (numbering restarts)
- [ ] 1. Cliff: your rock material (Altspace Rock & Moss
  triplanar, or lightmapped URP Lit). Channel notch on top,
  lip, face a sheet can hug, flat ground at base.
- [ ] 2. Cliff mesh extends **below pool level** as a contour
  skirt. No box hidden inside the cliff. Pool surface = cut
  plane (hole/slabs at base = interior geometry; delete it).
- [ ] 3. Hierarchy > right-click > Light > Reflection Probe,
  in front of the falls above the pool, box covering falls
  + pool. Type **Baked** (realtime probes do not update on
  Quest), Box Projection ON, Resolution 256, HDR ON.
- [ ] 4. Bake order: world lighting first. Then hide
  sheet/foam/mist/pool renderers (untick Mesh Renderer),
  bake the probe, unhide. Otherwise the cubemap captures
  the water itself (dyed-teal falls).
- [ ] 5. One probe serves the falls; Anchor Override on each
  water renderer (prerequisite 8) decides which probe URP
  blends. Probe box too small = reflection snaps at box edge.
- [ ] 6. Checkpoint: probe captures sky + rock, not water;
  falls not yet placed is fine — Routes C–E next.

## Route C — river + fall sheet (numbering restarts)
- [ ] 1. One ribbon: channel → cliff top → lip → pool,
  **60+ rows** (builder mesh 140×28). River a shallow dish,
  edges tucked into banks, narrows at lip; fall hugs the
  rock contour. UVs even by arc length, V=0 source, V=1 base.
- [ ] 2. Local axes: X across (origin centred), Y up, Z out
  of the cliff face. Apply transforms in Blender (Ctrl+A),
  scale 1,1,1. Aim by rotating the GameObject; never model
  facing −Z. Import Tangents = Calculate Tangent Space (or
  export tangents) — wrong tangents = wrong reflections.
- [ ] 3. Material: Create > Material, Shader
  **Altspace/Waterfall**, Render Queue **3010**, on the ribbon.
- [ ] 4. Lip Position V = V at the lip. Above: river+rapids.
  Below: fall. Lip Curve / Tube Narrowing / Fall Spread /
  River Width default to "leave my mesh alone" (0,0,0,1);
  raise only for a straight unshaped plane. Do not shape twice.
- [ ] 5. Renderer settings per prerequisite 8 (Cast/Receive
  Off, Blend Probes + Anchor Override, not Static).
- [ ] 6. Copy Altspace Water values across (same names) if
  the falls feed a Water pool/lake. Deep/Shallow **pale**.
- [ ] 7. Tune in order: Lip Position, Flow Speed, Foam
  Amount, Reflection Strength. Shaping sliders last.
- [ ] 8. Optional shells only if thin: duplicate ×2, scale
  0.92/1.08 across, nudge cm back/forward, Opacity ~0.45,
  queues 3005/3015. Costs overdraw — off by default.
- [ ] 9. Checkpoint: unbroken flow river→pool. Upside down
  = flip V. Invisible from behind = wrong/old shader file
  (these are double-sided).

## Route D — foam cone + splash mist (numbering restarts)
- [ ] 1. Foam: wide flat cone point up (height 5–10% of
  radius; builder 2.05 m radius, 0.20 m high), centred at
  impact, 1–2 cm above pool. UVs top-down planar 0–1,
  centre (0.5,0.5).
- [ ] 2. Material copy: Shader **Altspace/Waterfall Foam
  Pool**, Mode **0**, Render Queue **3000**, renderer
  settings per prerequisite 8.
- [ ] 3. Hard foam ring: lower Foam Amount, widen Edge Fade.
- [ ] 4. Mist: 3 open cylinders, no caps, widening up
  (builder radii 0.52/0.85/1.22 m, heights 2.9/2.6/2.2 m) on
  the impact. UV U round the shell, V=0 base, V=1 top.
- [ ] 5. Material copy Mode **2**, Render Queue **3020**,
  Mist Amount ~0.5 for 3 shells. Tune Mist Rise until it
  drives upward. No seam: noise wraps round U.
- [ ] 6. Checkpoint: foam at strike point fading out, no
  ring; mist rising, no vertical seam, no visible shell
  edges (silhouette fade). Flat planes instead of cylinders
  = visible edges; use cylinders.

## Route E — pool (numbering restarts)
- [ ] 1. Existing Altspace Water pool: keep it, add this disc
  1–2 cm above as overlay. No water: the disc IS the pool.
  Disc fills UV 0–1 (top-down planar; builder radius 5.4 m),
  **+V downstream away from the cliff** or the current runs
  into the rock. Mode **1**, Render Queue **2990**.
- [ ] 2. Impact Centre (UV) = where falls land (builder
  0.5,0.44). Tune Pool Speed (separate from fall), Ripple
  Strength, Depth Foam Shore Width.
- [ ] 3. Checkpoint at visitor height: current flows away,
  foam flecks fade through outer rings, shore foam rolls,
  rim dissolves (disc must fill UV 0–1), no swirl, still
  clean after 30 s. Half foam/half pool = Mode not exactly
  0, 1 or 2 on some material.

## Route F — sound (numbering restarts)
Never inside a shader. Plain AudioSources in Altspace —
no VRC Spatial Audio Source, no Gain/Near/Far/volumetric
settings to copy; Spatial Blend + Min/Max Distance are the
whole setup.
- [ ] 1. Select each ogg; Inspector top to bottom: Force To
  Mono ON, Load In Background OFF, Preload Audio Data ON,
  Load Type Compressed In Memory, Compression Format Vorbis,
  Quality 70, Sample Rate Preserve. Click **Apply**.
  (Builder does this; manual route verify. Clips are 10.5 s:
  Builder audio check warns on >10 s uncompressed — Vorbis
  Compressed In Memory is the documented fix. Long loops =
  Vorbis Q~70 mono; ADPCM short sounds only; PCM tiny
  one-shots; Streaming = disk reads, avoid on Quest.)
- [ ] 2. Android override: Android tab above import
  settings, tick Override, same values, Apply — all three.
  (Quest builds use the Android override.)
- [ ] 3. Empty GameObject at strike point: AudioSource,
  clip `waterfall-impact`, Volume 0.9, Min Distance 2,
  Max Distance 30.
- [ ] 4. Empty at mid-fall: `waterfall-hiss`, Volume 0.45,
  Min 1.5, Max 18.
- [ ] 5. Empty at outflow: `pool-lap`, Volume 0.3, Min 2,
  Max 14.
- [ ] 6. All three: Loop ON, Play On Awake ON, Spatial
  Blend 1 (fully 3D), Doppler Level 0, Rolloff Logarithmic.
  No Audio Listener in the scene (player brings one;
  Builder checklist flags scene cameras/listeners).
- [ ] 7. Checkpoint in headset: walk away — roar fades and
  stays at the falls; hiss at the sheet, lap at the outflow.

## Route G — performance / Quest tuning (numbering restarts)
- [ ] 1. Count transparent layers in the worst sightline:
  pool + foam + sheet (+2 faces) + 3 mist shells (+2 faces
  each) all stack at the impact point, both eyes. That
  stack, screen-filling, is the frame-time case.
- [ ] 2. Sheet shells OFF (default). Enable only if thin
  *and* frame rate allows; they are the first thing to cut.
- [ ] 3. Mist: drop to 2, then 1 shell before touching
  anything else; raise Mist Amount slightly to compensate.
- [ ] 4. Shrink the pool disc to the visible pool; the pool
  is the priciest layer per pixel (84 hash) and the largest.
- [ ] 5. Barrier/rocks keep visitors in front and off the
  sheet; a falls you cannot stand inside fills less screen.
  Keep glass/particles/other transparents out of the pool
  sightline; queues 2990/3000/3010/3020 stay deliberate.
- [ ] 6. Very wide falls: UV streaks stretch — split into
  two ribbons. Very tall: break the drop with a ledge
  (fake acceleration). One hero falls per view on Quest;
  duplicate falls share materials but still pay fill each.
- [ ] 7. Re-check look after tuning: foam/mist/pool still
  read, no queue pops against nearby transparents, still
  clean after 30+ s at the falls with avatars around.

## Preset values (web preview — read this before copying)
The six preview presets are **preview state, not material
presets**: normalised 0–1 sliders driving a Three.js scene
(speed→uSpeed 0.30+1.7×, poolSpeed→0.20+1.7×, width→sheet
scale 0.45+1.25×, curve→rebuilt preview geometry, hue→
Deep/Shallow/sky hue offset). There is no exact material
equivalent; the table is a starting-point translation only.
Classic Falls is active on load and ≠ shipped defaults
(Flow Speed preview 0.30+0.55×1.7≈1.24 vs material 1.1;
Pool Speed ≈1.05 vs 1; Foam 0.68 vs 1.1; Mist 0.8 vs 0.5;
Reflection 0.85 vs 1; Ripple 0.6 vs 0.8).

| Preset | speed | poolSpeed | width | curve | foam | mist | ripple | probe | hue |
|---|---|---|---|---|---|---|---|---|---|
| Classic Falls | .55 | .5 | .5 | .55 | .68 | .8 | .6 | .85 | .52 |
| Thundering | .95 | .85 | .9 | .4 | 1 | 1 | .9 | .45 | .5 |
| Thin Trickle | .3 | .3 | .12 | .75 | .25 | .15 | .35 | .7 | .55 |
| Tropical | .6 | .6 | .65 | .6 | .75 | .85 | .65 | .8 | .42 |
| Moonlit | .45 | .4 | .5 | .55 | .75 | .9 | .7 | 1 | .68 |
| Emerald Gorge | .7 | .55 | .4 | .85 | .65 | .7 | .55 | .6 | .36 |

Translate by eye: Flow Speed ≈ 0.30+1.7×speed on sheet,
Pool Speed ≈ 0.20+1.7×poolSpeed, Foam Amount / Mist Amount /
Ripple / Reflection Strength ≈ slider value (ranges differ;
preview foam 1.0 is below material max 2), width/curve are
geometry (scale the root / remodel or Lip Curve), hue is
Deep/Shallow colour choice. Preview toggles (Foam/Mist/
Pool/Probe on-off) = enable/disable those objects / set
Reflection Strength 0. Preview sound is generated WebAudio,
not the ogg clips.

## Route — upload check (numbering restarts)
- [ ] 1. Play-test in editor: falls running, foam/mist/pool
  present, no pink, no Console errors. (Flat Play cannot
  reveal one-eye stereo faults or Quest overdraw.)
- [ ] 2. Creator SDK > Builder, World tab. Sign in
  (altvr.app/link code).
- [ ] 3. Drop the .unity scene on the drop area; pick/create
  the world (Builder worlds Private by default); spawn point
  present (GameObject > BS > Player > Spawn Point).
- [ ] 4. Tick Upload after building if wanted, then Build &
  upload. Read checklist + Logs; Re-check after fixes.
  Watch: Materials (Built-in shaders pink), VR shaders
  (stereo macros), Shader stripping, Reflection probes
  (realtime flagged; Probe Blending/Box Projection), Scene
  size (~1M tris / 1024 MB textures), Android textures,
  Audio (>10 s uncompressed — ours are Vorbis), Cameras and
  audio listeners (none in scene).
- [ ] 5. Visit via WORLDS > MY WORLDS / Enter world. PC and
  standalone Quest, **both eyes**: falls identical per eye,
  front/side/behind-where-reachable, mirror if present
  (mirror = second render of all the transparency).
- [ ] 6. Sound walk-away, 30+ s clean, frame time at the
  falls looking at them with avatars around. After
  re-upload wait/rejoin past the ~5-minute scene cache.
- [ ] 7. If validation rejects custom shaders/materials,
  stop and report the exact checklist/Logs message — do not
  substitute the VRChat Built-in files.

## Standalone Quest budgets (official docs, checked 16 Dec 2026)
Source: SideQuestVR/CreatorSDK Docs/reference/performance.md,
building-in-unity/builder.md, publishing.md,
getting-started/installation.md, components/rendering.md.
- Quest: Forward, max 4 extra lights per object, only main
  directional casts shadows (hard, 1 cascade, 1024), Vulkan
  GLES3 fallback, no SSAO/decals. These shaders read no
  lights at all and spend none of that budget; demo rock
  casts into the main shadow map only.
- Realtime reflection probes do not update on Quest (Type
  Baked). Probe Blending + Box Projection on in URP assets
  incl. Android, or reflections ignore the probe box.
- Scene size warns above ~1,000,000 triangles / >1,024 MB
  textures (whole world). Builder preview geometry is small
  (sheet 140×28 ≈ 7.8k tris ×3 with shells, cliff 96×64,
  discs/cones/cylinders/boulders a few k — tens of k total,
  invocation/geometry counts, not a measured scene stat);
  zero texture memory. Cost is transparent fill, which no
  checklist measures — judge in headset.
- Android textures >2048 warn; uncompressed ≥1024 warn.
  None here. Audio >10 s uncompressed warns; clips are
  10.5 s Vorbis Compressed In Memory (~182 KB total download).
- Strip Unused Variants on; these shaders declare instancing,
  fog and reflection-probe keywords only.
- Upload limits conflict: `asset.world` **1 GiB**
  (Publishing) vs **300 MB** (Troubleshooting). Plan to
  300 MB. This set is kilobytes + ~182 KB audio.
- No official draw-call limit found — unverifiable, not
  invented. Core falls = 6 transparent draws (sheet, foam,
  pool, 3 mist; 8 with the 2 optional shells) + demo opaque draws.

## Performance — optimisation audit (17 Dec 2026)
Findings first, from the shipped code (SideQuest Creator SDK
4.0.46, Unity 6000.3.21f1, URP 17.4.0, standalone Quest
assumed explicitly, Forward):
- **Cost driver is transparent overdraw in stereo**, not
  geometry or draw calls. Core falls = 6 transparent draws
  (pool 2990, foam 3000, sheet 3010, 3 mist 3020; +2 optional
  sheet shells off by default), all Cull Off / ZWrite Off /
  SrcAlpha blending, so back faces and stacked shells each
  pay full fragment cost per eye where they cover a pixel.
- **No texture taps** in the water shaders (_MainTex declared,
  never sampled): no normal map, no refraction, no Scene
  Color, no Scene Depth / depth texture, no opaque texture —
  nothing depends on screen textures that are off on Quest.
  The only texture read is the baked reflection probe
  cubemap (1 tap per surviving water pixel, 2 with probe
  blending). Normals are procedural from the streak noise.
- **Passes:** one UniversalForward pass per water shader;
  demo rock adds ShadowCaster + DepthOnly (preview scenery
  only). No particles anywhere. Geometry is small: sheet
  140×28 ≈ 7.8k tris (×3 with shells), cliff 96×64 ≈ 12.3k,
  foam cone 48 tris, pool disc 56, mist 72 tris/shell,
  ground disc 48, 10 boulders — tens of k total.
- **Audio/package size is not GPU cost:** 3 ogg clips =
  181,519 bytes (decode/memory, separate from rendering);
  the 8 download files are kilobytes + audio. Audio
  licence/provenance is not re-verified.
- **Count correction:** the sheet was previously stated as
  6 fbm + 2 noise = 80 hash; recounting the code gives
  5 fbm + 3 noise = **72 max**. Page/README/headers fixed.
- **Applied this pass (output-identical only):** fall pixels
  below the lip band skip both river fbm (river exactly 0,
  lerp identity; 72 → 48 hash there); zero-alpha pixels
  (sheet breakup holes/edge fade, foam edge, pool disc
  corners, mist edges) return before colour/probe/glint
  work (alpha 0 blend is a no-op; plain return, no discard);
  pool interior skips the shore-foam fbm (shallow exactly 0;
  84 → 72 there); exact-zero gates skip the probe sample at
  Reflection Strength 0, glint noise at Sun Glint 0, and
  everything at Opacity 0; neutral vertex shaping defaults
  (0,0,0,1) skip the shaping maths; small reuse of repeated
  terms. Defaults, ranges, presets and look unchanged.
- **Deliberately not done:** no half precision added and no
  blanket precision conversion (existing float maths and
  half4 output kept); no new keywords (no variant growth, no
  saved-material breakage) and no new properties, so the
  Properties blocks stay line-identical and existing
  materials keep working; Cull Off kept (double-sided is
  the documented behaviour). Cheaper quality-changing
  options already exist scene-side and stay opt-in: sheet
  shells off (default), fewer mist shells, smaller pool
  disc (Route G).
- **Gated options (uniform gates, not keywords):** ordinary
  material values saved per material; setting one creates no
  shader variant. Inspector preview reflects the value, not
  scene-probe blending, overdraw or Quest cost. Apart from
  neutral vertex shaping (ships at identity values), none
  ship at the saving value — each is an opt-in trade: Reflection
  Strength 0 (ships 1) skips the probe sample, look goes flat
  with no scene reflection; Sun Glint 0 (ships 1.6, sheet
  only — foam/pool has no Sun Glint/Sun Colour) skips glint
  noise, no sparkle; Opacity 0 (ships 1) returns early, object
  invisible; Mist Amount 0 (ships 0.5) returns early, no mist;
  demo-rock Brightness 0 (ships 1) skips detail noise, black
  rock; neutral vertex shaping (0,0,0,1, as shipped) skips
  identity shaping maths, look unchanged. Automatic
  exact-zero skips (river fbm below the lip band 72 → 48,
  pool shore-foam fbm 84 → 72, zero-alpha early return) need
  no setting and change nothing visually. Opt-in default-off:
  the two extra sheet shells ship off; enabling one adds a
  transparent draw and up to 72 hash/covered pixel/eye for a
  thicker fall. Keywords are instancing, fog and
  reflection-probe only.
- **Bake-down:** the builder is a scene builder — its menus
  are Tools > Waterfall Altspace > Build Preview Scene and
  Bake Reflection Probe (hides water), the latter baking only
  the probe cubemap. No texture/mesh bake function, menu or
  button is supplied; capture is with your own tools. Baking
  sheet/mist/foam/pool to still textures or static meshes
  loses their animation; the usual route keeps sheet and
  mist live and bakes static scenery (cliff/ground/boulders)
  and, only if frame rate demands, still foam/pool textures.
  Route: 1) decide what stays live; 2) duplicate scene/root
  and materials for comparison (re-running Build resets
  generated materials/meshes); 3) capture at on-screen-matched
  resolution (start 1024 pool/foam; Android >2048 warns),
  keep pool UV 0-1 and impact centre, import sRGB + mipmaps
  + normal compression, check the Android override; 4)
  post-bake materials URP Lit (cliff/ground) or URP
  Unlit/transparent (still foam/pool) with deliberate queues
  (live order pool 2990, foam 3000, sheet 3010, mist 3020),
  disable rather than delete replaced live objects until
  compared; 5) bake world lighting first, then the probe;
  compare in both eyes from visitor positions. Audio is
  separate and unchanged.
- **Earlier/baseline versions:** if a falls built from an
  earlier version looks different from what is documented
  here, re-check it against the current downloads first.
  **No frame-time gain is claimed** — counts are invocation
  counts, not measurements. Unity compile, package import,
  Altspace upload, Quest frame time, both-eyes stereo and
  audio licence remain unverified.

## Cost / limits (transparent overdraw — stated plainly)
Per covered pixel per eye, hash evaluations (fbm = 3 noise
= 12 hash; noise = 4 hash), before blending:
- Sheet: 5 fbm + 3 noise = **72 max** (48 on fall pixels
  below the lip band). Foam cone: 3 fbm = **36**.
  Pool: 7 fbm = **84 max** (72 interior, 0 in disc corners).
  Mist: 2 fbm = **24** per shell layer.
  Demo rock: 2 fbm = **24** opaque.
- At the impact point a pixel can pay pool+foam+sheet+mist
  stack ≈ 84+36+72+ up to 6×24 = **up to ~336 hash/eye**
  before the early-outs above, less where alpha is exactly
  0. Shells add up to 2×72 where they cover. Invocation
  counts, not frame times; no benchmark claimed, not
  claimed "as optimised as possible" — the noise buys
  strand breakup, churn and seam-free mist.
- First knobs: shells off → fewer mist shells → smaller
  pool → barrier/distance → one falls per view.
Limits: behind/through sheet reads as curtain; very wide
falls stretch UV streaks (split ribbons); very tall falls
fake acceleration (ledge); queue order pool 2990 foam 3000
sheet 3010 mist 3020 — keep other transparents out; probe
box covers falls+pool or reflection snaps; colours do not
respond to lamps/lightmaps (match by eye + probe bake).

## Separate pieces (not in these shaders)
- **Cliff/rock:** your Altspace Rock & Moss port or URP Lit;
  demo rock is preview only, unlit, no lightmaps.
- **Lake/river body:** Altspace Water port (shared property
  names/values); this pool disc can overlay it.
- **Ground fog / spray volume:** Ground Fog / Smoke-Steam
  ports; mist shells here are impact spray only.
- **Splash particles, physics, swimming, currents pushing
  players:** particles / Visual Scripting / SDK components;
  C# does not run in published worlds.
- **Bakery:** VRChat-route only; Altspace = Unity/URP baked
  lighting, then baked probe (Route B order).

## Deviations from VRChat version (stated plainly)
- **No drastic change.** No feature removed: no Light
  Volumes, GrabPass, Scene Color/Depth or screen texture
  existed. Same 19+20+3 properties line-identical, modes,
  queues, builder geometry/materials/audio placement, maths
  and constants (hash/noise/fbm and fragment bodies verbatim
  in substance; tangent-space normal/view converted to world
  space equivalently, mist silhouette via dot(view, normal)).
- Pipeline: Built-in surface shaders → URP HLSL single
  UniversalForward pass each (demo rock + ShadowCaster/
  DepthOnly replacing the generated caster), explicit Blend
  SrcAlpha OneMinusSrcAlpha / ZWrite / Cull, FallBack Off,
  target 3.5, fog via MixFog.
- Reflection: manual unity_SpecCube0 + WFBoxProject +
  DecodeHDR → URP GlossyEnvironmentReflection with probe
  blending/box-projection/atlas keywords; _Roughness keeps
  its meaning (perceptual roughness). One probe + Anchor
  Override behaviour preserved in setup; exact URP probe
  selection/blending in Altspace is **unverified**.
- Audio: VRC Spatial Audio Source (Gain/Near/Far/volumetric)
  removed — plain AudioSource, Spatial Blend 1, Logarithmic,
  Min/Max Distance. Volumetric radius has no equivalent here.
- Builder: menu/root/prefab renamed Waterfall Altspace /
  Assets/WaterfallAltspace (avoids clashing with a VRChat
  import in the same project); shader names Altspace/...;
  geometry, counts, queues, probe and audio values unchanged.
- Unity 6 / URP performance kept in + documented (SRP
  Batcher CBUFFERs, half4, instancing, coherent Mode branch,
  wrapped time/lattice as original).

## Symptom → fix
Dyed teal: bake probe with water hidden, Blend Probes +
Anchor, raise Reflection, pale base. Seam at lip: separate
river strip or Lip Position wrong. River self-widened:
shaping sliders on pre-shaped mesh — reset 0,0,0,1. Grey
ramp river: dish it, tuck edges into banks. Hard foam ring:
lower Foam, widen Edge Fade. Hard pool rim: disc fills UV
0–1. Pool current into cliff: +V downstream. Solid shadow
under falls: Cast Shadows Off on water. Brighter per light:
wrong/old file (one unlit pass now). Invisible from behind
/ mist half missing: wrong file (double-sided now). Mist
seam: wrong file or flat planes. Reflection parallax wrong:
Probe Blending/Box Projection on (incl. Android), re-bake.
Jelly after ~14 s: wrong file (time wrapped now). Hole/
slabs at base: contour skirt, delete interior geometry.
Half foam/half pool: Mode exactly 0/1/2. Sound everywhere
same volume: Spatial Blend 1, Logarithmic, Min/Max set —
no VRC component exists to fix it in Altspace. Frame drop:
shells off, then one mist shell, then smaller pool.

## Verification status
**NOT verified:** Unity 6000.3.21f1 compile of the three
shaders or builder, Altspace Builder upload validation,
Quest frame time, in-headset stereo/audio/probe behaviour,
and audio licence/provenance beyond byte-identity with the
VRChat package/page files (no licence doc in source).
Verified locally only: Properties blocks line-identical to
the extracted VRChat originals, CBUFFER order, stereo macros
present in every pass, no GrabPass/Scene Color/Scene Depth/
opaque-texture/stencil code, ogg hashes byte-identical,
builder diff limited to names/paths/audio-component removal.
Test in Unity/Altspace/Quest and note the exact Console /
checklist lines on failure. Optimisation pass 17 Dec 2026:
output-identical exact-zero/early-out/reuse only (see
Performance section); Unity compile, package import,
Altspace upload, Quest frame time and both-eyes stereo
remain unverified; if an earlier/baseline build looks
different, re-check against the current downloads first,
and no frame-time gain is claimed.

## First test checklist
- [ ] 1. Import in Unity 6000.3.21f1 URP project; Console
  clean, no pink on any of the three shaders.
- [ ] 2. Builder menu appears; Build Preview Scene completes,
  prefab saved, probe bake reported ok.
- [ ] 3. Scene view: river→lip→fall unbroken, foam core at
  impact, mist rising, pool current downstream.
- [ ] 4. Materials: queues 2990/3000/3010/3020, Modes 1/0/2,
  shells inactive, Anchor Override set on water.
- [ ] 5. Move root, re-bake probe (water hidden); reflection
  follows new position, no dyed-teal water.
- [ ] 6. Play mode: flow/foam/mist/pool animate, clean
  after 30 s, no jelly, no seam at lip or mist wrap.
- [ ] 7. Audio import settings + Android override applied;
  three sources loop, spatial blend 1.
- [ ] 8. Builder checklist: Materials / VR shaders / Shader
  stripping / Reflection probes / Scene size / Audio clear.
- [ ] 9. Upload; enter on standalone Quest, both eyes
  identical, no one-eye-only layer.
- [ ] 10. Walk front/side/behind barrier; curtain behaviour
  behind sheet as documented, no shell edge lines.
- [ ] 11. Sound walk-away: roar stays at falls, fades with
  distance; hiss/lap placed correctly.
- [ ] 12. Frame time at falls filling view with avatars;
  try shells on only if headroom, else leave off.
- [ ] 13. Mirror check if world has one (transparency cost).
- [ ] 14. Passthrough window open near falls: no stencil
  holes created/closed by water (no stencil writes).
- [ ] 15. Report exact Console/checklist lines + Quest
  frame behaviour back before calling it done.

## References
Official docs checked 16 Dec 2026: SideQuestVR/CreatorSDK
GitHub Docs (installation, builder, publishing, rendering,
performance) and altvr.app Creator docs; SDK 4.0.46 registry
(13 Dec 2026), Unity 6000.3.21f1, URP 17.4.0. VRChat
original: WaterfallPreview.unitypackage in
~/workspace/ts-spaces/waterfall-shader/ (extracted, unedited).
