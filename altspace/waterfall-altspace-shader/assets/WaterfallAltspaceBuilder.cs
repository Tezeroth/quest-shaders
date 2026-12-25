// Waterfall preview scene builder - AltspaceVR, Unity 6000.3.21f1, URP 17.4.0,
// Creator SDK 4.0.46, standalone Quest assumed. EDITOR-ONLY: place in an
// Editor folder (Assets/WaterfallAltspace/Editor/). C# does not run in
// published Altspace worlds; the generated meshes/materials/objects do.
//
// This is an EDITOR script (it lives in an Editor folder). It is not included
// in an Altspace build and adds no runtime components except
// MeshRenderer / AudioSource / ReflectionProbe / one BoxCollider barrier.
//
// Menu: Tools > Waterfall Altspace > Build Preview Scene
//   Creates the whole preview waterfall in the open scene (demo cliff,
//   river+fall ribbon, foam cone, mist shells, pool, 3 audio sources,
//   reflection probe), bakes the probe with the water hidden, and saves
//   Assets/Waterfall/WaterfallAltspacePreview.prefab so you have a reusable backup.
// Menu: Tools > Waterfall Altspace > Bake Reflection Probe (hides water)
//   Re-bake after moving the falls or changing the sky / lighting.
//
// Re-running Build resets the generated materials and meshes. Duplicate the
// Waterfall folder first if you have tweaks you want to keep.
using System;
using System.Collections.Generic;
using UnityEditor;
using UnityEditor.SceneManagement;
using UnityEngine;
using UnityEngine.Rendering;

public static class WaterfallAltspaceBuilder
{
    const string RootPath = "Assets/WaterfallAltspace";
    const string PrefabPath = RootPath + "/WaterfallAltspacePreview.prefab";
    const string ProbePath = RootPath + "/WaterfallProbe.exr";
    const float TopY = 3.36f;      // cliff top / river height, metres
    const float Curve = 0.55f;     // lip curve, matches the web preview default

    [MenuItem("Tools/Waterfall Altspace/Build Preview Scene")]
    public static void Build()
    {
        Shader sheetShader = Shader.Find("Altspace/Waterfall");
        Shader foamShader = Shader.Find("Altspace/Waterfall Foam Pool");
        Shader rockShader = Shader.Find("Altspace/Waterfall Demo Rock");
        if (sheetShader == null || foamShader == null || rockShader == null)
        {
            Debug.LogError("[Waterfall] Shaders not found. Put the three Altspace .shader files and the three .ogg clips in Assets/WaterfallAltspace/Shaders and /Audio first and wait for compilation, then run Build again.");
            return;
        }

        EnsureFolder(RootPath);
        EnsureFolder(RootPath + "/Materials");
        EnsureFolder(RootPath + "/Meshes");
        EnsureFolder(RootPath + "/Audio");
        EnsureFolder(RootPath + "/Shaders");

        ConfigureAudio(RootPath + "/Audio/waterfall-impact.ogg");
        ConfigureAudio(RootPath + "/Audio/waterfall-hiss.ogg");
        ConfigureAudio(RootPath + "/Audio/pool-lap.ogg");

        // ---- materials (render queues set here, not left to sorting luck) ----
        Material sheetMat = GetMaterial("WaterfallSheet", sheetShader, 3010);
        sheetMat.SetFloat("_LipV", LipV());
        sheetMat.SetFloat("_LipCurve", 0f);     // mesh is pre-bent
        sheetMat.SetFloat("_TubeNarrow", 0f);   // mesh is pre-shaped
        sheetMat.SetFloat("_FallSpread", 0f);
        sheetMat.SetFloat("_RiverWidth", 1f);
        Material shellInnerMat = GetMaterial("WaterfallSheetInner", sheetShader, 3005);
        CopySheetSettings(sheetMat, shellInnerMat, 0.45f);
        Material shellOuterMat = GetMaterial("WaterfallSheetOuter", sheetShader, 3015);
        CopySheetSettings(sheetMat, shellOuterMat, 0.40f);

        Material foamMat = GetMaterial("WaterfallFoam", foamShader, 3000);
        foamMat.SetFloat("_Mode", 0f);
        Material poolMat = GetMaterial("WaterfallPool", foamShader, 2990);
        poolMat.SetFloat("_Mode", 1f);
        // Impact lands at z=0.50, pool centre z=1.15, radius 5.4 -> V = 0.44.
        poolMat.SetVector("_ImpactCentre", new Vector4(0.5f, 0.44f, 0f, 0f));
        Material mistMat = GetMaterial("WaterfallMist", foamShader, 3020);
        mistMat.SetFloat("_Mode", 2f);
        mistMat.SetFloat("_MistAmount", 0.5f);

        Material rockMat = GetMaterial("WaterfallDemoRock", rockShader, -1);
        rockMat.SetColor("_Tint", Color.white);
        Material groundMat = GetMaterial("WaterfallDemoGround", rockShader, -1);
        groundMat.SetColor("_Tint", new Color(0.32f, 0.42f, 0.34f, 1f));
        Material boulderMat = GetMaterial("WaterfallDemoBoulder", rockShader, -1);
        boulderMat.SetColor("_Tint", new Color(0.52f, 0.55f, 0.56f, 1f));

        // ---- meshes ----
        Mesh cliffMesh = SaveMesh(BuildCliffMesh(), "WaterfallCliff");
        Mesh skirtMesh = SaveMesh(BuildSkirtMesh(), "WaterfallCliffSkirt");
        Mesh sheetMesh = SaveMesh(BuildSheetMesh(1f, 0f), "WaterfallSheet");
        Mesh sheetInnerMesh = SaveMesh(BuildSheetMesh(0.90f, -0.075f), "WaterfallSheetInner");
        Mesh sheetOuterMesh = SaveMesh(BuildSheetMesh(1.08f, 0.075f), "WaterfallSheetOuter");
        Mesh foamMesh = SaveMesh(BuildFoamConeMesh(2.05f, 0.20f, 48), "WaterfallFoamCone");
        Mesh poolMesh = SaveMesh(BuildDiscMesh(5.4f, 56, Color.white), "WaterfallPool");
        Mesh groundMesh = SaveMesh(BuildDiscMesh(9f, 48, Color.white), "WaterfallGround");
        Mesh mist1 = SaveMesh(BuildMistMesh(0.52f, 2.9f), "WaterfallMist1");
        Mesh mist2 = SaveMesh(BuildMistMesh(0.85f, 2.6f), "WaterfallMist2");
        Mesh mist3 = SaveMesh(BuildMistMesh(1.22f, 2.2f), "WaterfallMist3");

        // ---- hierarchy ----
        GameObject root = new GameObject("WaterfallAltspacePreview");
        Undo.RegisterCreatedObjectUndo(root, "Build Waterfall Preview");

        GameObject probeGo = new GameObject("ReflectionProbe");
        probeGo.transform.SetParent(root.transform, false);
        probeGo.transform.localPosition = new Vector3(0f, 1.7f, 3.4f);
        ReflectionProbe probe = probeGo.AddComponent<ReflectionProbe>();
        probe.mode = ReflectionProbeMode.Baked;
        probe.boxProjection = true;
        probe.size = new Vector3(13f, 8f, 13f);
        probe.center = new Vector3(0f, 0.4f, -1.2f);
        probe.resolution = 256;
        probe.hdr = true;
        probe.intensity = 1f;
        probe.importance = 1;
        probe.cullingMask = ~0;
        probe.nearClipPlane = 0.3f;
        probe.farClipPlane = 60f;

        AddMesh(root, "DemoCliff", cliffMesh, rockMat, Vector3.zero, false, probe.transform);
        AddMesh(root, "DemoCliffSkirt", skirtMesh, rockMat, Vector3.zero, false, probe.transform);
        AddMesh(root, "DemoGround", groundMesh, groundMat, new Vector3(0f, -0.03f, 0.8f), false, probe.transform);
        AddBoulders(root, boulderMat, probe.transform);

        AddMesh(root, "Pool", poolMesh, poolMat, new Vector3(0f, 0.02f, 1.15f), true, probe.transform);
        AddMesh(root, "RiverAndFall", sheetMesh, sheetMat, Vector3.zero, true, probe.transform);
        GameObject inner = AddMesh(root, "RiverAndFallInnerShell_OPTIONAL", sheetInnerMesh, shellInnerMat, Vector3.zero, true, probe.transform);
        inner.SetActive(false); // optional volume, off for Quest overdraw
        GameObject outer = AddMesh(root, "RiverAndFallOuterShell_OPTIONAL", sheetOuterMesh, shellOuterMat, Vector3.zero, true, probe.transform);
        outer.SetActive(false);
        AddMesh(root, "FoamCone", foamMesh, foamMat, new Vector3(0f, 0.04f, 0.50f), true, probe.transform);
        AddMesh(root, "SplashMist1", mist1, mistMat, new Vector3(0f, 0.05f, 0.55f), true, probe.transform);
        AddMesh(root, "SplashMist2", mist2, mistMat, new Vector3(0f, 0.05f, 0.55f), true, probe.transform);
        AddMesh(root, "SplashMist3", mist3, mistMat, new Vector3(0f, 0.05f, 0.55f), true, probe.transform);

        AddAudio(root, "AudioImpact", RootPath + "/Audio/waterfall-impact.ogg",
                 new Vector3(0f, 0.5f, 0.55f), 0.9f, 2f, 30f, 1.5f);
        AddAudio(root, "AudioSheetHiss", RootPath + "/Audio/waterfall-hiss.ogg",
                 new Vector3(0f, 1.9f, 0.25f), 0.45f, 1.5f, 18f, 0f);
        AddAudio(root, "AudioPoolLap", RootPath + "/Audio/pool-lap.ogg",
                 new Vector3(0f, 0.35f, 3.2f), 0.3f, 2f, 14f, 0f);

        // Invisible barrier so visitors cannot walk through the sheet.
        // Delete it if your world layout already keeps people in front.
        GameObject barrier = new GameObject("VisitorBarrier_ColliderOnly");
        barrier.transform.SetParent(root.transform, false);
        barrier.transform.localPosition = new Vector3(0f, 1.1f, 0.95f);
        BoxCollider box = barrier.AddComponent<BoxCollider>();
        box.size = new Vector3(2.8f, 2.2f, 0.2f);

        AssetDatabase.SaveAssets();

        bool baked = BakeProbe(root, probe);
        AssetDatabase.SaveAssets();

        GameObject prefab = PrefabUtility.SaveAsPrefabAsset(root, PrefabPath);
        AssetDatabase.SaveAssets();
        EditorSceneManager.MarkSceneDirty(root.scene);
        Selection.activeGameObject = root;
        if (prefab != null) EditorGUIUtility.PingObject(prefab);

        Debug.Log("[Waterfall] Built. Prefab saved to " + PrefabPath +
                  (baked ? ", reflection probe baked with the water hidden." :
                           ", but the probe bake FAILED - use Tools > Waterfall Altspace > Bake Reflection Probe (hides water) after saving the scene.") +
                  " Audio is plain AudioSource (Spatial Blend 1, Logarithmic, Max Distance 30 / 18 / 14) - no VRC component in Altspace." +
                  " Re-bake the probe after moving the falls or changing lighting." +
                  " DemoCliff / DemoGround / boulders are preview scenery - swap or delete them in your real world.");
    }

    [MenuItem("Tools/Waterfall Altspace/Bake Reflection Probe (hides water)")]
    public static void BakeProbeMenu()
    {
        GameObject root = Selection.activeGameObject;
        if (root == null || root.GetComponentInChildren<ReflectionProbe>(true) == null)
            root = GameObject.Find("WaterfallAltspacePreview");
        if (root == null)
        {
            Debug.LogError("[Waterfall] Select the WaterfallPreview object first, then bake.");
            return;
        }
        ReflectionProbe probe = root.GetComponentInChildren<ReflectionProbe>(true);
        if (probe == null)
        {
            Debug.LogError("[Waterfall] No ReflectionProbe found under " + root.name + ".");
            return;
        }
        bool ok = BakeProbe(root, probe);
        AssetDatabase.SaveAssets();
        EditorSceneManager.MarkSceneDirty(root.scene);
        Debug.Log(ok ? "[Waterfall] Reflection probe baked to " + ProbePath + " (water was hidden during the bake)."
                     : "[Waterfall] Probe bake failed. Save the scene, check the Console, and try again.");
    }

    static bool BakeProbe(GameObject root, ReflectionProbe probe)
    {
        // Hide every water renderer so the cubemap captures sky + rock, not
        // the falls reflecting themselves. Demo rock / ground stay visible.
        List<MeshRenderer> hidden = new List<MeshRenderer>();
        List<bool> wasEnabled = new List<bool>();
        MeshRenderer[] renderers = root.GetComponentsInChildren<MeshRenderer>(true);
        for (int i = 0; i < renderers.Length; i++)
        {
            Material m = renderers[i].sharedMaterial;
            if (m != null && m.shader != null &&
                (m.shader.name == "Altspace/Waterfall" || m.shader.name == "Altspace/Waterfall Foam Pool"))
            {
                hidden.Add(renderers[i]);
                wasEnabled.Add(renderers[i].enabled);
                renderers[i].enabled = false;
            }
        }
        bool ok = false;
        try { ok = Lightmapping.BakeReflectionProbe(probe, ProbePath); }
        catch (System.Exception e) { Debug.LogWarning("[Waterfall] Probe bake exception: " + e.Message); }
        for (int i = 0; i < hidden.Count; i++) hidden[i].enabled = wasEnabled[i];
        return ok;
    }

    // ---------- helpers ----------

    static void EnsureFolder(string path)
    {
        if (AssetDatabase.IsValidFolder(path)) return;
        int slash = path.LastIndexOf('/');
        string parent = path.Substring(0, slash);
        string name = path.Substring(slash + 1);
        if (!AssetDatabase.IsValidFolder(parent)) EnsureFolder(parent);
        AssetDatabase.CreateFolder(parent, name);
    }

    static void ConfigureAudio(string path)
    {
        AudioImporter importer = AssetImporter.GetAtPath(path) as AudioImporter;
        if (importer == null)
        {
            Debug.LogWarning("[Waterfall] Audio clip not found at " + path + " - assign it manually.");
            return;
        }
        importer.forceToMono = true;
        importer.preloadAudioData = true;
        importer.loadInBackground = false;
        AudioImporterSampleSettings s = importer.defaultSampleSettings;
        s.loadType = AudioClipLoadType.CompressedInMemory;
        s.compressionFormat = AudioCompressionFormat.Vorbis;
        s.quality = 0.7f;
        s.sampleRateSetting = AudioSampleRateSetting.PreserveSampleRate;
        importer.defaultSampleSettings = s;
        importer.SetOverrideSampleSettings("Android", s);
        importer.SaveAndReimport();
    }

    static Material GetMaterial(string name, Shader shader, int renderQueue)
    {
        string path = RootPath + "/Materials/" + name + ".mat";
        Material mat = AssetDatabase.LoadAssetAtPath<Material>(path);
        if (mat == null)
        {
            mat = new Material(shader);
            AssetDatabase.CreateAsset(mat, path);
        }
        else if (mat.shader != shader)
        {
            mat.shader = shader;
        }
        if (renderQueue >= 0) mat.renderQueue = renderQueue;
        EditorUtility.SetDirty(mat);
        return mat;
    }

    static void CopySheetSettings(Material from, Material to, float opacity)
    {
        to.SetFloat("_LipV", from.GetFloat("_LipV"));
        to.SetFloat("_LipCurve", 0f);
        to.SetFloat("_TubeNarrow", 0f);
        to.SetFloat("_FallSpread", 0f);
        to.SetFloat("_RiverWidth", 1f);
        to.SetFloat("_Opacity", opacity);
        EditorUtility.SetDirty(to);
    }

    static Mesh SaveMesh(Mesh mesh, string name)
    {
        string path = RootPath + "/Meshes/" + name + ".asset";
        if (AssetDatabase.LoadAssetAtPath<Mesh>(path) != null)
            AssetDatabase.DeleteAsset(path);
        mesh.name = name;
        AssetDatabase.CreateAsset(mesh, path);
        return mesh;
    }

    static GameObject AddMesh(GameObject root, string name, Mesh mesh, Material mat,
                              Vector3 localPos, bool isWater, Transform probeAnchor)
    {
        GameObject go = new GameObject(name);
        go.transform.SetParent(root.transform, false);
        go.transform.localPosition = localPos;
        MeshFilter filter = go.AddComponent<MeshFilter>();
        filter.sharedMesh = mesh;
        MeshRenderer renderer = go.AddComponent<MeshRenderer>();
        renderer.sharedMaterial = mat;
        if (isWater)
        {
            // Water must never cast a solid shadow, take a lightmap, or be
            // lit by light probes. It reads the baked reflection probe only.
            renderer.shadowCastingMode = ShadowCastingMode.Off;
            renderer.receiveShadows = false;
            renderer.lightProbeUsage = LightProbeUsage.Off;
            renderer.reflectionProbeUsage = ReflectionProbeUsage.BlendProbes;
            renderer.probeAnchor = probeAnchor;
            renderer.allowOcclusionWhenDynamic = false;
        }
        else
        {
            renderer.shadowCastingMode = ShadowCastingMode.On;
            renderer.receiveShadows = true;
            renderer.lightProbeUsage = LightProbeUsage.BlendProbes;
            renderer.reflectionProbeUsage = ReflectionProbeUsage.Off;
        }
        return go;
    }

    static void AddAudio(GameObject root, string name, string clipPath,
                         Vector3 localPos, float volume, float minDist, float maxDist,
                         float volumetricRadius)
    {
        GameObject go = new GameObject(name);
        go.transform.SetParent(root.transform, false);
        go.transform.localPosition = localPos;
        AudioSource source = go.AddComponent<AudioSource>();
        source.clip = AssetDatabase.LoadAssetAtPath<AudioClip>(clipPath);
        source.loop = true;
        source.playOnAwake = true;
        source.volume = volume;
        source.spatialBlend = 1f;
        source.dopplerLevel = 0f;
        source.rolloffMode = AudioRolloffMode.Logarithmic;
        source.minDistance = minDist;
        source.maxDistance = maxDist;
        // AltspaceVR: plain AudioSource only - no VRC Spatial Audio Source
        // component exists here. Spatial Blend 1 + Logarithmic rolloff +
        // Min/Max Distance above are the whole spatial setup (volumetric
        // radius has no Altspace equivalent in this port; unused).
        _ = volumetricRadius;
    }

    static void AddBoulders(GameObject root, Material mat, Transform probeAnchor)
    {
        float[,] spots = new float[,]
        {
            { -1.7f, -0.06f, 1.5f, 0.44f }, { 1.85f, -0.08f, 1.35f, 0.50f },
            { -2.7f, -0.14f, 2.7f, 0.62f }, { 3.0f, -0.16f, 3.0f, 0.72f },
            { -1.25f, -0.18f, 3.0f, 0.34f }, { 1.4f, -0.20f, 3.5f, 0.40f },
            { -3.6f, -0.16f, 0.9f, 0.55f }, { 3.8f, -0.18f, 0.7f, 0.60f },
            { -0.95f, -0.05f, 0.95f, 0.34f }, { 1.05f, -0.06f, 0.90f, 0.38f }
        };
        for (int i = 0; i < spots.GetLength(0); i++)
        {
            GameObject go = GameObject.CreatePrimitive(PrimitiveType.Sphere);
            go.name = "DemoBoulder" + (i + 1);
            Collider col = go.GetComponent<Collider>();
            if (col != null) UnityEngine.Object.DestroyImmediate(col);
            go.transform.SetParent(root.transform, false);
            float r = spots[i, 3];
            go.transform.localPosition = new Vector3(spots[i, 0], spots[i, 1], spots[i, 2]);
            go.transform.localScale = new Vector3(r * 2f, r * 1.35f, r * 2f);
            go.transform.localRotation = Quaternion.Euler(i * 37f, i * 61f, i * 23f);
            MeshRenderer renderer = go.GetComponent<MeshRenderer>();
            renderer.sharedMaterial = mat;
            renderer.reflectionProbeUsage = ReflectionProbeUsage.Off;
        }
    }

    // ---------- noise / cliff shape (ported from the web preview) ----------

    static float VHash(float x, float y, float z)
    {
        float n = Mathf.Sin(x * 127.1f + y * 311.7f + z * 74.7f) * 43758.5453f;
        return n - Mathf.Floor(n);
    }

    static float VNoise(float x, float y, float z)
    {
        float xi = Mathf.Floor(x), yi = Mathf.Floor(y), zi = Mathf.Floor(z);
        float xf = x - xi, yf = y - yi, zf = z - zi;
        float u = xf * xf * (3f - 2f * xf);
        float v = yf * yf * (3f - 2f * yf);
        float w = zf * zf * (3f - 2f * zf);
        float a = Mathf.Lerp(VHash(xi, yi, zi), VHash(xi + 1, yi, zi), u);
        float b = Mathf.Lerp(VHash(xi, yi + 1, zi), VHash(xi + 1, yi + 1, zi), u);
        float c = Mathf.Lerp(VHash(xi, yi, zi + 1), VHash(xi + 1, yi, zi + 1), u);
        float d = Mathf.Lerp(VHash(xi, yi + 1, zi + 1), VHash(xi + 1, yi + 1, zi + 1), u);
        return Mathf.Lerp(Mathf.Lerp(a, b, v), Mathf.Lerp(c, d, v), w);
    }

    static float SStep(float a, float b, float x)
    {
        float t = Mathf.Clamp01((x - a) / (b - a));
        return t * t * (3f - 2f * t);
    }

    static float CliffHeight(float x, float z)
    {
        float t = SStep(0.7f + (VNoise(x * 0.55f, 3.1f, 8.8f) - 0.5f) * 1.1f, -1.5f, z);
        float h = 3.45f * Mathf.Pow(t, 1.35f);
        h += (VNoise(x * 0.45f + 3f, z * 0.45f, 1.7f) - 0.5f) * 0.85f * (0.25f + 0.75f * t);
        h += (Mathf.Abs(VNoise(x * 1.1f, z * 1.1f, 6.4f) - 0.5f) - 0.25f) * 0.34f * t;
        h += (VNoise(x * 1.5f, z * 1.5f, 4.2f) - 0.5f) * 0.16f * t;
        float bank = (Mathf.Abs(x) - 1.15f) / 0.55f;
        h += Mathf.Exp(-bank * bank) * 0.20f * t;
        float bed = Mathf.Lerp(3.14f, -0.25f, SStep(-0.95f, -0.05f, z));
        float chan = 1f - SStep(0.55f, 1.30f, Mathf.Abs(x));
        h = h * (1f - chan) + Mathf.Min(h, bed) * chan;
        h *= 1f - SStep(5.4f, 7.2f, Mathf.Abs(x)) * 0.88f;
        h *= 1f - SStep(-5.4f, -7.0f, z) * 0.75f;
        return h;
    }

    static Color CliffColour(float x, float y, float z)
    {
        float strata = Mathf.Sin(y * 2.0f + VNoise(x * 0.7f, z * 0.7f, 2.2f) * 3.4f) * 0.035f;
        float shade = 0.30f + 0.14f * VNoise(x * 0.75f + 9f, y * 0.75f, z * 0.75f) + strata;
        Color c = new Color(shade, shade * 1.02f, shade * 1.05f, 1f);
        float moss = Mathf.Max(0f, VNoise(x * 0.5f + 5f, y * 0.5f, z * 0.5f) - 0.55f) * 1.7f * SStep(1.2f, 3.2f, y);
        c = Color.Lerp(c, new Color(0.18f, 0.26f, 0.14f, 1f), Mathf.Min(0.45f, moss));
        float wet = (1f - SStep(0.55f, 1.3f, Mathf.Abs(x))) * 0.35f;
        c *= (1f - wet);
        c.a = 1f;
        return c;
    }

    static Mesh BuildCliffMesh()
    {
        int nx = 96, nz = 64;
        float x0 = -7.2f, x1 = 7.2f, z0 = -7f, z1 = 1.8f;
        List<Vector3> verts = new List<Vector3>();
        List<Vector2> uvs = new List<Vector2>();
        List<Color> cols = new List<Color>();
        List<int> tris = new List<int>();
        for (int j = 0; j <= nz; j++)
        {
            for (int i = 0; i <= nx; i++)
            {
                float x = Mathf.Lerp(x0, x1, (float)i / nx);
                float z = Mathf.Lerp(z0, z1, (float)j / nz);
                float y = CliffHeight(x, z);
                verts.Add(new Vector3(x, y, z));
                uvs.Add(new Vector2(x * 0.25f, z * 0.25f));
                cols.Add(CliffColour(x, y, z));
            }
        }
        for (int j = 0; j < nz; j++)
        {
            for (int i = 0; i < nx; i++)
            {
                int a = j * (nx + 1) + i, b = a + 1, d = a + nx + 1, e = d + 1;
                tris.Add(a); tris.Add(d); tris.Add(b);
                tris.Add(b); tris.Add(d); tris.Add(e);
            }
        }
        Mesh mesh = new Mesh();
        mesh.SetVertices(verts);
        mesh.SetUVs(0, uvs);
        mesh.SetColors(cols);
        mesh.SetTriangles(tris, 0);
        mesh.RecalculateNormals();
        mesh.RecalculateTangents();
        mesh.RecalculateBounds();
        return mesh;
    }

    static Mesh BuildSkirtMesh()
    {
        // Contour skirts from the cliff edges down below pool level.
        // No box hidden inside the cliff, no hole where rock meets water.
        List<Vector3> verts = new List<Vector3>();
        List<Vector2> uvs = new List<Vector2>();
        List<Color> cols = new List<Color>();
        List<int> tris = new List<int>();
        List<Vector3> front = new List<Vector3>();
        List<Vector3> left = new List<Vector3>();
        List<Vector3> right = new List<Vector3>();
        for (int i = 0; i <= 72; i++)
        {
            float x = -7.2f + 14.4f * i / 72f;
            front.Add(new Vector3(x, CliffHeight(x, 1.8f) + 0.02f, 1.8f));
        }
        for (int i = 0; i <= 48; i++)
        {
            float z = -7f + 8.8f * i / 48f;
            left.Add(new Vector3(-7.2f, CliffHeight(-7.2f, z) + 0.02f, z));
            right.Add(new Vector3(7.2f, CliffHeight(7.2f, z) + 0.02f, z));
        }
        AddSkirtStrip(front, verts, uvs, cols, tris);
        AddSkirtStrip(left, verts, uvs, cols, tris);
        AddSkirtStrip(right, verts, uvs, cols, tris);
        Mesh mesh = new Mesh();
        mesh.SetVertices(verts);
        mesh.SetUVs(0, uvs);
        mesh.SetColors(cols);
        mesh.SetTriangles(tris, 0);
        mesh.RecalculateNormals();
        mesh.RecalculateTangents();
        mesh.RecalculateBounds();
        return mesh;
    }

    static void AddSkirtStrip(List<Vector3> pts, List<Vector3> verts, List<Vector2> uvs,
                              List<Color> cols, List<int> tris)
    {
        int start = verts.Count;
        Color c = new Color(0.25f, 0.27f, 0.29f, 1f);
        for (int i = 0; i < pts.Count; i++)
        {
            verts.Add(pts[i]);
            verts.Add(new Vector3(pts[i].x, -1.3f, pts[i].z));
            uvs.Add(new Vector2(pts[i].x * 0.25f, pts[i].z * 0.25f));
            uvs.Add(new Vector2(pts[i].x * 0.25f, -0.3f));
            cols.Add(c);
            cols.Add(c);
        }
        for (int i = 0; i < pts.Count - 1; i++)
        {
            int a = start + i * 2;
            tris.Add(a); tris.Add(a + 1); tris.Add(a + 2);
            tris.Add(a + 1); tris.Add(a + 3); tris.Add(a + 2);
        }
    }

    // ---------- river + fall ribbon (one mesh, river source to pool) ----------

    static float LipV()
    {
        float r = 0.22f + Curve * 0.78f;
        float lh = (-r) - (-5.9f);
        float larc = Mathf.PI * 0.5f * r;
        float lv = TopY - r - 0.02f;
        float lipS = lh + larc * 0.45f;
        return lipS / (lh + larc + lv);
    }

    static Mesh BuildSheetMesh(float widthScale, float normalOffset)
    {
        float r = 0.22f + Curve * 0.78f;
        float zStart = -5.9f;
        float lh = (-r) - zStart;
        float larc = Mathf.PI * 0.5f * r;
        float lv = TopY - r - 0.02f;
        float len = lh + larc + lv;
        float lipS = lh + larc * 0.45f;
        int rows = 140, cols = 28;
        List<Vector3> verts = new List<Vector3>();
        List<Vector2> uvs = new List<Vector2>();
        List<int> tris = new List<int>();
        for (int i = 0; i <= rows; i++)
        {
            float s = len * i / rows;
            float y, z, ny, nz;
            if (s < lh) { y = TopY; z = zStart + s; ny = 1f; nz = 0f; }
            else if (s < lh + larc)
            {
                float a = (s - lh) / r;
                y = TopY - r + r * Mathf.Cos(a);
                z = -r + r * Mathf.Sin(a);
                ny = Mathf.Cos(a); nz = Mathf.Sin(a);
            }
            else
            {
                float d = s - lh - larc;
                y = TopY - r - d;
                float ff = d / Mathf.Max(lv, 0.001f);
                z = 0.48f * Mathf.Pow(ff, 1.55f);
                ny = 0f; nz = 1f;
            }
            float fallF = Mathf.Clamp01((s - lipS) / lv);
            float bendF = SStep(lh - 0.25f, lh + larc + lv * 0.30f, s);
            float shellF = SStep(lh - 0.10f, lh + larc * 0.8f, s);
            float halfBase = 0.88f - 0.30f * SStep(lh - 1.7f, lipS + 0.15f, s)
                             + 0.44f * Mathf.Pow(fallF, 1.3f);
            halfBase *= 1f + (VNoise(s * 0.75f, 4.4f, 1.2f) - 0.5f) * 0.20f * (1f - bendF);
            float half = halfBase * (1f + (widthScale - 1f) * shellF);
            float meander = (VNoise(s * 0.5f, 9.1f, 2.6f) - 0.5f) * 0.16f * (1f - bendF);
            float cross = -0.055f + 0.245f * bendF;
            for (int j = 0; j <= cols; j++)
            {
                float u = (float)j / cols * 2f - 1f;
                float off = normalOffset * shellF + cross * (1f - u * u)
                            - 0.10f * SStep(0.70f, 1f, Mathf.Abs(u)) * (1f - bendF);
                float hug = (VNoise(u * half * 1.5f + 8f, y * 1.25f, 7.3f) - 0.5f) * 0.16f * fallF;
                verts.Add(new Vector3(u * half + meander, y + ny * off, z + nz * (off + hug)));
                uvs.Add(new Vector2((float)j / cols, (float)i / rows)); // V=0 source, V=1 base
            }
        }
        for (int i = 0; i < rows; i++)
        {
            for (int j = 0; j < cols; j++)
            {
                int a = i * (cols + 1) + j, b = a + 1, c = a + cols + 1, d = c + 1;
                tris.Add(a); tris.Add(c); tris.Add(b);
                tris.Add(b); tris.Add(c); tris.Add(d);
            }
        }
        Mesh mesh = new Mesh();
        mesh.SetVertices(verts);
        mesh.SetUVs(0, uvs);
        mesh.SetTriangles(tris, 0);
        mesh.RecalculateNormals();
        mesh.RecalculateTangents();
        mesh.RecalculateBounds();
        return mesh;
    }

    static Mesh BuildFoamConeMesh(float radius, float height, int segments)
    {
        List<Vector3> verts = new List<Vector3>();
        List<Vector2> uvs = new List<Vector2>();
        List<int> tris = new List<int>();
        verts.Add(new Vector3(0f, height, 0f));
        uvs.Add(new Vector2(0.5f, 0.5f));
        for (int i = 0; i <= segments; i++)
        {
            float a = (float)i / segments * Mathf.PI * 2f;
            float x = Mathf.Cos(a) * radius;
            float z = Mathf.Sin(a) * radius;
            verts.Add(new Vector3(x, 0f, z));
            uvs.Add(new Vector2(x / (radius * 2f) + 0.5f, z / (radius * 2f) + 0.5f));
        }
        for (int i = 0; i < segments; i++)
        {
            tris.Add(0); tris.Add(1 + i + 1); tris.Add(1 + i);
        }
        Mesh mesh = new Mesh();
        mesh.SetVertices(verts);
        mesh.SetUVs(0, uvs);
        mesh.SetTriangles(tris, 0);
        mesh.RecalculateNormals();
        mesh.RecalculateTangents();
        mesh.RecalculateBounds();
        return mesh;
    }

    static Mesh BuildDiscMesh(float radius, int segments, Color colour)
    {
        List<Vector3> verts = new List<Vector3>();
        List<Vector2> uvs = new List<Vector2>();
        List<Color> cols = new List<Color>();
        List<int> tris = new List<int>();
        verts.Add(Vector3.zero);
        uvs.Add(new Vector2(0.5f, 0.5f));
        cols.Add(colour);
        for (int i = 0; i <= segments; i++)
        {
            float a = (float)i / segments * Mathf.PI * 2f;
            float x = Mathf.Cos(a) * radius;
            float z = Mathf.Sin(a) * radius;
            verts.Add(new Vector3(x, 0f, z));
            uvs.Add(new Vector2(x / (radius * 2f) + 0.5f, z / (radius * 2f) + 0.5f));
            cols.Add(colour);
        }
        for (int i = 0; i < segments; i++)
        {
            tris.Add(0); tris.Add(1 + i + 1); tris.Add(1 + i);
        }
        Mesh mesh = new Mesh();
        mesh.SetVertices(verts);
        mesh.SetUVs(0, uvs);
        mesh.SetColors(cols);
        mesh.SetTriangles(tris, 0);
        mesh.RecalculateNormals();
        mesh.RecalculateTangents();
        mesh.RecalculateBounds();
        return mesh;
    }

    static Mesh BuildMistMesh(float radius, float height)
    {
        int segments = 36;
        float topRadius = radius * 1.45f;
        List<Vector3> verts = new List<Vector3>();
        List<Vector2> uvs = new List<Vector2>();
        List<Vector3> normals = new List<Vector3>();
        List<int> tris = new List<int>();
        for (int ring = 0; ring <= 1; ring++)
        {
            float rad = ring == 0 ? radius : topRadius;
            float y = ring == 0 ? 0f : height;
            for (int i = 0; i <= segments; i++)
            {
                float a = (float)i / segments * Mathf.PI * 2f;
                float cx = Mathf.Cos(a), sz = Mathf.Sin(a);
                verts.Add(new Vector3(cx * rad, y, sz * rad));
                uvs.Add(new Vector2((float)i / segments, ring)); // V=0 base, V=1 top
                normals.Add(new Vector3(cx, 0.25f, sz).normalized);
            }
        }
        for (int i = 0; i < segments; i++)
        {
            int a = i, b = i + 1, c = i + segments + 1, d = c + 1;
            tris.Add(a); tris.Add(c); tris.Add(b);
            tris.Add(b); tris.Add(c); tris.Add(d);
        }
        Mesh mesh = new Mesh();
        mesh.SetVertices(verts);
        mesh.SetUVs(0, uvs);
        mesh.SetNormals(normals);
        mesh.SetTriangles(tris, 0);
        mesh.RecalculateTangents();
        mesh.RecalculateBounds();
        return mesh;
    }
}
