# Carpet & Fabric — AltspaceVR (URP port)

AltspaceVR port #27 of Quest/CarpetFabric (Quest Shader #27). One
drag-and-drop procedural carpet/rug/fabric smart material: 31
patterns (Plain Twist Pile, Persian Medallion, Kilim Diamonds,
Tartan Plaid, Runner Stripes, Art Deco Fans, Chevron, Damask,
Berber Fleck, Sisal Basketweave, Shag, Velvet Plain, Linen
Plainweave, Tweed, Corduroy, Denim Twill, Office Carpet Tile, Pub
Carpet, Worn Threadbare, Herringbone, Bouclé Loops, Moroccan
Trellis, Tribal Bands, Gingham Check, Ikat, Leopard, Pinstripe
Suiting, Oriental All-Over, Seventies Swirl, Chintz Floral,
Houndstooth), 6 pile/weave types (Cut pile, Loop pile, Shag pile,
Flatweave, Velvet, Woven fabric) and 38 presets. Pile sheen
(anisotropic, along the pile lean), fuzz rim, weave relief,
crushed traffic-lane wear, dirt in pile valleys, sun fade, and
footprint anti-shimmer so distant carpet/curtains settle instead
of sparkling. **Fully procedural: no textures at all, zero texture
memory.** Same 25 properties, ranges, defaults and 38 presets as
the VRChat version, rewritten for URP includes and HLSL. **No
GrabPass, no Scene Color, no Scene Depth / depth texture read, no
opaque texture, no stencil block, no tessellation, no runtime
scripts** — one opaque forward pass plus ShadowCaster and
DepthOnly. 1 Unity unit = 1 m.

**Read this first:** three things decide whether this works.
1. **The rug edge rule.** A rug is a **thick slab mesh** with UV
   0–1 on top, Projection = UV, Border Width above 0: the pattern
   sits inset inside its border, the outer band and all side
   faces are solid Edge Colour (pattern never wraps over the
   edge), and the underside is woven backing. Face classification
   is by facing-flipped world normal: near-vertical = solid edge,
   down-facing = backing, up-facing = patterned top. **Cull =
   Back (one-sided, default)** is correct for a thick rug. Cull =
   Off (two-sided) is only for a thick mesh with real side faces
   when players can genuinely get underneath — **never on a flat
   plane**, or the pattern shows through mirrored with no edge.
   A rug preset (Border Width above 0) dragged onto a curtain or
   sofa makes it solid Edge Colour: that is the rule working.
   Use a fabric preset, or duplicate the material and set Border
   Width 0. Wall-to-wall carpet is Triplanar, Border Width 0,
   Pattern Scale in metres.
2. **Keep the Editor folder.** It adds the 38-preset dropdown
   (`Editor/CarpetFabricAltspaceShaderGUI.cs`), the bake-down
   window (`Altspace > Bake Carpet Fabric`) and the slim exporter
   (`Altspace > Export Slim Carpet Fabric Shader`). All
   editor-only: C# does not run in published Altspace worlds, but
   the values they write live in the material and upload with it.
   Without it the shader still works — type preset values from
   Preset values below. It must sit in a folder named `Editor`
   inside `Assets`.
3. **Lighting is main directional + additional lights + ambient
   + reflection probe.** It **receives the main directional
   light's shadow** and casts shadows. Point/spot lamps light it
   in Forward (Quest: at most 4 extra lights per object, only
   the main directional casts shadows). Velvet/satin sheen comes
   from pile sheen plus a baked Reflection Probe; without one
   the probe term falls back to the scene default reflection.
   Ambient is scene SH (or one baked-probe ambient per renderer)
   — there is **no lightmap sampling** in this port (a stated
   deviation: the VRChat original sampled lightmaps), so baked
   light/shadow detail does not land on the carpet itself. Plan
   scene lighting around that (Route F).

**Not verified:** not compiled in Unity 6000.3.21f1, not Altspace
Builder upload-validated, in-Altspace look and Quest frame time
not measured (see Verification status). Those checks
remain to be run in Unity, AltspaceVR and on a headset.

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
  in Windows Forward+ lamps will not light the carpet (main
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
(including the VRChat `Quest/CarpetFabric` file) render **pink**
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
- `CarpetFabricAltspaceURP.shader` — Shader
  `Altspace/CarpetFabric`. No texture slots.
- `Editor/CarpetFabricAltspaceShaderGUI.cs` — 38-preset dropdown.
  Keep in an `Editor` folder inside Assets. Renamed from the
  VRChat `CarpetFabricShaderGUI` so both can sit in one project;
  preset names/values/logic identical.
- `Editor/CarpetFabricAltspaceBakeWindow.cs` — `Altspace > Bake
  Carpet Fabric`: bakes tileable Albedo/Normal/Mask PNGs (Route E).
- `Editor/CarpetFabricAltspaceSlimExport.cs` — `Altspace > Export
  Slim Carpet Fabric Shader`: writes a pattern/weave-only copy
  `Altspace/CarpetFabricSlim` (Route D).
- `README.md` — this file.
- No textures, no mesh, no generator, no zip required.

## Properties (identical names/labels/ranges/defaults to VRChat version)
25 properties, property lines identical to the VRChat original
(script-checked 16 Dec 2026), including the `[Enum(...)]`
pattern/weave/projection/cull attributes. There is no `_Preset`
property in either version — the preset dropdown is Editor GUI
state that writes the values below. `_BakeMode`/`_BakeTiles` are
hidden and driven by the bake window. `_Cull` is render state
only (`Cull [_Cull]`), not read in shader code.

| Property | Label | Range | Default |
|---|---|---|---|
| _Pattern | Pattern | Plain Twist Pile…Houndstooth (31) | 1 Persian Medallion |
| _Weave | Pile / Weave Type | Cut/Loop/Shag pile, Flatweave, Velvet, Woven fabric | 0 Cut pile |
| _UVScale | UV Scale (repeats across rug) | 0.5–16 | 1 |
| _PatternScale | Pattern Scale (m, triplanar) | 0.1–4 | 2.4 |
| _Rotation | Pattern Rotation (deg) | -180–180 | 0 |
| _Seed | Seed | 0–50 | 7 |
| _ColorA | Colour A (field) | colour | (0.48, 0.12, 0.14) ≈ #7A1F24 |
| _ColorB | Colour B (motif) | colour | (0.91, 0.85, 0.69) ≈ #E8D9B0 |
| _ColorC | Colour C (accent) | colour | (0.15, 0.26, 0.43) ≈ #27426E |
| _EdgeColor | Edge Colour (sides + outer band) | colour | (0.36, 0.09, 0.11) ≈ #5C171C |
| _BorderWidth | Border Width (fraction of rug) | 0–0.25 | 0.14 |
| _Variation | Dye Variation | 0–1 | 0.4 |
| _PileHeight | Pile Height | 0–1 | 0.55 |
| _Sheen | Pile Sheen | 0–1 | 0.35 |
| _Fuzz | Fuzz Rim | 0–1 | 0.5 |
| _WeaveStrength | Weave Relief (normal) | 0–2 | 1 |
| _Roughness | Roughness | 0.3–1 | 0.92 |
| _Wear | Wear (crushed traffic lanes) | 0–1 | 0.25 |
| _Dirt | Dirt (in pile valleys) | 0–1 | 0.15 |
| _Fade | Sun Fade | 0–1 | 0.1 |
| _Projection | Projection | UV Rug Fabric / Triplanar Wall To Wall | 0 UV |
| _TriplanarSharpness | Triplanar Blend Sharpness | 1–16 | 6 |
| _Cull | Cull (Back = one-sided) | Off/Front/Back | 2 Back |
| _BakeMode | Bake Mode (hidden) | 0 off / 1 albedo / 2 normal / 3 mask | 0 |
| _BakeTiles | Bake Tiles Across (hidden) | tiles | 4 |

A new material is the Persian Red Medallion defaults above
(pattern 1, cut pile, UV, border 0.14) before any preset is
picked — drag it onto a thick rug slab and it already reads as
the red medallion rug.

## How it works
Pattern maths is closed-form in the projection plane (pattern
repeats): medallion/kilim/tartan/stripes/deco/chevron/damask/
fleck/basketweave/shag/velvet/linen/tweed/corduroy/denim/office
tile/pub/threadbare/herringbone/bouclé/trellis/bands/gingham/
ikat/leopard/pinstripe/oriental/swirl/chintz/houndstooth, each
returning albedo + motif mask, then dye variation (fbm) on top.
Border bands are drawn in rug-field UV: guard band with diamond
motifs, pinstripes, solid outer edge band. Weave height is a
per-type fibre field (cut-pile clumps, loop rows, shag strands,
flatweave ribs, velvet clouds, plainweave threads) turned into
normal relief by derivative bump, fading 5–14 m so it cannot
shimmer. Anti-shimmer: fine weave/fleck detail fades to its
average colour as it approaches pixel size (cycles-per-pixel
footprint fade, full detail below ~0.2 cycles/px, settled by
~0.55), in preview and Unity alike. Wear crushes pile pale in
fbm traffic lanes, dirt darkens pile valleys, fade desaturates
toward luminance. Lighting keeps the original wrap diffuse
(wrap = 0.35 + PileHeight×0.3, soft fabric terminator),
anisotropic pile sheen along the pile lean (rug pile leans
forward, curtain pile runs down — no degenerate fixed direction
on vertical fabric), fresnel fuzz rim, and Blinn specular.
**Gated options, plainly:** there is no separate opt-in toggle
and no shader keyword for these features, so there is no
default-off gated variant to enable. The existing gates are
uniform branches on the saved material values: Wear, Dirt,
Fade, Sheen, Fuzz and Border Width run only above 0.001 (at 0,
and at any value up to 0.001, their maths is skipped and the
look is simply that feature off); Dye Variation is skipped at
exactly 0; derivative Weave Relief is skipped at exactly 0;
specular and the reflection-probe sample are skipped at
Roughness exactly 1. None of these is default-off — the shipped
defaults are Wear 0.25, Dirt 0.15, Fade 0.1, Sheen 0.35, Fuzz
0.5, Variation 0.4, Weave Relief 1, Roughness 0.92 — so a
builder who wants the saving sets the slider to 0 on that
material; the value is what is saved, with no keyword or
variant change, and the Inspector material preview shows the
same gated-off look. There are deliberately no shader keywords
for pattern/weave: 31 × 6 = 186+ variants would have to
compile and ship; slim export (Route D) strips by preprocessor
instead.

## Baking / triplanar vs UV vs hybrid — which, and why
Plainly, the projection routes and the bake choice. Note this
shader's default is UV (rug/fabric), the opposite of a floor
shader: presets set Projection to match their surface, so there
is no mode to fix up after picking one.

| | UV (rug/fabric, Routes A/C) | Triplanar (wall-to-wall, Route B) | Hybrid |
|---|---|---|---|
| Best for | Rugs (border/edge/backing), sofas, curtains, moving pieces | Static wall-to-wall carpet in true metres, no usable unwrap | A whole world |
| Setup cost | Thick slab + UV 0–1 top for rugs; clean unwrap for fabric | None: drag material on, Pattern Scale is metres | Both, split by surface |
| Shading cost | Pattern once — cheapest per pixel; side/backing faces cheaper still | Pattern per contributing axis (flat floor usually 1, corners/curves 2–3; axes under 1% weight skipped) | Rugs/fabric UV cost, floors triplanar cost |
| Gains | Border inset, solid sides, woven backing; pattern sticks when object moves; medallion stays one centrepiece | Carpet flows over steps/edges/between meshes, no seams | Each surface on its cheapest correct route |
| Watch out | Border Width above 0 on fabric = solid Edge Colour; stretched UVs stretch pattern | World-anchored: moving meshes swim; border/edge/backing do not exist (every face patterned, incl. rug sides); medallion tiles like wallpaper | Two materials to keep matched (same values) |

**Bake-down vs procedural:** this shader is procedural — all 38
presets cost zero texture memory (each material is a few hundred
bytes of parameters), pattern/colours/scale/border/wear stay
live, and the cost is fragment maths (see Cost / limits). The
included bake window (Route E) renders a finished pattern to
tileable Albedo/Normal/Mask PNGs for a plain URP Lit material:
at 1024², three compressed textures are roughly 1–2 MB with mips
(2048² roughly 4–8 MB; exact size depends on compression format
Unity picks for Android — check the import preview). Baking
trades that memory for near-zero per-pixel procedural cost and
mipmapped distance behaviour, and freezes pattern/size/colours
into the bake; pile sheen, fuzz, live presets and the
solid-edge/border/backing behaviour do not survive, medallion
and border rugs do not tile, and the Mask needs repacking for
Lit (Route E). Slim export (Route D) is the middle path: same
look, unused patterns/weaves removed from the shader code.
Neither baked nor slim is claimed to beat procedural in frame
time without profiling your scene in headset — procedural spends
maths, baked spends memory and bandwidth. Note this shader does
not sample lightmaps, so a Lit bake-down is also the route if
baked lightmap/AO detail on the carpet itself is essential (Lit
does sample lightmaps).

## Setup — common prerequisites (once)
Tick each step as you go. Routes A–F then restart numbering.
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
5. Drag `CarpetFabricAltspaceURP.shader`, the `Editor` folder and
   this README into `Assets` (keep the three `.cs` files inside
   a folder named `Editor`). Wait for compile; Console must show
   no shader or script errors. Pink material = wrong file (the
   VRChat Built-in shader) or compile error — check Console
   first.
6. Create the material: right-click in Project > Create >
   Material, select it, set Shader dropdown to
   **Altspace/CarpetFabric**.
7. Pick a **Preset** at the top of the Inspector (38 presets;
   needs the Editor folder — without it, type values from Preset
   values below). Changing the dropdown applies it; the
   **Apply preset** button reapplies the selected one. A preset sets pattern, weave, scale, colours,
   edge, border, finish AND Projection to match its surface
   (rug/fabric = UV, wall-to-wall = Triplanar). It leaves
   Rotation, Seed, Weave Relief, Triplanar Sharpness and Cull
   alone, and every value stays tweakable afterwards.
8. Check mesh scale is real-world metres and, for rugs, that the
   slab top UVs are 0–1 across the whole top face. Triplanar
   Pattern Scale is true metres; UV Scale is repeats across the
   rug/fabric UV.
9. Scene lighting minimum: one directional light (main, casts
   the shadow this carpet receives), ambient set, and a
   Reflection Probe (Type **Baked**, then bake) covering velvet/
   satin pieces. Realtime probes do not update on Quest.
10. Keep triplanar carpet within ~200 m of the world origin and
    static; plan UV mode for anything that moves, and duplicate
    the material per surface (rug vs fabric vs floor cannot be
    one material at once).

## Route A — Rug on a thick slab (default, UV, numbering restarts)
1. Use a thick slab mesh (real side faces, UV 0–1 on top). A
   flat plane has no sides to take the Edge Colour and no
   backing — do not use one for a bordered rug.
2. Pick a rug preset (Persian/Kilim/Runner/Deco/Berber/Sisal/
   Oriental/Worn/Moroccan/Tribal/Ikat with Border Width above
   0; Leopard Lounge and Seventies Swirl ship with Border
   Width 0, so set a border by hand to use them as bordered
   rugs) or set Projection = UV Rug Fabric,
   Border Width 0.1–0.16 for Persian/kilim, Edge Colour to the
   rug's binding colour.
3. Leave Cull = Back (one-sided). Only set Cull = Off if players
   can genuinely get under the thick rug and must see the woven
   backing and solid sides from below — never Cull Off on a flat
   plane (mirrored pattern, no edge).
4. Set UV Scale: 1 for a single Persian medallion, 3–7 for
   repeating kilim/stripes/pub patterns. UV Scale above 1 or
   Triplanar tiles the medallion like wallpaper.
5. Drag the material onto the slab. Orbit low at a corner:
   pattern inset inside the border, outer band and all four
   sides solid Edge Colour, no pattern wrap over the edge,
   underside woven backing (Cull Off check only).
6. Finish: Pile Height, Pile Sheen, Fuzz Rim, Weave Relief,
   Roughness (carpet 0.9+), Wear/Dirt/Fade, Dye Variation.
   Walk round it: sheen should flip light/dark with viewpoint.
7. Pattern Rotation / Seed if the room needs alignment or a
   different dye roll. Rotation rotates the pattern, not the
   geometry or the border. Done — upload check below.

## Route B — Wall-to-wall carpet (triplanar, numbering restarts)
1. Pick a wall-to-wall preset (Office Tile Charcoal/Blue Fleck,
   Pub Carpet Classic, Plain Twist Greige/Deep Teal) — it sets
   Projection = Triplanar and Border Width 0 — or set those two
   by hand on a duplicate material.
2. Drag the material onto the floor (steps and thresholds with
   the same material flow over edges at world position). No UVs
   or tangents needed, only normals.
3. Set Pattern Scale (m) to the real repeat size (0.5 m office
   tile, 0.4 m pub carpet, 0.8 m plain twist). Judge standing at
   eye height, not from above. UV Scale does nothing here.
4. Triplanar Blend Sharpness 6 default; raise for crisper axis
   changes on steps, lower for softer blends on curves. On a
   flat axis-aligned floor it does near-nothing.
5. Finish as Route A step 6. Traffic-lane Wear/Dirt are in floor
   metres here, so lanes stay put in the room.
6. Confirm the floor is static and within ~200 m of origin;
   moving carpet pieces need Route A/C UV materials instead.

## Route C — Sofa / curtain fabric (UV, Border 0, numbering restarts)
1. Pick a fabric preset (Velvet/Linen/Tweed/Corduroy/Denim/
   Damask/Tartan/Herringbone/Bouclé/Gingham/Pinstripe/Chintz/
   Houndstooth/Chevron/Shag) — Border Width 0, Projection UV —
   or duplicate a material and set Border Width 0 yourself. A
   bordered rug preset here makes the whole piece solid Edge
   Colour (rug-edge rule, not a bug).
2. Confirm a clean, unstretched unwrap; stretched UVs stretch
   the weave. No tangents needed (relief is derivative bump).
3. Set UV Scale = pattern repeats across UV 0..1 (linen 10,
   corduroy 14, denim 12, velvet 2). Pattern Scale (m) and Edge
   Colour do nothing while Border Width is 0.
4. Cull: Back for closed sofa/curtain meshes. Cull Off only on
   a genuinely two-sided curtain sheet with real thickness or
   where the back must show — a single-sided sheet with Cull Off
   shows the same fabric mirrored, which may or may not be what
   the drape wants; decide deliberately, not by default.
5. Finish: velvet wants Sheen 0.85 / Roughness 0.82 and the
   baked probe (prerequisite 9); linen/denim low Pile Height.
   Check folds at distance: weave should settle, not sparkle.
6. Per-object alignment is yours: two fabric pieces line up only
   if UVs and UV Scale agree.

## Route D — Slim export (finished piece, numbering restarts)
1. Finish the material first (pattern/weave final); keep the
   full shader in the project for editing.
2. Select the material, open **Altspace > Export Slim Carpet
   Fabric Shader**. It must be an `Altspace/CarpetFabric`
   material or the Export button stays disabled.
3. Click **Export slim shader**. It writes
   `Assets/CarpetFabricAltspaceSlim/CarpetFabricSlim_<material>.shader`
   (shader `Altspace/CarpetFabricSlim`) with only your pattern
   and weave compiled in. One slim shader name per project: a
   second export reuses the name — rename the shader inside the
   file if you need two different slim pieces.
4. Duplicate the material, set its shader to
   **Altspace/CarpetFabricSlim** — all Inspector values carry
   over (same 25 properties incl. Cull/border; the preset
   dropdown is removed, single pattern/weave by design).
5. Put the slim material on the piece; compare side by side
   with the full version, including rug sides/backing and Cull
   behaviour, before deleting anything.
6. Ship the slim material; keep the full shader + Editor folder
   in the project for the next piece.
7. Slimming saves instruction cache/compile, not per-pixel
   maths — the executed pattern/weave cost is unchanged.

## Route E — Bake-down to URP Lit (numbering restarts)
1. Finish the material; decide texture size (the window offers
   exactly 512, 1024 or 2048, default 1024 — 512 distant, 2048
   hero; Android textures must stay ≤2048 and compressed) and
   **Pattern repeats across bake** (1–16, default 4). Persian
   medallion and border rugs do not tile — keep those
   procedural, or bake the field and keep border/edge separate.
   Seam warning: dye variation, wear and dirt are non-periodic
   noise, so a bake with Variation, Wear or Dirt above 0 can
   show a seam where the tile repeats; set those to 0 for a
   seamless tile, or accept/check the seam.
2. Open **Altspace > Bake Carpet Fabric**, assign the material
   in **Carpet/fabric material** (the **Bake tileable PBR set**
   button stays disabled unless it is an
   `Altspace/CarpetFabric` material), set **Texture size** and
   **Pattern repeats across bake**, then click **Bake tileable
   PBR set**. PNGs land in `Assets/CarpetFabricAltspaceBakes`
   as `<material>_Albedo.png`, `_Normal.png` and `_Mask.png`
   (spaces in the material name become underscores); the window
   reports the bake tile's metre size (repeats × Pattern
   Scale). The material's hidden bake values are restored
   afterwards. What the bake reads: pattern, weave, colours,
   Seed, Dye Variation, Wear, Dirt, Fade, Roughness (Mask R),
   weave height (Mask B) and Weave Relief (normal strength).
   What it ignores: Pattern Rotation, UV Scale, Border Width,
   Edge Colour, Projection/triplanar, Cull, Pile Height, Sheen
   and Fuzz — the bake is always the flat pattern field, and
   Pattern Scale only sets the reported metre size, not the
   pattern density in the image (that is the repeats count).
3. Import settings: Normal PNG → Texture Type **Normal map**;
   Albedo → sRGB (Color Texture) on; Mask → sRGB off (linear
   data). Set Wrap Mode **Repeat** on all three. Android tab:
   Max Size ≤2048, compression on.
4. Mask channels are R = roughness, G = unused, B = height.
   URP Lit has no roughness-map slot: either set Lit
   **Smoothness** by hand (≈ 1 − Roughness) and ignore the Mask,
   or repack externally into Lit's Metallic map (R = metallic
   0, A = smoothness = 1 − Mask R) and assign it. Height (Mask
   B) can feed Lit Height Map / parallax if wanted.
5. Create a URP Lit material: Base Map = Albedo, Normal Map =
   Normal, Metallic 0, Smoothness as step 4. Set Tiling to
   (surfaceWidth / bakeMetres, surfaceDepth / bakeMetres) using
   the metre size the window reported.
6. Put the Lit material on the surface (needs UVs — bake-down
   is a UV route). Compare against procedural: pile sheen,
   fuzz, live presets, live pattern/pile/seed changes,
   triplanar projection and solid-edge/border/backing do not
   survive; pattern colour and normal relief do.
7. Use baked carpet/fabric for distant/large areas, procedural
   for hero pieces near visitors (hybrid), or bake everything
   if texture budget allows. Baked Lit also samples lightmaps,
   which the procedural port does not.
8. Re-bake after any preset/colour/scale change — the bake is a
   snapshot, it does not follow the procedural material.

## Route F — Light, probe and finish tuning (every route, numbering restarts)
1. Main directional: angle it so pile sheen flips as visitors
   walk round the rug and weave relief reads at standing
   height; this carpet receives its shadow (Quest: hard
   shadows, one cascade, 1024 map — keep the shadow camera
   tight to the play area).
2. Lamps: point/spot lights light the carpet in Forward; Quest
   allows at most 4 extra lights per object and only the main
   directional casts shadows. More lamps than that = some
   objects lose lamp response; bake or merge.
3. Reflection Probe over velvet/satin pieces: Type **Baked**,
   bake after placing; Probe Blending/Box Projection on
   (prerequisite 4). Velvet presets look flat without one.
4. Ambient: scene SH / baked-probe ambient only — no lightmap
   on this material. If the rug looks flat next to lightmapped
   walls, raise ambient/probe intensity or bake it down to Lit
   (Route E).
5. Sheen/Fuzz dials: Sheen is the walking-round light/dark
   flip (velvet/cut pile high, linen low); Fuzz is the grazing
   fibre halo. Both are uniform-gated (skipped at 0, in fact at
   any value up to 0.001; no keyword or separate toggle) —
   turn down before turning
   anything else down if highlights sparkle.
6. Sparkle at distance: detail already fades with pixel
   footprint; if fine weave still shimmers across a big room,
   lower Weave Relief, raise pattern scale, or bake that piece
   down so mipmaps take over.
7. Two-sided check: with Cull Off on a thick rug, confirm
   backing + solid sides from below and no mirrored pattern;
   with Cull Back, confirm the rug correctly disappears from
   underneath rather than showing pattern through.

## Preset values (type into the material if no Editor dropdown)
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
  Bouclé Ivory Sofa: Bouclé Loops / Loop pile / 10 / 0.25 / #ece4d2 #f6f0e0 #d3c4a6 #ddd0b4 / 0 0.4 0.3 0.65 0.95 0.12 0.1 0.05 0.55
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

Not verified: Unity 6000.3.21f1 compile and standalone Quest frame
time. Check the Console on import and profile in headset before
shipping.

Presets do not set Rotation, Seed, Weave Relief, Triplanar
Sharpness or Cull — shipped defaults (0, 7, 1, 6, Back) stand
unless you changed them.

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
6. In headset (standalone Quest): both eyes show the carpet,
   rug border/solid sides/backing correct, sheen flips walking
   round, main shadow lands on the pile, lamps light it, no
   sparkle at distance.
7. Walk the whole room: triplanar carpet does not swim (static),
   UV rug/fabric sticks to its mesh, frame rate holds with
   carpet filling both eyes at a grazing angle (worst case).

## Standalone Quest budgets (official docs, checked 16 Dec 2026)
- Scene warnings (not hard caps): ~**1,000,000 triangles** and
  ~**1,024 MB texture memory** for the whole space. This shader
  adds **0 MB** textures (procedural); a Route E bake adds its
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
  material per surface type, GPU instancing for repeated meshes
  (this shader supports instancing; enable it on the material
  for many copies — note triplanar pattern is world-anchored, so
  instanced copies share the world pattern, usually desired for
  wall-to-wall carpet; UV rugs instance with their own UVs).
- Opaque before cutout before transparent: this material is
  opaque, depth-writing, no overdraw layers. Cull Off draws
  both faces of the piece — roughly double its fragment cost
  where faces overlap on screen; keep it for thick rugs only.

## Cost / limits (stated plainly)
Zero texture taps. Fragment maths per sample is dominated by
hash evaluations (value noise = 4 hash, fbm = 12 hash). Every
pattern sample pays the 12-hash dye-variation fbm while
Variation > 0 (skipped at Variation 0 or footprint fade 0)
plus its branch: geometric patterns (Persian, Kilim, Tartan,
Chevron, Damask, Herringbone, Houndstooth…) +0, fleck/speckle
+1–2, plain/velvet/linen/tweed/denim/shag-streak fbm patterns
+1–24, Leopard cell search 35–43 total. Weave height adds:
Loop/Flatweave/Woven 4, Shag/Velvet 12, Cut pile 16 (0 when
its footprint fade is exactly 0). Wear adds 12 and Dirt 12
when above 0 (both gated free at 0 and at footprint fade 0;
Fade is free maths). Typical totals per sample: Persian rug
top interior (cut pile, wear+dirt on) 52 hash, 40 fully
inside the border, plain-twist wall-to-wall 64, velvet sofa
72, leopard worst case 83 per triplanar axis. Full audit:
Performance section below.
UV mode pays one sample; rug side faces pay ≈12 (fibre fbm
only) and backing ≈0. Triplanar flat floor usually pays **one
axis** (axes under 1% weight skipped); diagonal/curved faces
pay 2–3 axes (multiply). Plus one reflection-probe sample, one
shadow-map sample, and the additional-light loop (≤4 lights on
Quest, lighting maths only, pattern evaluated once).
Invocation counts, not measured frame times. Worst case:
leopard/shag carpet filling both eyes at a grazing angle on
curved geometry paying 3 axes, Cull Off overlapping faces.
First knobs, in order: Cull Back wherever the back never shows
→ Wear/Dirt 0 on distant pieces → UV instead of triplanar →
slim export (instruction cache) → bake distant carpet/fabric
down (Route E). Detail/relief already fade with
distance/footprint so far pieces cost less detail maths only
where gates close; the base pattern still evaluates.
Limits: no lightmap/APV sample; no DepthNormals (Windows
SSAO/decals get no correct normals; Quest has neither);
relief/sheen/fuzz are shading-only (silhouette and cast shadow
stay as modelled — no fibre displacement); triplanar swims on
moving objects and has no border/edge/backing; border/edge/
backing classification assumes a mostly-horizontal rug (a
bordered material on a steep ramp classifies by normal, sides
first); world-space precision fades beyond ~200 m from origin;
inside faces of open geometry do not draw with Cull Back.

## Performance — optimisation pass audit (17 Dec 2026)

Target: SideQuest Creator SDK 4.0.46, Unity 6000.3.21f1,
URP 17.4.0, standalone Quest assumed explicitly. This pass
applied exact-zero / early-out / reuse gates only — output
identical, no property/default/preset/precision change, no
half precision added (the pre-existing `half4` output stays),
no quality-changing toggle added. The web preview does not
implement the gates; it shows the same image because every
gate is output-identical (preview mismatch is in code path
only, not in the picture). **No frame-time gain is claimed:**
no baseline comparison against the earlier version has been
measured, and Unity compile / Editor GUI+bake run / Altspace
upload / Quest frame time / both-eyes stereo remain
unverified.

### Earlier version, before the pass

Exact sizes and SHA-256 of the earlier version, before the
pass, for comparison if an earlier copy is available:

- `index.html` · 132875 bytes · `496d157c0d587dea238aa70fdc7f47e37e6bf175573a36d298f472a3ce730ef8`
- `CarpetFabricAltspaceURP.shader` · 45106 bytes · `a8945512ed298f5cad6319548dd30160294e75fc59ffcf57738035e5c5edde5f`
- `Editor/CarpetFabricAltspaceShaderGUI.cs` · 14865 bytes · `7a7b372bdcb86567212cc55909add462a802a77e724388aecd8f9d1a6ab30cbe`
- `Editor/CarpetFabricAltspaceBakeWindow.cs` · 4048 bytes · `2a1d3c7f8dcd1a4bfece12610c7e663b1f6d0e92f45f4186fe51b22fa8bcb153`
- `Editor/CarpetFabricAltspaceSlimExport.cs` · 4139 bytes · `8f6221ba2fd73f63aeb81a6aa80acab9dd1a43af4af37657a27081e0b7ed554e`
- `README.md` · 42730 bytes · `9a00e1798da1d2dcae788d5d59e7fb3005f566c0b15a67e37e5c2f45a4b0b710`

After the pass the shader is 48553 bytes, SHA-256
`c3b082e1199ba1cc8f28cb202e58f07a347202423fae94221bcb13898ff0cdcb`.
The three Editor scripts are unchanged from the earlier
version (hashes above). This README's own current size/SHA-256 is
listed on the web page (a file cannot contain its own hash).

### Audit findings (counts from the code, per fragment, per eye)

Unit: one `hash21` call. Value noise = 4 hash, fbm (3
octaves) = 12 hash. Zero texture taps in the procedural
sample. Defaults = Persian Medallion, cut pile, UV, Border
0.14, Variation 0.4, Sheen 0.35, Fuzz 0.5, Roughness 0.92,
Wear 0.25, Dirt 0.15, Fade 0.1.

- **Pattern hash by pattern** (after the pass, includes the
  12-hash dye-variation fbm while Variation > 0; subtract 12
  at Variation 0; footprint-faded sites drop further when
  their fade is exactly 0): 12 — Persian, Kilim, Tartan,
  Runner, Art Deco, Chevron, Damask, Corduroy, Pub,
  Herringbone, Moroccan, Tribal, Gingham, Oriental,
  Seventies Swirl, Houndstooth; 13 — Tweed, Office Tile,
  Chintz (the only cell-hash user); 14 — Berber, Bouclé;
  16 — Linen, Ikat; 24 — Plain Twist, Sisal, Denim,
  Pinstripe; 28 — Worn Threadbare; 36 — Shag, Velvet;
  35–43 — Leopard (9-cell search: 18 hash for centres, 1–9
  for the running best cell, 4 for the broken-ring vnoise,
  12 dye). Before the pass every pattern also paid 1 cell
  hash (only Chintz used it) and the dye fbm even at
  Variation 0.
- **Pile/weave height hash:** cut pile 16, loop pile 4, shag
  12, flatweave 4, velvet 12, woven fabric 4 — now 0 when
  the footprint fade is exactly 0 (flat 0.5 was the result).
  Velvet fades at frequency 6, the rest at 30.6, so velvet
  height noise survives to smaller footprints.
- **Wear/dirt/fade:** wear 12 hash + dirt 12 hash when above
  the existing >0.001 gates, fade is plain maths. Both now
  skip their fbm when the footprint fade is exactly 0 and
  share one footprint derivative pair.
- **Border/edge:** border maths is 0 hash, 6 smoothsteps +
  1 detail fade. Before the pass it ran on every rug-top
  pixel and the pattern ran under the border too. Now border
  maths runs only inside the border band and pattern maths
  is skipped where the border fully covers it. Rug side
  faces pay the 12-hash fibre fbm (0 at fade 0); backing
  pays 0 hash (2 sines, now skipped at fade 0).
- **Defaults total:** rug-top interior 52 hash (pattern 12 +
  cut pile 16 + wear 12 + dirt 12), fully inside the border
  40, the thin transition band 52 + border maths. Before:
  53 + border maths everywhere on the top.
- **Triplanar multiplier:** 1–3 full samples (axes at ≤1%
  weight skipped; skipped weights are not renormalised —
  existing look, preserved). Flat axis-aligned floor = 1
  sample; diagonal/curved = 2–3. Rotation cos/sin now
  computed once, not per axis. Worst case: Leopard + cut
  pile + wear + dirt = 75–83 hash per axis, 225–249 for
  three axes, per eye (before: 84 per axis, 252 total).
- **Relief:** no POM, no displacement. One derivative bump
  (`perturbNormal`: ddx/ddy of world position and height,
  2 crosses, 1 normalize), strength faded 5–14 m. Now
  skipped entirely at Weave Relief exactly 0.
- **Lighting actually present:** SH ambient (`SampleSH`,
  once), main directional with shadow-map sample
  (`GetMainLight`), additional-light loop (Quest: up to 4
  extra per object, no extra shadows), wrap diffuse,
  anisotropic pile sheen (1 pow per light), fuzz rim
  (fresnel pow now computed once for ambient + all lights,
  was once per light plus ambient), Blinn specular (1 pow
  per light, now only below roughness 1), reflection probe
  (1 `GlossyEnvironmentReflection` call, now only below
  roughness 1; URP probe-blending variants can add a second
  probe sample inside that call), scene fog. No lightmap/
  APV sample, no normal map. Pattern is evaluated once and
  reused by all lights. Worst case lighting = 5 lights ×
  (wrap + sheen pow + spec pow) + fuzz + probe + shadow.
- **Passes:** 3 declared — UniversalForward (always),
  ShadowCaster (when casting into the main shadow map),
  DepthOnly (only when a camera depth texture is requested;
  off on Quest in AltspaceVR). No DepthNormals. Variants:
  fog, main-light shadows/cascade, additional lights, probe
  blending/box projection/atlas (Unity 6), instancing. No
  pattern/weave keywords (31 × 6 would be 186+ variants);
  slim export strips branches by preprocessor instead.
- **Overdraw:** opaque, Queue Geometry, ZWrite On, no
  transparent layers, no alpha clip/discard. Cost is the
  covered pixels in both eyes (stereo instancing, one draw);
  Cull Off roughly doubles fragment cost where front/back
  faces overlap — thick rugs only, as before.
- **Branches/derivatives:** pattern if-chain up to 31
  uniform comparisons, weave chain 6, Tribal band kind
  varies per pixel, Leopard 9-cell loop with a best-cell
  branch, triplanar weight branches, face-class branches
  (top/side/backing by facing-flipped normal). Derivatives:
  pattern footprint (2 fwidth), border footprint (2, bordered
  UV top only), shared wear/dirt footprint (2), side/backing
  footprint, relief ddx/ddy. No derivative is taken inside
  the new per-pixel gates.
- **Editor C# vs runtime:** the preset GUI (38 presets),
  bake window (`Graphics.Blit`, 3 PNG modes) and slim
  exporter (file rewrite) are Editor-only, zero runtime
  cost, byte-identical in this pass. The hidden
  `_BakeMode`/`_BakeTiles` branch sits in the Forward pass
  (uniform, normally 0; bake normal mode adds 4 weave-height
  evaluations). There is no `_Preset` property.
- **Bake vs procedural:** procedural = 0 texture memory,
  live pattern/border/wear, fragment hash cost above.
  Bake-down (Route E) = plain URP Lit, near-zero procedural
  cost, roughly 1–2 MB at 1024²×3 compressed (4–8 MB at
  2048²), loses sheen/fuzz/live presets/edge-border-backing
  behaviour. Slim export = same look and cost per sample,
  smaller instruction cache. Neither is claimed to beat
  procedural in frame time without profiling in headset.
- **Screen textures:** no GrabPass, no Scene Color, no
  Scene Depth / depth-texture read, no opaque texture, no
  Stencil block — no dependence on Quest screen textures,
  which are off in AltspaceVR.

### Gates applied (all output-identical)

Cell hash only for Chintz; dye fbm skipped at Variation 0
or fade 0; footprint-faded fbm/vnoise skipped at fade
exactly 0 (plain/sisal/shag/velvet/denim/pinstripe/worn/
linen slub/ikat jitter/leopard ring/wear/dirt/side fibre/
backing weave); weave height early-out at fade 0; border
maths only in the border band, pattern skipped under full
border; wear/dirt share one footprint; triplanar rotation
cos/sin once; fuzz fresnel once; pile direction only when
Sheen is on; derivative relief only when Weave Relief is
non-zero; specular and probe sample only below roughness 1
(their factor is exactly 0 at roughness 1). Existing
>0.001 slider gates, all 25 properties/defaults/presets/
routes, thick-slab edge rule, Sun viewer-only labelling,
hidden `_BakeMode`/`_BakeTiles`, absence of `_Preset`,
stereo macros in every pass and the Unity 6/URP
improvements are preserved. No existing toggle was
keyword-converted, so saved materials cannot break.

### Unresolved — verified present in the Altspace code, deliberately not changed

- **Triplanar wear/dirt duplication:** wear and dirt run
  inside every triplanar axis sample with the same
  `wp.xz * 0.9` wear space, so a 3-axis face pays them 3×
  for one result. Not hoisted: dirt reads each axis's own
  height and skipped-axis weights are not renormalised, so
  hoisting would change the look.
- **Relief fade behaviour:** relief strength fades to 0 by
  14 m, but `perturbNormal` (derivatives, crosses,
  normalize) still fully evaluates at any distance while
  Weave Relief is non-zero — gating on the per-pixel fade
  would put derivatives in non-uniform control flow. Weave
  height noise does early-out at footprint fade 0.
- **Faded vnoise in linen/ikat/leopard:** now skipped only
  when the fade is exactly 0; at any partial fade
  (0 < fade < 1) the full vnoise still runs for a partly
  blended result. Same for every faded fbm site.
- **Probe cost below roughness 1:** only roughness exactly
  1 skips the probe. At the 0.92 default the full probe
  sample runs for a (1 − 0.92)² = 0.0064 factor. No opt-in
  toggle was added — it would add a 26th property and break
  the 25-property identity with the VRChat version; use
  Roughness 1 where the probe term is unwanted.
- **Existing >0.001 gates** (wear/dirt/fade/sheen/fuzz/
  border) are not exact-zero: slider values in (0, 0.001]
  are treated as off. Preserved as-is; tightening them
  would change saved-material output.
- The pattern mask (alpha) is computed but unused by the
  sampler; the compiler may eliminate mask-only maths —
  not counted or claimed either way.

## Separate pieces (not in this shader)
- Rug fringe/tassels, underlay, skirting/trim, floorboards
  under the rug, cushions/throws as separate meshes/materials.
- Baked lightmap/AO detail on the carpet itself — Route E Lit
  bake-down (Lit samples lightmaps) or a Blender bake.
- Displacement / real pile geometry — model it or bake a normal
  map (Route E); this shader's relief is shading-only.
- Animated/colour-changing carpet — no time input in this
  shader by design (same as VRChat original).

## Deviations from VRChat version (stated plainly)
- No drastic change; preview look/controls unchanged. Nothing
  removed — no Light Volumes/screen-texture feature existed to
  lose. Pattern/border/weave/sample maths and constants
  verbatim (17 Dec 2026 optimisation pass added exact-zero
  evaluation gates only — maths/constants unchanged);
  25 properties identical.
- Pipeline: Built-in CGPROGRAM ForwardBase/ForwardAdd → URP
  HLSL UniversalForward + ShadowCaster + DepthOnly, CBUFFER
  24/25 in Properties order (_Cull render-state only, as
  original), Queue Geometry / ZWrite On explicit, Cull [_Cull]
  preserved in all three passes (original: SubShader-level Cull
  inherited by ForwardBase/ForwardAdd/ShadowCaster), FallBack
  Off (original FallBack "Diffuse" is a Built-in shader; the
  ShadowCaster pass replaces its caster), target 3.5. VFACE
  facing flip preserved exactly, so edge/backing classification
  and two-sided behaviour are unchanged.
- Lighting: main directional via GetMainLight(shadowCoord)
  receiving shadow, additional Forward lights via
  GetAdditionalLight loop reusing the one pattern evaluation
  (original re-evaluated the pattern per ForwardAdd light, with
  unfaded relief — same pattern, cheaper, lamp response now
  relief-fades with distance like the main light), wrap
  diffuse / anisotropic sheen / fuzz / Blinn formulas verbatim
  (fuzz ambient term counted once with the main light, light
  term per light, as fragBase/fragAdd split it), ambient
  SampleSH (**no lightmap/APV sample** — original sampled
  lightmaps; stated deviation), reflection
  GlossyEnvironmentReflection with the original fresnel/
  roughness amount (original: box-projected SpecCube sample,
  mip = roughness×6; URP probe selection/blending/box projection
  now via URP keywords), fog MixFog. Windows Forward+ lamps do
  not light it (Forward loop only).
- Unity 6/URP performance kept in + documented: SRP Batcher
  CBUFFER, GPU instancing, uniform gates, triplanar axis skip,
  footprint/relief fades, pile direction computed once, half4
  output; pattern maths stays float for world-space precision.
- Editor tools renamed (Altspace menus/names, slim anchor in
  HLSL instead of CGINCLUDE, bake guidance URP Lit + Mask
  repack); preset values/logic, bake mechanism (Graphics.Blit)
  and slim defines unchanged. Bake/slim/GUI not verified in
  Unity 6000.3.21f1.
- Everything else — 31 patterns, 6 pile/weave types, 38
  presets, border/edge/backing rules, Cull default Back, bake
  modes — unchanged.

## Verification status (honest)
Static checks only (16–17 Dec 2026): property lines
script-compared identical to the VRChat original (25/25) and
unchanged by the optimisation pass; Editor scripts
unchanged from the earlier version; pattern/border/weave/
sample functions carried over (maths/constants unchanged;
17 Dec 2026 exact-zero gates skip evaluations whose result
was blended/multiplied away); no GrabPass/Scene
Color/Scene Depth/opaque-texture read or Stencil block in the
file; stereo macros present in every pass in the `.shader`
file; Cull [_Cull] in Forward/ShadowCaster/DepthOnly.
**NOT verified:** Unity 6000.3.21f1 compile, Editor GUI/bake/
slim behaviour, Altspace Builder upload validation, in-Altspace
look, Quest frame time. Those checks remain to be run in
Unity, AltspaceVR and on a headset.

## First test checklist / likely errors
Tick each check on first import/test.
1. Console clean on import (no shader/script errors); material
   not pink. Pink = VRChat Built-in file or compile error.
2. Shader dropdown shows **Altspace/CarpetFabric**; Preset
   dropdown lists 38 presets (Editor folder in place).
3. New material defaults match Properties table (Persian
   Medallion, cut pile, UV, border 0.14, Cull Back) before
   picking a preset.
4. Pick Persian Red Medallion and Office Tile Charcoal:
   pattern/weave/colours change and Projection flips UV →
   Triplanar; rotation/seed/weave relief/cull untouched.
5. Thick slab rug: pattern inset in border, sides solid Edge
   Colour, no pattern wrap at corners, low orbit check.
6. Cull Off on the thick rug: backing + solid sides from below,
   no mirrored pattern. Cull Back: rug invisible from underneath
   (expected). Flat plane + Cull Off shows mirrored pattern —
   confirms why planes are banned for bordered rugs.
7. Rug preset on a curtain/sofa goes solid Edge Colour
   (expected rule); fabric preset / Border Width 0 fixes it.
8. Wall-to-wall triplanar floor: true-metre repeat, flows over
   a step, static; moving it swims (expected).
9. Main directional shadow falls across the pile; rug casts
   shadow onto floor; point/spot lamp lights it (Forward); 5th
   extra light on one object may not contribute on Quest.
10. Baked reflection probe: velvet sheens; without probe it
    looks flat (expected, not a bug). Sheen flips walking round.
11. Distance check: weave/fleck settles without sparkle across
    the room; close up, full fibre detail returns.
12. Slim export: writes shader, duplicate material swaps to
    Altspace/CarpetFabricSlim, look incl. sides/backing/Cull
    unchanged.
13. Bake window: Albedo/Normal/Mask PNGs written, material
    restored (not left in bake mode), Lit material tiles
    for a repeating pattern (check the seam if
    Variation/Wear/Dirt were above 0 — that noise is not
    periodic).
14. Builder Re-check: Materials/VR shaders/Reflection probes/
    Scene size/Android textures clear or understood.
15. Headset: both eyes, true pattern size, frame rate with
    carpet filling view at grazing angle; profile before
    shipping.

## References
- Technique: closed-form carpet/fabric patterns with border
  bands and normal-classified solid edge/backing, fibre weave
  height with derivative bump, anisotropic pile sheen + fresnel
  fuzz, footprint anti-shimmer fades, triplanar world-metre
  projection — implemented for this shader series; no
  third-party code copied.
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
