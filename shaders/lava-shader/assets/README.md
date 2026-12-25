# Lava Shader — Quest / VRChat

Flowing molten rock with a glowing, cracking crust: emissive lava channels
cooling into dark basalt at the edges, for volcano scenes, forges and
hellscapes.

- File: `LavaQuest.shader` — shader name in Unity: **Quest/Lava**
- Target: **Unity 2022.3.22f1, Built-in Render Pipeline (BIRP), VRChat
  Worlds SDK 3.10.6, standalone Quest**. Not drop-in URP/HDRP.
- PBR basalt texture set included: `LavaBasalt_Albedo.png`,
  `LavaBasalt_Normal.png`, `LavaBasalt_ORM.png` (512×512, tileable,
  ORM-packed: R=Ambient Occlusion, G=Roughness, B=Metalness).
- No GrabPass, no depth texture, no tessellation, no scripts.
- 31 Inspector properties. One forward pass plus a shadow-caster pass.
- **Not verified: Unity 2022.3.22f1 compile and Quest frame time.** Check the
  Console on import and profile in headset before shipping a world with it.

## Modes — Bubbly / Settled / Flowing

The `Mode` property at the top of the Inspector selects the behaviour
(the web preview has the same selector):

- **Bubbly** — slow swelling bubble domes grow in the molten surface and
  burst into bright rings; crust coverage drops, flow slows to a creep,
  and with vertex displacement on the domes physically swell out of the
  surface.
- **Settled** — mostly still, cooling crust with glowing cracks: flow and
  displacement nearly stop, crust coverage rises, heat pulse and emission
  calm down. Minimal movement.
- **Flowing** (default) — crust plates drift in the flow direction with
  emissive channels between them, at the full Flow speed.

## PBR textures — exact Unity import settings

Download all three PNGs with the shader and drag them into Assets with it.
Select each texture in the Project window and set, in the Inspector:

**LavaBasalt_Albedo.png**
- Texture Type: **Default**
- sRGB (Color Texture): **ON**
- Wrap Mode: **Repeat** · Filter Mode: **Bilinear** (Trilinear also fine)
- Generate Mip Maps: **ON**
- Compression: **Normal Quality**; for Quest/Android override:
  **ASTC 6x6** (or ETC2 if ASTC is unavailable in your build settings)

**LavaBasalt_Normal.png**
- Texture Type: **Normal map** (this also turns sRGB off — leave it off)
- Create from Grayscale: **OFF**
- Wrap Mode: **Repeat** · Filter Mode: **Bilinear**
- Generate Mip Maps: **ON**
- Compression: **Normal Quality**; Quest/Android override **ASTC 6x6**

**LavaBasalt_ORM.png** (R = Ambient Occlusion, G = Roughness, B = Metalness)
- Texture Type: **Default**
- sRGB (Color Texture): **OFF** — this is data, not colour; leaving sRGB
  on will corrupt the roughness and occlusion values
- Wrap Mode: **Repeat** · Filter Mode: **Bilinear**
- Generate Mip Maps: **ON**
- Compression: **Normal Quality**; Quest/Android override **ASTC 6x6**

Then on the material, drag each texture into its slot: **Basalt albedo
(sRGB)**, **Basalt normal map**, **ORM packed (R=AO G=Roughness
B=Metalness)**. The crust is shaded from the albedo
(tinted by the two crust tint colours), normal detail comes from the
normal map, ambient occlusion and crust roughness come from the ORM map,
and roughness drops to near-mirror on the molten channels so the melt
glints while the crust stays matte. In the supplied ORM file the blue
(metalness) channel is 0 throughout, so the specular tint stays white.
Emission is driven through the
cracks/channels by the temperature ramp, not by a texture.

## How it works

An irregular ridged-noise crack network forms the crust — deliberately
not a Voronoi cell pattern: no regular plates, no uniform crack widths.
Cracks widen inside low-frequency heat zones,
so open molten pools form where it is hottest and thin glowing seams where
the crust has mostly closed. Temperature drives a cool → mid → hot
emissive ramp, pulses slowly per plate, and cools toward the edge of the
object in local XZ (`Edge cooling radius` is in local mesh units, not
world metres — see Route A). Crust plates get procedural basalt detail, a
noise-gradient bump, one directional light plus ambient, warm glow
spilling from the cracks onto nearby crust, and a specular sheen on the
melt only. The whole pattern drifts along `Flow direction` at
`Flow speed` (metres per second in World-space mode; UV units per second
in UV mode), so the crust skin appears to be dragged by the flow beneath.

Pattern coordinates: by default the mesh UVs are used directly — author
UVs at roughly 1 unit per metre, or raise `Pattern scale` to compensate
for 0..1 UVs on a large mesh. Tick `World-space pattern` to use world XZ
in metres instead and ignore UVs entirely (best for a flat lava lake;
on steep or vertical geometry the pattern stretches, so prefer UVs there).

## Vertex displacement — read this first

Vertex displacement is **selectable** (`Vertex displacement` toggle, on by
default): travelling noise waves run along `Flow direction`, so the surface
wobbles and looks as though it is drifting/flowing that way. `Displacement
amount` is the wave height in metres, `Displacement speed` how fast the
waves travel; direction is the same `Flow direction` as the crust drift, so
surface and pattern move together.

**It is per-vertex, so it needs a subdivided mesh.** A standard Unity Plane
is a 10×10 grid — at 10 m × 10 m that is a vertex every metre, which shows
a gentle swell; scaled up to 40 m the vertices are 4 m apart and the wobble
turns into broad facets. For a big lake, use a subdivided plane (e.g.
imported from Blender, a vertex every 0.5–1 m where the wobble should read)
or keep the lake modest in size. **If your surface is a flat unsubdivided
mesh (a single quad, a low-poly rock), turn Vertex displacement off** —
Route A step 9 covers that flat-surface variant; everything else in the
shader works identically with displacement off.

## Common prerequisites (do once)

1. Open your VRChat world project in **Unity 2022.3.22f1** (Built-in
   Render Pipeline, VRChat Worlds SDK 3.10.6, standalone Quest target).
   This shader will not work in URP/HDRP.
2. Download `LavaQuest.shader` **and the three texture PNGs**
   (`LavaBasalt_Albedo.png`, `LavaBasalt_Normal.png`,
   `LavaBasalt_ORM.png`) from the shader page.
3. In Unity's Project window, drag `LavaQuest.shader` and the three
   PNGs into your **Assets** folder (any subfolder is fine).
   Set each texture's import settings exactly as in
   "PBR textures — exact Unity import settings" above
   (albedo sRGB ON; normal map type Normal map; ORM sRGB OFF;
   all Repeat wrap, mip maps on, ASTC 6x6 override for Quest/Android).
4. Wait for import to finish, then check the **Console**
   (Window → General → Console) shows no red errors from this file.
5. Right-click in the Project window → **Create → Material**. Name it
   e.g. `LavaLake`.
6. Select the material and set its **Shader** dropdown (top of the
   Inspector) to **Quest → Lava**.
7. Drag the three textures into the material slots: **Basalt albedo
   (sRGB)**, **Basalt normal map**, **ORM packed (R=AO G=Roughness
   B=Metalness)**.
8. Leave every other property at its default for now (Mode = Flowing).
   Pick a route below.

## Route A — Lava lake / pool (flat plane)

1. In the Hierarchy, right-click → **3D Object → Plane**. Name it
   `LavaLake`.
2. Scale it to your pool size (e.g. Scale X 4, Z 4 = a 40 m × 40 m lake,
   since Unity's plane is 10 m × 10 m). Position it at your lava height.
3. Drag the `LavaLake` material onto the plane.
4. Select the material and tick **World-space pattern**, so plate size
   stays in real metres no matter how you scale the plane.
5. Set **Pattern scale** to about **0.55** (plates ≈ 1.8 m across).
   Raise it for smaller, busier plates; lower it for huge slabs.
6. Set **Edge cooling radius** to about **5** and **Edge cooling
   amount** to about **0.35**, so the rim cools into dark crust where it
   meets the rock. The radius is measured in **local mesh units**, not
   world metres: Unity's Plane is 10 units wide locally however far it
   is scaled, so half its local width is 5 (the default 8 gives a
   gentler rim). On an unscaled mesh authored in metres, use roughly
   half the pool width instead.
7. Set **Flow direction** so the drift runs the way your lake should
   creep (0° = +X, 90° = +Z), and keep **Flow speed** slow
   (0.05–0.2 m/s) — lava is viscous.
8. Vertex displacement is on by default. At the 40 m example size the standard Plane's 10×10 grid puts vertices 4 m apart, so the wobble will look faceted: either use a subdivided plane mesh (a vertex every 0.5–1 m) for a smooth wobble, or untick **Vertex displacement** (step 9). A small plane (around 10 m) shows a gentle wobble on the standard grid.
9. **Flat unsubdivided surface variant:** if your lava surface is a single quad or any mesh without interior vertices, untick **Vertex displacement** and set **Displacement amount** to 0. The crust, flow, emission and edge cooling are unaffected — only the surface wobble goes away.
10. Press Play and look. Tune **Crust coverage** and **Crack width**
   first, then **Heat intensity**. To start from a look, pick a preset
   in the web preview and copy its slider values into the material.

## Route B — Lava channel / river (elongated strip)

1. Create or import your channel mesh (a long, slightly dished strip),
   or use a Plane scaled long and thin (e.g. Scale X 0.6, Z 6).
2. Use a separate material for the channel if a lake already uses the
   first one (duplicate the material asset, name the copy `LavaChannel`),
   then drag that material onto the channel mesh.
3. If the mesh has sensible UVs running along the channel, leave
   **World-space pattern** off; otherwise tick it on.
4. Set **Flow direction** to point **along** the channel
   (0° = +X, 90° = +Z in world mode; in UV mode, along +U at 0°).
5. Raise **Flow speed** to about **0.3–0.5** so the crust visibly
   travels downstream, and lower **Crust coverage** to about **0.35**
   so the channel stays mostly molten.
6. Set **Edge cooling amount** to **0** unless the channel should crust
   over at its far end — edge cooling is radial in local XZ from the
   object origin, so it cools both ends equally.
7. Press Play and check the flow runs the right way; if it runs
   backwards, add 180° to **Flow direction**.

## Route C — Crusted rock / volcano cone (UV mesh)

1. Select your rock or cone mesh. It needs UVs — any non-overlapping
   unwrap works; roughly even texel density keeps plate size even.
2. Duplicate the material asset (so the lake material keeps its values),
   drag the copy onto the mesh, and leave **World-space pattern**
   off, so the pattern follows the surface instead of stretching down
   steep faces.
3. If the UVs span 0..1 across a large mesh, raise **Pattern scale**
   toward its Inspector maximum of **4** (a 20 m cone with 0..1 UVs then
   gets roughly 5 m plates). Pattern scale cannot reach the ~10 that
   ~2 m plates would need on 0..1 UVs, so for smaller plates scale the
   UV coordinates up in the modelling app first (about ×2.5 for that
   cone), or author UVs at roughly 1 unit per metre.
4. Raise **Crust coverage** to about **0.75** and lower **Crack width**
   to about **0.05**, so it reads as solid rock with glowing seams.
5. Set **Flow speed** to **0** for a static crust, or leave a very slow
   creep (0.02) for a living volcano.
6. Set **Edge cooling amount** to **0** — on a rock there is no pool
   edge to cool toward.
7. Press Play and orbit it. If seams stretch on steep faces, the UVs
   are stretched there; fix the unwrap, not the shader.

## All 31 Inspector controls

| Property | Default | What it does |
|---|---|---|
| Hot colour (crack core) | (1, 0.95, 0.62) | White-hot colour at the centre of the hottest cracks. |
| Mid colour (molten) | (1, 0.42, 0.02) | Main molten orange. Also tints the glow spill. |
| Cool colour (cooling edge) | (0.45, 0.05, 0) | Deep red where lava is nearly solid. |
| Mode (Bubbly / Settled / Flowing) | Flowing | Behaviour selector — see Modes above. |
| Basalt albedo (sRGB) | texture | sRGB albedo map for the crust. |
| Basalt normal map | texture | Tangent-space normal detail for the crust. |
| ORM packed (R=AO G=Roughness B=Metalness) | texture | R=AO, G=Roughness, B=Metalness (0 throughout in the supplied file). sRGB OFF. |
| Texture scale (repeats per plate) | 2 | Texture repeats per crust plate. Range 0.1–8. |
| Normal map strength | 1 | Strength of the normal-mapped crust detail. |
| Crust tint (over albedo) | (1, 0.96, 0.92) | Tint multiplied over the albedo. |
| Crust tint 2 (plate variation) | (0.55, 0.48, 0.42) | Darker plate-variation tint. |
| Flow speed (m/s) | 0.12 | How fast the crust skin drifts. 0 = still. |
| Flow direction (degrees) | 35 | Drift direction. 0° = +X, 90° = +Z (world mode). |
| Pattern scale (plates per metre) | 0.55 | Plate density; range 0.1–4. Higher = smaller plates. Per metre in World-space mode, per UV unit in UV mode. |
| Crust coverage | 0.62 | How closed the crust is. 1 = hairline seams only. |
| Crack width | 0.10 | Base crack width before heat zones widen it. |
| Heat intensity (emissive) | 2.0 | Emissive brightness of the melt — the channels clearly glow. |
| Lava colour (sweep all colours) | 0 | Big colour slider: 0 = natural orange, then sweeps yellow → green → blue → purple → red → back to orange at 1. Rotates the whole melt ramp and glow spill; crust colours are untouched. |
| Heat pulse speed | 0.6 | Speed of the slow per-plate heat breathing. |
| Heat pulse amount | 0.25 | Strength of that breathing. 0 = steady. |
| Domain warp amount | 0.9 | How much crack channels wander. 0 = straighter cracks. |
| Crust texture amount | 0.9 | Blend of the PBR texture set over flat tint; 0 = untextured. |
| Edge cooling amount | 0.35 | How much the rim cools toward dark crust. |
| Edge cooling radius (local units) | 8 | Local-XZ distance from the object origin where cooling completes; range 0.5–50. Local mesh units, not world metres. |
| Crack glow spill on crust | 0.7 | Warm light the cracks throw onto nearby crust. |
| Crust bump strength | 0.8 | Relief shading on the crust plates. |
| Molten specular sheen | 0.6 | Directional-light glint on the melt only. |
| World-space pattern (ignore UVs) | off | On: pattern from world XZ metres, UVs ignored. |
| Vertex displacement (wobble / drift) | on | Selectable: travelling waves along Flow direction so the surface wobbles and drifts that way. Needs a subdivided mesh. |
| Displacement amount (m) | 0.12 | Height of the wobble along the vertex normal, in local units (metres at object scale 1). |
| Displacement speed | 0.5 | How fast the waves travel along Flow direction. |

## Performance — optimisation findings (2026-12-17)

Findings first: the default look is unchanged, no controls were added
or removed, and the only shader changes are identical-output
exact-zero gates plus one hash reuse (below). Unity 2022.3.22f1
compile and Quest frame time are **unverified**, so no speed gain is
claimed — profile in headset. The pre-pass file was 19,934 bytes,
SHA-256 `cf073e376a043592196c23e2431bc81984670b601fd6e2b463bdc4bd934e6bce`;
the snapshot hashes are recorded here for comparison. All 31
properties, ranges and defaults are unchanged, so saved materials keep
their values. **Baseline risk:** the visual check of the pre-pass
baseline is still outstanding and unverified; the default look is the
thing to judge first, and this pass does not change it. A later accuracy
pass corrected the Edge cooling radius label to local units and header
text only — no code, property name, range or default changed.

Where the cost is (counted from the code, not measured): per pixel,
11 three-octave value-noise FBM calls (domain warp ×2, ridged crack
channels ×2 scales, crack erosion, plate variation, heat zone, pool,
crust detail, bump gradient ×2) = 33 value-noise evaluations = 136
hash evaluations including the grain noise, plus 3 texture samples
(512×512 albedo, normal, ORM — one projection, world-XZ or UV; there
is no triplanar, so not 9 samples), a `pow` for temperature, an `exp`
for glow spill, a specular `pow`, one directional light + ambient/SH
and shadow attenuation, in one opaque forward pass plus a
shadow-caster pass. Bubbly mode adds a 3×3 bubble-cell search per
pixel (and per vertex when displacement is on); Settled/Flowing skip
it. Vertex displacement, when on, costs one FBM per vertex — Settled
still computes it at 0.15 strength, because the small wobble is the
look. Cost scales with screen coverage: a lake filling the view pays
the full per-pixel cost on every covered pixel, near or far; crust
and melt are both shaded everywhere and blended, with no early-out.
Emission itself is cheap (a colour ramp and multiply); the noise
that shapes it is the cost. Variants come only from
`multi_compile_fwdbase` and `multi_compile_fog`; Mode, World-space
and Vertex displacement are runtime uniform branches, not keywords,
so both paths live in every variant.

What changed: features set to exactly 0 now skip their work instead
of computing it and multiplying by 0 — Domain warp amount (2 FBMs),
Crust bump strength (2 FBMs), Crust texture amount (albedo + normal
samples; ORM too when Molten specular sheen is also 0, because ORM
blue tints the specular), Crack glow spill (the `exp`), Molten
specular sheen (the `pow`), Heat pulse amount (the `sin`), Edge
cooling amount (the radius falloff). Crust texture amount at exactly
1 skips the grain noise the blend discarded. Lava colour at exactly
0 — the default — skips both hue rotations, which returned their
input unchanged; that is the one gate that fires at the defaults.
Bubbly's bubble search reuses a hash it already computed instead of
rehashing. Each gate removes only a term multiplied by that exact 0
(or an identity rotation), so output is identical at every setting.
No half precision was added and existing precision is untouched; no
toggle was converted to a keyword, so saved materials are safe. The
gates are uniform branches: the code for both paths is still in the
shader, and whether the Quest compiler skips the work as expected is
part of what headset profiling would confirm.

What was not changed, and why: FBM octaves, the two crack scales,
warp/heat/pool fields, texture size and the bump gradient all shape
the current look, so cutting them would be a quality change, not an
optimisation. Triplanar was not added (it would triple the texture
samples and the pattern work for steep faces; UV mode is the existing
route there). A crust/melt early-out was not added: both sides feed
the blend, and branching on the mask risks mip/derivative artefacts
for an unmeasured gain. The shadow-caster pass still does not apply
vertex displacement, so a displaced surface casts its undisplaced
shadow — unchanged from before; for a flat lake you can turn Cast
Shadows off on the MeshRenderer (opt-in below).

Opt-in trade-offs (all default to the current look): set any feature
you do not need to exactly 0 — it is now genuinely skipped (0.01
still pays full price); Crust texture amount 0 also drops the two
texture samples, at the cost of the untextured flat crust. Turn
Vertex displacement off on unsubdivided or distant surfaces. Turn
Cast Shadows off for a flat lake that nothing needs shadows from.
Cap the three textures at 256 in their import settings to quarter
their GPU memory (about 116 KiB each at 512 ASTC 6×6 before mip
maps, by format arithmetic, not measurement), at the cost of softer
crust detail. Limit screen coverage — one hero lake, not every
surface. Lower Pattern scale does not reduce per-pixel cost; it only
changes plate size.

Baseline check in Unity/headset: import with no Console errors and
no pink material; default material looks identical to the pre-pass
file; warp/bump/glow/specular/pulse/edge/texture set to exactly 0
one at a time each remove only their feature and return unchanged
above 0; Bubbly domes still swell and burst; profile a view-filling
lake, then the same view with unused features at 0 — that on-device
comparison is the only real gain figure.

## Limits

- The surface is flat: crust plates have bump shading, not real height.
  Silhouettes stay smooth.
- Vertex displacement is per-vertex and needs a subdivided mesh; on an
  unsubdivided mesh turn it off. No tessellation (Quest cost).
- World-space mode stretches on steep/vertical faces; use UV mode there.
- Edge cooling is radial in local XZ from the object origin, in local
  mesh units, not distance to the mesh edge; irregular pools cool in a
  circle.
- One directional light plus ambient; extra point/spot lights do not
  light the crust (the emissive melt does not need them).
- It does not emit real light into the scene. Add a baked or real-time
  orange point light above the lava if nearby objects should glow.

## Troubleshooting

- **Magenta/pink surface** — shader failed to compile or wrong pipeline.
  Confirm Unity 2022.3 Built-in RP, the file is under Assets, and read
  the Console errors. Re-download if the file may be corrupted.
- **Plates enormous / microscopic** — Pattern scale vs your UVs. In UV
  mode the pattern follows UV units and Pattern scale caps at 4 in the
  Inspector, so scale the UVs up in the modelling app if plates are
  still too large; or tick World-space pattern for metre-true sizing on
  flat geometry.
- **Pattern stretches down a slope** — you are in World-space mode on
  steep geometry. Switch to UV mode (Route C).
- **Flow runs backwards** — add 180° to Flow direction.
- **Whole surface glowing, no crust** — Crust coverage too low or Crack
  width too high. Raise coverage toward 0.7, lower crack width.
- **Crust pitch black** — the scene has no directional light/ambient, or
  crust colours are near black. The melt is emissive and unaffected;
  add scene lighting for the crust.
- **Seams shimmer at distance** — procedural pattern with no mip-mapped
  texture. Lower Pattern scale or Detail amount on distant surfaces.

## AI implementation notes

- Shader name: `Quest/Lava`. File: `LavaQuest.shader`, single file, no
  dependencies beyond Unity's built-in includes.
- Built-in Render Pipeline only. Do not convert to URP/HDRP silently;
  a conversion is a different shader.
- Property names are stable API: `_Mode`, `_AlbedoMap`, `_NormalMap`,
  `_ORMMap`, `_TextureScale`, `_NormalStrength`, `_HotColor`, `_MidColor`, `_CoolColor`,
  `_CrustColor`, `_CrustColor2`, `_FlowSpeed`, `_FlowAngle`,
  `_PatternScale`, `_CrustCoverage`, `_CrackWidth`, `_HeatIntensity`, `_ColourShift`,
  `_PulseSpeed`, `_PulseAmount`, `_WarpAmount`, `_DetailAmount`,
  `_EdgeCooling`, `_EdgeRadius`, `_GlowAmount`, `_BumpStrength`,
  `_Specular`, `_WorldSpace`,
  `_VertexDisplacement`, `_DisplacementAmount`, `_DisplacementSpeed`.
- Setting values from a script/animation: use `material.SetFloat` /
  `SetColor` / `SetTexture` with those names; `_WorldSpace` is 0 or 1;
  `_Mode` is 0 = Bubbly, 1 = Settled, 2 = Flowing.
- Flow direction: 0° = +X, increasing toward +Z (world mode) or +V
  (UV mode). Pattern drifts toward that direction.
- Edge cooling is radial in local XZ, completing at `_EdgeRadius` local
  mesh units, not world metres (a scaled Unity Plane is still 10 units
  wide locally). Pattern scale caps at 4 in the Inspector.
- Do not add GrabPass, depth texture, tessellation or transparency for
  Quest builds; the opaque single-pass design is deliberate.
- Unity compile and Quest frame time are unverified; state that plainly
  rather than claiming tested performance.
