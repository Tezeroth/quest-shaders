# Quest Shaders and Asset Library

A library of shaders for standalone Quest world building — VRChat first, AltspaceVR
editions alongside — each with a live preview page, full setup instructions and a
downloadable Unity package with a ready-made material.

**The main objective of this project is to make world builders' lives easier.**

## What's here

| Folder | What it is |
|---|---|
| `index.html` | The splash screen — the front door of the library |
| `quest-shaders/` | The main library page: every shader card, counted and categorised |
| `shaders/<name>/` | One folder per VRChat shader: preview page (`index.html`) + its files (`assets/`) |
| `altspace/<name>/` | The AltspaceVR edition of a shader, where one exists |
| `quest-3d-assets/` | The 3D assets companion page |

49 VRChat shaders are live, 33 of them also built for AltspaceVR. Birds is the
newest addition; God Rays (the light-shaft shader) is in `shaders/god-rays-shader/`.

## Running it

Open `index.html`, or serve the folder with any static host — every link is
local, so the whole library browses offline exactly as it does online.
On GitHub Pages the same structure is the site.

## Targets

- **VRChat:** Unity 2022.3.22f1, Built-in Render Pipeline, VRChat Worlds SDK 3.10.6, standalone Quest 3
- **AltspaceVR:** Unity 6000.3.21f1, URP 17.4.0, standalone Quest

## Note on this copy

This repository was exported from the Muse-hosted library on 25 December 2026.
The pages' code and text are complete; the large binary files (texture sets and
Unity download packages) are carried in the full export archive held by the
owner and are pushed to this repo from a full git client, because the
connector used for the initial upload can only transfer text files.
Leather & Upholstery is not included yet — its page is finished but its
sharing is blocked by an image check, and the owner has not cleared it.
