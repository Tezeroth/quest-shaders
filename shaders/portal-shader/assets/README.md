# Portal — Quest Shaders Library #37 (VRChat)

A swirling portal **surface** for VRChat worlds on standalone Quest:
Unity **2022.3.22f1**, **Built-in Render Pipeline**, **VRChat Worlds SDK 3.10.6**.
Shader name inside Unity: **Quest/Portal**. This shader does **not** work in URP or HDRP.

## What this is — and what it is not

This is a portal *surface*, not a see-through portal. It does not show the
destination, and you cannot see or walk "through" it in the Portal-game sense.

True see-through portals need a second camera rendering the scene into a
render texture, or a stencil-buffer re-render of the scene. In VRChat worlds
those are not available as a supported feature:

- Worlds run **Udon/UdonSharp only** — custom `MonoBehaviour`s, custom render
  passes and renderer features do not upload.
- A stencil portal needs **every material that can be seen through it** —
  including avatar shaders and VRChat's own shaders — to carry the stencil
  test. A world author does not control those materials.
- A render-texture camera in VR loses stereo depth and reads as a flat TV
  screen unless rendered twice, once per eye, at mirror-like cost — and
  VRChat warns its own mirrors "can drastically reduce framerate".

**To actually go somewhere:**

- **Inside this world:** use the included `PortalTeleporter.cs` (UdonSharp)
  with this surface — walk-in trigger, `Networking.LocalPlayer.TeleportTo`,
  velocity zeroed on arrival.
- **To another world:** use VRChat's built-in **VRC Portal Marker**
  (prefab: `Packages/com.vrchat.worlds/Samples/UdonExampleScene/Prefabs/VRCPortalMarker.prefab`).
  Set its **World ID** (Udon property `roomId`), or **World** = `Home` / `Hub`,
  and **Custom Portal Name** to override the name shown above it. If you
  change `roomId` from Udon at runtime, call `RefreshPortal()` afterwards.
  VRChat draws that portal itself and its appearance cannot be changed by a
  shader — build a decorative frame around it and put this surface's rim
  treatment on the frame.

## Cost (Quest)

2 triangles, 1 material, **1 draw call**, 0 render textures, 0 extra passes.
Fragment cost: **1 noise texture sample per pixel**, plus **1 optional extra
sample** when the Tier 2 domain warp (`_WarpStrength`) is above 0. Renders in
the **Opaque** queue with `clip()` discard and depth write on — no blending,
so no transparent-fill cost. Keep total portal screen coverage modest
(rule of thumb from the research: ≤ ~25% of the screen for all portals
combined — a guideline to profile, not a measured limit).

## Files

| File | What it is |
|---|---|
| `Portal.shader` | The shader (`Quest/Portal`). Hand-written ShaderLab/HLSL, BIRP. |
| `PortalNoise.png` | Tileable 512×512 noise texture. Import: Wrap Mode **Repeat**, **Generate Mipmaps OFF** (mips cause seam flicker in polar sampling), Max Size 512, Android format ASTC. |
| `PortalTeleporter.cs` | UdonSharp intra-world teleporter (companion, optional). |
| `README.md` | This file. |

## Quick setup

1. Drag `Portal.shader` into your project (e.g. `Assets/Shaders`).
2. Drag `PortalNoise.png` in and set the import settings from the table above. Click Apply.
3. Create a **Quad** (GameObject → 3D Object → Quad). Scale it to your doorway (a 1×2 m quad reads well; stretch for an oval).
4. Create a material, set its shader to **Quest/Portal**, assign `PortalNoise.png` to **Noise texture** (`_NoiseTex`), drag the material onto the quad.
5. Pick a look: presets with exact values are listed on the shader page.
   Ship portal pairs as matched A/B colours (blue/orange is the classic pair)
   so players can tell the two ends apart at a glance.
6. Optional movement: follow the `PortalTeleporter.cs` header steps, or place
   a **VRC Portal Marker** inside a frame for world-to-world travel.

## Notes checked against the shader code

- The rim is built from the **radial coordinate**, not fresnel — fresnel on a
  flat quad is a near-uniform value, not a rim. Use fresnel only on a torus /
  ring rim mesh with real varying normals.
- Colour is authored at intensity ≈ 1: **post-processing is disabled in
  VRChat on Android**, so there is no bloom on Quest — HDR values clip
  instead of glowing. The glow here is the radial falloff plus the rim.
- `_Open` (0–1) drives a `clip()` open/close: 0 = fully shut (nothing drawn),
  1 = fully open. Animate it from an Animator or Udon for an opening event.
- `_WarpStrength` is the Tier 2 domain warp: **one extra texture sample**,
  gated by a uniform branch — no shader keyword, no variants. (True
  procedural domain-warped fBm costs ~15 noise evaluations per pixel for one
  warp level, ~35 for two — that is why this shader warps with a texture
  sample instead.)
- `_Seed` offsets the swirl per portal, so several portals can share one
  material's settings but not look identical. Per-portal values in Udon:
  prefer a `MaterialPropertyBlock` over `material.SetX`, which creates
  material instances.
- No view-dependent maths in the fragment shader → Single-Pass Stereo
  Instanced safe by construction.
- `Cull Back` by default. `Cull Off` makes it readable from behind at double
  fill cost when seen from behind.

## Verification status

Web preview, controls, presets and download files were checked against this
shader on the library page. **Not verified:** Unity 2022.3.22f1 compile,
VRChat upload, Quest frame time and both-eyes behaviour — check in headset
before shipping a world with it.
