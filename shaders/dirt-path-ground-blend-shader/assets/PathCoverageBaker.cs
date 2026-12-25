// PathCoverageBaker.cs — Quest Shaders library #39 (Dirt Path & Ground Blend)
// Unity 2022.3.22f1 · Built-in Render Pipeline · Editor tool, no runtime cost.
//
// Bakes the Ground-mode mask automatically from the same splines that generate
// the ribbons — no hand-painting. For every texel of one ground patch it finds
// the distance to the nearest path centreline and writes a coverage value:
//
//     coverage = 1 inside (Path Half Width)
//     coverage falls 1 -> 0 across (Feather Distance) beyond it
//     coverage = 0 further away
//
// OUTPUT A — coverage texture (Route B, preferred): a PNG whose R channel is
//   the mask, sampled by the shader from world XZ using the patch's bounds.
//   The window prints the exact _PatchOrigin and _PatchSize values to paste
//   into the ground material, and sets them for you if you assign the
//   material in the window. Resolution guide: 1024 over a 50 m patch is
//   about 4.9 cm per texel; 1024 over 20 m is about 2 cm per texel.
//   One texture per ground patch — count your patches before choosing 1024.
//
// OUTPUT B — vertex colours (Route C, budget fallback): the same distance
//   field written into vertex colour R of a COPY of the patch mesh. Zero
//   texture memory and zero extra samples, but edge resolution is the vertex
//   spacing of your sculpt — the shader's noise breakup and height blend
//   sharpen it per-pixel, they cannot invent detail the vertices don't have.
//   Use when texture memory is tight or the world is stylised and low-poly.
//
// HOW TO USE
//   1. Tools > Quest Shaders > Bake Path Coverage.
//   2. Drag the ground patch's MeshRenderer into "Ground Patch".
//   3. Drag every PathRibbon object that crosses the patch into "Paths".
//   4. Set Resolution, Path Half Width and Feather Distance.
//   5. Click "Bake Coverage Texture" (Route B) or "Bake Into Vertex Colours"
//      (Route C). Re-bake after moving any spline.
//
// The bake samples each spline at 0.25 m intervals using the same Catmull-Rom
// maths as PathRibbonGenerator, so texture, vertices and ribbons all agree
// about where the path is.

using UnityEngine;
using System.Collections.Generic;

#if UNITY_EDITOR
using UnityEditor;
using System.IO;

public class PathCoverageBaker : EditorWindow
{
    MeshRenderer _patch;
    List<PathRibbon> _paths = new List<PathRibbon>();
    SerializedObject _so;
    SerializedProperty _pathsProp;

    int _resolution = 1024;
    float _halfWidth = 1.5f;
    float _feather = 1.2f;
    Material _groundMaterial;
    string _status = "";

    static readonly int[] ResOptions = { 256, 512, 1024 };
    static readonly string[] ResLabels = { "256", "512", "1024" };

    [MenuItem("Tools/Quest Shaders/Bake Path Coverage")]
    public static void Open()
    {
        GetWindow<PathCoverageBaker>("Bake Path Coverage");
    }

    void OnEnable()
    {
        _so = new SerializedObject(this);
        _pathsProp = _so.FindProperty("_paths");
    }

    void OnGUI()
    {
        EditorGUILayout.LabelField("Path Coverage Baker — Dirt Path & Ground Blend (#39)", EditorStyles.boldLabel);
        _patch = (MeshRenderer)EditorGUILayout.ObjectField("Ground Patch (MeshRenderer)", _patch, typeof(MeshRenderer), true);
        _so.Update();
        EditorGUILayout.PropertyField(_pathsProp, new GUIContent("Paths (PathRibbon objects)"), true);
        _so.ApplyModifiedProperties();

        int resIndex = System.Array.IndexOf(ResOptions, _resolution);
        resIndex = EditorGUILayout.Popup("Resolution", Mathf.Max(resIndex, 0), ResLabels);
        _resolution = ResOptions[resIndex];
        _halfWidth = EditorGUILayout.FloatField("Path Half Width (m)", _halfWidth);
        _feather = EditorGUILayout.FloatField("Feather Distance (m)", _feather);
        _groundMaterial = (Material)EditorGUILayout.ObjectField("Ground Material (optional, auto-fill bounds)", _groundMaterial, typeof(Material), false);

        EditorGUILayout.Space();
        if (GUILayout.Button("Bake Coverage Texture (Route B)", GUILayout.Height(34)))
            BakeTexture();
        if (GUILayout.Button("Bake Into Vertex Colours (Route C)", GUILayout.Height(34)))
            BakeVertexColours();
        if (!string.IsNullOrEmpty(_status))
            EditorGUILayout.HelpBox(_status, MessageType.Info);
    }

    // World-space sample points along every path spline, 0.25 m apart.
    List<Vector3> CollectPathPoints()
    {
        List<Vector3> pts = new List<Vector3>();
        foreach (PathRibbon path in _paths)
        {
            if (path == null || path.ControlPoints == null || path.ControlPoints.Length < 2) continue;
            // Estimate length by walking the spline coarsely, then resample evenly.
            float approxLength = 0f;
            Vector3 prev = path.SampleSpline(0f, out _);
            for (int i = 1; i <= 50; i++)
            {
                Vector3 p = path.SampleSpline(i / 50f, out _);
                approxLength += Vector3.Distance(prev, p);
                prev = p;
            }
            int steps = Mathf.Max(8, Mathf.CeilToInt(approxLength / 0.25f));
            for (int i = 0; i <= steps; i++)
                pts.Add(path.SampleSpline(i / (float)steps, out _));
        }
        return pts;
    }

    float CoverageAt(Vector3 worldPos, List<Vector3> pts)
    {
        float best = float.MaxValue;
        // Distance to the polyline through the sample points.
        for (int i = 0; i < pts.Count - 1; i++)
        {
            Vector3 a = pts[i]; a.y = 0f;
            Vector3 b = pts[i + 1]; b.y = 0f;
            Vector3 p = worldPos; p.y = 0f;
            Vector3 ab = b - a;
            float t = ab.sqrMagnitude > 1e-8f ? Mathf.Clamp01(Vector3.Dot(p - a, ab) / ab.sqrMagnitude) : 0f;
            float d = Vector3.Distance(p, a + ab * t);
            if (d < best) best = d;
        }
        if (best <= _halfWidth) return 1f;
        if (best >= _halfWidth + _feather) return 0f;
        return 1f - (best - _halfWidth) / Mathf.Max(_feather, 0.01f);
    }

    bool ValidateInputs()
    {
        if (_patch == null) { _status = "Assign a ground patch MeshRenderer first."; return false; }
        if (_paths.Count == 0) { _status = "Add at least one PathRibbon object."; return false; }
        return true;
    }

    void BakeTexture()
    {
        if (!ValidateInputs()) return;
        List<Vector3> pts = CollectPathPoints();
        Bounds b = _patch.bounds;
        float size = Mathf.Max(b.size.x, b.size.z);
        Vector2 origin = new Vector2(b.center.x - size * 0.5f, b.center.z - size * 0.5f);

        Texture2D tex = new Texture2D(_resolution, _resolution, TextureFormat.RGBA32, false);
        Color[] pixels = new Color[_resolution * _resolution];
        for (int y = 0; y < _resolution; y++)
        {
            for (int x = 0; x < _resolution; x++)
            {
                Vector3 wp = new Vector3(origin.x + (x + 0.5f) / _resolution * size, 0f,
                                         origin.y + (y + 0.5f) / _resolution * size);
                float c = CoverageAt(wp, pts);
                pixels[y * _resolution + x] = new Color(c, c, c, 1f);
            }
        }
        tex.SetPixels(pixels);
        tex.Apply(false, false);

        string dir = "Assets/BakedCoverage";
        if (!Directory.Exists(dir)) Directory.CreateDirectory(dir);
        string path = dir + "/" + _patch.gameObject.name + " Coverage.png";
        File.WriteAllBytes(path, tex.EncodeToPNG());
        Object.DestroyImmediate(tex);
        AssetDatabase.ImportAsset(path);
        TextureImporter importer = (TextureImporter)AssetImporter.GetAtPath(path);
        if (importer != null)
        {
            importer.sRGBTexture = false; // mask data, not colour
            importer.wrapMode = TextureWrapMode.Clamp;
            importer.SaveAndReimport();
        }

        if (_groundMaterial != null)
        {
            Texture2D saved = AssetDatabase.LoadAssetAtPath<Texture2D>(path);
            _groundMaterial.SetTexture("_CoverageTex", saved);
            _groundMaterial.SetFloat("_MaskMode", 1f);
            _groundMaterial.SetVector("_PatchOrigin", new Vector4(origin.x, origin.y, 0f, 0f));
            _groundMaterial.SetFloat("_PatchSize", size);
            EditorUtility.SetDirty(_groundMaterial);
        }
        _status = "Baked " + path + " (" + _resolution + "x" + _resolution + ").\n" +
                  "Material values — _PatchOrigin (XY) = (" + origin.x.ToString("0.00") + ", " + origin.y.ToString("0.00") +
                  "), _PatchSize = " + size.ToString("0.00") + " m, _MaskMode = Coverage Texture." +
                  (_groundMaterial != null ? " Already set on the assigned material." : " Paste them into your ground material (or assign it above and re-bake).");
        Repaint();
    }

    void BakeVertexColours()
    {
        if (!ValidateInputs()) return;
        MeshFilter mf = _patch.GetComponent<MeshFilter>();
        if (mf == null || mf.sharedMesh == null) { _status = "The patch has no MeshFilter/mesh."; return; }
        List<Vector3> pts = CollectPathPoints();

        Mesh copy = Object.Instantiate(mf.sharedMesh);
        copy.name = mf.sharedMesh.name + " (coverage vertex colours)";
        Vector3[] verts = copy.vertices;
        Color[] colors = new Color[verts.Length];
        for (int i = 0; i < verts.Length; i++)
        {
            Vector3 wp = _patch.transform.TransformPoint(verts[i]);
            float c = CoverageAt(wp, pts);
            colors[i] = new Color(c, 0f, 0f, 1f); // mask lives in R
        }
        copy.colors = colors;

        string dir = "Assets/BakedCoverage";
        if (!Directory.Exists(dir)) Directory.CreateDirectory(dir);
        string path = dir + "/" + _patch.gameObject.name + " CoverageMesh.asset";
        Mesh existing = AssetDatabase.LoadAssetAtPath<Mesh>(path);
        if (existing != null) { EditorUtility.CopySerialized(copy, existing); Object.DestroyImmediate(copy); copy = existing; }
        else AssetDatabase.CreateAsset(copy, path);
        AssetDatabase.SaveAssets();
        mf.sharedMesh = copy;
        if (_groundMaterial != null)
        {
            _groundMaterial.SetFloat("_MaskMode", 0f);
            EditorUtility.SetDirty(_groundMaterial);
        }
        _status = "Wrote coverage into vertex colour R of " + path + " and assigned it to the patch.\n" +
                  "Set the ground material's Mask Source = Vertex Colour R. Original mesh was not modified.";
        Repaint();
    }
}
#endif
