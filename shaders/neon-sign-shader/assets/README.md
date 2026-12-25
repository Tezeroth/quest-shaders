# Quest/NeonSign — neon sign shader for VRChat standalone Quest

Unity **2022.3.22f1**, **Built-in Render Pipeline**, **VRChat Worlds SDK 3.10.6**, Android/Quest build.
This shader does **not** work in URP or HDRP. One single-pass unlit shader, four modes
(`_Mode`: Painted 0, SDF 1, Tube 2, Splash 3), no bloom, no realtime lights, no scripts —
flicker runs in-shader from per-letter seeds. Unity compile, VRChat upload, Quest frame time
and both-eyes behaviour have **not** been verified; check in headset before shipping a world.

## Quick setup (Route A — flat/wall SDF lettering, the default)

1. Put `NeonSign.shader` in your project (e.g. `Assets/Shaders`). Check the Console for red errors — none expected.
2. Create a material, name it e.g. `NeonSign`, set its Shader dropdown to **Quest → NeonSign**.
3. Bake your lettering into an SDF atlas: one texture, max 1024×1024, **A channel = signed distance,
   0.5 = tube edge**, with a **wide distance range — at least 4 tube radii** either side of the edge
   (a narrow-range font SDF clips the wide "bath" glow layer). Stroke / single-line lettering works best.
4. Set the material's **SDF atlas** (`_SDFTex`) to that texture, and set **SDF spread** (`_SDFSpread`,
   default 0.125) to the texture-value distance from the edge (0.5) to the stroke centreline in your bake.
5. Put the material on a quad pulled tight to the lettering plus a small margin for the glow.
   Keep the defaults: Mode = SDF, Src blend = One, Dst blend = One (additive), ZWrite = Off, Cull = Off.
6. For per-letter flicker, use one quad per letter (same material) and paint each letter's
   **vertex colour R = letter index × 0.05** (letter 0 = 0.00, letter 1 = 0.05, letter 2 = 0.10 …).
   Set **Faulty letter seed** (`_FaultSeed`) to the seed of the one letter that should fault
   (default 0.15 = letter 3), or −1 for none. An unpainted mesh has R = 1 everywhere, so the
   whole sign behaves as one segment.

## Route B — tube geometry (signs seen in the round)

1. Blender: `Add → Text`, type the words, choose a single-line / neon-style font.
2. `Object → Convert → Curve`, then Curve → Geometry → **Bevel Depth** up until the tube is round.
3. Paint vertex colour R per letter (index × 0.05) **before** merging; `Object → Convert → Mesh`; export FBX.
4. In Unity, use a **separate material**: Mode = Tube, Src blend = One, Dst blend = Zero,
   ZWrite = On, Cull = Back, and set the material's Render Queue to 2000 (Geometry).
   Tube mode draws no halo in the air — the wall splash (below) supplies it.

## Wall splash (do at least one)

- **Baked (free at runtime):** this custom shader has no Meta pass, so it cannot bake its own
  emission. Duplicate the sign quad, give the duplicate a **Standard** material with Emission =
  the sign colour, set that material's **Emission → Global Illumination = Baked** (or in code:
  `material.globalIlluminationFlags = MaterialGlobalIlluminationFlags.BakedEmissive`), tick
  **Contribute GI** on the sign and the receiving walls/floor, then bake:
  Window → Rendering → Lighting → Baked Global Illumination On, Lightmapper = Progressive GPU,
  Lightmap Resolution 20, Max Lightmap Size 1024, Auto Generate Off → Generate Lighting.
  Afterwards disable the proxy quad's renderer — its light stays in the lightmap.
  Add a **Light Probe Group** through the player space so avatars pick the splash up.
  Note: a baked splash cannot flicker or switch off; bake at average brightness.
- **Splash plane (can flicker):** one plane 1–2 cm off the wall behind the sign, material with
  Mode = Splash, `_MainTex` = a blurred mask of the lettering (or a radial gradient), same
  `_Color` and `_Seed` as the sign. One plane per sign, never per letter.

## Flicker & photosafety (built in, nothing to set up)

- Hum: whole sign swells ±4.5% over ≈1.25 s.
- Faulty letter: one letter (the `_FaultSeed` one) dips in a repeating 6 s cycle — worst case
  **2 flashes in any second**, inside the WCAG limit of 3. `_FaultAmount` sets the dip depth.
- Ignition: on world load the letters strike in seed order over ≈1.2 s (lit 0.07 s → dark 0.13 s → full).
  To replay it from an Udon interact, set `_IgnitionTime` to the current time once — that is the
  only script touch this shader ever needs, and it is optional.
- Off state (`_On` = 0) renders dim grey glass (`hue × 0.08 + 0.03`), never invisible.

## Properties (20)

`_Mode` (Painted 0 / SDF 1 / Tube 2 / Splash 3, default 1) · `_Color` (HDR, default (1, 0.22, 0.03)) ·
`_MainTex` (painted/splash texture) · `_SDFTex` (SDF atlas) · `_SDFSpread` (0.02–0.5, default 0.125) ·
`_CoreGain` (0–12, default 6) · `_HaloGain` (0–6, default 2) · `_BathGain` (0–2, default 0.4) ·
`_CoreRadius` (0.05–1, default 0.3) · `_HaloRadius` (0.2–3, default 1) · `_BathRadius` (1–10, default 4) ·
`_Seed` (default 0) · `_FaultSeed` (default 0.15, −1 = none) · `_FaultAmount` (0–1, default 0.75) ·
`_On` (0–1, default 1) · `_IgnitionTime` (default 0) · `_SrcBlend` (default One) ·
`_DstBlend` (default One) · `_ZWrite` (default Off) · `_Cull` (default Off).

Glow ratios are Detwiler's three-layer stack: radii 4r / 1r / 0.3r, gains 0.4 / 2 / 6.
The near-white core comes from multiplying the saturated hue so channels clip per-channel —
never mix the hue toward white.

## Budgets (per sign)

1 draw call (2 with a splash plane) · 1 transparent layer · shared SDF atlas ≤1024×1024 for all
signs · 0 realtime lights · flicker fully in-shader. All features gate on uniforms — set a gain
to 0 and its term is skipped; there are no keyword variants.
