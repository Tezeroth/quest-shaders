# Smoke / Steam / Dry-Ice Volume — Quest shader (#24)

Unity **2022.3.22f1** · **Built-in Render Pipeline** · VRChat Worlds SDK **3.10.6** · standalone Quest.
Not drop-in URP. No textures, no scripts, no GrabPass, no depth texture.

One shader, three modes: **Chimney Plume**, **Steam Vent Jet**, **Dry Ice Spill**.
The cube you put the material on *is* the volume — the effect is raymarched
inside it in object space, so scaling/rotating the cube scales/rotates the effect.

## Common prerequisites (once)

1. Drag `SmokeSteamVolumeQuest.shader` into your project's **Assets** folder.
2. Right-click in Project → **Create → Material**, name it e.g. `SmokeVolume`.
3. Select the material → Shader dropdown → **Quest/SmokeSteamVolume**.
4. Leave properties at defaults for now. Pick **one** route below; each restarts at Step 1.

## Route A — Chimney plume

1. **GameObject → 3D Object → Cube.** Drag the material onto the cube. (Drag-and-drop — no other setup.)
2. Scale the cube to the plume: e.g. Scale **(2.6, 3.4, 2.6)**. Position it so the cube's **bottom face sits just above the chimney pot** — the plume starts narrow at the bottom and widens as it rises.
3. Mesh Renderer → **Cast Shadows: Off**, untick **Receive Shadows**.
4. Material → Mode **Chimney Plume**, Emitter **(0, −0.5, 0)** (bottom centre), Direction pitch **90** (straight up). Tune: Density, Rise speed, Wind bend (sign = bend direction), Spread.
5. Press Play. You should see smoke billowing up, widening and bending, fading out before the top face. Hard edge at a side face? Reduce Spread or raise Softness.

## Route B — Steam vent jet

1. **GameObject → 3D Object → Cube.** Drag the material onto the cube.
2. Scale e.g. **(3.2, 1.9, 1.9)**. Put the cube's **−X face at the pipe mouth**; emitter sits on that face and the jet shoots along local **+X** (red axis). Rotate the cube, or change yaw/pitch, to aim it.
3. Mesh Renderer → **Cast Shadows: Off**, untick **Receive Shadows**.
4. Material → Mode **Steam Vent Jet**, Emitter **(−0.5, 0, 0)** (side centre), Direction yaw **0**, pitch **0–10** — it starts at the pipe mouth on the side face and buoyancy lifts it as it travels. Base colour near-white, Rise/flow speed higher (1.2–2) for a fast jet.
5. Press Play. You should see a fast white jet expanding and lifting as it travels. Jet pointing the wrong way? Rotate the cube 180° around Y.

## Route C — Dry ice spill

1. **GameObject → 3D Object → Cube.** Drag the material onto the cube.
2. Scale e.g. **(3, 1.5, 3)** and centre it on the bowl/cauldron so the cube **straddles the rim**: pool surface sits just above the cube's mid-height, spill tendrils sink toward the bottom face. Bottom face below the table edge lets the spill fall past it.
3. Mesh Renderer → **Cast Shadows: Off**, untick **Receive Shadows**.
4. Material → Mode **Dry Ice Spill**, Emitter **(0, 0.16, 0)** — emitter Y is the pool surface height (just above the rim so the spill shows), X/Z the pool centre. Pale blue-white colours, Density **1.3–1.6**, Rise/flow speed **0.4–0.8** — it should visibly churn, spill and sink, not sit frozen. (Softness, Wind bend and Direction have no effect in Dry Ice mode.)
5. Press Play. You should see vapour continuously moving: pooling, rolling over the rim and sinking in soft tendrils — one continuous fog, no cards or ring. Pool too high/low? Move the cube down/up — the surface is fixed relative to the cube.

## Properties

| Property | What it does |
|---|---|
| Mode | Chimney Plume / Steam Vent Jet / Dry Ice Spill |
| Base colour / Tip colour | Colour at the source → colour as it dissipates |
| Colour shift | Hue sweep through all colours (0 = preset colours) |
| Density | Overall thickness (0 = invisible) |
| Rise / flow speed | How fast billows rise (plume), jet (vent) or ooze outward (dry ice) |
| Billow scale | Noise frequency — higher = smaller, busier billows |
| Turbulence | Domain warp — how much billows twist and tear |
| Wind bend | Bend growing along the stream; sign = direction. Chimney: sideways. +X jet: positive bends down, negative lifts. No effect in Dry Ice mode |
| Spread | Plume/jet width; dry-ice pool reach |
| Softness | Stream edge fade width — higher = softer, more diffuse edges. No effect in Dry Ice mode |
| Brightness | Overall light level of the volume |
| Max opacity | Caps alpha so it never goes fully solid |
| Raymarch steps | Quality vs cost (12 default; 16–20 for hero plumes, 8 for background) |
| Emitter position X/Y/Z | Where the effect starts inside the cube (−0.5..0.5 per axis). Bottom (Y −0.5) = chimney, side (X −0.5) = vent, top (Y 0.5) = pouring down, centre = burst/pool. Dry ice: pool centre + surface height |
| Direction yaw / pitch | Stream direction in degrees. Yaw 0 = +X, 90 = +Z, 180 = −X. Pitch 90 = straight up, 0 = horizontal, −90 = straight down. Any angle between works. Ignored in Dry Ice mode |
| Performance mode | Opt-in, off by default: caps steps at 8, 2-octave noise, no self-shadow sample (flatter shading, possibly more banding). Tick if frame time suffers |

## Emitter & direction — versatile placements

The emitter and direction are independent of mode, so the same material does:
chimney (bottom, pitch 90), wall vent (side, yaw 0), ceiling leak / vapour
waterfall (top, pitch −90), diagonal exhaust (side, yaw 45, pitch 30),
ground burst (centre-bottom, pitch 90, high turbulence), angled steam lance
(side, pitch −20). One emitter per cube. Move the emitter off-centre to hug
one wall of the cube, or shrink the cube around a small emitter for a tight
local effect.

## Shapes — cone? sphere? cylinder?

Use a **Cube**, always. The shader raymarches a box in object space; the cube
is the container and the plume inside is already cone-shaped (narrow at the
emitter, widening as it travels — Spread controls that). A tall narrow cube =
cone/plume silhouette. Sphere/Capsule/Cylinder/Plane/Quad/custom meshes don't
shape this volume: the maths still assumes a box, so the mesh only clips the
silhouette with hard edges (Plane/Quad are flat and can't hold a volume).
Wide flat cube = ground fog / foam sheet; long thin cube = jet; tall cube =
chimney.

## Waterfall foam / splashback

Reuse **Dry Ice Spill** as a foam sheet: shallow wide cube at the falls' base,
near-white colours, emitter Y at water level, Rise/flow 0.8–1.4, Billow
3.5–5, Turbulence 0.8–1.2, Density 0.7–1.0. It churns outward and sinks like
spreading foam. For the upward splash crown, add a separate short wide cube
in Chimney Plume mode, bottom emitter, pitch 90, white, fast rise. Shape to
aim for: a **curved horn of segmented cone sections** — narrow at the impact
point, each billow segment wider as it climbs, curving over with buoyancy and
wind. The shader draws exactly that (widening cone profile + turbulence
segmentation + buoyancy curve); raise Turbulence for more obvious segments,
lower it for a smooth horn. No horn-shaped mesh needed.

## Quest cost notes — performance findings

Findings from auditing the shader code (not a headset measurement):

- **Biggest cost: transparent volume overdraw.** One transparent pass
  (Cull Front, ZWrite Off, fog off) runs over every pixel the cube's
  silhouette covers, in both eyes; overlapping cubes multiply it. No
  particle cards, textures, GrabPass or depth texture. Small/distant =
  cheap; screen-filling up close = worst case.
- **Steps multiply everything:** Raymarch steps 6–24, default 12 (loop
  ceiling 24, early break when transmittance < 0.01).
- **Noise is the per-step cost:** a sample inside the profile runs 3 warp
  noise evaluations + 3-octave density noise; a dense sample adds a second
  3-octave sample for self-shadowing — 9 noise evaluations per dense
  sample at defaults. Samples outside the profile (< 0.003) skip all
  noise; density < 0.003 skips self-shadow/colour.
- **Lighting/shadowing:** no Unity light loop, shadow maps or shadow
  receiving — only the main light direction offsets the self-shadow noise
  sample. Hence Cast Shadows Off / untick Receive Shadows in the routes.
- **Modes/emitter:** Chimney / Steam Vent / Dry Ice march the same step
  count; emitter placement (bottom, side-then-rises, top, centre) changes
  shape/coverage, not per-step maths. Colour shift 0 skips its trig.
- **No soft intersection:** no depth-texture soft fade where the volume
  meets geometry; softness is the profile edge fade only.
- **Precision preserved:** existing float maths unchanged; no half
  precision added, nothing blanket-converted.

Optimisation pass (output-identical only): the stream frame (direction
trig, side/up vectors, buoyancy, cone radii, flow) is now computed once
per pixel instead of every step (dry ice skips it); Turbulence exactly 0
skips the warp noise; Density/Max opacity exactly 0 returns immediately;
empty samples skip their exp(). At defaults only the frame reuse and
empty-sample skip apply. Default look, properties, ranges and defaults
unchanged. **No frame-time gain is claimed** — mechanism only, unmeasured.

The cheaper option stays opt-in: **Performance mode**, off by default,
caps steps at 8, 2-octave noise, no self-shadow sample. Property name and
keyword unchanged, so saved materials keep working.

Baseline test pending: Unity compilation, VRChat upload and Quest frame
time are unverified, so no before/after comparison exists yet. A
pre-optimisation snapshot was taken before changes (shader 12,855 bytes,
SHA-256 c0f385ddcb588bd187bc4f35755e2155b129ee4a451092a4d77bff4e280a09a7)
as a rollback/comparison point; proving any gain needs snapshot vs new
shader in the same scene on the headset. Snapshot is a local working
copy, not part of this download.

Practical budget: keep volumes as small on screen as the effect allows;
one or two hero volumes at 12 steps, background chimneys at 8 steps or
Performance mode. Transparent sorting is by cube centre — overlapping
volumes can pop order as you move, so overlap as little as possible.

## Troubleshooting

- **Pink material** — shader didn't compile; check you're on Built-in RP, Unity 2022.3.
- **Solid white/grey box** — Density far too high, or Max opacity 1 with Density 3. Lower Density first.
- **Nothing visible** — Density 0, Max opacity 0, or the cube is scaled tiny. Also check the material is actually on the cube (Mesh Renderer → Materials).
- **Hard straight edge** — the plume is hitting a cube face. Widen the cube, reduce Spread, or raise Softness.
- **Banding rings** — raise Raymarch steps; jitter hides most of it at 12+.
- **Cube casts a shadow** — Cast Shadows still On in the Mesh Renderer.

Unity compilation, VRChat upload and Quest frame time are **unverified** —
A baseline test in Unity and on Quest is still pending and no frame-time gain is claimed.
Test in a throwaway world first.
