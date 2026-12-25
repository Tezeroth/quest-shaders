# Ash & Embers Shader — Quest / AshEmbers

A smouldering bed of ash and embers for VRChat world building: charcoal
lumps partly buried under a pale grey ash crust, thin glowing cracks
where the crust has split, the strongest glow deep in the gaps between
lumps, and a slow breathing wave of heat that swells and sinks across
the bed. Fully procedural — no textures.

**Target:** VRChat, Unity 2022.3.22f1, Built-in Render Pipeline, VRChat
Worlds SDK 3.10.6, standalone Quest. This is not a URP or HDRP drop-in.

**Verification status:** Unity 2022.3.22f1 compilation, VRChat upload,
Quest frame time and both-eyes (single-pass stereo) behaviour have NOT
been verified. The web page preview is a WebGL approximation that runs
the same procedural maths, properties, defaults and presets. Check the
Console on import and profile in the headset.

## Prerequisites (stated once)

- Unity 2022.3.22f1 with the Built-in Render Pipeline (Edit → Project
  Settings → Graphics: Scriptable Render Pipeline Settings = None).
- VRChat Worlds SDK 3.10.6, build target Android (standalone Quest).
- One directional light in the scene. No scripts are needed — the
  breathing animation runs from Unity's built-in time (`_Time`).

## Quick Setup

1. Download `AshEmbers.shader` and copy it into your Unity project under
   `Assets/Shaders` (create the folder if it does not exist).
2. Open the Console (Window → General → Console) and confirm there are
   no red errors mentioning AshEmbers.
3. Create a material (right-click in Project → Create → Material), name
   it `AshEmbers`, and set its Shader dropdown to **Quest → AshEmbers**.
4. Drag the material onto a ground, fire-pit floor or ember-bed mesh. A
   plane or shallow pit floor works well; give the mesh UVs that cover
   the bed (a standard plane's 0–1 UVs are fine).
5. Pick a preset from the list below and copy its values onto the
   material, or keep the Ember Bed defaults.
6. Make sure the scene has one Directional Light, set scene fog to a
   dark warm colour that suits your fire area, then build for Quest
   standalone and check the look and frame time in the headset.

## How it works

- **Lump field.** The charcoal lumps are domain-warped fractal value
  noise (fbm through a warped domain), so lumps are uneven, clustered
  and non-repeating. There is no Voronoi / cellular pattern anywhere in
  this shader.
- **Ash crust.** Ash coats the higher, cooler areas (lump tops). It is
  matte pale grey with a fine powdery grain and near-zero gloss. Where
  the ash is thin, near-black charcoal shows with a faint sheen.
- **Glowing cracks.** A fine network of thin lines from ridged noise —
  branching and wandering, not straight, not a grid, not cells — runs
  across the crust where heat escapes. Crack glow follows the same
  blackbody heat as the lumps.
- **Heat field.** A large-scale heat-patch field gives each lump its own
  temperature: some lumps are hot, some warm, some dead. `_HotFraction`
  sets how many are hot. Heat is boosted in the cracks and deep in the
  gaps between lumps.
- **Blackbody colour.** Glow colour comes from a blackbody ramp: dull
  deep red at low heat, orange at medium, orange-yellow at high,
  near-white only at the very hottest points.
- **Breathing.** The heat field is multiplied by a slow, large-scale
  travelling wave, so the glow swells and sinks over several seconds as
  if air is moving over the bed. At **Heat 0** the bed is cold: no
  emission at all, just ash and charcoal.

## Animation

The shader animates from Unity's built-in time (`_Time.y`). There is no
script and nothing to set up: in VRChat the breathing runs continuously
while the world is loaded. **Breathing** (`_Breathing`) sets how deep
the swell-and-sink is (0 = steady heat), **Breath speed**
(`_BreathSpeed`) sets how fast the wave travels. The motion is
deliberately slow — it should read as a bed settling and flaring
gently, never as flicker.

## UV and tiling guidance

- The pattern is computed from the mesh UVs. A plane with 0–1 UVs shows
  one tile of the bed; raise **Overall scale** (`_Scale`) for a denser
  bed on the same mesh.
- Every noise lattice wraps on an integer period, so the surface tiles
  seamlessly: set a plane's UVs to repeat (or tile the material across
  several meshes) and no seam will show. The web page has a 2×2
  tiling-check toggle that shows the repeat.
- Because the pattern follows the UVs, it sticks to the mesh — moving
  objects are fine, and sculpting the mesh only stretches the pattern
  where the UVs stretch.

## Procedural vs bake-down

The procedural material animates (breathing and crack glow) and can be
retuned instantly from the Inspector. A cold or distant bed can instead
be baked to static textures in Unity or a texturing tool — albedo,
normal and an emission map sampled from the procedural look — and
rendered with a cheap one-tap material at zero per-pixel pattern cost.

**The bake loses the breathing and crack-glow animation.** A baked bed
is a still photograph of one moment of the fire. Beds the player stands
over should stay procedural; bake only beds that are distant, cold
(Heat 0 — the Cold Ash Bed preset has nothing to animate), or pure
backdrop.

## Properties (18, in Inspector order)

- `_Seed` Range 0–100, default 3 — pattern seed; change it so two beds
  do not match.
- `_Scale` Range 0.25–4, default 1 — overall pattern scale.
- `_Heat` Range 0–1, default 0.62 — overall temperature. At 0 the bed is
  cold and nothing glows.
- `_GlowStrength` Range 0–4, default 1.6 — emission intensity.
- `_HotFraction` Range 0–1, default 0.55 — fraction of lumps that are
  hot rather than dead.
- `_AshCoverage` Range 0–1, default 0.55 — how much of the bed the ash
  crust covers.
- `_AshColour` Colour, default #a9a49b — the pale grey ash.
- `_CharColour` Colour, default #17130f — the near-black charcoal.
- `_CrackAmount` Range 0–1, default 0.6 — how much glowing crack network
  shows. At 0 there are no cracks.
- `_CrackGlow` Range 0–2, default 1.2 — how strongly the cracks glow.
- `_LumpScale` Range 0.5–2.5, default 1.15 — lump size.
- `_LumpRelief` Range 0–2, default 1.0 — lump height in the relief
  normal. At 0 the bed shades flat.
- `_Breathing` Range 0–1, default 0.55 — depth of the breathing wave.
  At 0 the heat is steady.
- `_BreathSpeed` Range 0.1–2, default 0.5 — speed of the breathing wave.
- `_GapGlow` Range 0–2, default 0.8 — extra glow deep between lumps.
- `_GrainAmount` Range 0–1, default 0.5 — fine powdery ash grain.
- `_Roughness` Range 0–1, default 0.96 — surface roughness. Ash is
  matte; keep this high. At 1 the specular term is exactly zero.
- `_NormalStrength` Range 0–3, default 1.2 — strength of the relief
  normal from the lump height field.

Every feature is gated by a uniform branch: set Heat, Glow strength,
Crack amount, Crack glow, Gap glow, Grain amount, Breathing, Lump
relief or Normal strength to 0 and that feature contributes nothing and
its maths is skipped. No keyword variants are used for gates. All maths
is full float precision — no half precision anywhere.

## Presets (preview values — copy onto the material by hand)

Each preset starts from the defaults above, then applies its own
values. Anything not listed keeps its default.

- **Ember Bed** — the defaults. Heat 0.62, Glow strength 1.6, Hot
  fraction 0.55, Ash coverage 0.55, Breathing 0.55.
- **Dying Fire** — Heat 0.34, Glow strength 1.1, Hot fraction 0.3, Ash
  coverage 0.8, Breathing 0.3, Crack amount 0.45, Crack glow 0.9.
- **Forge Heart** — Heat 0.92, Glow strength 2.4, Hot fraction 0.85, Ash
  coverage 0.3, Breathing 0.75, Breath speed 0.8, Crack glow 1.6, Gap
  glow 1.3.
- **Ash-Covered Pit** — Heat 0.4, Glow strength 0.9, Hot fraction 0.25,
  Ash coverage 0.92, Crack amount 0.7, Crack glow 1.0, Breathing 0.25.
- **Campfire Remains** — Heat 0.52, Glow strength 1.35, Hot fraction
  0.45, Ash coverage 0.65, Lump scale 1.4, Breathing 0.45.
- **Cold Ash Bed** — Heat 0, Glow strength 0, Ash coverage 0.7, Crack
  amount 0.3. No glow anywhere; ash and charcoal only.

## Quest performance notes

- The material samples no textures; its cost is arithmetic: a handful
  of wrapped value-noise evaluations per pixel for the lump field, the
  heat patch, the cracks and the grain, plus two extra field
  evaluations for the relief normal. The normal evaluations are skipped
  when Normal strength or Lump relief is 0, the cracks when Crack
  amount is 0, and the grain when Grain amount is 0.
- Coverage is the other multiplier: an ember bed usually fills only part
  of the view, but a pit the player stands in can fill much of both
  eyes, so per-pixel cost is paid over a large area, twice for stereo.
- **No frame-time figure is claimed.** Unity compilation, VRChat upload,
  Quest frame time and both-eyes behaviour are unverified; measure with
  the bed filling the view in your own world.

## Limits

- One directional light lights this shader; ambient comes from
  spherical harmonics / light probes. Point and spot lights do not
  affect it.
- Relief is shading, not silhouette: the lump relief tilts the lighting
  normal; the mesh outline does not change. For silhouette lumps, model
  them in the mesh or use a displaced pit floor.
- Procedural, not photographic texture: the bed reads as ash and embers
  at world-building distances; it is not a photogrammetry scan.
- Built-in RP only. Not a drop-in URP/HDRP material.
