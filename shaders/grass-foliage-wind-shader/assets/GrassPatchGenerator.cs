// ---- FIX NOTES: black stretched streaks in VRChat ----------------------
// SYMPTOM: long black triangles across the grass in VRChat. They went
//   away with the material switched to Unlit/Color.
// CAUSE: the distance-fade keep test used each VERTEX's camera distance.
//   A collapsed vertex is moved to float4(2,2,2,1), off-screen. When only
//   one vertex of a blade failed the test, the triangle stretched out to
//   that point. Black = the collapsed vertex's colours are zero.
// EVIDENCE: the streaks in a VRChat screenshot all aimed at the place
//   where (2,2) lands on screen.
// FIX (needs BOTH files):
//   1. GrassPatchGenerator.cs stores the blade root in TEXCOORD2, the
//      same value on all 3 vertices.
//   2. GrassFoliageWindQuest.shader measures the fade from that root, and
//      from the midpoint of the two eyes in VR.
//   Also: per-vertex camDist is now only computed for the cloud texture.
// AFTER UPDATING: delete and regenerate all grass. Old meshes have no
//   TEXCOORD2, so their fade would be measured from the object's origin.
// RULE: anything that decides whether to collapse a vertex must give the
//   same answer for all 3 vertices of a blade.
// STATUS: not yet compiled in Unity or tested in VRChat.
// -------------------------------------------------------------------------
//
// Grass Patch Generator — editor tool for GrassFoliageWindQuest.shader
// Unity 2022.3.22f1 / Built-in Render Pipeline / VRChat standalone Quest.
//
// Put this file anywhere under Assets/Editor/ (it must be in an Editor
// folder). Then use the menu:  Quest > Grass Patch Generator
//
// THREE WAYS TO MAKE GRASS, all one triangle per blade:
//   1. Square patch (flat ground, tileable).
//   2. LOD ring set (flat plain to the horizon, centred where players stand).
//   3. Scatter on a ground MESH (hills/slopes, holes, and exclusion zones
//      where buildings/paths sit — grass thins out at the edges instead of
//      stopping in a hard line).
//
// Every blade: 3 vertices / 1 triangle (root pair + tip), untextured.
//   - vertex colour R = height factor (0 root, 1 tip)
//   - vertex colour G = per-blade random variation
//   - vertex colour B = per-blade phase offset
//   - vertex colour A = baked light/shadow tint (1 = full light). Flat
//     routes write 1; the mesh route bakes slope (and optionally ground
//     vertex-colour) tint in here, at scatter time, so it costs nothing
//     at runtime. Quest worlds use baked lighting, and this shader does
//     not read lightmaps/light probes — the baked tint is how a shaded
//     slope gets darker grass.
//   - tangent.xyz = blade right vector, tangent.w = signed half-width
//   - UV channel 2 (TEXCOORD2) = blade root position, the SAME value on
//     all three vertices, so the shader fades/collapses a blade as one
//     unit.
//   - NO normals. Flat routes write no UV0 (~174 bytes/blade
//     uncompressed: position 36 + tangent 48 + colour 48 + root 36 +
//     16-bit indices 6). The mesh route adds UV0 (uv.x = root height)
//     so the shader can scale blade height around roots that sit at
//     different heights; that route is ~198 bytes/blade. Trade-off of
//     one triangle, plainly: no mid joint, so wind moves the tip and the
//     straight blade pivots from its root — tip sway, not a curved bend.
//
// CULLING — SECTOR CHUNKS: Unity culls per renderer, so one whole ring
// mesh is drawn even when you look the other way. The ring set is split
// into angular sectors (near 8, mid 12, far 8 = 28 chunk renderers at
// default counts) so sectors behind/outside the camera are skipped
// whole — the same directional culling the web preview does. The
// trade-off, plainly: more draw calls (28 chunks instead of 3, roughly
// half of them visible at once) in exchange for not vertex-shading the
// grass behind you every frame, in both eyes. Mesh-scatter grass is
// chunked into 8 m grid cells for the same reason. Chunks also split at
// 21,845 blades (65,535 vertices) so indices stay 16-bit. Do NOT mark
// chunks Batching Static: static batching merges them back together and
// throws the culling away.
//
// BOUNDS PADDING: wind displacement happens on the GPU and does not
// update CPU bounds, so every chunk's bounds are padded (default 1 m
// sideways, plus blade height upward) or wind-blown tips pop at screen
// edges. If you push Wind strength / Blade height scale to extremes,
// raise Bounds padding and regenerate.
//
// NON-READABLE MESHES: generated meshes are marked non-readable, so no
// CPU copy is kept in RAM at runtime (the figures above are the GPU
// copy; a readable mesh would roughly double that in system RAM). You
// cannot edit/read a generated mesh afterwards — regenerate instead.
// (Your GROUND mesh is the opposite: the mesh-scatter route reads it in
// the editor, so its import needs Read/Write ON while you generate.)
//
// RENDERER DEFAULTS: Cast Shadows Off, Receive Shadows Off (this shader
// has no shadow-receiving code — cloud shadow + baked tint are the
// shadow system; a ticked Receive Shadows box would promise something
// the shader cannot do), light/reflection probes Off, motion vectors
// Off, Occludee Static only (never Batching Static, never Occluder).
//
// DENSITY: blade-count sliders set the MAXIMUM blades baked in. The
// material Grass density slider only thins below that live; it cannot
// add blades. Denser = raise the count here and regenerate. Slider
// maxima (patch 400k; rings 300k/240k/240k) are an option, not a
// recommendation: VRChat guidance is ~250,000 triangles for the WHOLE
// Quest world including avatars. Comfortable visible grass is roughly
// 40k-80k blades on Quest 2, 80k-150k on Quest 3 (derived estimates,
// not headset measurements — Unity compile and Quest frame time are
// unverified). Defaults (19k/12k/3k rings ending at 50 m) sit well
// inside that.
//
// RADIAL FALLOFF + CONTINUOUS BLADE SIZE (rings): density per m2 falls
// from 1.8x each ring's average at its inner edge to 0.2x at its outer
// edge, eased flat at both edges, and blade size grows continuously
// with radius (x1 centre, ~x1.2 at 12 m, x1.7 around 20 m, ~x1.9 at
// 30 m, x2.8 at 50 m) with no step at a ring boundary. Stepping size
// per ring drew a visible gradient ring at dense settings; this does
// not. Falloff 0 = uniform inside each ring. Square patches stay
// uniform so tiles have no sparse-edge seams.

using System;
using System.Collections.Generic;
using UnityEditor;
using UnityEngine;
using UnityEngine.Rendering;

public class GrassPatchGenerator : EditorWindow
{
    // Shared blade settings (used by all three routes).
    private float minHeight = 0.35f;
    private float maxHeight = 0.75f;
    private float bladeWidth = 0.06f;
    private float bakedHeightVariation = 1f;
    private float bakedThicknessVariation = 1f;
    private float leanAmount = 0.25f;
    private int seed = 12345;
    private Material grassMaterial;
    private bool saveMeshAsset = true;
    private float boundsPadding = 1f; // metres, sideways; see header

    // Square patch.
    private float patchSize = 10f;
    private int bladeCount = 15000;

    // LOD ring set.
    private float ring1Radius = 12f;
    private int ring1Count = 19000;
    private float ring2Radius = 30f;
    private int ring2Count = 12000;
    private float ring3Radius = 50f;
    private int ring3Count = 3000;
    private float radialFalloff = 1f;
    private const int Ring1Sectors = 8;
    private const int Ring2Sectors = 12;
    private const int Ring3Sectors = 8;

    // Scatter on a ground mesh, with exclusion zones.
    private GameObject groundObject;
    private int meshBladeCount = 20000;
    private float maxSlope = 35f;       // degrees; steeper = no grass
    private float exclusionFeather = 0.5f; // metres of thinning at zone edges
    private float exclusionClearance = 0.15f; // metres kept clear of the footprint
    private float sinkDepth = 0.02f;    // roots sunk this far into the ground
    private float bakedTintStrength = 1f;
    private bool useGroundVertexTint = false;

    [Serializable]
    private class ExclusionZone
    {
        public GameObject obj;
        public bool circle; // false = rectangle (object bounds), true = circle
    }
    [SerializeField] private List<ExclusionZone> exclusionZones = new List<ExclusionZone>();

    private Vector2 scrollPos;

    [MenuItem("Quest/Grass Patch Generator")]
    public static void Open()
    {
        GetWindow<GrassPatchGenerator>("Grass Patch Generator");
    }

    private static int ChunksFor(int count)
    {
        return (count + MaxBladesPerChunk - 1) / MaxBladesPerChunk;
    }

    // Sectors, each splitting further if it passes the 16-bit limit.
    private static int RingChunksFor(int count, int sectors)
    {
        int perSector = (count + sectors - 1) / sectors;
        return sectors * ChunksFor(Math.Max(perSector, 1));
    }

    private void OnGUI()
    {
        scrollPos = EditorGUILayout.BeginScrollView(scrollPos);

        EditorGUILayout.HelpBox(
            "HOW THIS WORKS: this window CREATES the blade mesh. You do " +
            "not drag the grass material onto a Plane (a plane has no " +
            "blades — you would get a flat green plane). Pick ONE route: " +
            "square patch, LOD ring plain, or scatter on your ground " +
            "mesh. The grass material goes on the generated blades; " +
            "your ground underneath keeps your normal ground material.",
            MessageType.Info);

        EditorGUILayout.LabelField("Shared blade settings (all routes)", EditorStyles.boldLabel);
        minHeight = EditorGUILayout.Slider("Min blade height (m)", minHeight, 0.05f, 2f);
        maxHeight = EditorGUILayout.Slider("Max blade height (m)", maxHeight, 0.05f, 3f);
        if (maxHeight < minHeight) maxHeight = minHeight;
        bladeWidth = EditorGUILayout.Slider("Blade width at root (m)", bladeWidth, 0.01f, 0.2f);
        bakedHeightVariation = EditorGUILayout.Slider(
            "Baked random height variation", bakedHeightVariation, 0f, 1f);
        bakedThicknessVariation = EditorGUILayout.Slider(
            "Baked random thickness variation", bakedThicknessVariation, 0f, 1f);
        leanAmount = EditorGUILayout.Slider("Random resting lean", leanAmount, 0f, 1f);
        seed = EditorGUILayout.IntField("Random seed (same seed = same field)", seed);
        grassMaterial = (Material)EditorGUILayout.ObjectField(
            "Grass material (Quest/Grass Foliage Wind)", grassMaterial, typeof(Material), false);
        saveMeshAsset = EditorGUILayout.Toggle(
            "Save mesh as asset in Assets/GrassPatches", saveMeshAsset);
        boundsPadding = EditorGUILayout.Slider(
            "Bounds padding (m, stops wind pop at screen edges)", boundsPadding, 0f, 2.5f);
        EditorGUILayout.HelpBox(
            "DENSITY, PLAINLY: every blade-count slider below sets the " +
            "MAXIMUM blades baked into the mesh. The material Grass " +
            "density slider only thins below that maximum live — it " +
            "cannot add blades. To go denser, raise the count here and " +
            "regenerate. Generated meshes are non-readable (no CPU copy " +
            "kept in RAM), cast/receive no shadows, and are split into " +
            "sector/cell chunks so grass behind you is not drawn. Do " +
            "not tick Batching Static on them — that merges the chunks " +
            "back together and throws the culling away.",
            MessageType.Warning);

        GUILayout.Space(10);
        EditorGUILayout.LabelField("Route B — Square grass patch (flat ground)", EditorStyles.boldLabel);
        patchSize = EditorGUILayout.Slider("Patch size (m, square)", patchSize, 2f, 40f);
        EditorGUILayout.BeginHorizontal();
        EditorGUILayout.PrefixLabel("Density preset");
        if (GUILayout.Button("5k")) bladeCount = 5000;
        if (GUILayout.Button("15k")) bladeCount = 15000;
        if (GUILayout.Button("40k")) bladeCount = 40000;
        if (GUILayout.Button("80k")) bladeCount = 80000;
        if (GUILayout.Button("150k")) bladeCount = 150000;
        if (GUILayout.Button("300k")) bladeCount = 300000;
        EditorGUILayout.EndHorizontal();
        bladeCount = EditorGUILayout.IntSlider(
            "Grass density — max blades baked in", bladeCount, 500, 400000);
        EditorGUILayout.HelpBox(
            "This patch: " + bladeCount.ToString("N0") + " blades = " +
            bladeCount.ToString("N0") + " triangles (one per blade), " +
            ChunksFor(bladeCount) + " chunk(s) / draw call(s). " +
            "15k on a 10x10 m patch is the sensible Quest default; 5k " +
            "background, 40k hero patch near spawn only. VRChat " +
            "guidance is ~250,000 triangles for the WHOLE Quest world " +
            "including avatars, so 80k-400k in one patch is " +
            "limit-testing, not a default.",
            MessageType.Info);
        if (GUILayout.Button("Generate grass patch", GUILayout.Height(36)))
            GeneratePatch();

        GUILayout.Space(14);
        EditorGUILayout.LabelField("Route A — Horizon plain, LOD ring set (flat ground)", EditorStyles.boldLabel);
        EditorGUILayout.HelpBox(
            "Three rings centred on the generated object's origin: " +
            "dense near, sparse big clumps far, ground colour beyond " +
            "50 m. Each ring is split into angular SECTORS (near 8, " +
            "mid 12, far 8 = 28 chunks at defaults) so Unity skips " +
            "the grass behind you instead of drawing the whole disc. " +
            "Trade-off: more draw calls (roughly half the 28 visible " +
            "at once) for far fewer vertices shaded per eye. Radial " +
            "falloff + continuous blade size mean no ring boundary " +
            "shows. Place the origin where players mostly stand — " +
            "the rings do not follow the player.",
            MessageType.Info);
        ring1Radius = EditorGUILayout.Slider("Near ring radius (m)", ring1Radius, 4f, 40f);
        ring1Count = EditorGUILayout.IntSlider(
            "Near ring density — max blades baked in", ring1Count, 1000, 300000);
        ring2Radius = EditorGUILayout.Slider(
            "Mid ring outer radius (m)", ring2Radius, ring1Radius + 2f, 80f);
        ring2Count = EditorGUILayout.IntSlider(
            "Mid ring density — max blades baked in", ring2Count, 1000, 240000);
        ring3Radius = EditorGUILayout.Slider(
            "Far ring outer radius (m)", ring3Radius, ring2Radius + 5f, 160f);
        ring3Count = EditorGUILayout.IntSlider(
            "Far ring density — max blades baked in", ring3Count, 500, 240000);
        radialFalloff = EditorGUILayout.Slider(
            "Radial density falloff (thicker near centre)", radialFalloff, 0f, 1f);
        int ringTotal = ring1Count + ring2Count + ring3Count;
        int ringChunks = RingChunksFor(ring1Count, Ring1Sectors)
                       + RingChunksFor(ring2Count, Ring2Sectors)
                       + RingChunksFor(ring3Count, Ring3Sectors);
        EditorGUILayout.HelpBox(
            "Whole plain: " + ringTotal.ToString("N0") + " blades, " +
            ringTotal.ToString("N0") + " triangles, " + ringChunks +
            " sector chunk(s) / draw call(s) total (roughly half " +
            "visible at once). Recommended Quest starting total is " +
            "34,000 (19k/12k/3k). Comfortable visible grass is " +
            "roughly 40k-80k blades on Quest 2 and 80k-150k on " +
            "Quest 3 alongside avatars (estimates, not headset " +
            "measurements).",
            MessageType.None);
        if (ringTotal > 60000)
            EditorGUILayout.HelpBox(
                "HIGH DENSITY WARNING: " + ringTotal.ToString("N0") +
                " blades is " + ringTotal.ToString("N0") + " triangles. " +
                "VRChat guidance is ~250,000 triangles for the whole " +
                "Quest world including avatars. The sliders go higher " +
                "so the option exists; judge by headset frame time.",
                MessageType.Warning);
        if (GUILayout.Button("Generate LOD ring set (plain to horizon)", GUILayout.Height(36)))
            GenerateRingSet();

        GUILayout.Space(14);
        EditorGUILayout.LabelField("Route E — Scatter on a ground mesh (holes + exclusion zones)", EditorStyles.boldLabel);
        EditorGUILayout.HelpBox(
            "Grass scattered over YOUR ground mesh: follows its height " +
            "and slope, no grass where the mesh has holes, and no " +
            "grass inside exclusion zones (buildings, paths, spawn " +
            "pads) with a feathered edge so it thins out instead of " +
            "stopping in a hard bald line. Steps: 1) drag your ground " +
            "object into Ground mesh below (its import needs Read/Write " +
            "ON while generating). 2) Add one exclusion zone per " +
            "building and drag the building object in. 3) Set the " +
            "blade count. 4) Click Generate. The result is already in " +
            "place — do not move it; if the ground or buildings move, " +
            "delete it and regenerate. Tick 'Mesh-scattered grass' on " +
            "the material for this route.",
            MessageType.Info);
        groundObject = (GameObject)EditorGUILayout.ObjectField(
            "Ground mesh object", groundObject, typeof(GameObject), true);
        meshBladeCount = EditorGUILayout.IntSlider(
            "Grass density — max blades baked in", meshBladeCount, 500, 300000);
        maxSlope = EditorGUILayout.Slider(
            "Max slope for grass (degrees)", maxSlope, 5f, 80f);
        exclusionFeather = EditorGUILayout.Slider(
            "Exclusion feather width (m)", exclusionFeather, 0f, 2f);
        exclusionClearance = EditorGUILayout.Slider(
            "Exclusion clearance (m kept clear)", exclusionClearance, 0f, 2f);
        sinkDepth = EditorGUILayout.Slider(
            "Root sink depth (m)", sinkDepth, 0f, 0.2f);
        bakedTintStrength = EditorGUILayout.Slider(
            "Baked slope tint strength", bakedTintStrength, 0f, 1f);
        useGroundVertexTint = EditorGUILayout.Toggle(
            "Ground vertex colour is light/shadow tint (white = full light)",
            useGroundVertexTint);
        EditorGUILayout.LabelField("Exclusion zones (one per building/path)", EditorStyles.boldLabel);
        for (int i = 0; i < exclusionZones.Count; i++)
        {
            EditorGUILayout.BeginHorizontal();
            exclusionZones[i].obj = (GameObject)EditorGUILayout.ObjectField(
                "Zone " + (i + 1), exclusionZones[i].obj, typeof(GameObject), true);
            exclusionZones[i].circle = EditorGUILayout.ToggleLeft(
                "Circle", exclusionZones[i].circle, GUILayout.Width(60));
            if (GUILayout.Button("Remove", GUILayout.Width(64)))
            {
                exclusionZones.RemoveAt(i);
                i--;
            }
            EditorGUILayout.EndHorizontal();
        }
        if (GUILayout.Button("Add exclusion zone"))
            exclusionZones.Add(new ExclusionZone());
        EditorGUILayout.HelpBox(
            "Rectangle zones use the object's world bounds (a rotated " +
            "building clears a slightly bigger rectangle — safe, never " +
            "grass through a wall). Circle zones use the bounds centre " +
            "and largest radius — good for trees, rocks, round pads. " +
            "Chunked into 8 m cells so off-screen grass is culled. " +
            "Actual blade count can come out below the slider if much " +
            "of the ground is excluded, steep, or holes — the Console " +
            "reports the real number.",
            MessageType.None);
        if (GUILayout.Button("Generate grass on ground mesh", GUILayout.Height(36)))
            GenerateOnMesh();

        EditorGUILayout.EndScrollView();
    }

    private const int MaxBladesPerChunk = 21845; // 21845 * 3 = 65,535 verts

    private struct Blade
    {
        public Vector3 root;      // root centre (local space of the result)
        public Vector3 up;        // blade up (partially slope-aligned)
        public float height, width, facing, variation, phase, lean, tint;
        public int chunk;         // sector / grid-cell id for culling
    }

    private Blade MakeBlade(System.Random rng, Vector3 root, Vector3 up,
                            float scaleMul, int chunk)
    {
        float meanHeight = (minHeight + maxHeight) * 0.5f;
        Blade b;
        b.root = root;
        b.up = up;
        b.height = Mathf.Lerp(meanHeight,
            Mathf.Lerp(minHeight, maxHeight, (float)rng.NextDouble()),
            bakedHeightVariation) * scaleMul;
        b.width = bladeWidth *
            (1f + ((float)rng.NextDouble() - 0.5f) * 0.6f * bakedThicknessVariation)
            * scaleMul;
        b.facing = (float)(rng.NextDouble() * Math.PI * 2.0);
        b.variation = (float)rng.NextDouble();
        b.phase = (float)rng.NextDouble();
        b.lean = leanAmount * b.height * 0.35f * ((float)rng.NextDouble() - 0.3f);
        b.tint = 1f;
        b.chunk = chunk;
        return b;
    }

    // ---- Route B: square patch -------------------------------------------
    private void GeneratePatch()
    {
        var rng = new System.Random(seed);
        float half = patchSize * 0.5f;
        var blades = new List<Blade>(bladeCount);
        for (int i = 0; i < bladeCount; i++)
        {
            float x = (float)(rng.NextDouble() * patchSize - half);
            float z = (float)(rng.NextDouble() * patchSize - half);
            blades.Add(MakeBlade(rng, new Vector3(x, 0f, z), Vector3.up, 1f, 0));
        }
        // Spatial sort so split chunks occupy a coherent area.
        float cell = Mathf.Max(patchSize / 8f, 0.5f);
        blades.Sort(delegate (Blade a, Blade b)
        {
            int ka = Mathf.Clamp((int)((a.root.x + half) / cell), 0, 15) * 16
                   + Mathf.Clamp((int)((a.root.z + half) / cell), 0, 15);
            int kb = Mathf.Clamp((int)((b.root.x + half) / cell), 0, 15) * 16
                   + Mathf.Clamp((int)((b.root.z + half) / cell), 0, 15);
            return ka.CompareTo(kb);
        });
        GameObject go = BuildFromBlades(blades,
            "GrassPatch_" + bladeCount + "_" + seed, false);
        Selection.activeGameObject = go;
        Debug.Log("Grass patch generated: " + bladeCount.ToString("N0") +
            " blades (baked maximum; material Grass density thins below " +
            "it live, cannot add beyond it). Position it on flat ground, " +
            "ground plane underneath with your normal ground material.");
    }

    // ---- Route A: LOD ring set with sector chunks -------------------------
    private float BladeScaleAt(float r)
    {
        float t1 = Mathf.Clamp01((r - ring1Radius * 0.5f)
            / Mathf.Max(ring1Radius * 0.5f + (ring2Radius - ring1Radius) * 0.56f, 0.01f));
        float t2 = Mathf.Clamp01((r - ring2Radius * 0.8f)
            / Mathf.Max(ring2Radius * 0.2f + (ring3Radius - ring2Radius) * 0.9f, 0.01f));
        return 1f + 0.7f * Mathf.SmoothStep(0f, 1f, t1)
                  + 1.1f * Mathf.SmoothStep(0f, 1f, t2);
    }

    private List<Blade> MakeRing(float innerR, float outerR, int count,
                                 int sectors, int ringSeed)
    {
        var rng = new System.Random(ringSeed);
        var blades = new List<Blade>(count);
        float aFall = 0.8f * Mathf.Clamp01(radialFalloff);
        for (int i = 0; i < count; i++)
        {
            float u = (float)rng.NextDouble();
            float s = u;
            if (aFall > 0.001f)
            {
                // Invert the eased-falloff CDF by Newton iteration.
                for (int iter = 0; iter < 5; iter++)
                {
                    float cdf = (1f + aFall) * s
                        - 2f * aFall * (s * s * s - 0.5f * s * s * s * s);
                    float pdf = 1f + aFall
                        - 2f * aFall * (3f * s * s - 2f * s * s * s);
                    s = Mathf.Clamp01(s - (cdf - u) / pdf);
                }
            }
            float r = Mathf.Sqrt(Mathf.Lerp(innerR * innerR, outerR * outerR, s));
            float a = (float)(rng.NextDouble() * Math.PI * 2.0);
            float x = Mathf.Cos(a) * r;
            float z = Mathf.Sin(a) * r;
            int sector = Mathf.Clamp(
                (int)(a / (Mathf.PI * 2f) * sectors), 0, sectors - 1);
            blades.Add(MakeBlade(rng, new Vector3(x, 0f, z), Vector3.up,
                                 BladeScaleAt(r), sector));
        }
        return blades;
    }

    private void GenerateRingSet()
    {
        var parent = new GameObject("GrassPlain_LODRings");
        Undo.RegisterCreatedObjectUndo(parent, "Generate LOD ring set");
        GameObject r1 = BuildFromBlades(
            MakeRing(0f, ring1Radius, ring1Count, Ring1Sectors, seed),
            "GrassRing_Near_" + seed, false);
        GameObject r2 = BuildFromBlades(
            MakeRing(ring1Radius, ring2Radius, ring2Count, Ring2Sectors, seed + 101),
            "GrassRing_Mid_" + seed, false);
        GameObject r3 = BuildFromBlades(
            MakeRing(ring2Radius, ring3Radius, ring3Count, Ring3Sectors, seed + 202),
            "GrassRing_Far_" + seed, false);
        r1.transform.SetParent(parent.transform, false);
        r2.transform.SetParent(parent.transform, false);
        r3.transform.SetParent(parent.transform, false);
        Selection.activeGameObject = parent;
        int total = ring1Count + ring2Count + ring3Count;
        Debug.Log("LOD ring set generated: " + total.ToString("N0") +
            " blades in sector chunks (near " + Ring1Sectors + " sectors, " +
            "mid " + Ring2Sectors + ", far " + Ring3Sectors + ") so grass " +
            "behind the camera is culled. Move GrassPlain_LODRings so its " +
            "origin is where players mostly stand, Y at ground level. " +
            "Material Distance fade start/end " +
            (ring3Radius * 0.8f).ToString("0") + " / " +
            (ring3Radius * 1.2f).ToString("0") +
            " m melts the far ring into the ground (defaults 40/60).");
    }

    // ---- Route E: scatter on a ground mesh --------------------------------
    private struct GroundTri
    {
        public Vector3 a, b, c;       // world-space corners
        public Vector3 na, nb, nc;    // world-space normals
        public Color ca, cb, cc;      // vertex colours (if any)
    }

    private struct Zone
    {
        public Vector2 centre;        // world XZ
        public Vector2 halfExtents;   // rectangle half size
        public float radius;          // circle radius
        public bool circle;
    }

    // Signed distance in XZ: negative inside the footprint.
    private static float ZoneDistance(Zone z, Vector2 p)
    {
        if (z.circle)
            return Vector2.Distance(p, z.centre) - z.radius;
        Vector2 d = new Vector2(Mathf.Abs(p.x - z.centre.x),
                                Mathf.Abs(p.y - z.centre.y)) - z.halfExtents;
        float outside = new Vector2(Mathf.Max(d.x, 0f), Mathf.Max(d.y, 0f)).magnitude;
        float inside = Mathf.Min(Mathf.Max(d.x, d.y), 0f);
        return outside + inside;
    }

    private void GenerateOnMesh()
    {
        if (groundObject == null)
        {
            EditorUtility.DisplayDialog("No ground mesh",
                "Drag your ground object into the 'Ground mesh object' " +
                "slot first, then click Generate again.", "OK");
            return;
        }
        MeshFilter filter = groundObject.GetComponent<MeshFilter>();
        if (filter == null || filter.sharedMesh == null)
        {
            EditorUtility.DisplayDialog("Ground has no mesh",
                "'" + groundObject.name + "' has no MeshFilter/mesh. " +
                "Drag in the object that actually holds the ground mesh " +
                "(for a Terrain, export/convert it to a mesh first).", "OK");
            return;
        }
        Mesh groundMesh = filter.sharedMesh;
        if (!groundMesh.isReadable)
        {
            EditorUtility.DisplayDialog("Ground mesh is not readable",
                "The generator reads your ground mesh in the editor, so " +
                "its import needs Read/Write ON: click the ground model " +
                "file in the Project window, Inspector Model tab, tick " +
                "Read/Write, click Apply, then Generate again. (You can " +
                "turn it back off after generating if you will not " +
                "regenerate.)", "OK");
            return;
        }

        // World-space triangles + a coarse XZ grid so raycasts stay fast.
        Matrix4x4 mtx = groundObject.transform.localToWorldMatrix;
        Vector3[] verts = groundMesh.vertices;
        Vector3[] normals = groundMesh.normals;
        Color[] colours = groundMesh.colors;
        bool hasColours = colours != null && colours.Length == verts.Length;
        int[] tris = groundMesh.triangles;
        var groundTris = new List<GroundTri>(tris.Length / 3);
        Bounds worldBounds = new Bounds(mtx.MultiplyPoint3x4(verts[0]), Vector3.zero);
        for (int i = 0; i < verts.Length; i++)
            worldBounds.Encapsulate(mtx.MultiplyPoint3x4(verts[i]));
        for (int t = 0; t + 2 < tris.Length; t += 3)
        {
            GroundTri gt;
            gt.a = mtx.MultiplyPoint3x4(verts[tris[t]]);
            gt.b = mtx.MultiplyPoint3x4(verts[tris[t + 1]]);
            gt.c = mtx.MultiplyPoint3x4(verts[tris[t + 2]]);
            gt.na = normals.Length == verts.Length
                ? mtx.MultiplyVector(normals[tris[t]]).normalized : Vector3.up;
            gt.nb = normals.Length == verts.Length
                ? mtx.MultiplyVector(normals[tris[t + 1]]).normalized : Vector3.up;
            gt.nc = normals.Length == verts.Length
                ? mtx.MultiplyVector(normals[tris[t + 2]]).normalized : Vector3.up;
            gt.ca = hasColours ? colours[tris[t]] : Color.white;
            gt.cb = hasColours ? colours[tris[t + 1]] : Color.white;
            gt.cc = hasColours ? colours[tris[t + 2]] : Color.white;
            groundTris.Add(gt);
        }

        const float gridCell = 4f;
        var grid = new Dictionary<long, List<int>>();
        var bigTris = new List<int>();
        for (int i = 0; i < groundTris.Count; i++)
        {
            GroundTri gt = groundTris[i];
            float minX = Mathf.Min(gt.a.x, Mathf.Min(gt.b.x, gt.c.x));
            float maxX = Mathf.Max(gt.a.x, Mathf.Max(gt.b.x, gt.c.x));
            float minZ = Mathf.Min(gt.a.z, Mathf.Min(gt.b.z, gt.c.z));
            float maxZ = Mathf.Max(gt.a.z, Mathf.Max(gt.b.z, gt.c.z));
            int cx0 = Mathf.FloorToInt(minX / gridCell);
            int cx1 = Mathf.FloorToInt(maxX / gridCell);
            int cz0 = Mathf.FloorToInt(minZ / gridCell);
            int cz1 = Mathf.FloorToInt(maxZ / gridCell);
            if ((cx1 - cx0 + 1) * (cz1 - cz0 + 1) > 64)
            {
                bigTris.Add(i); // huge triangle: always tested
                continue;
            }
            for (int cx = cx0; cx <= cx1; cx++)
                for (int cz = cz0; cz <= cz1; cz++)
                {
                    long key = ((long)cx << 32) | (uint)cz;
                    List<int> list;
                    if (!grid.TryGetValue(key, out list))
                    {
                        list = new List<int>();
                        grid[key] = list;
                    }
                    list.Add(i);
                }
        }

        // Exclusion footprints from object bounds.
        var zones = new List<Zone>();
        for (int i = 0; i < exclusionZones.Count; i++)
        {
            GameObject obj = exclusionZones[i].obj;
            if (obj == null) continue;
            Bounds b;
            Renderer rend = obj.GetComponentInChildren<Renderer>();
            Collider col = obj.GetComponentInChildren<Collider>();
            if (rend != null) b = rend.bounds;
            else if (col != null) b = col.bounds;
            else b = new Bounds(obj.transform.position, obj.transform.lossyScale);
            Zone z;
            z.centre = new Vector2(b.center.x, b.center.z);
            z.halfExtents = new Vector2(b.extents.x, b.extents.z);
            z.radius = Mathf.Max(b.extents.x, b.extents.z);
            z.circle = exclusionZones[i].circle;
            zones.Add(z);
        }

        var rng = new System.Random(seed);
        var blades = new List<Blade>(meshBladeCount);
        float areaX = Mathf.Max(worldBounds.size.x, 0.01f);
        float areaZ = Mathf.Max(worldBounds.size.z, 0.01f);
        float minXb = worldBounds.min.x;
        float minZb = worldBounds.min.z;
        float cosMaxSlope = Mathf.Cos(maxSlope * Mathf.Deg2Rad);

        // Jittered-grid candidate passes (deterministic from the seed).
        // Later passes are finer and only run if holes/exclusions/slope
        // rejected too many candidates to reach the requested count.
        for (int pass = 0; pass < 4 && blades.Count < meshBladeCount; pass++)
        {
            float densityBoost = 1.5f * Mathf.Pow(2f, pass);
            float spacing = Mathf.Sqrt(areaX * areaZ
                / Mathf.Max(meshBladeCount * densityBoost, 1f));
            int nx = Mathf.Max(1, Mathf.CeilToInt(areaX / spacing));
            int nz = Mathf.Max(1, Mathf.CeilToInt(areaZ / spacing));
            var candidates = new List<Vector2>(nx * nz);
            for (int ix = 0; ix < nx; ix++)
                for (int iz = 0; iz < nz; iz++)
                {
                    float x = minXb + (ix + (float)rng.NextDouble()) * spacing;
                    float z = minZb + (iz + (float)rng.NextDouble()) * spacing;
                    candidates.Add(new Vector2(x, z));
                }
            // Deterministic shuffle so a shortfall thins evenly.
            for (int i = candidates.Count - 1; i > 0; i--)
            {
                int j = rng.Next(i + 1);
                Vector2 tmp = candidates[i];
                candidates[i] = candidates[j];
                candidates[j] = tmp;
            }

            for (int ci = 0; ci < candidates.Count && blades.Count < meshBladeCount; ci++)
            {
                Vector2 p = candidates[ci];

                // Exclusion zones: clear inside, feathered thinning outside.
                float sd = float.MaxValue;
                for (int zi = 0; zi < zones.Count; zi++)
                    sd = Mathf.Min(sd, ZoneDistance(zones[zi], p));
                if (sd < exclusionClearance) continue;
                float featherT = exclusionFeather > 0.001f
                    ? Mathf.Clamp01((sd - exclusionClearance) / exclusionFeather)
                    : 1f;
                float acceptProb = featherT * featherT * (3f - 2f * featherT);
                if ((float)rng.NextDouble() > acceptProb) continue;
                float scaleMul = Mathf.Lerp(0.35f, 1f, featherT);

                // Highest ground triangle under this point (holes = no hit).
                long key = ((long)Mathf.FloorToInt(p.x / gridCell) << 32)
                         | (uint)Mathf.FloorToInt(p.y / gridCell);
                float bestY = float.MinValue;
                Vector3 bestNormal = Vector3.up;
                Color bestColour = Color.white;
                bool hit = false;
                List<int> cellTris;
                grid.TryGetValue(key, out cellTris);
                for (int listPass = 0; listPass < 2; listPass++)
                {
                    List<int> list = listPass == 0 ? cellTris : bigTris;
                    if (list == null) continue;
                    for (int ti = 0; ti < list.Count; ti++)
                    {
                        GroundTri gt = groundTris[list[ti]];
                        float denom = (gt.b.z - gt.c.z) * (gt.a.x - gt.c.x)
                                    + (gt.c.x - gt.b.x) * (gt.a.z - gt.c.z);
                        if (Mathf.Abs(denom) < 1e-9f) continue; // vertical tri
                        float wa = ((gt.b.z - gt.c.z) * (p.x - gt.c.x)
                                  + (gt.c.x - gt.b.x) * (p.y - gt.c.z)) / denom;
                        float wb = ((gt.c.z - gt.a.z) * (p.x - gt.c.x)
                                  + (gt.a.x - gt.c.x) * (p.y - gt.c.z)) / denom;
                        float wc = 1f - wa - wb;
                        if (wa < -0.001f || wb < -0.001f || wc < -0.001f) continue;
                        float y = wa * gt.a.y + wb * gt.b.y + wc * gt.c.y;
                        if (y <= bestY) continue;
                        bestY = y;
                        bestNormal = (gt.na * wa + gt.nb * wb + gt.nc * wc).normalized;
                        bestColour = gt.ca * wa + gt.cb * wb + gt.cc * wc;
                        hit = true;
                    }
                }
                if (!hit) continue;                       // hole in the mesh
                if (bestNormal.y < cosMaxSlope) continue; // too steep

                // Partially slope-aligned up: fully aligned looks combed.
                Vector3 up = Vector3.Lerp(Vector3.up, bestNormal, 0.5f).normalized;
                Vector3 root = new Vector3(p.x, bestY, p.y) - up * sinkDepth;
                int cellX = Mathf.FloorToInt(p.x / 8f) + 5000;
                int cellZ = Mathf.FloorToInt(p.y / 8f) + 5000;
                Blade blade = MakeBlade(rng, root, up, scaleMul,
                                        cellX * 10000 + cellZ);
                // Baked tint: slope shading (+ optional ground vertex tint).
                float tint = Mathf.Lerp(1f,
                    Mathf.Clamp01(0.55f + 0.45f * bestNormal.y),
                    bakedTintStrength);
                if (useGroundVertexTint && hasColours)
                {
                    float lum = bestColour.r * 0.299f + bestColour.g * 0.587f
                              + bestColour.b * 0.114f;
                    tint *= Mathf.Lerp(1f, Mathf.Clamp01(lum), bakedTintStrength);
                }
                blade.tint = Mathf.Clamp01(tint);
                blades.Add(blade);
            }
        }

        if (blades.Count == 0)
        {
            EditorUtility.DisplayDialog("No grass placed",
                "Nothing was scattered. Check: the ground object is the " +
                "actual ground mesh, exclusion zones do not cover the " +
                "whole ground, and Max slope is not smaller than your " +
                "ground's slope.", "OK");
            return;
        }

        GameObject go = BuildFromBlades(blades,
            "GrassOnMesh_" + blades.Count + "_" + seed, true);
        Selection.activeGameObject = go;
        Debug.Log("Grass on ground mesh generated: " + blades.Count.ToString("N0") +
            " blades placed (slider asked for " + meshBladeCount.ToString("N0") +
            "; holes, steep slope and exclusion zones reject candidates), " +
            zones.Count + " exclusion zone(s) with " +
            exclusionFeather.ToString("0.00") + " m feather. It is already " +
            "in place in world space — do not move/rotate/scale it. Tick " +
            "'Mesh-scattered grass' on the material. If the ground or " +
            "buildings move, delete this and regenerate.");
        if (grassMaterial != null && !grassMaterial.IsKeywordEnabled("_MESH_SCATTER"))
            Debug.LogWarning("Reminder: tick 'Mesh-scattered grass' on the " +
                grassMaterial.name + " material, or blade height scaling " +
                "will be wrong on slopes.");
    }

    // ---- Shared mesh building ----------------------------------------------
    // Groups blades by chunk id (ring sector / 8 m cell / whole patch),
    // splits groups at the 16-bit limit, pads bounds for wind, marks
    // meshes non-readable, and sets honest renderer defaults.
    private GameObject BuildFromBlades(List<Blade> blades, string rootName,
                                       bool writeRootHeightUV)
    {
        var groups = new Dictionary<int, List<Blade>>();
        var order = new List<int>();
        for (int i = 0; i < blades.Count; i++)
        {
            List<Blade> list;
            if (!groups.TryGetValue(blades[i].chunk, out list))
            {
                list = new List<Blade>();
                groups[blades[i].chunk] = list;
                order.Add(blades[i].chunk);
            }
            list.Add(blades[i]);
        }
        order.Sort();

        int totalChunks = 0;
        for (int i = 0; i < order.Count; i++)
            totalChunks += ChunksFor(groups[order[i]].Count);

        GameObject rootGo = null;
        if (totalChunks > 1)
        {
            rootGo = new GameObject(rootName);
            Undo.RegisterCreatedObjectUndo(rootGo, "Generate grass");
        }

        for (int gi = 0; gi < order.Count; gi++)
        {
            List<Blade> group = groups[order[gi]];
            int subChunks = ChunksFor(group.Count);
            for (int sub = 0; sub < subChunks; sub++)
            {
                int start = sub * MaxBladesPerChunk;
                int count = Mathf.Min(MaxBladesPerChunk, group.Count - start);
                string chunkName = totalChunks == 1 ? rootName
                    : rootName + "_chunk" + gi + (subChunks > 1 ? "_" + sub : "");
                GameObject go = BuildChunk(group, start, count, chunkName,
                                           writeRootHeightUV);
                if (rootGo != null)
                    go.transform.SetParent(rootGo.transform, false);
                else
                    rootGo = go;
            }
        }

        Undo.RegisterCreatedObjectUndo(rootGo, "Generate grass");
        return rootGo;
    }

    private GameObject BuildChunk(List<Blade> blades, int start, int count,
                                  string chunkName, bool writeRootHeightUV)
    {
        var vertices = new Vector3[count * 3];
        var tangents = new Vector4[count * 3];
        var colours = new Color[count * 3];
        var bladeRoots = new Vector3[count * 3];
        var uvs = writeRootHeightUV ? new Vector2[count * 3] : null;
        var triangles = new int[count * 3];
        float maxHeightInChunk = 0f;

        for (int i = 0; i < count; i++)
        {
            Blade b = blades[start + i];
            if (b.height > maxHeightInChunk) maxHeightInChunk = b.height;
            Vector3 facingDir = new Vector3(Mathf.Cos(b.facing), 0f, Mathf.Sin(b.facing));
            Vector3 right = Vector3.Cross(b.up, facingDir);
            if (right.sqrMagnitude < 0.0001f) right = Vector3.right;
            right.Normalize();
            Vector3 leanDir = Vector3.Cross(right, b.up).normalized;
            float halfWidth = b.width * 0.5f;
            int v = i * 3;

            vertices[v]     = b.root - right * halfWidth;
            vertices[v + 1] = b.root + right * halfWidth;
            vertices[v + 2] = b.root + leanDir * b.lean + b.up * b.height;
            tangents[v]     = new Vector4(right.x, right.y, right.z, -halfWidth);
            tangents[v + 1] = new Vector4(right.x, right.y, right.z, halfWidth);
            tangents[v + 2] = new Vector4(right.x, right.y, right.z, 0f);
            colours[v]     = new Color(0f, b.variation, b.phase, b.tint);
            colours[v + 1] = new Color(0f, b.variation, b.phase, b.tint);
            colours[v + 2] = new Color(1f, b.variation, b.phase, b.tint);
            // Same anchor on all three vertices: the shader's distance
            // fade uses it, so a blade is kept or collapsed as a whole.
            bladeRoots[v] = bladeRoots[v + 1] = bladeRoots[v + 2] = b.root;
            if (uvs != null)
            {
                // uv.x = root height, so the shader scales blade height
                // around the root even when roots sit at different heights.
                uvs[v]     = new Vector2(b.root.y, 0f);
                uvs[v + 1] = new Vector2(b.root.y, 0f);
                uvs[v + 2] = new Vector2(b.root.y, 1f);
            }
            triangles[v] = v; triangles[v + 1] = v + 1; triangles[v + 2] = v + 2;
        }

        var mesh = new Mesh();
        mesh.name = chunkName;
        mesh.indexFormat = IndexFormat.UInt16;
        mesh.SetVertices(vertices);
        mesh.SetTangents(tangents);
        mesh.SetColors(colours);
        if (uvs != null) mesh.SetUVs(0, new List<Vector2>(uvs));
        mesh.SetUVs(2, new List<Vector3>(bladeRoots)); // TEXCOORD2
        mesh.SetTriangles(triangles, 0);
        mesh.RecalculateBounds();
        // Pad bounds: GPU wind displacement does not update CPU bounds.
        Bounds bounds = mesh.bounds;
        bounds.extents += new Vector3(boundsPadding,
                                      maxHeightInChunk + 0.25f,
                                      boundsPadding);
        mesh.bounds = bounds;

        if (saveMeshAsset)
        {
            if (!AssetDatabase.IsValidFolder("Assets/GrassPatches"))
                AssetDatabase.CreateFolder("Assets", "GrassPatches");
            string path = AssetDatabase.GenerateUniqueAssetPath(
                "Assets/GrassPatches/" + mesh.name + ".asset");
            AssetDatabase.CreateAsset(mesh, path);
            AssetDatabase.SaveAssets();
            // Non-readable: no CPU copy kept in RAM at runtime.
            var so = new SerializedObject(mesh);
            SerializedProperty readable = so.FindProperty("m_IsReadable");
            if (readable != null)
            {
                readable.boolValue = false;
                so.ApplyModifiedPropertiesWithoutUndo();
                EditorUtility.SetDirty(mesh);
                AssetDatabase.SaveAssets();
            }
        }
        else
        {
            mesh.UploadMeshData(true); // non-readable, GPU copy only
        }

        var go = new GameObject(chunkName);
        var filter = go.AddComponent<MeshFilter>();
        filter.sharedMesh = mesh;
        var renderer = go.AddComponent<MeshRenderer>();
        if (grassMaterial != null)
        {
            renderer.sharedMaterial = grassMaterial;
        }
        else
        {
            Debug.LogWarning("No grass material assigned in the generator " +
                "window. Drag your Quest/Grass Foliage Wind material onto " +
                "the grass chunk objects (pink grass = no material).");
        }
        renderer.shadowCastingMode = ShadowCastingMode.Off;
        renderer.receiveShadows = false; // shader has no shadow receiving
        renderer.lightProbeUsage = LightProbeUsage.Off;
        renderer.reflectionProbeUsage = ReflectionProbeUsage.Off;
        renderer.motionVectorGenerationMode = MotionVectorGenerationMode.ForceNoMotion;
        renderer.allowOcclusionWhenDynamic = true;
        // Occludee only: NEVER Batching Static (merges chunks, kills
        // sector culling) and never Occluder (grass occludes nothing).
        GameObjectUtility.SetStaticEditorFlags(go, StaticEditorFlags.OccludeeStatic);
        return go;
    }
}
