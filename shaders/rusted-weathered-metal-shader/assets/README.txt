RUSTED WEATHERED METAL — Quest/RustedMetal
Unity 2022.3.22f1, Built-in Render Pipeline, VRChat SDK 3.10.6 / Quest standalone.
Procedural smart material: NO textures. 23 preset PBR sets, triplanar/UV,
edge/cavity/streak smart masks, normal relief + gated POM. Not URP/HDRP.

QUICK APPLY
1. Drag this folder into Assets. Wait for compile, no Console shader errors.
2. Create > Material, Shader dropdown > Quest > RustedMetal.
3. Pick a Preset at the top of the Inspector (needs the Editor folder).
4. Drag the material onto the metalwork. Triplanar default: true metres,
   no UVs/tangents needed. Duplicate per piece type for Pattern
   (Corrugated sheet, Plate+Rivets tank/hull, Diamond Tread, Panel Seams).
5. Moving object: duplicate, Projection = UV, set UV Scale X/Y.
6. Bake distant sheet/plate: menu Quest > Bake Rusted Metal.
   Edge/streak/pooling masks are not baked; keep gates procedural.

PERFORMANCE — WHERE THE COST IS (audited from the shader code)
No textures: zero texture memory and no material texture samples; the
cost is fragment maths. One material evaluation (evalPlane) runs
14 value-noise calls (macro, rust, fine rust, paint, chip, grain),
plus pitting (3x3 cell search) and scratches when above 0.01.
Triplanar runs that evaluation up to 3 times per fragment (axes under
0.4% weight skipped; axis-aligned faces run it once, 45-degree faces
two to three times). UV projection runs it once — the cheap route.
POM (default 8 steps, 20 m fade, head-on skip) marches the dominant
plane only, up to about 9 heightfield evaluations (pattern + coarse
rust noise each) before the material evaluation. Pattern None is
nearly free; Plate+Rivets is the priciest pattern. Standard PBS
lighting, shadows and reflection probes cost as usual on top.
Pitting / Scratches / Salt at or below 0.01 do not run (existing
threshold). Cheapest: UV + Pattern None + POM Steps 0. Distant or
repeated metalwork: bake (see page section 06).
Optimisation pass: output-identical early-outs/reuse only (scratch
noise skipped where the scratch line is exactly zero; POM reuses the
previous step height; paint/grain/streak/crust noise skipped only at
exactly zero). No properties, defaults, ranges or precision changed;
no half precision added; no keywords (saved materials unaffected).
No frame-time gain is claimed. Unity compile, Editor GUI/bake,
VRChat upload and Quest frame time are NOT verified — profile in
headset with metalwork filling the view.

PRESETS (values applied over the defaults; projection/rotation/seed/POM untouched)

1. Rusty Farm Gate — Green paint peeling off bars and finials, orange edge bloom, streaks down the rails.
   (the defaults below)

2. Black Cast Iron — No paint: near-black cast metal, deep pitting, rust blooming on curves and edges.
   _PaintCover = 0
   _MetalColor = #2e2f31
   _MetalRoughness = 0.62
   _RustAmount = 0.48
   _RustScale = 1.5
   _EdgeRust = 0.85
   _UpRust = 0.6
   _Streaks = 0.35
   _Pitting = 0.9
   _EdgeWear = 0.3
   _Scratches = 0.1
   _Grime = 0.45
   _Dust = 0.35
   _Grain = 0.85
   _Relief = 1.2

3. Corten Weathering Steel — Even protective rust skin, fine-grained, no paint, little streaking.
   _PaintCover = 0
   _MetalColor = #5a4a42
   _MetalRoughness = 0.7
   _RustAmount = 0.96
   _RustScale = 2.2
   _RustDark = #4e2a16
   _RustBright = #9c5527
   _EdgeRust = 0.3
   _UpRust = 0.35
   _Streaks = 0.25
   _Pitting = 0.35
   _EdgeWear = 0.08
   _Scratches = 0.05
   _Grime = 0.2
   _Dust = 0.15
   _Grain = 0.7

4. Galvanized Corrugated Sheet — Pale spangled zinc, white corrosion in the troughs, light rust at cut edges.
   _PaintCover = 0
   _MetalColor = #a8adb0
   _MetalRoughness = 0.48
   _RustAmount = 0.22
   _RustScale = 1.3
   _EdgeRust = 0.55
   _UpRust = 0.3
   _Streaks = 0.4
   _Pitting = 0.25
   _EdgeWear = 0.5
   _Scratches = 0.35
   _Grime = 0.25
   _Dust = 0.2
   _Salt = 0.65
   _Pattern = Corrugated
   _Grain = 0.35

5. Ship Hull Plate — Dark blue-black paint over riveted plate, heavy streak bleed, salt.
   _PaintColor = #1d2733
   _PaintCover = 0.8
   _PaintRoughness = 0.62
   _PaintFade = 0.2
   _Flaking = 0.45
   _MetalColor = #4c5054
   _RustAmount = 0.5
   _RustScale = 0.8
   _EdgeRust = 0.6
   _UpRust = 0.35
   _Streaks = 0.9
   _Pitting = 0.6
   _EdgeWear = 0.25
   _Scratches = 0.2
   _Grime = 0.55
   _Dust = 0.1
   _Salt = 0.35
   _Pattern = Plate + Rivets
   _PlateSize = 0.9
   _RivetSize = 0.02

6. Old Car Enamel Red — Glossy red enamel chipping to bright steel and rust spots, fine scratches.
   _PaintColor = #7e1d18
   _PaintCover = 0.86
   _PaintRoughness = 0.24
   _PaintFade = 0.3
   _Flaking = 0.75
   _MetalColor = #8b8f93
   _MetalRoughness = 0.32
   _RustAmount = 0.34
   _RustScale = 1.8
   _EdgeRust = 0.7
   _UpRust = 0.3
   _Streaks = 0.3
   _Pitting = 0.4
   _EdgeWear = 0.65
   _Scratches = 0.55
   _Grime = 0.3
   _Dust = 0.2
   _Grain = 0.25
   _Relief = 0.8

7. Industrial Grey Beam — Grey machinery paint, polished edges, grime underneath, dust on top.
   _PaintColor = #5c6468
   _PaintCover = 0.78
   _PaintRoughness = 0.55
   _PaintFade = 0.25
   _Flaking = 0.4
   _RustAmount = 0.32
   _EdgeRust = 0.5
   _UpRust = 0.4
   _Streaks = 0.35
   _Pitting = 0.35
   _EdgeWear = 0.8
   _Scratches = 0.45
   _Grime = 0.5
   _Dust = 0.45

8. Bare Mill-Scale Steel — Blue-grey mill scale flaking to bright steel, light edge rust.
   _PaintColor = #3d4652
   _PaintCover = 0.55
   _PaintRoughness = 0.6
   _PaintFade = 0.15
   _Flaking = 0.85
   _MetalColor = #93979b
   _MetalRoughness = 0.3
   _RustAmount = 0.28
   _RustScale = 1.4
   _EdgeRust = 0.6
   _UpRust = 0.35
   _Streaks = 0.3
   _Pitting = 0.3
   _EdgeWear = 0.7
   _Scratches = 0.6
   _Grime = 0.25
   _Dust = 0.2
   _Grain = 0.4

9. Copper Verdigris — Teal patina over copper, polished bright on edges and high spots.
   _PaintCover = 0
   _MetalColor = #a05c33
   _MetalRoughness = 0.38
   _RustAmount = 0.82
   _RustScale = 1.2
   _RustDark = #1e4a3f
   _RustBright = #5fae9b
   _EdgeRust = 0.35
   _UpRust = 0.55
   _Streaks = 0.45
   _Pitting = 0.3
   _EdgeWear = 0.85
   _Scratches = 0.25
   _Grime = 0.25
   _Dust = 0.15
   _Salt = 0.15
   _Grain = 0.4

10. Bronze Tarnished — Brown-green tarnish in the recesses, bright rubbed bronze on edges and high spots.
   _PaintCover = 0
   _MetalColor = #8a6a34
   _MetalRoughness = 0.34
   _RustAmount = 0.62
   _RustScale = 1.1
   _RustDark = #3a2c16
   _RustBright = #6f7d4a
   _EdgeRust = 0.3
   _UpRust = 0.4
   _Streaks = 0.2
   _Pitting = 0.25
   _EdgeWear = 0.9
   _Scratches = 0.3
   _Grime = 0.4
   _Dust = 0.2
   _Grain = 0.35

11. White Enamel, Rust Bleed — Chalked white enamel, rust bleeding through chips and streaking down.
   _PaintColor = #d8d5cc
   _PaintCover = 0.84
   _PaintRoughness = 0.42
   _PaintFade = 0.5
   _Flaking = 0.7
   _RustAmount = 0.46
   _RustScale = 1.6
   _EdgeRust = 0.75
   _UpRust = 0.4
   _Streaks = 0.85
   _Pitting = 0.5
   _EdgeWear = 0.4
   _Scratches = 0.35
   _Grime = 0.35
   _Dust = 0.25

12. Riveted Water Tank — Pale grey-green paint on riveted plate, streaks from every seam.
   _PaintColor = #7d8a80
   _PaintCover = 0.76
   _PaintRoughness = 0.58
   _PaintFade = 0.45
   _Flaking = 0.5
   _RustAmount = 0.5
   _RustScale = 0.9
   _EdgeRust = 0.6
   _UpRust = 0.65
   _Streaks = 0.8
   _Pitting = 0.55
   _EdgeWear = 0.3
   _Scratches = 0.2
   _Grime = 0.4
   _Dust = 0.3
   _Pattern = Plate + Rivets
   _PlateSize = 0.75
   _RivetSize = 0.018

13. Diamond Tread Walkway — Worn tread bars polished bright, rust and grime in the valleys.
   _PaintCover = 0
   _MetalColor = #7c8085
   _MetalRoughness = 0.45
   _RustAmount = 0.42
   _RustScale = 1.7
   _EdgeRust = 0.5
   _UpRust = 0.7
   _Streaks = 0.1
   _Pitting = 0.45
   _EdgeWear = 0.95
   _Scratches = 0.5
   _Grime = 0.6
   _Dust = 0.4
   _Pattern = Diamond Tread
   _PlateSize = 0.6
   _Relief = 1.2

14. Railway Iron — Dark rusted rail steel, bright worn running surfaces, heavy pitting.
   _PaintCover = 0
   _MetalColor = #6d7073
   _MetalRoughness = 0.36
   _RustAmount = 0.72
   _RustScale = 1.5
   _RustDark = #38200f
   _EdgeRust = 0.45
   _UpRust = 0.3
   _Streaks = 0.25
   _Pitting = 0.85
   _EdgeWear = 0.95
   _Scratches = 0.65
   _Grime = 0.55
   _Dust = 0.3
   _Grain = 0.7

15. Farm Machinery Red — Tractor red faded and flaking, oily grime, dust caked on top.
   _PaintColor = #8c2f1d
   _PaintCover = 0.7
   _PaintRoughness = 0.52
   _PaintFade = 0.55
   _Flaking = 0.8
   _RustAmount = 0.52
   _RustScale = 1.3
   _EdgeRust = 0.8
   _UpRust = 0.5
   _Streaks = 0.45
   _Pitting = 0.6
   _EdgeWear = 0.6
   _Scratches = 0.5
   _Grime = 0.65
   _Dust = 0.55
   _Grain = 0.55

16. Blue Barrel Drum — Blue drum paint over panel seams, rust rings and streak bleed.
   _PaintColor = #274b73
   _PaintCover = 0.8
   _PaintRoughness = 0.48
   _PaintFade = 0.4
   _Flaking = 0.65
   _RustAmount = 0.48
   _RustScale = 1.2
   _EdgeRust = 0.85
   _UpRust = 0.7
   _Streaks = 0.7
   _Pitting = 0.55
   _EdgeWear = 0.5
   _Scratches = 0.45
   _Grime = 0.45
   _Dust = 0.3
   _Pattern = Panel Seams
   _PlateSize = 0.45

17. Forge / Burnt Iron — Black forge scale, ash-white salt, deep pits, almost no bright metal.
   _PaintCover = 0
   _MetalColor = #33302e
   _MetalRoughness = 0.72
   _RustAmount = 0.58
   _RustScale = 1.9
   _RustDark = #2c1a0e
   _RustBright = #7a4520
   _EdgeRust = 0.6
   _UpRust = 0.5
   _Streaks = 0.15
   _Pitting = 0.95
   _EdgeWear = 0.2
   _Scratches = 0.15
   _Grime = 0.7
   _Dust = 0.4
   _Salt = 0.3
   _Grain = 0.9
   _Relief = 1.3

18. Seaside Railing — White paint, salt crust, heavy edge rust and streaks — coastal railings.
   _PaintColor = #cfd2cc
   _PaintCover = 0.74
   _PaintRoughness = 0.55
   _PaintFade = 0.5
   _Flaking = 0.75
   _RustAmount = 0.62
   _RustScale = 1.4
   _EdgeRust = 0.9
   _UpRust = 0.55
   _Streaks = 0.9
   _Pitting = 0.7
   _EdgeWear = 0.35
   _Scratches = 0.3
   _Grime = 0.4
   _Dust = 0.2
   _Salt = 0.7

19. Bronze Polished — Warm polished bronze, mirror-ish high spots, faint tarnish only in recesses.
   _PaintCover = 0
   _MetalColor = #b0793f
   _MetalRoughness = 0.16
   _RustAmount = 0.08
   _RustScale = 1.1
   _RustDark = #3a2c16
   _RustBright = #6f7d4a
   _EdgeRust = 0.15
   _UpRust = 0.2
   _Streaks = 0.05
   _Pitting = 0.08
   _EdgeWear = 0.7
   _Scratches = 0.2
   _Grime = 0.1
   _Dust = 0.12
   _Grain = 0.15
   _Relief = 0.7

20. Gold Tarnished — Dulled, browned gold with tarnish in the recesses, rubbed bright on edges.
   _PaintCover = 0
   _MetalColor = #b08d3e
   _MetalRoughness = 0.38
   _RustAmount = 0.38
   _RustScale = 1.2
   _RustDark = #4a3418
   _RustBright = #7d5f2a
   _EdgeRust = 0.35
   _UpRust = 0.4
   _Streaks = 0.15
   _Pitting = 0.2
   _EdgeWear = 0.85
   _Scratches = 0.25
   _Grime = 0.35
   _Dust = 0.2
   _Salt = 0.05
   _Grain = 0.25

21. Gold Polished — Bright polished gold, low roughness, near-mirror reflections, minimal tarnish.
   _PaintCover = 0
   _MetalColor = #c9a227
   _MetalRoughness = 0.12
   _RustAmount = 0.04
   _RustScale = 1.2
   _RustDark = #4a3418
   _RustBright = #7d5f2a
   _EdgeRust = 0.1
   _UpRust = 0.1
   _Streaks = 0.03
   _Pitting = 0.04
   _EdgeWear = 0.6
   _Scratches = 0.18
   _Grime = 0.06
   _Dust = 0.1
   _Grain = 0.12
   _Relief = 0.65

22. Silver Tarnished — Black-grey silver tarnish pooling in recesses, polished bright where handled.
   _PaintCover = 0
   _MetalColor = #b9bcbe
   _MetalRoughness = 0.35
   _RustAmount = 0.55
   _RustScale = 1.3
   _RustDark = #1c1c1e
   _RustBright = #5a5a5e
   _EdgeRust = 0.4
   _UpRust = 0.45
   _Streaks = 0.2
   _Pitting = 0.15
   _EdgeWear = 0.9
   _Scratches = 0.3
   _Grime = 0.3
   _Dust = 0.18
   _Salt = 0.1
   _Grain = 0.2

23. Silver Polished — Bright polished silver, lowest roughness in the set, faint handling marks.
   _PaintCover = 0
   _MetalColor = #d7d9db
   _MetalRoughness = 0.08
   _RustAmount = 0.03
   _RustScale = 1.3
   _RustDark = #1c1c1e
   _RustBright = #5a5a5e
   _EdgeRust = 0.08
   _UpRust = 0.08
   _Streaks = 0.03
   _Pitting = 0.03
   _EdgeWear = 0.5
   _Scratches = 0.22
   _Grime = 0.05
   _Dust = 0.08
   _Grain = 0.1
   _Relief = 0.6

DEFAULTS
   _PaintColor (Paint colour) = #33523f
   _PaintCover (Paint coverage) = 0.72
   _PaintRoughness (Paint roughness) = 0.5
   _PaintFade (Paint fade / chalking) = 0.35
   _Flaking (Paint flaking / chips) = 0.6
   _MetalColor (Metal colour) = #777c80
   _MetalRoughness (Metal roughness) = 0.42
   _Metallic (Metallic (bare metal)) = 1
   _RustAmount (Rust amount) = 0.55
   _RustScale (Rust scale) = 1
   _RustDark (Rust dark (old centre)) = #3f1f0e
   _RustBright (Rust bright (fresh edge)) = #a85624
   _EdgeRust (Edge / curvature rust) = 0.65
   _UpRust (Up-facing pooling rust) = 0.45
   _Streaks (Gravity rust streaks) = 0.5
   _Pitting (Pitting) = 0.55
   _EdgeWear (Edge wear (bright metal)) = 0.45
   _Scratches (Scratches) = 0.3
   _Grime (Grime) = 0.3
   _Dust (Dust (up-facing)) = 0.25
   _Salt (Salt / white corrosion) = 0
   _Wet (Wet (darken + sheen)) = 0
   _Pattern (Pattern) = None
   _PlateSize (Plate size (m)) = 0.6
   _RivetSize (Rivet radius (m)) = 0.016
   _SeamDepth (Seam / profile depth) = 0.7
   _Projection (Projection) = Triplanar
   _PatternScale (Pattern scale (x)) = 1
   _BlendSharpness (Triplanar blend sharpness) = 6
   _UVScale (UV scale X (m per UV unit)) = 2
   _UVScaleY (UV scale Y (m per UV unit)) = 2
   _Rotation (Projection rotation (deg)) = 0
   _Seed (Variation seed) = 7
   _AntiRepeat (Anti-repeat macro variation) = 0.5
   _Relief (Relief strength (normal)) = 1
   _Grain (Surface grain) = 0.5
   _POMDepth (POM depth (m)) = 0.012
   _POMSteps (POM steps (0 = off)) = 8
   _POMFadeDistance (POM fade distance (m)) = 20

Unity compile and Quest frame time are NOT verified — check the Console
on import and profile in headset.
