# Dirt Path & Ground Blend — Quest Shaders #39

VRChat standalone Quest · Unity 2022.3.22f1 · Built-in Render Pipeline · VRChat Worlds SDK 3.10.6

## Files

| File | What it is |
|---|---|
| `DirtPathGroundBlend.shader` | One small opaque Built-in shader, two material modes: **Ground** (world-space planar blend of two materials by a baked mask) and **Ribbon** (path ribbon mesh, dirt sampled from generated UVs). Height blending throughout; no transparency, no POM, no triplanar. |
| `PathRibbonGenerator.cs` | Editor tool + `PathRibbon` component. Builds a ground-conformed ribbon mesh from control points: U across 0..1, V along length ÷ tile length, footpath (5-across) or cart-track (7-across, ruts at U 0.28 / 0.72) cross-profiles. |
| `PathCoverageBaker.cs` | Editor window (Tools ▸ Quest Shaders ▸ Bake Path Coverage). Bakes distance-to-path coverage from the same splines into a texture (Route B) or into vertex colour R (Route C). |

## The short version

1. Sculpt your ground patches (no UVs needed). One shared material, shader Mode = **Ground**.
2. Mark each path with a `PathRibbon` object's control points.
3. Click **Generate Ribbon Mesh** on each path. Give each ribbon a material with Mode = **Ribbon** and Path Width matching the ribbon's Width.
4. Open the Coverage Baker, add the patch + the paths that cross it, click **Bake Coverage Texture**. It sets `_CoverageTex`, `_PatchOrigin`, `_PatchSize` and `_MaskMode` on the ground material for you.
5. Pack textures as **Albedo RGB + Height A** and a tangent-space **Normal**. Max 1024, mipmaps on, Android override ASTC.
6. Mud is a state, not a material: `_DampDarken` / `_DampSmoothnessBoost` darken and smooth the dirt where its height is low (ruts, hollows).

Full step-by-step instructions, presets, the property list and the Quest cost
breakdown are on the shader's library page.

## Honest status

The shader and tools follow published, proven techniques (InnoGames masked
depth height blend; spline ribbon roads as in Unturned / EasyRoads3D), and
VRChat's official Quest budgets. They have **not** been compiled in Unity,
uploaded through the VRChat SDK, or profiled on a Quest headset — do the
on-device profiling step in the guide before shipping a world with them.
