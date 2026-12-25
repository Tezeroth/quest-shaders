# Ground Fog — Seamless Mist Volume (Quest / VRChat)

One shader, two modes. **Volume**: low-lying fog hugging the floor inside a
placed volume — drifting mist for graveyards, swamps, caves, dawn scenes.
**Seamless Floor**: floor fog dissolving seamlessly into the floor — no hard
clip or sharp edge at the intersection, thickest at floor level thinning
with height, world-space height falloff, soft alpha fade at the floor.
No full-screen fog pass either way.

Target, exactly: **stable Unity 2022.3.22f1, Built-in Render Pipeline,
VRChat Worlds SDK 3.10.6, standalone Quest.** No Unity 6, no URP/HDRP,
no SDK beta — it will not work there. The only "up to date" item is the
optional VRC Light Volumes package: 3.0.1 declares Unity 2022.3 or
later, so it is compatible with this stack.
No GrabPass, no depth texture, no textures, no scripts. One draw call per fog cube.
Optional and off by default: **Performance mode** and **VRC Light Volumes**
tint (Route E). With both off, the look is exactly the original fog.

Unity compilation and Quest frame time are **unverified** — test in a
throwaway world first.

## How it works

The material goes on a scaled **Cube**. The cube is the fog volume. For each
pixel the shader works out how far the view ray travels inside the cube and
integrates fog density along that path in 8 steps (adjustable 4–16):
exponential height falloff from the cube's bottom face, a soft fade before
the top face, a side edge fade in metres, and two octaves of drifting noise
eroding the density into banks and clearings.

Cost is transparent overdraw, stated plainly: faces are drawn with Cull Off
(so fog still works when a player walks inside), so up to two layers of
fragments cover the screen area the cube occupies, each running the step
loop. Keep the volume no bigger than the area needing fog; keep Steps at 8
on Quest unless the volume is small on screen. A volume filling the whole
screen at Steps 16 is the expensive case — avoid it. **Performance mode**
(material toggle, off by default) caps steps at 6 and uses single-octave
noise: cheaper, at the cost of more banding and simpler banks. The shader
also carries the stereo/single-pass-instancing macros VRChat Quest uses.

## Common prerequisites — do once

1. Open your VRChat world project in Unity 2022.3.22f1 (Built-in RP).
2. Download `GroundFogQuest.shader`.
3. Drag it into your Assets folder in Unity's Project window.
4. Check the Console (Window → General → Console) shows no red errors.
5. Right-click in Project → Create → Material. Name it e.g. `GroundFog`.
6. Select the material, set Shader dropdown to **Quest → GroundFog**.
7. Leave properties at defaults for now. Pick one route.

## Route A — Graveyard / swamp ground mist (big flat volume)

1. Hierarchy → right-click → 3D Object → Cube. Name it `FogVolume`.
2. Delete its Box Collider (Inspector → Box Collider → ⋮ → Remove Component)
   so players don't collide with fog. You should see the collider gone.
3. Drag the `GroundFog` material onto the cube. It turns pale blue-grey and
   semi-transparent. If it stays solid white, the material didn't apply.
4. Set Scale to cover the area, e.g. X 24, Y 3, Z 24. Y is the fog ceiling.
5. Position it so the bottom face sits ~0.1 m **below** the floor: if the
   floor is at Y 0 and scale Y is 3, set Position Y to 1.4. Fog is thickest
   at the bottom face, so it must start under the floor, not on it.
6. Turn off shadows: Mesh Renderer → Cast Shadows **Off**, Receive Shadows
   **Off**. Fog must never cast a cube shadow.
7. Press Play. You should see mist pooling around objects, thinning upward,
   drifting slowly, with no visible box edges. Walk into it — it should
   thicken around you, not vanish.
8. Tune: Density for thickness, Height falloff for how low it hugs,
   Edge fade ≈ 10% of the volume width so sides dissolve.

## Route B — Cave / corridor mist (long low volume)

1. Cube → name `FogVolume`, delete Box Collider, apply material (as Route A
   steps 1–3).
2. Scale long and low, e.g. X 30, Y 1.6, Z 6. Yaw-rotate to match the
   corridor (rotation around Y only — do not tilt it).
3. Bottom face 0.1 m below the cave floor.
4. Cast/Receive Shadows Off.
5. Lower Height falloff to ~0.5 and raise Density to ~0.8 for a dense layer
   you wade through. Edge fade ~2 m so the ends dissolve.
6. Press Play and walk the corridor: mist should pool in the low layer and
   clear above head height.

## Route C — Dawn field / lake mist (wide, warm, thin)

1. Cube → name `FogVolume`, delete Box Collider, apply material.
2. Scale wide, e.g. X 60, Y 4, Z 60. Bottom 0.1 m below ground/water level.
3. Cast/Receive Shadows Off.
4. Set Fog colour warm pale gold, Top glow colour brighter gold, Glow
   amount ~0.6, Density ~0.3, Height falloff ~1.4, Drift speed ~0.2.
5. Edge fade ~6 m. Press Play: a thin warm layer with a lit top surface.
6. Big volumes cost overdraw when they fill the screen — if frame rate
   drops on Quest, shrink the volume before touching anything else.

## Route D — Seamless floor fog (whole-map floor layer)

1. Duplicate the material (Ctrl+D), name it `FloorFog`, set Mode (top of
   Inspector) to **Seamless Floor**. Don't flip the shared material.
2. Cube → `FloorFogSlab`, delete Box Collider, apply `FloorFog`.
3. Scale bigger than the play area (e.g. 80×3×80 for a 60 m map), centred;
   edges must end outside walls / beyond sight. Cast/Receive Shadows Off.
4. Position Y so the slab straddles the floor (floor 0, scale Y 3 → Y 1.0).
5. Set **Floor level Y** to your floor's world height (usually 0). Wrong
   number = fog pooled under the floor or floating. This is the big one.
6. Floor intersection fade ~0.18, Height falloff ~0.7, Density ~0.7,
   Side edge fade 0.
7. Play, look along the floor at player height: thickest at floor level,
   thinning upward, meeting ground and object bases with no hard line.
8. Line visible → Floor intersection fade up toward 0.3. Floaty → down
   toward 0.08. Whole-map slab is always on screen: Steps 8 or below.

## Route E — VRC Light Volumes tint (optional, off by default)

Checked against **red.sim.lightvolumes 3.0.1** (current release,
15 Dec 2026; declares Unity 2022.3 or later, so it runs on the
2022.3.22f1 / SDK 3.10.6 stack above — no newer Unity needed) and its For Shader Developers documentation:
`LightVolumeSH_L0(worldPos)` is the documented ambient-only call for
volumetric fog. The shader samples it **once per fragment** at the fog's
alpha-weighted centroid — never per integration step.

1. Check what you already have. In VRChat Creator Companion → your
   project → Manage Project, look for **VRC Light Volumes**
   (`red.sim.lightvolumes`) and note the version. Already on 3.0.1 (or
   any 3.x)? Skip to step 4. On 2.x and upgrading? **Back up your scene
   files first** — migrating to 3.0.0 removes the editor helper
   components and cannot be downgraded easily.
2. Not installed? Go to https://redsim.github.io/vpmlisting/ and press
   **Add to VCC** (or in VCC: Settings → Packages → Add Repository →
   paste `https://redsim.github.io/vpmlisting/index.json`). Then Manage
   Project → add **VRC Light Volumes**, latest version (3.0.1 when this
   was checked).
3. Open the project in Unity. You should see **VRC Light Volumes** under
   Packages in the Project window, and no red Console errors. If the
   package is missing, stop here — do not enable the fog toggle yet.
4. Make sure the scene actually has Light Volumes: either your existing
   baked volumes, or Hierarchy → right-click → **Light Volume**, give it
   a unique name, Edit Bounds to cover the fog area, and bake lighting
   (Bakery recommended, or Unity Progressive). A Light Volume Manager is
   added automatically. The fog toggle alone creates no light data.
5. Select the fog material and tick **Use Light Volumes**. Order
   matters: the include is guarded by this toggle, so off = compiles
   with no package; on without the package = shader compile error /
   pink fog. If that happens, untick it, install the package, re-tick.
6. Set **Light Volume strength** to 1. Press Play in a room with
   coloured baked light. You should see the fog pick up the room's
   ambient tint, varying across the volume as the sampled position
   moves. Toggle it off/on to compare; strength 0 = untinted,
   2 = exaggerated.
7. No visible change? Check in order: toggle on, strength above 0,
   volumes baked and enabled, fog inside a volume's bounds, package
   version. If the scene has no Light Volumes system at all, the shader
   deliberately falls back to the original untinted fog — that is the
   safe fallback, not a bug.
8. Cost: one ambient sample per fragment on top of the normal fog cost
   — the cheapest Light Volumes call, but still per-fragment over the
   fog's screen area. If frame rate suffers, Performance mode offsets
   more than this adds. Unity compilation and Quest frame time remain
   unverified — test in a throwaway world.

**No-package fallback:** leave **Use Light Volumes** unticked. The
shader compiles and runs with no Light Volumes package in the project,
in any world, with the original fixed fog colour. Nothing else changes.

## Controls (22 Inspector properties)

- **Mode** — Volume (placed pocket) / Seamless Floor (world floor layer).
- **Floor level Y** — Seamless Floor only: world height of the floor.
- **Floor intersection fade** 0.01–1 m — Seamless Floor only: soft dissolve
  distance above the floor; removes the hard clip line.

- **Fog colour / Top glow colour** — base colour; upper fog blends toward
  the glow colour by Glow amount (moonlight/dawn light from above).
- **Colour shift** — hue sweep 0–1 through all colours, both colours together.
- **Density** 0–2 — overall thickness. 0 = invisible.
- **Height falloff** 0.1–4 m — height over which fog thins. Small = hugs floor.
- **Top softness** 0–1 — Volume mode: how far below the cube's top face the fade begins (0.6 default starts at 46% of Scale Y). Seamless Floor mode: moves the height-based top fade (starts at Height falloff × (2 + 4 × Top softness)), not measured from the slab top.
- **Side edge fade** 0–6 m — dissolve distance at the volume walls, in both modes (Route D sets it to 0).
- **Noise scale / Noise amount** — bank size; patchiness (0 = uniform).
- **Drift direction** 0–360° (0 = +X, 90 = +Z), **Drift speed** m/s.
- **Billow speed** — how fast the noise pattern itself churns.
- **Brightness**, **Maximum opacity**, **Quality steps** 4–16 (8 default).
- **Performance mode** (toggle, off) — steps capped at 6, single-octave
  noise. Trade-off: more banding, simpler banks.
- **Use Light Volumes** (toggle, off) — tint fog with VRC Light Volumes
  ambient. Needs the red.sim.lightvolumes package; see Route E. Off =
  compiles and runs with no package, original untinted look.
- **Light Volume strength** 0–2 (1 default) — 0 no tint, 1 full ambient
  tint, above 1 exaggerated. Only acts when the toggle above is on.

## Performance — optimisation findings (17 Dec 2026 pass)

Baseline pending: Unity compilation and Quest frame time are still
unverified, and no frame-time gain is claimed for this pass. The
default look, all 22 properties, ranges and defaults are unchanged;
Performance mode and Use Light Volumes stay off by default, and no
half precision was added (existing precision is untouched).

Where the cost is: transparent overdraw. Per covered pixel, per
layer (Cull Off means up to two layers), per eye, the fragment runs
Quality steps samples; each sample that is not negligible evaluates
two noise octaves (one in Performance mode). At the defaults that is
8 steps x 2 octaves = 16 value-noise evaluations per fragment per
layer before early-outs. Volume and Seamless Floor run the same
loop; they differ in coverage — a whole-map Seamless Floor slab is
on screen almost always, a placed Volume only where it sits. The
soft floor intersection is one smoothstep per step near the floor.
Light Volumes, when ticked, adds one ambient (L0) sample per
fragment per layer, never per step. Two local shader_feature
keywords (Performance, Light Volumes) give at most four variants;
unused ones are stripped from builds.

Changed in this pass (identical output, exact-zero/saturated gates
only): top, floor and side fades are skipped where their smoothstep
is exactly 0 or 1; glow accumulation is skipped at Top glow amount
0; the Light Volume centroid is not accumulated at strength 0;
drift trig is skipped when noise is off or Drift speed is 0; fade
reciprocals are computed only where the fade can act; the ray
segment's world delta is transformed once (3x3) instead of both
ends (4x4). Already gated before this pass: Density 0 discards
early, invisible segments discard before the loop, noise is skipped
at Noise amount 0 and where density is negligible, side fade at 0,
hue rotation at Colour shift 0, and the loop breaks once alpha is
saturated. Still paid even at zero settings: rasterising the cube's
faces and the ray-box test before the early discards, the
per-pixel jitter hash once a segment passes those discards,
the height-falloff exp() calls (step ratio, plus first
above-floor sample) and a multiply per step, and one alpha-compositing exp() per
non-negligible step.

Opt-in cheaper options (quality trade-offs, both off by default):
Performance mode caps Quality steps at 6 and uses single-octave
noise — more banding, simpler banks. Lowering Quality steps
yourself (4-16, default 8) trades banding the same way. Shrinking
the volume or its screen coverage saves more than either, because
coverage multiplies everything.

Pre-pass snapshot for rollback comparison: shader 19,389 bytes,
SHA-256 f18196ef4d33e01ddf700d4183714a10fd0fa94ecc4376d955b268b7639720a6;
README 12,733 bytes, SHA-256
e32cc7ee4c77a1c1758f6ae70c48ba947c228bc78d734d6ce1ce4b43798d01f2.

## Limits — what this shader is not

- Not scene fog: it only exists inside the cube. Outside it, no fog.
- No depth texture, so where a tombstone pokes through the fog the
  intersection is softened by noise but not depth-faded; up close you may
  see the fog line against the stone. That is the Quest-cheap trade.
- Lighting: fog colour is fixed unless **Use Light Volumes** is on
  (Route E), in which case one ambient (L0) sample per fragment tints it
  with the room's baked/point-light-volume colour. No directional
  shading, no shadows on the fog; lamps only affect it through Light
  Volumes, and time-of-day only if your Light Volumes update.
- Yaw rotation only. In Volume mode tilting the cube tilts the height
  falloff with it; in Seamless Floor mode height is measured from world
  Floor level Y, but a tilted slab covers the floor unevenly.
- Transparent sorting: put glass/water render queues after 3000 if they
  must draw over the fog, or accept the fog veiling them.

## Troubleshooting

- **Solid cube / pink**: material not applied, or shader error — check Console.
- **Hard line at the floor**: bottom face is above the floor. Sink it 0.1 m.
- **Visible ceiling plane**: raise Top softness, or raise scale Y.
- **Visible side walls**: raise Side edge fade.
- **Fog vanishes inside**: you changed Cull — don't; or the cube's Mesh
  Renderer is disabled / layer culled by the camera.
- **Too thick to see through at spawn**: lower Density or Maximum opacity.
- **Frame rate drop**: shrink volume, Steps to 6 or tick Performance
  mode, check nothing else transparent overlaps the same screen area.
- **Pink fog after ticking Use Light Volumes**: the package is not
  installed. Untick the toggle (fog works again), install
  red.sim.lightvolumes (Route E steps 2–3), then re-tick.
- **Light Volumes on but no tint**: no baked/enabled volumes covering
  the fog, strength at 0, or no Light Volumes system in the scene —
  the shader falls back to untinted fog by design (Route E step 7).
