TileFloorQuest — Quest/TileFloor
Procedural tile-floor smart material for VRChat standalone Quest.
Unity 2022.3.22f1, Built-in Render Pipeline, VRChat Worlds SDK 3.10.6.
Opaque, no textures. 6 layouts x 13 materials, 24 presets incl. bath/poolroom.
Not a URP/HDRP drop-in.

INSTALL (quick apply)
1. Drag the unzipped folder into Assets. Wait for compile, no Console errors.
2. Create > Material, Shader dropdown > Quest > TileFloor.
3. Pick a Preset at the top of the Inspector (needs the Editor folder;
   without it, set the values below by hand).
4. Drag the material onto the floor. Triplanar projection, world metres:
   set Tile Size to the real tile size. No UVs needed.

KEY CONTROLS
Layout / Material / Tile Size (m) / Checker Mix / Pattern Rotation / Seed
Colour A / Colour B / Grout Colour / Per-Tile Variation
Grout Width (fraction of tile) / Edge Bevel / Grout Recess Depth /
Normal Relief Strength / Parallax Grout (POM) + POM Depth + POM Fade Distance
Tile Roughness / Grout Roughness / Detail Scale / Detail Strength /
Wear / Dirt / Wetness
Projection Triplanar|UV / UV Scale / Triplanar Blend Sharpness

STRIPPING UNUSED CODE
- Uniform gates: layout/material/projection/POM are uniform branches;
  untaken sides cost no execution on Quest (Adreno), only instruction cache.
  POM off (or POM Depth 0 / beyond POM Fade) and Wetness 0 skip their
  maths entirely. Exact-zero gates also skip: Checker Mix 0 (A/B swap),
  Per-Tile Variation 0 (tint + height jitter), Wear 0 (edge wear +
  scratches), Dirt 0 (dirt patch fbm), Pattern Rotation 0 (rotation
  trig) and Normal Relief 0 (bump-normal maths). Height reuses the
  layout result already computed for shading, the hexagon parity hash
  is skipped where parity cannot be used, grout noise is skipped where
  the grout mask is exactly 0, and the reflection probe is skipped
  where roughness 1 makes its contribution exactly 0. All of these are
  output-identical; no properties, ranges, defaults or precision changed
  (no half precision added).
- Detail Strength 0 does NOT skip material noise: most materials still
  compute their base mottling/vein/chip fields; it only removes the
  detail contrast. For a cheaper floor use the opt-ins below.
- Cheaper quality-changing opt-ins (existing controls, unchanged
  defaults): POM off or shorter POM Fade; UV projection instead of
  triplanar on curved geometry (one pattern evaluation, not up to
  three); slim export; bake-down. Extra realtime lights each add a
  ForwardAdd pass that re-evaluates the pattern (without POM).
- No keywords/multi_compile for layouts/materials on purpose:
  6 x 13 = 78+ variants would have to compile and ship.
- Slim export: select finished material > Quest > Export Slim Tile Floor
  Shader, then click Export slim shader. Writes a copy with
  TILE_SLIM_LAYOUT / TILE_SLIM_MATERIAL defines (optionally
  TILE_SLIM_NO_POM) so other layouts/materials are removed by the
  preprocessor. Duplicate material, swap shader to Quest/TileFloorSlim.
  Do not change Layout/Material on the slim copy: only the exported pair
  remains in the code.
- Bake-down: Quest > Bake Tile Floor, assign the material in the window
  (it is not pre-selected), then Bake tileable PBR set. Renders
  Albedo/Normal/Mask (R=roughness, G=unused, B=height) PNGs for a plain
  Standard material (Albedo + Normal; Mask is not a direct Standard slot)
  at zero procedural cost. The bake is unrotated UV space and ignores
  Projection, Pattern Rotation and POM. Seamless repeat only for Square /
  Running bond / Octagon and dot (even tiles-across for checker/parity);
  Diamond, Hexagon and Plank bakes seam where the texture repeats.

PRESET VALUES (Layout, Material, TileSize, CheckerMix, ColourA, ColourB,
Grout, GroutWidth, Bevel, GroutDepth, Roughness, GroutRoughness,
DetailScale, DetailStrength, PerTileVariation, Wear, Dirt, Wetness)

1. Checkerboard Vinyl B/W: Square, Plain glaze, 0.3, 1, #17181a, #e8e6df, #8a8a86, 0.03, 0.35, 0.4, 0.32, 0.85, 1, 0.5, 0.25, 0.3, 0.2, 0
2. Diner Checker Mint: Square, Plain glaze, 0.3, 1, #7fb8a4, #f2ead8, #9a958a, 0.03, 0.35, 0.4, 0.3, 0.85, 1, 0.5, 0.3, 0.35, 0.25, 0
3. Carrara Marble Large: Square, Marble, 0.6, 0, #e9e7e2, #5a5e66, #b9b6ae, 0.02, 0.5, 0.5, 0.16, 0.8, 1, 0.85, 0.3, 0.1, 0.08, 0
4. Marble Checker: Square, Marble, 0.4, 1, #ece9e3, #23252a, #8f8c84, 0.025, 0.5, 0.55, 0.15, 0.8, 1, 0.8, 0.3, 0.15, 0.1, 0
5. Terrazzo Classic: Square, Terrazzo, 0.4, 0, #d8d2c4, #8a4f3a, #a49c8c, 0.03, 0.4, 0.45, 0.28, 0.85, 1, 0.95, 0.35, 0.2, 0.15, 0
6. Terrazzo Rose: Square, Terrazzo, 0.4, 0, #e3cfc6, #a85f52, #bfa79c, 0.03, 0.4, 0.45, 0.25, 0.85, 1.2, 0.95, 0.35, 0.15, 0.1, 0
7. Victorian Encaustic: Square, Encaustic motif, 0.2, 0, #e6dcc4, #31456b, #7d7668, 0.04, 0.4, 0.5, 0.55, 0.9, 1, 1, 0.4, 0.45, 0.35, 0
8. Encaustic Terracotta: Square, Encaustic motif, 0.2, 0, #e8d9bd, #a44a2e, #8a7a66, 0.04, 0.4, 0.5, 0.6, 0.9, 1, 1, 0.45, 0.5, 0.4, 0
9. Moroccan Teal Ceramic: Square, Ceramic crackle, 0.15, 0, #1f7a78, #7fc4b8, #d8d2c0, 0.05, 0.55, 0.6, 0.22, 0.8, 1, 0.8, 0.65, 0.2, 0.12, 0
10. Sage Ceramic: Square, Ceramic crackle, 0.25, 0, #9db3a0, #c9d6c6, #e3ded0, 0.04, 0.5, 0.55, 0.25, 0.8, 1, 0.7, 0.5, 0.15, 0.1, 0
11. Slate Running Bond: Running bond, Slate, 0.45, 0, #3d4653, #5d6a78, #2a2e33, 0.035, 0.45, 0.65, 0.72, 0.95, 1, 0.85, 0.6, 0.3, 0.25, 0
12. Concrete Large Format: Square, Concrete, 0.8, 0, #a9a9a4, #8b8b86, #6f6f6a, 0.02, 0.3, 0.4, 0.62, 0.92, 1, 0.8, 0.45, 0.35, 0.35, 0
13. Travertine: Running bond, Travertine, 0.5, 0, #d9c6a8, #b89b74, #a08a6c, 0.03, 0.4, 0.5, 0.5, 0.9, 1, 0.85, 0.5, 0.3, 0.2, 0
14. Wood Plank: Plank, Wood grain, 0.4, 0, #9a6b42, #6e4a2c, #4c3826, 0.02, 0.3, 0.35, 0.45, 0.85, 1, 0.85, 0.55, 0.3, 0.15, 0
15. Hex Marble Mosaic: Hexagon, Marble, 0.14, 0, #e7e4dc, #6a6e76, #9c988e, 0.07, 0.5, 0.6, 0.2, 0.85, 0.7, 0.7, 0.5, 0.15, 0.12, 0
16. Octagon & Dot: Octagon & dot, Porcelain, 0.3, 0, #eceae4, #1d1f24, #8f8c84, 0.035, 0.5, 0.55, 0.2, 0.85, 1, 0.6, 0.3, 0.2, 0.15, 0
17. Diamond Marble: Diamond, Marble, 0.35, 1, #e9e6df, #3a3d44, #96928a, 0.03, 0.5, 0.55, 0.16, 0.8, 1, 0.8, 0.3, 0.12, 0.1, 0
18. Terracotta Brick Floor: Running bond, Ceramic crackle, 0.3, 0, #a85438, #c4744e, #cbb99e, 0.06, 0.55, 0.7, 0.68, 0.95, 1, 0.6, 0.7, 0.5, 0.4, 0
19. Porcelain Gloss: Square, Porcelain, 0.6, 0, #eef0ee, #cfd6d2, #b4b8b4, 0.018, 0.45, 0.45, 0.09, 0.75, 1, 0.5, 0.2, 0.05, 0.05, 0
20. Granite: Square, Granite, 0.45, 0, #7c7f85, #b9bcc0, #55575c, 0.025, 0.4, 0.5, 0.3, 0.85, 1, 0.9, 0.4, 0.15, 0.12, 0
21. Pool Mosaic Aqua: Square, Pool glass mosaic, 0.1, 0, #2fa8b8, #bfeef2, #e8f2ee, 0.09, 0.6, 0.65, 0.12, 0.7, 1, 0.9, 0.7, 0.05, 0.05, 0.55
22. Poolroom White Ceramic: Square, Porcelain, 0.3, 0, #f2f5f3, #d7e4e0, #c2cfca, 0.035, 0.5, 0.55, 0.08, 0.7, 1, 0.45, 0.2, 0.05, 0.06, 0.4
23. Bath Subway Gloss: Running bond, Ceramic crackle, 0.2, 0, #eef2ee, #b9cdc2, #d9dcd2, 0.045, 0.6, 0.65, 0.14, 0.75, 1, 0.65, 0.35, 0.08, 0.08, 0.15
24. Wet Slate Spa: Square, Slate, 0.4, 0, #39424e, #5a6878, #262b31, 0.04, 0.45, 0.7, 0.5, 0.9, 1, 0.9, 0.6, 0.2, 0.15, 0.7

NOT VERIFIED HERE: Unity 2022.3 compile, Editor GUI/bake, VRChat upload
and Quest frame time. The baseline test is still pending, so compare
against the pre-optimisation snapshot hashes recorded on the web page if
the look or frame time differs. No frame-time gain is claimed.
Check the Console on import and profile in headset before shipping.
