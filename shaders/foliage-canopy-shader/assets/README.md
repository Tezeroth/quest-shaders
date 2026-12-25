# Foliage Canopy / Leaves — Quest Shaders library #42

VRChat standalone Quest · Unity **2022.3.22f1** · **Built-in Render Pipeline** · VRChat Worlds SDK **3.10.6**

One custom, stripped-down Built-in **cutout** shader plus cluster-normal-authored card meshes and one shared 1024 atlas. This is Route A from the library's foliage research. It is **not** a URP shader and will not work in a URP project.

## Files

| File | What it is |
|---|---|
| `FoliageCanopy.shader` | The shader. Menu name in Unity: `QuestShaders/Foliage Canopy`. Two passes: ForwardBase + a ShadowCaster twin that runs the identical vertex wind. |
| `CanopyAuthoring.py` | Blender 3.6 LTS helper: applies the Data Transfer cluster normals from your proxy blobs and writes the vertex-colour packing. The manual steps in the guide (Part 2) are the reference route; the script automates them. |
| `README.md` | This file. |

## The five rules that make it work

1. **Normals are authored, not geometric.** Every canopy card vertex carries the normal of a fitted blob around its puff (Blender Data Transfer from a proxy sphere/ellipsoid, one blob per puff). Runtime cost: zero. Without this step the canopy lights like a pile of playing cards.
2. **Vertex colours are a fixed packing.** R = branch sway weight, G = leaf flutter weight, B = per-card random phase, A = interior AO (1 at the crown rim → ~0.65 at the centre). The shader reads nothing else for wind or AO.
3. **Cutout, never blend.** Queue = AlphaTest, depth write on, `Cull Off` with back-face normal flip. Atlas import: **Mip Maps Preserve Coverage ON** and **Alpha Test Reference Value = `_Cutoff` (0.5)** — the two must match or distant crowns erode. `AlphaToMask` ships **Off**; enable it only after the on-device MSAA check in Part 5 of the guide.
4. **One material for every species.** Species differ by atlas region and the instanced tint, never by material clones (each clone is draw calls). Per-instance hue variation is a hash of object position in the shader — free, and identical across LODs so nothing changes colour at a LOD swap.
5. **Shadows: off at runtime on Quest, on for the bake.** Canopy `Cast Shadows = Off` in the Quest build; include the canopy as a caster when baking lightmaps, then turn casting off. Grounding comes from the bake + light probes + the interior AO. One or two hero trees may cast from LOD1 only, if the world already pays for one real-time directional shadow map — profile it first.

## Quick facts

- Fragment cost: **1 texture fetch**, ~15–25 half ALU. Vertex: a few `sin()` per vertex for wind. No normal map on Quest, no per-pixel extra lights, no fragment noise.
- Wind and translucency are gated by the uniform toggles `_WIND_ON` / `_TRANSLUCENCY_ON` — no shader keywords, no variant explosion.
- Wind direction/gust is the global uniform `_GlobalWindDir` (xyz direction, w gust), set once by one UdonBehaviour via `Shader.SetGlobalVector`. Unset, it falls back to direction (1, 0, 0.35), gust 1.
- Season is the material property `_Season` (0–1) lerping `_SeasonTintA` → `_SeasonTintB` on the one shared material; drive it from the same UdonBehaviour.
- LOD: LOD0 full cards → LOD1 ~40–50 % of cards scaled ×1.15 → LOD2 crossed-quad cluster cards → crossed-quad whole-tree billboard tier only for genuinely distant trees. Many garden-scale worlds never need the billboard tier.
- Budgets (VRChat's published Android guidance): ~250,000 triangles for the whole world, ≤ 100 MB compressed, textures ≤ 1024, lighting baked, GPU Instancing on.

## Honest limits

- **Not yet verified on device.** Unity compilation, VRChat SDK upload, Quest frame time and both-eyes behaviour have not been run for this shader. Part 6 of the page guide is where you verify them.
- **Cutout vs blend on Quest GPUs is genuinely contested** (vendor guidance about discard disabling early-z vs VRChat's "avoid transparency" guidance). The shader defaults to cutout; Part 5 of the guide gives the on-device A/B check to run on your own worst-case crown before shipping.
- Vertex-colour **alpha** surviving FBX → Unity is unverified; Part 2, Step 9 checks it, and the guide gives the fallback packing if it arrives flat.
