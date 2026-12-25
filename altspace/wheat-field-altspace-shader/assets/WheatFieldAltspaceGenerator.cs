// Wheat Field Generator - editor-only tool for Altspace/Wheat Field
// (AltspaceVR only, SideQuest Creator SDK 4.0.46, Unity
// 6000.3.21f1, URP 17.4.0, standalone Quest assumed).
//
// IMPORTANT: this file must live in an Editor folder, exactly
// Assets/Editor/WheatFieldAltspaceGenerator.cs (it is also wrapped
// in UNITY_EDITOR as a safety net). It runs only inside the Unity
// editor to build the stalk meshes; C# does not run in, and this
// file is not uploaded with, the published Altspace world. The
// generated mesh assets, material and GameObjects are what the
// Creator SDK Builder builds in. Menu: Tools > Altspace Wheat >
// Wheat Field Generator. These downloads are NOT interchangeable
// with the VRChat Built-in version (Quest/Wheat Field).
//
// What it builds: merged sector-chunk meshes of thin-rectangle wheat
// stalks for the Altspace/Wheat Field shader. Each stalk is a 5-row
// strip (10 vertices, 8 triangles): narrow stem, wider seed head near
// the top, pointed tip. Sectors are separate GameObjects so Unity
// frustum-culls the chunks behind the camera whole (one draw call per
// visible chunk). Chunks split automatically at the 16-bit index
// limit. GPU wind displacement does not update CPU bounds, so every
// chunk's bounds are padded (default 1 m sideways) to stop stalks
// popping at screen edges when the wind bends them.
//
// Routes:
//   A. LOD ring set (default) - dense stalks near the centre, sparser
//      but bigger stalks in the mid/far rings (clump illusion), so a
//      field reads to the distance fade without paying near density
//      everywhere. Put the ring parent where the player stands.
//   B. Square patch - one bounded rectangular field area, split into
//      grid-cell chunks for culling. Use for a field beside a path,
//      a garden plot, or several patches placed by hand.
//
// The field is FLAT: roots sit at local Y = 0 of the generated
// parent. Position the parent at ground level. This generator does
// not scatter over sloped terrain and does not place the ground -
// put your own ground plane underneath with its normal ground
// material (e.g. Altspace/Textured Grass Ground); the wheat
// material goes only on the generated stalk meshes.
//
// Vertex data written per stalk (read by WheatFieldAltspaceURP.shader):
//   colour R = height factor (0 root .. 1 tip, per strip row)
//   colour G = per-stalk random variation, B = per-stalk phase
//   colour A = baked tint (1 = full light; flat field, no slope tint)
//   tangent xyz = stalk right vector, w = signed half-width offset
// No normals, no UVs: the shader does not read them.
//
// Density is baked in: the counts below are the MAXIMUM stalks in the
// mesh. The material's Wheat density slider only thins below that
// maximum live; regenerate to change the maximum. Budget guide:
// 8 triangles and 10 vertices per stalk, stereo vertex-shades every
// stalk twice (both eyes), a full mirror doubles rendering again.
// Altspace scene-size checklist warns above ~1,000,000 triangles for
// the whole world - a ceiling, not a target. The default ring set
// bakes 14,900 stalks (119,200 triangles total, roughly half visible
// at once after sector culling, before the distance fade) - derived
// estimate, not a headset measurement. Unity compile, generator
// run, Altspace upload and Quest frame time are unverified; test on
// a standalone Quest, both eyes.
#if UNITY_EDITOR
using System;
using System.Collections.Generic;
using UnityEditor;
using UnityEngine;
using UnityEngine.Rendering;

public class WheatFieldAltspaceGenerator : EditorWindow
{
    // Shared stalk settings (used by both routes).
    private float minHeight = 0.75f;
    private float maxHeight = 1.15f;
    private float stemWidth = 0.016f;   // full stem width, metres
    private float headWidth = 0.06f;    // full seed-head width, metres
    private float leanAmount = 0.18f;   // random lean, fraction of height
    private int seed = 12345;
    private Material wheatMaterial;
    private bool saveMeshAsset = true;
    private float boundsPadding = 1f;   // metres, sideways; see header

    // Route A: LOD ring set.
    private float ring1Radius = 12f;
    private int ring1Count = 9000;
    private float ring2Radius = 30f;
    private int ring2Count = 4500;
    private float ring3Radius = 50f;
    private int ring3Count = 1400;
    private float radialFalloff = 1f;
    private const int Ring1Sectors = 8;
    private const int Ring2Sectors = 12;
    private const int Ring3Sectors = 8;

    // Route B: square patch.
    private float patchSize = 20f;
    private int patchCount = 6000;
    private float patchCellSize = 10f;  // grid cell edge for culling chunks

    private Vector2 scrollPos;

    // 10 vertices per stalk; keep chunks inside 16-bit indices.
    private const int MaxStalksPerChunk = 6000;

    // Strip rows: height factor and width as a fraction of head width.
    // Stem rows use stem width instead (see BuildStalk).
    private static readonly float[] RowHeight = { 0f, 0.5f, 0.68f, 0.86f, 1f };
    private static readonly float[] RowHeadFrac = { 0f, 0f, 0.55f, 1f, 0.08f };

    [MenuItem("Tools/Altspace Wheat/Wheat Field Generator")]
    public static void Open()
    {
        GetWindow<WheatFieldAltspaceGenerator>("Wheat Field Generator (Altspace)");
    }

    private static int ChunksFor(int count)
    {
        return (count + MaxStalksPerChunk - 1) / MaxStalksPerChunk;
    }

    private static int RingChunksFor(int count, int sectors)
    {
        int perSector = (count + sectors - 1) / sectors;
        return sectors * ChunksFor(Math.Max(perSector, 1));
    }

    private void OnGUI()
    {
        scrollPos = EditorGUILayout.BeginScrollView(scrollPos);

        EditorGUILayout.LabelField("Stalk shape (both routes)",
            EditorStyles.boldLabel);
        minHeight = EditorGUILayout.Slider(
            "Min stalk height (m)", minHeight, 0.2f, 2.5f);
        maxHeight = EditorGUILayout.Slider(
            "Max stalk height (m)", maxHeight, 0.2f, 3f);
        if (maxHeight < minHeight) maxHeight = minHeight;
        stemWidth = EditorGUILayout.Slider(
            "Stem width (m, full width)", stemWidth, 0.004f, 0.08f);
        headWidth = EditorGUILayout.Slider(
            "Seed head width (m, full width)", headWidth, 0.01f, 0.2f);
        leanAmount = EditorGUILayout.Slider(
            "Random lean (fraction of height)", leanAmount, 0f, 0.6f);
        seed = EditorGUILayout.IntField("Random seed", seed);
        wheatMaterial = (Material)EditorGUILayout.ObjectField(
            "Wheat material (Altspace/Wheat Field)",
            wheatMaterial, typeof(Material), false);
        saveMeshAsset = EditorGUILayout.Toggle(
            "Save meshes as assets (Assets/WheatFields)", saveMeshAsset);
        boundsPadding = EditorGUILayout.Slider(
            "Bounds padding (m, stops wind pop at screen edges)",
            boundsPadding, 0f, 2.5f);
        if (wheatMaterial == null)
        {
            EditorGUILayout.HelpBox(
                "No wheat material assigned: chunks will be generated " +
                "with no material. Create one from shader " +
                Altspace/Wheat Field and assign it here, or assign it " +
                "to the generated chunks afterwards.",
                MessageType.Warning);
        }

        EditorGUILayout.Space();
        EditorGUILayout.LabelField("Route A — LOD ring set (default)",
            EditorStyles.boldLabel);
        ring1Radius = EditorGUILayout.Slider(
            "Near ring radius (m)", ring1Radius, 2f, 40f);
        ring1Count = EditorGUILayout.IntSlider(
            "Near ring stalks", ring1Count, 0, 60000);
        ring2Radius = EditorGUILayout.Slider(
            "Mid ring radius (m)", ring2Radius, 4f, 80f);
        ring2Count = EditorGUILayout.IntSlider(
            "Mid ring stalks (bigger stalks)", ring2Count, 0, 60000);
        ring3Radius = EditorGUILayout.Slider(
            "Far ring radius (m)", ring3Radius, 8f, 120f);
        ring3Count = EditorGUILayout.IntSlider(
            "Far ring stalks (biggest stalks)", ring3Count, 0, 60000);
        radialFalloff = EditorGUILayout.Slider(
            "Radial density falloff (0 = even, 1 = dense centre)",
            radialFalloff, 0f, 1f);
        int ringTotal = ring1Count + ring2Count + ring3Count;
        int ringChunks = RingChunksFor(ring1Count, Ring1Sectors)
                       + RingChunksFor(ring2Count, Ring2Sectors)
                       + RingChunksFor(ring3Count, Ring3Sectors);
        EditorGUILayout.HelpBox(
            "Ring set total: " + ringTotal.ToString("N0") + " stalks, "
            + (ringTotal * 8).ToString("N0") + " triangles baked, "
            + ringChunks + " sector chunks (draw calls before culling; "
            + "roughly half visible at once). Altspace scene-size "
            + "checklist warns above ~1,000,000 triangles for the "
            + "whole world, and stereo shades every vertex twice - "
            + "judge by Quest frame time, both eyes. Mid/far stalks "
            + "are baked bigger (clump illusion) so the field reads "
            + "at distance.",
            MessageType.Info);
        if (GUILayout.Button("Generate LOD ring set (Route A)"))
            GenerateRingSet();

        EditorGUILayout.Space();
        EditorGUILayout.LabelField("Route B — square patch",
            EditorStyles.boldLabel);
        patchSize = EditorGUILayout.Slider(
            "Patch size (m, square)", patchSize, 2f, 100f);
        patchCount = EditorGUILayout.IntSlider(
            "Patch stalks", patchCount, 0, 120000);
        patchCellSize = EditorGUILayout.Slider(
            "Culling cell size (m)", patchCellSize, 4f, 40f);
        int cellsPerSide = Mathf.Max(1,
            Mathf.CeilToInt(patchSize / patchCellSize));
        EditorGUILayout.HelpBox(
            "Patch total: " + patchCount.ToString("N0") + " stalks, "
            + (patchCount * 8).ToString("N0") + " triangles baked, up "
            + "to " + (cellsPerSide * cellsPerSide)
            + " grid-cell chunks (draw calls before culling).",
            MessageType.Info);
        if (GUILayout.Button("Generate square patch (Route B)"))
            GeneratePatch();

        EditorGUILayout.Space();
        EditorGUILayout.HelpBox(
            "The field is flat: roots at local Y = 0. Position the "
            + "generated parent at ground level, and put your own "
            + "ground plane underneath with its normal ground "
            + "material. This generator is editor-only and is not "
            + "uploaded with the world.",
            MessageType.None);

        EditorGUILayout.EndScrollView();
    }

    private struct Stalk
    {
        public Vector3 root;      // root centre (local space of result)
        public float height;      // metres
        public float widthScale;  // ring clump-illusion multiplier
        public float facing;      // radians
        public Vector2 lean;      // lean offset at tip, metres
        public float variation;   // colour G
        public float phase;       // colour B
        public int chunk;         // sector / grid-cell id for culling
    }

    private void GenerateRingSet()
    {
        var rng = new System.Random(seed);
        var stalks = new List<Stalk>(ring1Count + ring2Count + ring3Count);
        int chunkBase = 0;
        AddRing(stalks, rng, 0f, ring1Radius, ring1Count,
                Ring1Sectors, 1f, 1f, ref chunkBase);
        AddRing(stalks, rng, ring1Radius, ring2Radius, ring2Count,
                Ring2Sectors, 1.15f, 1.5f, ref chunkBase);
        AddRing(stalks, rng, ring2Radius, ring3Radius, ring3Count,
                Ring3Sectors, 1.3f, 2.4f, ref chunkBase);

        GameObject parent = BuildChunks(stalks, "Wheat Field (rings)");
        Undo.RegisterCreatedObjectUndo(parent, "Generate wheat ring set");
        Selection.activeGameObject = parent;
        Debug.Log("Wheat Field: generated ring set, " + stalks.Count
            + " stalks (" + (stalks.Count * 8) + " triangles). "
            + "Position the parent at ground level; ground plane "
            + "underneath keeps its own material.");
    }

    private void AddRing(List<Stalk> stalks, System.Random rng,
        float innerRadius, float outerRadius, int count, int sectors,
        float heightScale, float widthScale, ref int chunkBase)
    {
        for (int i = 0; i < count; i++)
        {
            // Radius with optional centre-weighted falloff: mixing a
            // uniform-area sample toward the inner edge.
            double u = rng.NextDouble();
            double uArea = Math.Sqrt(u);
            double uFall = Math.Pow(u, 1.0 + radialFalloff * 1.5);
            double t = uArea * (1.0 - radialFalloff) + uFall * radialFalloff;
            float radius = Mathf.Lerp(innerRadius, outerRadius, (float)t);
            float angle = (float)(rng.NextDouble() * Math.PI * 2.0);
            var root = new Vector3(
                Mathf.Cos(angle) * radius, 0f, Mathf.Sin(angle) * radius);
            int sector = Mathf.Clamp(
                (int)(angle / (Mathf.PI * 2f) * sectors), 0, sectors - 1);
            stalks.Add(MakeStalk(rng, root, heightScale, widthScale,
                                 chunkBase + sector));
        }
        chunkBase += sectors;
    }

    private void GeneratePatch()
    {
        var rng = new System.Random(seed);
        int cellsPerSide = Mathf.Max(1,
            Mathf.CeilToInt(patchSize / patchCellSize));
        float cell = patchSize / cellsPerSide;
        var stalks = new List<Stalk>(patchCount);
        for (int i = 0; i < patchCount; i++)
        {
            float x = (float)(rng.NextDouble() - 0.5) * patchSize;
            float z = (float)(rng.NextDouble() - 0.5) * patchSize;
            int cx = Mathf.Clamp(
                (int)((x + patchSize * 0.5f) / cell), 0, cellsPerSide - 1);
            int cz = Mathf.Clamp(
                (int)((z + patchSize * 0.5f) / cell), 0, cellsPerSide - 1);
            stalks.Add(MakeStalk(rng, new Vector3(x, 0f, z),
                                 1f, 1f, cz * cellsPerSide + cx));
        }

        GameObject parent = BuildChunks(stalks, "Wheat Field (patch)");
        Undo.RegisterCreatedObjectUndo(parent, "Generate wheat patch");
        Selection.activeGameObject = parent;
        Debug.Log("Wheat Field: generated patch, " + stalks.Count
            + " stalks (" + (stalks.Count * 8) + " triangles). "
            + "Position the parent at ground level; ground plane "
            + "underneath keeps its own material.");
    }

    private Stalk MakeStalk(System.Random rng, Vector3 root,
        float heightScale, float widthScale, int chunk)
    {
        float height = Mathf.Lerp(minHeight, maxHeight,
                                  (float)rng.NextDouble()) * heightScale;
        float leanAngle = (float)(rng.NextDouble() * Math.PI * 2.0);
        float leanDist = (float)rng.NextDouble() * leanAmount * height;
        return new Stalk
        {
            root = root,
            height = height,
            widthScale = widthScale,
            facing = (float)(rng.NextDouble() * Math.PI * 2.0),
            lean = new Vector2(Mathf.Cos(leanAngle) * leanDist,
                               Mathf.Sin(leanAngle) * leanDist),
            variation = (float)rng.NextDouble(),
            phase = (float)rng.NextDouble(),
            chunk = chunk,
        };
    }

    // Groups stalks by chunk id, splits oversized chunks at the 16-bit
    // limit, pads bounds for wind, and builds one GameObject per chunk
    // under a parent at the origin.
    private GameObject BuildChunks(List<Stalk> stalks, string parentName)
    {
        var byChunk = new Dictionary<int, List<Stalk>>();
        foreach (Stalk s in stalks)
        {
            List<Stalk> list;
            if (!byChunk.TryGetValue(s.chunk, out list))
            {
                list = new List<Stalk>();
                byChunk[s.chunk] = list;
            }
            list.Add(s);
        }

        var parent = new GameObject(parentName);
        int chunkIndex = 0;
        foreach (KeyValuePair<int, List<Stalk>> pair in byChunk)
        {
            List<Stalk> list = pair.Value;
            for (int start = 0; start < list.Count;
                 start += MaxStalksPerChunk)
            {
                int count = Math.Min(MaxStalksPerChunk, list.Count - start);
                Mesh mesh = BuildMesh(list, start, count);
                var go = new GameObject(
                    "Wheat chunk " + chunkIndex + " (" + count + " stalks)");
                go.transform.SetParent(parent.transform, false);
                var filter = go.AddComponent<MeshFilter>();
                filter.sharedMesh = mesh;
                var renderer = go.AddComponent<MeshRenderer>();
                if (wheatMaterial != null)
                    renderer.sharedMaterial = wheatMaterial;
                renderer.shadowCastingMode = ShadowCastingMode.Off;
                renderer.receiveShadows = false;
                renderer.lightProbeUsage = LightProbeUsage.Off;
                renderer.reflectionProbeUsage = ReflectionProbeUsage.Off;
                renderer.motionVectorGenerationMode =
                    MotionVectorGenerationMode.ForceNoMotion;
                chunkIndex++;
            }
        }
        return parent;
    }

    private Mesh BuildMesh(List<Stalk> stalks, int start, int count)
    {
        var vertices = new List<Vector3>(count * 10);
        var tangents = new List<Vector4>(count * 10);
        var colours = new List<Color>(count * 10);
        var triangles = new List<int>(count * 24);

        for (int i = start; i < start + count; i++)
            BuildStalk(stalks[i], vertices, tangents, colours, triangles);

        var mesh = new Mesh();
        mesh.indexFormat = IndexFormat.UInt16;
        mesh.SetVertices(vertices);
        mesh.SetTangents(tangents);
        mesh.SetColors(colours);
        mesh.SetTriangles(triangles, 0);
        mesh.RecalculateBounds();
        // Pad bounds: GPU wind displacement does not update CPU bounds.
        Bounds bounds = mesh.bounds;
        bounds.extents += new Vector3(boundsPadding, 0.5f, boundsPadding);
        mesh.bounds = bounds;

        if (saveMeshAsset)
        {
            if (!AssetDatabase.IsValidFolder("Assets/WheatFields"))
                AssetDatabase.CreateFolder("Assets", "WheatFields");
            string path = AssetDatabase.GenerateUniqueAssetPath(
                "Assets/WheatFields/WheatChunk_" + count + "stalks.asset");
            AssetDatabase.CreateAsset(mesh, path);
            AssetDatabase.SaveAssets();
        }
        return mesh;
    }

    private void BuildStalk(Stalk s, List<Vector3> vertices,
        List<Vector4> tangents, List<Color> colours, List<int> triangles)
    {
        int baseIndex = vertices.Count;
        var right = new Vector3(Mathf.Cos(s.facing), 0f, Mathf.Sin(s.facing));
        float stemHalf = stemWidth * 0.5f * s.widthScale;
        float headHalf = headWidth * 0.5f * s.widthScale;

        for (int row = 0; row < RowHeight.Length; row++)
        {
            float hf = RowHeight[row];
            float half = Mathf.Max(stemHalf, headHalf * RowHeadFrac[row]);
            // Lean grows with height squared, like the wind bend, so
            // the stalk curves instead of tilting as a rigid pole.
            Vector3 centre = s.root
                + new Vector3(s.lean.x, 0f, s.lean.y) * (hf * hf)
                + Vector3.up * (hf * s.height);
            vertices.Add(centre - right * half);
            vertices.Add(centre + right * half);
            tangents.Add(new Vector4(right.x, right.y, right.z, -half));
            tangents.Add(new Vector4(right.x, right.y, right.z, half));
            var colour = new Color(hf, s.variation, s.phase, 1f);
            colours.Add(colour);
            colours.Add(colour);
        }

        for (int row = 0; row < RowHeight.Length - 1; row++)
        {
            int a = baseIndex + row * 2;
            triangles.Add(a);
            triangles.Add(a + 1);
            triangles.Add(a + 2);
            triangles.Add(a + 1);
            triangles.Add(a + 3);
            triangles.Add(a + 2);
        }
    }
}
#endif
