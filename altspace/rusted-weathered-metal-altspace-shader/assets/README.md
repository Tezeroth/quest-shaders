# Rusted Weathered Metal — AltspaceVR (URP port)

AltspaceVR port #23 of Quest/RustedMetal (Quest Shader #23). One
drag-and-drop procedural rusted/weathered metal smart material:
twenty-three PBR sets (Rusty Farm Gate, Black Cast Iron, Corten
Weathering Steel, Galvanized Corrugated Sheet, Ship Hull Plate, Old
Car Enamel Red, Industrial Grey Beam, Bare Mill-Scale Steel, Copper
Verdigris, Bronze Tarnished, White Enamel Rust Bleed, Riveted Water
Tank, Diamond Tread Walkway, Railway Iron, Farm Machinery Red, Blue
Barrel Drum, Forge/Burnt Iron, Seaside Railing, Bronze Polished,
Gold Tarnished, Gold Polished, Silver Tarnished, Silver Polished),
five patterns (none, plate + rivets, corrugated 76 mm pitch, diamond
tread, panel seams), smart masks computed live from the mesh
(curvature edge rust/wear, up-facing pooling, gravity streaks,
cavity), flaking paint, pitting, scratches, salt, grime, dust, wet,
derivative relief and gated parallax occlusion mapping (POM).
**Fully procedural: no textures at all, zero texture memory.** Same
42 properties, ranges, defaults and 23 presets as the VRChat
version, rewritten for URP includes and HLSL syntax. **No GrabPass,
no Scene Color, no Scene Depth / depth texture read, no opaque
texture, no tessellation, no runtime scripts** — one opaque forward
pass plus ShadowCaster and DepthOnly. 1 Unity unit = 1 m; default
Rusty Farm Gate green paint, plate size 0.6 m, rivet radius 16 mm.

**Read this first:** three things decide whether this works.
1. **Triplanar by default, static metalwork.** True-metre features,
   no UVs or tangents needed, pattern evaluated per contributing
   axis. The pattern is world-anchored, so a moving gate/vehicle
   swims — moving pieces need UV mode (Route C), which is also the
   cheap one-evaluation route for hero props. Keep metalwork within
   ~200 m of the world origin (world-space hashing loses precision
   far out). Edge masks come from the mesh itself: bevelled/chamfered
   edges and real curves weather hardest; razor-sharp low-poly edges
   give a thin hard line — bevel hero edges if you can.
2. **Duplicate per pattern/piece type.** Corrugated sheet, riveted
   tank/hull, tread walkway and panel-seam drum are material
   duplicates with Pattern set (Route B) — one material cannot be
   corrugated and plain at once. Change Variation seed per duplicate
   so neighbouring pieces do not read as copies.
3. **Keep the Editor folder.**
   `Editor/RustedMetalAltspaceShaderGUI.cs` adds the twenty-three-set
   **Preset PBR Set** dropdown (plus Custom);
   `Editor/RustedMetalAltspaceBakeWindow.cs` adds
   **Altspace > Bake Rusted Metal** (PBR texture bake for distant
   sheet/plate; check tile seams in Route C). Both editor-only:
   C# does not run in published Altspace worlds, but values they
   write / textures they bake are included when referenced.
   Without them the shader still works, but `_Preset` alone does
   not apply a set; type preset values from Preset values below. They must sit in a
   folder named `Editor` inside `Assets`.

**Lighting scope:** main directional **receiving its shadow** +
additional Forward lamps (Quest: at most 4 extra lights per object,
only the main directional casts shadows) + SH ambient + baked
reflection probe (bare/worn/polished metal lives by it; without a
baked probe metallic areas fall back to the scene default reflection
and read flat/black). There is **no lightmap sampling** in this
shader (a stated deviation from the Built-in surface original), so
baked light/shadow detail does not land on the metal itself. Plan
scene lighting around that (Route D).

**Unity 6 / URP performance features:** all 42 properties in one
`UnityPerMaterial` CBUFFER in Properties order for SRP Batcher
material binding; `half4` output (the only half-precision output
type; material maths is float); `[loop]` on the POM march; URP
reflection-probe blending / box-projection / atlas fragment
variants; explicit ShadowCaster + DepthOnly passes with
`FallBack Off`; and `multi_compile_instancing` variants. No
custom keywords beyond URP's own light/probe/fog/instancing
variants. No frame-time gain is claimed without an in-headset
comparison.

**Not verified:** Unity 6000.3.21f1 compile, Editor GUI/bake
compile and bake run, Altspace Builder upload validation,
in-Altspace look, both-eyes stereo and Quest frame time (see
Verification status).

## Target workflow (checked 16 Dec 2026)
- Relaunched AltspaceVR Creator SDK **4.0.46** (SideQuest package
  registry, published 13 Dec 2026; checked 16 Dec 2026 against official altvr.app docs +
  SideQuestVR/CreatorSDK docs). GitHub main/docs may lag (4.0.44/4.0.45 wording) —
  installer/registry is authoritative for latest.
- Unity **6000.3.21f1** exactly, URP **17.4.0**, Universal 3D
  template. Android + Windows Build Support (spaces build for
  both). Linear colour space, .NET Standard 2.1, Active Input
  Handling Both (restart Unity after changing it).
- Forward rendering on Quest; Forward (suggested) or Forward+ on
  Windows. This shader's additional-light loop runs in Forward;
  in Windows Forward+ lamps will not light the metal (main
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
(including the VRChat `Quest/RustedMetal` file) render **pink** in
URP and are flagged by the Builder Materials check — do not drop
the VRChat file into an Altspace project. C# scripts do not run
in published worlds; the Editor preset/bake scripts only write
material values / bake textures in the editor.
Keep **Strip Unused Variants** ticked and **Probe Blending** /
**Box Projection** on in URP assets including Android, or baked
probes will not blend/box-project even though the app has both
on. Your project's URP assets decide which shader variants the
world carries.

## Files
- `RustedMetalAltspaceURP.shader` — Shader `Altspace/RustedMetal`.
  No texture slots.
- `Editor/RustedMetalAltspaceShaderGUI.cs` — Preset PBR Set
  dropdown. Keep in an `Editor` folder inside Assets. Renamed
  from the VRChat `RustedMetalShaderGUI` so both can sit in one
  project; preset names/values/logic carried over.
- `Editor/RustedMetalAltspaceBakeWindow.cs` — **Altspace > Bake
  Rusted Metal** PBR texture bake. Renamed from
  `RustedMetalBakeWindow`; bake logic carried over, menu/shader
  name updated.
- `README.md` — written guide with routes and preset values.
- No textures, no mesh, no generator, no zip required.

## Properties
42 properties in shader order, including the `[Enum(...)]`
preset/pattern/projection attributes and the hidden
`_BakeMode` / `_BakePeriod`. The Editor GUI labels the preset
control **Preset PBR Set** and hides `_Preset`, `_BakeMode` and
`_BakePeriod` from its property list. `_Preset` is an Editor-GUI
marker (default 1 = Rusty Farm Gate; 0 = Custom; the shader
does not read it). `_BakeMode` (0 normal, 1 albedo, 2 normal,
3 height, 4 mask) and `_BakePeriod` (tile metres, 0 outside
baking) are hidden bake-window values and must be 0 in a
published world.

| Property | Label | Range | Default |
|---|---|---|---|
| _Preset | Preset (applies set, then tweak freely) | Float | 1 |
| _PaintColor | Paint colour | Color | (0.0331, 0.0844, 0.0497, 1) |
| _PaintCover | Paint coverage | Range(0, 1) | 0.72 |
| _PaintRoughness | Paint roughness | Range(0.05, 1) | 0.5 |
| _PaintFade | Paint fade / chalking | Range(0, 1) | 0.35 |
| _Flaking | Paint flaking / chips | Range(0, 1) | 0.6 |
| _MetalColor | Metal colour | Color | (0.1845, 0.2016, 0.2159, 1) |
| _MetalRoughness | Metal roughness | Range(0.05, 1) | 0.42 |
| _Metallic | Metallic (bare metal) | Range(0, 1) | 1 |
| _RustAmount | Rust amount | Range(0, 1) | 0.55 |
| _RustScale | Rust scale | Range(0.2, 4) | 1 |
| _RustDark | Rust dark (old centre) | Color | (0.0497, 0.0137, 0.0044, 1) |
| _RustBright | Rust bright (fresh edge) | Color | (0.3916, 0.0931, 0.0176, 1) |
| _EdgeRust | Edge / curvature rust | Range(0, 1) | 0.65 |
| _UpRust | Up-facing pooling rust | Range(0, 1) | 0.45 |
| _Streaks | Gravity rust streaks | Range(0, 1) | 0.5 |
| _Pitting | Pitting | Range(0, 1) | 0.55 |
| _EdgeWear | Edge wear (bright metal) | Range(0, 1) | 0.45 |
| _Scratches | Scratches | Range(0, 1) | 0.3 |
| _Grime | Grime | Range(0, 1) | 0.3 |
| _Dust | Dust (up-facing) | Range(0, 1) | 0.25 |
| _Salt | Salt / white corrosion | Range(0, 1) | 0 |
| _Wet | Wet (darken + sheen) | Range(0, 1) | 0 |
| _Pattern | Pattern | Float | 0 |
| _PlateSize | Plate size (m) | Range(0.15, 2) | 0.6 |
| _RivetSize | Rivet radius (m) | Range(0.005, 0.06) | 0.016 |
| _SeamDepth | Seam / profile depth | Range(0, 1) | 0.7 |
| _Projection | Projection | Float | 0 |
| _PatternScale | Pattern scale (x, smaller = bigger features) | Range(0.25, 4) | 1 |
| _BlendSharpness | Triplanar blend sharpness | Range(1, 16) | 6 |
| _UVScale | UV scale X (m per UV unit) | Range(0.1, 20) | 2 |
| _UVScaleY | UV scale Y (m per UV unit) | Range(0.1, 20) | 2 |
| _Rotation | Projection rotation (deg) | Range(-90, 90) | 0 |
| _Seed | Variation seed | Range(0, 100) | 7 |
| _AntiRepeat | Anti-repeat macro variation | Range(0, 1) | 0.5 |
| _Relief | Relief strength (normal) | Range(0, 2) | 1 |
| _Grain | Surface grain | Range(0, 1) | 0.5 |
| _POMDepth | POM depth (m) | Range(0, 0.05) | 0.012 |
| _POMSteps | POM steps (0 = off) | Range(0, 24) | 8 |
| _POMFadeDistance | POM fade distance (m) | Range(2, 60) | 20 |
| _BakeMode | Bake Mode | Float | 0 |
| _BakePeriod | Bake Period (m) | Float | 0 |

## How it works
Smart masks per fragment, no baked curvature map: **edge/curvature**
from screen-space derivatives of the world normal over the
world-position footprint (curvature in 1/metres) — bevels, bar/pipe
curves, finials and facet edges get rust bloom and/or bright worn
metal, broad flats and gentle tank curves get little; **up-facing
pooling** rust/dust on ledges and tops, grime underneath; **gravity
streaks** running vertically down near-vertical faces, over paint
too; **cavity** rust/occlusion in seams, rivet halos, corrugation
troughs and pits. Layers: bare metal → rust crust (dark centre to
bright orange edge, pitted) → flaking/faded paint, rust bursting
through → edge wear and scratches back to bright metal → salt,
grime, dust, wet. Metallic/roughness follow the layers (rust and
paint dielectric and rough; worn edges smooth metal). Copper,
bronze, gold and silver sets reuse the rust layer as patina/tarnish
with Edge Wear rubbing back to bright metal. Relief is a
heightfield: derivative bump when Relief is non-zero, gated POM
over seams/rivets/corrugation/tread/rust crust. **Gated options
are uniform branches, not keywords:** Pitting/Scratches/Salt
skip their noise at <=0.01 (defaults 0.55 / 0.3 / 0), POM skips
at steps <=0.5 (default 8), Paint coverage 0 skips paint noise
(chip noise still runs), Grain 0 skips grain noise, Streaks 0
skips streak noise, and Relief 0 skips derivative relief. Other
dials change masks or colours without a dedicated noise gate;
rust noise still runs at Rust amount 0. No Voronoi
pattern anywhere (pitting is jittered cell points, not a Voronoi
cell look).

## Projection / bake — which route, and why
Plainly, the two projections and the bake choice:

| | Triplanar (default, Route A) | UV (Route C) |
|---|---|---|
| Best for | Static gates, railings, tanks, castings, sculpted masses, no usable unwrap | Moving objects, hero props, clean unwrap, cheap one-evaluation route |
| Setup cost | None: drag on, true metres | Unwrap, UV Scale X/Y per mesh |
| Shading cost | Pattern per contributing axis (up to 3; axis skipped when pow(abs(normal component), Blend sharpness) < 0.004) | Pattern once — cheapest |
| Gains | Flows over corners/curves, no UV-island seams, smart masks still live | Pattern sticks when object moves; smart masks still live |
| Watch out | World-anchored: moving swims; diagonal faces can blend projections | Stretched UVs stretch rust/pattern; seams where islands meet |

**Bake-down vs procedural:** this shader is procedural — all 23
sets cost zero texture memory, paint/rust/wear stay live, smart
masks react to the actual placed mesh, and the cost is fragment
maths (see Cost / limits). **Altspace > Bake Rusted Metal**
writes Albedo, Normal, Height and Mask PNGs for a plain URP Lit
material. Tile metres = Plates across x max(Plate size, 0.05),
with Corrugated rounded to whole 0.076 m pitches; Pattern scale
is forced to 1, Rotation to 0 and Projection ignored during the
bake, while preset, pattern and seed are frozen. Noise
frequencies snap to whole cells across the tile, but pitting
jitter and plate/tread tone hashes are not period-wrapped, so
check the seam when those are active rather than assuming a
seamless tile. Memory is roughly 4–7.5 MB for a 2K
albedo+normal+mask ASTC set with mips (estimate), ~1–1.9 MB at
1K; Height is extra. Edge and streak inputs bake at 0 and
up-facing input is fixed at 0.25, so placed-object
edge/streak/pooling behaviour, triplanar projection, live
preset/seed changes and procedural POM are lost; rivets remain
only as frozen map detail. Keep gates, castings and hero pieces
procedural, bake sheet/plate/tread; hybrid: procedural near,
baked far. Neither is claimed to beat the other in frame time
without profiling the scene in headset. This shader does not
sample lightmaps, so a baked URP Lit piece is also the route if
baked AO/contact shadow on the piece itself is essential.
**Mask repack for URP Lit:** the bake mask is R=roughness,
G=metallic, B=occlusion. URP Lit wants a Metallic map
(R=metallic, A=smoothness) and an Occlusion map (G=occlusion),
so either set Metallic/Smoothness scalars by eye and skip the
mask, or repack in an image editor: Metallic map R = mask G,
A = 1 − mask R; Occlusion map G = mask B. Import Albedo as sRGB,
Normal as a Normal map, Mask/Height with sRGB off, and Wrap
Mode Repeat on every map used.

## Setup — common prerequisites (once)
- [ ] 1. Download `RustedMetalAltspaceURP.shader`,
  `RustedMetalAltspaceShaderGUI.cs`,
  `RustedMetalAltspaceBakeWindow.cs` and this README. No textures,
  no mesh, no generator, no package.
- [ ] 2. Unity Hub: install/open exactly Unity 6000.3.21f1 with
  Android Build Support (SDK/NDK/OpenJDK) and Windows Build
  Support (IL2CPP).
- [ ] 3. Create/open a Universal 3D (URP) project. Do not use a
  Built-in RP project.
- [ ] 4. Install the Creator SDK: download
  `Install-com.sidequest.creator-sdk-latest.unitypackage`, then
  double-click it with the project open, or use Assets > Import
  Package > Custom Package... and import everything. Updates:
  Window > Package Manager > SideQuest Creator SDK > Update.
- [ ] 5. Run Setup: the Setup panel opens itself; if not,
  Creator SDK > Setup. Press Fix All. Checklist includes
  Universal Render Pipeline (Forward on Quest; Forward suggested
  or Forward+ on Windows — pick Forward on Windows too if you
  want lamp response on metal), Graphics APIs, Linear color
  space, .NET Standard 2.1 and Active Input Handling Both
  (restart Unity if it changed) — leave every item green/ticked
  before continuing. Keep **Strip Unused Variants** ticked
  (Project Settings > Graphics > URP > Additional Shader
  Stripping Settings) and keep **Probe Blending** and **Box
  Projection** enabled in the URP assets including the Android
  asset. On the Android renderer, Soft Shadows / Screen Space
  Ambient Occlusion / Decal features should be off (Quest app
  has hard shadows only, no SSAO/decals) to cut variants.
- [ ] 6. In the Project window make a folder
  `Assets/AltspaceShaders/RustedMetal/` and drag the shader into
  it. Make `Assets/AltspaceShaders/RustedMetal/Editor/` and drag
  both `.cs` files into that Editor folder. Wait for the import
  spinner to stop. Check Console (Window > General > Console):
  no shader or script errors. If pink/errors, use the exact
  Console line to identify the import or shader error.
- [ ] 7. Make the material: right-click in
  `Assets/AltspaceShaders/RustedMetal/` > Create > Material, name
  it `Metal_RustyGate`. Select it, set Shader (top of Inspector)
  to **Altspace/RustedMetal**. Green peeling paint should appear
  immediately — there are no texture slots to fill.
- [ ] 8. Pick a starting look from the **Preset PBR Set**
  dropdown at the top of the material Inspector — twenty-three
  sets plus Custom; tweak any value afterwards and it stays
  tweaked. Applying a set resets the 30 paint/metal/rust/wear/
  pattern/pattern-scale/anti-repeat/relief/grain values to
  defaults first, then applies the set; projection, blend
  sharpness, UV scale, rotation, seed and POM are left alone.
  Custom leaves current values unchanged. No dropdown = the
  Editor folder is not inside Assets (step 6); the shader still
  works, but `_Preset` alone does not apply a set, so type
  values from Preset values.
- [ ] 9. Scene prerequisites before judging the look: Linear
  colour space (step 5), real metre scale (player eye height
  ~1.6 m), one main Directional Light as the sun, a baked
  reflection probe over the metalwork (Route D), and a spawn
  point (GameObject > BS > Player > Spawn Point). Keep metalwork
  within ~200 m of the origin and on the Default layer (layers
  25+ belong to the app).
- [ ] 10. Pick the route: **Route A** triplanar drag-onto-metal
  (default, start here), **Route B** pattern duplicates
  (corrugated / plate+rivets / tread / panel seams), **Route C**
  UV / hybrid + bake-down, then **Route D** light/probe/POM
  tuning for every route.

## Route A — Drag onto static metalwork (default, numbering restarts)
- [ ] 1. Drag the material onto gates, railings, tanks, castings.
  **Triplanar is the default**: true metres, no UVs or tangents
  needed, rust/wear follow edges and up-facing surfaces live.
- [ ] 2. Keep the piece **static** — the pattern is
  world-anchored, so a moving mesh swims through it. Moving
  pieces go on Route C.
- [ ] 3. Judge feature size at eye height against a doorway:
  Pattern scale smaller = bigger features. Plate size / rivet
  radius are true metres. Projection rotation turns the pattern
  (streaks stay gravity-vertical regardless).
- [ ] 4. Pick preset on the material. Duplicate per piece type
  and change **Variation seed** on each copy so rust/paint differ.
  Edge Rust / Edge Wear balance decides bloom vs bright rub —
  polished sets want Edge Wear high, Rust amount low.
- [ ] 5. Thin bars/finials: curvature mask is strongest there by
  design. If a razor edge reads as a hard line, bevel the mesh
  or lower Edge Rust/Wear a little; broad flats staying clean is
  correct, not a fault.
- [ ] 6. Renderer settings: **Cast Shadows On** where the piece
  should shadow walls/ground (Off saves the shadow draw),
  **Receive Shadows On**, **Light Probes Blend Probes** only if
  you bake light probes for per-area ambient (one ambient per
  renderer), **Reflection Probes Blend Probes** so baked probe
  reflections blend (Route D). Colliders: Mesh Collider on large
  static pieces, **not Convex** (Builder checklist warns on
  convex large floors/walls).

## Route B — Pattern duplicates (numbering restarts)
- [ ] 1. Duplicate the material per pattern, name it e.g.
  `Metal_Corrugated`, `Metal_TankPlate`, `Metal_Tread`,
  `Metal_Drum`. Set **Pattern** on each duplicate; the plain
  duplicate stays Pattern None.
- [ ] 2. Corrugated: 76 mm pitch fixed by the pattern; Seam /
  profile depth sets trough depth/cavity. Run corrugations the
  way the sheet was hung — rotate the mesh or Projection
  rotation, and check streaks still fall vertically.
- [ ] 3. Plate + Rivets: Plate size = plate pitch in metres,
  Rivet radius true metres, seams collect rust/occlusion, rivet
  halos rust first. Panel Seams is the same plates without
  rivets (drums, doors, hull strakes).
- [ ] 4. Diamond Tread: bars polish bright via crest wear, valleys
  collect rust/grime; Plate size sets tread cell (plate/4).
  Walkway pieces usually want Up-facing pooling high.
- [ ] 5. Match preset/seed family across duplicates of one object
  (tank shell + lid + pipes) so it reads as one material; change
  seed per object, not per piece.
- [ ] 6. Check pattern scale from the ground all round: rivets
  not swallowed by POM at grazing angles, corrugation troughs
  not aliasing at distance (anti-alias fade is built in).

## Route C — UV / hybrid + bake-down (numbering restarts)
- [ ] 1. UV mode for moving/hero pieces: unwrap cleanly with even
  texel density. Duplicate the material, set **Projection = UV**,
  set **UV scale X/Y** to pattern metres per UV unit (a 2 m panel
  across UV 0–1 wants UV scale 2). Pattern sticks when the object
  moves; one evaluation, so this is the cheap route; seams where
  islands meet. Smart masks (edge/up/streak) still work in UV.
- [ ] 2. Triplanar sharpness: Blend sharpness 6 to start; raise
  it if diagonal faces smear — also cheaper (fewer blended axes).
  Lower only if blend seams show on curved castings.
- [ ] 3. Hybrid whole world: near/hero metal procedural
  (Routes A/B), distant sheet/plate/tread baked with the
  bake-down checklist directly below, same preset values so
  they match.
- [ ] 4. One limit: the procedural shader does **not sample
  Unity lightmaps/APV**. Baked lighting reaches it only as SH
  ambient per renderer plus the reflection probe. If a piece
  needs baked shadow detail on itself, bake that piece to URP
  Lit (which receives lightmaps) or light it realtime.
- [ ] 5. Profile in headset before shipping: stand where the most
  metalwork fills both eyes, looking along a corrugated/plate
  surface at a grazing angle (POM active), heaviest rust on.
  First knobs in Cost / limits, in order.

### Bake-down — numbering restarts
**Gated by choice, not by a shader keyword:** baking is an
Editor action. It freezes the assigned material into textures;
it does not add a runtime toggle or keyword, and the procedural
material remains available unchanged once the window restores it.
- [ ] 1. Duplicate the material for baking and set its preset,
  pattern, seed and layer values first. The window temporarily
  changes the assigned material, so a copy keeps the working
  material separate. **Projection is ignored** by the bake
  branch; **Pattern scale is forced to 1** and **Projection
  rotation to 0** during the bake; seed and the other layer
  values are frozen into the maps. POM is not baked as parallax;
  Relief scales the baked normal strength.
- [ ] 2. Open **Altspace > Bake Rusted Metal**. Assign the copy
  to **Metal material** (selecting it in the Project window does
  not fill this field). Set **Texture size** to 512, 1024
  (default) or 2048, and **Plates across** from 1 to 8
  (default 2).
- [ ] 3. Press **Bake tileable PBR set**. The button is enabled
  only when the assigned material uses shader
  `Altspace/RustedMetal`. It writes four square PNGs to
  `Assets/RustedMetalBakes/`: `<material name with spaces
  replaced by _>_Albedo.png`, `_Normal.png`, `_Height.png` and
  `_Mask.png` (Mask R=roughness, G=metallic, B=occlusion). The
  report gives the tile size in metres and the URP Lit tiling.
  Tile metres = Plates across x max(Plate size, 0.05), even for
  Pattern None; Corrugated rounds that to whole 0.076 m pitches.
- [ ] 4. Check restoration on the assigned material:
  `_BakeMode` and `_BakePeriod` back to 0, and UV scale X/Y,
  Pattern scale and Rotation back to their pre-bake values.
  Restoration is not protected if the bake is interrupted or
  errors; if a piece shows flat channels, set
  `_BakeMode`/`_BakePeriod` to 0 and restore those four values
  manually.
- [ ] 5. Create the baked material: Create > Material, Shader
  **Universal Render Pipeline/Lit**, Base Map = Albedo, Normal
  Map = Normal. Import Albedo as sRGB, Normal as a Normal map,
  Mask/Height with sRGB off, and set Wrap Mode Repeat on every
  map used. For a UV 0–1 plane, tiling is (width / tile metres,
  height / tile metres) from the window report. Repack Mask for
  URP Lit Metallic/Occlusion maps or set scalars by eye
  (Projection / bake section). Height is optional in URP Lit
  Height Map/parallax and is not the procedural POM. Android
  import: Max Size ≤2048, compressed. Bake colour-space/
  orientation results are unverified until run in Unity.
- [ ] 6. Check the tile seam and the losses before use. Noise
  frequencies snap to the tile period, but pitting cell jitter
  and plate/tread tone hashes are not period-wrapped, so a seam
  can show when Pitting is above 0.01 or Plate/Tread tone is
  active. Edge and streak inputs bake at 0 and the up-facing
  input is fixed at 0.25, so placed-object edge wear/rust,
  gravity streaks and true up-facing pooling are lost. Preset
  and seed are frozen; triplanar projection, live smart masks
  and procedural POM are lost. Rivets are frozen into the maps
  when Pattern is Plate + Rivets, with no live rivet/POM relief.
  Memory estimate: about 1–1.9 MB at 1K or 4–7.5 MB at 2K for
  albedo+normal+mask with ASTC and mips; Height is extra.

## Route D — Light, probe and POM tuning (every route, numbering restarts)
- [ ] 1. One **Directional Light** as the sun, shadows on. This
  material receives its shadow (hard, one cascade, 1024 map on
  Quest) and casts. No shadow on metal = Receive Shadows off,
  light shadows off, or Windows screen-space shadows fallback.
- [ ] 2. Add a **Reflection Probe** over the metalwork, Type
  **Baked**, bake it (Window > Rendering > Lighting). Realtime
  probes do not update on Quest and Builder flags them. Bare,
  worn and polished metal (gold/silver/copper) reads this probe;
  black/flat metal = no probe or probe not baked. Lower Metallic
  only if the world truly has no probes.
- [ ] 3. Set scene ambient/environment to sit with your sky.
  Point/spot lamps light the metal in Forward — Quest allows at
  most 4 extra lights per object and only the main directional
  casts shadows, so lamps add light but no lamp shadows.
- [ ] 4. Relief first: **Relief strength** + **Surface grain**
  cost almost nothing; Relief 0 skips derivative relief and
  Grain 0 skips grain noise. Then POM (default on at 8 steps;
  **POM steps <=0.5 is the gated-off state**, a uniform branch
  rather than a keyword): start at defaults **POM steps
  8, depth 0.012, fade 20 m**; look along plate/corrugation at a
  grazing angle — seams/rivets/troughs should occlude. Steps 12
  only if frame time allows; 16–24 is PC/hero territory. Tight
  frame time: steps down, then 0 (off), raise Relief a little.
- [ ] 5. **Gated weathering dials (uniform branches, no
  keyword):** Pitting (default 0.55), Scratches (default 0.3)
  and Salt (default 0) skip their noise at values <=0.01; the
  saved material value is the gate. Turning one down removes
  that layer from the look and is visible in the Inspector and
  preview. Wet darkens and sheens everything; Dust only lands
  up-facing.
- [ ] 6. Walk it at eye height in Play mode, close up and from
  across the space: plate/rivet size against a doorway, edge
  bloom on finials vs clean flats, streaks vertical, no shimmer
  at distance (shimmer usually means metalwork far from origin
  or extreme Relief).
- [ ] 7. Duplicate materials per preset/pattern rather than
  editing one shared material for every piece; change Seed per
  duplicate. Each material slot/submesh is a separate draw —
  share where the look is identical (SRP Batcher can reduce
  material-bind cost, it does not merge draws).

## Preset values (type into the material if no Editor dropdown)
Defaults (Rusty Farm Gate): Paint #33523F cover 0.72 rough 0.5
fade 0.35 flaking 0.6; Metal #777C80 rough 0.42 metallic 1; Rust
amount 0.55 scale 1 dark #3F1F0E bright #A85624 edge 0.65 up 0.45
streaks 0.5 pitting 0.55; EdgeWear 0.45 Scratches 0.3 Grime 0.3
Dust 0.25 Salt 0 Wet 0; Pattern None plate 0.6 rivet 0.016 seam
0.7; Projection Triplanar patternScale 1 sharpness 6 UV 2/2
rotation 0 seed 7 antiRepeat 0.5; Relief 1 Grain 0.5 POM depth
0.012 steps 8 fade 20. Values not listed per preset = defaults after that reset.
Applying a preset with the Editor **Preset PBR Set** dropdown
resets the 30 paint/metal/rust/wear/pattern/patternScale/
antiRepeat/relief/grain values to defaults first, then applies
its list; projection, sharpness, UV scale, rotation, seed and
POM are untouched. **Custom** leaves current values unchanged.
Without the Editor GUI, changing `_Preset` alone does not apply
anything.

- **Rusty Farm Gate** — Green paint peeling off bars and finials, orange edge bloom, streaks down the rails. defaults.
- **Black Cast Iron** — No paint: near-black cast metal, deep pitting, rust blooming on curves and edges. _PaintCover 0, _MetalColor #2E2F31, _MetalRoughness 0.62, _RustAmount 0.48, _RustScale 1.5, _EdgeRust 0.85, _UpRust 0.6, _Streaks 0.35, _Pitting 0.9, _EdgeWear 0.3, _Scratches 0.1, _Grime 0.45, _Dust 0.35, _Grain 0.85, _Relief 1.2.
- **Corten Weathering Steel** — Even protective rust skin, fine-grained, no paint, little streaking. _PaintCover 0, _MetalColor #5A4A42, _MetalRoughness 0.7, _RustAmount 0.96, _RustScale 2.2, _RustDark #4E2A16, _RustBright #9C5527, _EdgeRust 0.3, _UpRust 0.35, _Streaks 0.25, _Pitting 0.35, _EdgeWear 0.08, _Scratches 0.05, _Grime 0.2, _Dust 0.15, _Grain 0.7.
- **Galvanized Corrugated Sheet** — Pale spangled zinc, white corrosion in the troughs, light rust at cut edges. _PaintCover 0, _MetalColor #A8ADB0, _MetalRoughness 0.48, _RustAmount 0.22, _RustScale 1.3, _EdgeRust 0.55, _UpRust 0.3, _Streaks 0.4, _Pitting 0.25, _EdgeWear 0.5, _Scratches 0.35, _Grime 0.25, _Dust 0.2, _Salt 0.65, _Pattern 2, _Grain 0.35.
- **Ship Hull Plate** — Dark blue-black paint over riveted plate, heavy streak bleed, salt. _PaintColor #1D2733, _PaintCover 0.8, _PaintRoughness 0.62, _PaintFade 0.2, _Flaking 0.45, _MetalColor #4C5054, _RustAmount 0.5, _RustScale 0.8, _EdgeRust 0.6, _UpRust 0.35, _Streaks 0.9, _Pitting 0.6, _EdgeWear 0.25, _Scratches 0.2, _Grime 0.55, _Dust 0.1, _Salt 0.35, _Pattern 1, _PlateSize 0.9, _RivetSize 0.02.
- **Old Car Enamel Red** — Glossy red enamel chipping to bright steel and rust spots, fine scratches. _PaintColor #7E1D18, _PaintCover 0.86, _PaintRoughness 0.24, _PaintFade 0.3, _Flaking 0.75, _MetalColor #8B8F93, _MetalRoughness 0.32, _RustAmount 0.34, _RustScale 1.8, _EdgeRust 0.7, _UpRust 0.3, _Streaks 0.3, _Pitting 0.4, _EdgeWear 0.65, _Scratches 0.55, _Grime 0.3, _Dust 0.2, _Grain 0.25, _Relief 0.8.
- **Industrial Grey Beam** — Grey machinery paint, polished edges, grime underneath, dust on top. _PaintColor #5C6468, _PaintCover 0.78, _PaintRoughness 0.55, _PaintFade 0.25, _Flaking 0.4, _RustAmount 0.32, _EdgeRust 0.5, _UpRust 0.4, _Streaks 0.35, _Pitting 0.35, _EdgeWear 0.8, _Scratches 0.45, _Grime 0.5, _Dust 0.45.
- **Bare Mill-Scale Steel** — Blue-grey mill scale flaking to bright steel, light edge rust. _PaintColor #3D4652, _PaintCover 0.55, _PaintRoughness 0.6, _PaintFade 0.15, _Flaking 0.85, _MetalColor #93979B, _MetalRoughness 0.3, _RustAmount 0.28, _RustScale 1.4, _EdgeRust 0.6, _UpRust 0.35, _Streaks 0.3, _Pitting 0.3, _EdgeWear 0.7, _Scratches 0.6, _Grime 0.25, _Dust 0.2, _Grain 0.4.
- **Copper Verdigris** — Teal patina over copper, polished bright on edges and high spots. _PaintCover 0, _MetalColor #A05C33, _MetalRoughness 0.38, _RustAmount 0.82, _RustScale 1.2, _RustDark #1E4A3F, _RustBright #5FAE9B, _EdgeRust 0.35, _UpRust 0.55, _Streaks 0.45, _Pitting 0.3, _EdgeWear 0.85, _Scratches 0.25, _Grime 0.25, _Dust 0.15, _Salt 0.15, _Grain 0.4.
- **Bronze Tarnished** — Brown-green tarnish in the recesses, bright rubbed bronze on edges and high spots. _PaintCover 0, _MetalColor #8A6A34, _MetalRoughness 0.34, _RustAmount 0.62, _RustScale 1.1, _RustDark #3A2C16, _RustBright #6F7D4A, _EdgeRust 0.3, _UpRust 0.4, _Streaks 0.2, _Pitting 0.25, _EdgeWear 0.9, _Scratches 0.3, _Grime 0.4, _Dust 0.2, _Grain 0.35.
- **White Enamel, Rust Bleed** — Chalked white enamel, rust bleeding through chips and streaking down. _PaintColor #D8D5CC, _PaintCover 0.84, _PaintRoughness 0.42, _PaintFade 0.5, _Flaking 0.7, _RustAmount 0.46, _RustScale 1.6, _EdgeRust 0.75, _UpRust 0.4, _Streaks 0.85, _Pitting 0.5, _EdgeWear 0.4, _Scratches 0.35, _Grime 0.35, _Dust 0.25.
- **Riveted Water Tank** — Pale grey-green paint on riveted plate, streaks from every seam. _PaintColor #7D8A80, _PaintCover 0.76, _PaintRoughness 0.58, _PaintFade 0.45, _Flaking 0.5, _RustAmount 0.5, _RustScale 0.9, _EdgeRust 0.6, _UpRust 0.65, _Streaks 0.8, _Pitting 0.55, _EdgeWear 0.3, _Scratches 0.2, _Grime 0.4, _Dust 0.3, _Pattern 1, _PlateSize 0.75, _RivetSize 0.018.
- **Diamond Tread Walkway** — Worn tread bars polished bright, rust and grime in the valleys. _PaintCover 0, _MetalColor #7C8085, _MetalRoughness 0.45, _RustAmount 0.42, _RustScale 1.7, _EdgeRust 0.5, _UpRust 0.7, _Streaks 0.1, _Pitting 0.45, _EdgeWear 0.95, _Scratches 0.5, _Grime 0.6, _Dust 0.4, _Pattern 3, _PlateSize 0.6, _Relief 1.2.
- **Railway Iron** — Dark rusted rail steel, bright worn running surfaces, heavy pitting. _PaintCover 0, _MetalColor #6D7073, _MetalRoughness 0.36, _RustAmount 0.72, _RustScale 1.5, _RustDark #38200F, _EdgeRust 0.45, _UpRust 0.3, _Streaks 0.25, _Pitting 0.85, _EdgeWear 0.95, _Scratches 0.65, _Grime 0.55, _Dust 0.3, _Grain 0.7.
- **Farm Machinery Red** — Tractor red faded and flaking, oily grime, dust caked on top. _PaintColor #8C2F1D, _PaintCover 0.7, _PaintRoughness 0.52, _PaintFade 0.55, _Flaking 0.8, _RustAmount 0.52, _RustScale 1.3, _EdgeRust 0.8, _UpRust 0.5, _Streaks 0.45, _Pitting 0.6, _EdgeWear 0.6, _Scratches 0.5, _Grime 0.65, _Dust 0.55, _Grain 0.55.
- **Blue Barrel Drum** — Blue drum paint over panel seams, rust rings and streak bleed. _PaintColor #274B73, _PaintCover 0.8, _PaintRoughness 0.48, _PaintFade 0.4, _Flaking 0.65, _RustAmount 0.48, _RustScale 1.2, _EdgeRust 0.85, _UpRust 0.7, _Streaks 0.7, _Pitting 0.55, _EdgeWear 0.5, _Scratches 0.45, _Grime 0.45, _Dust 0.3, _Pattern 4, _PlateSize 0.45.
- **Forge / Burnt Iron** — Black forge scale, ash-white salt, deep pits, almost no bright metal. _PaintCover 0, _MetalColor #33302E, _MetalRoughness 0.72, _RustAmount 0.58, _RustScale 1.9, _RustDark #2C1A0E, _RustBright #7A4520, _EdgeRust 0.6, _UpRust 0.5, _Streaks 0.15, _Pitting 0.95, _EdgeWear 0.2, _Scratches 0.15, _Grime 0.7, _Dust 0.4, _Salt 0.3, _Grain 0.9, _Relief 1.3.
- **Seaside Railing** — White paint, salt crust, heavy edge rust and streaks — coastal railings. _PaintColor #CFD2CC, _PaintCover 0.74, _PaintRoughness 0.55, _PaintFade 0.5, _Flaking 0.75, _RustAmount 0.62, _RustScale 1.4, _EdgeRust 0.9, _UpRust 0.55, _Streaks 0.9, _Pitting 0.7, _EdgeWear 0.35, _Scratches 0.3, _Grime 0.4, _Dust 0.2, _Salt 0.7.
- **Bronze Polished** — Warm polished bronze, mirror-ish high spots, faint tarnish only in recesses. _PaintCover 0, _MetalColor #B0793F, _MetalRoughness 0.16, _RustAmount 0.08, _RustScale 1.1, _RustDark #3A2C16, _RustBright #6F7D4A, _EdgeRust 0.15, _UpRust 0.2, _Streaks 0.05, _Pitting 0.08, _EdgeWear 0.7, _Scratches 0.2, _Grime 0.1, _Dust 0.12, _Grain 0.15, _Relief 0.7.
- **Gold Tarnished** — Dulled, browned gold with tarnish in the recesses, rubbed bright on edges. _PaintCover 0, _MetalColor #B08D3E, _MetalRoughness 0.38, _RustAmount 0.38, _RustScale 1.2, _RustDark #4A3418, _RustBright #7D5F2A, _EdgeRust 0.35, _UpRust 0.4, _Streaks 0.15, _Pitting 0.2, _EdgeWear 0.85, _Scratches 0.25, _Grime 0.35, _Dust 0.2, _Salt 0.05, _Grain 0.25.
- **Gold Polished** — Bright polished gold, low roughness, near-mirror reflections, minimal tarnish. _PaintCover 0, _MetalColor #C9A227, _MetalRoughness 0.12, _RustAmount 0.04, _RustScale 1.2, _RustDark #4A3418, _RustBright #7D5F2A, _EdgeRust 0.1, _UpRust 0.1, _Streaks 0.03, _Pitting 0.04, _EdgeWear 0.6, _Scratches 0.18, _Grime 0.06, _Dust 0.1, _Grain 0.12, _Relief 0.65.
- **Silver Tarnished** — Black-grey silver tarnish pooling in recesses, polished bright where handled. _PaintCover 0, _MetalColor #B9BCBE, _MetalRoughness 0.35, _RustAmount 0.55, _RustScale 1.3, _RustDark #1C1C1E, _RustBright #5A5A5E, _EdgeRust 0.4, _UpRust 0.45, _Streaks 0.2, _Pitting 0.15, _EdgeWear 0.9, _Scratches 0.3, _Grime 0.3, _Dust 0.18, _Salt 0.1, _Grain 0.2.
- **Silver Polished** — Bright polished silver, lowest roughness in the set, faint handling marks. _PaintCover 0, _MetalColor #D7D9DB, _MetalRoughness 0.08, _RustAmount 0.03, _RustScale 1.3, _RustDark #1C1C1E, _RustBright #5A5A5E, _EdgeRust 0.08, _UpRust 0.08, _Streaks 0.03, _Pitting 0.03, _EdgeWear 0.5, _Scratches 0.22, _Grime 0.05, _Dust 0.08, _Grain 0.1, _Relief 0.6.

## Route — upload check (numbering restarts)
- [ ] 1. Creator SDK > Builder. Sign in if uploading (Sign in
  opens altvr.app/link). Drop your scene in, pick/create the
  world (Private by default), press **Re-check**. Clear
  **Materials** (empty slots, Built-in/pink shaders), **VR
  shaders** (eye pass-through), **Reflection probes** (realtime
  flagged; Probe Blending/Box Projection), **Scene size** and
  **Android textures** items before building.
- [ ] 2. Read the scene stats against the budgets below (~1M
  triangles / 1024 MB textures warnings). Procedural metal is
  one forward draw per renderer material slot/submesh
  (+ shadow draw if Cast Shadows
  On) and zero texture memory; baked pieces add their texture
  set. Fragment coverage, not draw count, is the procedural
  cost.
- [ ] 3. **Analyze bundle** (Android) for download size. Keep
  `asset.world` under **300 MB** until the 1 GiB vs 300 MB docs
  conflict resolves (see budgets).
- [ ] 4. **Build & upload** signed in (Build alone does not
  upload unless Upload after building is ticked; Upload all can
  send a stale existing `asset.world` — build first). Wait out
  the ~5-minute scene cache before judging a re-upload.
- [ ] 5. Join the world on standalone Quest. First look:
  metalwork in **both eyes** (one eye only = stereo macro
  problem, report it), not pink, edge bloom on finials/bevels,
  streaks vertical, sun shadow landing on pieces, polished metal
  reflecting (probe baked).
- [ ] 6. Frame check at the worst view: most metalwork filling
  both eyes, grazing angle along plate/corrugation, heaviest
  rust on. If it judders, first knobs in Cost / limits, in
  order, then re-upload.
- [ ] 7. Check the Windows/desktop build too if you publish for
  it: same materials; Forward there keeps lamp response (Forward+
  additional lights are not looped); screen-space shadows (if
  your Windows renderer enables them) fall back to unshadowed
  metal — stated, not a bug to chase in the material.

## Standalone Quest budgets (official docs, checked 16 Dec 2026)
- Scene warnings (not hard caps): **~1,000,000 triangles** and
  **~1,024 MB texture memory** for the whole space. Procedural
  metal adds **0 MB** for all 23 sets; baked sets are what add up
  (~4–7.5 MB per 2K albedo+normal+mask ASTC set with mips,
  estimate; Height extra). No checklist
  measures fragment coverage — that is the procedural cost.
- Android textures **≤2048 px, compressed** (uncompressed
  ≥1024 px warned). Bite only on your baked sets: bake at 1024
  unless a hero piece needs 2048.
- **Strip Unused Variants** ticked; **Probe Blending** and
  **Box Projection** on in URP assets including Android.
- Quest rendering: Forward, **at most 4 extra lights per
  object** beyond the main directional (looped in Forward),
  **only the main directional casts shadows**, hard shadows, one
  cascade, 1024 px shadow map. Realtime reflection probes do not
  update on Quest.
- File sizes: `asset.world` **300 MB plan** (Publishing docs say
  1 GiB, Troubleshooting says 300 MB — unresolved conflict, plan
  to the lower figure), `index.html`/script **10 MB** each, other
  web files **50 MB** each.
- **No official draw-call limit found** in the docs searched.
  Each material slot/submesh is a separate draw; SRP Batcher
  (CBUFFER layout) can reduce bind cost but does not merge draws.

## Performance — gated options and cost findings

Target: SideQuest Creator SDK 4.0.46, Unity 6000.3.21f1, URP
17.4.0, standalone Quest assumed explicitly. No frame-time gain
is claimed; counts below are shader invocations, not measured
frame times. If an earlier build is used as a baseline, compare
the same scene, view, materials and headset conditions; a
difference in counts alone does not prove a frame-time
difference.

### Gated options — no separate Performance property
**There is no new Performance property and no custom keyword
gate.** The cheaper options are the existing labelled material
controls below. They are **uniform branches**: the value is
saved in the material, the same shader variant runs, and the
branch skips the named work when the threshold is met. That
differs from a keyword variant, which would compile separate
shader variants and store a keyword state. The Inspector labels
and preview controls use the same names and defaults; changing
a gate changes the look as stated.
- **POM steps** (`_POMSteps`, default 8, on): steps <=0.5 skips
  the whole POM march. Look change: seams/rivets/corrugation
  lose parallax occlusion; derivative Relief remains. POM also
  skips when faded depth is <=0.0004 m or the maximum offset is
  <=0.5 mm.
- **Pitting** (default 0.55, on): <=0.01 skips the 3x3
  jittered-cell pit mask (18 hash per plane). Look change: pits
  and their darkening/roughness/height effect disappear.
- **Scratches** (default 0.3, on): <=0.01 skips scratch
  evaluation (up to 8 hash per plane; macro noise may still run
  for anti-repeat/grime/dust). Look change: bright scratch lines
  disappear.
- **Salt / white corrosion** (default 0, off): <=0.01 skips its
  fbm2 (8 hash per plane). Raising it adds white corrosion and
  the noise cost.
- **Paint coverage 0** skips paint fbm (12 hash per plane; chip
  noise still runs for rust colour), **Grain 0** skips grain
  noise (4 hash), **Streaks 0** skips streak noise (4 hash per
  fragment), and **Relief 0** skips derivative normal
  perturbation. Each removes its visible layer/effect.
- **UV instead of triplanar** and **bake-down** are route
  choices, not toggles: UV evaluates one plane; baking replaces
  procedural shading with textures and loses live smart
  masks/POM as described in Route C.

What actually costs, in order:

1. **Procedural noise per plane.** One `evalPlane` was ~82 hash
   at defaults before the scratch early-out (macro fbm 12, rust
   fbm 12 + fine fbm2 8, paint fbm 12 + chip fbm2 8, pitting
   3x3 jittered cells 18, scratches fbm2 8, grain vnoise 4;
   salt fbm2 8 gated off at default; plate/tread tone adds 1
   hash).
   Zero texture taps — the cost is fragment maths x screen
   coverage x both eyes, plus overdraw where metalwork overlaps.
2. **Triplanar multiplies it.** Each contributing axis is a full
   plane evaluation; an axis is skipped when
   `pow(abs(normal component), Blend sharpness) < 0.004`
   (component below about 0.40 at sharpness 6). On the
   pre-early-out count, two axes are ~164 hash and three ~246.
   UV is one plane. Curved/diagonal pieces near camera are the
   expensive case.
3. **POM march.** Once, on the dominant plane, gated by steps
   <=0.5, faded depth <=0.0004 m, or maximum offset <=0.5 mm.
   Each step is a `heightField` (pattern + fbm rust crust, ~12
   hash, plus plate/tread tone hash where applicable); the
   current 8-step worst case is about 9 evaluations before the
   colour stack.
4. **Pattern detail.** Plate + rivets pays four centre distances
   per plane only near the rivet inset lines (interiors
   early-out); diamond tread a hash + rotation; corrugated a
   sine.
   Edge wear / streaks / cavity are masks inside the plane
   evaluation (streak vnoise 4 hash once per fragment, curvature
   from `fwidth` of the normal — no extra noise).
5. **Normal / PBR / probe.** Derivative relief (`ddx`/`ddy`, no
   extra plane evaluations), main-light shadow sampling through
   URP, a reflection-probe sample unless roughness is exactly
   1, SampleSH ambient unless metallic is exactly 1, and per
   additional
   Forward light (Quest max 4/object) a diffuse + specular
   evaluation. Metallic is honoured in that maths; polished
   presets live by the probe sample.
6. **Passes.** Opaque (RenderType Opaque, Queue Geometry, no
   Blend statement, Cull Back, ZWrite On, forward ZTest default
   LEqual, fog in UniversalForward only): one UniversalForward
   draw per renderer material slot/submesh, plus ShadowCaster
   when casting and DepthOnly where URP requests depth; no
   DepthNormals and `FallBack Off`. No Scene Color / Scene
   Depth read, no GrabPass and no Stencil block. Stereo macros
   are present in all three passes; both-eyes rendering remains
   unverified in headset.
7. **Editor GUI / bake are not runtime cost.** The preset GUI and
   bake window are Editor-only C# and do not run in published
   worlds. `_Preset` is read by the GUI, not the shader;
   `_BakeMode` / `_BakePeriod` must return to 0 after baking.

Exact-zero / early-out / reuse optimisations in the shader,
output-identical for valid inputs:

- Scratch breaks `fbm2` (8 hash/plane) skipped where the scratch
  line mask is exactly 0 — most pixels, so that noise usually
  does not run. The ~82-hash figure above is the count before
  this early-out.
- POM reuses the previous step's height for the interpolation
  endpoint instead of re-evaluating `heightField` there: one
  fewer ~12-hash evaluation per march that takes a step (8-step
  worst case ~9 evaluations, ~108 hash, was ~10 / ~120).
- Triplanar AA footprints from one componentwise `fwidth(wp)`
  instead of three `fwidth` calls; identical values.
- Per-light `f0` / shininess / diffuse hoisted out of the light
  loop (identical expressions, computed once); back-facing
  lights early-out where `saturate(dot(n, l))` is exactly 0.
- SampleSH skipped at metallic exactly 1 and the probe sample
  skipped at roughness exactly 1, where their terms are
  multiplied by exactly 0.
- Exact-zero noise gates: macro fbm when anti-repeat, grime and
  dust are 0 and scratches are <=0.01; paint fbm at Paint
  coverage
  <= 0 (mask provably 0 there); grain at Grain 0; streak vnoise
  at Streaks 0 or exactly up/down faces; POM crust fbm at Rust
  amount 0; derivative relief at Relief 0 (returns the normal;
  the old code was undefined only for degenerate fragments).
- Rivet centre distances skipped where the distance to the
  nearest inset line proves rivet and halo are both exactly 0
  (plate interiors).

Not applied, deliberately: no half precision added and no
precision blanket-converted (existing precision preserved,
including `half4` output and float material maths); no existing
control keyword-converted, so saved materials keep the same 42
properties and no new keyword state is introduced. **No new
Performance property was added** because the gated options
above already exist as labelled Inspector/preview controls.
Fewer fbm octaves, pitting cells 2x2, or a keyword variant per
pattern would change the look or variant count and are not
included.

## Cost / limits (stated plainly)
Opaque, one forward draw per renderer material slot/submesh
(+ shadow draw if Cast Shadows On), **zero texture taps**, metal screen coverage ×
fragment maths in both eyes. One plane evaluation **~82
hash/pixel at defaults** (macro fbm 12, rust fbm 12 + fine fbm2 8,
paint fbm 12 + chip fbm2 8, pitting 3×3 jittered cells 18,
scratches fbm2 8, grain vnoise 4; vnoise = 4 hash, fbm = 12,
fbm2 = 8; salt fbm2 8 gated off at default, pattern tone +1 hash
on plate/tread; count before the scratch early-out — the
scratch breaks fbm2 usually skips where the line mask is 0,
see Performance above). UV = one plane ~82. Triplanar pays per blended
axis (axis skipped when
pow(abs(normal component), Blend sharpness) < 0.004): two axes
**~164**, three **~246** on that count
— curved/diagonal pieces near camera are the expensive case, UV
hero pieces the cheap one. POM march once on the dominant plane,
gated (steps <=0.5 / faded depth <=0.0004 m / maximum offset
<=0.5 mm skips it); default 8 steps worst case **~9 height evaluations ≈ 108
hash** (fbm rust crust per step) before the colour stack, at
grazing angles within fade distance — POM is not cheap here, dial
it first. Pitting and Scratches at <=0.01 gate their noise off (up to
~26 hash/plane before the scratch early-out). Plus
reflection-probe and main-light shadow sampling through URP,
and per additional light a diffuse+specular
evaluation (Quest max 4). Invocation counts, not measured frame
times. First knobs if Quest frame time suffers, in order: **POM
steps down then 0** (raise Relief), Pitting/Scratches/Salt to
**<=0.01** on background pieces, UV instead of triplanar on hero
pieces, sharpness up, **bake distant sheet/plate** (Route C),
smaller metal coverage. Limits: static-only triplanar (moving =
UV), no lightmap/APV sample, one SH ambient per renderer, Cull
Back undersides, relief/POM shading-only (silhouettes do not
move), no displacement/tessellation, ~200 m from origin,
`_BakeMode`/`_BakePeriod` must stay 0 in worlds, curvature mask
needs bevels/curves to graduate (razor edges = thin line).

## Separate pieces (not in this shader)
- Rain/wetness animation, snow settling, day/night tint changes
  are separate Altspace JS / Visual Scripting work, not included
  and unverified here. No runtime scripts; C# does not run in
  published worlds (Editor preset/bake scripts excepted).
- Baked lightmaps, APV, decals and SSAO do not land on the
  procedural material (no lightmap sample, no DepthNormals pass).
  Bake a piece to textures (Route C) if you need them.
- Mirrors, scene cameras and browsers redraw the world; metal
  cost multiplies there. Few, small, disable when nobody near.

## Deviations from VRChat version (stated plainly)
- **Material feature set carried over:** 23 sets, five patterns
  and 42 properties. The URP lighting model is not identical
  to Built-in Standard, and one lighting-scope change below
  (lightmaps) is stated plainly.
- Pipeline: Built-in surface shader (`#pragma surface surf
  Standard vertex:vert`, target 3.0) → hand-written URP HLSL
  (target 3.5, Core.hlsl + Lighting.hlsl), CBUFFER UnityPerMaterial
  (all 42 properties in Properties order, `_Preset`/`_BakeMode`/
  `_BakePeriod` included; the GUI reads `_Preset`, the bake
  window writes the bake pair, and the shader reads only the
  bake pair),
  half4 output, material maths/constants carried over, with
  exact-zero early-outs that do not change valid-input output.
  Tags are RenderType Opaque, Queue Geometry and
  RenderPipeline=UniversalPipeline; LOD 300; Cull Back /
  ZWrite On; no Blend statement; UniversalForward +
  ShadowCaster + DepthOnly passes; FallBack Off; no
  DepthNormals; scene fog via MixFog in UniversalForward only. Bake modes output unlit channels directly instead of
  via surface Emission (same channel maths). CustomEditor renamed
  `RustedMetalShaderGUI` → `RustedMetalAltspaceShaderGUI`, bake
  window `RustedMetalBakeWindow` →
  `RustedMetalAltspaceBakeWindow`, menu `Quest > Bake Rusted
  Metal` → `Altspace > Bake Rusted Metal`, so both versions
  coexist; preset/bake logic and values carried over.
  Baked-set guidance updated
  Standard → URP Lit with mask repack (above).
- Lighting equivalents: Standard PBS (metallic/smoothness =
  1 − roughness/occlusion) → explicit diffuse+specular (F0 0.04
  dielectric, albedo-tinted and diffuse-scaled when metallic) for
  main directional with shadow (GetMainLight(shadowCoord),
  _MAIN_LIGHT_SHADOWS/_CASCADE, no _SCREEN variant) + additional
  Forward lights (no lamp shadows; Windows Forward+ not looped)
  + SampleSH ambient + GlossyEnvironmentReflection probe
  (occlusion on indirect). Shadow receiving/casting preserved.
  **Lightmap/APV sampling is not carried over** — SH ambient per
  renderer only. Probe/ambient magnitude may differ slightly —
  retune scene ambient/probe, not a drastic change. Polished
  gold/silver are the sensitive case: check them against the
  baked probe first.
- Unity 6/URP performance features are documented above (SRP
  Batcher CBUFFER, half4, [loop], probe atlas variants,
  explicit shadow/depth passes, instancing).
- Instructions: Altspace Setup/Builder/budgets replace VRChat
  guidance; no Udon; events rerouted to JS/Visual Scripting as
  unverified separate pieces. Route/preset values are listed
  in the routes and Preset values sections.
- The 42 properties, 23 presets, five patterns, smart masks,
  gating thresholds, POM gates and bake channels/period are as
  listed in this README.

## Verification status (honest)
Code-level checks: 42 shader properties, 23 preset value sets,
gated thresholds, three passes (UniversalForward, ShadowCaster,
DepthOnly), stereo macros in every pass, and no Scene
Color/Scene Depth/GrabPass/Stencil code. **NOT verified:**
Unity 6000.3.21f1 shader compile, Editor GUI/bake-window
compile and bake run, Altspace Builder upload validation,
in-Altspace look (incl. probe reflections, shadow landing,
lamp response), both-eyes stereo and Quest frame time.

## First test checklist / likely errors
- [ ] 1. Console clean on import; material preview shows green
  peeling paint, not pink/flat colour. Pink = Built-in file,
  wrong pipeline, or shader error — report the first Console line.
- [ ] 2. Preset PBR Set dropdown present and switching sets
  changes paint/metal/rust/pattern; projection, blend
  sharpness, UV scale, rotation, seed and POM untouched by
  preset switches; Custom leaves values unchanged. No dropdown
  = Editor folder not inside Assets.
  **Altspace > Bake Rusted Metal** menu present.
- [ ] 3. Metalwork in both eyes on Quest; pattern does not swim
  when you move your head. One eye only = stereo problem.
- [ ] 4. Feature size from the ground: plate 0.6 m, rivets 16 mm,
  corrugation 76 mm pitch against a doorway. Too big/small
  everywhere = mesh not metre scale or Pattern scale changed.
- [ ] 5. Smart masks read correctly: finials/bars/bevels weather
  hardest, tank/sphere gently, flats cleanest; streaks vertical
  on every face; dust only on tops, grime underneath.
- [ ] 6. Patterns: rivets seated in plate corners, corrugation
  troughs collect rust, tread bars bright, panel seams rusted.
  Pattern on wrong piece = duplicate not assigned (Route B).
- [ ] 7. Relief/POM: at a grazing angle seams/rivets/troughs
  occlude; head-on flat is correct. Swimming at grazing = POM
  depth down first, then steps.
- [ ] 8. Paint/rust layers: paint flakes to metal, rust bursts
  through, scratches cut bright, salt white where set. Pitting/Scratches/Salt at <=0.01 are gated off;
  Salt/Wet defaults are 0. Seed change per piece visibly re-rolls rust.
- [ ] 9. Sun shadow lands on pieces and metal casts onto
  walls/ground. No shadow = Receive/Cast Shadows off, light
  shadows off, or Windows screen-space shadows fallback.
- [ ] 10. Lamp test: point/spot lights the metal in Forward
  (Quest max 4 extra/object, no lamp shadows). Dark under lamps
  on Windows = Forward+ (switch to Forward).
- [ ] 11. Polished gold/silver/copper reflect the probe, not
  black plastic; worn edges bright. Flat/black = no baked
  reflection probe or probe Type not Baked. Rebake (Route D).
- [ ] 12. Moving piece test if any: UV duplicate sticks, no
  swimming. Swimming = still triplanar (Route C step 1).
- [ ] 13. Bake test: assign a material copy in Altspace > Bake
  Rusted Metal, Texture size 1024, Plates across 2, press Bake
  tileable PBR set — four named PNGs in
  Assets/RustedMetalBakes, tiling report sane, assigned
  material restored (`_BakeMode`/`_BakePeriod` 0 and
  UV/Pattern/Rotation restored, piece not flat channels).
  Check the URP Lit tile seam (especially Pitting above 0.01
  and plate/tread tone), normal orientation and colour space;
  placed-object smart masks are not expected in the bake.
- [ ] 14. Worst-view frame check in headset (upload check step
  6): grazing plate/corrugation, heaviest rust, both eyes.
  Judder = POM steps down/0, layers off on background, bake
  distant sheet — in that order. Builder checklist clean:
  Materials, VR shaders, Reflection probes, Scene size, Android
  textures.
- [ ] 15. Windows build checked if published: not pink,
  reflections, lamp response in Forward and shadows as expected
  there (screen-space shadow fallback noted in upload check
  step 7).

## References
- AltspaceVR Creator SDK 4.0.46 / Unity 6000.3.21f1 / URP
  17.4.0, official docs checked 16 Dec 2026: altvr.app Creator
  docs + SideQuestVR/CreatorSDK GitHub Docs
  (installation/builder/publishing/rendering/performance).
  Additional-light loop pattern: Unity URP manual, "Render
  additional lights in a shader in URP" (Forward path; Forward+
  LIGHT_LOOP deliberately not used — Quest is Forward).
- Technique: derivative curvature smart masks, up-facing pooling,
  gravity streaks, cavity masks, triplanar/UV projection,
  derivative-bump relief, gated POM, uniform-gated weathering,
  procedural preset PBR sets at zero texture memory, tileable
  Editor bake with snapped noise frequencies. No third-party code
  copied.
