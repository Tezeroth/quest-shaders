Plaster & Painted Wall — VRChat Quest (Shader #44)
Unity 2022.3.22f1 / Built-in Render Pipeline / VRChat Worlds SDK 3.10.6 / standalone Quest 3
Shader name in Unity: Quest -> Plaster & Painted Wall

TEXTURES INCLUDED (6 PBR sets, 1024x1024, seamlessly tiling)
Each set = Albedo (JPG) + Normal (PNG, OpenGL/Y+) + ORM (PNG: R=AO, G=Roughness, B=Metallic=0)
  painted_*  Painted plaster in good condition (the base set)
  bare_*     Bare unpainted plaster
  cracked_*  Hairline crack network over painted plaster
  peeling_*  Peeling paint, bare plaster showing beneath, curled edges in the normal map
  damp_*     Damp-stained plaster (darker, lower roughness in the damp patches)
  scuffed_*  Scuffs, rub marks and dirt over painted plaster

IMPORT SETTINGS (do this for every texture)
  Normal maps (*_normal): Texture Type = Normal map, sRGB OFF.
  ORM maps (*_orm): Texture Type = Default, sRGB OFF (linear data).
  Albedo (*_albedo): Texture Type = Default, sRGB ON.
  All: Wrap Mode = Repeat, Android override Max Size 1024, Compression = ASTC 6x6 (albedo/ORM) / ASTC 5x5 or 6x6 (normal).

MATERIAL SETUP
  1. Create a material, set shader to Quest -> Plaster & Painted Wall.
  2. Assign painted_* to Painted Albedo / Painted Normal / Painted ORM.
  3. Assign the other five sets to their named slots.
  4. Leave any layer you do not use at Amount 0 — its textures are not sampled at 0.
  5. Drag the material onto your wall/object. Triplanar is ON by default (no UVs needed).

PRESET VALUES (match the web page presets)
  Fresh Painted:      Bare 0, Crack 0.05, Peel 0, Damp 0, Scuff 0.05, Paint #E9E5DB, Roughness Scale 1.0
  Bare Lime Plaster:  Bare 1, Crack 0.15, Peel 0, Damp 0, Scuff 0.1, Plaster #B0A492
  Old Cottage:        Bare 0.15, Crack 0.45, Peel 0.25, Damp 0.2, Scuff 0.35, Paint #E4DCC8
  Peeling Hallway:    Bare 0, Crack 0.3, Peel 0.85, Damp 0.15, Scuff 0.4, Paint #DDE3DA
  Damp Corner:        Bare 0.1, Crack 0.25, Peel 0.3, Damp 0.9, Scuff 0.3, Paint #E7E2D4
  Scuffed Corridor:   Bare 0, Crack 0.15, Peel 0.1, Damp 0, Scuff 0.9, Paint #E9E5DB

BAKE-DOWN
  Use the web page Bake tool to bake the current blend to one set (albedo/normal/ORM PNGs),
  import those three files instead, assign them to the Painted slots, set every Amount to 0
  except keep mapping the same, or use Unity Standard with the baked maps for the cheapest route.
  Baked = one set sampled (cheapest, fixed look). Procedural blend = 1-6 sets sampled (flexible, live).

Unity compile and Quest frame time are unverified — check the Console on import and profile in headset.

REFERENCE CHECK (Material Maker library, checked 2026-12-18)
  The library's "Spackled wall" by pixelpoops (material id 697, Material Maker 1.3,
  May 2023) was used as a visual quality reference only — the standard for what a
  baked plaster set should look like: heavy trowel/spackle relief that stays readable
  in the normal map under raking light. The sets here were checked against that bar. Material Maker's own code is MIT and its bundled assets CC0,
  but library uploads carry a per-asset licence chosen by the uploader (CC0, CC-BY or
  CC-BY-SA); that asset's individual licence could not be confirmed from its page,
  so NO file from it is included or reused in this download.
