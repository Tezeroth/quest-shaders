# Wheat Field Shader — Quest / VRChat

Thin-rectangle wheat stalks (5-row strip each: narrow stem, wider seed
head, pointed tip), vertex wind with travelling gusts, dry/green patch
colours, and drifting cloud shadows that line up with Grass & Foliage
Wind and Textured Grass Ground at matching settings. No texture, no
alpha test, one draw call per sector chunk.

**Target, plainly:** VRChat only, Unity **2022.3.22f1**, **Built-in
Render Pipeline**, VRChat Worlds SDK **3.10.6**, **standalone Quest**.
Not Unity 6, not URP. These downloads are not interchangeable with any
future AltspaceVR version. **Unity compile and Quest frame time are
unverified** — check the Console after import and judge density by your
own Quest frame time.

## Files

- `WheatFieldQuest.shader` — the shader. Put it anywhere inside
  **Assets**. In Unity its shader name is `Quest/Wheat Field`.
- `WheatFieldGenerator.cs` — editor-only generator that builds the
  stalk meshes. It **must** go in `Assets/Editor/`. It runs only in
  the Unity editor and is not included in the uploaded world; the
  generated meshes, material and GameObjects are what upload. Outside
  an Editor folder it breaks VRChat world builds.
- `README.md` — this file. Do not import it into Unity.

## Quick apply (Route A — LOD ring set)

Part A, once:

1. Confirm the project is Unity 2022.3.22f1, Built-in Render Pipeline,
   VRChat Worlds SDK 3.10.6, building for standalone Quest (Android).
2. Copy `WheatFieldQuest.shader` into Assets (any folder).
3. Copy `WheatFieldGenerator.cs` into `Assets/Editor/` (create the
   Editor folder if it does not exist).
4. Wait for Unity to compile; check the Console for errors naming
   either file before going on.
5. Create the material: right-click in Project > Create > Material,
   name it e.g. `WheatField`, then in the Inspector set its Shader
   dropdown to `Quest/Wheat Field`.
6. Make sure there is a ground plane under where the field will sit,
   with its own normal ground material (e.g.
   `Quest/Textured Grass Ground`). The wheat material goes only on the
   generated stalk meshes, never on the ground.

Part B, generate and place:

1. Menu: **Quest > Wheat Field Generator**.
2. Assign your `WheatField` material to the generator's
   "Wheat material" slot.
3. Leave the Route A defaults for a first test (near 9,000 / mid
   4,500 / far 1,400 stalks) and click **Generate LOD ring set
   (Route A)**.
4. Select the generated `Wheat Field (rings)` parent and position it
   at ground level where the player stands (roots are at local Y = 0;
   the field is flat and does not follow sloped terrain).
5. Pick a preset from the web page table (Golden Ripe is the shader
   default) and set the material properties to match.
6. Tune wind and cloud: set `_WindDirection`, `_CloudScale`,
   `_CloudSpeed`, `_CloudDarkness` and `_CloudCoverage` to the same
   values on the wheat, the blade grass and the ground materials
   (ground `_CloudDirection` = the wind direction, ground
   `_CloudSoftness` = 0.18) so cloud shadows line up over all three.
7. Upload route: build and upload the world through the VRChat SDK
   control panel as usual (Android/Quest target). The generator script
   stays in the editor; generated chunk meshes (saved under
   `Assets/WheatFields/` if that toggle is on), the material and the
   chunk GameObjects upload with the world.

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
- **Bend:** displacement grows with height-factor squared across the
  5 strip rows, so stalks bend from the base, heads move most, roots
  never move, and stalks do not stretch through the ground.
- **Cost shape:** 8 triangles and 10 vertices per stalk, colour work
  in the vertex shader, fragment shader almost nothing. Stereo
  vertex-shades every stalk twice; a full mirror doubles rendering
  again. Default ring set: 14,900 stalks, 119,200 triangles baked,
  roughly half visible at once after sector culling, before the
  40–60 m distance fade. VRChat guidance is ~250,000 triangles for
  the whole Quest world including avatars. These are derived
  estimates, not headset measurements.
- **Gated features:** cloud shadows, patch colours and head backlight
  are keyword toggles — off removes the code from the compiled
  variant. Vertex maths is full `float` precision; no half
  precision was added (the fragment return is the pre-existing
  `fixed4`).
- **Lighting:** main directional light + scene ambient + cloud shadow
  + baked tint. Point/spot lights, lightmaps and light probes do not
  affect the wheat. Match it to your baked world through scene
  ambient and the stalk colours.
- **Sync:** gusts and cloud drift run off each client's own clock;
  players do not see them in the same place at the same moment.
  Normal for shader wind; do not build gameplay on gust position.

## Performance audit (optimisation pass)

Findings first, from the code — no frame-time gain is claimed, and
a baseline visual check of this version is still pending, so treat
every figure here as a derived estimate until it is measured on a
standalone Quest:

- **Submitted vertices dominate.** 10 vertices / 8 triangles per
  stalk, vertex-shaded twice for stereo and again for a full
  mirror. Default ring set: 14,900 stalks = 149,000 vertices /
  119,200 triangles baked, roughly half drawn after sector
  culling. Density thinning and distance fade collapse stalks
  early (saving fill and most vertex maths) but cannot un-submit
  vertices; regenerating lower is the only cut.
- **Noise is the biggest vertex ALU item.** Patch colours and
  cloud shadows each run a 2-octave value noise per kept vertex
  (8 hash evaluations each, 16 total with both on). The cloud
  maths is intended to match Grass & Foliage Wind and Textured
  Grass Ground (same hash, noise, 0.65/0.35 octave mix, coverage
  threshold and 0.18 softness in this shader) so shadows line up
  at matching settings; it was not changed in the optimisation
  pass. The wheat evaluates cloud shadow per vertex, so its
  shadow edges interpolate across stalk vertices and may not be
  pixel-identical to a per-pixel ground evaluation.
  Cloud direction comes from `_WindDirection` on this material;
  `_CloudDirection` is a ground-material property, not a wheat
  property. Both noises are keyword-gated: toggle off removes
  the code from the compiled variant.
- **Wind:** up to 3 `sin` per non-root vertex (2 gust + 1
  flutter, when both wind strength and flutter are above zero);
  roots skip wind entirely. The gust field is broad and soft —
  gentle slow cross-wind modulation, smoothstep-shaped wave,
  gentler contrast, smoothstep bend profile, neighbour-coherent
  flutter — reworked after a visual check found the earlier wind
  harsh with a zigzag in it, to flow like the grass preview; the
  identical formula runs in the web preview. In the preview the
  cloud shadow is evaluated per pixel so it flows across the
  stalks; in this Unity shader it stays per vertex (above). Backlight adds one `normalize` and a
  cube per non-root vertex when its keyword is on and its amount
  is above zero. Colour/gradient/lighting are a handful of
  lerps per vertex; the fragment shader only interpolates and
  applies fog. Opaque, no alpha test/cutout, `ZWrite On`, double
  sided (`Cull Off`): overdraw is ordinary opaque overlap of
  thin stalks, with cheap fragments but many small triangles at
  distance — the distance fade is the mitigation.
- **Generator is editor-only** (`Assets/Editor/`): zero runtime
  CPU. Runtime cost is the generated chunks — ring set 28 sector
  chunks (8/12/8) before 16-bit splitting, square patch up to
  one chunk per grid cell — one draw call per visible chunk,
  bounds padded 1 m for wind (slightly weaker culling, no edge
  pop). No normals/UVs are stored, which keeps vertex data small.
- **What the optimisation pass changed:** only output-identical exact-zero
  guards and reuse — patch noise skipped at `_PatchBlend` 0,
  cloud noise at `_CloudDarkness` 0, backlight at amount 0 or on
  root vertices, gust/flutter `sin` sets at wind strength /
  flutter 0, colour/size/height/thickness variation work at 0,
  wind-direction trig moved after the collapsed-stalk early-out,
  and shared cross-wind/gust-time/height-squared terms computed
  once. Default look, all 39 properties/ranges/defaults and the
  existing keyword gates are unchanged. No half precision was
  added and no precision was blanket-converted; the pre-existing
  fragment `fixed4` return is unchanged. No new Performance
  toggle was added: the existing cloud/patch/backlight keyword
  toggles are already the opt-in cheaper routes, and a cheaper
  cloud-noise option would break grass/ground shadow alignment.
  `WheatFieldGenerator.cs` matches the recorded earlier-version
  size and SHA-256 on the web page.
- **Earlier versions and baseline, conditionally:** if an earlier
  version of the page or downloads was recorded before the
  optimisation pass, its sizes/SHA-256 are listed on the web
  page. No baseline visual check is recorded for this version,
  so there is no established baseline look to diff against — if
  the look differs from expectation, establish that baseline
  first rather than assuming the optimisation pass caused it,
  since its changes are output-identical at defaults by
  construction.

## Troubleshooting

- **Pink wheat:** shader compile error — read the Console error naming
  the line. There is deliberately no fallback shader hiding it.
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
  exactly on all three materials, wind/cloud direction equal, ground
  `_CloudSoftness` 0.18.

Unity compile, VRChat upload and Quest frame time are unverified.
