# Grass & Foliage Wind Shader — Quest / VRChat

Shader 16 in the Quest Shaders set. Untextured grass blades, **one triangle each** (3 vertices: root pair + tip),
moving in the wind, with drifting cloud shadows projected across the whole
plain. Unity **2022.3.22f1**, **Built-in Render Pipeline**, **VRChat Worlds
SDK 3.10.6**, standalone Quest.
Not drop-in URP/HDRP. No GrabPass, no depth texture, no tessellation, no
alpha test, no blade texture.

Files:

- `GrassFoliageWindQuest.shader` — shader name in Unity: **Quest/Grass Foliage Wind**
- `GrassPatchGenerator.cs` — editor tool that builds grass patch meshes
  (must live under `Assets/Editor/`)

Unity compilation and standalone Quest frame time are **unverified** — this
has not been compiled in Unity or run on a headset yet. The web preview is a
WebGL approximation (same gust/flutter/gradient/procedural-cloud formulae;
fixed preview lighting, fog, sky and ground; preview Grass density starts at
0.125 while the Unity material default is 1 — translate by blade count). The
web page is the full step-by-step version; this file is setup notes and
background.

## Why this is cheap on Quest (the "particle system" question)

Grass fields like this are usually **not** a Unity Particle System. A Unity Particle System simulates every particle on the CPU each
frame (or in a compute job) and rebuilds a billboard mesh — that is real CPU
cost for tens of thousands of blades, and billboards always face you, which
grass should not do.

The efficient trick — and what this shader does — is to treat blades **like
particles but bake them into one static merged mesh**: thousands of little
triangles in a single mesh, one material, **one draw call per chunk** (one per patch at default counts; over 21,845 blades splits into chunks), and
**all motion in the vertex shader** — the wind effect is entirely vertex
displacement of the single-triangle blades: root vertices anchored
(weight 0), tip vertex displaced most (weight 1), gusts and flutter being
that same tip displacement varying across the field and per blade. No
bones, no CPU update. The CPU does nothing per blade, ever. The GPU vertex cost is
3 vertices / 1 triangle per blade — the cheapest blade there is; the fragment cost is a flat colour gradient — no
texture fetch, no alpha test, no transparency sorting. That is why untextured
triangle grass is one of the cheapest things you can put on a Quest.

Honest comparison:

| Approach | CPU cost | Draw calls | Look |
|---|---|---|---|
| Merged triangle mesh (this) | zero per blade | 1 per chunk | blades keep their orientation, tip sway in wind |
| Unity Particle System | simulates every blade every frame | 1, but mesh rebuilt per frame | billboards face camera, reads wrong up close |
| Alpha-tested textured cards | zero | 1 per patch if merged | leaf detail, but alpha-test overdraw is expensive on Quest tile GPUs |
| GPU instancing (per-blade instances) | low | 1 | flexible, but instance data + setup complexity; merged mesh is simpler for static fields (no speed advantage either way is claimed here — unmeasured) |

## Grass density — baked maximum, live thinning (read this first)

**The maximum number of blades is baked into the mesh when it is generated.
The material's Grass density slider can only thin blades below that maximum
live — it cannot add blades beyond what was generated. To go denser than
your current mesh, regenerate the patch / ring set with a higher generator
density.**

- Generator: continuous density sliders (patch 500–400,000 blades; near ring
  up to 300,000; mid/far rings up to 240,000 each — near ring highest). The
  5k/15k/40k/80k/150k/300k buttons are just shortcuts. Generate at the
  densest you might want.
- **Radial density falloff (ring set):** blades are thicker in the rings
  closer to you and less prevalent toward the edges. Inside each ring,
  density per m² falls from **1.8× the ring average at its inner
  edge to 0.2× at its outer edge**, eased so the slope flattens to zero
  at both edges (generator **Radial density falloff** slider, default 1;
  0 = uniform inside each ring). Blade **size** likewise grows
  continuously with radius — ×1 at the centre, ~×1.2 at 12 m, ×1.7
  around 20 m, ~×1.9 at 30 m, ×2.8 at the far edge — instead of stepping
  per ring; stepping ×1 → ×1.7 → ×2.8 at the boundaries tripled blade
  area there and drew a visible gradient ring at dense settings even
  though counts per m² matched. The ring counts are
  allocated the same way — defaults 19k near / 12k mid / 3k far (far ring
  30–50 m; it was 8k ending at 70 m, and the horizon has been laid off
  while near/mid are unchanged) are about 42 / 5.1 / 0.60 blades per m²
  on average, roughly 76/m² at the centre thinning to about 0.12/m² at
  the 50 m far edge — and because the falloff meets at the boundaries
  (about 8.4/m² just inside 12 m vs 9.1/m² just outside; about 1.0 vs
  1.1 at 30 m), and with the continuous size curve no ring edge shows.
  Square patches
  stay uniform on purpose so tiled patches have no sparse-edge seams.
- **Plain Quest warning:** the top of those ranges is an option, not a
  recommendation. A 400,000-blade patch is 400,000 triangles in 19
  chunks/draw calls; maxing all three rings is 780,000 blades /
  780,000 triangles in 44 sector chunks/draw calls.
  Either is still heavy and will likely miss Quest frame rate in a real world. The defaults (15k patch;
  19k/12k/3k rings) are the Quest starting point — go above them knowingly
  and judge by frame time on the headset. The generator window shows the
  same warning when you push counts high.
- Material: **Grass density** 0–1, default 1 = every baked blade. Each blade
  has a stable hash from its per-blade randoms (vertex colour G/B); blades
  above the slider value collapse to the ground, so thinning is even across
  the field and stable frame to frame.
- Cost honesty: thinned blades are still in the mesh and still submitted, so
  thinning saves fill rate and most per-vertex maths (collapsed blades
  early-out) but does not cut submitted vertices. Regenerating at a lower
  count is the only way to actually cut that cost.
- Density thinning is disabled in foliage sway mode, and needs per-blade
  G/B randoms (the generator writes them; FBX meshes must paint them or
  thinning is all-or-nothing).

## Memory and optimisation — honest numbers

**Is it RAM-intensive? At sensible densities, no. At the top of the
density sliders, yes — and frame rate dies long before RAM does.** Each
blade is **one triangle: 3 vertices** (root pair + tip, nothing else).
That is the cheapest blade there is in memory and vertex cost. The
trade-off, plainly: with no mid joint the blade cannot curve — wind
displaces the tip and the whole straight triangle leans/pivots from its
root, so motion reads as **tip sway rather than a curved blade**. The root
vertices stay planted and dark, the tip moves and is bright, and the
gradient interpolates across the single triangle.
Uncompressed Unity mesh data per blade, after attribute packing, is
roughly: positions 36 B + tangents 48 B (right vector + signed
half-width) + vertex colour 12 B + 16-bit indices 6 B ≈ **102 bytes per
blade** — no normals and no UVs are stored at all (lighting is up-vector
+ cloud shadow, gradient is vertex colour), Unity overhead and world download size are on top; Route E adds one UV
channel, ≈126 bytes/blade.

| Blades | Mesh memory | Triangles | Draw calls |
|---|---|---|---|
| 15,000 (default patch) | ≈1.5 MB | 15k | 1 |
| 34,000 (default LOD ring plain) | ≈3.5 MB | 34k | 28 sector chunks |
| 40,000 (hero patch) | ≈4.1 MB | 40k | 2 |
| 80,000 | ≈8.2 MB | 80k | 4 |
| 135,000 (web preview maximum, small phones) | ≈13.8 MB | 135k | — |
| 270,000 (web preview maximum, desktop) | ≈27.5 MB | 270k | — |
| 400,000 (patch slider maximum) | ≈40.8 MB | 400k | 19 |
| 780,000 (all rings maxed) | ≈79.6 MB | 780k | 44 sector chunks |

(Draw calls = sector/cell chunks, each at most 21,845 blades, keeping indices 16-bit. Rings split into angular sectors — near 8, mid 12, far 8 — so grass behind the camera is culled whole instead of drawing the full disc: 28 draw calls instead of 3, roughly half visible at once, in exchange for not vertex-shading grass behind you in both eyes. Generated meshes are non-readable, so no CPU copy sits in RAM; bounds are padded for wind displacement. Never tick Batching Static on chunks — it merges them back together and throws the culling away.)

The default plain's ~3.5 MB is modest next to textures and avatars; the
real cost at density is **vertex processing and fill rate every frame**,
not RAM. Baked mesh memory does not shrink when you thin with the material
density slider — only regenerating at a lower count cuts memory.

Optimisations used:

- **One merged static mesh per chunk** — 1 draw call per chunk, no
  per-blade objects, zero per-blade CPU update; all wind/gust/flutter
  motion is vertex displacement in the vertex shader (tip most, roots anchored).
- **Minimal blade geometry** — one triangle per blade (3 vertices),
  untextured: no blade texture fetch, gradient from interpolated vertex
  colour (free). Cheapest possible blade; cost is no mid-blade bend.
- **No alpha test, no transparency** — no cutout overdraw or sorting,
  which is what usually kills grass on Quest tile GPUs.
- **LOD rings + radial density falloff + distance fade** — dense small
  blades near, sparse big clumps far, density per m² also falls
  inside each ring (1.8× ring average at the inner edge to 0.2×
  at the outer edge at falloff 1, eased flat at the edges) and blade
  size grows continuously with radius instead of stepping per ring, so
  the plain is thickest where the
  player stands and thins toward the horizon with no visible ring
  boundary; hash-thinning/shrinking into ground colour; no LOD pop. Same
  total triangle budget, spent where it is seen.
- **Hash thinning** — material density slider collapses a stable
  hash-chosen fraction live (saves fill; vertex cost remains).
- **Attribute packing** — flat-route generated meshes store only position,
  tangent (right vector + signed half-width) and vertex colour: no normals,
  no UVs. Route E adds one UV channel (uv.x = root height). Foliage/UV.y
  routes use your own meshes, which keep their UVs.
- **16-bit indices in spatial chunks** — blades spatially sorted, split
  into chunks of at most 21,845 blades (65,535 vertices): half the index
  memory, tight per-chunk bounds for frustum/occlusion culling. Extra
  draw calls at extreme density are the price (generator shows count).
- **Colour in the vertex shader, near-empty fragment shader** — root/tip
  colours (variation, hue, lighting, cloud, backlight, baked tint)
  computed once per vertex, passed as packed half varyings; fragment
  only mixes them through the gradient curve. Collapsed blades
  early-out before gust/cloud/colour maths, roots skip gust/flutter,
  gusts are analytic sine bands, hue-shift trig skipped at zero, no
  per-fragment normalize/noise/discard. The half-precision declarations for
  most uniforms/varyings predate the optimisation pass and are unchanged; no
  half precision was added and no gain is claimed for it.
- **Variant hygiene** — no `multi_compile_fwdbase` (lightmap/probe
  variant sets never read), `shader_feature_local` modes, no FallBack
  Diffuse (needs normals/UVs these meshes do not store). Fog,
  instancing and single-pass-instanced stereo stay.
- **Baked tint** — per-blade light/shadow tint in vertex colour A at
  scatter time (slope shading on the mesh route). Point/spot lights,
  lightmaps and light probes do NOT affect this grass; ambient +
  main directional + cloud shadow + baked tint only. Casts/receives
  no realtime shadows (generator sets both Off, probes Off,
  Occludee Static only).
- **Distance width-shrink** — blades narrow to 40% width across the
  distance fade: less shimmer and pixel coverage at range.
- **Far field impostor** — beyond the far ring, ground colour only (plus
  cloud shadow only if your ground material projects it — not included),
  no blades, to the horizon.
- **Sector/cell frustum culling** — ring sectors (8/12/8) and 8 m
  mesh-scatter cells culled whole when behind/outside the camera;
  bounds padded (1 m default) so wind-blown tips do not pop.
- **Cloud shadows in world XZ** — procedural noise or one
  trilinear-filtered texture projection; no shadow map, grass casts no
  shadows.

Not used, and why — no, this is not "every known technique":

- **Compute-shader GPU instancing / indirect draw** (the cutting-edge
  route in native engines): not available to VRChat worlds on Quest
  Built-in RP — no compute shaders in world content, and Udon cannot
  issue indirect instanced draws. Merged meshes are the practical
  equivalent here.
- **Geometry / tessellation shaders**: not supported for VRChat Quest
  content (and a poor fit for Quest GPUs regardless).
- **Per-blade CPU particles** (Unity Particle System): simulates and
  rebuilds every blade on CPU each frame — strictly worse.
- **Per-blade GPU occlusion culling**: needs compute/indirect draw;
  per-chunk culling is the available granularity.
- **Per-blade GPU instancing via scripts**: possible in plain Unity, but
  in VRChat it means Udon-driven instancing with setup complexity and no
  speed win over a merged static field.

Honest summary: within what VRChat Quest Built-in RP allows, merged
untextured blades + vertex-shader wind + ring LOD is close to the cheapest
grass there is. The limits are the platform's (no compute/indirect), the
single-triangle blade (cheapest in memory and vertex cost; the cost is
tip sway instead of a curved bend), and fill rate at high density — hence
warnings on the high slider values, not promises.

## Performance — optimisation findings (17 Dec 2026)

Findings first: **the default look is unchanged, no controls were added
or removed, and no frame-rate gain is claimed.** Unity 2022.3.22f1
compilation and standalone Quest frame time remain **unverified**, and
the baseline check is still pending — judge the default look first; any
visible difference from the baseline is a defect in this pass.

Snapshot taken before this pass (baseline v14): `index.html` 131,304
bytes, SHA-256
`694523c57e83090ff6fb889b9e49bcfbac15b4320ef739e4a674a4725f7cf9f6`;
`GrassFoliageWindQuest.shader` 21,572 bytes, SHA-256
`731493f29f364c4f591e5296bcb8eeb7bd26ad374a6310b817ed6b1aabd16260`;
`GrassPatchGenerator.cs` 45,449 bytes, SHA-256
`e9311e28279b65877300adc210f8c94635f757b1b3b0c4aadb704773fb6c7ffa`;
`README.md` 37,521 bytes, SHA-256
`d412e5d32c77ef79c2f1d0e4d63016c465f454ce69e1c9470cce863b954762df`.
A copy of all four was saved before editing. The Properties block is
byte-identical after the pass — same 32 properties, ranges and defaults,
so saved materials keep their values — and no keyword was added,
removed or converted. `GrassPatchGenerator.cs` is unchanged, so meshes
generated before this pass stay compatible; it remains editor-only C#
for an `Editor` folder under Assets (e.g. `Assets/Editor/`), not part of a
built world.

Where the cost is (counted from the code, not measured): grass cost is
**vertex-bound, not fragment-bound**. One blade is one triangle, but
that is 3 vertices, each running the vertex shader per eye (a full
mirror renders them again). The two root corners and the tip each
recompute the same per-blade work — density/size hashes, cloud shadow,
lighting, colour variation, backlight — because a vertex shader cannot
share results between corners; that duplication is inherent to merged
triangle grass and was not removed. The heaviest per-vertex item at
defaults is the procedural cloud shadow: two value-noise octaves, 8
hash evaluations per vertex, 24 per blade per eye. Next are the gust
sines (tip only; roots skip wind), the backlight normalize (every
vertex), and the three variation hashes. The fragment shader is
near-empty by design: it mixes two packed vertex colours through the
gradient curve and applies fog — no texture sample in grass mode, no
discard, no normalize. Overdraw is bounded by opacity (no alpha test
or blending), the distance width-shrink, and sector culling; coverage
still grows with blade width and density, which is why the density
warnings exist. Ring defaults (19k/12k/3k blades, 28 sector chunks,
roughly half visible) and the Quest budgets in this file are unchanged.

What changed — output-identical only:

- **UV varying only in foliage mode.** Grass mode no longer declares or
  interpolates a UV varying nothing read: one fewer interpolator per
  fragment at the default look. Foliage mode is untouched.
- **Exact-zero gates.** Cloud shadow darkness 0 returns 1 without the
  noise/texture work; backlight 0 skips the normalize; flutter 0 skips
  its sine; gust amount 0 skips both gust sines; wind strength 0 with
  flutter 0 skips displacement; colour variation 0 and each
  size/height/thickness variation 0 skip their hash/multiplier work.
  Each gate only skips work whose contribution was multiplied by
  exactly 0, so the output is identical at every setting.
- **Density 1 skips the density hash** (every hash in [0,1) passes at
  density 1; the distance-fade keep test still runs), foliage mode
  with procedural cloud skips the unused camera-distance sqrt, and the
  wind-direction trig is skipped when wind, flutter and cloud are all
  exactly off. The perpendicular wind vector is computed once and
  reused instead of twice.
- **No half precision was added** and existing precision is untouched;
  the historical research suggestion to move more maths to half is
  superseded — any future precision change would be instance-specific
  and opt-in only, never a blanket conversion.

What deliberately did not change: blade triangle count, ring radii and
counts, sector counts (8/12/8), 16-bit chunk split, non-readable
meshes, padded bounds, Cast/Receive Shadows Off, probes Off, Occludee
Static only (never Batching Static, never Occluder), variant hygiene
(no `multi_compile_fwdbase`, `shader_feature_local` modes, `FallBack
Off` — a compile error shows as pink grass plus a Console error rather
than a silent Diffuse fallback these meshes cannot support), cloud
octave count, and every default. The existing opt-in trade-offs remain
the levers, all defaulting to the current look: lower generator density
(the only way to cut submitted vertices), material Grass density
thinning (saves fill, not vertices), Cloud source Texture (one
trilinear sample instead of 8 hashes, at the cost of a texture),
cloud darkness 0, gust/flutter/backlight/variation at 0, tighter
distance fade, and excluding grass from mirror Reflect Layers.

Baseline check (tick these off on the page): import the shader in
Unity 2022.3.22f1 and confirm no Console errors; generate the default
ring plain and confirm 34,000 blades in 28 chunks; compare the default
look against the baseline (gusts, cloud shadows, gradient, backlight);
set cloud darkness, backlight, flutter, gust amount and each variation
to exactly 0 in turn and confirm each feature fully disappears with no
other change; set Grass density below 1 and back to 1 and confirm the
same blades return; then measure frame time on Quest in a representative world
with avatars present before raising density.

## Random blade size, height and thickness

Blades are randomised per blade so the field does not look uniform:

- Generator (baked in): height spread from Min/Max blade height, narrowed
  by **Baked random height variation** (0 = all mean height, 1 = full
  spread); thickness spread up to 0.7×–1.3× via **Baked random thickness
  variation** (0 = uniform thickness).
- Material (live, no regeneration): **Random size variation** (default
  0.3, scales height + thickness together), **Random height variation**
  (default 0.55) and **Random thickness variation** (default 0.55), driven
  by per-blade hashes of vertex colour G/B, multiplying the baked sizes.
  Defaults already break uniformity; 0 on all three shows baked sizes
  exactly. Thickness variation needs generator-style tangent data;
  height/size variation need per-blade G/B randoms, otherwise every blade
  gets the same hash value and scales uniformly.

## Cloud shadows — the trilinear cloud texture technique

A soft cloud pattern is projected straight down in **world XZ** over the
whole field and scrolled along the wind direction, darkening grass (and, if
you put the same maths on your ground material, the ground) as cloud shadows
drift over the plain. Two sources, chosen by **Cloud source**:

- **Procedural** (default): value-noise fbm computed in the shader. No texture
  needed, nothing to import.
- **Texture**: your own soft greyscale cloud/noise texture sampled in world
  XZ (the shader reads its red channel). Set the texture to **Wrap Mode:
  Repeat**, **Generate Mip Maps: ON**, **Filter Mode: Trilinear**,
  **sRGB (Color Texture): OFF** (data, not colour), **Compression:
  None**, **Max Size: 512** — the
  shader picks a mip level from camera distance and trilinear filtering
  blends between mips, which keeps the projected cloud soft and reduces
  shimmer at grazing angles across a big plain. **Cloud coverage** raises the cloud threshold so more of the plain falls
  under shadow (higher = more shadow; not a literal percentage of area).
  That world-XZ projected, trilinear-filtered texture is the technique the
  Texture source implements.

**Alignment with ground or wheat:** this download contains no ground or
wheat material, so cloud shadows exist only on surfaces using this shader.
They line up across grass, ground and wheat only if every material computes
the same projection from world XZ — same wind direction, cloud scale, drift
speed, coverage and darkness, the same procedural noise function (or the
same cloud texture, red channel, with equivalent filtering/mip choice), and
the same time phase. Copying slider values into a different noise/formula
gives similar-looking shadows that do not align. Gusts and cloud drift run
off each client's own clock, so alignment is per-client, not synced between
players.

**Baked vs procedural:** blade geometry, density maximum and per-blade tint
are baked into the mesh at generation (fixed until regenerated); wind, gusts
and procedural cloud shadow are computed in the vertex shader every frame,
and the texture cloud source replaces that noise maths with one vertex
texture sample. No frame-time advantage for either cloud source is claimed.

## How you apply this grass — read first

**You do NOT drag the grass material onto a Unity Plane.** A plane has no
blades in it, so you would just get a flat green plane. The blades are
geometry, and something has to create that geometry:

- **Generator routes:** the **Grass Patch Generator creates the blade
  mesh for you** — a patch, or the LOD ring set — scattered over the area
  you choose. The grass material goes on **that generated mesh**.
  Underneath it you put a **separate ground plane/mesh with your normal
  ground material** — just the soil/ground colour between and beyond
  the blades.
- **FBX route:** the grass material goes on **your own
  scattered-triangle mesh** that you modelled and exported.
- **Foliage route:** the material goes on an **existing leaf/bush mesh**
  with vertex colours painted as sway weight.

So: **generator (or your mesh) makes the blades → grass material on the
blades → ordinary ground underneath.**

## Common prerequisites — do once

1. Open your VRChat world project in **Unity 2022.3.22f1** (Built-in RP, the
   VRChat Worlds SDK template).
2. Download `GrassFoliageWindQuest.shader` and `GrassPatchGenerator.cs`.
3. Drag `GrassFoliageWindQuest.shader` into your **Assets** folder.
4. Create an **Editor** folder inside Assets if you do not have one
   (right-click Assets → Create → Folder, name it exactly `Editor`), and drag
   `GrassPatchGenerator.cs` into it. Editor scripts outside an Editor folder
   break VRChat world builds.
5. Check the Console shows no red errors from these files.
6. Right-click in Project → Create → Material, name it `GrassField`.
7. Select the material, set Shader dropdown to **Quest → Grass Foliage Wind**.
8. Leave properties at defaults for now. Pick one route.

## Route A — Grass plain to the horizon (LOD ring set, recommended)

1. Menu **Quest → Grass Patch Generator**. This is what creates the
   grass: **you do not select a Plane and put the material on it** — the
   generator builds a mesh of one-triangle blades (the LOD rings) over
   the area, the grass material goes on that generated blade mesh, and a
   separate ground plane underneath (step 6) uses your normal ground
   material.
2. Drag your `GrassField` material into the generator's
   **Grass material** slot.
3. Leave the LOD ring defaults: near **12 m / 19,000**, mid
   **30 m / 12,000**, far **50 m / 3,000**, and **Radial density falloff
   1**. The generator window order is Shared blade settings, then Route B,
   then Route A further down. Also leave the shared blade sliders at the
   top at their defaults (Min blade height 0.35 m, Max blade height
   0.75 m, Blade width at root 0.06 m) — they set the ring blade size too, scaled up continuously with distance from the centre — ×1 at the centre to ×2.8 at the far edge, no size step at a ring boundary (thickest near the centre, thinning toward each ring edge; 0 =
   uniform inside each ring). **These ring density sliders
   set the maximum blades baked into each ring; the material Grass
   density slider only thins below that maximum live and cannot add
   beyond it — raise the counts here and regenerate to go denser.**
   Ring sliders go to 300,000 / 240,000 / 240,000; anywhere near those
   maxima (780,000 blades = 780,000 triangles, 44 sector chunks/draw calls)
   will likely miss Quest frame rate. Material slot: **Grass material
   (Quest/Grass Foliage Wind)** in Shared blade settings; leave **Save mesh
   as asset in Assets/GrassPatches** ticked.
4. Click **Generate LOD ring set (plain to horizon)**. A
   `GrassPlain_LODRings` object appears with three ring objects under it,
   each holding its sector chunk objects (8 near / 12 mid / 8 far —
   correct; do not merge them, do not tick Batching Static). Mesh
   assets are saved in `Assets/GrassPatches`. Bright pink blades mean
   the material slot was empty or the shader has a compile error — check
   the Console, then fill the slot and regenerate, or expand each ring,
   select that ring's chunk objects, and drag `GrassField` onto the
   selection (repeat per ring).
5. Move `GrassPlain_LODRings` so its origin is where the player mostly
   stands and its Y is at ground level.
6. Add the ground underneath: **GameObject → 3D Object → Plane**, Position
   at the grass origin (Y at ground level), Scale X/Z **20** (a Unity Plane
   is 10 m across, so scale 20 = 200 m), with **your normal ground material**
   coloured like the root colour — not the grass material. A plain ground
   material will not show the moving cloud shadows (they are in the grass
   shader); beyond the far ring you get ground colour unless the ground
   material implements the same world-XZ cloud projection with matching
   settings and noise/texture, which is not included (see Cloud shadows).
7. Select `GrassField` and check **Distance fade start 40**, **end 60**
   (the material defaults).
8. Press Play. Material **Grass density** (default 1) thins below the
   generated maximum live; it cannot go denser than step 3 generated.
   Tune Wind strength / Gust amount first, then Cloud darkness and the
   random variation sliders. Preview presets are preview-only; copy slider
   values by hand except Grass density (translate by blade count).
9. If it still runs badly on Quest: regenerate with far ring
   **1,500 / 40 m**, mid **7,000**, near **13,000**, fade start/end
   **32 / 48**. Pull LOD in first.

## Route B — Single grass patch / tiled patches

1. Menu **Quest → Grass Patch Generator**. This is what creates the
   grass: **you do not select a Plane and put the material on it** — the
   generator builds the blade mesh over the area, the grass material
   goes on that generated mesh, and a separate ground plane underneath
   uses your normal ground material.
2. Patch size 10 m, set the **Grass density — max blades baked in** slider
   (continuous, 500–400,000). **15,000** is the sensible Quest default
   (45,000 vertices, 15,000 triangles — one per blade — 1 draw call). **This slider sets the
   maximum blades baked into the mesh; the material Grass density slider
   only thins below that maximum live and cannot add beyond it — to go
   denser than the generated patch, raise this count and regenerate.**
   **Baked random height / thickness variation** are in Shared blade
   settings at the top (0 = uniform, 1 = full spread; defaults 1). Patches scatter uniformly (no radial falloff) so
   tiled patches have no sparse-edge seams; the falloff is a ring-set
   feature.
3. Drag your `GrassField` material into the generator's material slot.
4. Click **Generate grass patch** (leave **Save mesh as asset** ticked).
   A patch appears at the origin; the mesh asset is saved in
   `Assets/GrassPatches`.
5. Move the patch so its base sits on your ground (patch origin = ground
   level, blades grow up +Y). It is generated at the scene origin.
6. Duplicate (Ctrl+D) to tile a plain, moving each copy so patch centres
   are one patch size apart (10 m at the default) and rotating copies
   90/180/270°. For seed variants, change **Random seed** in Shared blade
   settings and generate again — each new patch appears at the scene origin,
   so move it into its tile position before generating the next. Each patch is one draw call per chunk (one at 15k) —
   a 3×3 plain is 9 draw calls, which is fine.
7. Put a ground plane under the grass coloured like the root colour
   (dark green-brown). At distance the blades fade out and the ground
   carries the colour — this is what makes it read as a plain, not a rug.
8. Press Play. Material **Grass density** (default 1) thins below the
   generated maximum live; it cannot go denser than step 2 generated.
   Tune Wind strength / Gust amount first, then Cloud darkness, and the
   Random size / height / thickness variation sliders if blades look
   uniform.

Density guide (10×10 m patch): **5k** = light/background (5k tris),
**15k** = default (15k tris), **40k** = hero patch near spawn only
(40k tris — several of these add up against the Quest budget).
**80k–400k** = limit-testing territory (80k–400k tris in one patch;
expect Quest frame rate to be at risk — the option is there if you want it,
judge by headset frame time). Any count
in between is fine — the slider is continuous. Remember: generated count =
baked maximum; material slider thins below it only.

## Route C — Your own scattered blades (FBX / Blender)

1. Model each blade as **one triangle** (root pair + tip, nothing else —
   that is what saves the memory; there is no mid joint, so blades sway
   from the tip rather than curving). Join/scatter everything into **one mesh object** before export —
   one object = one draw call.
2. Vertex-paint or script the vertex colours: **R = height factor**
   (0 root → 1 tip), **G = per-blade random**, **B = per-blade random phase**,
   **A = baked tint (1 = full light; 0 makes the grass black)**.
   In Blender: Vertex Paint with a gradient for R is the hard part per-blade;
   a small Geometry Nodes setup (store attribute from position Z / blade
   height) is the practical route.
3. Simpler alternative: author **UV.y = 0 at root, 1 at tip** and tick
   **Use UV.y as height** on the material. Without per-blade G/B randoms,
   colour/size/height/thickness variation becomes one uniform value,
   density thinning becomes all-or-nothing, and distance-fade thinning does
   not thin (blades only shrink). Vertex colour A must still read as 1.
   Wind and cloud shadows still work.
4. Export the FBX and drag it into Assets. **Before** placing it: click
   the FBX in the Project window, Inspector **Model** tab set **Mesh
   Compression: High**, **Read/Write: OFF**, **Optimize Mesh: Everything**, click
   **Apply** (bottom-right) and wait for reimport. Then drag the FBX into
   the scene, drag `GrassField` onto your blade mesh — not a plane — and
   set its Mesh Renderer **Cast Shadows: Off**, **Receive Shadows: Off**,
   **Light Probes: Off**, **Reflection Probes: Off**, **Motion Vectors:
   Force No Motion**.
5. Blade width scale and Random thickness variation only work on meshes
   carrying generator-style tangent data (tangent.xyz = blade right,
   tangent.w = signed half-width, |w| ≤ 0.5); ordinary FBX tangents
   (w = ±1) keep their baked width/thickness. Blade height scale works
   where blade roots sit at local Y = 0 (Route E: uv.x root height). **Density: the blade count in your
   FBX is the baked maximum — the material Grass density slider only thins
   below it live and cannot add blades; to go denser, scatter more blades
   in Blender and re-export.**

## Route D — Foliage sway on existing leaf/bush meshes

1. Select your bush/tree-canopy mesh. It needs vertex colour **R painted as
   sway weight**: 0 at trunk/branch base (pinned), 1 at leaf tips.
2. Make a second material from the same shader, tick **Foliage sway mode**,
   and make sure **Use UV.y as height** is unticked (ticked, sway weight
   comes from UV.y instead of vertex colour R).
3. Optionally assign your leaf texture to **Foliage texture** (opaque only —
   this shader does no alpha test; use solid leaf geometry, not cutout
   cards), and set **Tip colour** to white if the texture is already
   coloured. The texture is multiplied by a Tip-colour gradient (0.55×
   Tip colour at sway weight 0 rising to 1.15× at weight 1), so white is
   closest to the texture's own colours with that shading gradient on top
   — not an exact pass-through.
4. Lower Wind strength (0.1–0.2) and raise Blade stiffness (0.6+) so branches
   sway rather than fold. Flutter gives the leaf shiver.
5. Drag the material onto the bush/canopy mesh. Distance fade, Grass
   density thinning, Blade height/width scale, random size/height/
   thickness variation, Root colour, Per-blade colour variation,
   Root-to-tip gradient curve, Colour shift and baked tint have no effect
   in foliage mode; wind, flutter, cloud shadows, Tip colour/texture and
   Tip backlight still apply. Use LODs for far foliage as normal. Density
   is whatever leaf geometry you modelled — no slider adds leaves.
6. Press Play and check branch bases stay pinned while tips move.

## Common mistakes

- **Grass material on a Plane:** flat green plane, no blades. Material
  goes on the generated/FBX/foliage blade mesh; plane keeps your ground
  material.
- **Material density slider adding blades:** it only thins below the
  baked maximum. Denser = raise generator count and regenerate.
- **Generator outside an Editor folder:** broken VRChat build (it uses
  UnityEditor APIs). Must be in an `Editor` folder under Assets, e.g.
  `Assets/Editor/`.
- **Bright pink grass:** material slot was empty or shader error —
  assign `GrassField`, check Console.
- **FBX import settings:** set Mesh Compression: High / Read/Write OFF /
  Optimize Mesh: Everything and click Apply before dragging the FBX into
  the scene (Route C step 4), so placed copies do not need a reimport.
- **Floating/sunk grass:** move the whole generated object so its Y
  (ground level origin) matches your ground.

## Controls (Inspector properties)

Mode: Foliage sway mode, Use UV.y as height, Mesh-scattered grass
(Route E only — separate material copies per route), Foliage texture
(sRGB ticked; cloud texture sRGB unticked).
Grass density: fraction of baked blades shown, 0–1, default 1. Thins below
the generator-baked maximum live; cannot add beyond it — regenerate denser.
Colour: Root colour, Tip colour, Per-blade colour variation, Root-to-tip
gradient curve, Colour shift (sweep all colours), Tip backlight.
Wind: Wind direction (0° = +X, 90° = +Z), Wind strength (base m of tip
bend, before gust/stiffness scaling),
Gust speed (m/s across the field), Gust scale, Gust amount, Blade stiffness,
Flutter amount, Flutter speed.
Blade shape: Blade height scale, Blade width scale (generator-style
tangent data only), Random size variation (0.3), Random height variation
(0.55), Random thickness variation (0.55, tangent data only) — per-blade
hashes, defaults already break uniformity, all three at 0 = baked sizes
exactly. Full ranges/defaults for all 32 properties are in section 05 of
the web page.
Cloud shadows: Cloud source (Procedural/Texture), Cloud texture, Cloud
scale, Cloud drift speed, Cloud shadow darkness, Cloud coverage.
Distance fade: fade start/end in metres — blades thin out randomly then
shrink, so far patches melt into the ground colour.

## Quest budget notes

- One draw call per chunk; comfortable visible grass is roughly
  40k–80k blades on Quest 2 and 80k–150k on Quest 3 (derived estimates,
  not headset measurements). The default ring plain is only 34k. The generator
  sliders deliberately go far past that (400k-blade patch; 780k blades
  across maxed rings) so the option exists — expect to miss Quest frame
  rate up there and treat it as a limit test.
- Grass casts and receives no realtime shadows (generator sets both
  Off); it receives fog, cloud-shadow darkening and baked tint.
  Point/spot lights, lightmaps and light probes do not affect it —
  ambient + main directional only. Match ambient (Window → Rendering →
  Lighting, Scene tab, Environment Lighting — Source Color + Ambient
  Color, or Skybox ambient) and Root/Tip colours to your baked ground.
- No transparency anywhere: no sorting issues; overdraw is bounded by
  opacity, blade overlap, width and density. Grass cost is vertex-bound
  first (3 vertices per blade, per eye), with fill growing at density.
- Material Grass density thinning saves fill and most per-vertex maths
  (collapsed blades early-out) but thinned blades are still submitted.
  Regenerate lower to cut submitted vertices.
- FBX route import settings: Mesh Compression High, Read/Write OFF,
  Optimize Mesh Everything. Generated meshes are already packed.
- NEVER Batching Static on grass chunks: it merges sector/cell chunks
  back together and throws away directional culling (generated meshes
  are non-readable, so it cannot read them anyway). Occludee Static
  only, never Occluder. Enable GPU Instancing does nothing for merged
  chunks — only for many copies of the same patch; leave it off.
- Mirrors: a full mirror doubles rendering and occlusion culling does
  not work in reflections. Mirror off by default/toggle, or put grass
  chunks on their own layer (Inspector Layer dropdown → Add Layer →
  GrassNoMirror) and untick that layer in the mirror's Reflect Layers.
- Occlusion culling (optional, bake last): Window → Rendering →
  Occlusion Culling → Bake; Occluder Static on buildings/terrain,
  grass already Occludee. Skip for open plains.
- Budgets: VRChat guidance ~250,000 triangles for the whole Quest
  world including avatars (https://creators.vrchat.com/platforms/android/quest-content-optimization/).
  Comfortable visible grass roughly 40k–80k blades Quest 2,
  80k–150k Quest 3, grass draw calls visible under ~20–40, Android
  download under 100 MB. Derived estimates, not headset measurements.
  Rings/scatter are static and centred where generated — they do not
  follow the player. Gusts/cloud run off each client's clock, so
  players do not see them in the same place at the same moment.

## Root-to-tip gradient — no texture needed

Each blade has a root-to-tip colour gradient (dark root → bright tip), and it
needs no texture fetch: the height factor (0 at root, 1 at tip) is stored
in vertex colour R / UV.y, the GPU interpolates it across the triangle, and the fragment shader mixes Root colour → Tip colour with a
**Gradient curve** control. A gradient *texture* would be strictly worse:
a texture fetch per pixel, UV space used up, and mip shimmer on thin blades —
all to reproduce a two-colour ramp the interpolator already provides. The
only reason to texture a blade is detail (stripes, spots), not a gradient.

## LOD — plain to the horizon

Use **Quest → Grass Patch Generator → Generate LOD ring set**. Recommended
starting values (defaults in the tool):

| Ring | Radius | Blades | Avg blades/m² | Blade scale | Triangles |
|---|---|---|---|---|---|
| Near | 0–12 m | 19,000 | ≈42 | ×1 → ~×1.2 | 19k |
| Mid | 12–30 m | 12,000 | ≈5.1 | ~×1.2 → ~×1.9 (×1.7 around 20 m) | 12k |
| Far | 30–50 m | 3,000 | ≈0.60 | ~×1.9 → ×2.8 (big clumps) | 3k |
| Horizon | 50 m → ∞ | 0 | 0 | ground colour only (cloud shadow only if your ground material projects it) | 0 |

Blade size is a continuous function of radius (table above), not a
per-ring step, so height/width/coverage have no jump at 12 m or 30 m.
Density is not uniform inside a ring either: the **radial density
falloff** (generator slider, default 1) makes density per m² fall
from 1.8× each ring's average at its inner edge to 0.2× at its outer edge,
eased so the slope flattens to zero at both edges
— about 76/m² at the centre, 8.4/m² just inside 12 m meeting 9.1/m² just
outside it, about 1.0/m² just inside 30 m meeting 1.1/m² outside, and
about 0.12/m² at the 50 m edge. Thicker where you stand, progressively
less prevalent toward the edges, and the boundaries meet closely enough
— in count, size and slope — that no ring edge shows. Falloff 0 restores
uniform scatter per ring.

Whole plain = 34,000 triangles (one per blade) in 28 sector chunks (near 8 sectors, mid 12, far 8; roughly half visible at once) at default counts. The material's **Distance
fade defaults are start 40 m, end 60 m** so the far ring thins and melts into the
ground instead of ending at a visible edge; the cloud-shadow projection runs
over the grass; it continues over the ground only if your ground material
includes the same projection (not in this download),
which is what sells the distance. Ring boundaries do not pop because density
and blade size change gradually and the fade thins blades continuously —
there is no switch moment, unlike a hard LOD swap.

Ring density sliders set each ring's baked maximum (near up to 300,000,
mid/far up to 240,000 each); the material Grass density slider thins below
that live but cannot add beyond it — raise ring counts and regenerate the
ring set to go denser. **Warning:** maxed rings total 780,000 blades /
780,000 triangles and will likely miss Quest frame rate in a real world; the table
above is the recommended starting point.

**If it runs badly on Quest, pull the LOD in first** — in this order:
1. Far ring count 3k → 1.5k, far radius 50 → 40 m.
2. Mid ring count 12k → 7k.
3. Near ring 19k → 13k (keep near density last; it is what you see).
4. Distance fade start/end closer (40/60 → 32/48 m) to cut fill rate.
That sequence takes the plain from 34,000 to 21,500 blades (about 37%
fewer triangles) while keeping the look near the player.

### Alternative: Unity LODGroup on tiled patches

If you tile square patches instead of rings: generate the same patch at
15k / 5k / 1.5k as three patch objects (each generated at the scene
origin), create an empty object (**GameObject → Create Empty**) at the
patch position, drag all three patch objects under it in the Hierarchy
and set each patch's local Position and Rotation to 0,0,0 so all three
occupy exactly the same place, select the empty object →
**Add Component → LOD Group**, then drag each patch object into the
**LOD 0 / LOD 1 / LOD 2** slots (15k / 5k / 1.5k — the slots take the
patch objects and their Renderers, not mesh assets), set transition
heights to **60% / 25% / 8%** (screen-relative), tick **Animate
Cross-fading** OFF (cross-fade needs shader support this shader does not
include; the distance fade already softens the far end). Rings are still
recommended for a plain: no pop, and sector culling instead of
drawing the whole disc.


## Route E — Grass on your ground mesh, with holes for buildings

Use this when your ground is a mesh and buildings/paths need grass-free
footprints. The web page has this route with tick boxes; the steps below
match it in substance.

1. Prerequisites done (material exists, generator in `Assets/Editor/`,
   Quest menu present, Console clean).
2. Click your ground object: the object itself must hold a Mesh Filter
   with the ground mesh (that is what the generator reads; if the mesh is
   on a child, use the child). Unity Terrain cannot be read — convert it
   to a mesh first, or use Route A/B.
3. If the ground came from an imported model file, click that model file
   in the Project window → Inspector Model tab → tick **Read/Write** →
   **Apply**. (Only so the editor generator can read the ground; a
   "not readable" dialog at Generate means this step is the fix.)
4. **Quest → Grass Patch Generator**, scroll to **Route E**.
5. Drag the ground object into **Ground mesh object**. Drag `GrassField`
   into the shared **Grass material** slot.
6. On the material, tick **Mesh-scattered grass** (Mode group, third
   tick). Use a duplicated material for Route E if you also have flat
   grass — the tick must be OFF for flat routes.
7. For each building/path/pad: **Add exclusion zone**, drag the building
   object into the Zone slot. Circle unticked = rectangle from the bounds
   of the first Renderer found on the object or its children (or first
   Collider if no Renderer) — for a building made of many meshes, use an
   object whose single Renderer/Collider covers the whole footprint, or
   one zone per part. Circle ticked only for trees/rocks/round pads.
   Never drag the ground into a Zone slot — that excludes everything.
8. Blade count (slider 500–300,000, default 20,000): start 20,000
   (maximum baked in; material slider thins below it). Visible grass guide: ~40k–80k blades Quest 2,
   ~80k–150k Quest 3, inside the ~250k whole-world triangle budget.
9. Leave defaults first time: Max slope 35°, Exclusion feather width
   0.5 m, Exclusion clearance 0.15 m beyond the footprint (full
   transition ≈0.65 m from the wall), Root sink depth 0.02 m, Baked slope
   tint strength 1. Tick ground
   vertex-colour tint only if you painted ground vertex colours as
   light/shadow (white = full light).
10. **Generate grass on ground mesh.** You should see a `GrassOnMesh_...`
    object (with 8 m cell chunks under it when there is more than one
    chunk — correct, do not merge, never Batching Static), clear building
    footprints, and a Console message with the real placed count (below
    the slider is normal when ground is excluded/steep/holes).
11. Do NOT move/rotate/scale the result — it is baked in world space
    matched to ground and buildings. Ground/building moves = delete
    and regenerate, checking generator settings/Zone slots are still as
    left (same seed and settings = same field).
12. Check a building edge: no blades inside or within clearance,
    thinning over the feather width beyond that (~0.65 m total at
    defaults), full grass beyond. Grass inside = missing/wrong Zone.
    Hard bald line = feather 0.
13. Play, tune wind/gust/cloud. Point lights, lightmaps and probes do
    not affect this grass; match ambient + Root/Tip colours instead.
14. Runs badly: regenerate with fewer blades first, then mirrors
    (Reflect Layers exclusion), then ring counts. Never Batching Static.
