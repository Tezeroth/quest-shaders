# Textured Grass Ground Shader — AltspaceVR

Target: **AltspaceVR only**. SideQuest Creator SDK 4.0.46, Unity
6000.3.21f1, URP 17.4.0, Forward, standalone Quest assumed.
These files are **not interchangeable** with the VRChat Built-in
version (Unity 2022.3.22f1): the VRChat file renders pink in URP, and
this file does not work in Built-in.

Unity compile, Altspace Builder upload, in-Altspace look, both-eyes
stereo and Quest frame time are unverified. Check in Unity, through
the Creator SDK Builder, and on a standalone Quest before relying on
it.

## Files

- `TexturedGrassGroundAltspaceURP.shader` — Shader `Altspace/Textured Grass Ground`
- `GrassGround_Albedo_1K.png` — 1024×1024 tileable grass albedo
- `GrassGround_Normal_1K.png` — 1024×1024 tileable normal map
- `GrassGround_HeightRoughAO_1K.png` — 1024×1024 packed map (below)

Texture provenance: the same three textures as the VRChat version,
generated procedurally for this shader (drawn blade detail over
periodic noise, height converted to a normal map). They are original,
tileable on both axes, and not taken from any texture library or photo.

Packed map channels (this is **not** an ORM map):

- R = Height (used by parallax occlusion and dirt placement)
- G = Roughness (higher = more matte)
- B = Ambient occlusion (darkening inside the detail)

Metalness is always 0; grass and soil are not metal.

Normal map strength: **Normal strength (`_NormalStrength`) defaults
to 1.6** (range 0–2), so the normal-map blade relief reads clearly at
standing distance instead of sitting almost flat. It still fades out
with distance (Detail fade distance, anti-shimmer). A material you
already made keeps its saved value — set Normal strength to **1.6**
on it by hand; a changed shader default does not rewrite saved
materials. Turn it down toward 1 for subtler relief, up toward 2 for
more.

## Import settings in Unity

- Albedo: Texture Type Default, **sRGB ON**, Wrap Mode Repeat,
  Generate Mip Maps ON.
- Normal: Texture Type **Normal map**, sRGB OFF (Unity sets this for
  you when you pick Normal map), Wrap Mode Repeat, Generate Mip Maps ON.
- HeightRoughAO: Texture Type Default, **sRGB OFF**, Wrap Mode Repeat,
  Generate Mip Maps ON.
- All three: Android override, ASTC compression (6×6 is a good
  balance; 4×4 for best quality, 8×8 to save memory). Keep Max Size
  1024. Altspace's Builder flags Android textures over 2048 or
  uncompressed; these are 1024 and ASTC, so they sit well inside the
  Android texture budget.

## Quick apply

Prerequisites once: Unity 6000.3.21f1 with Android + Windows build
support installed, SideQuest Creator SDK 4.0.46 installed, and
Creator SDK > Setup > **Fix All** run once (Forward on Quest, Linear
colour space, SDK layers/tags).

1. Drag the shader and the three textures into your Unity project
   (for example `Assets/AltspaceShaders/TexturedGrassGround/`).
2. Set the import settings above, click Apply on each texture.
3. Right-click in the Project window: Create > Material. Name it
   `TexturedGrassGround`.
4. Select the material. At the top of the Inspector set Shader to
   `Altspace/Textured Grass Ground` — that exact name.
5. Drag each texture into its slot: Albedo, Normal, Packed
   Height/Rough/AO.
6. Drag the material onto your ground plane or terrain object.
   No UV unwrapping is needed — triplanar mapping uses world position.
7. Set Tile size: 3 means one texture tile covers 3 × 3 metres.
   Start at 3; 2 for close-up detail, 4–6 for large fields.
8. Pick a preset from the values table on the web page, or adjust
   the patch, dry and dirt controls to taste.
9. Optional: put blade grass (Altspace Grass & Foliage Wind) over the
   top. This ground is the textured base under the blades: opaque,
   writes depth, colour patches under the blade tint. Match the cloud
   settings (below) so the cloud shadows are intended to line up.
10. Upload: Creator SDK > Builder — sign in, drop the scene in,
    Re-check, clear the checks (especially Materials and VR shaders),
    build and upload, then check **both eyes** on the standalone
    Quest.

## Stereo — check both eyes

This is a hand-written URP shader, so the stereo / single-pass
instancing macros are written out in every pass
(`multi_compile_instancing`, `UNITY_VERTEX_INPUT_INSTANCE_ID`,
`UNITY_VERTEX_OUTPUT_STEREO`, `UNITY_SETUP_INSTANCE_ID`,
`UNITY_INITIALIZE_VERTEX_OUTPUT_STEREO`,
`UNITY_SETUP_STEREO_EYE_INDEX_POST_VERTEX`). A hand-written shader
missing them can render in one eye only, and flat-screen Play mode
may not reveal it. The headset check in step 10 is the real test.

## Cloud shadows

Moving soft cloud shadows are built into this shader. There is no
second object, pass or material to add. To pair with Altspace Grass &
Foliage Wind blade grass, set the same values on both materials:
Cloud scale 0.035, Cloud drift speed 1.6, Cloud shadow darkness
0.45, Cloud coverage 0.5, and Cloud drift direction here equal to
the blade shader's Wind direction (default 35 degrees). Keep Cloud
edge softness at 0.18. This ground shader's cloud formula is
documented in the Performance section; the blade shader file was not
re-audited alongside it, so the direction/sign convention is
unverified — if the shadows drift opposite ways in the headset, flip
Cloud drift direction by 180 degrees. Each player's own clock drives
the drift, so players do not see clouds in the same place.

## Cost notes (plain)

Triplanar samples each texture three times (top and two sides), so
this costs more than a plain UV ground. The expensive extras sit
behind keyword toggles: with a toggle off on a material, that code is
excluded from the variant that material uses. The exact-zero gates
in the Performance section are different — uniform branches whose
code stays compiled and is only skipped at those exact values.

- Parallax occlusion (POM): one extra height sample per step, top
  face only, fading out with distance. Lower POM steps or turn it
  off on large grounds.
- Anti-repeat blend: one extra albedo sample on the top face.
- Cloud shadows: procedural noise, no texture sample.
- Performance skip near-zero axes (`_PerfSkipAxes`, opt-in, off by
  default): see the Performance pass section below.

Patch, dry and dirt variation is procedural noise over the detailed
textures, so large grounds vary without a huge baked texture. No
half precision is used anywhere in the shader. Unity 6 / URP
performance is kept in: SRP Batcher material buffer, GPU instancing,
and the surface evaluated once for all lights (the VRChat Built-in
original re-evaluated it per lamp). No Scene Color or Scene Depth is
read — those are off on Quest. No lightmap/APV sample: match baked
worlds via scene ambient, Overall tint and the zone colours.

## Performance — gated options, audit counts and what changed

Sizes and SHA-256 of an earlier version of this package are listed
below for comparison if an earlier copy is to hand; those earlier
files are not included in this package. **No frame-time gain is
claimed** for any gated option. Unity compile, Altspace upload,
Quest frame time and both-eyes stereo remain unverified.

| Earlier file (for comparison) | Size (bytes) | SHA-256 |
|---|---:|---|
| `TexturedGrassGroundAltspaceURP.zip` | 5,646,051 | `107ccc702ba44a725c9c2445c6054d633ac3276aea0d6d52e592ede8f6d30bb8` |
| `TexturedGrassGroundAltspaceURP.shader` | 31,581 | `f45bd618c6cbb95dbbafdde3b5626627a98afffa7d2f60ba2e8e7f13a1a4eee8` |
| `GrassGround_Albedo_1K.png` | 1,850,098 | `8205f67a53e057a959fb9048527aa8be67c2b27ce844330baddef46f0c24e276` |
| `GrassGround_Normal_1K.png` | 2,272,801 | `87347d72b58757a56a6c7257ab253ede3ca46c3d740d2ec64c99d60f18bfe745` |
| `GrassGround_HeightRoughAO_1K.png` | 1,512,327 | `a4754c97b876b2a6d19d1ee7cacb0a33966aeb12725c5f2d901781220c7063e1` |
| `README.md` | 6,567 | `f9b43b5dd2f42a2e10124f1231499328e67a51a7cd9a3678f1823081d92a7bca` |

Current shader: 40,195 bytes, SHA-256
`1ae578e7d0c011b30300314be7a9b20fcf03b8e6987178cb97ef269ccdc6602c`.
The three textures are byte-identical to the earlier version (hashes
above, unchanged). Current README and zip sizes/hashes are on the web
page download table (a file cannot contain its own final hash).

### Audit counts (from the code, per fragment, UniversalForward)

- Triplanar: albedo, packed and normal are each sampled on 3 axes
  (top Y, side X, side Z) = **9 taps**. On flat ground the side
  weights are near zero (exactly 0 for a straight-up normal) but
  all 9 taps still run in the default variant — that is the triplanar
  multiplier versus 3 taps for a plain UV ground.
- Anti-repeat (keyword on by default): **+1** rotated top albedo
  tap and one fbm2 (8 hash calls).
- POM (keyword on by default, top projection only): 1 initial
  height tap plus up to `_POMSteps` more, all explicit LOD 0
  (`SAMPLE_TEXTURE2D_LOD`), early break when the layer passes the
  height. Default 12 steps = **up to 13 taps**; worst case 24
  steps = **up to 25 taps**. LOD 0 means no mip filtering inside
  the march (full-resolution height, possible shimmer/bandwidth
  cost), but also no derivative requirement inside the loop; the
  distance/slope fade gate (`detailFade * |normal.y| > 0.001`,
  depth > 0.0001) skips it entirely beyond the detail fade
  distance.
- Defaults total: 9 + 1 + up to 13 = **up to 23 explicit texture
  taps**, plus 1 reflection-probe call
  (`GlossyEnvironmentReflection`, explicit roughness LOD; internal
  blending/box/atlas taps are URP's, not counted here) and the
  main-light shadow lookup inside `GetMainLight` (PCF taps are
  URP's). Worst case (24 POM steps): **up to 35 taps** + probe +
  shadow. All toggles off: 9 taps + probe + shadow.
- Procedural noise: one `vnoise` = 4 `hash21` calls, `fbm2` = 8,
  `fbm3` = 12. Three grass zones = 2 x fbm3 = 24 hashes
  (`_PatchScale`, and `_PatchScale * 0.61` offset; contrast remaps
  0.5-2.2, blend is the smoothstep width). Dry = fbm3 = 12
  (`_DryScale`), dirt = fbm3 + fbm2 detail = 20 (`_DirtScale`,
  height bias shifts the field). Anti-repeat blend = fbm2 = 8,
  cloud = fbm2 = 8. Defaults total **72 hash calls** per fragment;
  anti-repeat and cloud off = 56.
- Cloud shadows: same `hash21`/`vnoise`/`fbm2` and formula as
  documented for Altspace Grass & Foliage Wind —
  `p = worldXZ * scale - direction * (time * speed * scale)`,
  threshold `1 - coverage`, smoothstep over ±softness, multiply by
  `1 - cover * darkness`. Alignment needs matching scale, speed,
  coverage, darkness, direction = blade wind direction, softness
  0.18. The blade shader file was not re-audited alongside this
  one, so the direction/sign convention is unverified.
- Lighting/passes actually present: 3 passes declared —
  UniversalForward, ShadowCaster, DepthOnly (DepthOnly only runs
  when a depth texture/prepass is requested; Quest opaque/depth
  screen textures are off and this shader never reads Scene Color
  or Scene Depth). Forward: SH ambient (`SampleSH`), main light
  with realtime shadow coordinate, additional-lights loop (no
  additional-light shadow keyword, so no per-lamp shadow taps in
  this shader), matte GGX specular per light, fresnel probe term,
  fog. Surface evaluated once for all lights. No lightmap/APV.
- Opaque (`RenderType=Opaque`, `Queue=Geometry`, no Blend state,
  ZWrite On, Cull Back, no alpha test; fog via `multi_compile_fog`
  and `MixFog` in the forward pass only; additional lights receive
  no shadow taps in this shader): ground usually fills much of both eyes, so fragment cost
  is paid per eye even with single-pass instancing; early-z helps
  only where closer opaque geometry already wrote depth.
- Branches/derivatives: POM loop and per-axis skip (below) are
  per-pixel; the 9 triplanar + anti-repeat taps use implicit
  derivatives in uniform flow in the default variant. Packed map
  is R=Height, G=Roughness, B=AO — explicitly **not ORM**,
  metalness always 0.
- Texture memory (arithmetic, not measured): 3 x 1024x1024. ASTC
  6x6 is about 0.45 MiB each, about 0.59 MiB with mips, about
  1.8 MiB for all three. ASTC 4x4 about 1.33 MiB each with mips
  (about 4 MiB total); 8x8 about 0.33 MiB each (about 1 MiB
  total). PNG download sizes are not GPU sizes. Import: albedo
  sRGB on, normal as Normal map, packed sRGB off, all Repeat +
  mips, Android ASTC, max 1024.
- Bake vs procedural / triplanar vs UV: unchanged — procedural
  patch/dry/dirt/cloud maths over a small detailed tile (any
  ground size, slider colours, per-pixel noise cost) instead of
  one baked texture per ground; triplanar world projection (no
  unwrap, no slope stretch, 3x taps) instead of UV (cheapest,
  stretches on slopes, needs unwrapping).

### What was applied

Output-identical exact-zero/early-out gates. These are **uniform
branches, not keywords**: the code stays compiled, nothing is
excluded from the variant, and they save nothing at the defaults —
they only skip work at those exact values. Keyword toggles are the
separate list: `_UsePOM` (`_POM_ON`), `_UseAntiRepeat`
(`_ANTI_REPEAT_ON`), `_UseCloudShadow` (`_CLOUD_SHADOW_ON`) and
`_PerfSkipAxes` (`_PERF_SKIP_AXES`), each stored on the material.

- Patch noise skipped at `_PatchColorStrength` 0 (24 hashes).
- Dry noise skipped below `_DryAmount` 0.001, dirt noise below
  `_DirtAmount` 0.001 (the existing `step()` made those masks
  exactly 0 there).
- Anti-repeat sample + noise skipped at `_AntiRepeat` 0 (uniform
  branch, implicit derivatives stay valid).
- Cloud noise skipped at `_CloudDarkness` 0.
- Back-facing light (`ndl` 0) returns before the GGX maths;
  reflection probe skipped at roughness exactly 1, where its
  `(1 - roughness)^2` factor is exactly 0.

Quality-changing, opt-in, **off by default**:

- New `_PerfSkipAxes` toggle (keyword `_PERF_SKIP_AXES`), appended
  after the original 36 properties (37 in total) — all 36 original
  properties/ranges/defaults, the 6 presets, routes and textures
  are preserved, and existing toggles were not renamed or
  keyword-converted, so saved materials keep working. A material
  saved before this property existed loads with it off; turning it
  on stores the keyword on that material. When on,
  triplanar axes whose normalised weight is below 0.001 are not
  sampled and the remaining weights are renormalised; anti-repeat
  is also skipped when the top axis is dropped. On flat ground
  that is 4 taps (top albedo + anti-repeat + packed + normal)
  instead of 10 before POM. Look change: slope blend boundaries
  and the normal blend shift very slightly where an axis crosses
  the threshold. Derivative correctness was checked from the code,
  not assumed from the VRChat version: gradients for every axis
  (and the rotated anti-repeat UV) are computed before the
  per-pixel branch and kept axes use `SAMPLE_TEXTURE2D_GRAD`, so
  mip selection stays correct in URP. The web preview mirrors
  which axes are dropped, but WebGL1 has no explicit-gradient
  sampling here, so preview mip selection on slopes may differ
  slightly from Unity. No half precision was added; existing full
  float precision is preserved. SRP Batcher CBUFFER (now including
  `_PerfSkipAxes`, identical in all three passes), stereo macros
  in every pass, and the Unity 6/URP structure are unchanged.

## Bake-down (optional, manual — no bake script in this package)

This package contains no bake script or editor tool. Baking the
finished look into textures for one specific ground is a manual or
external-tool job (for example Blender), and no frame-time gain is
claimed for it — measure the same scene on a standalone Quest before
and after if frame time is the reason.

1. Freeze the look first: duplicate the material and ground, set the
   final zone/dry/dirt/tile values, and turn cloud shadows off for
   the bake unless a fixed cloud shadow is wanted in the texture —
   baked cloud cannot move or align with blade grass.
2. UV-unwrap the ground with unique, non-overlapping UVs. The
   triplanar world projection is frozen at the ground's current
   position, scale and rotation; moving or reshaping the ground
   afterwards breaks the baked alignment, and the bake only fits
   that one ground.
3. Bake three maps: albedo (zones, dry, dirt and tint over the
   detail), a tangent-space normal map (the triplanar-blended
   result), and the packed height/roughness/AO data. For URP Lit,
   repack: roughness becomes smoothness (1 − roughness) in the
   metallic/smoothness map with metalness 0, AO goes in the
   occlusion map, and height can go in Lit's height map — Lit
   parallax is not this shader's POM. The packed R=Height,
   G=Roughness, B=AO layout is not an ORM map and Lit does not read
   it directly.
4. Choose resolution from ground size and texel density, with UV
   padding/dilation for mip bleeding. Import albedo sRGB ON, normal
   as Normal map, data maps sRGB OFF, mip maps ON, Android ASTC
   (6×6 as the starting point) with a Max Size that fits the
   Altspace Android budget. Memory grows fast: one 2048×2048 ASTC
   6×6 map is about 2.4 MiB with mips by arithmetic, so three such
   maps are roughly 7 MiB against about 1.8 MiB for the three
   bundled 1K maps.
5. Make a URP Lit material (opaque), assign the baked maps, set
   tiling to 1, and check seams, slopes and both eyes in the
   headset. Keep the procedural material as the fallback copy.

Lost by baking: live zone/dry/dirt sliders, moving cloud shadows
and blade alignment, this shader's POM and detail fade, anti-repeat,
presets, and the freedom to reshape the ground without re-baking.
Triplanar versus UV stays as documented: triplanar costs 3× the
texture taps and needs no unwrap; a baked UV ground samples each map
once but is fixed to one unwrapped ground.

## Presets (Inspector values)

The web page sliders only change the preview; they do not change
these files. The list below is partial highlights only. Full values
for every preset are in the table on the web page: set the listed
values and reset everything not listed to its default (that is what
the preview presets do, including resetting every toggle, with
`_PerfSkipAxes` off).

- Lush Meadow (default): Tile 3, Patch strength 0.65, Patch scale
  0.08, Contrast 0.55, Dry 0.25, Dirt 0.30, Cloud darkness 0.45.
- Dry Summer: Dry 0.55, Dirt 0.35, Grass B lighter/yellower,
  Cloud darkness 0.35.
- Worn Ground: Dirt 0.55, Dirt scale 0.10, Dry 0.35, Tile 2.5.
- Deep Woodland: Grass A/C darker, Patch scale 0.05, Dirt 0.40,
  Cloud darkness 0.55, Coverage 0.6.
- Spring Bright: Grass A/B brighter and yellower, Dry 0.10,
  Dirt 0.15, Patch contrast 0.4.
- Overcast: Cloud darkness 0.6, Coverage 0.75, Speed 1.0,
  Patch strength 0.5.
