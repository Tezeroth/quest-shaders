# Crystal & Gem — Quest Shader #18

Unity **2022.3.22f1** / Built-in Render Pipeline / VRChat Worlds SDK **3.10.6** / standalone Quest. Not URP, not Unity 6.

Shader: `Tezz/CrystalGem` (file `CrystalGemQuest.shader`). Two passes — a depth pre-pass, then colour at `ZTest Equal` so only the front-most surface shades and rear shards/inner back faces can never draw over the front — no textures, no GrabPass, no depth texture. Trade-off: a rear shard is not visible through a front one (parallax interior fakes the depth); other transparent objects that must show through the crystal need render queue 2999 or less so they draw first. Facets come from geometry (screen-space derivative normals) — use chunky faceted shards or cut-gem meshes. On top sits a procedural micro-normal (derivative bump mapping of a noise height field): frosty/snowy surface roughness with no normal-map texture, no UVs, no tangents, perturbing surface lighting (and alpha via the grazing term) while the parallax interior stays underneath. Frost and micro-normal cling to facet edges/rims (noise-broken edge mask: grazing rim + facet-edge detection), weighted toward top/tip and bottom/base edges over mid-height side edges, thinner on facet centres, snowy bits on upward faces, pattern randomised per placed object. Interior is faked with three parallax noise layers; there is no real refraction.

**Unity compile and Quest frame time are UNVERIFIED.** Test on a standalone Quest before building a whole cave from it.

## Setup (short version — full tick-box routes are on the web page)

1. Drag `CrystalGemQuest.shader` into `Assets/CrystalGem/` in Unity 2022.3.22f1.
2. Create a Material, set Shader to **Tezz → CrystalGem**.
3. Type a preset's values below into the Inspector (colours as hex), or drag sliders.
4. Drag the material onto faceted crystal geometry: stalagmite cluster (bases buried 10–20 cm), cut gem, stalactites (rotate 180°), or wall/geode shards (tilt 60–90°).
5. One directional light is enough for facet glints. Use Emission for cave glow instead of point lights — this shader has no ForwardAdd pass, so extra pixel lights do not light it.

## Presets — exact Inspector values

Colour Shift is 0 for every preset (use it to sweep hue from any preset). Light Volumes toggle OFF, Light Volume Strength 1.

| Preset | Base | Deep | Clarity | Absorption | Opacity | Banding | Opal | Frost | FrostScale | NormalStrength | NormalScale | EdgeCling | Env | FresnelStrength | FresnelPower | Parallax | Inclusions | InclusionScale | Sparkle | Dispersion | Emission | Pulse |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| Emerald | #12b76a | #045c36 | 0.8 | 1.0 | 0.82 | 0 | 0 | 0.15 | 3 | 0.55 | 6 | 0.45 | 1 | 1 | 2.6 | 0.45 | 0.55 | 2.2 | 0.9 | 0.35 | 0.18 | 0 |
| Amethyst | #9b5de5 | #4a148c | 0.78 | 1.0 | 0.82 | 0.25 | 0 | 0.3 | 3 | 0.5 | 6 | 0.55 | 1 | 1 | 2.6 | 0.5 | 0.5 | 2.2 | 0.8 | 0.4 | 0.22 | 0 |
| Ruby | #e0113c | #6d0018 | 0.85 | 1.15 | 0.8 | 0 | 0 | 0.05 | 3 | 0.05 | 6 | 0.25 | 1.1 | 1.1 | 2.8 | 0.4 | 0.3 | 2.4 | 1.0 | 0.45 | 0.2 | 0 |
| Sapphire | #2456e6 | #0a1e6e | 0.85 | 1.1 | 0.8 | 0 | 0 | 0.05 | 3 | 0.05 | 6 | 0.25 | 1.1 | 1.1 | 2.8 | 0.4 | 0.28 | 2.4 | 1.0 | 0.45 | 0.18 | 0 |
| Diamond | #f4f8ff | #9fb6cc | 0.95 | 0.35 | 0.55 | 0 | 0 | 0 | 3 | 0 | 6 | 0.2 | 1.3 | 1.3 | 3.0 | 0.35 | 0.15 | 2.6 | 1.2 | 1.0 | 0.1 | 0 |
| Clear Quartz | #eef4f2 | #8fa5a0 | 0.88 | 0.45 | 0.62 | 0 | 0 | 0.35 | 3.5 | 0.8 | 7 | 0.7 | 1 | 1 | 2.6 | 0.55 | 0.6 | 2.0 | 0.7 | 0.5 | 0.12 | 0 |
| Citrine | #f5a623 | #8a4d00 | 0.82 | 1.0 | 0.8 | 0.15 | 0 | 0.2 | 3 | 0.4 | 6 | 0.4 | 1 | 1 | 2.6 | 0.45 | 0.45 | 2.2 | 0.85 | 0.4 | 0.22 | 0 |
| Opal | #f2ede4 | #b8c4c9 | 0.55 | 0.5 | 0.88 | 0 | 1.0 | 0.45 | 2.5 | 0.35 | 5 | 0.4 | 1 | 0.9 | 2.2 | 0.3 | 0.35 | 1.8 | 0.6 | 0.3 | 0.25 | 0 |
| Obsidian | #23262b | #050607 | 0.06 | 1.4 | 1.0 | 0 | 0 | 0.08 | 3 | 0.05 | 6 | 0.2 | 1.2 | 1.2 | 3.2 | 0.15 | 0.2 | 2.4 | 1.0 | 0 | 0.02 | 0 |
| Rose Quartz | #f7b8c4 | #c96f84 | 0.6 | 0.7 | 0.86 | 0 | 0 | 0.5 | 3 | 0.7 | 6 | 0.6 | 0.9 | 0.9 | 2.2 | 0.4 | 0.55 | 2.0 | 0.5 | 0.25 | 0.2 | 0 |
| Aquamarine | #5fd4d0 | #14707e | 0.86 | 0.8 | 0.74 | 0 | 0 | 0.1 | 3 | 0.2 | 6 | 0.35 | 1.05 | 1.05 | 2.7 | 0.45 | 0.3 | 2.3 | 0.9 | 0.45 | 0.16 | 0 |
| Imperial Topaz | #ff8c3b | #93390a | 0.84 | 1.05 | 0.8 | 0 | 0 | 0.05 | 3 | 0.05 | 6 | 0.25 | 1.1 | 1.1 | 2.8 | 0.4 | 0.3 | 2.4 | 1.0 | 0.5 | 0.2 | 0 |
| Peridot | #a8d61e | #4d7300 | 0.84 | 0.95 | 0.78 | 0 | 0 | 0.08 | 3 | 0.15 | 6 | 0.3 | 1.05 | 1.05 | 2.7 | 0.42 | 0.35 | 2.3 | 0.95 | 0.45 | 0.18 | 0 |
| Garnet | #a41226 | #42030d | 0.8 | 1.25 | 0.84 | 0 | 0 | 0.08 | 3 | 0.15 | 6 | 0.3 | 1.05 | 1.05 | 2.8 | 0.4 | 0.35 | 2.3 | 0.95 | 0.4 | 0.16 | 0 |
| Fluorite | #7fd8a4 | #5b2ea6 | 0.8 | 0.9 | 0.8 | 0.75 | 0 | 0.25 | 3 | 0.45 | 6 | 0.5 | 1 | 1 | 2.6 | 0.5 | 0.5 | 2.1 | 0.75 | 0.4 | 0.24 | 0 |
| Frosted Ice Crystal | #cfeaff | #5f93c4 | 0.7 | 0.55 | 0.78 | 0 | 0 | 0.85 | 4.5 | 1.4 | 9 | 0.85 | 1 | 1.1 | 2.4 | 0.5 | 0.65 | 2.0 | 0.65 | 0.55 | 0.2 | 0 |

## VRC Light Volumes (optional, off by default)

Only if the world already uses Red Sim's VRC Light Volumes. Install via VCC listing `https://redsim.github.io/vpmlisting/index.json` (3.0.1 declares Unity 2022.3+, fits 2022.3.22f1 / Built-in / SDK 3.10.6 / Quest; back up before upgrading a world from 2.x). Install first, *then* tick **Use Light Volumes** on the material — ticking it without the package is a compile error by design (guarded include). Ambient then becomes `lerp(sceneAmbient, LightVolumeSH_L0(worldPos), saturate(Light Volume Strength)) * max(Light Volume Strength, 1)`, sampled at most once per pixel and not sampled at all when Light Volume Strength is exactly 0 (scene ambient is then unchanged).

## Quest cost

Cost is procedural arithmetic, not texture bandwidth (no texture samples; the micro-normal is procedural noise + derivatives — see hash counts below). The depth pre-pass means overlapping rear shards do not run the colour shading, so transparent overdraw of shading is largely designed out, but vertex/raster work is paid in both passes and every covered front-surface pixel shades once: two draw calls per renderer. Merge clusters into one mesh/one material (one renderer = two draw calls), keep shards chunky, don't line a whole cave with crystal. Stereo single-pass instancing macros are present (the actual stereo mode is a project/VRChat setting); most direction vectors/uniforms are half precision, positions/noise coordinates float.

Optimisation pass (look unchanged): every feature block is gated on its uniform, so a control at 0 costs no noise/pow/trig work — frost/micro-normal, banding, parallax interior, opal, dispersion rainbow, environment, sparkle and emission all skip when off. Noise-hash evaluations per covered pixel at those presets (counted from the code, including the 1-hash facet glint, which is skipped where frost saturates or Sparkle is 0): diamond 49, emerald/Frosted Ice Crystal 97, opal and fluorite 113. Parallax Depth 0 does not skip the interior noise while Inclusions or Emission is on, and Frost 0 alone does not skip the frost/micro-normal block while Surface Normal Strength is above 0 (and vice versa). The two big blocks are the frost + micro-normal height field (48 hashes) and the three parallax interior layers (48 hashes); banding and opal add 16 each when on. Hue-shifted colours, per-object frost seed, emission pulse and light direction are computed in the vertex stage; integer-exponent `pow()` calls are multiply chains and the dispersion fresnel powers share one log2/exp2; unused lightmap/shadow variants (`multi_compile_fwdbase`) removed. Polished presets are much cheaper than frosty ones — if frame time suffers, set Frost/Surface Normal Strength to 0 on background crystals first.

Second optimisation pass, 17 Dec 2026 (exact-zero early-outs and reuse only; output identical at every setting; no property, range, default or preset changed; no precision changed — existing half/float kept as-is, none added; no existing toggle keyword-converted): frost patch noise (16 hashes) is skipped when Frost and Frost Edge Cling are both exactly 0; the parallax view-direction transform is skipped when Parallax Depth is exactly 0; vein/cloud accumulation is skipped when Inclusions is exactly 0 and core accumulation when Emission is exactly 0; the absorption `pow`, inclusion body terms and frost veil lerps are skipped at their exact zeros; Light Volumes are not sampled when Light Volume Strength is exactly 0 (still optional, default off, guarded include, sampled at most once per pixel); world-position derivatives are computed once and shared by the facet normal and micro-normal; the vertex pulse sine is skipped when Pulse is exactly 0. At the emerald defaults none of the new fragment gates fire — the default look is the cost — so no frame-time gain is claimed. **The baseline test of the pre-pass snapshot is still pending**; until that baseline exists, treat this pass as unmeasured. The snapshot is the rollback point if a regression ever needs rolling back. Unity compile, VRChat upload and Quest frame time remain unverified.
