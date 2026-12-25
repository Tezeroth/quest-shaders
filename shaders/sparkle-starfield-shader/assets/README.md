# Sparkle Starfield Shader — VRChat / standalone Quest

Target, plainly: **VRChat only, Unity 2022.3.22f1, Built-in Render
Pipeline, VRChat Worlds SDK 3.10.6, standalone Quest.** Not Unity 6, not
URP. These downloads are **not interchangeable** with any future AltspaceVR
version. Unity compile and Quest frame time are **unverified** — check the
Unity Console after import and judge cost by your own Quest frame time.

Sparkling multicolour stars — each star has its own glint rate and
phase and briefly flares in brightness, core size and spike length, so
the field visibly sparkles rather than slowly breathing — with
photographic cores, four-point
diffraction spikes and soft halos, plus optional bokeh discs and a hero
starburst with a rainbow halo ring. No textures. Full float throughout —
no half precision anywhere (half precision visibly banded skyboxes on
Quest before, so it is never blanket-applied here).

## Files — why two shaders, not one

- `SparkleStarfieldSkyboxQuest.shader` — **Route A, the sky.** Shader
  name in Unity: `Quest/Sparkle Starfield Skybox`. Renders from view
  direction in the Background queue, with Exposure and Rotation.
- `SparkleStarfieldSurfaceQuest.shader` — **Route B, a surface/model.**
  Shader name in Unity: `Quest/Sparkle Starfield Surface`. Renders in UV
  space (or gated world-space triplanar) on any mesh you drag it onto.
- `README.md` — this file.

Two files because a Built-in skybox and a surface material are genuinely
different render setups: different queue, depth behaviour, inputs (view
direction vs UV/world position) and Inspector properties (Exposure/
Rotation vs blend controls). One shader trying to be both would need mode
switches that change render state, which ShaderLab cannot do cleanly per
material. The star maths is identical in both; only the coordinate source
and render state differ. Each file is self-contained (no shared include
file to misplace).

## Route A — skybox (the whole sky)

1. Copy `SparkleStarfieldSkyboxQuest.shader` into your Unity project's
   `Assets` folder (any subfolder). Wait for import; check the Console
   for errors.
2. In the Project window: right-click → **Create → Material**. Name it
   e.g. `SparkleSky`.
3. Select the material. At the top of the Inspector, click the **Shader**
   dropdown → **Quest → Sparkle Starfield Skybox**.
4. Menu **Window → Rendering → Lighting**. In the Lighting window, open
   the **Environment** tab (Scene tab in some layouts) and drag your
   material into the **Skybox Material** slot. (Alternatively select the
   scene's camera and use a Skybox component, but the Lighting window
   slot is the normal route.)
5. The sky updates in the Scene/Game view immediately. Tune Exposure,
   Rotation and the star controls on the material. If the scene looks
   too dark or bright overall, remember VRChat worlds usually use baked
   or realtime lighting that does not automatically follow the skybox —
   adjust your lights to match; the skybox itself is unlit.

Notes: the pattern is projected like a cubemap (six faces). Star density
is even across the sky; very close inspection at cube-face edges can show
the projection changing direction, which the three rotated layers mostly
hide. The hero starburst is placed by azimuth/elevation in the rotated
sky frame (azimuth 0 = +Z, 90 = +X at Rotation 0), so it rotates with
the star field: changing Rotation moves the hero by the same angle. To
keep the hero at a fixed world direction, adjust azimuth by the
opposite angle.

## Route B — surface / model

1. Copy `SparkleStarfieldSurfaceQuest.shader` into `Assets`. Check the
   Console.
2. Right-click in Project → **Create → Material**, name it e.g.
   `SparkleWall`.
3. Select it, set **Shader → Quest → Sparkle Starfield Surface**.
4. Drag the material onto your object in the Scene view (or onto the
   mesh renderer's material slot in the Inspector): a wall, ceiling,
   backdrop plane, dome interior, stage, prop — anything with UVs.
5. Tune Pattern scale first: it is cells across the whole UV space, so a
   big wall wants a higher value than a small prop.

UV behaviour, plainly: the pattern follows the mesh's UVs exactly like a
texture would. Stretched UVs stretch the stars; mirrored UVs mirror the
field; UV seams can cut a star in half. If the model's UVs are unsuitable,
turn on **World-space triplanar mapping** — the pattern is then projected
from world position on three axes and blended, ignoring UVs. That costs
roughly 3x the fragment work of UV mode, so keep it off unless you need
it. The background gradient and hero position always follow UV space,
even in triplanar mode. Note the material is single-sided (back faces
culled): for a dome interior, flip the dome's normals or use a
double-sided mesh.

Transparency, plainly: the surface material is **opaque by default**
(opaque queue, depth write on, no blending) — no transparency sorting
cost, no see-through overdraw beyond the pixels the object covers.
**Additive overlay mode** (sparkles added over whatever is behind, e.g.
a sparkle veil in front of a wall) is available by changing four values
on the material:

1. Source blend → **One**
2. Destination blend → **One**
3. Depth write → **Off**
4. Render Queue → **Transparent (3000)** — in the material Inspector's
   Render Queue field; if you cannot see that field, open the Inspector
   ⋮ menu → **Debug**, and set **Custom Render Queue** to 3000.

In additive mode set both background colours to black (anything else adds
a coloured wash), and expect transparent overdraw + sorting cost: keep
the covered screen area small and avoid stacking several additive layers.
To return to opaque, restore Source = One, Destination = Zero,
Depth write = On, Render Queue = From Shader (-1 in Debug).

Property counts, counted from the files: skybox 54 properties, surface
58 properties, each including the two Performance toggles.

## Presets (values to copy into the material)

The web page preview has four presets; each resets the preview controls
to the defaults first, then applies its values, and the same values
apply to both routes (hero azimuth/elevation are skybox-only). Exact
values are listed there in
the "Preset values" dropdown. Defaults = **Black Multicolour Stars**.
The others: **Jewel Starfield** (sparser, bigger gold bursts),
**Pastel Bokeh Halo** (pink/purple, bokeh + hero + ring on),
**Pastel Aqua Bokeh** (teal/blue version). Colours are set by eye in
Unity (linear values); copy slider numbers exactly.

## Quest cost, plainly

Findings from the optimisation audit (read from the code, not measured;
no frame-time gain is claimed and the baseline/visual check is still
pending — if an earlier pre-optimisation copy is available, its exact
sizes/SHA-256 are recorded on the web page as the rollback reference):

- Skybox route (Background queue, depth write off) covers every pixel
  not covered by geometry, in both eyes, so its fragment cost is always
  paid, worst looking at open sky. Per pixel at defaults: cube-face
  projection, gradient pow, one fwidth for anti-shimmer, then three
  star layers. Each layer: 1 density hash (empty cells return there),
  then 5 more hashes, bigness pow, sparkle sin+pow (rate derived from
  the phase hash, no extra hash), the four-colour
  palette walk, core exp, up to 4 spike exps (branch-skipped on small
  stars) and 1 halo exp. No neighbour search — that is the big saving.
  Anti-shimmer itself is cheap (fwidth + max + division per layer).
- Gated extras — glow (2 value-noise = 8 hashes + pow), diagonal spikes
  (4 more exps), bokeh (two more cell layers), hero/ring (atan2, pow,
  8 exps, 3-channel cos; skybox only where facing the hero, surface
  over the whole object with no distance early-out) and triplanar —
  are keyword toggles: off means the code is not compiled into the
  variant and costs exactly nothing. Existing toggles were not renamed
  or converted, so saved materials keep working.
- Surface route costs only where the object is on screen. Opaque
  default: no sorting, no see-through overdraw. Additive overlay mode
  is transparent — overdraw for every covered pixel plus sorting; keep
  its screen area small. Triplanar evaluates the field 3x (≈3x UV
  mode, gated extras included), though exactly-zero projection weights
  on axis-aligned surfaces are now skipped instead of multiplied by 0.
- Exact-zero early-outs: density/brightness 0 skips all star layers;
  sparkle/white-core/diagonal/glow/bokeh/ring amount 0 skips that
  maths. Density check reuses one hash instead of computing an unused
  second component. (That pass left the default output identical; the
  sparkle defaults were raised afterwards — Sparkle amount 0.8, speed
  2, sharpness 3.5, star brightness 1.7, bright-star amount 0.45,
  spike amount 1.4, spike length 1.15 — because the original twinkle
  was too gentle to read as sparkle.)
- Opt-in Performance toggles (both shaders, Inspector, default OFF,
  change the look): "Performance: two star layers only"
  (_PerfTwoLayers) compiles out the finest layer; "Performance:
  static stars" (_PerfStaticStars) compiles out sparkle maths. Use
  only if your own Quest frame time says you need them.
- No half precision anywhere, especially the skybox: full float
  throughout (half precision visibly banded skyboxes on Quest).
- Tiny bright points alias/shimmer on Quest. The Anti-shimmer control
  clamps stars to a minimum pixel size and dims them to compensate;
  raising Pattern scale a lot makes stars sub-pixel and shimmery no
  matter what — prefer fewer, slightly larger stars.
- No fog support in either shader (sparkles stay bright through fog;
  keep scene fog subtle or accept the glow-through look).

## Limits

- Stars sit in the middle of their grid cells so no neighbour search is
  needed; extremely long spikes can clip at a cell edge. Lower Spike
  length or raise Pattern scale if you see a cut spike.
- Hero rays/ring are centred on one direction (skybox) or one UV point
  (surface); there is one hero per material.
- Not verified in Unity or on Quest yet. If the material is pink, the
  shader failed to compile — read the first Console error.
