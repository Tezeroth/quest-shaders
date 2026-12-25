# Wheat Field Shader — AltspaceVR

Thin-rectangle wheat stalks (5-row strip each: narrow stem, wider seed
head, pointed tip), vertex wind with travelling gusts, dry/green patch
colours, and drifting cloud shadows that line up with Altspace Grass &
Foliage Wind and Altspace Textured Grass Ground at matching settings.
No texture, no alpha test, one draw call per sector chunk.

**Target, plainly:** AltspaceVR only, SideQuest Creator SDK **4.0.46**,
Unity **6000.3.21f1**, **URP 17.4.0**, **standalone Quest assumed**,
official Altspace constraints. These downloads are **not
interchangeable** with the VRChat Built-in version
(`Quest/Wheat Field`, Unity 2022.3.22f1) — do not substitute that file.
**Unity compile, generator run, Altspace upload and Quest frame time
are unverified** — check the Console after import, run the Builder
checklist, and judge density by your own Quest frame time, both eyes.
The visual check in Unity and in a headset is still pending.

## Files

- `WheatFieldAltspaceURP.shader` — the shader. Put it anywhere inside
  **Assets** (e.g. `Assets/AltspaceShaders/Wheat/`). In Unity its
  shader name is `Altspace/Wheat Field`.
- `WheatFieldAltspaceGenerator.cs` — editor-only generator that builds
  the stalk meshes. It **must** go in `Assets/Editor/` exactly. It
  runs only in the Unity editor; C# does not run in published
  Altspace worlds and the file is not uploaded — the generated
  meshes, material and GameObjects are what the Builder builds in.
- `README.md` — this file. Do not import it into Unity.

## Quick apply (Route A — LOD ring set)

Part A, once:

1. Unity Hub: install/open exactly Unity **6000.3.21f1** with **Android
   Build Support** (SDK/NDK/OpenJDK) and **Windows Build Support**
   (IL2CPP) — the Builder builds both platforms.
2. Create/open a **Universal 3D (URP)** project. Do not use a Built-in
   RP project.
3. Install the **SideQuest Creator SDK 4.0.46**: download
   `Install-com.sidequest.creator-sdk-latest.unitypackage`, then
   double-click it with the project open, or use Assets > Import
   Package > Custom Package… and import everything. Updates: Window >
   Package Manager > SideQuest Creator SDK > Update.
4. Run **Setup**: the Setup panel opens itself; if not, Creator SDK >
   Setup. Press **Fix All** and leave every checklist item
   green/ticked (URP Forward on Quest, Graphics APIs, Linear colour
   space). Keep **Strip Unused Variants** ticked.
5. Copy `WheatFieldAltspaceURP.shader` into Assets (any folder).
6. Copy `WheatFieldAltspaceGenerator.cs` into `Assets/Editor/` exactly
   (create the Editor folder if it does not exist).
7. Wait for Unity to compile; check the Console for errors naming
   either file before going on. Menu **Tools > Altspace Wheat > Wheat
   Field Generator** should exist.
8. Create the material: right-click in Project > Create > Material,
   name it e.g. `WheatField`, then in the Inspector set its Shader
   dropdown to `Altspace/Wheat Field` exactly.
9. Make sure there is a ground plane under where the field will sit,
   with its own normal ground material (e.g.
   `Altspace/Textured Grass Ground`). The wheat material goes only on
   the generated stalk meshes, never on the ground.

Part B, generate and place:

1. Menu: **Tools > Altspace Wheat > Wheat Field Generator**.
2. Assign your `WheatField` material to the generator's
   "Wheat material" slot.
3. Leave the Route A defaults for a first test (near 9,000 / mid
   4,500 / far 1,400 stalks) and click **Generate LOD ring set
   (Route A)**.
4. Select the generated `Wheat Field (rings)` parent and position it
   at ground level where the player stands (roots are at local Y = 0;
   the field is flat and does not follow sloped terrain).
5. Check the chunks carry the `WheatField` material (exact shader
   name `Altspace/Wheat Field`); renderer settings the generator sets:
   Cast Shadows Off, Receive Shadows Off, Light/Reflection Probes
   Off, motion vectors Off. Keep chunks on the Default layer, never
   Batching Static.
6. Pick a preset from the web page table (Golden Ripe is the shader
   default) and set the material properties to match.
7. Tune wind and cloud: set `_WindDirection`, `_CloudScale`,
   `_CloudSpeed`, `_CloudDarkness` and `_CloudCoverage` to the same
   values on the wheat, the blade grass and the ground materials
   (ground `_CloudDirection` = the wind direction, ground
   `_CloudSoftness` = 0.18) so cloud shadows line up over all three.
   Note: the wheat's cloud drift follows `_WindDirection`;
   `_CloudDirection` belongs to the ground material.
8. Press Play and look across the field: stalks bend from the base in
   travelling gusts, heads moving most. Flat Play cannot reveal
   one-eye stereo faults or Quest cost — that is the headset check.
9. Upload route: **Creator SDK > Builder**, World tab, sign in, drop
   the .unity scene on the drop area, pick/create the world (Private
   by default; add a spawn point if the scene has none), then
   **Build & upload**. Read the checklist and Logs pane — especially
   Materials (empty slots, broken/Built-in shaders) and VR shaders
   (stereo macros are in the .shader file). The generator script
   stays in the editor; generated chunk meshes (saved under
   `Assets/WheatFields/` if that toggle is on), the material and the
   chunk GameObjects are what upload.
10. Visit the world on standalone Quest and check **both eyes**, 30+
    seconds, frame time with wheat filling the view. After a
    re-upload, wait/rejoin past the ~5-minute scene cache before
    judging a fix.

Route B (square patch) is in the generator window under Route A: set
patch size/count, click **Generate square patch (Route B)**, position
the parent at ground level. Same material, same ground-underneath rule.

## How it works, plainly

- **Baked vs procedural:** stalk count, positions, heights, lean and
  the head shape are **baked into the mesh** by the generator (that is
  what uploads). Wind, gusts, patch colours and cloud shadows are
  **procedural in the shader** every frame — nothing to bake, but they
  cost vertex maths per stalk per eye. `_WheatDensity` only thins
  below the baked maximum live; regenerate to change the maximum.
- **Bend:** displacement grows smoothly with height factor across the
  5 strip rows, so stalks bend from the base, heads move most, roots
  never move, and stalks do not stretch through the ground. Gusts are
  broad, soft travelling waves (two low-frequency waves gently
  meandering across the wind, smoothstep-shaped crests, gentle
  contrast) — the flowing mass movement of the blade grass at full
  density, not harsh zigzag bands — and flutter is a slow, spatially
  coherent head sway rather than a fast per-stalk shiver. Wind
  defaults: strength 0.22, gust speed 2.6, gust scale 0.055, gust
  amount 0.7, stiffness 0.45, flutter 0.01 / 4.5. Storm Wind preset:
  strength 0.65, gust speed 5.5, gust amount 1, stiffness 0.2,
  flutter 0.035 / 8. Still Evening: strength 0.07, gust speed 1.4,
  gust amount 0.4, stiffness 0.6, flutter 0.005 / 3.5.
- **Cost shape:** 8 triangles and 10 vertices per stalk, colour work
  in the vertex shader; the cloud shadow is per fragment (like the
  blade grass) so its texture flows over the heads. Stereo
  vertex-shades every stalk twice; a full mirror doubles rendering
  again. Default ring set: 14,900 stalks, 119,200 triangles baked,
  roughly half visible at once after sector culling, before the
  40–60 m distance fade. Altspace scene-size checklist warns above
  ~1,000,000 triangles for the whole world — a ceiling, not a target.
  These are derived estimates, not headset measurements.
- **Gated features — keyword toggles (default ON):** cloud shadows
  (`_UseCloudShadow` → `_CLOUD_SHADOW_ON`), patch colours
  (`_UsePatches` → `_PATCH_ON`) and head backlight
  (`_UseBacklight` → `_BACKLIGHT_ON`) are local shader features
  (cloud fragment, patch/backlight vertex), and all three default **on** (= 1) in the Inspector —
  they are not default-off opt-ins. Turning one off removes that
  feature's code from the compiled variant *and* removes the look
  (no cloud shadows / no patches / no backlight glow); the keyword
  and toggle value are saved in the material, so a saved material
  keeps its choice. The web preview toggles mirror the look only —
  they do not change your Unity material.
- **Gated features — exact-zero uniform gates:** wind has **no**
  keyword toggle. `_WindStrength` 0 skips gust/bend (flutter still
  runs if `_FlutterAmount` is non-zero), `_GustAmount` 0 keeps a
  steady bend, `_FlutterAmount` 0 skips the flutter sine. Likewise
  `_PatchBlend` 0, `_CloudDarkness` 0 and `_BacklightAmount` 0 skip
  that feature's maths, as do all size/height/thickness variations
  at 0 and `_ColourVariation` 0. These are plain uniform values
  saved in the material: the look is the feature at zero strength
  and the maths is skipped, but the compiled variant does not
  change — only the keyword toggles above remove code. All maths
  is full float precision (no half precision in the shader).
- **Lighting:** main directional light + SH ambient + cloud shadow +
  baked tint. Point/spot lights, lightmaps, APV and probes do not
  affect the wheat. Match it to your baked world through scene
  ambient/environment and the stalk colours.
- **Custom-shader rules:** hand-written URP shader with
  stereo/single-pass instancing macros in its only pass
  (`multi_compile_instancing`, `UNITY_VERTEX_INPUT_INSTANCE_ID`,
  `UNITY_VERTEX_OUTPUT_STEREO`, `UNITY_SETUP_INSTANCE_ID`,
  `UNITY_INITIALIZE_VERTEX_OUTPUT_STEREO`,
  `UNITY_SETUP_STEREO_EYE_INDEX_POST_VERTEX`). Missing stereo can
  render in one eye only and Play mode may not reveal it. No Scene
  Color/Depth/refraction dependence (Quest opaque/depth textures are
  off), no Stencil block (no passthrough bit 128). Safe-level
  BS/Mobile restriction applies to other players' avatars/inventory,
  not world scene materials.
- **Sync:** gusts and cloud drift run off each client's own clock;
  players do not see them in the same place at the same moment.
  Normal for shader wind; do not build gameplay on gust position.

## Bake-down — static mesh instead of live procedural wheat

The generator's LOD rings and sector chunks are **editor-only mesh
generation, not a texture bake**: the downloads contain no bake
button, and the generated meshes have no UVs and no normals. A
static bake-down is a manual/external route:

1. Generate the field (Route A or B), tune the material to the look
   you want frozen, and keep a procedural copy to fall back to.
2. In an external tool (e.g. Blender) or your own editor script,
   bake the frozen colour into the mesh: either **vertex colours**
   (resolution is the strip itself — 10 vertices per stalk, so
   patch detail is per-vertex; the live cloud is per-fragment, so a
   baked cloud is coarser) or a **texture**, which first
   requires authoring UVs the generator does not write. Add or
   recalculate normals if the post-bake material needs them.
3. If you use a texture, pick a resolution for the field size
   (start at 1024 or 2048 and judge in the headset; Android
   textures are capped at 2048 in the Builder checklist), import
   it as an sRGB colour map with mipmaps and Quest compression.
4. Put the baked mesh on a static material — URP **Lit** if you
   want scene lighting/shadows (it will light differently from the
   wheat shader), or URP Unlit/vertex-colour for the closest frozen
   look. Set Render Face to Both (the strips are double-sided) and
   keep the sector chunks separate if you still want frustum
   culling; merging them removes that culling.
5. What you lose: live wind/gusts/flutter, moving cloud shadows,
   view-dependent backlight, preset/slider changes, and the
   material density thinning and distance fade. The triangle count
   is unchanged unless you also decimate; a texture adds texture
   memory and vertex colours add per-vertex data. **No frame-time
   gain is claimed** — compare both versions on a standalone Quest,
   both eyes, before keeping the baked one.

## Performance — counts, guards and passes

Target: SideQuest Creator SDK 4.0.46, Unity 6000.3.21f1,
URP 17.4.0, standalone Quest assumed explicitly. The shader uses
output-identical exact-zero/early-out/reuse guards: all 39
properties with their ranges and defaults, no quality-changing
opt-in toggle, no half precision, and the three keyword toggles
saved in the material as keywords. **No frame-time gain is
claimed** for the guards or for any earlier/baseline comparison:
no standalone Quest measurement exists. Unity compile, generator
run, Altspace upload, Quest frame time, both-eyes stereo and the
visual check are unverified.

Current downloads: `WheatFieldAltspaceURP.shader` 32,126
bytes, SHA-256 `07ba6ac2957c30acf00dba782146992b1c40c7a693c28d14e11aee11410df50c`;
`WheatFieldAltspaceGenerator.cs` 20,352 bytes, SHA-256
`422af310fdbb1db534e77003437f0e2944fe532533058318a4c01218bab649f4`.
This README's own current size/hash are listed on the web page
download card (a file cannot contain its own hash).

### Submitted counts (from generator code/defaults, not guesses)

Each stalk is a thin-rectangle 5-row strip: 10 vertices, 8
triangles. Route A defaults bake 9,000 + 4,500 + 1,400 = **14,900
stalks = 149,000 vertices / 119,200 triangles** in 28 nominal sector
chunks (8 + 12 + 8 sectors; one draw call per visible chunk before
frustum culling). Route B defaults bake 6,000 stalks = 60,000
vertices / 48,000 triangles in up to 4 grid-cell chunks (20 m patch,
10 m cells). Material density default 1 shows every baked stalk;
density/fade-collapsed stalks are still submitted (degenerate,
early-out in the vertex shader) — regenerating lower is the only
way to cut submitted vertices. Stereo single-pass instancing shades
every submitted vertex once per eye: all chunks visible = 298,000
vertex invocations / 238,400 triangle submissions for both eyes
before culling/clipping; each extra full view (e.g. a mirror that
includes the wheat) repeats the per-view submission again. Sector
culling typically removes roughly half before the distance fade —
a derived estimate, not a headset measurement. The generator (LOD
rings, square patch, sector/grid chunks, bounds padding) is
editor-only C#; at runtime only the chunk meshes, material and
GameObjects exist, with Cast/Receive Shadows, probes and motion
vectors Off as the generator sets them.

### Per-vertex maths at defaults

Patch colours are a 2-octave value noise = 2 `vnoise` = **8
`hash21` evaluations per kept vertex** (80 per stalk per eye); the
cloud shadow is the same noise **per covered fragment** (8 hash21
per wheat pixel per eye, like the blade grass) so it flows over the
heads — fill cost where wheat covers the screen. Plus one density
hash (now skipped at density 1 inside the fade start) and three
size/height/thickness dot-frac hashes per kept vertex. Wind runs on
the 8 non-root vertices of each stalk (root row skips it): gust is
4 `sin` (two broad low-frequency travelling waves, gently
meandering across the wind, smoothstep-shaped crests), flutter 1
`sin` (slow coherent head sway), bend scaled smoothly by height
factor with an arc y-drop; wind-direction
`cos`/`sin` now run only for kept stalks. Backlight is one
`normalize(camera - world)` + dot + cube per kept vertex (now
skipped at root vertices, where its term is exactly 0, and at
`_BacklightAmount` 0). Hue-shift trig was already skipped at zero.
Branches are uniform (material properties) or height-factor based,
so they are coherent across a draw; the keep-test branch is
per-stalk but identical on all 10 vertices of a stalk.

### Passes, fragment, lighting, overdraw

One URP pass only (`UniversalForward`, `#pragma target 3.5`),
opaque (`RenderType=Opaque`, `Queue=Geometry`, no Blend state,
alpha written as 1), `Cull Off`, `ZWrite On`, ZTest not set in the
shader (Unity default), no alpha test/cutout/discard, no
ShadowCaster, no DepthOnly, `FallBack Off`. Fog is
`multi_compile_fog` with `ComputeFogFactor`/`MixFog`; there are no
additional-light variants. Variants: fog + instancing + three local
shader features (cloud fragment, patch/backlight vertex); no
additional-light, lightmap, APV or probe keywords. Fragment shader
evaluates the cloud-shadow noise per pixel and applies fog — no
texture sample, no normalize, no PBR. Lighting is per-vertex: main
directional light (`GetMainLight`, no shadow coordinate, guarded
zero-sun, direction length-checked per vertex), `SampleSH`
up-vector ambient, baked tint, with the per-fragment cloud factor
multiplied in; there is no normal
attribute and no realtime shadow receiving. No Scene Color, Scene
Depth, opaque/depth texture or GrabPass dependence (Quest has those
textures off). Overdraw: double-sided thin rectangles overlap in
screen space, so covered pixels can be shaded several times per eye,
each running the cloud noise when cloud shadows are on; opaque
depth writing lets
hardware reject some hidden fragments, but vertex cost is paid for
every submitted stalk in both eyes regardless.

### Cloud alignment, verified against the Altspace grass/ground code

The wheat cloud maths is identical to Altspace Grass & Foliage Wind
and Altspace Textured Grass Ground: same `hash21`/`vnoise`, same
world-XZ projection `p = worldXZ * scale - dir * (time * speed *
scale)`, same 0.65/0.35 octave mix, same threshold `1 - coverage`,
same ±0.18 softness, and matching defaults (scale 0.035, speed 1.6,
darkness 0.45, coverage 0.5, direction 35). Alignment conditions:
same scale/speed/darkness/coverage on all three materials; wheat
cloud direction uses **`_WindDirection`** (the wheat has no separate
cloud-direction property) and **`_CloudDirection` is a ground
property** — set it equal to the wind direction, with ground
`_CloudSoftness` 0.18; grass must be on its procedural cloud source
with its cheap-cloud opt-in off. Wheat, grass and ground all sample
per fragment now, and wheat samples at the wind-displaced position,
so the pattern phase and edge resolution line up closely. Not yet confirmed side by side in Unity.

### Guards applied (all output-identical)

Wind-direction trig moved after the keep early-out; density hash
skipped at density 1 inside fade start; size/height/thickness
hashes skipped when all three variations are exactly 0; gust/bend
skipped at `_WindStrength` 0, gust waves skipped at `_GustAmount` 0
(gust exactly 1), flutter sin skipped at `_FlutterAmount` 0;
colour-variation multiply skipped at `_ColourVariation` 0; patch
noise skipped at `_PatchBlend` 0; cloud noise skipped at
`_CloudDarkness` 0; backlight normalise skipped at
`_BacklightAmount` 0 and at root vertices; wind perpendicular and
has-sun test computed once and reused. At defaults only the
density-hash and root-backlight guards trigger; the rest save work
only when a slider is exactly zero. Turning a keyword toggle off
still removes that feature's code from the compiled variant
entirely, which remains the bigger saving.

## Troubleshooting

- **Pink wheat:** shader compile error, Built-in RP project, or the
  VRChat file substituted — read the Console error naming the line.
  There is deliberately no fallback shader hiding it.
- **One eye only:** stereo macros are in the .shader file; record the
  Builder VR-shaders checklist message and check in the headset, not
  Play mode.
- **No cloud shadows / patches / backlight:** select the material and
  toggle the feature off and on once in the Inspector so Unity writes
  the keyword, then check the values are not zero.
- **Wheat floating or sunk:** move the generated parent so local Y = 0
  sits at ground level; roots are baked at Y = 0.
- **Field ends abruptly:** raise the far ring radius/count, or pull
  the distance fade (`_FadeStart`/`_FadeEnd`) in so stalks thin out
  before the edge; ground colour and cloud shadow carry the horizon.
- **Frame time bad on Quest:** regenerate with lower counts first
  (submitted vertices are the real cost), then pull the rings in,
  then turn off patch colours or cloud shadows. Density slider alone
  does not cut submitted vertices.
- **Cloud shadows do not line up with ground/blades:** match
  `_CloudScale`, `_CloudSpeed`, `_CloudDarkness`, `_CloudCoverage`
  exactly on all three materials, wheat `_WindDirection` = blade wind
  direction = ground `_CloudDirection`, ground `_CloudSoftness` 0.18.
- **Builder rejects custom shaders/materials:** stop and report the
  exact checklist/Logs message — do not substitute the VRChat
  Built-in shader.
- **Old version after re-upload:** ~5-minute scene cache; wait and
  rejoin before judging.

Unity compile, generator run, Altspace upload, Quest frame time and
the visual check are unverified. Test on a standalone Quest, both
eyes.
