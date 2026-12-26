# Quest Shaders and Asset Library

A library of shaders for standalone Quest world building — VRChat first, AltspaceVR
editions alongside — each with a live preview page, full setup instructions and a
downloadable Unity package with a ready-made material.

**The main objective of this project is to make world builders' lives easier.**

## Screenshots

| | | |
|---|---|---|
| ![Birds](assets/thumb-birds.jpg) | ![Dry Stone Wall](assets/thumb-dry-stone-wall.jpg) | ![Storm Sky](assets/thumb-storm.jpg) |
| Birds | Dry Stone Wall | Storm Sky |
| ![Water](assets/thumb-water.jpg) | ![Wood Planks & Beams](assets/thumb-wood.jpg) | ![Wallpaper](assets/thumb-wallpaper.jpg) |
| Water | Wood Planks & Beams | Wallpaper |

## What's here

| Folder | What it is |
|---|---|
| `index.html` | The splash screen — the front door of the library |
| `quest-shaders/` | The main library page: every shader card, counted and categorised |
| `shaders/<name>/` | One folder per VRChat shader: preview page (`index.html`) + its files (`assets/`) |
| `altspace/<name>/` | The AltspaceVR edition of a shader, where one exists |
| `quest-3d-assets/` | The 3D assets companion page |

50 VRChat shaders are live, 33 of them also built for AltspaceVR. Birds is the
newest addition; God Rays (the light-shaft shader) is in `shaders/god-rays-shader/`.

## Running it

Open `index.html`, or serve the folder with any static host — every link is
local, so the whole library browses offline exactly as it does online.
On GitHub Pages the same structure is the site.

## Targets

- **VRChat:** Unity 2022.3.22f1, Built-in Render Pipeline, VRChat Worlds SDK 3.10.6, standalone Quest 3
- **AltspaceVR:** Unity 6000.3.21f1, URP 17.4.0, standalone Quest

## Note on this copy

This repository is the complete library: text layer exported from the
Muse-hosted library on 25 December 2026, and all binary files (texture sets,
Unity download packages, audio) pushed from the owner's PC on 26 December
2026 (commit `6b519a4`). The GitHub Pages site serves this same tree.
Leather & Upholstery (#47) was added on 26 December 2026 at the owner's instruction — page, textures and Unity package are in `shaders/leather-upholstery-shader/`. (Its Muse-hosted sharing is still blocked by an image check; that affects only the Muse copy, not this repo.)

## Working on this repo

**Read [`HANDOVER.md`](HANDOVER.md) first.** It carries the project rules,
the packaging standard, what is parked or deleted, the known open faults and
the build queue — everything an incoming developer or agent needs to
continue the work without breaking the owner's requirements.
