# Falling Leaves & Petals — Quest Shaders library #36

VRChat worlds, standalone Quest. Unity **2022.3.22f1**, **Built-in Render Pipeline**,
**VRChat Worlds SDK 3.10.6**. This shader does **not** work in URP or HDRP.

One baked merged mesh of bent quads (4 triangles per leaf). **All** motion is computed
in the vertex shader from per-leaf seeds stored in UV2 — the volume wraps around the
camera in the shader, so the effect is **one MeshRenderer, one material, one draw
call, zero CPU, zero Udon, zero ParticleSystem**.

## Files

| File | What it is |
|---|---|
| `FallingLeaves.shader` | The main shader (`Quest/FallingLeaves`). Cutout + AlphaToMask (alpha-to-coverage). |
| `FallingLeavesPlainCutout.shader` | Fallback variant (`Quest/FallingLeavesPlainCutout`): plain cutout, no AlphaToMask. A/B it against the main shader on a real Quest (see step 9). |
| `LeafVolumeBaker.cs` | Editor-only script that bakes the merged leaf-volume mesh (seeds in UV2). Never runs in a build. |
| `LeafAtlas.png` | Starter 512×512 atlas, 4×4: rows = maple / oval / round / cherry petal; columns = front A, front B, back A, back B. Repaint it freely — keep the layout, the pale colours and the gutters. |

## Quick setup

1. Unzip. In Unity's Project window make `Assets/Shaders` and drag in both `.shader`
   files. Make `Assets/Shaders/Editor` and drag `LeafVolumeBaker.cs` into it.
   Check the Console for red errors — none expected.
2. Select `LeafAtlas.png` and set: Texture Type **Default**; **Alpha Is Transparency
   = On**; **Generate Mipmaps = On**; **Preserve Coverage = On** with **Alpha Cutoff
   = 0.5**; Filter Mode **Trilinear**; Max Size **512**; Android override format
   **ASTC**; sRGB **On**.
3. Menu **Tools → Quest Shaders → Bake Falling Leaves Volume**. Leaf count **250**
   (petals 400), leave the rest at default, click **Bake leaf volume mesh**.
4. Create an empty GameObject named `LeafVolume`. Add a **Mesh Filter** (assign the
   baked mesh) and a **Mesh Renderer**. Set **Cast Shadows = Off** and
   **Receive Shadows = Off** on the renderer.
5. Create a material, set its shader to **Quest → FallingLeaves**, assign
   **Leaf atlas** (`_MainTex`) = `LeafAtlas.png`. Drag the material onto the renderer.
6. Set **Ground height Y** (`_GroundY`) to your floor's world Y height. Position of
   the GameObject does not matter — the shader places leaves in world space around
   the camera — but leave it at the world origin so it is easy to find.
7. Press Play / build for Android and check in headset. Leaves should flutter and
   tumble around you, thin out by about 18 m, flatten and fade at the floor, and
   never clip through it.
8. Cherry petals: re-bake with **Petal mode** ticked in the baker, then on a second
   material set **Petal mode** (`_PetalMode`) = 1, **Fall speed** (`_FallSpeed`) =
   0.5, **Leaf scale multiplier** (`_ScaleMul`) = 1 (petal sizes are baked), tints
   pale pink → white.
9. **On-device A/B (do this once):** duplicate the material, set its shader to
   **Quest → FallingLeavesPlainCutout**, and swap it in. If edges look identical,
   your build is not using MSAA and the plain variant is the honest choice; if the
   main shader's edges are cleaner and fades thinner, keep the main shader.
   Whether the VRChat Quest client renders your world with MSAA is not documented
   — this test is how you find out.

## Properties (defaults)

`_MainTex` atlas · `_Cutoff` 0.5 · `_TintA` (0.85, 0.42, 0.12) · `_TintB` (1.0, 0.72,
0.25) · `_BoxSize` (24, 10, 24) — only X/Z used · `_VolumeHeight` 10 · `_GroundY` 0 ·
`_FallSpeed` 0.9 m/s · `_ScaleMul` 1 · `_Density` 1 · `_PetalMode` 0 · `_WindDir`
(1, 0, 0.35) · `_WindStrength` 0.6 · `_GustFreq` 0.5 · `_FadeNear` 12 · `_FadeFar` 18 ·
`_MipScale` 0.25.

## Budgets

200–500 leaves per volume (150–300 typical, ~500 for sparse petals). 4 triangles per
leaf is nothing against VRChat's ~250,000-triangle world budget — the real cost is
fragment overdraw, so keep leaves small on screen and counts modest. One 512 atlas
(1024 absolute max). No normal maps on falling leaves. No shadows. No lights.

## Notes

- The mesh's Bounds are deliberately huge (set by the baker) so the
  camera-following volume is never frustum-culled. Do not "fix" them.
- Uneven terrain: use one volume mesh per zone, each with its own material
  `_GroundY` (material property blocks or duplicated materials).
- Motion reference points: leaves fall 0.6–1.2 m/s, petals 0.3–0.7 m/s; flutter
  rocking 0.5–2 Hz at ±40–70°; a minority of leaves tumble end-over-end. Petal
  fall-speed figures in the literature disagree (0.05 m/s idealised to ~1.2 m/s
  observed) — the defaults sit mid-range; tune on device.
- **Not yet verified:** Unity compile, VRChat upload, Quest frame time and
  both-eyes behaviour have not been run for this shader. Verify in headset.
