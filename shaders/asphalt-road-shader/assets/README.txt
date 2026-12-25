Asphalt Road Shader - Quest/AsphaltRoad
Unity 2022.3.22f1, Built-in Render Pipeline (not URP), VRChat Worlds SDK 3.10.6, standalone Quest.

QUEST SETUP - DO IT IN THIS ORDER
0. Check once: Unity 2022.3.22f1, Built-in pipeline (Project Settings > Graphics >
   Scriptable Render Pipeline Settings = None; if a URP asset is assigned, stop -
   this is not drop-in URP). Build target Android. Know your road's width in
   metres, the world X of its centre, and which way it runs.
1. Unzip into Assets/AsphaltRoadQuest/ - that exact folder, so Editor/*.cs sits
   in Assets/AsphaltRoadQuest/Editor/. Wrong folder = no preset picker.
2. Console: no red errors. Fix the import before going further if there are.
3. Create a material (right-click > Create > Material, e.g. Road_Main), set its
   shader to Quest/AsphaltRoad, pick a preset at the top of the Inspector and
   Apply preset. Check: Road Angle = 0, Aggregate Amount = 0.38 (Wet City
   Street) or 0.34 (Fresh Tarmac). Aggregate 0.58+ means an old shader copy.
4. Drag the material onto the road mesh. Leave Projection = World XZ (cheap,
   drag-and-drop, no UVs). Triplanar samples three times - only if sides show.
5. Set Road Width (kerb to kerb, metres) and Road Centre X (world X of centre).
   Road Angle: road along +Z = leave 0; along X = 90; diagonal = turn until the
   centre line runs down the road. Non-zero on a +Z road reads as diagonal.
6. Marking Type + Marking Wear to match the road's age. Tune Aggregate / Cracks /
   Wear / Dirt / Oil / Fade only if needed; anything unwanted set to exactly 0
   (its maths then does not execute; slim export removes the code).
7. Reflection Probe 1-1.5 m above the road near the middle of the stretch,
   Type = Baked, Box Projection on, box over the stretch, then Bake. One per
   lighting area. Rebake after moving lamps/fixtures. Never Realtime on Quest.
8. Build and test on the Quest. Unity compile and Quest frame time are NOT
   verified for this shader - the Console on import and this test are the check.
   If slow, in order: World XZ projection; shrink the rain overlay plane; fewer
   realtime lights / shadows off; unused features to exactly 0; then slim
   export or bake (below), design finished first.

CROSSHATCH - FIXED
The woven crosshatch was three crisp grain layers rotated against each other
plus strong relief. All layer rotation is removed (preview and this shader):
two soft-edged domain-warped grain layers, Relief default 0.55, Aggregate
Amount lowered in every preset (0.32-0.48, Tar & Chip 0.66). Anti-repeat is
domain warp + macro patch variation (tone, density, warmth, roughness over
~16 m and ~3.5 m patches), which displaces the pattern without a direction.
Road Angle defaults to 0 in every preset and is the first control on the web
page; check it first for any diagonal.

RAIN PUDDLES (Quest/RainFloor overlay)
Wet Sheen here is damp darkening only - the road stays matte (roughness floor
0.62, wet target 0.70) and never mirrors; sharp reflections live in the
puddles only. RainFloor is a separate shader, not included in this
package; if using it, lay its plane over the wet area only, exactly 0.015 m
above the road surface (range 0.01-0.02), Rotation 0,0,0. That shader sets
Offset -1,-1 itself. Puddle reflections come from the baked probe in step 7;
flat grey puddles = missing/stale probe. Shimmer = gap under 0.01 m.

KERBS AND THE ROAD EDGE
The shader is the flat road surface only; a kerb is raised geometry with its
own concrete material (preview kerbs: 0.15 m wide x 0.125 m high, viewer
geometry). Run the road mesh right to the kerb face; Road Width = kerb face
to kerb face. Kerb box overlaps the road edge by 0.02 m, pavement overlaps
the kerb back at kerb-top height. Never put the asphalt material on the
kerb - markings/gutter fade on non-up-facing surfaces, but world-projected
grain stretches on the vertical face. Raised kerb geometry does not break
the shader. Dropped kerbs are geometry only. Optional fake if geometry is
impossible: flat 0.15 m concrete strip + Gutter Width darkening - no
silhouette, no step, no shadow line; a real box always looks better.

REFLECTION PROBE / CUBEMAP - FULL SEQUENCE
1. Finish surroundings first; the probe photographs them.
2. Tick Static (at least Reflection Probe Static + Contribute GI) on
   buildings, lamp fixtures, kerbs, scenery. A Baked probe does NOT capture
   objects without Reflection Probe Static - the usual empty-probe cause.
   Lamp heads emissive (above 1); the head reflects, the light does not.
3. GameObject > Light > Reflection Probe. Position 1-1.5 m above the road,
   middle of the stretch, not inside geometry.
4. Type = Baked (never Realtime on Quest). Importance 1, Intensity 1.
5. Box Projection ON. Box Size covers the stretch (X road+pavements,
   Y 4-6 m, Z stretch length); Box Offset centres it (relative to probe).
   One probe per lighting area, boxes overlapping slightly to blend.
6. Capture: Resolution 128 (256 hero street only), HDR on, Near 0.1,
   Far enough to include buildings/sky (100-300 m), Culling Mask Everything.
7. Road MeshRenderer: Reflection Probes = Blend Probes and Skybox (outdoor)
   or Blend Probes (covered). Off = probe ignored. Anchor Override only if
   the mesh centre falls outside the probe box. Same check on rain plane.
8. Bake button in probe Inspector, or Lighting window > Generate Lighting.
9. Check probe preview: street/sky/lamps visible. Black = Static flags or
   Far plane. Inside geometry = probe position.
10. Check road: dry = faint blurred hint only (matte, correct); puddles
    sharp. Flat grey puddles = unbaked probe / renderer Off / box coverage.
11. Realtime spot = pool + moving glint (ForwardAdd, few/short/shadowless);
    baked/mixed = lightmap pool, no glint. Neither updates the probe.
12. REBAKE after any scenery/lamp/skybox change. Stale probe = wrong look.
Custom cubemap alternative: import city-env.jpg, Texture Shape = Cube,
Mapping = Latitude-Longitude, probe Type = Custom, drag into Cubemap slot,
box/position/renderer steps unchanged, rotate probe Y to align buildings.

DRAIN HOLES
Cut Drain Holes = On alpha-clips holes (Across 0=left kerb..1=right, Along in
metres, Repeat Every 0 = single). Hole Width/Length are real metres - default
0.45 x 0.60 m; measure your grid mesh and match it. Grid top 0.01-0.02 m below
the surface over a dark recess. Visual only: colliders do not change, so give
the grid its own collider.

CRACKS
Hairline Cracks = layered branching fissures (main, branches, micro), a few
millimetres wide, dark core, pale worn edge, tapered segments. Ridged-noise
contours - no Voronoi, no cells. 0 = maths does not execute.

ENVIRONMENT IMAGE (city-env.jpg)
Photographic equirectangular cityscape, Potsdamer Platz by Poly Haven, CC0.
The web preview reflects it in the rain puddles only (road stays matte). In
Unity import it (Texture Shape = Cube) as a probe Custom Cubemap, or bake
your own probe so reflections match your world.

BAKE OR PROCEDURAL?
Procedural: no image, no UVs, no texture memory; GPU does the maths each
frame. Best while designing and for repeating/changing roads.
Slim export (Quest > Export Slim Asphalt Road Shader): tick-boxes choose
which features this road keeps; only ticked code is compiled into the slim
shader (ASPHALT_SLIM_NO_* defines exclude the rest), and marking /
projection / holes lock as constants. Values stay editable; locked choices
need a fresh export. Do it last.
Uniform gates vs keywords: the main shader uniform-gates features (amount
0 = branch not executed, code still in the one program) and uses NO feature
keywords - ten keyword features would mean up to 1024 program variants.
The only multi_compile lines are Unity's built-in lighting/fog/instancing
sets. Slim export is how unticked code leaves the program entirely.
Quest viability: opaque, no textures, World XZ = one sample - viable with
baked lighting. Each extra realtime light re-runs the whole surface in
ForwardAdd, so bake lighting and keep realtime lights few/short-range.
Baked (Quest > Bake Asphalt Road): maths done once into Albedo/Normal/Mask,
texture memory spent, runtime = plain Standard. One fixed stretch, wrap
Clamp, does not tile. Metres across bake = your Road Width.

PERFORMANCE (optimisation pass 2026-12-17 - findings first)
Cost drivers at the Wet City Street defaults, counted from the code:
about 48 value-noise evaluations per pixel in ForwardBase (each is 4
hashes), before lighting. Biggest: cracks ~15 (cover + warp + two
fissure layers at Crack Amount 0.12; layers 2 and 4 gate in above
0.30 / 0.50), the always-on base ~10 (two-scale domain warp, macro
patches, tone - paid even with every feature at 0), aggregate ~7,
tyre wear ~4, dirt ~3, paint wear 2, sun fade / oil / gutter / wet
sheen 1 each. Wet sheen is cheap damp darkening; standing puddles
are the separate RainFloor overlay, whose transparent overdraw is
not in this shader. No POM and no normal map: relief is derivative
perturbation of the procedural height. One blurred reflection-probe
cubemap sample and one GGX specular in ForwardBase only. Triplanar
samples the surface 3x. Each extra realtime light re-runs the whole
surface in ForwardAdd. Opaque, one ForwardBase pass (+ ForwardAdd
per extra light, + ShadowCaster); no textures, no scene colour or
depth reads. All maths is float; no half precision was added.
What changed: exact-zero early-outs and reuse only, so the output
is unchanged by construction - crack segments with zero presence
skip their derivative noise, paint wear runs only where paint
exists, the dash pattern is computed only for dash marking types,
aggregate speckle/mid-scale layers skip where their detail fade is
exactly 0, wear/gutter/markings skip where markFade is exactly 0
(side faces, triplanar side samples), zero-weight triplanar
samples, zero-strength relief, and specular/probe/ForwardAdd work
whose factor is exactly 0 (ForwardAdd now skips the whole surface
where attenuation is 0). No property, range, default or preset
changed; the Editor GUI, slim export and bake tools are unchanged.
No new Performance toggles were added: the quality-changing cheaper
routes already exist as opt-ins - feature amounts at exactly 0,
slim export, and bake-down. No frame-time gain is claimed. Unity
compile, editor GUI/bake, VRChat upload and Quest frame time are
NOT verified; the baseline headset test is still pending, so treat
any speed difference as unmeasured until profiled in headset.

PRESETS (manual entry if you skip the Editor GUI) - eight presets

Wet City Street:
  _MarkingType = 4 (Double yellow)
  _MarkingColor = #e8e6df
  _MarkingColor2 = #f2c230
  _MarkingWear = 0.3
  _MarkingWidth = 1
  _RoadWidth = 7.3
  _RoadCentre = 0
  _RoadAngle = 0
  _BaseColor = #202227
  _StoneColor = #5c6066
  _AggregateAmount = 0.38
  _AggregateScale = 85
  _CrackAmount = 0.12
  _CrackScale = 1.6
  _GutterWidth = 0.07
  _ReliefStrength = 0.55
  _Roughness = 0.8
  _Seed = 11
  _TyreWear = 0.5
  _Dirt = 0.3
  _OilStains = 0.35
  _SunFade = 0.1
  _Wetness = 0.85
  _HoleOn = 1 (On — cut holes for grids)
  _HoleAcross = 0.93
  _HoleAlong = 2
  _HoleWidth = 0.45
  _HoleLength = 0.6
  _HoleRepeat = 8
  _Projection = 1 (World XZ (drag-and-drop))
  _UVScale = 8
  _TriplanarSharpness = 6
  _Cull = 2 (Back (one-sided))

Fresh Tarmac Road:
  _MarkingType = 3 (Centre + edges)
  _MarkingColor = #e8e6df
  _MarkingColor2 = #f2c230
  _MarkingWear = 0.08
  _MarkingWidth = 1
  _RoadWidth = 7.3
  _RoadCentre = 0
  _RoadAngle = 0
  _BaseColor = #24262a
  _StoneColor = #6a6e73
  _AggregateAmount = 0.34
  _AggregateScale = 85
  _CrackAmount = 0
  _CrackScale = 1.6
  _GutterWidth = 0.05
  _ReliefStrength = 0.55
  _Roughness = 0.88
  _Seed = 3
  _TyreWear = 0.06
  _Dirt = 0.05
  _OilStains = 0.03
  _SunFade = 0
  _Wetness = 0
  _HoleOn = 0 (Off — solid road)
  _HoleAcross = 0.93
  _HoleAlong = 2
  _HoleWidth = 0.45
  _HoleLength = 0.6
  _HoleRepeat = 8
  _Projection = 1 (World XZ (drag-and-drop))
  _UVScale = 8
  _TriplanarSharpness = 6
  _Cull = 2 (Back (one-sided))

Worn Country Lane:
  _MarkingType = 1 (Centre dashes)
  _MarkingColor = #e8e6df
  _MarkingColor2 = #f2c230
  _MarkingWear = 0.65
  _MarkingWidth = 1
  _RoadWidth = 5.5
  _RoadCentre = 0
  _RoadAngle = 0
  _BaseColor = #3a3b3c
  _StoneColor = #8a8578
  _AggregateAmount = 0.48
  _AggregateScale = 70
  _CrackAmount = 0.3
  _CrackScale = 1.6
  _GutterWidth = 0
  _ReliefStrength = 0.55
  _Roughness = 0.95
  _Seed = 19
  _TyreWear = 0.6
  _Dirt = 0.45
  _OilStains = 0.1
  _SunFade = 0.45
  _Wetness = 0
  _HoleOn = 0 (Off — solid road)
  _HoleAcross = 0.93
  _HoleAlong = 2
  _HoleWidth = 0.45
  _HoleLength = 0.6
  _HoleRepeat = 8
  _Projection = 1 (World XZ (drag-and-drop))
  _UVScale = 8
  _TriplanarSharpness = 6
  _Cull = 2 (Back (one-sided))

Car Park:
  _MarkingType = 5 (Car-park bays)
  _MarkingColor = #e8e6df
  _MarkingColor2 = #f2c230
  _MarkingWear = 0.45
  _MarkingWidth = 1
  _RoadWidth = 10
  _RoadCentre = 0
  _RoadAngle = 0
  _BaseColor = #2c2e31
  _StoneColor = #6a6e73
  _AggregateAmount = 0.38
  _AggregateScale = 85
  _CrackAmount = 0.18
  _CrackScale = 1.6
  _GutterWidth = 0
  _ReliefStrength = 0.55
  _Roughness = 0.88
  _Seed = 23
  _TyreWear = 0.5
  _Dirt = 0.3
  _OilStains = 0.42
  _SunFade = 0.2
  _Wetness = 0
  _HoleOn = 0 (Off — solid road)
  _HoleAcross = 0.93
  _HoleAlong = 2
  _HoleWidth = 0.45
  _HoleLength = 0.6
  _HoleRepeat = 8
  _Projection = 1 (World XZ (drag-and-drop))
  _UVScale = 8
  _TriplanarSharpness = 6
  _Cull = 2 (Back (one-sided))

Back Alley:
  _MarkingType = 0 (None)
  _MarkingColor = #e8e6df
  _MarkingColor2 = #f2c230
  _MarkingWear = 0.15
  _MarkingWidth = 1
  _RoadWidth = 3.6
  _RoadCentre = 0
  _RoadAngle = 0
  _BaseColor = #26241f
  _StoneColor = #5e584c
  _AggregateAmount = 0.4
  _AggregateScale = 85
  _CrackAmount = 0.45
  _CrackScale = 2.2
  _GutterWidth = 0.04
  _ReliefStrength = 0.55
  _Roughness = 0.88
  _Seed = 31
  _TyreWear = 0.35
  _Dirt = 0.8
  _OilStains = 0.4
  _SunFade = 0.2
  _Wetness = 0.35
  _HoleOn = 1 (On — cut holes for grids)
  _HoleAcross = 0.88
  _HoleAlong = 2
  _HoleWidth = 0.45
  _HoleLength = 0.6
  _HoleRepeat = 8
  _Projection = 1 (World XZ (drag-and-drop))
  _UVScale = 8
  _TriplanarSharpness = 6
  _Cull = 2 (Back (one-sided))

Runway / Apron:
  _MarkingType = 7 (Runway)
  _MarkingColor = #e8e6df
  _MarkingColor2 = #f2c230
  _MarkingWear = 0.2
  _MarkingWidth = 1.6
  _RoadWidth = 14
  _RoadCentre = 0
  _RoadAngle = 0
  _BaseColor = #33363a
  _StoneColor = #777c82
  _AggregateAmount = 0.32
  _AggregateScale = 70
  _CrackAmount = 0.08
  _CrackScale = 1.6
  _GutterWidth = 0
  _ReliefStrength = 0.55
  _Roughness = 0.88
  _Seed = 41
  _TyreWear = 0.35
  _Dirt = 0.15
  _OilStains = 0.1
  _SunFade = 0.25
  _Wetness = 0
  _HoleOn = 0 (Off — solid road)
  _HoleAcross = 0.93
  _HoleAlong = 2
  _HoleWidth = 0.45
  _HoleLength = 0.6
  _HoleRepeat = 8
  _Projection = 1 (World XZ (drag-and-drop))
  _UVScale = 8
  _TriplanarSharpness = 6
  _Cull = 2 (Back (one-sided))

Cycle Path:
  _MarkingType = 8 (Cycle lane)
  _MarkingColor = #e8e6df
  _MarkingColor2 = #1e7a4a
  _MarkingWear = 0.25
  _MarkingWidth = 1
  _RoadWidth = 3.5
  _RoadCentre = 0
  _RoadAngle = 0
  _BaseColor = #2e3230
  _StoneColor = #5f7a68
  _AggregateAmount = 0.34
  _AggregateScale = 100
  _CrackAmount = 0.05
  _CrackScale = 1.6
  _GutterWidth = 0
  _ReliefStrength = 0.55
  _Roughness = 0.88
  _Seed = 13
  _TyreWear = 0.25
  _Dirt = 0.2
  _OilStains = 0.02
  _SunFade = 0.15
  _Wetness = 0
  _HoleOn = 0 (Off — solid road)
  _HoleAcross = 0.93
  _HoleAlong = 2
  _HoleWidth = 0.45
  _HoleLength = 0.6
  _HoleRepeat = 8
  _Projection = 1 (World XZ (drag-and-drop))
  _UVScale = 8
  _TriplanarSharpness = 6
  _Cull = 2 (Back (one-sided))

Tar & Chip:
  _MarkingType = 2 (Edge lines)
  _MarkingColor = #e8e6df
  _MarkingColor2 = #f2c230
  _MarkingWear = 0.5
  _MarkingWidth = 1
  _RoadWidth = 6
  _RoadCentre = 0
  _RoadAngle = 0
  _BaseColor = #4b4438
  _StoneColor = #a99a80
  _AggregateAmount = 0.66
  _AggregateScale = 55
  _CrackAmount = 0.05
  _CrackScale = 1.6
  _GutterWidth = 0
  _ReliefStrength = 0.7
  _Roughness = 0.97
  _Seed = 29
  _TyreWear = 0.3
  _Dirt = 0.3
  _OilStains = 0.05
  _SunFade = 0.35
  _Wetness = 0
  _HoleOn = 0 (Off — solid road)
  _HoleAcross = 0.93
  _HoleAlong = 2
  _HoleWidth = 0.45
  _HoleLength = 0.6
  _HoleRepeat = 8
  _Projection = 1 (World XZ (drag-and-drop))
  _UVScale = 8
  _TriplanarSharpness = 6
  _Cull = 2 (Back (one-sided))

Not verified: Unity 2022.3 compile and Quest 3 frame time. Check the Console on
import and profile in headset before shipping.
