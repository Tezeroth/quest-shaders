# Smoke / Steam / Dry-Ice Volume — AltspaceVR (URP port)

Unity **6000.3.21f1** · **URP 17.4.0** · Creator SDK **4.0.46**
(13 Dec 2026) · standalone Quest assumed, Forward rendering.
Port of the VRChat Quest shader (#24 in the Quest Shaders series:
Unity 2022.3.22f1 / Built-in RP / VRChat Worlds SDK 3.10.6). The
VRChat file will not work here — this is the URP version. Same
**20 properties** (Properties block line-identical), same three
modes, same raymarch maths and constants, same presets. No
textures, no scripts, no GrabPass, no Scene Color, no Scene
Depth / depth texture, no opaque texture.

One shader, three modes: **Chimney Plume**, **Steam Vent Jet**,
**Dry Ice Spill**. The cube you put the material on *is* the
volume — the effect is raymarched inside it in object space, so
scaling/rotating the cube scales/rotates the effect. The
**emitter position is adjustable** for every mode: bottom, side,
top or centre. Direction yaw/pitch applies to the plume/jet stream
modes; Dry Ice ignores yaw/pitch, Wind bend and Softness. One
emitter per cube, so the same material does chimney smoke,
wall vents, ceiling leaks, diagonal exhausts and vapour
waterfalls. A side emitter starts on the cube's side face and
buoyancy bends the stream upward as it travels.

## Read this first

1. **Drag-and-drop.** Make a material, drag it onto a **Cube**,
   pick a mode. No other setup and no package to install; no bake
   is required for the live volume. An optional manual bake-down
   replacement route is documented below, but no bake script/tool
   is included. Use a Cube always: the volume maths is a box and the
   plume inside is already cone-shaped (narrow at the emitter,
   widening as it travels — Spread controls that). Sphere /
   Capsule / Cylinder / Plane / Quad / custom meshes do not
   shape this volume; the maths still assumes a box, so the mesh
   only clips the silhouette with hard edges (Plane/Quad are
   flat and cannot hold a volume). Tall narrow cube =
   cone/plume; long thin cube = jet; wide flat cube = dry-ice
   pool / foam sheet.
2. **No drastic Altspace change.** Nothing was removed or
   replaced in this port: the VRChat original had no Light
   Volumes, no GrabPass / Scene Color / Scene Depth dependence
   and no screen textures, so there is no VRChat-only feature to
   lose. The change is the URP pipeline underneath (see
   Deviations). The intended modes and controls carry over; visual
   equivalence in Unity/Altspace/Quest remains unverified.
3. **Lighting, honestly.** Colours are the fixed Base/Tip
   colours × Brightness × a self-shadow shade sampled from the
   noise field toward the main directional light's *direction*
   only. No light colour or intensity, no shadows received or
   cast, no point/spot lamp response, no ambient / probe /
   lightmap sampling — exactly as the VRChat original. A dark
   room does not darken the smoke and a lamp beside it does not
   light it; match Base/Tip/Brightness to your baked world by
   eye. Scene fog: none, as the original — this volume *is*
   smoke/fog; tint it with Base/Tip colour instead of
   double-fogging it. Gated opt-in Performance mode (default off)
   drops the self-shadow sample (flat 0.82 shade), as the original.
4. **Transparent overdraw is the cost — stated plainly.** One
   transparent object per volume, back faces only (Cull Front),
   so **one layer** of fragments over the screen area the cube
   covers, each raymarching in **both eyes**. Worst case per
   covered pixel per eye at defaults (Raymarch steps 12,
   performance off): 12 steps × up to 9 noise evaluations
   (3 domain-warp + 3 fbm octaves + 3 self-shadow octaves) =
   **864 hash evaluations** before early-outs (empty samples
   and saturated transmittance exit sooner; much of a plume
   cube is empty). Gated Performance mode caps steps at 8 with
   2-octave noise and no self-shadow: up to **320 hashes**.
   Steps 24 is up to 1728 — hero volumes only, small on screen.
   Invocation counts, not measured frame times. Small/distant
   is cheap; screen-filling up close in a busy world is the
   worst case and may dip frame rate. One or two hero volumes
   at 12 steps is the intended budget; background chimneys at
   8 steps or Performance mode. Keep volumes as small on
   screen as the effect allows — never a map-sized smoke cube.
5. **No depth fade.** Opaque/depth textures are OFF on Quest
   in AltspaceVR and this shader reads neither, so there is no
   soft-particle fade where solid geometry pokes through the
   volume: sorting is by cube centre and the clip at solid
   surfaces is the hard depth test on the back faces. Keep
   solid geometry out of the cube interior where you can, and
   overlap volumes as little as possible (overlapping volumes
   can pop draw order as you move).

## Target workflow (checked 16 Dec 2026)
- Relaunched AltspaceVR Creator SDK **4.0.46** (SideQuest
  package registry, published 13 Dec 2026; checked 16 Dec 2026
  against official altvr.app docs + SideQuestVR/CreatorSDK docs).
  GitHub main/docs may lag
  (4.0.44/4.0.45 wording) — installer/registry is
  authoritative for latest.
- Unity **6000.3.21f1** exactly, URP **17.4.0**, Universal 3D
  template.
- **Standalone Quest assumed.** The Android/Quest build is
  the limiting build; optimise and judge performance there,
  not on desktop/Steam. Desktop performance is not proof of
  Quest performance. Forward rendering on Quest (Forward
  suggested or Forward+ on Windows).
- Android Build Support (SDK/NDK/OpenJDK) + Windows Build
  Support (IL2CPP) modules — Builder builds both platforms.
- Upload with Creator SDK > Builder (Altspace Builder).
- NOT the VRChat workflow (Unity 2022.3 Built-in RP) — that
  file will not work here, and the Builder checklist flags
  Built-in pipeline shaders as pink.
- SDK version: latest installable **4.0.46** (13 Dec 2026).
  Verify in Window > Package Manager > SideQuest Creator SDK;
  use Update if older. If Package Manager stalls at 4.0.17,
  your Unity patch version is wrong.

## Custom shaders in AltspaceVR (documented)
Custom shaders in VR are explicitly documented for this SDK:
single-pass instanced / multiview rendering. A hand-written
.shader must carry UNITY_VERTEX_INPUT_INSTANCE_ID,
UNITY_VERTEX_OUTPUT_STEREO, UNITY_SETUP_INSTANCE_ID,
UNITY_INITIALIZE_VERTEX_OUTPUT_STEREO and
UNITY_SETUP_STEREO_EYE_INDEX_POST_VERTEX — this shader has all
of them, in the .shader file itself, in its single
UniversalForward pass (the Builder VR-shaders check reads that
file, and vertex output in an include file is not checked).
Quest opaque/depth textures are OFF and Scene Color / Scene
Depth are Windows-only; this shader reads neither (no
GrabPass, no screen textures), so that restriction does not
bite — the price is no depth fade where objects poke through
the volume (Read this first, point 5). It has **no Stencil
block and does not write passthrough stencil bit 128**. The
Safe-level 15-shader `BS/Mobile/...` restriction applies to
other players' copies of custom avatars and inventory
objects, **not to world scene materials** — no BS/Mobile
replacement is needed for this world volume. (If you later
put it on an inventory object or avatar, Safe copies would
need a BS/Mobile replacement and the volume maths would be
left behind.) Documented support is not the same as this
file having passed upload validation — that is still untested
(below). No C# is included or needed: the cube, material and
scene objects are what the Builder builds in.

## Files
- `SmokeSteamVolumeAltspaceURP.shader` — Shader
  `Altspace/Smoke Steam Volume`, Queue Transparent, Blend One
  OneMinusSrcAlpha (premultiplied), ZWrite Off, ZTest LEqual,
  Cull Front, single UniversalForward pass, no
  ShadowCaster/DepthOnly (see Deviations).
- This README. No textures, mesh, generator, Editor script,
  bake script/tool or zip are supplied. The live volume is
  procedural (3D value noise in shader) and untextured, so the
  live material uses zero texture memory. A manual bake-down
  replacement would add its own texture/material (see below).

## Properties (20, identical to the VRChat version)

| Property | Range / type | Default | What it does |
|---|---|---|---|
| Mode `_Mode` | Chimney Plume 0 / Steam Vent Jet 1 / Dry Ice Spill 2 | 0 | Which effect |
| Base colour `_BaseColor` | Color | (0.23, 0.24, 0.26) ≈ #3B3D42 | Colour at the source |
| Tip colour `_TipColor` | Color | (0.60, 0.63, 0.66) ≈ #99A1A8 | Colour as it dissipates |
| Colour shift `_ColourShift` | 0–1 | 0 | Hue sweep through all colours (0 = Base/Tip colours) |
| Density `_Density` | 0–3 | 1.15 | Overall thickness (0 = invisible) |
| Rise / flow speed `_RiseSpeed` | 0–3 | 0.7 | How fast billows rise (plume), jet (vent) or ooze outward (dry ice) |
| Billow scale `_BillowScale` | 0.5–6 | 2.6 | Noise frequency — higher = smaller, busier billows |
| Turbulence `_Turbulence` | 0–2 | 0.7 | Domain warp — how much billows twist and tear |
| Wind bend `_WindBend` | −1–1 | 0.35 | Stream modes only; no effect in Dry Ice. Positive shifts the centre toward local +X for an upright plume, but downward for a +X horizontal jet (negative lifts that jet) |
| Spread `_Spread` | 0.3–2 | 1 | Plume/jet width; dry-ice pool reach |
| Softness `_Softness` | 0.05–1 | 0.55 | Stream edge fade width — higher = softer edges; no effect in Dry Ice |
| Brightness `_Brightness` | 0–2 | 1 | Overall light level of the volume |
| Max opacity `_MaxAlpha` | 0–1 | 0.92 | Caps alpha so it never goes fully solid |
| Raymarch steps `_Steps` | 6–24 | 12 | Quality vs cost (16–20 hero plumes, 8 background) |
| Emitter position X `_EmitterX` | −0.5–0.5 | 0 | Where the effect starts inside the cube, X |
| Emitter position Y `_EmitterY` | −0.5–0.5 | −0.5 | Bottom (−0.5) = chimney, side = vent, top (0.5) = pouring down, centre = burst/pool. Dry ice: pool surface height |
| Emitter position Z `_EmitterZ` | −0.5–0.5 | 0 | Emitter Z; dry ice: pool centre X/Z |
| Direction yaw `_DirYaw` | −180–180° | 0 | Stream direction yaw. 0 = +X, 90 = +Z, 180 = −X; no effect in Dry Ice |
| Direction pitch `_DirPitch` | −90–90° | 90 | 90 = straight up, 0 = horizontal, −90 = straight down; no effect in Dry Ice |
| Performance mode `_PerformanceMode` | Gated opt-in toggle | Off | Keyword `_SMOKE_PERFORMANCE`: caps steps at 8, compiles out third noise octave and self-shadow sample (flat 0.82 shade) |

Hex values are 8-bit approximations of the shader float defaults.
They are starting values for Unity, not an exact preview match:
preview colour handling and Unity colour management/tonemapping
differ.

## How it works
The fragment shader intersects the view ray with the cube
(object space, −0.5..0.5 per axis) and marches the segment
inside it in Raymarch steps, jittered per pixel to hide step
banding without a depth texture. Each sample evaluates a
density profile — a widening cone from the emitter along the
yaw/pitch direction with wind bend and buoyancy lift (plume/
jet), or a sinking pool around the emitter height (dry ice) —
eroded by domain-warped 3-octave 3D value noise, shaded by a
second noise sample toward the main light direction, and
accumulated front-to-back with exponential transmittance
(sigma = Density × 2.6, scaled by the world length of each
step, so density is scale-aware). Output is premultiplied
for Blend One OneMinusSrcAlpha, alpha capped by Max opacity.
Back faces only (Cull Front) so the raymarch still works
when the camera is inside the volume. Gated uniform early-outs (not keyword variants) skip work only
when their condition is met: Turbulence = 0 skips the domain warp,
Brightness = 0 skips the self-shadow sample, Density or Max
opacity ≤ 0 returns transparent before raymarching, Colour shift
< 0.001 skips hue rotation in setup, empty profile/density samples
exit before later noise, and the loop exits once transmittance
drops below 0.01. Material-only setup is computed once per
fragment. The live shader has no UV/triplanar choice: the effect is
a volume in object space, the cube's UVs are never read, and
nothing is textured. Baking is therefore not a setting in this
shader; it is an optional manual replacement with a sprite,
flipbook or static volume texture (see Bake-down below). The live
quality trade-off is steps × screen coverage (Cost / limits).

## Setup — common prerequisites (once)
- [ ] 1. Download `SmokeSteamVolumeAltspaceURP.shader` and
  this README. No textures, no generator, no package to
  install.
- [ ] 2. Unity Hub: install/open exactly Unity 6000.3.21f1
  with Android Build Support (SDK/NDK/OpenJDK) and Windows
  Build Support (IL2CPP).
- [ ] 3. Create/open a Universal 3D (URP) project. Do not use
  a Built-in RP project.
- [ ] 4. Install the Creator SDK: download
  `Install-com.sidequest.creator-sdk-latest.unitypackage`,
  then double-click it with the project open, or use Assets >
  Import Package > Custom Package... and import everything.
  Updates: Window > Package Manager > SideQuest Creator SDK >
  Update.
- [ ] 5. Run Setup: the Setup panel opens itself; if not,
  Creator SDK > Setup. Press Fix All. Checklist includes
  Universal Render Pipeline (Forward on Quest; Forward
  suggested or Forward+ on Windows), Graphics APIs and Linear
  color space — leave every item green/ticked before
  continuing. Keep **Strip Unused Variants** ticked (Project
  Settings > Graphics > URP > Additional Shader Stripping
  Settings) and keep **Probe Blending** and **Box Projection**
  enabled in the URP assets including the Android asset
  (other materials may need them; this volume reads no
  probes). On the Android renderer, Soft Shadows / Screen
  Space Ambient Occlusion / Decal features should be off
  (Quest app has hard shadows only, no SSAO/decals) to cut
  variants — Setup/Builder guidance, do not hand-tune beyond
  it.
- [ ] 6. In the Project window make a folder
  `Assets/AltspaceShaders/SmokeSteamVolume/` and drag
  `SmokeSteamVolumeAltspaceURP.shader` into it. Check Console
  (Window > General > Console): no shader errors. If
  pink/errors, stop and record the exact Console line.
- [ ] 7. Make the material: right-click in
  `Assets/AltspaceShaders/SmokeSteamVolume/` > Create >
  Material, name it e.g. `SmokeVolume`. Select it, set Shader
  (top of Inspector) to **Altspace/Smoke Steam Volume**.
  Leave properties at defaults for now, or type in a preset
  from the preset list. Duplicate the material whenever
  routes/volumes need different settings; never modify a
  shared material at runtime to animate one volume —
  duplicate first.
- [ ] 8. Pick the route: **Route A** chimney plume, **Route
  B** steam vent jet, **Route C** dry ice spill, **Route D**
  emitter/direction placements + waterfall foam, **Route E**
  performance/Quest tuning, or the optional manual **Bake-down**
  replacement. Remember: live material on a scaled
  **Cube** — never on a Plane, sphere or custom mesh.
- [ ] 9. Renderer settings on every volume cube: delete its
  Box Collider (players must not collide with smoke), **Cast
  Shadows Off** (no ShadowCaster pass — the volume casts
  nothing and must never cast a cube shadow), **Receive
  Shadows Off**, motion vectors Off, **never Batching
  Static, never Occluder** (Occludee Static only if you
  must). **Light Probes Off**, **Reflection Probes Off** —
  neither is read. Keep on the Default layer (layers 25+
  belong to the app).
- [ ] 10. Scene prerequisites: Linear colour space (Setup
  step 5) and real metre scale (route cube scales assume
  metres). Self-shadow shading follows the main directional
  light's direction when one is present; behaviour with no main
  directional light is unverified. Lamps do not light it either
  way.

## Route A — Chimney plume (numbering restarts)
- [ ] 1. **GameObject → 3D Object → Cube.** Drag the material
  onto the cube. (Drag-and-drop — no other setup.)
- [ ] 2. Scale the cube to the plume: e.g. Scale **(2.6, 3.4,
  2.6)**. Position it so the cube's **bottom face sits just
  above the chimney pot** — the plume starts narrow at the
  bottom and widens as it rises.
- [ ] 3. Mesh Renderer → **Cast Shadows: Off**, untick
  **Receive Shadows**; delete the Box Collider.
- [ ] 4. Material → Mode **Chimney Plume**, Emitter **(0,
  −0.5, 0)** (bottom centre), Direction pitch **90**
  (straight up). Tune: Density, Rise speed, Wind bend and Spread.
  For this upright plume, positive Wind bend shifts the centre
  toward local +X; negative shifts it toward local −X. The scale
  above is a route example, not the Chimney Smoke preset cube
  scale in the preset table.
- [ ] 5. Press Play. You should see smoke billowing up,
  widening and bending, fading out before the top face. Hard
  edge at a side face? Reduce Spread or raise Softness.
- [ ] 6. Walk/orbit around and through it: no hard clip line
  where the chimney pot pokes into the cube bottom (keep the
  pot below the bottom face), no draw-order pop against
  other transparents. Then Route E before uploading.

## Route B — Steam vent jet (numbering restarts)
- [ ] 1. **GameObject → 3D Object → Cube.** Drag the material
  onto the cube.
- [ ] 2. Scale e.g. **(3.2, 1.9, 1.9)**. Put the cube's **−X
  face at the pipe mouth**; the emitter sits on that face and
  the jet shoots along local **+X** (red axis). Rotate the
  cube, or change yaw/pitch, to aim it.
- [ ] 3. Mesh Renderer → **Cast Shadows: Off**, untick
  **Receive Shadows**; delete the Box Collider.
- [ ] 4. Material → Mode **Steam Vent Jet**, Emitter **(−0.5,
  0, 0)** (side centre), Direction yaw **0**, pitch **0–10**
  — it starts at the pipe mouth on the side face and buoyancy
  lifts it as it travels. Base colour near-white, Rise/flow
  speed higher (1.2–2) for a fast jet. For a +X horizontal jet,
  positive Wind bend shifts the centre downward; use a small
  negative value if extra lift is wanted. The scale above is a
  route example, not the Steam Vent preset cube scale.
- [ ] 5. Press Play. You should see a fast white jet
  expanding and lifting as it travels. Jet pointing the wrong
  way? Rotate the cube 180° around Y.
- [ ] 6. Check the pipe itself stays outside the cube (no
  depth fade — a pipe poking into the volume clips hard) and
  the jet fades before the far face; widen the cube or raise
  Softness if it hits a face.

## Route C — Dry ice spill (numbering restarts)
- [ ] 1. **GameObject → 3D Object → Cube.** Drag the material
  onto the cube.
- [ ] 2. Scale e.g. **(3, 1.5, 3)** and centre it on the
  bowl/cauldron so the cube **straddles the rim**: pool
  surface sits just above the cube's mid-height, spill
  tendrils sink toward the bottom face. Bottom face below the
  table edge lets the spill fall past it.
- [ ] 3. Mesh Renderer → **Cast Shadows: Off**, untick
  **Receive Shadows**; delete the Box Collider.
- [ ] 4. Material → Mode **Dry Ice Spill**, Emitter **(0,
  0.16, 0)** — emitter Y is the pool surface height (just
  above the rim so the spill shows), X/Z the pool centre.
  Pale blue-white colours, Density **1.3–1.6**, Rise/flow
  speed **0.4–0.8** — it should visibly churn, spill and sink,
  not sit frozen. Softness, Wind bend and Direction yaw/pitch
  have no effect in Dry Ice mode. The scale above is a route
  example, not the Dry Ice preset cube scale.
- [ ] 5. Press Play. You should see vapour continuously
  moving: pooling, rolling over the rim and sinking in soft
  tendrils — one continuous fog, no cards or ring. Pool too
  high/low? Move the cube down/up — the surface is fixed
  relative to the cube.
- [ ] 6. Check from table height and above: pool surface
  reads at the rim, tendrils fade before the bottom face,
  bowl interior does not clip through the vapour with a hard
  line (lower the bowl or raise the cube if it does).

## Route D — Emitter/direction placements + waterfall foam (numbering restarts)
Emitter position applies in every mode. Direction, Wind bend and
Softness apply to plume/jet stream modes and have no effect in
Dry Ice. One emitter per cube; duplicate cube + material for more.
- [ ] 1. **Ceiling leak / vapour waterfall:** Mode Chimney
  Plume or Steam Vent Jet, Emitter **(0, 0.5, 0)** (top
  centre), pitch **−90** — vapour pours down from the top
  face. Buoyancy still lifts sideways drift, so keep Wind
  bend near 0 for a straight fall.
- [ ] 2. **Diagonal exhaust:** side emitter **(−0.5, 0, 0)**,
  yaw **45**, pitch **30** — stream leaves the side face at
  an angle and bends up. Any yaw/pitch between works; aim
  with the numbers or rotate the cube, not both at once or
  you will lose track of the direction.
- [ ] 3. **Ground burst:** Emitter **(0, −0.5, 0)**, pitch
  **90**, Turbulence high (1.2–2), Rise speed 1.5–2.5, wide
  Spread — a churning column from the floor. **Angled steam
  lance:** side emitter, pitch **−20**, tight Spread
  (0.5–0.7), fast Rise speed.
- [ ] 4. **Wall-hugging / tight local effect:** move the
  emitter off-centre (e.g. X 0.3) to hug one wall of the
  cube, or shrink the cube around a small emitter for a
  tight local effect. Remember density is scale-aware:
  shrinking the cube thins the same Density setting, so
  raise Density on small volumes.
- [ ] 5. **Waterfall foam / splashback:** reuse **Dry Ice
  Spill** as a foam sheet — shallow wide cube at the falls'
  base, near-white colours, emitter Y at water level,
  Rise/flow **0.8–1.4**, Billow **3.5–5**, Turbulence
  **0.8–1.2**, Density **0.7–1.0**. It churns outward and
  sinks like spreading foam.
- [ ] 6. For the upward splash crown add a separate short
  wide cube in **Chimney Plume** mode, bottom emitter, pitch
  **90**, white, fast rise. Shape to aim for: a **curved
  horn of segmented cone sections** — narrow at the impact
  point, each billow segment wider as it climbs, curving
  over with buoyancy and wind. The shader draws exactly that
  (widening cone profile + turbulence segmentation + buoyancy
  curve); raise Turbulence for more obvious segments, lower
  it for a smooth horn. No horn-shaped mesh needed.
- [ ] 7. Press Play and check each placement from player eye
  height: stream starts at the emitter face, bends the way
  you aimed, fades before hitting a cube face. Hard straight
  edge = plume/jet hitting a face: widen the cube, reduce
  Spread, or raise Softness (stream modes only).

## Performance — gated options and cost audit (findings first)
Target: SideQuest Creator SDK **4.0.46**, Unity **6000.3.21f1**,
URP **17.4.0**, **standalone Quest assumed explicitly**.
AltspaceVR only — not interchangeable with the VRChat Built-in
version.

No measured earlier/baseline frame time is supplied with this
shader, and no Unity compile, Altspace upload, Quest frame-time,
both-eyes stereo or visual comparison is verified here. Therefore
**no frame-time gain is claimed**. The notes below identify work
the code skips or reuses; they are not a benchmark.

### Gated opt-in: Performance mode
- **Default:** Off in the Inspector (`_PerformanceMode = 0`).
- **Mechanism:** the Inspector toggle sets the local keyword
  `_SMOKE_PERFORMANCE` (`shader_feature_local`). This is a keyword
  variant, not a per-fragment uniform branch for the noise/shadow
  work. Saved materials retain the toggle/keyword state; with
  Strip Unused Variants, only material-used combinations should be
  kept, subject to the project's stripping settings.
- **Work skipped when On:** raymarch steps are capped at
  `min(_Steps, 8)`; the third fbm octave is compiled out
  (2-octave noise); the self-shadow fbm sample is compiled out.
- **Look change:** flatter shading at a fixed 0.82 shade, simpler
  billow detail and potentially more step banding. It is a quality
  trade-off, not an identical-look switch.
- **Preview difference:** the web preview toggle is a uniform
  branch, not an Inspector keyword. It drops the third octave and
  self-shadow but keeps its fixed 20 steps, so it does not show
  Unity Performance mode's step cap or full banding/cost change.

### Existing gated uniform / early-out options
These are already in the shader; they do not create keyword
variants or change saved keyword state:
- **Turbulence exactly 0:** skips the 3 domain-warp `noise3`
  evaluations because their contribution is ×0. Any non-zero value
  pays for the warp.
- **Brightness exactly 0:** skips the self-shadow fbm because the
  colour contribution is ×0; density/alpha are unchanged and the
  volume renders black where opaque. Performance mode also removes
  that sample, with the flatter 0.82 look above.
- **Density ≤ 0 or Max opacity ≤ 0:** fragment returns transparent
  before raymarching. The transparent draw and covered fragments
  still exist; this is not the same as disabling/removing the
  renderer.
- **Colour shift < 0.001:** hue rotation returns the input colour
  in material setup.
- **Profile < 0.003:** sample exits before noise. **Density <
  0.003:** sample exits before self-shadow. **Transmittance <
  0.01:** raymarch loop exits. **Mode** is a uniform branch that
  selects stream vs dry-ice profile maths.
- Preview note: the WebGL preview does not implement the exact-zero
  Turbulence/Brightness work skips; at those exact values the look
  is the same in principle, but preview cost is not Unity cost.

### Findings — actual cost drivers, from the code
1. **Transparent volume overdraw × stereo coverage is the cost.**
   One `UniversalForward` pass, Queue Transparent, Cull Front
   (back faces only = one fragment layer over the cube's screen
   area for that volume), ZWrite Off, premultiplied blend. Every
   covered pixel raymarches in **both eyes**; screen coverage
   (cube size × proximity × overlap with other transparents)
   multiplies everything below. No other pass is declared in this
   shader: no ShadowCaster, DepthOnly or extra light pass.
2. **Raymarch steps:** `_Steps` 6–24, default **12**, `[loop]`
   capped at 24 iterations, early exit at transmittance < 0.01.
   Steps multiply the per-sample noise cost directly.
3. **Per-sample noise (the inner cost):** a sample passing the
   profile early-out evaluates 3 domain-warp `noise3` + 3 fbm
   octaves + (Performance off) 3 self-shadow fbm octaves =
   9 `noise3` = 72 hash evaluations. Defaults worst case:
   12 × 72 = **864 hashes / covered pixel / eye** before
   early-outs. Profile < 0.003 exits before any noise; density
   < 0.003 exits before the self-shadow sample. Much of a plume
   cube is empty, so typical cost is well under worst case; a
   dense dry-ice pool or screen-filling plume approaches it.
4. **Lighting / self-shadow actually present:** only the
   self-shadow fbm sample toward the main directional light's
   *direction* (hoisted to the vertex shader). No light
   colour/intensity, shadows, lamps, ambient, probes or
   lightmaps — nothing else to gate.
5. **Modes/presets:** Mode 0/1/2 is a uniform branch per sample
   (plume/jet cone profile vs dry-ice pool profile); presets are
   material values only, with no extra passes or variants.
   Side-emitter-then-rises buoyancy is a few arithmetic ops in the
   profile.
6. **No Scene Color / Scene Depth dependence:** no GrabPass,
   opaque texture or depth texture read; intersections are the
   hard back-face depth test. No soft fade is added.
7. **Reuse:** material-only setup (direction basis, buoyancy/mode
   constants, stream flow, hue-rotated Base/Tip × Brightness,
   self-shadow offset and coefficients) is computed once per
   fragment instead of once per step, and shared sub-expressions
   are reused. Empty samples skip `exp()`. This is
   output-preserving by construction, not a measured frame-time
   result and not a bitwise-output guarantee.
8. **Precision scope:** existing `half4` output only; the raymarch
   and noise calculations remain `float`. No blanket half-precision
   conversion is present.
9. **URP features present:** SRP Batcher CBUFFER, instancing,
   `shader_feature_local` Performance toggle, vertex-hoisted light
   direction, SV_POSITION jitter and stereo macros in the single
   pass.

### Unresolved
Unity 6000.3.21f1 compile, Altspace Builder upload, Quest frame
time, both-eyes stereo and visual equivalence are **unverified**.
Hash counts are invocation counts, not frame times. Judge cost in
headset at the worst viewpoint (close, volume filling the view)
per Route E, and compare against a measured baseline in the same
scene before claiming a gain.

## Route E — Performance / Quest tuning (numbering restarts)
- [ ] 1. Count your volumes and their screen coverage.
  Intended budget: **one or two hero volumes at Steps 12**;
  everything background at **Steps 8 or Performance mode**.
  Steps 16–20 only for a hero plume that stays small on
  screen; Steps 24 is not a Quest setting for anything
  screen-filling.
- [ ] 2. Shrink cubes to the smallest box that holds the
  effect with soft edges. Covered pixels × steps × both eyes
  is the cost; a tighter cube is the cheapest optimisation
  there is. Density is scale-aware, so re-tune Density after
  resizing.
- [ ] 3. Tick gated opt-in **Performance mode** on background
  volumes (default off; keyword variant: steps capped at 8,
  2-octave noise, no self-shadow — flat 0.82 shade). If billows
  then look too smooth, raise Turbulence slightly rather than
  turning it back off.
- [ ] 4. Separate volumes so they do not overlap on screen
  from normal viewpoints, and keep other transparents
  (glass, water, fog volumes) out of the same sightline
  where you can — stacked transparent layers each pay full
  fill. Sorting is by cube centre; set render queues
  deliberately only if a specific overlap must draw in a
  specific order.
- [ ] 5. Check the worst viewpoint: standing close, volume
  filling the view, looking along/through it. That is the
  frame-time case that matters on Quest, not the editor
  view from across the scene.
- [ ] 6. If frame time still suffers, in order: Performance
  mode on → Steps down to 8/6 → shrink the cube → fewer
  volumes. Do not raise Density to compensate for fewer
  steps; banding is a steps problem, thickness is Density.
- [ ] 7. Re-check the look after tuning: softer/flatter
  shading in Performance mode is expected; if a hero plume
  lost its modelling, that volume keeps Performance off and
  the background ones pay for it.

## Bake-down — optional manual replacement (numbering restarts)
Bake-down is applicable only as a replacement for the live volume,
not as a setting in this shader. **No bake script or bake tool is
included in the downloads.** Capturing/rendering frames or slices,
building an atlas/3D texture and animating flipbook UVs are manual
or external-tool work. A baked sprite/flipbook/static volume
texture loses the live raymarch, emitter/direction controls, mode
switching and in-volume parallax. A flipbook can retain only the
canned animation that was captured; a static sprite/volume texture
does not animate or respond to emitter changes. Do not assume a
frame-time or memory gain until the replacement is measured on
Quest in the same scene.

- [ ] 1. Decide the replacement form before capturing: single
  smoke sprite/card for a fixed viewpoint, flipbook atlas for
  canned motion, or static volume texture (slice atlas/3D texture)
  for a custom sampling material. Keep the live cube as the visual
  reference until the replacement is checked.
- [ ] 2. Choose resolution, frame count/grid or slice count from
  expected screen size and texture-memory budget. Use padding/
  gutters between flipbook frames or slices to reduce bleeding;
  keep colour/alpha premultiplication consistent from capture to
  material blending.
- [ ] 3. Capture/render the smoke externally with a transparent
  background and consistent camera, scale, emitter and timing.
  For a static volume texture, define the slice axis, slice count
  and resolution; this live shader cannot read that texture, so a
  separate sampling shader/material is required.
- [ ] 4. Import the texture in Unity as a colour texture with
  alpha. Check sRGB setting for colour data, mipmaps on, Wrap Mode
  Clamp for a sprite/atlas, Android/Quest compression and Max Size
  (keep within the Quest texture budget above; ≤2048 unless a
  measured scene budget says otherwise).
- [ ] 5. Set UVs for the replacement geometry: sprite/card UV0
  covers the full frame; flipbook geometry/material must select
  each atlas cell by UV scale/offset over time; static-volume
  sampling needs UVW/slice coordinates in its custom material.
  None of that UV animation/sampling is supplied by this download.
- [ ] 6. Make the post-bake transparent material separately (for
  example URP Unlit or a custom transparent shader): Surface Type
  Transparent, Queue Transparent, blending matched to the texture
  (Premultiply for premultiplied alpha, Alpha for straight alpha),
  Depth Test on, Depth Write off where the material exposes it,
  Render Face set for the card/viewing sides, Alpha Clipping off,
  Cast/Receive Shadows off and no collider on the card/volume.
- [ ] 7. Place, scale and orient the replacement and check sorting
  against glass/water/other transparents. Fixed cards do not
  billboard unless separate billboarding is added, and they will
  not match the live volume from side, top or inside viewpoints.
- [ ] 8. Compare visual result, texture memory and Quest frame
  time in both eyes at the worst viewpoint before disabling or
  removing the live volume. If the baked version is kept, the live
  emitter/mode/raymarch controls no longer apply to it.

## Preset values (type into the material)
The four web-preview presets. Colour shift 0 for all.
Cube scale is the preview scene's volume box — a starting size;
route examples may use different scales. Steps/Performance are not
part of any preset (preview hard-codes 20 steps and does not cap
them in Performance mode): use Steps 12 / Performance off for hero,
8 / on for background. Dry Ice Wind, Softness and Yaw/Pitch values
are carried in the preset table but have no effect in Mode 2.

| Preset | Mode | Base | Tip | Density | Rise | Billow | Turbulence | Wind | Spread | Softness | Brightness | Max opacity | Emitter | Yaw/Pitch | Cube scale |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| Chimney Smoke | 0 Plume | #3a3d42 | #9aa0a8 | 1.3 | 0.7 | 3.2 | 1.0 | 0.35 | 1.05 | 0.55 | 1 | 0.92 | (0, −0.5, 0) | 0 / 90 | (2.6, 3.2, 2.6) |
| Steam Vent | 1 Jet | #dfe8ee | #ffffff | 0.95 | 1.6 | 3.2 | 0.5 | 0.12 | 0.9 | 0.7 | 1.05 | 0.9 | (−0.5, 0, 0) | 0 / 6 | (3.1, 1.9, 1.9) |
| Dry Ice | 2 Spill | #8fb4cc | #dfeef8 | 1.25 | 0.65 | 1.9 | 0.5 | 0 | 1.15 | 0.85 | 0.92 | 0.94 | (0, 0.16, 0) | 0 / 90 | (3.0, 1.7, 3.0) |
| Bonfire Smoke | 0 Plume | #2e2a33 | #7d7f8c | 0.95 | 1.0 | 3.6 | 1.2 | −0.2 | 0.8 | 0.65 | 0.95 | 0.88 | (0, −0.5, 0) | 0 / 90 | (2.6, 3.2, 2.6) |

Shipped defaults (fresh material) are close to Chimney
Smoke but not identical: Density 1.15, Billow 2.6,
Turbulence 0.7, Spread 1, Base #3B3D42, Tip #99A1A8.

## Route — upload check (numbering restarts)
- [ ] 1. Play-test in editor: each volume visible, walk
  inside it (thickens, does not vanish), no hard face lines,
  no pink, no Console errors. (Flat Play cannot reveal
  one-eye stereo faults or Quest overdraw cost — headset
  check is step 6.)
- [ ] 2. Open Creator SDK > Builder (or Open Builder in
  Setup). Tabs: World / Inventory / Snippet bundles /
  Avatars — stay on World.
- [ ] 3. Sign in: Sign in opens altvr.app/link — enter the
  code shown.
- [ ] 4. Drop the .unity scene onto the drop area. Pick the
  world in the World dropdown, or Create one. Builder-created
  worlds are Private by default. Add a spawn point if the
  scene has none (GameObject > BS > Player > Spawn Point) or
  players land at origin.
- [ ] 5. Tick Upload after building if you want one press,
  then Build & upload (other buttons: Build / Upload web
  files / Upload all / Analyze bundle). Read checklist and
  Logs pane; press Re-check after fixing anything. Watch:
  Materials (empty slots, broken shaders, Built-in pipeline
  shaders pink), VR shaders (hand-written pass eye / read
  screen textures per eye), Shader stripping (Strip Unused
  Variants), Reflection probes (realtime flagged; Probe
  Blending/Box Projection), Scene size (~1M tris / 1024MB
  textures), Android textures <= 2048 compressed. First
  build is slow (platform imports + shader compilation for
  Vulkan/GLES3 and D3D11/D3D12/Vulkan); later builds use the
  shader cache. Volume cubes are 12 triangles each — scene
  size is not the volume's problem; fill rate is.
- [ ] 6. After confirmation, visit via WORLDS > MY WORLDS or
  Enter world. Check in Altspace on PC and standalone Quest,
  both eyes: each route used, inside-volume behaviour,
  emitter placement/direction, 30+ seconds, frame time with
  the volume filling the view and standing inside it. After
  a re-upload, wait/rejoin past the ~5-minute scene cache
  before judging a fix.
- [ ] 7. If upload validation rejects custom
  shaders/materials, stop and record the exact message from
  checklist/Logs — do not substitute the VRChat Built-in
  shader.

## Standalone Quest budgets (official docs, checked 16 Dec 2026)
Source: SideQuestVR/CreatorSDK Docs/reference/performance.md,
building-in-unity/builder.md, publishing.md,
getting-started/installation.md, components/rendering.md.
- Build for Quest first. Quest: Forward rendering, max 4
  extra lights per object, only the main directional light
  casts shadows (hard, 1 cascade, 1024), Vulkan with GLES3
  fallback. No SSAO/decals on Quest; hard shadows only. This
  shader reads only the main light's direction; it spends
  none of the extra-light budget and casts/receives no
  shadow.
- Realtime reflection probes do not update on Quest (probe
  Type: Baked). Keep Probe Blending + Box Projection on in
  URP assets including Android, or probes will not blend/
  box-project in the app even though the app has both on.
  This volume reads no probes at all.
- Scene size checklist warns above ~1,000,000 triangles or
  >1,024 MB textures for the whole world — Quest budget
  ceilings, not targets. Volume geometry is negligible (12
  tris per cube, no textures); its cost is fragment
  overdraw, which no checklist measures — judge in headset.
- Android textures >2048 warn; uncompressed >=1024 warn.
  Set Android Max Size <= 2048, compressed (no mandated ASTC
  block size documented; 1024×1024 is plenty for most Quest
  textures). This shader has no textures, so none of that
  budget is spent here — zero texture memory.
- Strip Unused Variants: Project Settings > Graphics > URP >
  Additional Shader Stripping Settings. This shader declares
  instancing and one local toggle variant; stripping keeps
  only combinations your materials use.
- Upload limits: docs conflict on `asset.world` — **1 GiB**
  (Publishing) vs **300 MB** (Troubleshooting). **Plan to
  300 MB** until SideQuest clarifies. index/script 10MB,
  other web files 50MB each. This shader + materials are
  kilobytes.
- Materials checklist flags empty slots, broken shaders and
  Built-in pipeline shaders (pink); VR shaders checklist
  checks the stereo macros. Opaque/depth textures are off on
  Quest — this shader reads neither.
- No official draw-call limit found in the inspected docs —
  unverifiable, not invented here. No custom-shader ban;
  custom shaders are documented. Each volume is one
  transparent draw; share one material per look, keep volume
  count and screen coverage modest, never Batching Static.

## Cost / limits (transparent overdraw — stated plainly)
Queue Transparent (3000), Blend One OneMinusSrcAlpha
(premultiplied), ZWrite Off, ZTest LEqual, Cull Front:
**one fragment layer** (back faces only) over the cube's
screen area, each fragment raymarching up to Raymarch steps
in both eyes. Per step, a sample that passes the profile and
density early-outs evaluates 3 domain-warp noise + 3 fbm
octaves + 3 self-shadow fbm octaves = 9 noise3 = 72 hash
evaluations (each noise3 is 8 corner hashes). Worst case per
covered pixel per eye, before early-outs and the
transmittance < 0.01 exit:
- Defaults (Steps 12, performance off): 12 × 72 = **864
  hashes**.
- Gated Performance mode (steps ≤ 8, 2-octave fbm, no
  self-shadow: 5 noise3 = 40 hashes/step): 8 × 40 = **320
  hashes**.
- Steps 8, performance off: 576. Steps 16: 1152. Steps 20:
  1440. Steps 24: **1728**.
- Empty profile (outside the cone/pool) exits before any
  noise; empty density exits before the self-shadow sample
  (saves 24 hashes that step). Much of a plume cube is
  empty, so typical cost is well under worst case — but a
  dense dry-ice pool or screen-filling plume approaches it.
Invocation counts, not frame times; no benchmark or measured
baseline gain is claimed.
Transparency is expensive as stacked particle cards; this is
one transparent object with no cards/textures/GrabPass/depth
texture, but it is not free and not claimed "as optimised as
possible": 12 steps + 3-octave noise buys soft card-free
billowing. First knobs, in order: shrink the cube →
Performance mode → Steps 8/6 → fewer/overlapping volumes.
Limits: one emitter per cube; sorting by cube centre
(overlaps pop); no depth fade at intersections; colours do
not respond to lamps, ambient or lightmaps; the volume does
not cast or receive shadows; tilting the cube tilts the
whole effect including buoyancy direction (buoyancy is
object-space up — rotate the cube and "up" rotates with it,
which is what you want for a vent on a sloped pipe and wrong
for a chimney on a tilted roof: keep chimney cubes upright).

## Separate pieces (not in this shader)
- **Ground fog / mist layer:** a different shader in this
  series (Ground Fog) — a wide flat dry-ice cube can fake a
  small patch, but a whole-map floor layer wants the
  dedicated volume.
- **Fire / embers under the smoke:** separate Fire shader
  volume below the plume cube; overlap them as little as
  possible (two transparent raymarches stacked).
- **Sparks, ash, rain interaction, audio:** particles /
  scripts / audio sources in your scene, not this shader.
  C# does not run in published Altspace worlds; use Visual
  Scripting / SDK components for anything animated beyond
  the shader's own time-based flow.
- **Multiple emitters:** duplicate cube + material per
  emitter; there is no multi-emitter mode.

## Deviations from VRChat version (stated plainly)
- **No drastic change.** No feature removed or replaced: no
  Light Volumes, GrabPass, Scene Color/Depth or screen
  texture existed in the original. Same 20 properties
  (Properties block line-identical), three modes, emitter/
  direction system, presets, maths and constants — the
  noise/fbm/hue functions are carried over; material-only setup
  is computed once per fragment (see Performance). Visual
  equivalence remains unverified.
- Pipeline: Built-in CGPROGRAM → URP HLSLPROGRAM, Core.hlsl +
  Lighting.hlsl, single UniversalForward pass, Queue
  Transparent / Cull Front / ZWrite Off / ZTest LEqual /
  Blend One OneMinusSrcAlpha explicit, RenderPipeline tag,
  FallBack Off, target 3.5, [loop] raymarch. No
  ShadowCaster/DepthOnly (original had neither).
- Unity 6 / URP performance kept in and documented: SRP
  Batcher CBUFFER (UnityPerMaterial, 20/20 in Properties
  order), half4 output, multi_compile_instancing,
  shader_feature_local gated Performance toggle, light direction
  hoisted to the vertex shader (same value), jitter from
  SV_POSITION pixel coords instead of a screen-position
  varying (same pixel coordinates the original computed),
  Density/Max-opacity zero early-out.
- Lighting: main-light *direction* via
  GetMainLight().direction replaces _WorldSpaceLightPos0;
  self-shadow shade maths unchanged. Still no light colour/
  intensity, shadows, lamps, ambient, probes or lightmaps —
  as the original. Scene fog still off (no MixFog), as the
  original's Fog Off.
- Everything else — modes, emitter/direction ranges,
  buoyancy/wind bend, dry-ice pool, colour shift, steps/
  performance caps — unchanged.

## Verification status
Unity 6000.3.21f1 compile, Altspace Builder upload validation,
Quest frame time, both-eyes stereo and visual equivalence are
**NOT verified** — no Unity build, upload or headset result is
supplied with this shader. Code inspection confirms the declared
20 properties, single UniversalForward pass, stereo macros, gated
Performance keyword and absence of Scene Color/Scene Depth reads
in the file; it does not prove compile, upload or frame time. No
measured baseline gain is claimed. Test in a throwaway world first
(First test checklist below).

## First test checklist / likely errors
- [ ] 1. Material not pink; Console has no shader errors.
  Pink = wrong pipeline (Built-in project), VRChat file used
  by mistake, or a compile error — record the exact Console
  line.
- [ ] 2. Chimney plume (Route A) billows up from the bottom
  face, widens, bends toward local +X with positive Wind bend,
  fades before the top face.
- [ ] 3. Steam jet (Route B) starts at the −X face, shoots
  +X, expands and lifts; yaw/pitch aim it where expected.
- [ ] 4. Dry ice (Route C) pools at emitter Y, churns,
  spills over the rim and sinks in tendrils; not frozen, not
  a solid slab. Softness/Wind/Direction changes have no effect
  in this mode.
- [ ] 5. Emitter placements (Route D): top emitter pours
  down, centre emitter bursts up, diagonal exhaust bends
  up. One emitter per cube confirmed.
- [ ] 6. Nothing visible? Check Density > 0, Max opacity >
  0, material actually on the cube (Mesh Renderer →
  Materials), cube not scaled tiny, Mode/emitter not aiming
  the stream outside the cube.
- [ ] 7. Solid white/grey box? Density far too high, or Max
  opacity 1 with Density 3. Lower Density first.
- [ ] 8. Hard straight edge? Plume/jet hitting a cube face —
  widen the cube, reduce Spread, raise Softness (stream modes
  only; Softness does not affect Dry Ice). Hard clip
  where geometry pokes in is the no-depth-fade limit, not a
  bug.
- [ ] 9. Banding rings? Raise Raymarch steps (jitter hides
  most of it at 12+); Performance mode bands more — that is
  the trade.
- [ ] 10. Cube casts a shadow? Cast Shadows still On in the
  Mesh Renderer — set Off (the shader has no shadow pass,
  but leave the renderer setting correct).
- [ ] 11. Both eyes identical effect (no one-eye-only
  volume, no swimming between eyes) in headset — stereo
  macro check.
- [ ] 12. Walk inside the volume: thickens around you, does
  not vanish or invert. Stand close with it filling the
  view: frame time acceptable on Quest at your Steps/
  Performance settings (Route E).
- [ ] 13. Overlapping transparents (glass/water/other
  volumes) sort acceptably from normal viewpoints; no
  order pop that breaks the scene.
- [ ] 14. Colours sit with the baked world at day/night
  settings you ship — remember lamps/ambient do not change
  them; retune Base/Tip/Brightness per room if needed
  (duplicate materials).
- [ ] 15. Builder checklist clean (Materials, VR shaders,
  Shader stripping, Scene size), upload succeeds, world
  visited on Quest after the ~5-minute cache, effect
  present in the published world — not only in editor Play.

## References
- Technique: object-space ray/box raymarching of a
  cone-profile (plume/jet) or pool-profile (dry ice) density
  field, domain-warped 3-octave 3D value noise (hash without
  sine, no textures), noise-sample self-shadowing toward the
  main light direction, exponential transmittance
  accumulation with per-pixel step jitter, hue-rotation
  colour shift — implemented for this shader series; no
  third-party code copied. Preview chimney/pipe/bowl scenery
  is procedural preview geometry — in Unity the material
  goes on your cube over your own chimney/pipe/bowl.
- AltspaceVR Creator SDK docs (checked 16 Dec 2026):
  SideQuestVR/CreatorSDK GitHub Docs — installation, builder,
  publishing, rendering, performance; altvr.app Creator docs
  — shaders overview, safety-level shaders, what each level
  may use. SDK 4.0.46 / Unity 6000.3.21f1 / URP 17.4.0,
  Forward on Quest, opaque/depth textures off on Quest,
  passthrough stencil bit 128, Safe BS/Mobile scope
  (avatars/inventory, not worlds), ~1M tris / 1024MB texture
  scene warnings, Android textures ≤2048 compressed, Strip
  Unused Variants, Probe Blending/Box Projection, 4 extra
  lights/object, main-only hard shadows 1 cascade 1024,
  realtime probes frozen on Quest, asset.world 300MB plan vs
  1GiB conflict, no official draw-call limit found.
