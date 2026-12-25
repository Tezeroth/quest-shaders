# Heat Distortion — VRChat Quest (library #50)

Two shaders for the shimmering air above a fire, for **Unity 2022.3.22f1,
Built-in Render Pipeline, VRChat Worlds SDK 3.10.6, standalone Quest**.
They are not drop-in compatible with URP or HDRP.

- **HeatShimmer.shader — Tier 1 (default).** A fake shimmer: one open cylinder
  above the heat source, ONE fetch of a tileable RG noise texture modulating
  a faint alpha veil (peak alpha 0.06 default). No scene copy, one small
  transparent draw. It does **not** bend the background behind it. Ship this
  unless you have profiled Tier 2 on a headset.
- **HeatDistortion.shader — Tier 2 (opt-in).** True refraction through ONE
  shared, named GrabPass (`GrabPass { "_HeatGrabTexture" }`). Bends the real
  background. Costs at least one full-frame copy per frame per camera.

Both shaders share the same property names, units, ranges and defaults for
every shared concept, so tuning a look in Tier 1 carries over to Tier 2.

## Corrected parameters — read this first

The previously shipped values came from a full-screen desktop teaching demo
whose units were fractions of screen height. On this sub-metre volume its
effective scroll was only about 0.09–0.10 UV/s — the "far too slow" fault.
The corrected definitions, identical in both shaders:

- **Canonical volume:** height **0.75 m** (`_VolumeHeight`), base radius
  ≈0.30 m, top radius ≈0.42 m (a plume widens as it rises).
- **`_ScrollSpeed` is a true UV/s translation** of the pattern:
  `sampleUV = uv + float2(_ScrollSpeed.x, -_ScrollSpeed.y) * time`, then
  `noise = tex(_NoiseTex, sampleUV * _NoiseScale)`. A feature's world rise
  speed = `_ScrollSpeed.y × _VolumeHeight`. Default rise **1.0 m/s** ÷
  0.75 m = **`_ScrollSpeed` (0, 1.33) UV/s**. If you resize the volume, set
  `_ScrollSpeed.y = rise (m/s) / _VolumeHeight`.
- **`_NoiseScale` 14** (range 12–16).
- **`_FalloffPower` 1.7** (range 1.0–2.5): distortion **strength** fades with
  height as `pow(1 − v, _FalloffPower)`, derived from the plume centreline
  temperature falloff (∝ height^−5/3). The scroll **speed** does not fade —
  plume velocity falls only as height^−1/3.
- Tier 1's mask is a **centre/chord mask** (longest optical path through the
  centre of the silhouette), **not** fresnel — an edge-strong fresnel mask is
  physically backwards for this volume.

## Shared setup (both tiers)

1. Make a folder `Assets/Shaders` and drag the shader file(s) into it.
   Check the Console for red errors — none expected.
2. Make one **tileable RG noise texture, 256×256**: two independent noise
   channels stored in R and G (soft blobs, no hard shapes), Wrap Mode =
   **Repeat**, mipmaps **on**. Both tiers fetch this one texture once per
   fragment. One texture is shared by every fire in the world.
3. Build the heat column: an **open cylinder, no caps**, base radius
   ≈0.30 m, top radius ≈0.42 m, **height 0.75 m**, base sitting at the
   **flame tips**, not the logs. 12–16 radial segments is plenty. UV
   **v = 0 at the base, 1 at the top** — the height falloff depends on it.
4. Create a material, set its Shader dropdown to **Quest → HeatShimmer**
   (Tier 1) or **Quest → HeatDistortion** (Tier 2), assign the noise texture
   to **Noise texture** (`_NoiseTex`), and drag the material onto the
   cylinder.
5. Keep the total transparent layers over any pixel (flame + smoke + heat)
   at about 3 or fewer — alpha fill is the mobile GPU's weak point.

## Tier 1 values (HeatShimmer, 7 properties)

- **Noise texture** (`_NoiseTex`) — the shared tileable RG noise texture.
- **Peak alpha** (`_PeakAlpha`) **0.06** default, property range 0–0.12.
  The working **design range is 0.02–0.12 — a derived design range; no
  published literature source exists for a fake-tier peak alpha.** Validate
  on device. At 0 the effect is off (the noise fetch is skipped).
- **Shimmer contrast** (`_ShimmerContrast`) **0.05** default, range
  0–0.15. The veil's brightness swings ± this amount with the noise field;
  without it a flat-alpha cylinder reads as smoke, not heat.
- **Noise scale** (`_NoiseScale`) **14**, range 12–16.
- **Scroll speed** (`_ScrollSpeed`) **(0, 1.33)** UV/s — see the formula above.
- **Falloff power** (`_FalloffPower`) **1.7**, range 1.0–2.5.
- **Volume height** (`_VolumeHeight`) **0.75 m**, range 0.3–1.5 m. Scaling
  reference for the scroll formula.
- Render state (set in the shader): Queue Transparent, Blend SrcAlpha /
  OneMinusSrcAlpha, ZWrite Off, ZTest LEqual, Cull Off. No GrabPass.
- The fake reads well against dark or busy backgrounds. It fails visibly
  when a sharp, bright, straight edge (fence line, window frame, a player's
  silhouette) sits behind the column in daylight — the edge will not wobble.

## Tier 2 values and rules (HeatDistortion, 7 properties)

- **Noise texture** (`_NoiseTex`) — the same shared RG noise texture.
- **Mask texture** (`_MaskTexture`) — **mandatory guide**: its R channel
  multiplies the distortion on top of the height falloff. Default white =
  mask 1 everywhere; paint it (fading to black at the edges) for shaped
  columns. An unmasked volume shows a hard silhouette edge.
- **Strength** (`_Strength`) **0.016** default, range **0–0.030**, in
  **screen-UV units only**, applied as
  `grabPos.xy += noise × _Strength × mask × grabPos.w` before `tex2Dproj`.
  Projective-unit strengths (the 1.0–10 style in some tutorials) are a
  different unit system — never copy them into this property.
- **Noise scale, Scroll speed, Falloff power, Volume height** — identical
  names, ranges and defaults to Tier 1.
- **Output alpha = 1, Blend Off.** The pass replaces the pixel with the
  displaced scene sample; alpha-blending a grab sample double-blends the
  background and halves the apparent strength.
- Render state: Queue **Transparent (3000)** minimum, ZWrite Off,
  **ZTest LEqual**, Cull Off, full single-pass-instancing stereo macro set,
  grab UVs from `ComputeGrabScreenPos` + `tex2Dproj`.

Rules, every time:

1. **One grab only.** The shader's grab is named `_HeatGrabTexture`. Never
   rename it, never use the unnamed `GrabPass { }`, never add a second grab
   name — each is another full-frame copy per camera.
2. **Render Queue 3000 or above** on every material that uses the grab. A
   grab material queued below 3000 runs the grab too early and breaks every
   other use of the shared grab in the scene.
3. **Built-in RP GrabPass has NO resolution control** — the grab is the
   full frame buffer. There is no downsampled form in this pipeline.
4. **No blur passes, no second distortion stack** on top of the grab.
5. The grab contains only what was drawn **before** it in the queue:
   opaques yes; flames, smoke and other transparents drawn later are not in
   it and cannot be bent. Overlapping distortion columns do not refract
   each other.
6. **Setting `_Strength` to 0 does not stop the grab.** To remove the cost,
   remove the material or the mesh.

## Tier 2 cost — honest figures

- **No published GrabPass frame time in a shipped VRChat Quest world
  exists.** Nothing better is available; do not treat the numbers below as
  a measurement of this shader.
- **≈1.1 ms** — a **measured floor**: the cost of a trivial full-screen copy
  pass on Quest 3 (Vulkanised 2026, GPU-Driven Rendering on Quest 2/3).
  Budget at least this, plus the distortion pass's own overdraw.
- **≈3.4 GB/s at 72 Hz** — a **derived estimate**: one extra full-screen
  pass (store + read-back) of the Quest 3 default eye buffer
  (1680×1760 per eye, RGBA8). ≈4.3 GB/s at 90 Hz. Frame budget is 13.9 ms
  at 72 Hz (11.1 ms at 90 Hz).

## Tier 2 acceptance test — do not skip

> Profile on a **real Quest 3**, in the **actual world** (VRChat Android
> build), worst case: standing close so the column fills as much screen as
> it ever will, **mirror on**, **several avatars present**. If the world is
> not holding **72 Hz (13.9 ms)** with headroom, **Tier 2 does not ship** —
> swap the material back to Tier 1.

Mirrors and other world cameras re-render the scene and can re-trigger the
grab in their own view, so test with the mirror on, and test the fire **in
front of** the mirror — a grab shader can sample flipped or doubled in a
mirror view.

**Test on device — historical bug:** Unity Issue Tracker **1341356**
recorded GrabPass shaders producing broken pink textures on Quest 2 under
Single Pass Stereo, with repro on Unity **2019.4–2021.2**. Whether it
affects **2022.3.22f1 is unverified** — check both eyes on a real headset
before shipping Tier 2.

## Not verified

Unity 2022.3.22f1 compile, VRChat upload, Quest frame time and both-eyes
(single-pass instanced) behaviour have **not** been run for these shaders.
The shaders carry the full SPS-I macro set and use `ComputeGrabScreenPos`,
but the headset check is yours: build for Android, stand in front of the
fire, lean in, and look at it in the mirror.
