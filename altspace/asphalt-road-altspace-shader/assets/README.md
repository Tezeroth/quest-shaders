# Asphalt Road — AltspaceVR (URP port)

AltspaceVR port #28 of Quest/AsphaltRoad (Quest Shader #28). One
drag-and-drop procedural asphalt / tarmac smart material: bitumen
binder with soft-edged aggregate stones, layered branching fissure
cracks a few millimetres wide, tyre-polished lanes, oil stains,
dirt, sun fade, a gutter channel, painted road markings (None /
Centre dashes / Edge lines / Centre + edges / Double yellow /
Car-park bays / Zebra crossing / Runway / Cycle lane — 9 marking
types) and a wet sheen, in 8 presets. **No Voronoi, no cells, no
slabs, no crosshatch:** grain layers are domain-warped noise and
are deliberately NOT rotated against each other (rotated crisp
layers interfered as a woven crosshatch — removed in the VRChat
original and kept removed here), cracks are ridged-noise contours,
and anti-repeat is two-scale domain warp plus macro patch
variation (tone, aggregate density, stone warmth, roughness over
~16 m and ~3.5 m patches). **No textures in the shader itself,
zero texture taps**; the bundled `city-env.jpg` is only an
optional custom cubemap for a reflection probe (below). Same 35
properties, ranges, defaults and 8 presets as the VRChat version,
rewritten for URP includes and HLSL. **No GrabPass, no Scene
Color, no Scene Depth / depth texture read, no opaque texture,
no stencil block, no tessellation, no runtime scripts** — one
opaque forward pass plus ShadowCaster and DepthOnly (drain holes
discard in all three). 1 Unity unit = 1 m.

**Read this first:** four things decide whether this works.
1. **The road stays matte; shine lives only in puddles.** Wet
   Sheen is damp darkening only — roughness is floored at 0.62,
   the wet target is 0.70, the final clamp is 0.62–1.0, and the
   reflection-probe term is faint and heavily blurred (×0.10,
   probe roughness floor 0.75). The asphalt never mirrors, even
   at Wet Sheen 1, even under oil stains (oil gloss is direct
   specular only; the roughness clamp still applies). Standing
   puddles, ripples and the sharp reflection are the **separate
   `Altspace/RainFloor` overlay** (Altspace port #2, its own
   download — it is **not** in this package and was not in the
   VRChat asphalt zip either): a plane over the wet area only,
   exactly **+0.015 m** above the road, which already sets
   `Offset -1, -1` itself. Route D. A sharp reflection across the
   whole dry road is not this shader — look for an oversized rain
   plane.
2. **Road Angle first.** Default Projection is World XZ
   (drag-and-drop, no UVs): drag the material onto the road mesh,
   set Road Width (kerb face to kerb face, metres) and Road
   Centre X (world X of the centre). Road along +Z → Road Angle
   stays **0**; along X → 90; diagonal → turn until the centre
   line runs down the road. A non-zero angle on a +Z road rotates
   markings and grain together and reads as a diagonal pattern —
   if you ever see a diagonal, check this number first. Aggregate
   Amount defaults are deliberately low (0.32–0.48 per preset,
   Tar & Chip 0.66); 0.58+ on Wet City/Fresh means an old shader
   copy. Kerbs are raised geometry with their own concrete
   material (preview kerbs 0.15 m wide × 0.125 m high are viewer
   geometry) — never put the asphalt material on the kerb.
3. **Keep the Editor folder.** It adds the 8-preset dropdown
   (`Editor/AsphaltRoadAltspaceShaderGUI.cs`), the bake-down
   window (`Altspace > Bake Asphalt Road`) and the slim exporter
   (`Altspace > Export Slim Asphalt Road Shader`). All
   editor-only: C# does not run in published Altspace worlds, but
   the values they write live in the material and upload with it.
   Without it the shader still works — type preset values from
   Preset values below. It must sit in a folder named `Editor`
   inside `Assets`.
4. **Lighting is main directional + additional lights + ambient
   + reflection probe.** It **receives the main directional
   light's shadow** and casts shadows (drain holes cut the shadow
   too). Point/spot lamps light it in Forward (Quest: at most 4
   extra lights per object, only the main directional casts
   shadows); a realtime spotlight's pool and moving glint are
   direct GGX specular, not the probe. The baked Reflection
   Probe (1–1.5 m above the road, box over the stretch) gives the
   road only a faint blurred hint — correct, it is matte — but
   the puddle overlay reflects it sharply, so the probe is what
   makes a wet street look wet (Route C). Ambient is scene SH —
   there is **no lightmap sampling** in this port (a stated
   deviation: the VRChat original sampled lightmaps), so baked
   light/shadow detail does not land on the road itself. Plan
   scene lighting around that, or bake the road down to URP Lit
   (Route G), which does sample lightmaps.

**Not verified:** not compiled in Unity 6000.3.21f1, not Altspace
Builder upload-validated, in-Altspace look and Quest frame time
not measured (see Verification status). Unity, Altspace and
Quest testing still needs doing in those environments.

## Target workflow (checked 16 Dec 2026)
- Relaunched AltspaceVR Creator SDK **4.0.46** (SideQuest package
  registry, published 13 Dec 2026; deep-research recheck 16 Dec
  2026 against official altvr.app docs + SideQuestVR/CreatorSDK
  docs). GitHub main/docs may lag (4.0.44/4.0.45 wording) —
  installer/registry is authoritative for latest.
- Unity **6000.3.21f1** exactly, URP **17.4.0**, Universal 3D
  template. Android + Windows Build Support (spaces build for
  both). Linear colour space, .NET Standard 2.1, Active Input
  Handling Both (restart Unity after changing it).
- Forward rendering on Quest; Forward (suggested) or Forward+ on
  Windows. This shader's additional-light loop runs in Forward;
  in Windows Forward+ lamps will not light the road (main
  directional, ambient and probe still do) — use Forward on
  Windows if lamp response matters.
- Custom URP shaders are supported in worlds. Hand-written
  shaders must pass the eye index or they render in one eye only
  — the stereo macros are in this `.shader` file, in every pass,
  where the Builder VR-shaders check can read them. Flat-screen
  Play mode does not reveal a one-eye problem; check in headset.
- Quest opaque/depth screen textures are **OFF**: Scene Color /
  Scene Depth effects do not work there. This shader never reads
  them. It does not write passthrough stencil bit 128.
- The 15-shader `BS/Mobile/...` Safe restriction applies to
  other players' avatars/inventory, **not** world scene
  materials — it does not block this shader in a world.
- Builder sign-in: Creator SDK > Builder, **Sign in** opens
  altvr.app/link with a code; building works signed out, uploads
  need sign-in. Build output is `Assets/WebRoot/asset.world`.
  Builder-created worlds are **Private** by default.

## Custom shaders in AltspaceVR (documented)
Custom URP / Shader Graph shaders work in worlds subject to the
stereo and screen-texture rules above. Built-in RP shaders
(including the VRChat `Quest/AsphaltRoad` file) render **pink**
in URP and are flagged by the Builder Materials check — do not
drop the VRChat file into an Altspace project. C# scripts do not
run in published worlds; the Editor scripts are the exception that
proves it — they only write material values / bake textures /
export a shader copy in the editor. Keep **Strip Unused
Variants** ticked and **Probe Blending** / **Box Projection** on
in URP assets including Android, or baked probes will not
blend/box-project even though the app has both on. Your
project's URP assets decide which shader variants the world
carries.

## Files
- `AsphaltRoadAltspaceURP.shader` — Shader
  `Altspace/AsphaltRoad`. No texture slots.
- `Editor/AsphaltRoadAltspaceShaderGUI.cs` — 8-preset dropdown.
  Keep in an `Editor` folder inside Assets. Renamed from the
  VRChat `AsphaltRoadShaderGUI` so both can sit in one project;
  preset names/values/logic identical.
- `Editor/AsphaltRoadAltspaceBakeWindow.cs` — `Altspace > Bake
  Asphalt Road`: bakes one stretch to Albedo/Normal/Mask PNGs
  (Route G).
- `Editor/AsphaltRoadAltspaceSlimExport.cs` — `Altspace > Export
  Slim Asphalt Road Shader`: writes a ticked-features-only copy
  `Altspace/AsphaltRoadSlim` (Route F).
- `city-env.jpg` — photographic equirectangular cityscape
  (2048×1024, Potsdamer Platz by Poly Haven, CC0 as stated in
  the VRChat package; provenance not independently re-verified
  in this port). Optional: import as a probe Custom Cubemap
  (Route C) or feed the RainFloor overlay's custom cubemap. The
  web preview reflects it in the rain puddles only; the road
  underneath stays matte. Not sampled by this shader.
- `README.md` — this file.
- No mesh, no generator, no zip required. The rain-puddle
  overlay is a separate shader (`Altspace/RainFloor`, port #2)
  with its own download — not duplicated here.

## Properties (identical names/labels/ranges/defaults to VRChat version)
35 properties, property lines identical to the VRChat original
(script-checked 16 Dec 2026), including the `[Enum(...)]`
marking/hole/projection/cull attributes. There is no `_Preset`
property in either version — the preset dropdown is Editor GUI
state that writes the values below, and it sets **all 33**
visible values (unlike some series shaders, nothing is left
alone). `_BakeMode`/`_BakeMetres` are hidden and driven by the
bake window. `_Cull` is render state only (`Cull [_Cull]`), not
read in shader code.

| Property | Label | Range | Default |
|---|---|---|---|
| _MarkingType | Marking Type | None/Centre dashes/Edge lines/Centre + edges/Double yellow/Car-park bays/Zebra crossing/Runway/Cycle lane | 4 Double yellow |
| _MarkingColor | Marking Colour | colour | (0.910, 0.902, 0.875) ≈ #e8e6df |
| _MarkingColor2 | Marking Colour 2 | colour | (0.949, 0.761, 0.188) ≈ #f2c230 |
| _MarkingWear | Marking Wear | 0–1 | 0.3 |
| _MarkingWidth | Marking Width Scale | 0.4–2.5 | 1 |
| _RoadWidth | Road Width (m) | 2–20 | 7.3 |
| _RoadCentre | Road Centre X (m) | −20–20 | 0 |
| _RoadAngle | Road Angle (deg) | −180–180 | 0 |
| _BaseColor | Base Colour (bitumen) | colour | (0.125, 0.133, 0.153) ≈ #202227 |
| _StoneColor | Stone Colour (aggregate) | colour | (0.361, 0.376, 0.400) ≈ #5c6066 |
| _AggregateAmount | Aggregate Amount | 0–1 | 0.38 |
| _AggregateScale | Aggregate Grain Scale (per m) | 20–180 | 85 |
| _CrackAmount | Hairline Cracks | 0–1 | 0.12 |
| _CrackScale | Crack Density (per m) | 0.4–4 | 1.6 |
| _GutterWidth | Gutter Width | 0–0.2 | 0.07 |
| _ReliefStrength | Relief Strength | 0–2 | 0.55 |
| _Roughness | Roughness (matte floor 0.62) | 0.62–1 | 0.8 |
| _Seed | Seed | 0–50 | 11 |
| _TyreWear | Tyre Wear | 0–1 | 0.5 |
| _Dirt | Dirt & Grit | 0–1 | 0.3 |
| _OilStains | Oil Stains | 0–1 | 0.35 |
| _SunFade | Sun Fade | 0–1 | 0.1 |
| _Wetness | Wet Sheen | 0–1 | 0.85 |
| _HoleOn | Cut Drain Holes | Off — solid road / On — cut holes for grids | 1 On |
| _HoleAcross | Hole Across | 0.02–0.98 | 0.93 |
| _HoleAlong | Hole Along (m) | −20–20 | 2 |
| _HoleWidth | Hole Width (m) | 0.15–1.5 | 0.45 |
| _HoleLength | Hole Length (m) | 0.15–2 | 0.6 |
| _HoleRepeat | Hole Repeat (m) | 0–30 | 8 |
| _Projection | Projection | UV / World XZ (drag-and-drop) / Triplanar | 1 World XZ |
| _UVScale | UV Scale (m) | 1–40 | 8 |
| _TriplanarSharpness | Triplanar Sharpness | 1–16 | 6 |
| _Cull | Cull (Back = one-sided) | Off/Front/Back | 2 Back |
| _BakeMode | Bake Mode (hidden) | 0 off / 1 albedo / 2 normal / 3 mask | 0 |
| _BakeMetres | Bake Metres Across (hidden) | metres | 8 |

A new material is the Wet City Street defaults above (double
yellow, World XZ, Wet Sheen 0.85, drain holes on, Road Angle 0,
Aggregate 0.38) before any preset is picked — drag it onto a
road mesh, set width/centre, and it already reads as a damp city
street. Add the RainFloor overlay (Route D) for actual puddles.

## How it works
Surface maths is closed-form in the projection plane, in metres.
Anti-repeat first: a two-scale domain warp bends every noise
field, and macro fields (~16 m and ~3.5 m patches) vary tone,
aggregate density, stone warmth and roughness from place to
place, so there is no uniform tile for the eye to lock onto —
nothing is rotated against anything else. Aggregate is two
soft-edged grain layers (coarse ~2 cm, fine ~8 mm, thresholds
drifting with the macro patches) plus sparse pale speckle and
dark pits, footprint-faded so distant tarmac settles instead of
sparkling; relief is deliberately gentle derivative bump (strong
relief over fine grain is what turned sheen into a woven
pattern), fading 6–18 m. Cracks are layered fissures: a main
ridged-noise contour family plus a finer layer whenever cracks
are on, a second crossing family above Crack Amount 0.30
(intersections read as branches) and micro hairlines above
0.50, each a few millimetres wide with
a true metric distance from the field gradient, broken into
tapered segments, clustered in worn patches, dark recessed core
with a broken pale worn edge. Tyre wear wanders sideways, changes
width and fades in and out over metres (never constant one-way
streaks); with car-park bay markings it becomes patchy aisle
turning scuff plus per-bay mouth polish instead of lanes. Oil,
dirt (heavier toward the kerbs), sun fade and the gutter channel
layer under the painted markings; marking paint erodes so
aggregate breaks through. Wet Sheen darkens damp patches and
pulls roughness toward 0.70 — matte throughout. Drain holes are
a rounded-rectangle SDF in road space with a dark crumbled rim.
Lighting is dielectric GGX (F0 0.04, bitumen and paint) with the
original formula. Every optional layer is gated by a uniform
amount: Aggregate/Cracks/Wear/Dirt/Oil/Fade/Gutter/Wet at 0,
Marking Type None and Cut Drain Holes Off skip that layer's
maths (and remove its look — these are not default-off opt-ins;
the shipped defaults and presets set the amounts listed below).
There are deliberately no shader keywords for features: 10
keyword features would be up to 1024 variants, and a uniform
gate saves no variants or compile time — the code stays in the
one program and saved materials keep working. Slim export
(Route F) strips unticked code by preprocessor instead.

## Baking / World XZ vs UV vs triplanar vs hybrid — which, and why
Plainly, the projection routes and the bake choice. Note this
shader's default is World XZ (drag-and-drop road), the opposite
of a rug/fabric shader: every preset sets Projection = World XZ,
so there is no mode to fix up after picking one.

| | World XZ (default, Route A) | UV (Route B) | Triplanar (Route B) | Hybrid |
|---|---|---|---|---|
| Best for | Flat roads/car parks/runways, no UVs, markings in true metres | One modelled stretch with a clean unwrap; moving pieces | Road with visible sides/ramps/steps, no usable unwrap | A whole world |
| Setup cost | None: drag on, set Width/Centre/Angle | UV x across road 0–1, y along; UV Scale = metres across UV 0–1 | None: drag on, same road frame | Split by surface |
| Shading cost | Surface once — cheapest per pixel | Surface once | Surface per contributing axis (flat road 1, curves/sides 2–3; axes under 1% weight skipped) | Each surface on its cheapest correct route |
| Gains | Markings/gutter/holes in metres, flows across meshes at world position | Pattern sticks when the mesh moves; bake route aligns | Grain on every face, no stretched sides | — |
| Watch out | World-anchored: moving meshes swim; grain stretches on vertical faces (markings fade there, grain does not — keep asphalt off kerbs) | Stretched UVs stretch grain/markings; Road Width/Centre/Angle do not move UV markings (uv.x is across) | World-anchored; markings/holes only on the top projection; 2–3× cost on curved geometry | Two materials to keep matched (same values) |

**Bake-down vs procedural:** this shader is procedural — all 8
presets cost zero texture memory (each material is a few hundred
bytes of parameters), markings/colours/wear/wetness stay live,
and the cost is fragment maths (see Cost / limits). The included
bake window (Route G) renders **one fixed stretch** to
Albedo/Normal/Mask PNGs for a plain URP Lit material: at 1024²,
three compressed textures are roughly 1–2 MB with mips (2048²
roughly 4–8 MB; exact size depends on compression format Unity
picks for Android — check the import preview). Baking trades
that memory for near-zero per-pixel procedural cost and
mipmapped distance behaviour, and freezes markings, wear, dirt
and wetness into the bake; it does not tile (wrap Clamp), drain
holes survive only as alpha-clipped Lit, the Mask needs
repacking for Lit, and puddles still need the RainFloor overlay
above the baked road. Slim export (Route F) is the middle path:
same look, unticked feature code removed. Neither baked nor slim
is claimed to beat procedural in frame time without profiling
your scene in headset — procedural spends maths, baked spends
memory and bandwidth. Note this shader does not sample
lightmaps, so a Lit bake-down is also the route if baked
lightmap/AO detail on the road itself is essential (Lit does
sample lightmaps).

## Setup — common prerequisites (once)
Tick each step as you go. Routes A–G then restart numbering.
1. Install Unity **6000.3.21f1** exactly (Unity Hub; Android +
   Windows Build Support modules). Another patch can silently
   cap the SDK or fail to load in the app.
2. Create/open the Altspace project (Universal 3D template for
   new projects); install Creator SDK **4.0.46** (installer or
   Package Manager Update) and confirm **Creator SDK > Setup**
   shows the current SDK version.
3. Run **Creator SDK > Setup > Fix All** once: Forward on Quest,
   Linear colour space, .NET Standard 2.1, Active Input Handling
   Both (restart Unity if it changed), SDK layers/tags.
4. Confirm in the URP assets (including Android): **Strip Unused
   Variants** ticked, **Probe Blending** and **Box Projection**
   on. Do not hand-tune the rest of the URP assets.
5. Drag `AsphaltRoadAltspaceURP.shader`, the `Editor` folder,
   `city-env.jpg` and this README into `Assets` (keep the three
   `.cs` files inside a folder named `Editor`). Wait for
   compile; Console must show no shader or script errors. Pink
   material = wrong file (the VRChat Built-in shader) or compile
   error — check Console first.
6. Create the material: right-click in Project > Create >
   Material, select it, set Shader dropdown to
   **Altspace/AsphaltRoad**.
7. Pick a **Preset** at the top of the Inspector and click
   **Apply preset (overwrites values below)** (8 presets; needs
   the Editor folder — without it, type values from Preset
   values below). A preset overwrites **all 33** visible values,
   including Road Width/Centre/Angle and Projection — set your
   road's width/centre/angle **after** applying. Check: Road
   Angle = **0**, Aggregate Amount = **0.38** (Wet City) or
   **0.34** (Fresh Tarmac). Aggregate 0.58+ means an old shader
   copy — re-download.
8. Know your road's three numbers before Route A: **width in
   metres** kerb face to kerb face, **world X of its centre**,
   and **which way it runs** (along +Z, along X, or diagonal).
   Mesh scale must be real-world metres; a flat plane is fine —
   no UVs needed for World XZ.
9. Scene lighting minimum: one directional light (main, casts
   the shadow this road receives), ambient set, and a Reflection
   Probe (Type **Baked**, then bake) over the stretch (Route C).
   Realtime probes do not update on Quest.
10. Keep World-XZ/triplanar roads within ~200 m of the world
    origin and static; plan UV mode for anything that moves, and
    duplicate the material per road stretch (different
    width/markings cannot be one material at once).

## Route A — Road in World XZ + kerbs (default, numbering restarts)
1. Drag the material onto the road mesh (Scene view, or the
   MeshRenderer Materials slot). Leave Projection = **World XZ**
   — cheap, drag-and-drop, no UVs. Do not pick Triplanar unless
   road sides are visible; it samples up to three times.
2. Set **Road Width** to the kerb-to-kerb width in metres.
   Markings, gutter, tyre lanes and drain holes all live inside
   this width, so a wrong width puts lines in the wrong place
   even when everything else is right.
3. Set **Road Centre X** to the world X of the road's centre (0
   if centred on the origin; in road space after Road Angle
   rotation — for a diagonal road, centre the unrotated frame
   first, then angle).
4. **Road Angle:** road along world **+Z → leave 0**; along
   **X → 90**; diagonal → turn until the centre line runs down
   the road. Diagonal grain/markings on a straight road = this
   number, check it first.
5. Choose **Marking Type** (None is a plain road) and set
   **Marking Wear** to match the road's age — fresh paint on a
   worn road looks wrong. Marking Width Scale is line width
   only; it does not move lines.
6. Kerbs: run the road mesh right to the kerb face (no gap, no
   verge strip showing). Build each kerb as its own long box
   **0.15 m wide × 0.125 m high** (standard UK upstand), top
   0.125 m above the road, plain concrete material (URP Lit,
   grey, Smoothness ~0.1) — **never the asphalt material**: on
   the vertical face world-projected grain stretches, on top it
   would paint markings. Tuck the kerb box **0.02 m into** the
   road edge and the pavement 0.02 m over the kerb back at
   kerb-top height, so no hairline gap opens at glancing angles.
   Dropped kerbs are geometry only (lower that segment to
   0.01–0.02 m upstand, ramp the pavement). Optional fake only if
   geometry is impossible: flat 0.15 m concrete strip + Gutter
   Width darkening — no silhouette, no step, no shadow line; a
   real box always looks better, and Relief cannot fake a kerb.
7. Tune only if needed: **Aggregate Amount** (defaults are
   deliberately low; raise slowly), **Hairline Cracks** (keep
   sparse), **Tyre Wear / Dirt / Oil / Sun Fade / Wet Sheen**.
   Anything you do not want, set to exactly **0** so its maths
   does not execute on Quest. Mark the kerb/pavement/scenery
   Static (Reflection Probe Static + Contribute GI) for Route C.
8. Check from above and at eye height along the kerb: markings
   inside the kerbs, centre line down the middle, gutter and
   yellow lines parallel to the kerb face, grain with no
   direction or woven pattern, no asphalt on the kerb, no
   markings climbing the face. Lines off to one side = Road
   Centre X or Road Width. Diagonal = Road Angle. Crosshatch =
   old shader copy (prerequisite 7). Done — Routes C/D/E as
   needed, then upload check.

## Route B — UV or Triplanar road (numbering restarts)
1. Pick UV only for a modelled stretch with a clean unwrap
   (uv.x across the road 0–1, uv.y along it) or a moving piece;
   pick Triplanar only when sides/ramps/steps must carry grain
   without stretched UVs. Otherwise stay on Route A.
2. UV: set **UV Scale** = metres covered by UV 0–1 (default 8;
   for markings to sit right, UV Scale across should match the
   stretch's real width mapping — markings read uv.x as across
   0–1 and uv.y×UV Scale as metres along). Road Width still
   scales marking line width; Road Centre/Angle do not move UV
   markings.
3. Triplanar: Road Width/Centre/Angle work exactly as Route A;
   markings and drain holes live on the top (XZ) projection
   only, sides get plain grain. **Triplanar Sharpness** 6
   default; raise for crisper axis changes, lower for softer
   blends on curves. On a flat axis-aligned road it does
   near-nothing — and costs one sample, axes under 1% skipped.
4. Cull: **Back** (default) for closed road meshes. Cull Off
   only where the underside genuinely shows (bridge deck edge,
   raised slab) — a flat plane with Cull Off shows the road
   mirrored from below; decide deliberately.
5. Confirm the mesh is static and within ~200 m of origin for
   Triplanar (world-anchored, swims if moved); UV pieces may
   move with their pattern.
6. Check sides/edges at a low angle: grain unstretched, no
   markings wrapping onto vertical faces, holes only in the top
   surface. Then Routes C/D/E as needed.

## Route C — Reflection probe + city-env.jpg (numbering restarts)
The road is matte, so the probe gives it only a faint blurred
hint — but the puddle overlay reflects the probe sharply, so
this route is what makes wet roads look wet. A baked probe is a
**cubemap snapshot** from the probe's position: it captures
visible geometry (buildings, sky, emissive lamp heads), not
lights themselves. The two steps that get missed are **Static
flags** (step 2) and **rebaking after changes** (step 10).
1. Finish the surroundings first — buildings, lamps, kerbs,
   signs — because the probe photographs them. Anything added
   later is missing from reflections until you rebake.
2. Select scenery that should appear in reflections and tick
   **Static** (or at least **Reflection Probe Static** +
   **Contribute GI** in the Static dropdown). A Baked probe
   **does not capture objects without Reflection Probe Static**
   — the usual empty-probe cause. Lamp heads get an emissive
   material (Emission above 1 to read bright); the emissive head
   is what reflects, the spotlight itself has no visible
   geometry.
3. **GameObject > Light > Reflection Probe.** Position it
   **1–1.5 m above the road surface, near the middle of the
   stretch**, over the carriageway — not inside a lamp, wall or
   under a canopy unless that canopy is the area it serves.
4. Type = **Baked** (never Realtime on Quest — realtime probes
   do not update there). Importance 1, Intensity 1 unless
   overlapping probes need a priority order.
5. Tick **Box Projection**. Box Size covers the stretch (X =
   road + pavements, Y = ~4–6 m, Z = stretch length); Box Offset
   centres it (relative to the probe). One probe per distinct
   lighting area — open street, canopy, car park each get their
   own, boxes overlapping slightly to blend. Probe Blending/Box
   Projection must also be on in the URP assets (prerequisite 4).
6. Capture: **Resolution 128** is enough for a matte road and
   puddles on Quest (256 only for a hero wet street; every step
   up quadruples cubemap memory), **HDR on**, Near 0.1, Far far
   enough to include buildings/sky (100–300 m), Culling Mask
   Everything, Clear Flags/Background default (skybox).
7. Road MeshRenderer: **Reflection Probes = Blend Probes and
   Skybox** (outdoor) or **Blend Probes** (covered). Off = probe
   ignored. Anchor Override only if the mesh centre falls
   outside the probe box. Same check on the rain overlay plane
   (Route D).
8. Bake: **Bake** at the bottom of the probe Inspector, or
   Lighting window > Generate Lighting for lightmaps + all
   probes. Check the cubemap preview: street/sky/lamp heads
   visible. Black = Static flags or Far plane; inside geometry
   = probe position.
9. Check on the road: dry asphalt = faint blurred hint only
   (correct — matte); puddles sharp. Flat grey puddles = probe
   not baked / renderer Off / box not covering the road. Lights
   separately: a **realtime** spotlight adds pool + moving glint
   (few, short-range, shadowless on Quest); a **baked/mixed**
   spot bakes its pool with no moving glint. Neither updates the
   probe — a flickering lamp will not flicker in puddles.
10. **Rebake after any change** to scenery, lamp positions,
    emissive values or skybox. A baked probe never updates
    itself; a stale probe is the most common "reflections look
    wrong" cause.
   *Custom cubemap alternative* (bundled `city-env.jpg`, for a
   world with no modelled surroundings or a quick wet-street
   look — it will not match your geometry; baked is correct,
   custom is a backdrop): import `city-env.jpg`, Texture Shape =
   **Cube**, Mapping = **Latitude-Longitude Layout
   (Cylindrical)**, sRGB on, Android Max Size ≤2048 with
   compression on, Apply; create/position/box the probe as
   steps 3 and 5; Type = **Custom**, drag the texture into the
   Cubemap slot, Intensity start 1 (lower if puddles look
   brighter than the street); renderer check (step 7) still
   applies; rotate the probe around Y until buildings line up
   with the road. The same image can instead feed the RainFloor
   overlay's custom cubemap slot — one or the other, not both
   fighting.

## Route D — Rain puddles (separate RainFloor overlay, numbering restarts)
Puddles are **not in this shader**. The asphalt stays solid and
matte; the separate `Altspace/RainFloor` plane floats just above
it and does puddle patches, ripples and the sharp reflection.
Keep **Wet Sheen** moderate underneath so gaps between puddles
still read damp. RainFloor is Altspace port #2 with its own
page/download — get it there; it is not duplicated in this
package.
1. Download/import the RainFloor Altspace shader and make its
   material (its own README governs its properties).
2. Create a plane covering **only the rain-exposed road area**.
   It is transparent, so overdraw is the cost — do not cover the
   whole world with it; shrink it before turning anything else
   down if frame rate suffers.
3. Position Y = road surface height **+ 0.015 m exactly** (road
   at Y 0 → plane at Y 0.015), Rotation 0, 0, 0. Below 0.01 m it
   z-fights and shimmers; above 0.02 m it visibly floats at
   glancing angles. On a sloped road, match the slope and keep
   the 0.015 m offset along the surface normal.
4. Assign the `Altspace/RainFloor` material. It already sets
   `Offset -1, -1` itself — add no offset to the asphalt.
5. Confirm the Route C probe is baked (or custom cubemap set)
   and the overlay renderer's Reflection Probes setting is not
   Off. Flat grey puddles = missing/stale probe; rebake.
6. Check at eye height: reflection lives in the puddles only,
   road between puddles matte damp, no shimmer against the
   road, ripples fade with distance. Shimmer = gap under
   0.01 m; whole-road shine = overlay too big or Wet Sheen
   misread — the asphalt itself cannot mirror.

## Route E — Drain holes + grid mesh (numbering restarts)
1. Set **Cut Drain Holes = On** (Wet City/Back Alley presets
   already do). Holes alpha-clip in Forward (up-facing only),
   ShadowCaster and DepthOnly. Off = solid road, gated free.
2. **Hole Across** 0 = left kerb, 1 = right (0.93 default, in
   the gutter channel in front of the full-height kerb, not in
   a dropped-kerb section); **Hole Along** in metres from the
   road-space origin; **Hole Repeat** every N metres, 0 =
   single hole.
3. **Hole Width/Length are real metres** (default 0.45 ×
   0.60 m gully) — measure your grid mesh and match them. The
   dark crumbled rim is drawn around the cut automatically.
4. Place the grid mesh in the hole, top **0.01–0.02 m below**
   the road surface over a dark recess box, so it reads as a
   gully and does not z-fight the rim.
5. Colliders do not change: the hole is visual only. Give the
   grid its own collider (and the recess walls if players can
   reach in); leave the road collider flat across the
   carriageway unless stepping in is intended.
6. Check: hole edges clean at eye height, light falls through
   the opening (shadow cut), grid seated below the surface, no
   hole on vertical faces or under the kerb. Wrong place =
   Hole Across/Along or Road Width/Centre/Angle (Route A).

## Route F — Slim export (finished road, numbering restarts)
1. Finish the material first (markings/projection/holes and
   feature amounts final); keep the full shader in the project
   for editing.
2. Select the material, open **Altspace > Export Slim Asphalt
   Road Shader** (window title **Slim Asphalt Export**; field
   **Asphalt material**). The toggles and Export button stay
   disabled unless it is an `Altspace/AsphaltRoad` material.
   Ticks start from the material: a feature is ticked when its
   amount is above 0.001 (Markings from Marking Type, so None
   starts unticked; Gutter from Gutter Width; Drain Holes from
   Cut Drain Holes).
3. Under **Include in slim shader**, tick only the features
   this road uses (Aggregate grain / Hairline cracks / Tyre
   wear / Dirt & grit / Oil stains / Sun fade / Gutter channel
   / Wet sheen / Markings / Drain holes), click **Export slim
   shader**. It
   writes `Assets/AsphaltRoadAltspaceSlim/AsphaltRoadSlim_<material>.shader`
   (shader `Altspace/AsphaltRoadSlim`) with only ticked code
   compiled in; marking type, projection and holes lock as
   constants in Forward, ShadowCaster and DepthOnly alike. One
   slim shader name per project: a second export reuses the
   name — rename the shader inside the file for two different
   slim roads.
4. Duplicate the material, set its shader to
   **Altspace/AsphaltRoadSlim** — all Inspector values carry
   over (same 35 properties; the preset dropdown is removed,
   locked features by design). Locked choices need a fresh
   export to change; amounts of kept features stay editable.
5. Put the slim material on the road; compare side by side with
   the full version, including markings, drain-hole shadow and
   Cull behaviour, before deleting anything.
6. Ship the slim material; keep the full shader + Editor folder
   in the project for the next road.
7. Slimming saves instruction cache/compile, not per-pixel
   maths — the executed feature cost is unchanged. Uniform
   gates vs keywords: the main shader gates features (amount 0
   = layer branch not taken, code still in the one program) and
   uses NO feature keywords (10 keyword features = up to 1024
   variants); slim export is how unticked code leaves the
   program entirely.

## Route G — Bake-down to URP Lit (one stretch, numbering restarts)
1. Finish the material; decide texture size (512 distant, 1024
   default, 2048 hero — Android textures ≤2048, compressed) and
   metres across = your Road Width, so marking line widths come
   out right. The bake covers a square of that many metres by
   that many metres (UV 0–1 across and along), flat: Projection
   / triplanar, Road Angle and Road Centre are not applied, so
   set the stretch mesh UVs to match. The pattern does not
   tile: this bakes ONE stretch, wrap Clamp, and repeating it
   shows a seam at the edges. Markings, cracks, aggregate,
   wear, dirt, oil, fade and wetness freeze as baked; the
   preset and Seed are frozen with them (changing any of them
   afterwards needs a re-bake), and puddles are not baked at
   all — they still need the RainFloor overlay (step 6).
2. Open **Altspace > Bake Asphalt Road**, assign the material
   in the **Asphalt material** field, set **Texture size**
   (512 / 1024 / 2048, default 1024) and the **Metres across
   bake** slider (2–40 m, default 8 — set it to your Road
   Width), then click **Bake PBR set (one stretch)**. The
   button stays disabled unless the material uses
   `Altspace/AsphaltRoad`. PNGs land in
   `Assets/AsphaltRoadAltspaceBakes`
   (`<material>_Albedo/Normal/Mask.png`, spaces in the material
   name become underscores); the material's hidden bake values
   are restored afterwards. Baking itself is unverified in
   Unity — check the PNGs on first use.
3. Import settings: Normal PNG → Texture Type **Normal map**;
   Albedo → sRGB on (alpha = drain-hole cutout); Mask → sRGB
   off. Wrap Mode **Clamp** on all three. Android tab: Max Size
   ≤2048, compression on.
4. Mask channels are R = roughness, G = unused, B = height.
   URP Lit has no roughness-map slot: set Lit **Smoothness** by
   hand (≈ 1 − Roughness, and keep it matte — smoothness above
   ~0.38 breaks the matte-road rule) or repack externally into
   Lit's Metallic map (R = metallic 0, A = smoothness =
   1 − Mask R; Smoothness source = Metallic Alpha). Height
   (Mask B) can feed Lit Height Map if wanted.
5. Create a URP Lit material: Base Map = Albedo, Normal Map =
   Normal, Metallic 0, Smoothness as step 4. For a cutout drain
   hole tick **Alpha Clipping** (Base Map alpha is the hole).
   The stretch mesh needs UV 0–1 across the baked stretch.
6. Put the Lit material on the stretch; keep the RainFloor
   overlay + probe above it for puddles exactly as Routes C/D.
   Compare against procedural: nothing stays live — preset,
   markings, cracks, seed, projection/triplanar and wetness are
   frozen into the textures, and puddles were never in the
   bake; colour, normal relief, roughness (via step 4) and
   hole alpha survive. Baked Lit also samples lightmaps, which
   the procedural port does not. Texture memory is the cost:
   roughly 1–2 MB for the three textures at 1024², 4–8 MB at
   2048², compressed with mips.
7. Use baked roads for distant/fixed stretches, procedural for
   hero streets near visitors (hybrid), or bake everything if
   texture budget allows.
8. Re-bake after any preset, colour, marking, seed or amount
   change — the bake is fixed textures, it does not follow the
   procedural material.

## Preset values (type into the material if no Editor dropdown)
Presets (8) — every preset sets all 33 visible values. Format:
markType / mark mark2 / markWear markWidth / roadWidth roadCentre
roadAngle / base stone / aggAmt aggScale / crackAmt crackScale /
gutter relief rough seed / wear dirt oil fade wet / holeOn
holeAcross holeAlong holeW holeL holeRepeat / projection uvScale
triSharp cull. Projection 1 = World XZ and Cull 2 = Back in all 8.
Colours are sRGB hex: type the hex into Unity's colour picker
(the Editor GUI stores the same colours linearised with pow 2.2).

  Wet City Street: 4 Double yellow / #e8e6df #f2c230 / 0.3 1 / 7.3 0 0 / #202227 #5c6066 / 0.38 85 / 0.12 1.6 / 0.07 0.55 0.8 11 / 0.5 0.3 0.35 0.1 0.85 / 1 0.93 2 0.45 0.6 8 / 1 8 6 2
  Fresh Tarmac Road: 3 Centre + edges / #e8e6df #f2c230 / 0.08 1 / 7.3 0 0 / #24262a #6a6e73 / 0.34 85 / 0 1.6 / 0.05 0.55 0.88 3 / 0.06 0.05 0.03 0 0 / 0 0.93 2 0.45 0.6 8 / 1 8 6 2
  Worn Country Lane: 1 Centre dashes / #e8e6df #f2c230 / 0.65 1 / 5.5 0 0 / #3a3b3c #8a8578 / 0.48 70 / 0.3 1.6 / 0 0.55 0.95 19 / 0.6 0.45 0.1 0.45 0 / 0 0.93 2 0.45 0.6 8 / 1 8 6 2
  Car Park: 5 Car-park bays / #e8e6df #f2c230 / 0.45 1 / 10 0 0 / #2c2e31 #6a6e73 / 0.38 85 / 0.18 1.6 / 0 0.55 0.88 23 / 0.5 0.3 0.42 0.2 0 / 0 0.93 2 0.45 0.6 8 / 1 8 6 2
  Back Alley: 0 None / #e8e6df #f2c230 / 0.15 1 / 3.6 0 0 / #26241f #5e584c / 0.4 85 / 0.45 2.2 / 0.04 0.55 0.88 31 / 0.35 0.8 0.4 0.2 0.35 / 1 0.88 2 0.45 0.6 8 / 1 8 6 2
  Runway / Apron: 7 Runway / #e8e6df #f2c230 / 0.2 1.6 / 14 0 0 / #33363a #777c82 / 0.32 70 / 0.08 1.6 / 0 0.55 0.88 41 / 0.35 0.15 0.1 0.25 0 / 0 0.93 2 0.45 0.6 8 / 1 8 6 2
  Cycle Path: 8 Cycle lane / #e8e6df #1e7a4a / 0.25 1 / 3.5 0 0 / #2e3230 #5f7a68 / 0.34 100 / 0.05 1.6 / 0 0.55 0.88 13 / 0.25 0.2 0.02 0.15 0 / 0 0.93 2 0.45 0.6 8 / 1 8 6 2
  Tar & Chip: 2 Edge lines / #e8e6df #f2c230 / 0.5 1 / 6 0 0 / #4b4438 #a99a80 / 0.66 55 / 0.05 1.6 / 0 0.7 0.97 29 / 0.3 0.3 0.05 0.35 0 / 0 0.93 2 0.45 0.6 8 / 1 8 6 2

A new material already holds the Wet City Street values
(shipped defaults = that preset, colour rounding aside).
## Route — upload check (numbering restarts)
1. Save the scene; one scene per project. Remove scene cameras/
   audio listeners that draw to screen (the player brings both).
2. **Creator SDK > Builder**: sign in (uploads need it; building
   works signed out). Drop the scene in, **Re-check**.
3. Clear Builder checks, especially **Materials** (empty slots,
   Built-in/pink shaders), **VR shaders** (eye pass-through),
   **Reflection probes** (realtime flagged), **Scene size**,
   **Android textures** (`city-env.jpg` / baked PNGs ≤2048,
   compressed).
4. Read scene stats against budgets below; **Analyze bundle**
   (Android) for download size. Keep `asset.world` under 300 MB
   until the 1 GiB vs 300 MB documentation conflict resolves.
5. Build Android + Windows; upload; world is **Private** by
   default — publish deliberately.
6. In headset (standalone Quest): both eyes show the road,
   markings inside the kerbs with Road Angle correct, road matte
   with shine only in the RainFloor puddles, main shadow lands
   on the tarmac, lamps light it, drain holes cut with grids
   seated, no crosshatch/diagonal/grain sparkle at distance.
7. Walk the whole stretch: World-XZ road does not swim (static),
   puddle overlay does not shimmer or float, frame rate holds
   with road + overlay filling both eyes at a grazing angle
   (worst case).

## Standalone Quest budgets (official docs, checked 16 Dec 2026)
- Scene warnings (not hard caps): ~**1,000,000 triangles** and
  ~**1,024 MB texture memory** for the whole space. This shader
  adds **0 MB** textures (procedural, zero taps); `city-env.jpg`
  only counts if imported/used as a cubemap (2048×1024 source —
  Android Max Size ≤2048, compression on; exact memory depends
  on the format Unity picks, check the import preview), and a
  Route G bake adds its PNGs (roughly 1–2 MB at 1024² ×3
  compressed, 4–8 MB at 2048² ×3).
- Android textures **≤2048 px, compressed** (uncompressed
  ≥1024 px warned); 1024×1024 is plenty for most Quest textures.
  Probe cubemap Resolution 128 (256 hero street only).
- `asset.world` limit conflict: **1 GiB** (Publishing) vs
  **300 MB** (Troubleshooting) — plan to 300 MB.
- Forward on Quest; at most **4 extra lights per object** beyond
  the main directional; **only the main directional casts
  shadows**, hard, one cascade, 1024 px map; realtime reflection
  probes do not update on Quest (bake them).
- Keep **Strip Unused Variants** ticked; **Probe Blending** /
  **Box Projection** on in URP assets including Android.
- No official draw-call limit found in the docs checked; one
  material per road stretch, GPU instancing for repeated meshes
  (this shader supports instancing; enable it on the material
  for many copies — note World-XZ/triplanar pattern is
  world-anchored, so instanced copies share the world pattern,
  usually desired for road stretches; UV pieces instance with
  their own UVs).
- Opaque before cutout before transparent: this material is
  opaque, depth-writing, no overdraw layers (drain-hole discard
  is the only alpha test). The RainFloor overlay is the
  transparent layer above it — keep it to the wet area only.
  Cull Off draws both faces — roughly double fragment cost
  where faces overlap; keep it for genuinely two-sided pieces.

## Performance — optimisation audit, earlier files & gates

**Target, stated explicitly:** SideQuest Creator SDK 4.0.46, Unity
6000.3.21f1, URP 17.4.0, standalone Quest assumed. The optimisation
gates below changed no property, default, preset, route or precision:
Aggregate Amount defaults to 0.38, Road Angle is the first control,
Quick Setup is 8 steps, the road stays matte with shine only in the
separate RainFloor puddles at +0.015 m, and the viewer Sun Angle /
Rain puddles toggle labelling, hidden `_BakeMode`/`_BakeMetres`,
stereo macros in every pass and tick boxes/progress/reset/persistence
are as described on the page. No half precision was added for the
surface maths (existing `half4` fragment outputs in all three passes
and the `half4` additional-light shadow mask remain; surface maths
stays float), no existing toggle was keyword-converted (saved
materials keep working), and no quality-changing opt-in toggle was
added — the gates below are output-identical exact-zero/early-out/
reuse checks. Known Quest web-viewer graphical inconsistencies are
not addressed by these gates.

### Earlier file record (before the optimisation gates)

Sizes and SHA-256 of the files as they stood before the exact-zero
gates below were added, kept so an earlier copy can be told apart
from the current one. If an earlier baseline headset measurement
exists for your scene, compare frame time against that; no baseline
measurement is recorded here, so no frame-time gain is claimed
anywhere in this section. There is no zip in this package
(individual files only), so no zip size/hash exists to record.

- `index.html` (earlier page) · 159,834 bytes · SHA-256
  `2f51e18dbc8fd1b34993ab202e58c307dd3d7bcc90d79d70ce04a1d77daca3a0`

- `AsphaltRoadAltspaceURP.shader` (earlier) · 52,537 bytes · SHA-256
  `1fdcb85bb070cdfdb34f18c87dca9d0afe4373221d3ed9ad82e5ff632356d987`

- `Editor/AsphaltRoadAltspaceShaderGUI.cs` (earlier) · 8,090 bytes ·
  SHA-256 `7e26c6cc48c11aed09a5765cee55e27a50321d5b4496a3469b0167853365fd42`

- `Editor/AsphaltRoadAltspaceBakeWindow.cs` · 4,372 bytes · SHA-256
  `639690ce25287c32269f754b74b36580f0a116511156518929cd15c8994a093c`

- `Editor/AsphaltRoadAltspaceSlimExport.cs` (earlier) · 7,275 bytes ·
  SHA-256 `e0ce5f7e9c1ae9650d0b1262733ccf3123694a896e5676e2cc377d77a91758fe`

- `city-env.jpg` · 152,759 bytes · SHA-256
  `1a58a323d2adfbfbbb6c5f33092cc1b47b73346f7e88ccb4c97578061b07221a`

- `README.md` (earlier) · 52,373 bytes · SHA-256
  `cd0f8c2ece54b780243fa9feef853227118558f23ac7bc73a4b365cd61b6c682`

Current files: `AsphaltRoadAltspaceURP.shader` is 56,029 bytes,
SHA-256 `50b3322c01bee433c63a1782fa19a7dacae875d40081e8a998b51ebc52bd8598`;
`Editor/AsphaltRoadAltspaceShaderGUI.cs` is 8,089 bytes, SHA-256
`c4e0b27d9607ede3830d9bc61e28731dc62595c6499b7acfbc6e0232a321effd`;
`Editor/AsphaltRoadAltspaceSlimExport.cs` is 7,278 bytes, SHA-256
`db176aa5a9aac244b3dc21ed761cbfdb07f62ba9c847dabe91b7f534ffd976ee`
(comment corrections only in those two Editor scripts; behaviour
unchanged). The bake window and `city-env.jpg` are byte-identical
to the earlier record — hashes above still apply. This README
cannot list its own final size/hash inside itself; the page's
Downloads section lists them. The page likewise cannot list its
own final hash; the earlier hash above is the earlier page.

### Deep audit — fragment cost by system (from the code)

Counting model: value noise = 4 hash evaluations, two-octave fbm = 8,
derivative noise = 4, one fissure layer = 20 (2 derivative-noise fields
+ segment/width/halo noise). Counts are hash invocations per surface
sample — an upper bound before the per-pixel gates below, not measured
frame times. Defaults = Wet City Street shipped defaults (World XZ, one
sample).

| System | Defaults | Worst case (one sample) |
|---|---|---|
| Base (domain warp 16 + macro fbm 8 + macro2 4 + tone fbm 8 + tone2 4) | 40 | 40 — always paid |
| Cracks (cover 4 + warp 16 + fissure layers 20 each) | 60 (amount 0.12: main + finer layer) | 100 (amount >0.50: four layers; >0.30 adds the second crossing family) |
| Aggregate (warp 8 + two grain layers 8 + speckle 4 + mid-scale 8) | 28 | 28 |
| Markings (geometry 0 hash; paint-wear fbm 8) | 8 | 8 (0 if type None or wear 0) |
| Puddles | 0 in this shader | 0 — separate RainFloor overlay, own shader/download |
| Wear (tyre lanes 16; car-park mode 5) | 16 | 16 |
| Sun fade 4 · oil 4 · dirt 12 · gutter 4 · wet sheen 4 · drain-hole rim 0 (SDF maths) | 28 | 28 |
| Total per sample | 180 | 220 (all amounts on, cracks >0.50, road wear) |

**Triplanar multiplier:** World XZ and UV pay one sample. Triplanar pays
one sample per kept axis — axes at/under 1% weight are skipped and kept
weights renormalised, so a flat road pays 1× (180 at defaults).
Side axes pass `markFade=0`, so they skip tyre wear (16), markings
(8), dirt-edge noise (4) and gutter noise (4): a side-axis sample is
148 hash at defaults and 188 worst case, so a three-axis face pays up
to 476 at defaults and 596 worst case, not a plain 3×. **Both eyes:** the fragment cost above is
per covered pixel; stereo renders the road into both eyes, so a road
filling the view costs roughly twice the pixels of one eye — there is no
cross-eye reuse of the surface evaluation. **Overdraw:** opaque, Queue
Geometry, ZWrite On, Cull Back by default — no transparent layers in
this shader; overdraw comes only from overlapping geometry or Cull Off
(both faces). The transparent RainFloor overlay above it is the overdraw
to watch, kept to the wet area only. Drain-hole discard is the only
alpha test.

**Passes and lighting actually present:** 3 passes defined —
UniversalForward, ShadowCaster, DepthOnly. Per frame the road normally
draws Forward once, plus ShadowCaster when it casts into the main
light’s shadow map; DepthOnly only runs if a depth prepass/texture is
enabled (Quest opaque/depth textures are off in AltspaceVR, so normally
not). No DepthNormals pass, no Meta/lightmap pass, no **POM/parallax**
(absent — relief is derivative normal perturbation only, no normal map).
Normal: `perturbNormal` from screen-space derivatives of world position
and height, once per fragment, distance-faded 6–18 m. PBR: custom GGX
specular (F0 0.04) per light — main directional with shadow (one
`GetMainLight(shadowCoord)` call; shadow-map taps inside URP depend on
its filtering/keyword state) plus the additional-light loop (≤4 extra
lights per object on Quest, GGX maths only; the surface is evaluated
**once** and reused for every light). Ambient is SH (`SampleSH`, no
lightmap/APV sample). Reflection: one `GlossyEnvironmentReflection` call
site (faint, blurred, matte floors; URP-internal probe taps depend on
blending/box-projection/atlas keywords). **Texture taps in this shader:
zero** — no texture slots at all. `city-env.jpg` is a separate optional
asset (152,759 bytes, earlier record above, unchanged); it only costs texture
memory if imported and used as a probe cubemap, and the preview rain
overlay samples it in the browser only.

**Branches and derivatives:** uniform gates on every amount (0 = layer
branch not taken), projection branch, triplanar axis skip,
crack-amount layer thresholds (0.30/0.50), hole on/off, bake mode.
Derivatives: `fwidth` once per sample for footprint anti-shimmer,
`ddx/ddy` in the normal perturb. No feature keywords (uniform gates
instead — no variant explosion); the only `multi_compile` keywords
are URP pipeline ones (fog, main-light shadows, additional lights,
reflection-probe blending/box projection/atlas, instancing, punctual
shadow casting). SRP Batcher CBUFFER identical in all three passes,
GPU instancing, target 3.5, stereo macros in every pass. Render
state: Queue Geometry, opaque with no Blend block, ZWrite On,
`Cull [_Cull]` (SubShader level, repeated in ShadowCaster/DepthOnly),
fog via `MixFog` in Forward only.

**Gated options, stated plainly:** there is no default-off gated
opt-in and no quality toggle in this shader. The gated features are
the uniform amount gates above — Aggregate, Cracks, Tyre Wear, Dirt,
Oil, Sun Fade, Gutter and Wet Sheen at exactly 0, Marking Type None,
Cut Drain Holes Off — and they are on at the shipped defaults and in
most presets (see Preset values). Setting one to 0 skips its maths
and removes its look; the same control exists in the Unity Inspector
and in the web preview, so what you preview at 0 is what Unity
skips. Because the gate is a uniform branch, not a keyword, the code
stays in the one program: no variant or compile saving, and saved
materials keep working unchanged. What is saved is execution only,
and whether that saves frame time on Quest is unverified (below).
Slim export (Route F) is the route that removes unticked code from
the program entirely. **No Quest Scene
Color / Scene Depth dependence:** no GrabPass, no opaque texture, no
depth-texture read, no stencil write — nothing here needs the screen
textures that are off on Quest.

**Editor C# separated from runtime:** the preset GUI, bake window and
slim exporter are editor-only (`Assets/Editor/`) and add zero runtime
cost — they are not uploaded with the world;
only material values, baked textures or the slim shader they produce
upload. **Bake vs procedural:** procedural pays the per-pixel maths
above and zero texture memory, values stay live. Bake-down (Route G)
renders one fixed stretch in the Editor — `_BakeMode` 1 = albedo (1
surface sample per texel), 2 = normal (3 samples: centre + two offsets),
3 = mask (1 sample) — then a plain URP Lit material pays texture taps
instead (roughly 1–2 MB at 1024², 4–8 MB at 2048²), markings/wetness
frozen, no tiling. Slim export (Route F) removes unticked feature code
at compile time and locks marking/projection/holes. Neither slim nor
baked is claimed to beat procedural in frame time without profiling in
headset.

**Preview:** the software-rasteriser handling is preserved — reduced
starting render scale on software renderers (0.40) and wide canvases
(0.85), adaptive downscale with floor 0.30, scale cap 1.0. Preview
puddle overlay (browser only, not the Unity RainFloor): puddle-mask
fbm (8 hash) with early discard outside puddles, plus 12 hash for
ripple cells inside. Known cosmetic issue in the setup diagram: the
right-edge drain label (“grid 0.01–0.02 m below surface”) sits at the
SVG edge and can clip at small widths, and the “ROAD CROSS-SECTION
(WORLD XZ, METRES)” title was measured truncated by 8 px at desktop
width.

### Gates applied (all output-identical, mirrored in preview)

- **Fissure segment early-out:** crack core and halo are both multiplied
  by the segment presence, so presence exactly 0 returns exactly zero —
  the segment is now checked before both derivative-noise fields and the
  width/halo noise (skips 16 of 20 hash in absent segments).

- **Paint wear only on paint:** wear only multiplies the marking mask,
  so mask exactly 0 skips the wear fbm (most pixels are off the paint).

- **Side-axis skips:** `markFade=0` (triplanar side axes, non-up-facing
  World XZ) makes tyre wear and markings exactly zero, so both layers —
  including the marking call itself — are skipped there.

- **Aggregate footprint gates:** speckle and mid-scale terms whose
  detail fade is exactly 0 at distance skip their noise; fade values are
  reused instead of recomputed.

- **Dirt edge / gutter strip gates:** edge noise skipped where its edge
  factor is exactly 0 (road centre, side axes); gutter noise skipped
  outside the gutter strip (most of the road).

- **Drain-hole rim bounding check:** further across than hole half-width
  + 0.05 m, the rim is exactly 0 and the SDF is skipped across most of
  the road width.

- **Lighting zero gates (Unity + preview):** GGX skipped when `ndl` or
  light attenuation is exactly 0; derivative normal perturb skipped when
  relief strength is exactly 0 (Relief 0 or beyond the 18 m fade);
  reflection-probe sample skipped when roughness is exactly 1 (probe
  amount exactly 0).

- **Preview triplanar mirror:** the preview mirrors the Unity axis
  skip (axes at/under 1% weight not sampled, renormalised). All other
  gates above are in the shared surface code, so preview and Unity
  shader carry them identically.

**Unverified, plainly:** whether per-pixel branches save time on Quest
GPUs is unverified — tile-based GPUs may execute both sides of a
divergent branch, so these gates are output-identical by construction,
not proven faster. Unity compile, editor GUI/slim/bake run, Altspace
upload, Quest frame time and both-eyes stereo are all unverified and
still need testing in Unity, Altspace and on Quest.

## Cost / limits (stated plainly)
Zero texture taps in this shader. Fragment maths per sample is
dominated by hash evaluations (value noise = 4 hash, fbm = 8
hash, derivative noise = 4 hash). Every sample pays ≈40 hash
base (two-scale domain warp 16 + macro fbm 8 + macro2 4 + tone
fbm 8 + tone2 4) plus gated layers: Sun Fade +4, Aggregate +28
(warp 8 + two grain layers 8 + speckle 4 + mid-scale 8),
Hairline Cracks +60 (cover 4 + warp 16 + main and finer fissure
layers 20 each; +20 more above Crack Amount 0.30 for the second
crossing family, +20 above 0.50 for micro hairlines — up to
+100), Tyre Wear +16
on roads (+5 in car-park mode: scuff + per-bay hash), Oil +4,
Dirt +12, Gutter +4, marking paint wear +8 (only when a marking
type is on and Marking Wear above 0), Wet Sheen +4, drain-hole
rim +0 (SDF maths only). Typical totals per sample: Wet City
Street (shipped defaults) ≈180 hash, Fresh Tarmac ≈112, Tar &
Chip ≈172, Back Alley (cracks 0.45, no markings) ≈192. World XZ
and UV pay **one sample**; Triplanar flat road usually pays
**one axis** (axes under 1% weight skipped, renormalised),
diagonal/curved faces pay 2–3 axes (multiply). Plus one
reflection-probe sample, one shadow-map sample, and the
additional-light loop (≤4 lights on Quest, GGX lighting maths
only — the surface is evaluated **once** for all lights; the
VRChat original re-evaluated the whole surface per ForwardAdd
light, so lamp-lit roads are cheaper here than there).
Invocation counts, not measured frame times. Quest viability:
opaque, no textures, World XZ = one sample — viable with baked
lighting and few realtime lights, as in the original; the
transparent RainFloor overlay above it is the overdraw to watch.
Worst case: triplanar curved road filling both eyes at a grazing
angle paying 3 axes, Cull Off overlapping faces, big rain
overlay on top. First knobs, in order: World XZ instead of
Triplanar → shrink the rain overlay plane → fewer realtime
lights / shadows off → unused features to exactly 0 (cracks and
aggregate are the expensive layers) → slim export (instruction
cache) → bake fixed stretches down (Route G). Detail/relief
already fade with distance/footprint; the base warp/macro still
evaluates.
**Unity 6 / URP performance kept in, documented:** SRP Batcher
CBUFFER (34 of 35 properties in Properties order, identical in
all three passes; `_Cull` render-state only), GPU instancing,
target 3.5, uniform gates with no feature keywords, triplanar
axis skip with renormalisation, one surface evaluation reused
for main + additional lights, footprint anti-shimmer and relief
distance fades, half4 output. Surface maths stays float:
world-space hashing needs the precision. No GrabPass / Scene
Color / Scene Depth / opaque texture (OFF on Quest), no stencil
write, stereo macros in every pass, shared centre camera
position so both eyes agree.
Limits: no lightmap/APV sample; no DepthNormals (Windows
SSAO/decals get no correct normals; Quest has neither); relief
is shading-only (silhouette and cast shadow stay as modelled,
drain holes excepted — they discard in the shadow pass too);
World-XZ/triplanar swim on moving objects and fade in precision
beyond ~200 m from origin; markings/gutter/holes fade or vanish
on non-up-facing surfaces by design (keep asphalt off kerbs);
inside faces of open geometry do not draw with Cull Back; the
road cannot mirror — puddles are a separate overlay, always.

## Separate pieces (not in this shader)
- Rain puddles/ripples/sharp reflection — `Altspace/RainFloor`
  overlay plane at +0.015 m (Route D, port #2 download).
- Kerbs, pavements/verges, drain grid meshes + colliders,
  lamp fixtures, buildings — your geometry/materials (Route A).
- Baked lightmap/AO detail on the road itself — Route G Lit
  bake-down (Lit samples lightmaps) or a Blender bake.
- Displacement / real aggregate geometry — model it or bake a
  normal map (Route G); this shader's relief is shading-only.
- Animated/colour-changing road — no time input in this shader
  by design (same as VRChat original; rain animation lives in
  the overlay).

## Deviations from VRChat version (stated plainly)
- No drastic change; preview look/controls unchanged. Nothing
  removed — no Light Volumes/screen-texture feature existed to
  lose, and the puddle overlay was always a separate shader
  (now `Altspace/RainFloor` instead of `Quest/RainFloor`).
  Surface/marking/crack/sample maths and constants verbatim;
  35 properties identical; matte-road floors (roughness 0.62 /
  wet 0.70 / probe ×0.10 at roughness floor 0.75) preserved.
- Pipeline: Built-in CGPROGRAM ForwardBase/ForwardAdd → URP
  HLSL UniversalForward + ShadowCaster + DepthOnly, CBUFFER
  34/35 in Properties order repeated in all three passes
  (`_Cull` render-state only, as original), Queue Geometry /
  ZWrite On explicit, Cull [_Cull] in all three passes
  (original: SubShader-level Cull inherited by ForwardBase/
  ForwardAdd/ShadowCaster), FallBack Off (original FallBack
  "Diffuse" is a Built-in shader), target 3.5. VFACE facing
  flip preserved. Drain holes discard in Forward (up-facing),
  ShadowCaster (no facing check, as original) and DepthOnly
  (up-facing, new pass — matches the visible surface).
- Lighting: main directional via GetMainLight(shadowCoord)
  receiving shadow, additional Forward lights via
  GetAdditionalLight loop reusing the one surface evaluation
  (original re-evaluated the surface per ForwardAdd light, with
  unfaded relief — same surface, cheaper, lamp response now
  relief-fades with distance like the main light), GGX formula
  verbatim, ambient SampleSH (**no lightmap/APV sample** —
  original sampled lightmaps; stated deviation), reflection
  GlossyEnvironmentReflection with the original fresnel/
  roughness amount and matte floors (original: box-projected
  SpecCube sample, mip = max(roughness, 0.75)×7; URP probe
  selection/blending/box projection/atlas now via URP
  keywords), fog MixFog. Windows Forward+ lamps do not light
  it (Forward loop only).
- Triplanar axes under 1% weight are skipped with
  renormalisation (original always sampled 3 axes) — flat-road
  triplanar drops from 3 samples to 1, blended result unchanged
  to within the skipped <1%.
- Unity 6/URP performance kept in + documented (above).
- Editor tools renamed (Altspace menus/names, slim anchor in
  HLSL in every pass instead of CGINCLUDE, bake guidance URP
  Lit + Mask repack + Alpha Clipping); preset values/logic,
  bake mechanism (Graphics.Blit) and slim defines/features
  unchanged. Bake/slim/GUI not verified in Unity 6000.3.21f1.
- `city-env.jpg` carried over byte-identical (2048×1024);
  its use is unchanged (probe Custom Cubemap / overlay custom
  cubemap, never sampled by the asphalt shader).
- Everything else — 9 marking types, 3 projections, 8 presets,
  kerb/drain-hole/probe rules, Cull default Back, bake modes —
  unchanged.

## Verification status (honest)
Static checks only (16 Dec 2026): property lines script-compared
identical to the VRChat original (35/35); surface/marking/crack
functions carried over verbatim; preset values script-compared
against the VRChat preview/Editor GUI; `city-env.jpg`
byte-identical to the VRChat package copy; no GrabPass/Scene
Color/Scene Depth/opaque-texture read or Stencil block in the
file; stereo macros present in every pass in the `.shader`
file; Cull [_Cull] in Forward/ShadowCaster/DepthOnly; slim
anchor present in all three passes.
**NOT verified:** Unity 6000.3.21f1 compile, Editor GUI/bake/
slim behaviour, Altspace Builder upload validation, in-Altspace
look, Quest frame time. Those need testing in Unity, Altspace
and on Quest.

## First test checklist / likely errors
Tick each check on first import/test.
1. Console clean on import (no shader/script errors); material
   not pink. Pink = VRChat Built-in file or compile error.
2. Shader dropdown shows **Altspace/AsphaltRoad**; Preset
   dropdown lists 8 presets (Editor folder in place).
3. New material defaults match Properties table (Wet City:
   double yellow, World XZ, Wet Sheen 0.85, holes on, Road
   Angle 0, Aggregate 0.38, Cull Back) before picking a preset.
4. Apply Fresh Tarmac, then Wet City: all 33 values change
   (markings, colours, wear, wetness, holes); re-set Road
   Width/Centre/Angle after each preset.
5. Road along +Z with Angle 0: centre/double-yellow lines run
   down the road, no diagonal. Angle 90 on the same road turns
   the frame (expected) — reset to 0.
6. Kerbs: raised concrete boxes, road mesh to the kerb face,
   gutter/yellow lines parallel to the face, no asphalt or
   markings on the kerb, no gap at glancing angle.
7. Matte check: Wet Sheen 1, no rain overlay — damp darkening
   only, no mirror reflection of sky/buildings at grazing
   angle. Sharp whole-road reflection = wrong material/overlay.
8. RainFloor overlay at +0.015 m: shine/ripples in puddles
   only, road between puddles matte, no shimmer. Flat grey
   puddles = probe missing/stale (Route C); shimmer = gap too
   small.
9. Drain holes: cut at Across/Along/Repeat, grid seated
   0.01–0.02 m below surface, light through the opening in
   shadow, collider on the grid. Holes Off = solid road.
10. Main directional shadow falls across the tarmac; road casts
    shadow; point/spot lamp lights it with a moving glint
    (Forward); 5th extra light on one object may not contribute
    on Quest.
11. Baked probe (or city-env custom cubemap): puddles reflect
    street/sky/lamp heads; dry road only a faint hint. Rebake
    after moving scenery and confirm reflections update.
12. Distance check: aggregate/cracks settle without sparkle or
    crosshatch down the street; close up, grain and fissures
    return. Diagonal/crosshatch = Road Angle / old copy.
13. Slim export: ticks match amounts, writes shader, duplicate
    material swaps to Altspace/AsphaltRoadSlim, look incl.
    markings/hole shadow unchanged.
14. Bake window: Albedo/Normal/Mask PNGs written, material
    restored (not left in bake mode), Lit stretch matches with
    Alpha Clipping hole and matte smoothness.
15. Builder Re-check clear/understood; headset: both eyes, true
    road width/marking size, frame rate with road + rain overlay
    filling view at grazing angle; profile before shipping.

## References
- Technique: domain-warped aggregate grain (unrotated layers,
  macro patch anti-repeat), ridged-noise fissure cracks with
  metric distance, wandering tyre wear / car-park scuff, painted
  markings with erosion, matte wet-sheen floors with puddle
  shine delegated to a separate overlay, derivative relief,
  footprint anti-shimmer fades, World-XZ/UV/triplanar projection
  — implemented for this shader series; no third-party shader
  code copied. `city-env.jpg`: Potsdamer Platz by Poly Haven,
  CC0 as stated in the VRChat package (provenance not
  independently re-verified in this port).
- AltspaceVR Creator SDK docs (checked 16 Dec 2026):
  SideQuestVR/CreatorSDK GitHub Docs — installation, builder,
  publishing, rendering, performance; altvr.app Creator docs —
  shaders overview, safety-level shaders, what each level may
  use; registry/download pages. SDK 4.0.46 / Unity 6000.3.21f1 /
  URP 17.4.0, Forward on Quest, opaque/depth textures off on
  Quest, passthrough stencil bit 128, Safe BS/Mobile scope
  (avatars/inventory, not worlds), ~1M tris / 1024MB texture
  scene warnings, Android textures ≤2048 compressed, Strip
  Unused Variants, Probe Blending/Box Projection, 4 extra
  lights/object, main-only hard shadows 1 cascade 1024,
  realtime probes frozen on Quest, asset.world 300MB plan vs
  1GiB conflict, no official draw-call limit found.
  https://altvr.app/download/creator-sdk · https://altvr.app/docs/ · https://github.com/SideQuestVR/CreatorSDK
