Textured Grass Ground Shader — VRChat Quest
============================================

Target: VRChat only. Unity 2022.3.22f1, Built-in Render Pipeline,
VRChat Worlds SDK 3.10.6, standalone Quest.
Not Unity 6, not URP. These files are not interchangeable with any
future AltspaceVR version.

Unity compile, VRChat upload, Quest frame time and visual check are
unverified. Test in Unity and on a standalone Quest before relying
on it.

Files
-----
TexturedGrassGroundQuest.shader   Shader "Quest/Textured Grass Ground"
GrassGround_Albedo_1K.png         1024x1024 tileable grass albedo
GrassGround_Normal_1K.png         1024x1024 tileable normal map
GrassGround_HeightRoughAO_1K.png  1024x1024 packed map (see below)

Texture provenance: all three textures were generated procedurally
for this shader (drawn blade detail over periodic noise, height
converted to a normal map). They are original, tileable on both axes,
and not taken from any texture library or photo.

Packed map channels (this is NOT an ORM map):
  R = Height (used by parallax occlusion and dirt placement)
  G = Roughness (higher = more matte)
  B = Ambient occlusion (darkening inside the detail)
Metalness is always 0; grass and soil are not metal.

Import settings in Unity
------------------------
Albedo:        Texture Type Default, sRGB ON, Wrap Mode Repeat,
               Generate Mip Maps ON.
Normal:        Texture Type Normal map, sRGB OFF (Unity sets this for
               you when you pick Normal map), Wrap Mode Repeat,
               Generate Mip Maps ON.
HeightRoughAO: Texture Type Default, sRGB OFF, Wrap Mode Repeat,
               Generate Mip Maps ON.
All three:     Android tab, tick Override for Android, Format ASTC
               6x6 (a good balance; 4x4 for best quality, 8x8 to
               save memory), Max Size 1024, then Apply. Optional:
               Aniso Level 4 helps grazing-angle ground if the
               project Quality setting Anisotropic Textures is
               Per Texture; it costs some texture bandwidth.

Quick apply
-----------
1. Drag the shader and the three textures into your Unity project
   (for example Assets/QuestShaders/TexturedGrassGround/).
2. Set the import settings above, click Apply on each texture.
3. Right-click in the Project window: Create > Material. Name it
   TexturedGrassGround.
4. Select the material. At the top of the Inspector set Shader to
   Quest/Textured Grass Ground.
5. Drag each texture into its slot: Albedo, Normal, Packed
   Height/Rough/AO.
6. Drag the material onto your ground plane or ground mesh. For a
   Unity Terrain object instead, select the Terrain, open the gear/
   settings tab and set Material to this material (Custom).
7. Set Tile size: 3 means one texture tile covers 3 x 3 metres.
   Start at 3; 2 for close-up detail, 4-6 for large fields.
8. Pick a preset from the values table on the web page, or adjust
   the patch, dry and dirt controls to taste. Normal strength
   defaults to 1.5 (range 0-2), raised so the normal-map relief
   reads clearly; an existing material keeps its saved value, so
   set Normal strength to 1.5 by hand if updating one.
9. Optional: put blade grass (Grass & Foliage Wind) over the top.
   This ground is the textured base under the blades: it is opaque,
   writes depth, and its colour patches sit under the blade tint, so
   the two do not fight. Match the cloud settings (below) so the
   cloud shadows line up.
10. Upload as normal: VRChat SDK Control Panel > Builder > Build &
    Publish for Android (Quest).

Cloud shadows
-------------
Moving soft cloud shadows are built into this shader. There is no
second object, pass or material to add. To pair with Grass & Foliage
Wind blade grass, set that material's Cloud source to Procedural
(not Texture) and set the same values on both materials. At the
defaults those values are:
  Cloud scale 0.035, Cloud drift speed 1.6, Cloud shadow darkness
  0.45, Cloud coverage 0.5, and Cloud drift direction here equal to
  the blade shader's Wind direction (default 35 degrees). Keep Cloud
  edge softness at 0.18, the blade shader's fixed edge width. Both
  shaders then use the same hash, noise and formula, so the shadow
  factor and drift match. One limit: the blade shader evaluates the
  shadow per vertex and this shader per pixel, so shadow edges on
  blades are only as sharp as the blade geometry. Note each player's
  clock drives the drift, so players do not see clouds in the same
  place.

Cost notes (plain)
------------------
No frame-time measurement exists yet; the counts below are read from
the code, not measured on a Quest, and no gain is claimed.
Triplanar samples each of the three textures three times (top and
two sides) = 9 texture taps per pixel, plus 1 anti-repeat albedo
tap on the top projection, plus parallax occlusion: an initial
height sample and up to one more per step (12 steps by default, top
projection only, fading with distance and slope, sampled at full
resolution). Worst case at defaults is
therefore up to 23 taps per pixel in the forward pass, before any
additional pixel lights repeat the surface work. Procedural noise
at defaults totals 72 hash evaluations per pixel: grass zones 24,
dry 12, dirt 20, anti-repeat blend 8, cloud shadows 8.
The expensive extras are behind toggles that compile the code out
completely when off:
  Parallax occlusion (POM): lower POM steps or turn it off on large
    grounds.
  Anti-repeat blend: one extra albedo sample on the top face.
  Cloud shadows: procedural noise, no texture sample.
Exact-zero early-outs (optimisation, 2026-12-17): setting
Patch colour strength to 0, Dry amount or Dirt amount below 0.001
(where the existing step(0.001, amount) in each mask already forced
that mask to exactly zero), Cloud shadow darkness to 0, or
Anti-repeat amount to 0 now skips that feature's noise/sample work
entirely. The output is identical
to before in those states; at the defaults none of these trigger.
Performance toggle (opt-in, OFF by default): "Performance skip near
zero triplanar axes" (_PerfSkipAxes) does not sample a projection
axis whose blend weight is under 0.002 and renormalises the rest.
On flat ground that skips both side projections (6 of the 9
triplanar taps). It is a tiny blend change, not identical output,
so check slopes and banks in Unity and on the Quest before keeping
it on. If updating from an earlier version of this shader, its 33
non-texture properties keep their names and ranges, and their
defaults except Normal strength, raised from 1 to 1.5; the
Performance toggle is the only added property. No half precision is
declared in this shader file's own maths, and none was added;
Unity's generated Standard lighting code is outside the file.

Presets (Inspector values; the web page sliders only change the
preview, they do not change these files). Start from the shader
defaults (reset the material if it has been changed), then set the
values listed; anything not listed stays at its default, including
Normal strength 1.5 in every preset. Colours are hex for the Unity
colour picker.
---------------------------------------------------------------
Lush Meadow (default): Tile 3, Grass A #7da65a B #9cbd66
  C #527f47, Patch strength 0.65, scale 0.08, contrast 0.55,
  blend 0.18, Dry #b3a05e amount 0.25, Dirt #6e5638 amount 0.30,
  Cloud darkness 0.45, coverage 0.5.
Dry Summer: Grass A #a8b86a B #cfd284 C #7d9a58, Patch strength
  0.7, scale 0.07, Dry amount 0.55, scale 0.12, Dirt amount 0.35,
  Cloud darkness 0.35, coverage 0.4.
Worn Ground: Tile 2.5, Grass A #8aa863 B #a9bc72 C #5f8a54, Patch
  strength 0.6, scale 0.10, contrast 0.65, Dry amount 0.35, Dirt
  amount 0.55, scale 0.10, height bias 0.65, Cloud darkness 0.45.
Deep Woodland: Grass A #6f9a58 B #8fae62 C #466e42, Patch
  strength 0.75, scale 0.05, contrast 0.6, Dry amount 0.15, Dirt
  amount 0.40, scale 0.05, Cloud darkness 0.55, coverage 0.6.
Spring Bright: Grass A #a5c474 B #c8dc8a C #7cab66, Patch
  strength 0.6, scale 0.09, contrast 0.4, Dry amount 0.10, Dirt
  amount 0.15, Cloud darkness 0.4, coverage 0.45.
Overcast: Grass A #87a868 B #a4bc76 C #5c8556, Patch strength
  0.5, scale 0.08, Dry amount 0.2, Dirt amount 0.3, Cloud
  darkness 0.6, coverage 0.75, speed 1.0.
