# Sparkle Starfield Shader — AltspaceVR / standalone Quest

Target, plainly: **AltspaceVR only, SideQuest Creator SDK 4.0.46, Unity
6000.3.21f1, URP 17.4.0, standalone Quest assumed explicitly, official
Altspace constraints.** These downloads are **not interchangeable** with
the VRChat Built-in version (Unity 2022.3.22f1, Built-in RP, VRChat
Worlds SDK 3.10.6). Unity compile, the skybox route in Altspace,
Altspace upload, Quest frame time, both-eyes stereo and the visual
result in a headset are **unverified** — check the Console after
import, read the Builder checklist, and judge look and cost in the
headset, both eyes.

Twinkling multicolour sparkle stars with photographic cores, four-point
diffraction spikes and soft halos, plus optional bokeh discs and a hero
starburst with a rainbow halo ring, covering four reference looks:
black multicolour, jewel, pastel bokeh halo and pastel aqua bokeh. No
textures. Full float throughout — no half precision in these shaders
(half precision can band sky gradients; that choice is scoped to these
shaders, not a blanket rule for other materials).

## Files — why two shaders, not one

- `SparkleStarfieldSkyboxAltspaceURP.shader` — **Route A, the sky.**
  Shader name in Unity: `Altspace/Sparkle Starfield Skybox`. Hand-written
  URP, Background queue, no LightMode tag (skybox draw), Exposure and
  Rotation.
- `SparkleStarfieldSurfaceAltspaceURP.shader` — **Route B, a
  surface/model.** Shader name in Unity:
  `Altspace/Sparkle Starfield Surface`. Single UniversalForward pass,
  UV space or gated world-space triplanar, opaque by default.
- `README.md` — this file.

Two files because a skybox and a surface material are genuinely different
render setups in URP too: different queue, depth behaviour, pass/LightMode,
inputs (view direction vs UV/world position) and Inspector properties
(Exposure/Rotation vs blend controls). ShaderLab cannot switch that render
state per material cleanly. The star maths is identical in both; only the
coordinate source and render state differ. Each file is self-contained
(no shared include file to misplace).

## Prerequisites (once)

1. Unity Hub: install/open exactly **Unity 6000.3.21f1** with **Android
   Build Support** (SDK/NDK/OpenJDK) and **Windows Build Support**
   (IL2CPP) — the Builder builds both platforms. Create/open a
   **Universal 3D (URP)** project; do not use a Built-in RP project.
2. Install the **SideQuest Creator SDK 4.0.46**
   (`Install-com.sidequest.creator-sdk-latest.unitypackage`): double-click
   it with the project open, or **Assets → Import Package → Custom
   Package…** and import everything. Updates: **Window → Package Manager
   → SideQuest Creator SDK → Update**.
3. Run **Setup** (opens itself; if not, **Creator SDK → Setup**). Press
   **Fix All** and leave every checklist item green/ticked (URP Forward
   on Quest, Graphics APIs, Linear colour space). Keep **Strip Unused
   Variants** ticked.
4. Copy the shader file(s) into `Assets` (any subfolder) and check the
   Console for red errors.

## Route A — skybox (the whole sky)

Skybox route, assumed standard: this uses standard Unity/URP skybox
assignment — per-scene via the Lighting window, with an optional
per-camera Skybox component override (not needed here). Official
Altspace docs are silent on skybox/environment specifics, so this
standard URP route is assumed and **unverified in Altspace** until it
has been uploaded and checked in a headset. No Altspace-specific
skybox slot is used.

1. Copy `SparkleStarfieldSkyboxAltspaceURP.shader` into `Assets`. Check
   the Console.
2. Right-click in Project → **Create → Material**, name it e.g.
   `SparkleSky`.
3. Select it, set **Shader → Altspace → Sparkle Starfield Skybox**.
4. **Window → Rendering → Lighting → Environment → Skybox Material**:
   drag your material into the slot. Do **not** put this material on a
   sphere/cube mesh in the normal route — Unity renders skybox materials
   on an internal box from view direction.
5. Tune Exposure, Rotation and the star controls. The skybox is unlit and
   does not light your world; ambient/reflection capture from the sky
   happens at lighting generate/bake time only, so regenerate lighting
   after changing the sky if your ambient source is Skybox.

Fallback contingency, only if the skybox-material route is refused:
use the Surface shader on a large inverted sphere (normals flipped, or
a double-sided mesh) centred on the play area, big enough to sit
behind everything, with Cast Shadows Off. That is not the normal
route: it costs a draw call, can clip at the far plane, and the hero
sits at UV centre instead of azimuth/elevation.

Notes: cube-face projection; star density even across the sky. In the
shader code, Rotation rotates the view direction before the hero is
placed, so **Rotation moves the hero as well as the stars**: the
hero's world azimuth is Hero azimuth − Rotation. To hold the hero at
the same world direction while increasing Rotation, increase Hero
azimuth by the same angle. (The web preview differs: its hero stays
fixed while its Rotation slider turns the stars.) Skybox pass:
Background queue, Cull Off, ZWrite Off, no LightMode, `FallBack Off`
(a compile failure shows pink).

## Route B — surface / model

1. Copy `SparkleStarfieldSurfaceAltspaceURP.shader` into `Assets`. Check
   the Console.
2. Right-click in Project → **Create → Material**, name it e.g.
   `SparkleWall`.
3. Select it, set **Shader → Altspace → Sparkle Starfield Surface**.
4. Drag the material onto your object (wall, ceiling, backdrop, dome
   interior, prop) or into its Mesh Renderer material slot.
5. Tune Pattern scale first (cells across the whole UV space).

UV vs triplanar, plainly: UV mode follows the mesh UVs like a texture
(stretched UVs stretch stars, seams can cut a star). **World-space
triplanar** (gated, off by default) projects from world position and
ignores UVs at roughly 3× the fragment cost; gradient and hero still
follow UV space; moving objects move through the pattern. Single-sided
(Cull Back): flip a dome's normals for an interior. Cast Shadows Off —
there is no ShadowCaster pass, so it casts nothing even if ticked, and
the Windows depth texture will not contain it (SSAO/decals miss it; Quest
opaque/depth textures are OFF).

Transparency, plainly: **opaque by default** (opaque queue, depth write
on, no blending) — no sorting cost. **Additive overlay** by changing four
values: Source blend → **One**, Destination blend → **One**, Depth write
→ **Off**, Render Queue → **Transparent (3000)** (Inspector ⋮ → Debug →
Custom Render Queue = 3000 if the field is hidden). Background colours
black in additive mode. Expect transparent overdraw + sorting: small
screen area, no stacking. Back to opaque: One / Zero / On / From Shader.
Surface pass: one UniversalForward pass, Cull Back, ZWrite/Blend from
the Inspector properties, Fog Mode Off, `FallBack "Diffuse"` — so a
compile failure or unsupported pass can show a plain Diffuse look with
no sparkles instead of pink; check the Console and the material's
Shader name either way.

## Presets (values to copy into the material)

Four presets cover the four reference looks; exact values are on the
web page in the "Preset values" dropdown. Defaults = **Black
Multicolour Stars** (dense red/teal/gold/blue on black; glow, diagonal
spikes, bokeh, hero, triplanar and both performance toggles off).
Others: **Jewel Starfield** (sparser, bigger gold bursts), **Pastel
Bokeh Halo** (pink/purple bokeh + hero + ring; Sparkle amount 0.65),
**Pastel Aqua Bokeh** (teal/blue version, same numbers including
Sparkle amount 0.65; Jewel Starfield Sparkle amount 0.8). Sparkle
defaults are amount 0.85, speed 2.4, sharpness 5: every star glints
briefly at its own rate (brightness, core size, white core and spike
length/flare peak together), then dims back. A material saved with
an earlier version keeps its stored sparkle values (0.45 / 1.2 / 2.5),
which flash far less — set the three new numbers on it or make a
fresh material. In the web preview each preset first resets
every control to its default, then applies its values. In Unity,
copying only the listed differing values onto an already-tuned
material leaves its other values — including the performance
toggles — as they were, so start from a fresh/default material for
the exact preset. Copy slider numbers exactly; set colours by eye
(Unity colours are linear, the preview picker is sRGB).

## Altspace custom-shader rules, as built

- Hand-written URP HLSL; stereo/single-pass instancing macros in the
  .shader file itself, in every pass (one pass each):
  `multi_compile_instancing`, `UNITY_VERTEX_INPUT_INSTANCE_ID`,
  `UNITY_VERTEX_OUTPUT_STEREO`, `UNITY_SETUP_INSTANCE_ID`,
  `UNITY_INITIALIZE_VERTEX_OUTPUT_STEREO`,
  `UNITY_SETUP_STEREO_EYE_INDEX_POST_VERTEX`. The Builder VR-shaders
  check reads the .shader file. Missing stereo can render in one eye
  only, and flat Play mode may not reveal it — check in the headset,
  both eyes.
- No Scene Color, no Scene Depth, no opaque/depth texture, no GrabPass,
  no refraction (off on Quest). No tessellation.
- No Stencil block (does not write passthrough stencil bit 128).
  Safe-level BS/Mobile restriction applies to other players' avatars and
  inventory, not world scene materials — no replacement needed.
- Unity 6/URP performance kept within SDK constraints: `CBUFFER
  UnityPerMaterial` (every property, in Properties order; 54 skybox /
  58 surface) for SRP Batcher compatibility, local shader features, no
  additional-light/lightmap/APV/probe keywords, full float (no half).
- Gated options, exactly as coded: glow (`_USE_GLOW`), diagonal spikes
  (`_USE_DIAGONAL_SPIKES`), bokeh (`_USE_BOKEH`), hero (`_USE_HERO`),
  surface-only triplanar (`_USE_WORLD_SPACE`) and the two performance
  toggles are `shader_feature_local` keyword toggles, all off by
  default. Off compiles that code out of the material's variant and
  skips it entirely; on includes it (diagonal spikes still only inside
  the spike-weight threshold; zero-weight triplanar projections are
  skipped). Setting an amount to 0 is different: the term is skipped
  by a uniform branch, but the code stays in the variant while its
  keyword is on. A saved material stores both float values and keyword
  state; a material saved before a toggle existed behaves as off for
  that toggle. In the web preview the same toggles are uniform
  branches — the look is mirrored, the compile-out is not.
- Performance toggles, opt-in and default off, change the look:
  `_PerfTwoLayers` compiles out the finest (third) star layer
  (sparser field); `_PerfStaticStars` compiles out star sparkle glints and stills
  the hero pulse (steadier field; bokeh drift/twinkle unchanged). The preview mirrors
  both look changes. No frame-time gain is claimed for either.
- No fog in either shader (sparkles stay bright through scene fog).

## Upload check (Builder, in order)

Play-test first (sky/surface correct, no pink, Console clear; flat Play
cannot reveal one-eye stereo faults or Quest cost). **Creator SDK →
Builder**, World tab, sign in if asked, drop the .unity scene, pick or
create the world, add a spawn point if none. Tick **Upload after
building** if wanted, then **Build & upload**; read the checklist and
Logs, press Re-check after fixes. Watch: Materials (empty slots, broken
or Built-in pipeline shaders pink), VR shaders (stereo macros), Shader
stripping (Strip Unused Variants), Scene size (~1M triangles / 1024 MB
textures warnings), Android textures ≤2048 compressed (these shaders use
none). Visit via WORLDS → MY WORLDS; check PC and standalone Quest, both
eyes, 30+ seconds, frame time with sparkles filling the view. After a
re-upload wait/rejoin past the ~5-minute scene cache. If validation
rejects custom shaders/materials, note the exact
checklist/Logs message before changing anything — do not substitute the VRChat Built-in shader.

## Quest cost, plainly

- Skybox covers every pixel not covered by geometry, both eyes — cost
  always paid, worst looking at open sky. Surface costs only where on
  screen (opaque mode). Additive adds transparent overdraw; triplanar
  ≈ 3× UV mode. Gated features off cost exactly nothing.
- Anti-shimmer clamps stars to a minimum pixel size and dims them to
  compensate. If stars crawl in the headset: raise Anti-shimmer toward
  1.0–1.4, lower Pattern scale, raise Star size. Pattern scale 90+ is
  for close-up surfaces, not skies.
- All cost figures are derived estimates; Quest frame time unverified.

## VRChat differences

The Altspace files as written keep the same star maths, property
ranges/defaults, presets and two routes. Changed: pipeline (URP
Core.hlsl, CBUFFER, stereo macros), shader names (`Altspace/…`),
skybox pass has no LightMode, surface pass is UniversalForward, upload
via Creator SDK Builder. Downloads are **not interchangeable** between
versions. Unity compile, Altspace upload and headset appearance are
unverified, and preview-vs-Unity mismatches are flagged on the web
page — including that the preview hero stays fixed under Rotation
while the Unity hero moves. If Builder validation or headset testing
forces a change, the files and this README would need updating
together.

## Limits

- Stars sit in the middle of their cells (no neighbour search — that is
  what keeps it Quest-cheap); extremely long spikes can clip at a cell
  edge. Lower Spike length or raise Pattern scale.
- One hero per material. Cube-face edges can show projection direction
  changing on close inspection; three rotated layers mostly hide it.
- Unlit: no shadow receiving, no lightmaps/probes, no fog.
- Not verified in Unity, Altspace or on Quest yet. Skybox pink material
  = compile failure (`FallBack Off`); surface failure can fall back to
  plain Diffuse with no sparkles (`FallBack "Diffuse"`) — read the
  first Console error and check the material's Shader name.

## Performance options — gated toggles and exact-zero skips

Target: SideQuest Creator SDK 4.0.46, Unity 6000.3.21f1, URP 17.4.0,
standalone Quest assumed explicitly. **No frame-time gain is claimed**
for any option here. Unity compile, Altspace upload, the skybox
route, Quest frame time, both-eyes stereo and the headset visual
result are unverified. If comparing with an earlier/baseline version,
measure both in the same scene, both eyes.

- **Properties:** 54 skybox / 58 surface. Shared properties have the
  same ranges and defaults in both files. Existing property
  names are preserved, so a material saved with an earlier version
  keeps its stored values — including the old, weaker sparkle values
  (update those three numbers, see Presets); toggles it predates
  default to off.
- **Skybox fill:** one Background-queue pass, Cull Off, ZWrite Off, no
  LightMode. It shades every pixel not covered by geometry, in both
  eyes — fullscreen fill is the dominant cost, worst looking at open
  sky. The skybox-material route is assumed standard URP and
  unverified in Altspace; the inverted sphere is a contingency only.
- **Surface:** one UniversalForward pass, opaque by default (Geometry
  queue, depth write on, no blending). Additive overlay pays
  transparent overdraw + sorting; keep it small, never stack. No
  ShadowCaster/DepthOnly/Meta pass in either shader.
- **Layers:** at defaults glow/diagonal/bokeh/hero are keyword-off, so
  exactly **3 star layers** per field evaluation (2 with the
  two-layers toggle). Worst case: 3 star + 2 bokeh layers + glow
  (2 value-noise octaves = 8 hashes) + hero/ring + diagonal spikes.
  Surface triplanar worst case is 3 field evaluations: **9 star + 6
  bokeh layers + 3 glow evaluations**, hero once; roughly 3× UV
  fragment cost, gated off by default.
- **Per star layer:** a density hash test first (empty cells return
  early), then centre/colour/size/sparkle phase+rate hashes, palette
  walk, sparkle glint sine/power, core/spike/halo exponentials. Per-cell values
  are recomputed per pixel; skybox hero trig/tangent/bitangent are
  uniform maths recomputed per pixel while the hero is on, and the
  surface hero has no distance early-out. These are known costs of
  the code as written, not measured Quest figures.
- **Anti-shimmer:** `fwidth` derivative gives pixel size; core radius
  is clamped to a minimum pixel size with brightness compensation
  (3× derivative cost in triplanar, taken unconditionally).
- **Exact-zero skips (automatic, output-identical):** only terms that
  are exactly zero are skipped by uniform branches — glow/bokeh/hero/
  ring/diagonal-spike/white-core/bokeh-rim amounts at 0, twinkle
  amount 0, palette mix 0, saturation/ring-saturation 1, gradient
  power 1, rotation 0, star brightness 0, exposure/overall-brightness
  0, halo/white-core when bigness is 0, zero-weight triplanar
  projections, and the surface world-normal varying in UV mode
  (keyword-gated). Approximate thresholds remain: spikes only when
  bigness² × spike amount > 0.001, halo only when amount > 0.001,
  skybox hero only when facing > 0.05. At shipped defaults most
  exact-zero skips are inactive, so default look and cost are
  essentially unchanged. Turning a keyword toggle off goes further:
  that code is compiled out of the variant entirely.
- **Opt-in toggles (quality-changing, default off):** `_PerfTwoLayers`
  compiles out the finest star layer (sparser field);
  `_PerfStaticStars` compiles out star sparkle glints and stills the
  hero pulse (steadier field, bokeh unchanged). Both are keyword toggles in both shaders, labelled as
  performance options in the Inspector, and the web preview mirrors
  both look changes as uniform branches. **No half precision is
  used**; full float is preserved throughout, especially the skybox.

## Bake-down option — static texture (manual, no bake script)

The downloads contain **no bake script, editor tool or bake pass**.
Baking means capturing the look manually/externally with your own
tool (for example your own Unity editor capture to a
RenderTexture/cubemap, or an external renderer) and then using a
standard textured material. Skybox and surface bake routes are
separate; each restarts at Step 1. **No frame-time gain is claimed:**
a baked texture trades fragment maths for texture memory and
sampling. Baking loses live twinkle and bokeh drift (frozen at
capture), live preset/slider changes (re-bake to change the look),
the anti-shimmer clamp, and detail beyond the baked resolution; the
hero/ring become static. The live skybox has no parallax to lose
(direction-only); on a surface, triplanar world-space behaviour is
lost because the pattern is fixed into the UV texture. These routes
are unverified in Unity, Altspace and on Quest.

### Bake route A — skybox to cubemap (restarts at Step 1)

1. Set the live skybox material to the exact look to keep (preset,
   colours, hero, Rotation — Rotation moves the hero in Unity).
   Twinkle/bokeh drift freeze at the capture moment.
2. Capture a cubemap manually/externally with your own tool; no bake
   script is included. Start at 1024×1024 per face; 2048 per face
   only if inspected closely and memory allows (six faces: about
   25 MB uncompressed RGBA before mipmaps at 1024/face, about 100 MB
   at 2048/face; ASTC on Android reduces this substantially). Keep
   faces at or below 2048.
3. Import as a cubemap: Texture Shape Cube, sRGB, mipmaps on, ASTC
   compression for Android. Check face orientation — a swapped face
   puts the hero in the wrong place.
4. Create a material with Unity's standard Skybox/Cubemap shader,
   assign the cubemap (its Tint/Exposure/Rotation act on the whole
   baked sky including the hero), and put it in Window → Rendering →
   Lighting → Environment → Skybox Material. Same assumed-standard,
   unverified-in-Altspace route as Route A.
5. Check in the headset, both eyes: hero position, seams, banding,
   shimmer, memory and frame time. Keep the live material/file to
   revert or re-bake.

### Bake route B — surface to texture (restarts at Step 1)

1. Set the live surface material to the exact look to keep, on the
   target object's UV layout. Triplanar projection, if used, becomes
   fixed into the UV texture and then moves with the object.
2. Capture/render to a texture matching the mesh UVs,
   manually/externally with your own tool; no bake script is
   included. Start at 1024×1024, or 2048×2048 for a large close-up
   wall if memory allows (about 16 MB uncompressed RGBA before
   mipmaps at 2048; ASTC reduces this). Capture padding beyond UV
   islands so mipmaps do not bleed across seams.
3. Import: sRGB, mipmaps on, ASTC for Android, wrap mode matching
   the UVs (Clamp for a single layout, Repeat only if UVs tile).
4. Create the replacement material with the texture as base map:
   URP Unlit is closest to the live unlit look; URP Lit shades it
   with scene lighting/shadows and changes the look. Drag it onto
   the object in place of the live material.
5. Check in the headset, both eyes: seams, hero position, banding,
   shimmer, memory and frame time. Keep the live material/file to
   revert or re-bake.
