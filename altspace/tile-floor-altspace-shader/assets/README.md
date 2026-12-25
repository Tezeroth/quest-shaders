# Tile Floor — AltspaceVR (URP port)

AltspaceVR port #26 of Quest/TileFloor (Quest Shader #26). One
drag-and-drop procedural tile-floor smart material: 6 layouts
(Square, Running bond, Diamond, Hexagon, Octagon & dot, Plank),
13 materials (Plain glaze, Marble, Ceramic crackle, Terrazzo,
Slate, Concrete, Encaustic motif, Wood grain, Travertine,
Speckled vinyl, Porcelain, Granite, Pool glass mosaic) and 24
presets including bath/poolroom floors. Grout is recessed with
bevelled tile edges, derivative normal relief and gated parallax
occlusion mapping (POM, 8 steps) so grout sits below the tile
face at grazing angles; per-tile variation, edge wear, dirt and
wetness with puddles. Projected triplanar in world metres by
default, so floors, steps, plinths and coves need no usable UVs
and no tangents — only normals. **Fully procedural: no textures
at all, zero texture memory.** Same 30 properties, ranges,
defaults and 24 presets as the VRChat version, rewritten for URP
includes and HLSL. **No GrabPass, no Scene Color, no Scene
Depth / depth texture read, no opaque texture, no stencil block,
no tessellation, no runtime scripts** — one opaque forward pass
plus ShadowCaster and DepthOnly. 1 Unity unit = 1 m; default
Tile Size 0.3 m. Note: the VRChat original's header/README said
"20 presets" in places — the shipped original actually has 24
presets and 13 materials; corrected here, nothing else changed.

**Read this first:** three things decide whether this works.
1. **Static architecture, triplanar by default.** The pattern is
   world-anchored in true metres, so it goes straight onto big
   static floors with no UVs — tiles continue across step edges
   and between meshes — and would swim across a moving object.
   Moving objects and clean-unwrap hero pieces need UV mode
   (Route B). Judge tile size standing at eye height, not from
   above. Keep floors within ~200 m of the world origin
   (world-space hashing loses precision far out).
2. **Keep the Editor folder.** It adds the 24-preset **Preset**
   dropdown (`Editor/TileFloorAltspaceShaderGUI.cs`), the
   bake-down window (`Altspace > Bake Tile Floor`) and the slim
   exporter (`Altspace > Export Slim Tile Floor Shader`). All
   editor-only: C# does not run in published Altspace worlds, but
   the values they write live in the material and upload with it.
   Without it the shader still works — type preset values from
   Preset values below. It must sit in a folder named `Editor`
   inside `Assets`.
3. **Lighting is main directional + additional lights + ambient
   + reflection probe.** It **receives the main directional
   light's shadow** and casts shadows. Point/spot lamps light it
   in Forward (Quest: at most 4 extra lights per object, only
   the main directional casts shadows). Polished/wet tile sheen
   comes from a baked Reflection Probe over the floor; without
   one it falls back to the scene default reflection and looks
   flat — poolroom floors especially. Ambient is scene SH (or
   one baked-probe ambient per renderer) — there is **no
   lightmap sampling** in this port (a stated deviation: the
   VRChat original sampled lightmaps), so baked light/shadow
   detail does not land on the tile itself. Plan scene lighting
   around that (Route E).

**Not verified:** not compiled in Unity 6000.3.21f1, not Altspace
Builder upload-validated, in-Altspace look and Quest frame time
not measured (see Verification status). Unity compile, Editor
GUI/bake/slim runs, Altspace upload, Quest frame time and
both-eyes stereo are unverified.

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
  in Windows Forward+ lamps will not light the tile (main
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
(including the VRChat `Quest/TileFloor` file) render **pink** in
URP and are flagged by the Builder Materials check — do not drop
the VRChat file into an Altspace project. C# scripts do not run
in published worlds; the Editor scripts are the exception that
proves it — they only write material values / bake textures /
export a shader copy in the editor. Keep **Strip Unused
Variants** ticked and **Probe Blending** / **Box Projection** on
in URP assets including Android, or baked probes will not
blend/box-project even though the app has both on. Your
project's URP assets decide which shader variants the world
carries.

## Files
- `TileFloorAltspaceURP.shader` — Shader `Altspace/TileFloor`.
  No texture slots.
- `Editor/TileFloorAltspaceShaderGUI.cs` — 24-preset dropdown.
  Keep in an `Editor` folder inside Assets. Renamed from the
  VRChat `TileFloorShaderGUI` so both can sit in one project;
  preset names/values/logic identical.
- `Editor/TileFloorAltspaceBakeWindow.cs` — `Altspace > Bake
  Tile Floor`: bakes Albedo/Normal/Mask PNGs (Route D; layout
  repeat seamless only for Square / Running bond / Octagon and
  dot — see Route D).
- `Editor/TileFloorAltspaceSlimExport.cs` — `Altspace > Export
  Slim Tile Floor Shader`: writes a layout/material-only copy
  `Altspace/TileFloorSlim` (Route C).
- `README.md` — this file.
- No textures, no mesh, no generator, no zip required.

## Properties (identical names/labels/ranges/defaults to VRChat version)
30 properties, property lines identical to the VRChat original
(script-checked 16 Dec 2026), including the `[Enum(...)]`
layout/material/projection attributes and `[Toggle]` POM. Two
comment lines differ (preset count corrected 20 → 24, Editor
file renamed); no property line differs. `_BakeMode`/`_BakeTiles`
are hidden and driven by the bake window.

| Property | Label | Range | Default |
|---|---|---|---|
| _Preset | Preset (GUI) | Custom + 24 presets (GUI) | 0 Custom |
| _Layout | Layout | Square/Running bond/Diamond/Hexagon/Octagon and dot/Plank | 0 Square |
| _MaterialType | Material | Plain glaze/Marble/Ceramic crackle/Terrazzo/Slate/Concrete/Encaustic motif/Wood grain/Travertine/Speckled vinyl/Porcelain/Granite/Pool glass mosaic | 0 Plain glaze |
| _TileSize | Tile Size (m) | 0.05–1.5 | 0.3 |
| _CheckerMix | Checker Mix (A/B tiles) | 0–1 | 1 |
| _Rotation | Pattern Rotation (deg) | -180–180 | 0 |
| _Seed | Seed | 0–100 | 7 |
| _ColorA | Colour A | colour | (0.09, 0.09, 0.10) ≈ #17171A |
| _ColorB | Colour B | colour | (0.91, 0.90, 0.87) ≈ #E8E6DE |
| _GroutColor | Grout Colour | colour | (0.54, 0.53, 0.50) ≈ #8A8780 |
| _PerTileVariation | Per-Tile Variation | 0–1 | 0.35 |
| _GroutWidth | Grout Width (fraction of tile) | 0–0.3 | 0.035 |
| _Bevel | Edge Bevel | 0–1 | 0.5 |
| _GroutDepth | Grout Recess Depth | 0–1 | 0.6 |
| _NormalStrength | Normal Relief Strength | 0–2 | 1 |
| _POM | Parallax Grout (POM) | toggle | 1 on |
| _POMDepth | POM Depth | 0–1 | 0.5 |
| _POMFade | POM Fade Distance (m) | 1–30 | 8 |
| _Roughness | Tile Roughness | 0.03–1 | 0.35 |
| _GroutRoughness | Grout Roughness | 0.03–1 | 0.9 |
| _DetailScale | Detail Scale | 0.2–4 | 1 |
| _DetailStrength | Detail Strength (veins/chips/crackle) | 0–1 | 0.8 |
| _Wear | Wear (edges and scratches) | 0–1 | 0.25 |
| _Dirt | Dirt (grout and patches) | 0–1 | 0.2 |
| _Wetness | Wetness (darken + sheen + puddles) | 0–1 | 0 |
| _Projection | Projection | Triplanar/UV | 0 Triplanar |
| _UVScale | UV Scale (tiles across UV 0..1) | 0.1–40 | 4 |
| _TriplanarSharpness | Triplanar Blend Sharpness | 1–16 | 6 |
| _BakeMode | Bake Mode (hidden) | 0 off / 1 albedo / 2 normal / 3 mask | 0 |
| _BakeTiles | Bake Tiles Across (hidden) | tiles | 4 |

A new material is Custom preset with the defaults above
(near-checkerboard plain glaze), not a named preset — pick a
preset at the top of the Inspector or type values below.

## How it works
Layout is closed-form maths in the projection plane (tile units):
square grid, running bond (2:1, half offset), diamond (45° grid),
hexagon (Checker Mix parity is hash-random per tile), octagon
& dot (corner dots take the Colour B side as Checker Mix rises
to 1), plank (3:1 staggered).
Each tile hashes its identity for per-tile tint/value/hue jitter
and slight height jitter; checker parity swaps Colour A/B by
Checker Mix. The analytic height field is 1 on the tile face,
bevelled at the edge, recessed in the grout; derivative bump
turns it into normal relief, and gated POM ray-marches that
height field (8 steps + one interpolation) so grout occludes
correctly at grazing angles, fading out by POM Fade Distance.
Material detail is value-noise/fbm/Voronoi per material: marble
veins, ceramic crackle, terrazzo chips, slate layers, concrete
pits, encaustic motif (rotated 90° on alternate tiles), wood
grain, travertine bands/pits, vinyl speckle, porcelain cloud,
granite crystals, pool-mosaic glass chips. Grout edges are
anti-aliased with screen-space derivatives (ddx/ddy of pattern
coords) and detail contrast fades as the pixel footprint
grows, which reduces sparkle/crawl at distance (base mottling
still evaluates; tiny mosaic can still shimmer — Route E). Dirt concentrates in
grout and patches; wear pales edges and adds scratches; wetness
darkens, drops roughness and makes puddle patches mirror-smooth
— the sheen itself comes from the reflection probe and lights.
Every optional layer is uniform-gated: POM off / Wetness 0 /
Checker Mix 0 skip their maths entirely. There are deliberately
no shader keywords for layout/material: 6 × 13 = 78+ variants
would have to compile and ship; slim export (Route C) strips by
preprocessor instead.

## Baking / triplanar vs UV vs hybrid — which, and why
Plainly, the three projection routes and the bake choice:

| | Triplanar (default, Route A) | UV (Route B) | Hybrid |
|---|---|---|---|
| Best for | Static floors/steps/plinths/coves, no usable unwrap | Moving objects, props, hero pieces with planned unwrap | A whole world |
| Setup cost | None: drag material on, true-metre tiles | Unwrap time per mesh, UV Scale per mesh | Both, split by object type |
| Shading cost | Pattern per contributing axis (flat floor usually 1, corners/curves 2–3; axes under 1% weight skipped) | Pattern once — cheapest per pixel | Architecture triplanar cost, objects UV cost |
| Gains | Tiles flow over edges/curves/between meshes, no seams; Seed per room | Pattern sticks when object moves; per-object alignment | Each surface on its cheapest correct route |
| Watch out | World-anchored: moving meshes swim; two floors align to the world grid, not each other | Stretched UVs stretch tiles; UV POM assumes up-facing floor | Two materials to keep matched (same values) |

**Bake-down vs procedural:** this shader is procedural — all 24
presets cost zero texture memory (each material is a few hundred
bytes of parameters), layout/material/size/colours/wear stay
live, and the cost is fragment maths (see Cost / limits). The
included bake window (Route D) renders a finished floor to
Albedo/Normal/Mask PNGs for a plain URP Lit material:
at 1024², three compressed textures are roughly 1–2 MB with mips
(2048² roughly 4–8 MB; exact size depends on compression format
Unity picks for Android — check the import preview). Baking
trades that memory for near-zero per-pixel procedural cost and
mipmapped distance behaviour, and freezes layout/material/
preset/seed/size/colours/wear/dirt/wetness into the bake; the
POM grout shift and live wet sheen do not survive (height
jitter is frozen into the Normal/Mask height instead), layout
repeat seams for Diamond/Hexagon/Plank, and the Mask needs
repacking for Lit (Route D). Slim export (Route C) is the middle
path: same look, unused layouts/materials removed from the
shader code. Neither baked nor slim is claimed to beat procedural
in frame time without profiling your scene in headset —
procedural spends maths, baked spends memory and bandwidth.
Note this shader does not sample lightmaps, so a Lit bake-down
is also the route if baked lightmap/AO detail on the floor
itself is essential (Lit does sample lightmaps).

## Setup — common prerequisites (once)
Tick each step as you go. Routes A–E then restart numbering.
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
5. Drag `TileFloorAltspaceURP.shader` and this README into
   `Assets`. Create a folder named `Editor` inside `Assets` if
   there is not one already (no folder is downloaded — the files
   come individually) and put the three downloaded `.cs` files
   inside it. Wait for compile; Console must show
   no shader or script errors. Pink material = wrong file (the
   VRChat Built-in shader) or compile error — check Console
   first.
6. Create the material: right-click in Project > Create >
   Material, select it, set Shader dropdown to
   **Altspace/TileFloor**.
7. Pick a **Preset** at the top of the Inspector (24 presets;
   needs the Editor folder — without it, type values from Preset
   values below). Presets set layout/material/size/colours/
   finish only; rotation, seed, Normal Relief, POM, projection,
   UV Scale, Triplanar Sharpness and the hidden bake values are
   left alone, and every value stays tweakable afterwards.
   Tweaking afterwards does not reset the Preset name in Unity.
8. Check your floor mesh scale is real-world metres (a floor
   modelled 10× too big needs tiles 10× bigger, or fix the mesh
   scale). Triplanar Tile Size is true metres.
9. Scene lighting minimum: one directional light (main, casts
   the shadow this floor receives), ambient set, and a
   Reflection Probe (Type **Baked**, then bake) covering polished
   or wet floors. Realtime probes do not update on Quest.
10. Keep the floor within ~200 m of the world origin and static
    for triplanar; plan UV mode for anything that moves.

## Route A — Drag onto the floor (default, triplanar, numbering restarts)
1. Leave Projection = Triplanar. Drag the material onto the
   floor (steps, plinth, cove — same material, tiles flow over
   the edges at world position).
2. Set **Tile Size (m)** to the real tile size (0.3 m checker,
   0.6 m large marble, 0.1 m pool mosaic). Judge standing at eye
   height in Scene/Game view, not from above.
3. Set Layout, Material, Colour A/B, Grout Colour, Checker Mix
   (1 = full A/B checker, 0 = Colour A family only; Hexagon
   parity is hash-random, Octagon dots take the B side).
4. Grout: Grout Width (fraction of tile), Edge Bevel, Grout
   Recess Depth, Normal Relief Strength. Get low and close:
   grout should read recessed, not painted on.
5. POM: leave Parallax Grout on, POM Depth 0.5, POM Fade
   Distance beyond where visitors stand (default 8 m). At a
   grazing angle the grout line should shift against tile faces.
6. Finish: Tile/Grout Roughness, Detail Scale/Strength,
   Per-Tile Variation, Wear, Dirt, Wetness (wet needs the baked
   probe from prerequisite 9 to sheen).
7. Pattern Rotation / Seed if the room needs alignment or a
   different variation roll. Rotation rotates the pattern, not
   the geometry. Done — upload check below when the scene is
   ready.

## Route B — UV mode (moving / hero, numbering restarts)
1. Duplicate the material (keep the triplanar one for static
   architecture — hybrid), set Projection = UV.
2. Confirm the mesh has a clean, unstretched unwrap; stretched
   UVs stretch tiles. No tangents needed (relief is derivative
   bump).
3. Set **UV Scale** = tiles across UV 0..1 (default 4). Tile
   Size (m) no longer applies in UV mode.
4. Layout/material/colours/grout/finish exactly as Route A
   steps 3–7. Pattern now sticks to the surface when it moves;
   seams appear where UV islands meet — hide them under trim or
   align islands to whole tiles.
5. UV POM assumes an up-facing floor: on walls/ceilings the
   parallax slope is wrong — turn POM off for non-floor UV
   pieces, keep normal relief.
6. Per-object alignment is now yours: two UV floors line up only
   if their UVs and UV Scale agree.

## Route C — Slim export (finished floor, numbering restarts)
1. Finish the floor material first (layout/material final);
   keep the full shader in the project for editing.
2. Select the material, open **Altspace > Export Slim Tile
   Floor Shader** (a selected `Altspace/TileFloor` material is
   filled into the **Tile floor material** field; otherwise
   assign it there). It must be an `Altspace/TileFloor`
   material or the **Export slim shader** button stays
   disabled. **Also strip POM parallax code** is unticked by
   default.
3. Tick **Also strip POM parallax code** only if POM is off or
   unwanted on this floor (cheapest form; grout relief then
   comes from normal relief only).
4. Click **Export slim shader**. It writes
   `Assets/TileFloorAltspaceSlim/TileFloorSlim_<material>.shader`
   (shader `Altspace/TileFloorSlim`) with only your layout and
   material compiled in. One slim shader name per project: a
   second export overwrites the name — rename the shader inside
   the file if you need two different slim floors.
5. Duplicate the material, set its shader to
   **Altspace/TileFloorSlim** — all Inspector values carry over
   (same 30 properties; the preset dropdown is removed, single
   layout/material by design). **Do not change Layout or
   Material on the slim copy** — only the exported pair remains
   in its code, so another choice has no layout/material body
   to run. Export again from the full shader for a different
   pair.
6. Put the slim material on the floor; compare side by side
   with the full version before deleting anything.
7. Ship the slim material; keep the full shader + Editor folder
   in the project for the next floor. Slimming saves instruction
   cache/compile, not per-pixel maths — the executed layout/
   material cost is unchanged.

## Route D — Bake-down to URP Lit (numbering restarts)
1. Finish the floor material; decide **Texture size** (512
   distant, 1024 default, 2048 hero — Android textures must
   stay ≤2048 and compressed) and **Tiles across bake** (1–16,
   default 4). Layout repeat is seamless only for **Square,
   Running bond and Octagon and dot** — use an **even**
   tiles-across count for checker/parity patterns there.
   **Diamond, Hexagon and Plank bakes seam where the texture
   repeats**, and non-periodic noise/per-tile detail (material
   detail, variation, dirt, wear, grout speckle, height
   jitter) is not wrapped, so check the repeat edge on any
   layout.
2. Open **Altspace > Bake Tile Floor** and assign the finished
   material in the **Tile floor material** field (the window
   does not pre-select it; **Bake tileable PBR set** stays
   disabled until the assigned material uses
   `Altspace/TileFloor`). Set **Texture size** and **Tiles
   across bake**, then click **Bake tileable PBR set**. The
   bake renders unrotated in UV space and **ignores
   Projection, Pattern Rotation, POM (on/depth/fade), UV
   Scale, Triplanar Blend Sharpness and Preset**; Tile Size
   sets only the reported metre size, not the pattern. It
   uses layout, material, seed, colours, Checker Mix, grout/
   bevel/recess, roughness, detail, variation, wear, dirt and
   wetness (Normal Relief shapes the Normal PNG only). PNGs
   land in `Assets/TileFloorAltspaceBakes` as
   `<material>_Albedo.png`, `_Normal.png` and `_Mask.png`
   (spaces in the material name become underscores); the
   window reports the whole texture's metre size (tiles across
   × Tile Size). The material's hidden bake values are
   restored afterwards. Bake run unverified in Unity.
3. Import settings: Normal PNG → Texture Type **Normal map**;
   Albedo → sRGB (Color Texture) on; Mask → sRGB off (linear
   data). Set Wrap Mode **Repeat** on all three. Android tab:
   Max Size ≤2048, compression on.
4. Mask channels are R = roughness, G = unused, B = height.
   URP Lit has no roughness-map slot: either set Lit
   **Smoothness** by hand (≈ 1 − Tile Roughness) and ignore the
   Mask, or repack externally into Lit's Metallic map
   (R = metallic 0, A = smoothness = 1 − Mask R) and assign it.
   Height (Mask B) can feed Lit Height Map / parallax if wanted.
5. Create a URP Lit material: Base Map = Albedo, Normal Map =
   Normal, Metallic 0, Smoothness as step 4. Set Tiling to
   (floorWidth / bakeMetres, floorDepth / bakeMetres) using the
   metre size the window reported.
6. Put the Lit material on the floor (needs UVs — bake-down is
   a UV route; triplanar flow over edges is lost). Compare
   against the procedural version: the POM grout shift and
   live wet-puddle sheen do not survive, and live layout/
   material/preset/seed changes no longer apply — wet/dirt/
   wear are frozen into the Albedo/Mask as set, and normal
   relief (from grout height only, not material micro-height)
   and grout colour/roughness carry over.
7. Use baked floors for distant/large areas, procedural for hero
   floors near visitors (hybrid), or bake everything if texture
   budget allows. Baked Lit also samples lightmaps, which the
   procedural port does not.
8. Re-bake after any material change (preset, layout,
   material, seed, colour, size, finish) — the PNGs are a
   frozen copy and do not follow the procedural material.

## Route E — Light, probe and POM tuning (every route, numbering restarts)
1. Main directional: angle it so grout relief and tile sheen
   read at standing height; this floor receives its shadow
   (Quest: hard shadows, one cascade, 1024 map — keep the shadow
   camera tight to the play area).
2. Lamps: point/spot lights light the tile in Forward; Quest
   allows at most 4 extra lights per object and only the main
   directional casts shadows. More lamps than that = some
   objects lose lamp response; bake or merge.
3. Reflection Probe over polished/wet floors: Type **Baked**,
   bake after placing; Probe Blending/Box Projection on
   (prerequisite 4). Poolroom/porcelain presets (roughness
   0.08–0.09) look dull without one.
4. Ambient: scene SH / baked-probe ambient only — no lightmap
   on this material. If the floor looks flat next to lightmapped
   walls, raise ambient/probe intensity or bake the floor down
   to Lit (Route D).
5. POM cost dial: POM off = cheapest; POM Fade Distance short
   (e.g. 4 m) keeps the effect where visitors stand and skips
   the march beyond. POM reads at grazing angles, not top-down.
6. Sparkle at distance: detail already fades with pixel
   footprint; if tiny mosaic still shimmers across a big room,
   raise Tile Size slightly or bake that floor down so mipmaps
   take over.
7. Wet floors: Wetness darkens and smooths, puddles go
   mirror-smooth — all of it needs the probe (step 3) and a
   light to reflect; wet + no probe = just darker.

## Preset values (type into the material if no Editor dropdown)
Order per preset: Layout, Material, TileSize, CheckerMix,
ColourA, ColourB, Grout, GroutWidth, Bevel, GroutDepth,
Roughness, GroutRoughness, DetailScale, DetailStrength,
PerTileVariation, Wear, Dirt, Wetness. Presets do not set
Rotation, Seed, Normal Relief, POM, Projection, UV Scale or
Triplanar Sharpness — shipped defaults (0, 7, 1, on/0.5/8 m,
Triplanar, 4, 6) stand unless you changed them.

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

## Route — upload check (numbering restarts)
1. Save the scene; one scene per project. Remove scene cameras/
   audio listeners that draw to screen (the player brings both).
2. **Creator SDK > Builder**: sign in (uploads need it; building
   works signed out). Drop the scene in, **Re-check**.
3. Clear Builder checks, especially **Materials** (empty slots,
   Built-in/pink shaders), **VR shaders** (eye pass-through),
   **Reflection probes** (realtime flagged), **Scene size**,
   **Android textures** (baked PNGs ≤2048, compressed).
4. Read scene stats against budgets below; **Analyze bundle**
   (Android) for download size. Keep `asset.world` under 300 MB
   until the 1 GiB vs 300 MB documentation conflict resolves.
5. Build Android + Windows; upload; world is **Private** by
   default — publish deliberately.
6. In headset (standalone Quest): both eyes show the floor,
   tiles at true size, grout recess/POM at grazing angle, main
   shadow lands on the tile, lamps light it, probe sheen on
   polished/wet areas, sparkle at distance checked.
7. Walk the whole floor: pattern does not swim (static
   triplanar), no seams at mesh joins, frame rate holds with the
   floor filling both eyes at a grazing angle (worst case).

## Standalone Quest budgets (official docs, checked 16 Dec 2026)
- Scene warnings (not hard caps): ~**1,000,000 triangles** and
  ~**1,024 MB texture memory** for the whole space. This shader
  adds **0 MB** textures (procedural); a Route D bake adds its
  PNGs (roughly 1–2 MB at 1024² ×3 compressed, 4–8 MB at
  2048² ×3 — check import preview for the exact Android format).
- Android textures **≤2048 px, compressed** (uncompressed
  ≥1024 px warned); 1024×1024 is plenty for most Quest textures.
- `asset.world` limit conflict: **1 GiB** (Publishing) vs
  **300 MB** (Troubleshooting) — plan to 300 MB.
- Forward on Quest; at most **4 extra lights per object** beyond
  the main directional; **only the main directional casts
  shadows**, hard, one cascade, 1024 px map; realtime reflection
  probes do not update on Quest (bake them).
- Keep **Strip Unused Variants** ticked; **Probe Blending** /
  **Box Projection** on in URP assets including Android.
- No official draw-call limit found in the docs checked; one
  material per floor mesh, GPU instancing for repeated meshes
  (this shader supports instancing; enable it on the material
  for many copies — note triplanar pattern is world-anchored, so
  instanced copies share the world pattern, usually desired for
  floors).
- Opaque before cutout before transparent: this material is
  opaque, depth-writing, no overdraw layers.

## Performance — optimisation pass 17 Dec 2026 (findings first)

Target: SideQuest Creator SDK 4.0.46, Unity 6000.3.21f1,
URP 17.4.0, standalone Quest assumed explicitly, Forward.
This pass applied output-identical exact-zero / early-out /
reuse gates only. No new properties, no keyword conversion of
existing toggles (saved materials keep working), no half
precision added and existing precision preserved (pattern
maths float, half4 output, as before). **No new gated opt-in
was added** — no new property, toggle or keyword (see gated
options below). No frame-time gain is claimed: no baseline
frame-time comparison is reported here, and Unity compile,
Editor GUI/bake/slim runs, Altspace upload, Quest frame time
and both-eyes stereo are unverified.

### Findings — where the cost actually is (from the code)

- Fragment ALU / hash, not textures. Zero texture samples in
  the pattern; cost scales with screen coverage in both eyes
  (stereo runs the fragment per eye). One hash12 is the unit:
  value noise = 4 hash, fbm (3 octaves) = 12 hash, Voronoi =
  19 hash after this pass (18 cell hashes + 1 winning-cell id
  hash; before, the id hash ran on every improvement, 19–27).
- Material detail per pattern evaluation (one triplanar axis
  or UV): Plain glaze 12, Porcelain 12, Encaustic 12, Wood 13,
  Speckled vinyl 14, Concrete 17, Granite 20, Slate 24, Pool
  glass mosaic 25, Travertine 28, Ceramic crackle 43, Marble
  48, Terrazzo 50 hash. Layouts are a few arithmetic ops
  (square / running bond / diamond / octagon / plank);
  hexagon adds a parity hash only when parity is read
  (Checker Mix non-zero or Encaustic), after this pass.
- Fixed overlay per evaluation, after this pass: per-tile
  tint 1 hash (Per-Tile Variation non-zero), dirt-patch fbm
  12 (Dirt non-zero), grout speckle 4 (only where the grout
  mask is above 0), scratch noise 4 (Wear non-zero and detail
  not faded out), height jitter 1 (relief needed, on the tile
  face, variation non-zero). Wetness above 0.001 adds a
  12-hash puddle fbm (gate pre-existing). At Unity defaults
  (Square / Plain glaze checker, variation 0.35, wear 0.25,
  dirt 0.2, wetness 0) that is 30 hash per axis on a tile
  face, 33 in grout, before POM. The preview's opening
  Moroccan Teal Ceramic is Ceramic crackle: 61 hash per axis
  on a tile face before POM — the preview look is not the
  Unity default look (see mismatch note below).
- Triplanar multiplier: each axis with blend weight above
  0.01 runs a full evaluation (material + overlay + POM). A
  flat floor pays 1 axis; coves/bevels/curves pay 2–3. UV
  pays exactly 1. Worst case from the code: Terrazzo (50) +
  fixed overlay (up to 23, hexagon parity included) + wetness
  (12) + POM (up to 10) = up to 95 hash per axis, × 3 axes =
  up to 285 hash per pixel per eye, before lighting. Before
  this pass the same worst case was up to 366.
- POM: up to 10 height evaluations per axis (initial + up to
  8 march steps + 1 interpolation sample), each a layout
  evaluation plus at most 1 jitter hash (none in grout
  interior or with variation 0, after this pass; hexagon
  parity no longer hashes in height steps). Material detail
  is shaded once at the hit point, never per step. Existing
  gates: POM toggle, POM Depth and distance fade (fade/depth
  at or below 0.001 skip — a pre-existing near-zero quality
  gate, not exact-zero). Grout/bevel relief itself is the
  analytic height field plus one derivative bump
  (perturbNormal: cross products + normalise, once after the
  triplanar blend, fading 6–18 m).
- Normal / PBR / probe / lights / shadow actually present:
  SampleSH ambient (no lightmap/APV sample), main directional
  via one GetMainLight(shadowCoord) call receiving the main
  shadow (Quest: hard, one cascade, 1024 map; tap count is
  URP-internal), additional Forward lights via
  GetAdditionalLight loop (Quest max 4 extra per object,
  lighting maths only — pattern evaluated once, unlike the
  VRChat ForwardAdd repeat), Blinn specular exp2 + pow per
  contributing light, fresnel pow, and one
  GlossyEnvironmentReflection probe call (probe blending can
  add a second sample inside URP). No other texture samples.
- Passes: 3 defined — UniversalForward, ShadowCaster,
  DepthOnly. On Quest Forward a frame runs UniversalForward
  per draw, plus ShadowCaster into the main shadow map when
  the floor casts; DepthOnly runs only when a camera depth
  texture is requested (Quest opaque/depth textures off, so
  not there; Windows). No DepthNormals, no transparent pass.
  Opaque (RenderType Opaque, no Blend statement — blending
  off), Queue Geometry, ZWrite On, Cull Back, fog via
  MixFog in the forward pass only: overdraw is
  overlapping opaque geometry only, paid in both eyes; no
  transparent layers. No GrabPass, no Scene Color, no Scene
  Depth / depth-texture read, no opaque-texture dependence,
  no Stencil block. Stereo macros in every pass.
- Branches / derivatives: layout (6), material (13),
  projection, POM, wetness and bake mode are uniform branches
  — only the selected body executes; the rest is instruction
  cache / compile cost, which the slim export removes
  physically (no 78-variant keyword explosion). Per-pixel
  branches: triplanar axis weight, POM march break, grout /
  scratch / detail-fade gates, light facing/attenuation,
  probe amount. Derivatives: footprint ddx/ddy of pattern
  coords per axis (anti-shimmer fade + grout AA), plus
  ddx/ddy of world position and height in the derivative
  bump when relief is active.
- Editor C# is separate from runtime: the preset GUI, bake
  window (3 Graphics.Blit passes at 512–2048 px + ReadPixels
  + PNG encode) and slim export (file read/write) run only in
  the Editor and ship nothing; what they write (material
  values, baked PNGs, slim shader) uploads. All three Editor
  scripts are byte-identical in this pass. At runtime,
  _Preset is GUI-only (declared in the CBUFFER, never read by
  the fragment) and hidden _BakeMode / _BakeTiles are driven
  only by the bake window; runtime pays one uniform bake-mode
  check per pixel. Bake vs procedural: bake-down (Route D) to
  URP Lit removes the procedural fragment cost entirely at
  the price of texture memory and fixed tiling; slim export
  (Route C) removes unused layout/material code but not the
  per-pixel maths of the kept one.
- Detail Strength 0 does not make a material cheap: it
  removes detail contrast, but base mottling / vein / chip
  fields still evaluate (they are part of the look). Detail
  Scale changes frequency, not instruction count. The
  footprint detail fade reduces shimmer, not ALU, except
  where the exact-zero gates below close.

### Earlier files before the optimisation pass

Recorded before that pass so the earlier files can be
identified exactly. Hashes identify files; they do not by
themselves restore an earlier version.

- `index.html` (page) · 113361 bytes · SHA-256
  b4d965fdc06c0e93e4bd9859ce23e8955a19b6d73c9329fbef628c366ee8de35
- `TileFloorAltspaceURP.shader` · 43216 bytes · SHA-256
  1ee90bf730f81147d2734437c14b047b0d689571a27915d04fb755936fcdb02f
- `Editor/TileFloorAltspaceShaderGUI.cs` · 20286 bytes · SHA-256
  f6cb2c494b33082979c293b897e539d16d9ef3089510ffc4b57db7f5c248e82e
- `Editor/TileFloorAltspaceBakeWindow.cs` · 3922 bytes · SHA-256
  d86e487adff58a5ddb6ca5beeb88e6c9f4aa145cb200c8b7f8b7ec1bf5dc7376
- `Editor/TileFloorAltspaceSlimExport.cs` · 4332 bytes · SHA-256
  d2076700252fd814894e7502990f599c626e776308aeaae680586dabc844275d
- `README.md` · 36917 bytes · SHA-256
  84ab8cf5b6e02fb4366431bf189be66492952d86b306ff2e0972dfa201225048

After the optimisation pass the shader was 47344 bytes
(SHA-256
b471ab6a6d65d2807aebb39f91f79a72b89d2d6fa0e11220fc6ad84b1844ef09)
and the three Editor scripts were byte-identical to the
earlier files above. A later text-only accuracy pass
corrected the bake window's seam/report wording and one
shader comment (no maths, property, preset or Editor
behaviour change), so current sizes/hashes for every
download are listed on the web page; this README cannot list
its own final hash.

### What this pass changed — output-identical only

- Reuse: shading height reuses the layout result already
  computed for that pixel instead of re-running the layout;
  Voronoi cell-id hash runs once for the winning cell instead
  of on every improvement (same input, same value).
- Skipped unused parity: hexagon parity hash no longer runs
  in height/POM steps, nor in shading when Checker Mix is 0
  and the material is not Encaustic (the only parity readers).
- Exact-zero gates (each triggers only where the skipped
  maths contributed exactly nothing): Checker Mix 0 skips the
  A/B swap lerps; Per-Tile Variation 0 skips tint and
  height-jitter hashes (jitter also skips in grout interior);
  Dirt 0 skips the dirt-patch fbm; grout speckle skips where
  the grout mask is exactly 0; Wear 0 or detail faded to
  exactly 0 skips scratch noise; Pattern Rotation 0 (the
  default) skips rotation trig on every axis; Normal Relief 0
  or beyond the 18 m relief fade skips height + bump maths;
  POM skips a zero view offset and the Grout Depth 0 +
  Variation 0 case (height identically 1); fully shadowed /
  out-of-range / black lights skip specular maths; roughness
  exactly 1 skips the reflection-probe sample; the editor
  normal-bake path skips a full pattern sample it discarded,
  and the albedo bake skips height it never read.
- Nothing else moved in the optimisation pass: all 30
  properties, ranges, defaults, 24 presets and preview
  behaviour unchanged; no new toggles, so the preview needed
  no mirror change. Preview mismatch reminder: the web
  preview opens on Moroccan Teal Ceramic while a new Unity
  material starts on checker-like shader defaults, and Sun
  angle is viewer-only with no Unity property.

### Gated options — what exists, and what was not added

**The optimisation pass added no gated opt-in**: no new
property, toggle or keyword, and no existing toggle was
converted to a keyword, so saved materials keep working. The
gates below already existed. Except slim-export POM
stripping, each is a **uniform material value saved in the
material, not a shader keyword/variant** — changing it does
not compile a new variant. The automatic exact-zero gates
above are not opt-ins at all: no Inspector control, output
identical. Detail Strength 0 is **not** a gate (detail still
evaluates, contrast only).

- **Parallax Grout (POM)** — Inspector toggle + preview
  select, **default On** (not default-off). Off (or POM Depth
  / fade factor at or below 0.001, a pre-existing near-zero
  gate) skips the march — up to 10 height evaluations per
  axis. Look: grout shift gone, bevel + normal relief stay.
  Shorter **POM Fade Distance** (default 8 m) skips the march
  beyond it. First knob on a big floor.
- **Wetness** — slider both sides, **default 0 (off)**. At or
  below 0.001 the 12-hash puddle fbm and wet darkening/
  smoothing are skipped entirely; above it they run. Look:
  no wet darken/sheen/puddles at 0.
- **Checker Mix** — slider both sides, default 1. At exactly
  0 the A/B swap is skipped (and the Hexagon parity hash,
  unless the material is Encaustic). Look: Colour A family
  only.
- **Per-Tile Variation / Dirt / Wear** — sliders both sides,
  defaults 0.35 / 0.2 / 0.25. At exactly 0 each skips its
  noise (tint + height-jitter hashes / 12-hash dirt fbm /
  4-hash scratch). Look: uniform tiles / no dirt patches /
  no edge wear or scratches.
- **Pattern Rotation** — slider both sides, default 0, which
  skips the rotation trig with no look change at 0.
- **Normal Relief Strength** — slider both sides, default 1.
  At 0 (or beyond the 18 m relief fade) height + derivative
  bump are skipped. Look: relief shading gone, grout colour
  stays.
- **Projection: UV instead of Triplanar** — enum both sides,
  default Triplanar. UV guarantees one pattern evaluation;
  UV dependence is the cost. Higher Triplanar Blend
  Sharpness shrinks the multi-axis band but hardens the
  blend.
- **Slim export / bake-down** — Editor routes, no preview
  mirror; judge in Unity. Slim **Also strip POM parallax
  code** is **unticked by default**; ticking it writes a
  preprocessor define into the exported slim shader (not a
  material value or keyword), removing POM code entirely.
- Fewer realtime lights touching the floor (≤4 extra on
  Quest, lighting maths only here), baked probe, Forward.

## Cost / limits (stated plainly)
Zero texture taps. Fragment maths per blended triplanar axis is
dominated by hash evaluations (value noise = 4 hash, fbm = 12
hash, Voronoi = 19 hash). Fixed overlay (per-tile variation,
dirt patches, grout speckle where grout shows, scratches,
height jitter) is up to 22 hash at defaults, plus material
detail: Plain glaze/Encaustic/Porcelain +12, Wood +13, Vinyl
+14, Concrete +17, Granite +20, Slate +24, Pool mosaic +25,
Travertine +28, Ceramic crackle +43, Marble +48, Terrazzo
+50. At Unity defaults a tile-face pixel is 30 hash per axis
before POM (33 in grout). Wetness on adds +12. Full audit in
Performance above. A flat floor usually pays **one axis**
(axes under 1% weight skipped); diagonal/curved faces pay 2–3
axes (multiply). UV mode pays one axis. POM marches only the
cheap height field: up to 10 height evaluations (layout maths
plus at most 1 jitter hash each) per axis, gated by POM
toggle, depth and fade
distance — beyond POM Fade Distance it costs nothing. Plus one
GlossyEnvironmentReflection probe call (probe blending can
add a second sample inside URP; skipped at roughness exactly
1) and the main-light shadow lookup (tap count URP-internal),
and the
additional-light loop (≤4 lights on Quest, lighting maths only,
pattern evaluated once). Invocation counts, not measured frame
times. Worst case: marble/terrazzo floor filling both eyes at a
grazing angle, POM active, curved geometry paying 3 axes.
First knobs, in order: shorten POM Fade Distance → POM off →
UV mode on flat floors → slim export (instruction cache) →
bake distant floors down (Route D). Detail/relief already fade
with distance/footprint so far floors cost less detail maths
only where gates close; the base pattern still evaluates.
Limits: no lightmap/APV sample; no DepthNormals (Windows
SSAO/decals get no correct normals; Quest has neither); relief/
POM are shading-only (silhouette and cast shadow stay flat);
UV POM assumes up-facing; triplanar swims on moving objects;
world-space precision fades beyond ~200 m from origin; inside
faces of open geometry do not draw (Cull Back).

## Separate pieces (not in this shader)
- Skirting/trim, drain covers, pool water, caustics, wet
  footprints, rugs/mats, floor decals — separate meshes/materials.
- Baked lightmap/AO detail on the floor itself — Route D Lit
  bake-down (Lit samples lightmaps) or a Blender bake.
- Displacement / real grout geometry — model it or bake a normal
  map (Route D); this shader's relief is shading-only.
- Animated/colour-changing tiles — no time input in this shader
  by design (same as VRChat original).

## Deviations from VRChat version (stated plainly)
- No drastic change; preview look/controls unchanged. Nothing
  removed — no Light Volumes/screen-texture feature existed to
  lose. Layout/material/height/POM/pattern maths and constants
  verbatim at port time (17 Dec 2026 optimisation pass added
  exact-zero/reuse gates only — see Performance); 30
  properties identical (two comment lines corrected: 24
  presets, Editor filename).
- Pipeline: Built-in CGPROGRAM ForwardBase/ForwardAdd →
  URP HLSL UniversalForward + ShadowCaster + DepthOnly,
  CBUFFER 30/30 in Properties order, Queue Geometry / Cull Back
  / ZWrite On explicit (original relied on defaults), FallBack
  Off (original FallBack "Diffuse" is a Built-in shader; the
  ShadowCaster pass replaces its caster), target 3.5.
- Lighting: main directional via GetMainLight(shadowCoord)
  receiving shadow, additional Forward lights via
  GetAdditionalLight loop reusing the one pattern evaluation
  (original re-evaluated pattern without POM per ForwardAdd
  light — same pattern, cheaper, lamp specular follows POM
  grout), ambient SampleSH (**no lightmap/APV sample** —
  original sampled lightmaps; stated deviation), reflection
  GlossyEnvironmentReflection with the original fresnel/
  roughness amount (original: box-projected SpecCube sample,
  mip = roughness×6; URP probe selection/blending/box projection
  now via URP keywords), direct Blinn specular formula verbatim,
  fog MixFog. Windows Forward+ lamps do not light it (Forward
  loop only).
- Unity 6/URP performance kept in + documented: SRP Batcher
  CBUFFER, GPU instancing, [loop] POM, uniform gates, triplanar
  axis skip, distance/footprint fades, half4 output; pattern
  maths stays float for world-space precision.
- Editor tools renamed (Altspace menus/names, slim anchor in
  HLSL instead of CGINCLUDE, bake guidance URP Lit + Mask
  repack); preset values/logic, bake mechanism (Graphics.Blit)
  and slim defines unchanged. Bake/slim/GUI not verified in
  Unity 6000.3.21f1.
- Everything else — 6 layouts, 13 materials, 24 presets, POM
  8 steps, wetness/puddles, bake modes — unchanged.

## Verification status (honest)
Static checks only (16 Dec 2026): property lines script-compared
identical to the VRChat original (30/30); layout/material/
pattern functions carried over verbatim; no GrabPass/Scene
Color/Scene Depth/opaque-texture read or Stencil block in the
file; 17 Dec 2026 accuracy recheck of gated options and
bake-down wording against the shader/Editor code (text-only
corrections, hashes on the web page). **NOT verified:**
Unity 6000.3.21f1 compile, Editor GUI/bake/slim behaviour
and bake run, Altspace Builder upload validation,
in-Altspace look, Quest frame time, both-eyes stereo.

## First test checklist / likely errors
Tick each check on first import/test.
1. Console clean on import (no shader/script errors); material
   not pink. Pink = VRChat Built-in file or compile error.
2. Shader dropdown shows **Altspace/TileFloor**; Preset dropdown
   lists Custom + 24 presets (Editor folder in place).
3. New material defaults match Properties table (Square, Plain
   glaze, 0.3 m, checker on) before picking a preset.
4. Pick Moroccan Teal Ceramic and Checkerboard Vinyl B/W:
   layout/material/colours/size change; rotation, seed,
   Normal Relief, POM, projection, UV Scale and Triplanar
   Sharpness untouched.
5. Drag onto a flat floor: tiles true metres, grout recessed,
   no UVs needed; step/plinth with same material flows over
   edges.
6. Grazing angle close-up: POM grout shifts against tile faces;
   POM off removes the shift but keeps normal relief.
7. Beyond POM Fade Distance: no POM shift, no sparkle; detail
   fades smoothly with distance.
8. Main directional shadow falls across the tile; floor casts
   shadow onto lower geometry.
9. Point/spot lamp lights the floor (Forward); 5th extra light
   on one object may not contribute on Quest (documented cap).
10. Baked reflection probe: polished/wet preset sheens; without
    probe it looks flat (expected, not a bug).
11. UV mode on a plane: UV Scale changes tiles-across; pattern
    sticks when the plane moves; triplanar swims (expected).
12. Slim export: writes shader, duplicate material swaps to
    Altspace/TileFloorSlim, look unchanged; do not change
    Layout/Material on the slim copy.
13. Bake window: Albedo/Normal/Mask PNGs written, material
    restored (not left in bake mode); Square/Running bond/
    Octagon layout repeat seamless at even tiles-across for
    checker, Diamond/Hexagon/Plank seam at the repeat, and
    the repeat edge checked for noise/per-tile detail.
14. Builder Re-check: Materials/VR shaders/Reflection probes/
    Scene size/Android textures clear or understood.
15. Headset: both eyes, true tile size, frame rate with floor
    filling view at grazing angle; profile before shipping.

## References
- Technique: closed-form tile layouts (square/bond/diamond/hex/
  octagon/plank), analytic grout height field with derivative
  bump + 8-step parallax occlusion marching, value-noise/fbm/
  Voronoi material detail with footprint anti-shimmer fades,
  triplanar world-metre projection — implemented for this shader
  series; no third-party code copied.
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
  https://altvr.app/download/creator-sdk ·
  https://altvr.app/docs/ · https://github.com/SideQuestVR/CreatorSDK
