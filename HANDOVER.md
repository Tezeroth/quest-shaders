# HANDOVER — read this first

This file is written for the next agent (DeepSeek via Cline) picking up this
project, and for Tara (the Muse agent who built most of it) when she resumes
on 30 December 2026. Everything needed to continue without breaking the
owner's rules is here. If this file and your instincts disagree, this file wins.

**Owner:** Terence Honeyford (GitHub: Tezeroth). He is the only person who
passes or fails work. His live check on a Galaxy A52 phone and a Quest 3
outranks any screenshot, audit or reasoning you produce.

**Objective, in the owner's words:** "The main objective of this project is
to make world builders' lives easier." Judge every decision against that.

## What this is

A library of shaders for standalone Quest world building. Every shader has:
a live preview page, plain setup instructions for world builders, and a
downloadable Unity package with a ready-made material. Mission: 50 shaders
each for VRChat, then AltspaceVR, then WebXR/A-Frame — in that order.

## Targets (do not drift)

- **VRChat:** Unity 2022.3.22f1, Built-in Render Pipeline, VRChat Worlds
  SDK 3.10.6, standalone Quest 3. (Call it "Unity", never "Unity 6".)
- **AltspaceVR:** Unity 6000.3.21f1, URP 17.4.0, standalone Quest.
- The browser preview is only a window onto the Quest shader. Anything the
  preview does that Unity on standalone Quest cannot do is a false promise —
  if an effect cannot run on Quest, it does not belong in this library.

## Repo map

| Path | What it is |
|---|---|
| `index.html` | Splash screen, the front door |
| `quest-shaders/` | Main library page — every shader card, counted and categorised |
| `shaders/<name>/` | One VRChat shader: `index.html` preview page + `assets/` (textures, Unity zip) |
| `altspace/<name>/` | AltspaceVR edition of a shader, where one exists |
| `quest-3d-assets/` | 3D assets companion page |
| `README.md` | Public index of the library |

State at handover (26 Dec 2026): **50 VRChat shaders live, 33 AltspaceVR
editions in this repo.** Catalogue numbers run 1–52; #41 and #46 were deleted
(see below), #47 is Leather (added 26 Dec 2026, see below), #52 is Birds, the newest.

## How a shader page is built

- Self-contained `index.html`: live WebGL preview, controls placed next to
  the preview (never a wall of controls at the bottom), presets as dropdowns.
- Preview performance caps for phones: DPR ≤ 1.5, textures ≤ 1024, aniso ≤ 4.
  The full-strength shader lives in the Unity package, not the preview.
- GPU release rule (already applied library-wide, keep it in new pages):
  stop the render loop when the page is hidden, `loseContext` on `pagehide`,
  restore on `pageshow`. Without it, visited pages pile up on the GPU and
  the main page starts to chug.
- Instructions on the page: Quick Setup first, numbered steps each with a
  tick/checkbox, prerequisites stated once, every route (material / manual)
  restarts at Step 1. Foolproof, never patronising.

## Packaging standard (every download, no exceptions)

- A **ready-made Unity material** (`.mat`, pre-wired, opens on the approved
  default look) is the primary route. The manual shader + textures route is
  kept as the alternative.
- Texture `.meta` files ship with stable GUIDs and Quest import settings
  baked in (ASTC overrides, correct sRGB flags, mip rules, Crunch off).
- Packed maps use the Mochie layout: R = AO, G = Roughness,
  B = metallic (reserved, black), A = Height. Albedo and Normal ship separate.
- PBR texture sets must tile seamlessly — verify 2×2 tiling before use.
- Normal maps over heavy parallax/POM. POM does run on standalone Quest;
  it is a budget choice, not a capability wall.

## Rules that are not negotiable

1. **One job at a time.** Never run parallel workstreams. Research in depth
   BEFORE building. Understand the page layout and parameters before touching.
2. **Page copy is for world builders (customers) only.** Never put fix
   histories, root-cause stories, verification status, diagnosis notes or
   build stamps on a page. That belongs in your report to the owner, not the
   page. (This rule exists because it was broken and the owner was furious.)
3. **Licence: All Rights Reserved** (see `LICENSE`). Check the licence of any
   third-party material before reuse — the owner sells these. Material Maker
   material is example/source only unless its licence permits reuse.
4. **Never drop quality to reduce file size.** Lazy-load instead.
5. **Ask the owner before sharing/syncing any page anywhere.** A build report
   is not permission to publish.
6. Voronoi only extremely subtle. No blind half-precision conversions.
   Photoreal bar for everything except toon/hologram styles.

## Never rebuild these (deleted by the owner)

- Glass & Frosted Window (#41), Sci-fi Panel (#46), Underwater Bubbles.
- The old procedural-texture Wood and Mud approaches — wood and ground
  materials here are **baked PBR sets**; procedural fields are only a
  generator for baking, never the shipped product.

## Parked (leave alone until the owner un-parks them)

- Heat Distortion (#50): his A/B decision is open — A: remove from the
  library until a real Quest GrabPass test passes; B: stays, with the fake
  shimmer deleted and an "unproven on Quest" label. The fake shimmer version
  is rejected either way.
- Ice snow-patch tiling (needs Quest evidence), Lava's Quest look,
  Ground Fog fisheye, Terracotta pitch-black preview, Modular Road
  integration (never destroy the original Asphalt page; snapshot and owner
  review first).
- Leather & Upholstery (#47): **added to this repo on 26 Dec 2026 at the
  owner's order** — page, textures and Unity package are in
  `shaders/leather-upholstery-shader/`, carded on the main page and live on
  the splash. Its Muse-hosted sharing is still blocked by an image check;
  that affects only the Muse copy, not this repo.

## Known open faults

- **God Rays** (`shaders/god-rays-shader/`): the current build (real 3D
  light shafts) has **not passed the owner's eye**, and its page copy still
  contains build stamps / fix text that break rule 2 above — clean the copy
  before any sync, and treat the shader itself as unapproved.
- **Birds** (`shaders/birds-shader/`): the product passed; the dressed
  showcase-scene final pass has **not had the owner's verdict** yet.
- Unity compile, VRChat upload and Quest frame times are unverified for the
  whole library — only the owner can test those. Never claim otherwise.

## Queue (in order, after this handover)

1. **Planet** — research first, reference pictures presented to the owner
   BEFORE building. Globe sliders: islands, oceans, snow caps/poles,
   Mars/Jupiter/invented presets, wispy clouds. Must look right at real
   slider values, not just in a hero screenshot.
2. **Neon typed-text signs.**
3. **Emissive CRT-over-image.**
4. AltspaceVR ports continue only after the VRChat set is sorted.
5. WebXR/A-Frame editions after AltspaceVR.

## Working agreement for whoever is holding this

- Commit small, with messages that say what changed and why. Push to `main`.
- Update the "State at handover" paragraph and the fault list in this file
  as things change — Tara resumes on 30 Dec 2026 and will pick up from this
  file plus the commit history. Work that is not committed and pushed does
  not exist to her.
- If a step fails the owner's visual check: revert or park it, say so
  plainly, and move to the next thing in the queue. Do not stack new work
  behind an unverified step.
