WALLPAPER — QUEST PBR SHADER FOR VRCHAT WORLDS
Unity 2022.3.22f1 · Built-in Render Pipeline · VRChat Worlds SDK 3.10.6 · standalone Quest 3
Shader menu name in Unity: Quest → Wallpaper PBR

DOWNLOAD IN TWO PARTS — WHICH PART HOLDS WHICH PATTERNS
The download is split into two zips so each file stays a manageable size.
The shader file (WallpaperQuest.shader) and this README are IDENTICAL in
both parts, and both parts include the shared macro.png ageing map.
  Part 1 — Classics & Heritage (Wallpaper_Patterns_Part1.zip), 14 sets:
    regency, fine, tartan, chevron, damask, embossed, flock, brocade,
    paisley, grasscloth, plain, linen, deco, trellis
  Part 2 — Geometric, World & Nature (Wallpaper_Patterns_Part2.zip), 16 sets:
    quatrefoil, polka, harlequin, honeycomb, greekkey, moorish, moroccan,
    seigaiha, atomic, backrooms, floral, vine, botanical, bamboo, nouveau,
    peacock
Most builders need only ONE part: in Unity a world only carries the sets
your materials actually use (about 1.5-1.8 MB per set on Quest), so download
the part that holds your patterns. Want all thirty sets? Download both
parts, unzip both, and merge the two textures folders into one Assets
folder — the file names never clash and the shader is the same file.

WHAT THIS IS
A hand-written Built-in RP surface shader plus THIRTY baked PBR wallpaper sets.
Each set is three 1024×1024 seamlessly tiling textures:
  *_albedo.png  PALETTE MAP (data, not a colour photo): R = ground areas,
                G = motif areas, B = accent / foil-line areas. The shader builds
                the colour as R×Ground Colour + G×Motif Colour + B×Accent Colour,
                so every set recolours cleanly without touching the normal or ORM maps.
                The three tint colours are how you make your own colourways — each
                pattern ships with ONE default colourway (its best look, listed below),
                and the web page's Colour Scheme dropdown holds twelve shared schemes
                that can sit on any pattern (they set tints + Foil only).
  *_normal.png  Tangent-space normal map, OpenGL Y+ (Unity convention). Every set's
                normal map also carries baked paper micro-detail: pore pits and
                fibre streaks at real paper scale, so the surface reads as textured
                paper at close range, not a flat print.
  *_orm.png     R = ambient occlusion (relief AO), G = roughness, B = metallic mask.
                Roughness is a real map on every set, including fine pore-scale and
                patchy variation, so sheen is uneven under grazing light the way real
                paper is — never one flat matte value. Foil lives ONLY in the metallic
                mask (pinstripes, damask crest lines, deco arcs, peacock rings) — never
                make the whole material metallic; under baked VRChat lighting a fully
                metallic wall has nothing to reflect and goes black.
  macro.png     One shared ageing map (R = stain, G = fade, B = grime), sampled on a
                ~4 m period so ageing never repeats with the pattern. Assign it to
                every wallpaper material.

All thirty sets are original procedural work made for this product (vector-drawn
motifs, parametric stripes, checks and weave). No third-party texture files are
included, so there is no licence restriction on using them in a world you sell.

SETS AND TRUE TILE SIZES (set Tile Size (cm) to these)
  regency     Regency Stripe           106 cm tile (53 cm stripe period, gold pinstripes are foil)
  fine        Fine Stripe / Ticking    53 cm tile
  damask      Classic Damask           106 cm tile (half-drop lattice baked into the tile)
  embossed    Embossed Paintable       106 cm tile (anaglypta-style; the normal map is the product)
  flock       Flock Damask             106 cm tile (motif roughness ~1.0 — light-swallowing velvet)
  grasscloth  Grasscloth Plain         106 cm tile (horizontal woven strands; the plain companion)
  plain       Paper / Plaster Plain    106 cm tile (tintable plain; also the aged under-layer look)
  deco        Art Deco Scallop         53 cm tile (overlapping fan arcs; inner arc is foil)
  trellis     Geometric Trellis        106 cm tile (diamond lattice, 26.5 cm diamonds)
  quatrefoil  Quatrefoil               106 cm tile (Moroccan quatrefoil lattice)
  floral      Floral Sprig             106 cm tile (original trailing sprig, half-drop)
  polka       Polka Spot               53 cm tile (spots on a 13 cm staggered grid)
  tartan      Tartan Check             106 cm tile (one full check per tile, woven)
  backrooms   Backrooms Yellow         53 cm tile (retro motif columns + pinstripes; run it aged)
  chevron     Chevron                  53 cm tile (zigzag bands with a fine accent line)
  moorish     Moorish Star             106 cm tile (eight-point star lattice)
  vine        Vine Trail               106 cm tile (climbing leaf vine with tendrils and berries)
  greekkey    Greek Key                53 cm tile (spiral meander columns)
  harlequin   Harlequin Diamond        106 cm tile (alternating motif/accent diamonds)
  botanical   Botanical Leaf           106 cm tile (scattered large leaves + berry dots)
  bamboo      Bamboo                   53 cm tile (stalks, node rings and long leaves)
  moroccan    Moroccan Tile            106 cm tile (dense small star grid + gap diamonds)
  nouveau     Art Nouveau Flow         106 cm tile (whiplash stem and flower head)
  atomic      Mid-Century Atomic       106 cm tile (starbursts and crescent boomerangs)
  paisley     Paisley                  106 cm tile (original boteh teardrops, alternating direction)
  honeycomb   Honeycomb                53 cm tile (true hexagonal cell lattice)
  seigaiha    Seigaiha Waves           53 cm tile (concentric fan arcs, alternating bands)
  peacock     Peacock Feather          106 cm tile (stylised feather eyes; foil in the outer ring)
  brocade     Brocade                  106 cm tile (dense small quatrefoil, satin motif)
  linen       Linen Weave              106 cm tile (fine plain-weave cloth; the normal map is the point)

IMPORT SETTINGS (do this once, Part 1 of the web page has the tick-by-tick version)
  *_albedo.png : Texture Type = Default, sRGB (Color Texture) = UNTICKED.
                 The palette map is data. Leaving sRGB on corrupts the tint maths.
                 Wrap Mode = Repeat.
  *_normal.png : Texture Type = Normal map. Wrap Mode = Repeat.
  *_orm.png    : Texture Type = Default, sRGB = UNTICKED (linear data). Wrap = Repeat.
  macro.png    : Texture Type = Default, sRGB = UNTICKED. Wrap = Repeat.
  Android tab (Quest): Override for Android ON, Max Size 1024,
                 Format ASTC 6×6 for albedo + normal, ASTC 8×8 is fine for ORM.
  One three-map set at 1024 ASTC 6×6/8×8 with mipmaps ≈ 1.5–1.8 MB of GPU memory.

ROUTES
  UV (default, Triplanar = 0): the correct route for patterned and striped paper.
     Drops stay vertical, stripes stay plumb, half-drop stays aligned.
     UV Scale = the pattern metres your mesh's UV 0–1 spans (a 4 m wall unwrapped
     across 0–1 → UV Scale 4). Costs 5 texture samples per pixel including the
     lightmap and macro map.
  Triplanar (Triplanar = 1): fallback for un-UV'd blockout and merged room shells.
     PLAIN AND EMBOSSED SETS ONLY. On side walls the projection rotates stripes
     and motifs and ghosts at corners — real paper never does that.
     Costs about 11 samples per pixel. Never use it for patterned sets.

PROPERTIES (Inspector order)
  Ground / Motif / Accent Colour — the three palette tints. Set any colours you
     like: this is how you make your own colourways.
  Tile Size (cm) — cm covered by one texture tile. Safe range 0.5×–2× the set's
     true size; non-uniform scale distorts motifs and stripes — don't.
  Normal Strength — 1.2 default. Embossed wants 1.5–2; printed sets 0.8–1.2.
  Roughness Scale — multiplies the ORM roughness channel.
  Foil Intensity — scales the metallic mask. 1 = full foil on the masked lines
     only. Lower it (0.5–0.8) in worlds with no reflection probe.
  Age 0–1 — master ageing: stains, fading and grime from macro.png, plus a
     roughness lift. 0.1–0.2 reads as "lived in"; 0.8+ is the knackered look.
  Stain Strength, Fade — ageing sub-controls.
  Paste Seams 0–1 — a darkened butt seam + slight tint step every 53 cm of wall
     width. The single cheapest "that is actually papered" cue. Default 0.7.
  Bottom Grime 0–1 + Grime Height (m) — dark damp/splash band rising from y = 0.
     Assumes your floor sits at world y = 0.
  Peeling is NOT in this shader, on purpose: a tiling peel repeats every tile and
     reads as a print of peeling. Place torn/peeling decals and curled-flap meshes
     by hand where the damage belongs; use the plain set (or a high Age value)
     behind them as the under-layer.

DEFAULT COLOURWAY PER PATTERN (one per pattern — its best look; the web page
pattern dropdown sets exactly these; unlisted values stay at the defaults:
Normal 1.2, Roughness 1, Stain 1, Fade 0.5, Seams 0.7, Grime 0)
  #  Set         Ground   Motif    Accent   Foil  Age
  1   regency     #6E1F24  #E3D3AC  #D4AF37  1.0   0.10  
  2   fine        #C8CDD2  #7C93A8  #B08D3C  0     0.08  
  3   damask      #4A1420  #7E2434  #D4AF37  1.0   0.10  
  4   embossed    #A8B39A  #A8B39A  #A8B39A  0     0.10  (Normal 1.6)
  5   flock       #232A3D  #7A1220  #232A3D  0     0.12  
  6   grasscloth  #C2B28F  #A08C62  #C2B28F  0     0.15  
  7   plain       #E9E2D0  #D8CFB4  #E9E2D0  0     0.10  
  8   deco        #2B3A42  #D8D2BE  #C9A227  1.0   0.08  
  9   trellis     #EDE8DA  #33523F  #B08D3C  0     0.10  
  10  quatrefoil  #C08552  #F0E3CC  #7A3B26  0     0.12  
  11  floral      #F0EAD8  #71855C  #C26E7E  0     0.08  
  12  polka       #F2EDE2  #B03A3A  #D9B36A  0     0.06  
  13  tartan      #7A2A2E  #2E4038  #D9B36A  0     0.12  
  14  backrooms   #D9B84A  #B8942F  #8F6F1F  0     0.55  (Stain 1.3, Fade 0.7, Grime 0.3)
  15  chevron     #EDE8DA  #40635C  #B08D3C  0     0.08  
  16  moorish     #E3DCC6  #1F4E4E  #B08D3C  0.4   0.10  
  17  vine        #F0EEDF  #5F7A48  #9A4A3A  0     0.10  
  18  greekkey    #EDE6D2  #2A5A8A  #B08D3C  0.2   0.10  
  19  harlequin   #2E2A38  #A03A4A  #3F7A6A  0     0.08  
  20  botanical   #F0F0E2  #3F6A3A  #7A9A4A  0     0.08  
  21  bamboo      #E4DCC0  #7A8A4A  #4A6A35  0     0.10  
  22  moroccan    #EFE9D8  #24507A  #C96A32  0.2   0.12  
  23  nouveau     #E9E2CE  #5A6A8A  #8A4A6A  0     0.10  
  24  atomic      #3A4A4E  #D97A3C  #7AB0A8  0     0.06  
  25  paisley     #5A1F2E  #C96A32  #D9B36A  0.3   0.12  
  26  honeycomb   #F0E3BC  #D9A83C  #8A5A1F  0.3   0.08  
  27  seigaiha    #EDEAE0  #2A4A7A  #7AA0C9  0     0.08  
  28  peacock     #17383E  #2A7A6A  #C9A227  0.6   0.08  
  29  brocade     #6E1F24  #C9A86A  #E3D3AC  0.5   0.12  
  30  linen       #CFC8AE  #A8A184  #8A8262  0     0.12  

SHARED COLOUR SCHEMES (the web page's Colour Scheme dropdown; tints + Foil only,
applied over any pattern — or just set the three tint colours yourself)
  #  Scheme               Ground   Motif    Accent   Foil
  1   Heritage Green       #44543C  #D8D2BE  #C9A227  0.4
  2   Peacock Blue         #1F3A52  #7AB0A8  #D4AF37  0.6
  3   Burgundy & Gold      #4A1420  #7E2434  #D4AF37  1.0
  4   Terracotta & Cream   #B0663F  #F0E3CC  #7A3B26  0
  5   Mustard & Charcoal   #3A3A3E  #D9A83C  #EDE6D4  0
  6   Teal & Brass         #14524E  #9AC4BC  #B08D3C  0.5
  7   Blush & Rose         #E4D0C8  #B06A7A  #8A6D4B  0
  8   Navy & Sky           #232E42  #7C93B8  #C9A227  0.4
  9   Forest & Rust        #2E4038  #A85A32  #D9B36A  0
  10  Cream & Sage         #E9E2D0  #97A48C  #B08D3C  0.2
  11  Charcoal & Silver    #2E2E33  #55555E  #C0C4CC  1.0
  12  Backrooms Yellowed   #D9B84A  #B8942F  #8F6F1F  0

HONEST STATUS
  Unity 2022.3.22f1 compile, VRChat upload and Quest 3 frame time have NOT been
  run on this shader. The cost figures are texture-sample accounting
  (UV route 5 samples/pixel, triplanar ≈ 11), not device measurements.
  Flock has no true velvet sheen lobe in Built-in RP — it is approximated with
  roughness ≈ 1.0 on the motif against a satin ground. Mica/pearlescent sparkle
  is approximated the same way. Check the Console on import and profile in the
  headset with a wallpapered wall filling the view before shipping.
