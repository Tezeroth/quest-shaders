DRY STONE WALL - PBR SET, MOCHIE-LAYOUT CHANNEL PACKING
Unity 2022.3.22f1, Built-in Render Pipeline, VRChat Worlds SDK 3.10.6
Standalone Quest 3 target. (This is NOT a URP shader.)

CONTENTS (11 files - keep them together in one folder)
  DryStoneWall.mat          READY-MADE MATERIAL - pre-wired, opens on
                            the approved look (see below)
  DryStoneWall.mat.meta     the material's Unity ID file
  DryStoneWall.shader       the material shader (Tara -> Dry Stone Wall)
  DryStoneWall.shader.meta  the shader's Unity ID file
  DryStone_Albedo.png       1024 x 1024 - colour map (sRGB)
  DryStone_Albedo.png.meta  import settings + Unity ID for the albedo
  DryStone_Normal.png       1024 x 1024 - tangent-space normal, OpenGL +Y
  DryStone_Normal.png.meta  import settings + Unity ID for the normal
  DryStone_PackedMap.png    1024 x 1024 - packed data map (layout below)
  DryStone_PackedMap.png.meta  import settings + Unity ID for the pack
  README.txt                this file

READY-MADE MATERIAL - THE FAST ROUTE
  1. Unzip this package INTO your project's Assets folder (or drag the
     whole unzipped folder into Assets). KEEP ALL 11 FILES TOGETHER in
     one folder - the .mat and .meta files find each other by the GUIDs
     listed below, and the Quest import settings travel inside the
     texture .meta files, so there is nothing to set by hand.
  2. Drag the DryStoneWall material onto any welded, subdivided mesh.
     Done - the shader and all three textures are already assigned.
  The material opens on the APPROVED LOOK:
     Mapping          Triplanar (_Mapping = 2)
     Triplanar space  World (_TriplanarSpace = 0)
     Tiling scale     0.5 (one tile covers 4.0 m x 4.0 m)
     Normal strength  0.5
     Height relief    0.012 m (_HeightStrength - the preview's 0.1)
     Roughness scale  1 (the packed map as supplied)
     Albedo colour    white (1, 1, 1) - the stone exactly as supplied
     Displacement     OFF (the shader default) - the bump half of the
                      relief is active on any mesh; tick _DisplacementOn
                      for true vertex displacement on a subdivided mesh.
  Authored to the Unity 2022.3.22f1 file format. This package has NOT
  been imported into Unity by the publisher - your first import is the
  check. If Unity reports a missing shader or texture reference, the
  files were separated from each other: put all 11 back in one folder
  (the .meta files must sit beside the files they describe) and the
  references resolve again. Do not delete the .meta files - they carry
  both the GUID links and the Quest import settings below.

ASSET GUIDS (stable - the .mat references the textures and shader by
these IDs, and each .meta carries the same ID)
  DryStoneWall.shader       8e5a01ae91e74e379ac68dcee1627fe6
  DryStone_Albedo.png       5219e34e1e524cd5a713a87d4e0e6645
  DryStone_Normal.png       b8e5953ef3a0405ab8743eef366d6dbf
  DryStone_PackedMap.png    6b06e58a77094c90ba8dff78ba55e475
  DryStoneWall.mat          0f87e69759f845d4a381de0e716b5056

One tile covers 2.0 m x 2.0 m of wall face and tiles seamlessly on both
axes. The albedo and normal maps ship exactly as supplied. The three
greyscale data maps (AO, roughness, height) are packed into ONE texture
using Mochie's Pack Textures layout (docs.mochie.ca) - the same layout
Mochie Standard / Standard Mobile read in their Packed workflow:

  PACKED MAP CHANNELS - DryStone_PackedMap.png (RGBA, 8-bit per channel)
    R  Ambient Occlusion
    G  Roughness (NOT inverted - roughness stays roughness; the shader
       reads roughness and derives smoothness itself)
    B  Metallic - solid black (0). Metalness is a pinned constant 0 in
       this shader (stone is a dielectric). The channel is reserved to
       keep the Mochie layout and is NOT read by the shader.
    A  Height (displacement + bump)

  The packed texture looks psychedelic when opened in an image viewer.
  That is correct - it is data, not a picture. Do not colour-correct it,
  do not save it as JPEG, and do not set it to Normal Map type.

IMPORT SETTINGS - QUEST / ANDROID
  These settings are ALREADY BAKED INTO the texture .meta files in
  this package - importing the package as-is applies them for you.
  They are listed here so you can check them in the Inspector, and for
  the manual route below (select each texture in Unity, set the
  Default tab values, then open the Android tab, tick the platform
  override, set the Android values, Apply).

  DryStone_Albedo:
    Texture Type            Default
    sRGB (Color Texture)    TICKED (ON)
    Wrap Mode               Repeat
    Android: Max Size 1024, Format ASTC 6x6, Compressor Quality Best
    Mipmaps ON, Mip Filter Box, Filtering Trilinear, Aniso Level 4
    Crunch OFF
  DryStone_Normal:
    Texture Type            Normal Map (Create from Grayscale OFF)
    sRGB                    unticked (forced off by Normal Map type)
    Wrap Mode               Repeat
    Android: Max Size 1024, Format ASTC 4x4, Compressor Quality Best
      (ASTC 6x6 is the accepted fallback if memory is tight - the
      normal map is the most angle-sensitive map, so 4x4 is preferred)
    Mipmaps ON, Filtering Trilinear, Aniso Level 4
    Crunch OFF
  DryStone_PackedMap:
    Texture Type            Default - NEVER Normal Map type
    sRGB (Color Texture)    UNTICKED (OFF - this is data, not colour;
                            ticking sRGB corrupts the values)
    Alpha Is Transparency   OFF (alpha here is height data, not opacity)
    Wrap Mode               Repeat
    Android: Max Size 1024, Format ASTC 6x6, Compressor Quality Best
    Mipmaps ON - REQUIRED: the vertex shader samples this texture for
      displacement, and the packed texture is fragment-sampled too, so
      it must keep its mip chain. Mip Filter Box, Filtering Trilinear,
      Aniso Level 2
    Crunch OFF

  Crunch is OFF on every texture: VRChat bundles are already
  compressed, ASTC does not support Crunch, and Crunch never reduces
  in-headset memory anyway - it only ever affected download size.

MANUAL SETUP (the alternative - only if you are not using the
ready-made material, e.g. you imported the files without their .meta
files and Unity generated fresh IDs)
  1. Create a Material (right-click in Assets -> Create -> Material).
  2. Set its shader to:  Tara -> Dry Stone Wall
  3. Assign the three textures:
       _Albedo     <- DryStone_Albedo
       _Normal     <- DryStone_Normal
       _PackedMap  <- DryStone_PackedMap
     (The shader's slots are _Albedo and _Normal; the ready-made
     material also fills the conventional _MainTex / _BumpMap names
     with the same textures.)
  4. Apply the IMPORT SETTINGS above by hand.
  5. Drag the material onto your wall mesh.

PROPERTIES
  The values in brackets are the SHADER defaults - what a fresh manual
  material starts from. The ready-made material ships set to the
  approved look listed at the top of this file instead.
  _AlbedoColour   Tint multiplied over the albedo. Default (1, 1, 1)
                  shows the stone exactly as supplied. Lower a channel
                  to cool or darken the stone; one material per look,
                  all sharing the same three textures.
  _Mapping        UV / WorldPlanar / Triplanar. [Shader default
                  WorldPlanar; the ready-made material ships Triplanar.]
                  WorldPlanar projects the set from world space on each
                  face's dominant axis, so low-poly sculpts and long
                  wall runs need no UV unwrapping. UV uses the mesh's
                  own UVs - in Unity the UV route follows your mesh's
                  UV layout exactly. (The browser preview first corrects
                  its demo box's raw 0-1 face UVs by each face's true
                  metre extents, so its UV route shows the same stone
                  size as World Planar; a mesh UV'd at real-world
                  scale - one tile per 2.0 m - matches the preview.)
                  Triplanar blends all three projections for wall ends,
                  curves and rockwork, at about 3x the texture samples.
                  On Quest, World Planar is the cheaper route (1x
                  fetches) - prefer it there; Triplanar costs 3x.
  _TriplanarSpace Only used when _Mapping is Triplanar. World (default)
                  projects the set from world space: the pattern stays
                  fixed to the world while the mesh turns under it - use
                  for static world geometry. Object projects from the
                  mesh's own local coordinates: the pattern is fixed to
                  the wall and rotates with it - use for walls that move
                  or rotate as one piece. The browser preview's Triplanar
                  space toggle and Rotate Wall control demonstrate the
                  difference.
  _TilingScale    Range 0.3 to 3. [Shader default 1; ready-made
                  material 0.5.] 1 = one tile every 2.0 m x 2.0 m;
                  0.5 = one tile every 4.0 m x 4.0 m; 0.3 = one tile
                  every 6.7 m x 6.7 m (bigger stones). Higher packs the
                  courses smaller. The map resolution never changes -
                  only how much wall one tile covers.
  _NormalStrength Scales the normal map. Range 0 to 3. [Shader default
                  1.8; ready-made material 0.5.] 1 = as authored,
                  0 = flat.
  _RoughnessScale Multiplies the packed roughness (channel G). Range
                  0 to 2, default 1 = the map as supplied.
  _HeightStrength Height relief in METRES. Range 0 to 0.12. [Shader
                  default 0.042 (= the browser preview's Height Relief
                  0.35); ready-made material 0.012 (= the preview's
                  0.1).] The preview slider x 0.12 m is this value. It
                  drives the bump half of the relief - height-gradient
                  detail added to the normal - on any mesh, and sets
                  the displacement depth when _DisplacementOn is
                  ticked. 0 = flat. There is NO parallax in this shader:
                  relief is displacement + bump, exactly as in the
                  browser preview.
  _DisplacementOn Off by default (and off in the ready-made material).
                  When ticked, the height map (packed alpha, sampled in
                  the vertex stage with tex2Dlod at mip 0) displaces
                  the mesh's vertices along their normals by
                  (height - 0.5) x _HeightStrength metres, sampled in
                  the same mapping space as the other maps, on all
                  three routes. Displacement only moves vertices that
                  exist: IT NEEDS A SUBDIVIDED MESH (segments every few
                  centimetres, like the preview's wall). On an
                  unsubdivided box or plane only the bump half shows.
                  Note: displacement quality is bounded by mesh vertex
                  density, not texture resolution, and on the Triplanar
                  route the vertex stage cannot perfectly reproduce the
                  fragment blend weights - expect possible mismatch at
                  blend bands; the UV and World Planar routes are exact.

COST (Quest, at the import settings above)
  Textures fetched per fragment: 3 (albedo, normal, packed) instead of
  5 unpacked; Triplanar fetches 9 instead of 15. (The bump gradient
  takes two extra taps of the SAME packed texture per projection.)
  Resident texture memory in a build, with mipmaps: ~2.5 MB packed
  (albedo 0.59 MB at ASTC 6x6 + normal 1.33 MB at ASTC 4x4 + packed
  0.59 MB at ASTC 6x6), versus ~3.7 MB for the same maps unpacked at
  the same block sizes.
  For scale: VRChat's Quest/Android world cap is 100 MB for the built,
  compressed bundle - this set is a negligible slice of it. The PNG
  sizes in this zip do NOT decide in-headset memory; the Android/ASTC
  import settings above do, because Unity converts every texture on
  import and only the converted textures enter a build.

NOTES
  - Corners and joins: build each wall as one continuous WELDED mesh
    (shared corner vertices, smooth averaged normals) so displacement
    moves both faces together and corners stay shut. Where two wall
    sections must meet, overlap them slightly - about 1 cm, offset so
    the overlapping faces are never exactly coplanar (coplanar faces
    z-fight).
  - The browser preview renders the five original maps (the unpacked
    masters this packed file was made from) with the same channel
    semantics, and its height relief is the same mechanism as here:
    displacement (its wall mesh is segmented every ~5 cm) plus bump,
    at the same metre scale, on all three mapping routes. Packing is a
    delivery optimisation for the Unity package only - it changes no
    value the shader reads: AO, roughness and height arrive in the
    packed channels exactly as the separate maps carried them (the
    height drops from its source to 8 bits per channel in the pack,
    which is the same precision Mochie's own packer produces).
  - Over very long walls the stone ARRANGEMENT repeats every 2 m - that
    is geometry in the texture, not a seam. Break very long runs with a
    pier, a step, or a second mesh at a different _TilingScale.
  - If displacement from the packed alpha ever terraces visibly in a
    headset test, the escape hatch is a dedicated height texture (the
    unpacked master) sampled separately - kept out of this package
    because on ASTC the alpha channel costs no extra bytes at the
    same block size.
  - This set has NOT been compiled in Unity, uploaded to VRChat, or
    frame-timed on a Quest 3 by the publisher. Standalone Quest 3 is
    the target it was costed against.
