Carpet & Fabric Shader — Quest/CarpetFabric
Unity 2022.3.22f1, Built-in Render Pipeline, VRChat Worlds SDK 3.10.6, standalone Quest.

Files: CarpetFabricQuest.shader, Editor/CarpetFabricShaderGUI.cs (preset dropdown),
Editor/CarpetFabricSlimExport.cs, Editor/CarpetFabricBakeWindow.cs, this README.
No textures. Drag the unzipped folder into Assets, Create > Material,
Shader > Quest > CarpetFabric, pick a Preset, drag the material onto
the mesh. That is the whole drag-and-drop route: a preset also sets
Projection to match its surface (rug/fabric = UV, wall-to-wall =
Triplanar), so there is no mode to fix up afterwards. It leaves
Rotation, Seed, Weave Relief and Cull alone.

RUG (thick slab mesh, UV 0-1 on top): Projection = UV. Pattern is inset
inside Border Width; sides and outer band are solid Edge Colour;
underside is woven backing. Cull = Back (one-sided) is correct for a
thick rug. Only use Cull = Off on a thick mesh if you must see the
backing from below at glancing angles — never on a flat plane, or the
pattern shows through mirrored with no edge.
WALL-TO-WALL CARPET: Projection = Triplanar, Border Width 0, Pattern
Scale in metres. SOFA/CURTAIN FABRIC: Projection = UV, Border Width 0.
A rug preset (Border Width above 0) dragged onto a curtain makes the
curtain solid Edge Colour — that is the rug-edge rule working. Use a
fabric preset, or duplicate the material and set Border Width 0.
Anti-shimmer: fine weave/fleck detail fades to its average colour as
it approaches pixel size (cycles-per-pixel footprint fade), in the
preview and in Unity, so curtains and distant carpet settle instead
of sparkling. Close up, full detail returns.
BAKE-TO-PBR (optional, for distant carpet/fabric): select the finished
material, Quest > Bake Carpet Fabric, pick size + repeats, Bake. It
writes Albedo / Normal / Mask PNGs to Assets/CarpetFabricBakes and
reports the metre size of one bake tile. Make a Standard material,
assign Albedo + Normal (import Normal as Normal map, wrap Repeat),
set Tiling = surface size / bake metre size. The bake ignores
Rotation and UV Scale: repeats across the bake sets the density and
the reported metre size comes from Pattern Scale. Procedural cost is
then zero; you lose pile sheen, fuzz, live presets, pattern rotation
and the solid-edge / border behaviour, and medallion/border rugs do
not tile.

PERFORMANCE (optimisation pass, output-identical only): no property,
range, default, preset or precision changed, and no half precision
added. Findings from the code: the dominant per-pixel cost is noise -
fbm is 3 octaves of value noise (12 hashes), and a default Persian
rug pixel ran pattern + dye fbm + cut-pile weave fbm/vnoise + wear
fbm + dirt fbm, plus border maths over the whole field, anisotropic
sheen, fuzz fresnel, specular pow and a box-projected reflection
probe sample. Triplanar can run the whole sample up to 3x where
blend weights pass 0.01 (a flat floor runs one plane); each extra
realtime light repeats the full sample in ForwardAdd; ShadowCaster
runs no pattern maths. Cull Off (two-sided) roughly doubles covered
pixels on a closed mesh - keep Cull Back on thick/closed geometry.
Applied, all exact-zero/early-out/reuse: pattern maths skipped deep
inside the solid border and border maths skipped in the field (only
the 0.008 blend band runs both); footprint-faded fbm/vnoise skipped
when its fade is exactly 0 (dye, wear, dirt, weave height, plain/
shag/velvet/sisal/denim/pinstripe/worn-backing detail, rug side
fibre, backing weave); dye skipped at Dye Variation exactly 0;
chintz-only hash no longer runs for the other 30 patterns; one
rotation cos/sin shared by triplanar planes; derivative relief
skipped at exactly zero strength (Weave Relief 0, or past 14 m in
ForwardBase); specular + probe skipped at Roughness exactly 1;
editor normal-bake no longer runs the discarded pattern sample.
No new Performance toggle was added: wear/dirt/fade/sheen/fuzz
already gate off at 0, and slim export / bake-down (below) are the
opt-in cheaper routes for finished carpet. Editor GUI, slim export
and bake window files are unchanged. No frame-time gain is claimed:
Unity compile, editor GUI/bake, VRChat upload and Quest frame time
are unverified, and the pre-pass baseline test is still pending, so
any baseline fault is preserved exactly by design.

Patterns (31): Plain Twist Pile, Persian Medallion, Kilim Diamonds, Tartan Plaid, Runner Stripes, Art Deco Fans, Chevron, Damask, Berber Fleck, Sisal Basketweave, Shag, Velvet Plain, Linen Plainweave, Tweed, Corduroy, Denim Twill, Office Carpet Tile, Pub Carpet, Worn Threadbare, Herringbone, Boucle Loops, Moroccan Trellis, Tribal Bands, Gingham Check, Ikat, Leopard, Pinstripe Suiting, Oriental All-Over, Seventies Swirl, Chintz Floral, Houndstooth
Pile/weave types (6): Cut pile, Loop pile, Shag pile, Flatweave, Velvet, Woven fabric

Presets (38) — pattern / weave / UVScale / Scale(m) / A B C Edge / border pile sheen fuzz rough wear dirt fade variation.
Projection is UV unless marked [Triplanar] (wall-to-wall).
  Persian Red Medallion: Persian Medallion / Cut pile / 1 / 2.4 / #7a1f24 #e8d9b0 #27436e #5c161b / 0.14 0.55 0.35 0.5 0.92 0.25 0.15 0.1 0.4
  Persian Indigo: Persian Medallion / Cut pile / 1 / 2.4 / #22355e #e3d3a8 #9c2b2e #182747 / 0.14 0.55 0.35 0.5 0.92 0.2 0.12 0.08 0.4
  Kilim Anatolian: Kilim Diamonds / Flatweave / 3 / 0.9 / #a63a2a #e8dcc0 #2e4a5e #7e2c20 / 0.07 0.3 0.15 0.35 0.95 0.35 0.2 0.2 0.5
  Kilim Sand: Kilim Diamonds / Flatweave / 3 / 0.9 / #d9c8a6 #8a5a3a #5e6e5a #b8a37e / 0.07 0.3 0.15 0.35 0.95 0.3 0.18 0.15 0.5
  Tartan Royal Stewart: Tartan Plaid / Woven fabric / 4 / 0.55 / #a8232a #1e3a2e #e8e0c8 #7e1a20 / 0 0.25 0.25 0.3 0.9 0.15 0.1 0.05 0.3
  Tartan Black Watch: Tartan Plaid / Woven fabric / 4 / 0.55 / #1c2e3a #14241c #3a5a6e #121e26 / 0 0.25 0.25 0.3 0.9 0.15 0.1 0.05 0.3
  Runner Stripes Indigo: Runner Stripes / Flatweave / 2 / 1.1 / #2e4460 #e0d6bc #b0563a #22334a / 0.05 0.35 0.2 0.4 0.94 0.3 0.2 0.15 0.4
  Art Deco Gold: Art Deco Fans / Cut pile / 5 / 0.5 / #1e2a30 #c9a24b #e8dcc0 #162024 / 0.04 0.45 0.45 0.45 0.9 0.1 0.08 0.05 0.3
  Chevron Grey Wool: Chevron / Cut pile / 6 / 0.45 / #8b8d90 #e6e2d8 #4a4c50 #6e7073 / 0 0.5 0.3 0.5 0.93 0.2 0.15 0.05 0.4
  Damask Sage: Damask / Woven fabric / 4 / 0.6 / #9db09a #e9ecdd #6e8268 #7e927a / 0 0.2 0.4 0.35 0.88 0.1 0.08 0.05 0.3
  Berber Oatmeal: Berber Fleck / Loop pile / 3 / 0.8 / #ddd2ba #8a6f4d #5e5648 #c4b694 / 0.03 0.45 0.2 0.55 0.96 0.25 0.2 0.1 0.55
  Sisal Natural: Sisal Basketweave / Flatweave / 8 / 0.3 / #c2a878 #a68a5c #8a7148 #a68a5c / 0.02 0.2 0.1 0.3 0.97 0.2 0.2 0.1 0.5
  Shag Burnt Orange: Shag / Shag pile / 3 / 0.8 / #c45a28 #e08a4a #8a3a1c #9c4820 / 0 0.95 0.4 0.8 0.95 0.2 0.15 0.15 0.6
  Shag Cream: Shag / Shag pile / 3 / 0.8 / #e9e0cc #f4ecd9 #c9b896 #d3c4a4 / 0 0.95 0.4 0.8 0.95 0.2 0.18 0.08 0.5
  Velvet Emerald Sofa: Velvet Plain / Velvet / 2 / 1 / #14503e #1e6e54 #0c382c #0e4032 / 0 0.35 0.85 0.6 0.82 0.1 0.06 0.05 0.35
  Velvet Burgundy Curtain: Velvet Plain / Velvet / 2 / 1 / #5e1a26 #7e2838 #3e1018 #4a141e / 0 0.35 0.85 0.6 0.82 0.1 0.06 0.05 0.35
  Linen Natural Curtain: Linen Plainweave / Woven fabric / 10 / 0.25 / #e2d8c4 #cfc0a4 #b8a888 #cfc0a4 / 0 0.12 0.2 0.3 0.94 0.12 0.1 0.08 0.45
  Tweed Donegal: Tweed / Woven fabric / 8 / 0.3 / #6e6252 #a89880 #8a4a3a #5a5042 / 0 0.18 0.2 0.4 0.95 0.2 0.12 0.08 0.6
  Corduroy Rust: Corduroy / Velvet / 14 / 0.18 / #a8542e #c46e40 #7e3c20 #8a4426 / 0 0.3 0.55 0.5 0.9 0.25 0.15 0.12 0.4
  Denim Indigo: Denim Twill / Woven fabric / 12 / 0.2 / #2c4468 #7e96b4 #1e304c #243856 / 0 0.15 0.3 0.3 0.92 0.4 0.15 0.3 0.45
  Office Tile Charcoal: Office Carpet Tile / Loop pile / 6 / 0.5 / #3c3f44 #5a5e64 #2a2c30 #303338 / 0 0.3 0.12 0.35 0.97 0.35 0.3 0.05 0.5 [Triplanar]
  Office Tile Blue Fleck: Office Carpet Tile / Loop pile / 6 / 0.5 / #36486a #5e7ca6 #26334c #2c3c58 / 0 0.3 0.12 0.35 0.97 0.35 0.3 0.05 0.5 [Triplanar]
  Pub Carpet Classic: Pub Carpet / Cut pile / 7 / 0.4 / #6e1e24 #c9a24b #2e4a3a #52161b / 0 0.5 0.25 0.5 0.94 0.55 0.45 0.2 0.5 [Triplanar]
  Worn Hall Runner: Worn Threadbare / Cut pile / 2 / 1.2 / #8a4a42 #cbb894 #4a5a6e #6e3a34 / 0.08 0.25 0.12 0.3 0.96 0.9 0.5 0.55 0.6
  Herringbone Wool: Herringbone / Woven fabric / 8 / 0.3 / #7a7264 #a89c88 #5a5346 #655e50 / 0 0.18 0.25 0.4 0.94 0.2 0.12 0.08 0.5
  Bouclé Ivory Sofa: Boucle Loops / Loop pile / 10 / 0.25 / #ece4d2 #f6f0e0 #d3c4a6 #ddd0b4 / 0 0.4 0.3 0.65 0.95 0.12 0.1 0.05 0.55
  Moroccan Trellis: Moroccan Trellis / Cut pile / 5 / 0.5 / #e6ddca #3a4a5e #b0563a #cbbfa2 / 0.04 0.45 0.3 0.5 0.93 0.2 0.15 0.08 0.4
  Tribal Bands Earth: Tribal Bands / Flatweave / 3 / 0.9 / #b8a284 #7e3a2a #33424e #9a8668 / 0.05 0.3 0.15 0.35 0.95 0.35 0.22 0.2 0.5
  Gingham Red Curtain: Gingham Check / Woven fabric / 8 / 0.3 / #f0e8da #b03a3a #7e2828 #d8cbb2 / 0 0.12 0.2 0.3 0.92 0.1 0.08 0.1 0.3
  Ikat Indigo: Ikat / Flatweave / 4 / 0.6 / #e3dcc8 #2e4468 #8aa2bc #c9bfa4 / 0.03 0.3 0.2 0.4 0.94 0.25 0.15 0.15 0.5
  Leopard Lounge: Leopard / Cut pile / 5 / 0.5 / #c99a5c #3a2a1c #8a5f34 #a87e48 / 0 0.5 0.4 0.55 0.92 0.2 0.12 0.08 0.5
  Pinstripe Charcoal Suit: Pinstripe Suiting / Woven fabric / 10 / 0.25 / #2e3034 #c9ccd2 #4a4e54 #24262a / 0 0.12 0.35 0.25 0.9 0.1 0.08 0.05 0.3
  Oriental All-Over Blue: Oriental All-Over / Cut pile / 6 / 0.45 / #2c4468 #e0d2a8 #9c3a34 #22344e / 0.1 0.5 0.35 0.5 0.92 0.25 0.15 0.1 0.45
  Seventies Swirl: Seventies Swirl / Cut pile / 4 / 0.6 / #c46a30 #e8c98a #6e4a2a #9c5426 / 0 0.6 0.35 0.6 0.93 0.3 0.2 0.25 0.5
  Chintz Rose Sofa: Chintz Floral / Woven fabric / 4 / 0.6 / #f0e6d4 #c46a7e #6e8a5a #d8c8ae / 0 0.15 0.3 0.35 0.9 0.15 0.1 0.12 0.4
  Houndstooth Coat: Houndstooth / Woven fabric / 9 / 0.28 / #e8e4da #26282c #8a8d92 #cfc9ba / 0 0.15 0.25 0.35 0.93 0.15 0.1 0.05 0.35
  Plain Twist Greige Carpet: Plain Twist Pile / Cut pile / 3 / 0.8 / #a89c8c #bcb0a0 #8a7e6e #948876 / 0 0.55 0.35 0.55 0.94 0.25 0.22 0.08 0.5 [Triplanar]
  Plain Twist Deep Teal: Plain Twist Pile / Cut pile / 3 / 0.8 / #1e4a4e #2a5e62 #143638 #183c40 / 0 0.55 0.35 0.55 0.94 0.2 0.15 0.05 0.5 [Triplanar]

Not verified: Unity 2022.3 compile and Quest 3 frame time. Check the
Console on import and profile in headset before shipping.
