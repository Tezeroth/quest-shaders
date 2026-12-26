# Leather & Upholstery — VRChat Quest package (Library #47)

Target: Unity 2022.3.22f1 · Built-in Render Pipeline · VRChat Worlds SDK 3.10.6 ·
standalone Quest (Android). Worlds only — do not use on avatars.

## Contents

- `LeatherSheen.shader` — the ONE custom shader in this package: Standard
  lighting + a single fresnel sheen lobe (`pow(1-NdotV, _SheenPower)`),
  for **suede / nubuck / velvet only**. Grain leather uses
  `VRChat/Mobile/Standard Lite` (built into the SDK — nothing to install).
- `Textures/` — baked PBR sets, 1024×1024, tileable (one repeat = 0.65 m):
  - `Leather_Grain_Normal.png` + `Leather_Grain_MetallicSmoothness.png` —
    the shared grain core (corrected-grain embossed cells) used by every
    grain colourway. Never author a new normal for a colourway.
  - `Leather_Tan_Albedo.png`, `Leather_Brown_Albedo.png`,
    `Leather_Black_Albedo.png` (low-contrast albedo — black's patina is a
    gloss change, not a tone change), `Leather_Oxblood_Albedo.png`
    (own albedo: oxblood cannot be tinted from brown).
  - `Leather_Worn_Albedo.png` + `Leather_Worn_MetallicSmoothness.png` —
    patina set: touch-polished zones at roughness ≈0.35, dusty creases
    ≈0.70, base ≈0.55. Shares the grain normal.
  - `Leather_Panel_Albedo.png`, `Leather_Panel_Normal.png`,
    `Leather_Panel_MetallicSmoothness.png` — stitched-panel bake for
    cushion faces: seam groove + stitch dashes in texture (piping is
    geometry — a low-segment tube — never texture).
  - `Leather_Suede_Albedo.png`, `Leather_Suede_Normal.png`,
    `Leather_Suede_MetallicSmoothness.png` — suede: flesh-side nap, no
    cells, very weak normal (`_BumpScale` 0.2–0.4), roughness 0.85–0.98.
    Tint within the suede family (e.g. camel → charcoal) works — suede
    albedo is flat enough. Use with `Leather/LeatherSheen`.

## Packed map contract (`*_MetallicSmoothness.png`)

Assign the same texture to `_MetallicGlossMap` **and** `_OcclusionMap`.

| Channel | Content |
|---|---|
| R | Metallic — 0 everywhere (leather is dielectric) |
| G | Occlusion (Standard reads occlusion from G) |
| B | Detail / sheen mask (nap mask on the suede set) |
| A | Smoothness = 1 − Roughness (the #1 packing error is un-inverted roughness in A) |

## Import settings (Android override, per texture)

| Setting | Albedo | Normal | Packed |
|---|---|---|---|
| Texture Type | Default | **Normal Map** | Default |
| sRGB | **On** | Off (forced) | **Off** |
| Max Size | 1024 | 1024 | 1024 (512 is enough for plain hide) |
| Format | ASTC 6×6 | ASTC 6×6 | ASTC 6×6 |
| Mip Maps | On | On | On |
| Wrap | Repeat | Repeat | Repeat |
| Crunch | Off (shrinks download only, never memory) | Off | Off |
| Aniso | 4–8 on furniture | — | — |

## Material setup

Grain leather: shader `VRChat/Mobile/Standard Lite`; assign Albedo →
`_MainTex`, grain Normal → `_BumpMap` (`_BumpScale` 0.4–0.6), packed →
`_MetallicGlossMap` and `_OcclusionMap` (`_OcclusionStrength` 1.0,
`_Glossiness` 1.0 — map × slider). Rendering Mode **Opaque**, GPU
Instancing **ON**. Tint with `_Color` only within a hue family
(tan → mid-brown → dark brown); oxblood, true black, pull-up and suede
ship their own sets because tinting them fails physically.

Suede/velvet: shader `Leather/LeatherSheen`, same map slots, plus
`_SheenColor` (pale version of the albedo), `_SheenStrength` ≈ 0.6,
`_SheenPower` 3–5 (default 4). Built-in Standard has no sheen term; the
fresnel lobe is justified for suede/velvet because the grazing pale rim
IS the material's defining cue and it cannot be baked (silhouette is
view-dependent). It is not justified for grain leather — Standard's GGX
Fresnel already brightens polished grain at grazing angles.

## Budgets

One 3-map 1024 set ≈ 1.8 MB GPU memory on Quest (ASTC 6×6 ≈ 0.59 MB per
map with mips). The whole family (4 colourways sharing normal+packed,
worn, panel, suede) ≈ 6–10 MB. VRChat Android guidance: textures ≤1024,
world ≤100 MB, ~250k triangles total, minimal materials, bake lighting.

Not verified: this package has not been compiled in Unity 2022.3.22f1,
uploaded via the SDK, or run on a Quest headset. Standard Lite's exact
property names are asserted from the VRChat wiki + community sources,
not from SDK 3.10.6 source inspection — check them against your installed
SDK. No Quest-proven leather shader benchmark exists in the research;
profile on device.
