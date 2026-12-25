# Terracotta & Clay — Library #45 (VRChat / standalone Quest)

Unity **2022.3.22f1**, **Built-in Render Pipeline**, **VRChat Worlds SDK 3.10.6**,
standalone Quest (Android build). Custom shaders are allowed in VRChat *worlds*
on Android — the `VRChat/Mobile` restriction applies to avatars, not worlds.

## Contents

- `TerracottaClay.shader` — one shared shader for the whole clay family
  (terracotta / brick / plaster). 3 texture samples per pixel + 1 shared
  macro-noise sample. Opaque, no POM, no triplanar, no feature keywords.
- `Textures/` — seven baked sets. Each set is:
  - `*_Albedo.png` — 1024, sRGB. No baked lighting/AO in it.
  - `*_Normal.png` — 1024, tangent-space, **OpenGL (+Y)**. Do not flip green.
  - `*_Packed.png` — 512, linear. **R = AO, G = Roughness, B = Wet mask,
    A = Weather mask** (efflorescence/moss placement; carried for extensions).
  - `*_MetallicSmoothness.png` — 512, only for the Standard-shader fallback:
    R = Metallic (all 0 — clay is dielectric), A = Smoothness = 1 − Roughness.
- `Terracotta_MacroNoise.png` — 512 shared macro-variation noise. One copy
  serves every clay material in the world.

Sets: `New`, `Aged`, `Efflorescence`, `Mossy`, `DarkFired`, `PartialGlaze`
(3×3 tiles, one repeat = 0.915 m, ~305 mm tiles, 8 mm grout) and `PlainPot`
(plain clay strip for UV'd pots — throwing lines are in the normal map,
running horizontally around the pot; V = 0 at the foot).

## Rules that matter

- **Variants are textures. Wetness is the slider.** Moss and efflorescence
  live in the albedo of their sets — never tint a material green and call
  it mossy, and never make a separate "wet" texture set.
- **Dark-fired is not darker orange.** Reduction firing turns iron oxide to
  grey/black magnetite with carbon smudging; red only breaks through where
  reduction was weak. That is why it is its own set.
- **Smoothness = 1 − Roughness.** The classic shipping bug is pasting a
  roughness map into a smoothness slot uninverted. The custom packed map
  stores Roughness in G; the fallback map stores Smoothness in A.
- **Crunch compression does not save runtime memory** — it only shrinks the
  download. Leave Crunch off and count the ASTC size.

## Android import settings (per texture, Override for Android)

| Setting | Albedo | Normal | Packed / MetallicSmoothness |
|---|---|---|---|
| Texture Type | Default | Normal Map | Default |
| sRGB | On | Off (forced) | Off |
| Max Size | 1024 | 1024 | 512 as shipped |
| Format | ASTC 6×6 | ASTC 5×5 | ASTC 6×6 |
| Mip Maps | On | On | On |
| Wrap | Repeat (tile sets) / Clamp (pot atlases) | same | same |
| Crunch | Off | Off | Off |

## Roughness reference (from the research behind this set)

- Dry raw clay: **0.85–0.95** (baked centre ≈ 0.90; grout ≈ 0.97)
- Burnished / handled (pot rim band in PlainPot): **0.60–0.75**
- Dust / efflorescence: **0.95–1.00**
- Glaze (PartialGlaze): **0.05–0.35**
- Wet: shader lerps roughness toward **0.55** (band 0.45–0.65). *This band is
  extrapolated — no terracotta-specific numeric source exists. A/B it on the
  headset and adjust `Wet Roughness Target`.*

## Fallback (no custom shader)

Use Unity **Standard**: Albedo + Normal as above, assign
`*_MetallicSmoothness.png` to the Metallic slot (Smoothness Source =
Metallic Alpha), Metallic slider 0. You lose the wetness state and the macro
overlay; fake "wet" with a second material instance, darkened tint and
Smoothness ≈ 0.45.

## Not yet verified

This package was checked in a WebGL preview of the same maths. It has **not**
been compiled in Unity 2022.3.22f1, uploaded through the VRChat SDK, or
profiled on a Quest headset — do those three checks before shipping a world
with it. No published Quest-proven terracotta implementation was found in
research; the costs quoted are arithmetic from VRChat's general Android
guidance (≤1024 textures, ≤100 MB world, ~250k triangles), not measurements
of this material on device.
