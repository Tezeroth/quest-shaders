Concrete Brutalist Quest - triplanar concrete smart material
Unity 2022.3.22f1, Built-in Render Pipeline, VRChat SDK 3.10.6, standalone Quest.
NOT URP/HDRP. Not yet compiled in Unity or frame-time tested on Quest 3 -
check the Console on import and profile in headset.

FILES
  ConcreteBrutalistQuest.shader      Shader "Quest/ConcreteBrutalist"
  ConcreteBrutalist_Albedo_2K.jpg    sRGB ON
  ConcreteBrutalist_Normal_2K.jpg    Texture Type = Normal map
  ConcreteBrutalist_ORM_2K.jpg       sRGB OFF, R=AO G=Roughness B=Height
All textures: Wrap Repeat, Filter Trilinear, Mip Maps ON, Aniso 4-8.
Seamless / tileable at any Tile Size (0.5-30 m per repeat, default 6).
Base set is hole-free (no baked blowholes/pin pores). Blowhole Pitting
(default 0.35) adds procedural holes in world metres; 0 = none.
Anti-repeat Breakup (default 0.65) blends a rotated/rescaled second
albedo sample in large world-anchored patches + macro drift, so the
repeat does not read and Tile Size need not shrink to hide holes.

QUICK START
1. Drag the folder into Assets. Create a material, set its shader to
   Quest/ConcreteBrutalist, assign the three textures.
2. Drag the material onto static environment geometry. Triplanar is ON by
   default: no UVs or tangents needed. Untick Triplanar only for moving
   objects / clean-UV meshes.
3. Pick a variation below (set the listed values), or mix layers freely.
   Any amount at 0 is skipped entirely and costs nothing on Quest.
4. Place a reflection probe over the concrete (polished/wet need it).

PRESETS (everything not listed: amounts 0, Tint white, Roughness Scale 1,
Normal Strength 1, Tile Size 6, Anti-repeat 0.65, Pitting 0.35, Wetness 0)
  Smooth Poured        Pitting 0, Normal 0.22, Detail 0.08,
                       Colour Variation 0.3, Roughness 0.95 (truly smooth;
                       other variations keep bumpy stone relief)
  Board-Formed         Board-Formed 1, Board Width 0.22, Normal 1.1
  Exposed Aggregate    Aggregate 1, Aggregate Scale 14, Roughness 0.9
  Bush-Hammered        Bush-Hammered 0.85, Normal 1.2, Pitting 0.15
  Rough Cast           Rough Cast 1, Normal 1.3, Colour Variation 0.5
  Weathered & Stained  Stained 0.9, Patch Size 5.5 m, Grime Streaks 0.5,
                       Colour Var. 0.6 (Patch Size = metres per weathered
                       patch, default 4; larger = broader damp patches)
  Mossy                Moss 0.9, Stained 0.4, Patch Size 4.5 m, Wetness 0.25
  Cracked & Spalled    Cracked 0.9, Spalled 0.8, Stained 0.4
  Polished             Roughness Scale 0.32, Normal 0.35, Detail 0.1,
                       Pitting 0, Reflection 1.2, Colour Variation 0.2
  Dark Basalt          Tint (0.32,0.33,0.36), Roughness 0.85, Normal 1.1
  White Concrete       Tint (1.45,1.44,1.40) [HDR intensity], Colour Var. 0.2,
                       Pitting 0.1, Normal 0.7
  Wet Concrete         Wetness 0.9, Wet Darkening 0.6, Reflection 1.1,
                       Pitting 0.15, Normal 0.8
  Formwork Tie Holes   Tie Holes 1, Tie Spacing 1.2, Board-Formed 0.35
  Grime-Streaked       Grime Streaks 1, Stained 0.6, Patch Size 5 m, Wetness 0.2
Optional on any preset: Panel Joints 0.8 / Panel Spacing 2.4 for panelled
facades (off by default), Seed to shift patterns per building.

COST NOTES
At defaults the variation layers cost nothing (amounts 0, gated and
skipped); the drivers are triplanar sampling, anti-repeat/detail taps
per blended axis, and fbm/value-noise breakup. Flat wall near camera
= 5 material texture taps (3 base + 1 anti-repeat albedo + 1 detail
normal) plus reflection-probe cubemap and shadow attenuation; beyond
~14 m the detail tap drops out. Two/three-axis blends multiply the
material taps (10/15 near camera) and run variation layers per axis.
Voronoi layers (aggregate, bush-hammered, cracked) cost most when on:
one at a time on Quest hero surfaces. Raise Triplanar Sharpness to
blend fewer axes. Far fade blends colour only; it does not skip
sampling or noise. Screen coverage/overdraw multiply all of it.

PERFORMANCE TOGGLES (opt-in, both default OFF, quality changes)
  Performance: single-axis triplanar - dominant projection only;
    cheaper on curved/angled surfaces, harder blend transitions.
  Performance: cheap noise one octave - fbm breakup/stain/moss masks
    drop their second octave; coarser patterns.
Presets do not enable either. Existing properties/defaults/precision
are unchanged and no half precision was added in the optimisation
pass. No frame-time gain is claimed: baseline test of the previous
build is still pending, and Unity compile / Quest frame time are
unverified - check the Console on import and profile in headset.

Projection Rotation (-180..180 degrees, default 0) rotates the triplanar
projection axes around world Y so tie holes / panel joints align to a
building at an angle to the world axes; board rows stay level. Free at 0.
