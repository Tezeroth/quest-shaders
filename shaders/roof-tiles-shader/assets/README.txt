RoofQuest — procedural roof tiles for Quest / VRChat standalone
Unity 2022.3.22f1, Built-in Render Pipeline (NOT URP/HDRP drop-in).

FILES
  RoofQuest.shader          Shader 'Quest/RoofTiles'. No textures.
  Editor/RoofShaderGUI.cs   Preset PBR-set dropdown in the Inspector.
  Editor/RoofBakeWindow.cs  Menu Quest > Bake Roof Tiles (tileable PBR bake).
Keep the Editor folder inside Assets. The shader works without it;
preset values below let you set any set by hand.

SETUP (simple default)
1. Drag the unzipped folder into Assets. Check Console: no shader errors.
2. Create > Material, Shader dropdown > Quest > RoofTiles.
3. Pick a Preset PBR Set at the top of the Inspector.
4. Drag the material onto your roof slopes. Slope-aligned projection
   is default: courses stay level and run down any pitch, true-metre
   tile size, no UVs or tangents needed. Keep the object static;
   for moving objects switch Projection to UV (needs a clean unwrap).
5. Turret cone: duplicate the material for the cone only, Projection
   = Cone wrap, set Cone Centre X/Z to the cone axis, Cone Eave
   Radius to its base radius, Cone Eave Height Y to the eave height.
   Courses wrap around the cone side as level rings, joints running
   up to the point. Cone Seam Angle puts the one seam line at the
   back. (Slope projection on a cone bunches/mirrors tiles -- its
   across-coordinate is not arc length around the side.)
6. Ridge/hip caps are geometry (half-round cap logs along ridge and
   hips, hiding the course meeting line at corners). Duplicate the
   material for the logs, Projection = UV, unwrap U around the log
   and V along it, both in metres, UV Scale X/Y = 1. Slope
   projection mirrors at the top of a log, so do not use it there.
   A single outward plane works for a facade roof nobody goes behind;
   it is invisible from behind (backface culling).

PROFILES: 0 Slate, 1 Clay Plain, 2 Pantile, 3 Double Roman, 4 Concrete Flat, 5 Spanish Barrel, 6 Asphalt Shingle, 7 Cedar Shake, 8 Standing Seam Metal, 9 Thatch

PRESET VALUES (defaults first; each preset overrides what it lists)
Defaults: _Profile=2, _TileWidth=0.25, _Gauge=0.26, _Stagger=0, _SideGap=0.004, _ButtLift=0.02, _ProfileAmp=0.045, _BaseColor=#9a4a2e, _VarColor=#b4623c, _PerTileVariation=0.55, _Mottling=0.45, _GapColor=#2e2119, _ButtShadow=0.65, _Roughness=0.85, _Metallic=0, _Glaze=0, _Relief=1, _Grain=0.5, _Chips=0.15, _Wobble=0.15, _Moss=0.08, _Lichen=0.05, _Soot=0.08, _Efflorescence=0, _Streaks=0.2, _Wet=0, _Dry=0.1, _PatchScale=1, _AntiRepeat=0.6

Terracotta Pantile: (defaults)

Welsh Slate: _Profile=0, _TileWidth=0.25, _Gauge=0.205, _Stagger=0.5, _SideGap=0.004, _ButtLift=0.006, _ProfileAmp=0.002, _BaseColor=#3d4653, _VarColor=#55606e, _PerTileVariation=0.5, _Mottling=0.35, _GapColor=#171b20, _Roughness=0.62, _Glaze=0.12, _Grain=0.65, _Chips=0.1, _Wobble=0.08, _Moss=0.05, _Lichen=0.08, _Soot=0.05, _Streaks=0.25, _Dry=0.05

Spanish Slate: _Profile=0, _TileWidth=0.25, _Gauge=0.205, _Stagger=0.5, _SideGap=0.004, _ButtLift=0.005, _ProfileAmp=0.002, _BaseColor=#2f353c, _VarColor=#454d55, _PerTileVariation=0.4, _Mottling=0.3, _GapColor=#121519, _Roughness=0.55, _Glaze=0.18, _Grain=0.55, _Chips=0.06, _Wobble=0.04, _Moss=0.02, _Lichen=0.03, _Streaks=0.2

Fibre-Cement Slate: _Profile=0, _TileWidth=0.3, _Gauge=0.25, _Stagger=0.5, _SideGap=0.003, _ButtLift=0.004, _ProfileAmp=0.001, _BaseColor=#4a4d4f, _VarColor=#5b5e5c, _PerTileVariation=0.25, _Mottling=0.2, _GapColor=#1c1d1d, _Roughness=0.8, _Grain=0.35, _Chips=0.03, _Wobble=0.02, _Moss=0.04, _Lichen=0.04, _Streaks=0.3, _Efflorescence=0.05

Clay Plain Red: _Profile=1, _TileWidth=0.165, _Gauge=0.1, _Stagger=0.5, _SideGap=0.003, _ButtLift=0.012, _ProfileAmp=0.004, _BaseColor=#8f4230, _VarColor=#a85a3e, _PerTileVariation=0.6, _Mottling=0.5, _GapColor=#2c1c14, _Roughness=0.88, _Grain=0.55, _Chips=0.18, _Wobble=0.2, _Moss=0.06, _Lichen=0.05, _Streaks=0.2

Staffordshire Blue Plain: _Profile=1, _TileWidth=0.165, _Gauge=0.1, _Stagger=0.5, _SideGap=0.003, _ButtLift=0.011, _ProfileAmp=0.003, _BaseColor=#333a46, _VarColor=#454f5e, _PerTileVariation=0.35, _Mottling=0.25, _GapColor=#14181e, _Roughness=0.52, _Glaze=0.3, _Grain=0.3, _Chips=0.05, _Wobble=0.05, _Moss=0.02, _Streaks=0.25

Norfolk Pantile: _Profile=2, _TileWidth=0.2, _Gauge=0.27, _Stagger=0, _SideGap=0.004, _ButtLift=0.02, _ProfileAmp=0.04, _BaseColor=#4c3a34, _VarColor=#63483c, _PerTileVariation=0.55, _Mottling=0.5, _GapColor=#1e1512, _Roughness=0.82, _Grain=0.5, _Chips=0.15, _Wobble=0.18, _Moss=0.12, _Lichen=0.08, _Streaks=0.3

Double Roman Brown: _Profile=3, _TileWidth=0.3, _Gauge=0.345, _Stagger=0, _SideGap=0.005, _ButtLift=0.025, _ProfileAmp=0.04, _BaseColor=#6e4530, _VarColor=#84563c, _PerTileVariation=0.45, _Mottling=0.45, _GapColor=#241610, _Roughness=0.86, _Grain=0.55, _Chips=0.12, _Wobble=0.06, _Moss=0.06, _Lichen=0.04, _Streaks=0.25, _Efflorescence=0.06

Concrete Flat Grey: _Profile=4, _TileWidth=0.3, _Gauge=0.345, _Stagger=0.5, _SideGap=0.005, _ButtLift=0.02, _ProfileAmp=0.004, _BaseColor=#6d6e6c, _VarColor=#7f807c, _PerTileVariation=0.35, _Mottling=0.4, _GapColor=#242524, _Roughness=0.92, _Grain=0.65, _Chips=0.1, _Wobble=0.03, _Moss=0.05, _Lichen=0.05, _Streaks=0.35, _Efflorescence=0.15

Concrete Flat Red: _Profile=4, _TileWidth=0.3, _Gauge=0.345, _Stagger=0.5, _SideGap=0.005, _ButtLift=0.02, _ProfileAmp=0.004, _BaseColor=#7c4030, _VarColor=#8f5240, _PerTileVariation=0.4, _Mottling=0.45, _GapColor=#281812, _Roughness=0.9, _Grain=0.6, _Chips=0.12, _Wobble=0.03, _Moss=0.05, _Streaks=0.3, _Efflorescence=0.12

Spanish Barrel: _Profile=5, _TileWidth=0.2, _Gauge=0.35, _Stagger=0, _SideGap=0.003, _ButtLift=0.03, _ProfileAmp=0.07, _BaseColor=#a85a38, _VarColor=#c07348, _PerTileVariation=0.6, _Mottling=0.5, _GapColor=#331d10, _Roughness=0.84, _Grain=0.5, _Chips=0.15, _Wobble=0.2, _Moss=0.03, _Dry=0.25, _Streaks=0.12

Glazed Green Pantile: _Profile=2, _TileWidth=0.25, _Gauge=0.26, _Stagger=0, _SideGap=0.004, _ButtLift=0.02, _ProfileAmp=0.045, _BaseColor=#1f5a4a, _VarColor=#2a7260, _PerTileVariation=0.3, _Mottling=0.18, _GapColor=#0e241e, _Roughness=0.2, _Glaze=1, _Grain=0.12, _Chips=0.04, _Wobble=0.04, _Moss=0.01, _Streaks=0.1, _Wet=0.15

Asphalt Shingle Charcoal: _Profile=6, _TileWidth=0.3, _Gauge=0.14, _Stagger=0.5, _SideGap=0.01, _ButtLift=0.008, _ProfileAmp=0.001, _BaseColor=#333336, _VarColor=#48484c, _PerTileVariation=0.5, _Mottling=0.55, _GapColor=#101012, _Roughness=0.95, _Grain=0.9, _Chips=0.08, _Wobble=0.03, _Moss=0.03, _Lichen=0.03, _Streaks=0.2

Cedar Shake: _Profile=7, _TileWidth=0.2, _Gauge=0.19, _Stagger=0.5, _SideGap=0.006, _ButtLift=0.02, _ProfileAmp=0.006, _BaseColor=#7a5c40, _VarColor=#947452, _PerTileVariation=0.7, _Mottling=0.55, _GapColor=#241a10, _Roughness=0.94, _Grain=0.85, _Chips=0.25, _Wobble=0.35, _Moss=0.1, _Lichen=0.06, _Streaks=0.3, _Dry=0.2

Zinc Standing Seam: _Profile=8, _TileWidth=0.4, _Gauge=2.5, _Stagger=0, _SideGap=0, _ButtLift=0, _ProfileAmp=0.028, _BaseColor=#7d868c, _VarColor=#939da2, _PerTileVariation=0.2, _Mottling=0.25, _GapColor=#2c3236, _Roughness=0.42, _Metallic=0.85, _Glaze=0.2, _Grain=0.2, _Chips=0.02, _Wobble=0.01, _Moss=0, _Lichen=0, _Soot=0.04, _Streaks=0.35, _ButtShadow=0.2

Copper Verdigris Seam: _Profile=8, _TileWidth=0.4, _Gauge=2.5, _Stagger=0, _SideGap=0, _ButtLift=0, _ProfileAmp=0.028, _BaseColor=#4e8a7c, _VarColor=#6aa894, _PerTileVariation=0.45, _Mottling=0.6, _GapColor=#1c332c, _Roughness=0.55, _Metallic=0.55, _Glaze=0.1, _Grain=0.35, _Chips=0.05, _Wobble=0.01, _Moss=0.02, _Soot=0.05, _Streaks=0.4, _ButtShadow=0.2

Thatched: _Profile=9, _TileWidth=0.06, _Gauge=0.3, _Stagger=0.5, _SideGap=0, _ButtLift=0.045, _ProfileAmp=0.012, _BaseColor=#8a6f42, _VarColor=#a88954, _PerTileVariation=0.5, _Mottling=0.6, _GapColor=#33270f, _Roughness=1, _Grain=1, _Chips=0.1, _Wobble=0.4, _Moss=0.15, _Lichen=0.03, _Soot=0.06, _Streaks=0.25, _Dry=0.15, _ButtShadow=0.45

Mossy Old Slate: _Profile=0, _TileWidth=0.25, _Gauge=0.205, _Stagger=0.5, _SideGap=0.005, _ButtLift=0.007, _ProfileAmp=0.003, _BaseColor=#3a4248, _VarColor=#4e5852, _PerTileVariation=0.65, _Mottling=0.6, _GapColor=#14181a, _Roughness=0.85, _Grain=0.75, _Chips=0.3, _Wobble=0.25, _Moss=0.85, _Lichen=0.55, _Soot=0.15, _Streaks=0.5, _Wet=0.35, _PatchScale=0.7

Weathered Wet Clay: _Profile=2, _TileWidth=0.25, _Gauge=0.26, _Stagger=0, _SideGap=0.005, _ButtLift=0.021, _ProfileAmp=0.045, _BaseColor=#7e3f2a, _VarColor=#96543a, _PerTileVariation=0.7, _Mottling=0.65, _GapColor=#221410, _Roughness=0.7, _Grain=0.7, _Chips=0.35, _Wobble=0.3, _Moss=0.55, _Lichen=0.3, _Soot=0.2, _Streaks=0.6, _Wet=0.7, _Dry=0, _PatchScale=0.8

QUEST NOTES
- Target 3.0, no custom keywords/variants, no dynamic array indexing.
- Slope/cone-wrap/UV modes = one pattern evaluation; triplanar up
  to three (axes under 0.4% skipped; world-only patch fields are
  computed once and shared across axes). A 45-degree roof ghosts
  under triplanar blend; slope mode is the optimal default.
- POM gated: steps 0 = off (camera maths skipped too), distance
  fade, head-on skip. Default 8. The march reuses its previous
  height instead of re-evaluating the layout at the end.
- Weathering layers at 0 cost nothing (uniform-gated). At the
  Terracotta defaults the noise stack is the main cost: 21 value-
  noise calls per shade evaluation (wobble, mottling, grain, chips,
  two patch fields, moss, lichen, streaks, dry), each 4 hashes,
  plus up to 9 POM layout evaluations (hash + profile curve each).
- Exact gates: cone atan2/sqrt run for Cone wrap only; rotation
  sin/cos skipped at exactly 0 degrees; stagger parity skipped at
  stagger 0; Relief 0 skips the derivative normal. Default look
  and every existing property/default are unchanged; no half
  precision added and no existing toggle keyword-converted, so
  saved materials keep working.
- PERFORMANCE (opt-in, default OFF, changes look): tick
  'Cheap patch fields' (_PerfCheapPatches) to collapse the patch
  fields to one fbm instead of up to four (saves 3 fbm = 9 value-
  noise calls per shade evaluation at defaults). Moss/soot/wet,
  dry and lichen then follow the anti-repeat field, so patches
  correlate. Presets do not reset it. Turn it OFF before baking
  for a full-quality bake, or the bake matches the cheap look.
  No frame-time gain is claimed: profile on Quest.
- _Preset is declared in Properties for the Inspector/Editor GUI
  only and never read by the shader code (zero runtime cost);
  _BakeMode is Editor-bake only, hidden in the Inspector. Without
  the Editor folder the preset choice does nothing and the bake
  menu is absent; set values by hand from the list above. Editor
  GUI and bake window are unchanged.
- Keep roofs within ~200 m of origin (world-space pattern precision).
- Bake route for distant roofs: Quest > Bake Roof Tiles, then a
  Standard material with the baked set at zero procedural cost.
- Unity compile and Quest frame time NOT verified, and the
  pre-optimisation baseline has not yet been tested in Unity
  or on Quest. Check Console on import; profile in headset
  with roofing filling the view.
