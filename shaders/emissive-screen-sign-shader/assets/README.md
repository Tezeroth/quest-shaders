# Emissive Screen & Sign Shader — Library #43

`QuestScreen/UnlitScreen` — one custom unlit Built-in Render Pipeline shader for
screens and signs in VRChat worlds on standalone Quest.

**Target:** Unity 2022.3.22f1 · Built-in Render Pipeline · VRChat Worlds SDK
3.10.6 · standalone Quest (Android build). This shader does **not** work in URP
or HDRP. Unity compile, VRChat upload, Quest frame time and both-eyes behaviour
have **not** been verified — test in Build & Test and in headset.

## What it is

One opaque pass, one texture sample in the Clean look. Three looks are gated by
the `_Look` uniform (0 Clean, 1 CRT, 2 LED) — no keyword variants, so an unused
look costs one uniform comparison. Properties:

| Property | Range / type | Default | Notes |
|---|---|---|---|
| `_MainTex` | Texture | — | Content: static image, player-updated texture, or a Custom Render Texture |
| `_Tint` | Colour | white | Day/night grading lever, with `_Brightness` |
| `_Brightness` | 0–4 | 1 | HDR multiplier. 1 = texture as authored; 1.5–3 hero screens; above ~4 only clips to white on Quest's LDR panel |
| `_Saturation` | 0–2 | 1.15 | Saturated colour reads as "emissive" more cheaply than raw value |
| `_FlipY` | Toggle | off | Set by the player route (VideoTXL `CaptureNeedsInvert`) — AVPro frames may need it, Unity Video frames may not |
| `_ApplyGamma` | Toggle | off | Set by the player route (`CaptureNeedsApplyGamma`). Gamma must happen exactly once — on the CRT route the player already applied it, leave off |
| `_TargetAspect` | Float | 1.7778 | Aspect (W/H) of the physical surface the material is on |
| `_FitMode` | Fit / Fill / Stretch | Fit | Fit = letterbox with opaque black bars; never stretch text or UI |
| `_Look` | Clean / CRT / LED | Clean | Uniform-gated look |
| `_ScanlineStrength` | 0–1 | 0.45 | CRT, texture-space scanlines |
| `_Scanlines` | Float | 540 | CRT line count |
| `_GrilleStrength` | 0–1 | 0.35 | CRT aperture grille (RGB stripes, brightness-compensated) |
| `_Barrel` | 0–0.25 | 0.06 | CRT barrel warp; 0.05 gentle – 0.2 strong; corners go opaque black |
| `_Flicker` | 0–0.05 | 0.02 | Keep amplitude tiny — photosensitivity and reprojection |
| `_Vignette` | 0–1 | 0.35 | CRT screen-internal vignette |
| `_CellsX` / `_CellsY` | Float | 96 / 54 | LED cell counts — set from the wall's panel count |
| `_DotSize` | 0.3–1 | 0.8 | LED dot fill; dots fade out with distance to avoid shimmer |
| `_ScrollSpeed` | −1–1 | 0 | Ticker scroll, UV/sec; texture Wrap Mode must be Repeat |
| `_UseProTVTex` | Toggle | off | Sample ProTV's global `_Udon_VideoTex` (with `_Udon_VideoTex_ST`) instead of `_MainTex`; width ≤ 16 falls back to `_MainTex` |
| `_MetaEmission` | 0–4 | 1 | META pass emission strength for lightmap/probe baking only |

## The three feed routes (Quest preference order)

1. **Static texture → `_MainTex`.** Signs, posters, tickers. Zero per-frame cost
   beyond the draw. Texture ≤ 1024, mips on, sRGB on for colour maps.
2. **VideoTXL / ProTV shared material or Material Property Block.** No extra
   texture copy. VideoTXL: add a Property Map pointing TXL's data at
   `_MainTex` / `_FlipY` / `_ApplyGamma` / `_TargetAspect`. ProTV: either let
   TVManager write your material, or tick `_UseProTVTex` and sample the global
   `_Udon_VideoTex` directly.
3. **Custom Render Texture → `_MainTex`, capped at 1280×720 on Quest.** Only
   when the same video must appear in many places, feed LTCGI / AudioLink, or
   be consumed by avatars. The CRT pre-applies flip + gamma + aspect: leave
   `_FlipY` and `_ApplyGamma` **off**. Single-buffered; Update Mode Realtime
   only while playing (Double Buffered costs a texture copy per swap).

Memory, RGBA32 no mips, per buffer per screen: 1920×1080 = 8.29 MB ·
1280×720 = 3.69 MB · 854×480 = 1.64 MB · 640×360 = 0.92 MB (+33% with mips).

## Platform facts that shape the design

- **Rate limit:** one new video URL per user per 5 seconds, global across all
  players. Stagger loads in multi-screen worlds or late joiners fail.
- **AVPro** plays live streams but does not play in the Editor (Build & Test
  required). **Unity Video** plays direct .mp4/.webm in Play Mode but no live
  streams. Never hard-code one backend's orientation or colour.
- Self-hosted video needs fast-start (`ffmpeg -movflags +faststart`, or
  HandBrake "Web Optimized").
- Post-processing is disabled completely in VRChat on Android — no bloom on
  Quest. Brightness is faked with contrast, saturation, a dark bezel and one
  fake-glow gradient.
- USharpVideo's CRT processor (if you use it) exposes `_SourceTexture`,
  `_IsAVPro`, `_TargetAspectRatio` and defaults to 1080p output — lower it.

## Lighting the room

Bake a static emissive version of the screen into the lightmap (this shader's
META pass, or a Standard-material proxy with Emission GI = Baked and a
representative frame), place light probes where players stand, add **one**
fake-glow gradient quad or a gradient painted into the wall texture. LTCGI
(`LTCGI_Screen`, Color Mode = Texture, Texture Index = 0) is hero-screen only
and ships **off by default in the Quest build**.

## Udon control

On-change only, never per-frame: `material.SetFloat("_Brightness", v)` on the
shared material (all screens together) or per-screen via
`renderer.SetPropertyBlock()`. Never `renderer.material` (instantiates a copy
per screen). Authoring recommendation: `_Brightness` day ≈ 0.6–0.8, night ≈
1.5–2.5; saturation ≈ 1.1–1.25 for hero screens.
