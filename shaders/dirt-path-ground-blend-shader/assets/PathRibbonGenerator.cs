// PathRibbonGenerator.cs — Quest Shaders library #39 (Dirt Path & Ground Blend)
// Unity 2022.3.22f1 · Built-in Render Pipeline · Editor tool, no runtime cost.
//
// Generates a path RIBBON mesh from a line of control points:
//   * Catmull-Rom spline through the control points.
//   * The ribbon conforms to the ground: each cross-section point is raycast
//     down onto ground colliders (layer mask below); if nothing is hit, the
//     control-point height is used. A small lift (default 0.02 m) is added so
//     the ribbon never z-fights the ground — the shader's polygon Offset
//     (-1,-1) does the rest. The ribbon is OPAQUE. Never use transparency
//     for the feather; the shader height-blends the edges instead.
//   * Generated UVs: U = 0..1 across the width, V = cumulative length /
//     Tile Length (default tile 3 m, matching the dirt texture set).
//     U is mirrored on alternate spline spans: a zero-cost trick that breaks
//     the "same pebble every 3 m" repeat along the path.
//   * Cross-profiles: Footpath = 5 points across (gentle dish).
//     Cart Track = 7 points across with real rut dips at U = 0.28 and 0.72 —
//     the same positions as the shader's _RutPositionA / _RutPositionB
//     defaults, so geometry ruts and texture ruts line up.
//
// HOW TO USE
//   1. Add this component (PathRibbon) to an empty GameObject at the start
//      of your path.
//   2. Create empty child GameObjects along the path route and drag them
//      into Control Points, in walking order.
//   3. Set Width, Profile, Lift and Tile Length.
//   4. Click "Generate Ribbon Mesh". The mesh is saved as an asset under
//      Assets/GeneratedRibbons/ and assigned to this object's MeshFilter.
//   5. Give the object a MeshRenderer with a material using
//      "QuestShaders/Dirt Path & Ground Blend", Mode = Ribbon, and set the
//      material's Path Width to the same value as Width here.
//   6. Re-click Generate after moving control points. Junctions: overlap two
//      ribbons and give the later one a 0.005 m higher Lift — a naive ribbon
//      generator cannot make seamless T-junctions; overlap + lift is the
//      documented workaround.
//
// The ground under the ribbon must use the matching ground material (same
// shader, Mode = Ground) or plain earth of the same hue family, or the seam
// will show no matter what the blend does.

using UnityEngine;

#if UNITY_EDITOR
using UnityEditor;
using System.IO;
#endif

public enum PathProfile
{
    Footpath = 0,   // 5 across, gentle dish, no ruts
    CartTrack = 1   // 7 across, rut dips at U 0.28 / 0.72, raised centre ridge
}

[RequireComponent(typeof(MeshFilter))]
[RequireComponent(typeof(MeshRenderer))]
public class PathRibbon : MonoBehaviour
{
    [Tooltip("Empty GameObjects along the path, in walking order.")]
    public Transform[] ControlPoints;

    [Tooltip("Ribbon width in metres. Must match the material's Path Width.")]
    public float Width = 3f;

    public PathProfile Profile = PathProfile.CartTrack;

    [Tooltip("Cross-sections generated per spline span. 8-16 is plenty.")]
    [Range(2, 32)] public int StepsPerSpan = 10;

    [Tooltip("Height above the ground surface, in metres. 0.01-0.03.")]
    public float Lift = 0.02f;

    [Tooltip("One texture tile covers this many metres along the path.")]
    public float TileLength = 3f;

    [Tooltip("Layers the conform raycast can hit (your ground meshes).")]
    public LayerMask GroundLayers = ~0;

    // Cross-profiles: U positions and height offsets (metres) across the ribbon.
    static readonly float[] FootpathU = { 0f, 0.25f, 0.5f, 0.75f, 1f };
    static readonly float[] FootpathY = { 0.012f, -0.004f, 0f, -0.004f, 0.012f };

    static readonly float[] CartU = { 0f, 0.17f, 0.28f, 0.5f, 0.72f, 0.83f, 1f };
    static readonly float[] CartY = { 0.015f, 0f, -0.035f, 0.012f, -0.035f, 0f, 0.015f };

    public float[] ProfileU { get { return Profile == PathProfile.CartTrack ? CartU : FootpathU; } }
    public float[] ProfileY { get { return Profile == PathProfile.CartTrack ? CartY : FootpathY; } }

    /// <summary>Catmull-Rom sample of the control points, t in 0..1 over the whole path.</summary>
    public Vector3 SampleSpline(float t, out Vector3 tangent)
    {
        int n = ControlPoints.Length;
        float scaled = t * (n - 1);
        int i = Mathf.Min(Mathf.FloorToInt(scaled), n - 2);
        float f = scaled - i;
        Vector3 p0 = ControlPoints[Mathf.Max(i - 1, 0)].position;
        Vector3 p1 = ControlPoints[i].position;
        Vector3 p2 = ControlPoints[i + 1].position;
        Vector3 p3 = ControlPoints[Mathf.Min(i + 2, n - 1)].position;
        tangent = (p2 - p0) * 0.5f; // good enough for orientation
        return 0.5f * ((2f * p1) + (-p0 + p2) * f + (2f * p0 - 5f * p1 + 4f * p2 - p3) * f * f
                     + (-p0 + 3f * p1 - 3f * p2 + p3) * f * f * f);
    }

    float GroundHeight(Vector3 at, float fallbackY)
    {
        Ray ray = new Ray(at + Vector3.up * 5f, Vector3.down);
        RaycastHit hit;
        if (Physics.Raycast(ray, out hit, 20f, GroundLayers))
            return hit.point.y;
        return fallbackY;
    }

#if UNITY_EDITOR
    public Mesh GenerateMesh()
    {
        if (ControlPoints == null || ControlPoints.Length < 2)
        {
            Debug.LogError("PathRibbon: assign at least 2 control points.", this);
            return null;
        }
        float[] us = ProfileU;
        float[] ys = ProfileY;
        int across = us.Length;
        int spans = ControlPoints.Length - 1;
        int rows = spans * StepsPerSpan + 1;

        Vector3[] verts = new Vector3[rows * across];
        Vector2[] uvs = new Vector2[rows * across];
        int[] tris = new int[(rows - 1) * (across - 1) * 6];

        float cumulative = 0f;
        Vector3 prevCentre = Vector3.zero;

        for (int r = 0; r < rows; r++)
        {
            float t = (float)r / (rows - 1);
            Vector3 tangent;
            Vector3 centre = SampleSpline(t, out tangent);
            tangent.y = 0f;
            if (tangent.sqrMagnitude < 1e-6f) tangent = Vector3.forward;
            tangent.Normalize();
            Vector3 side = new Vector3(-tangent.z, 0f, tangent.x); // perpendicular, horizontal

            if (r > 0) cumulative += Vector3.Distance(centre, prevCentre);
            prevCentre = centre;

            int spanIndex = Mathf.Min(Mathf.FloorToInt(t * spans), spans - 1);
            bool mirror = (spanIndex % 2) == 1; // alternate-span U mirror, breaks tiling

            for (int c = 0; c < across; c++)
            {
                Vector3 p = centre + side * ((us[c] - 0.5f) * Width);
                float gy = GroundHeight(p, centre.y);
                p.y = gy + Lift + ys[c];
                int idx = r * across + c;
                verts[idx] = transform.InverseTransformPoint(p);
                float u = mirror ? 1f - us[c] : us[c];
                uvs[idx] = new Vector2(u, cumulative / Mathf.Max(TileLength, 0.01f));
            }
        }

        int ti = 0;
        for (int r = 0; r < rows - 1; r++)
        {
            for (int c = 0; c < across - 1; c++)
            {
                int a = r * across + c;
                int b = a + 1;
                int d = a + across;
                int e = d + 1;
                tris[ti++] = a; tris[ti++] = d; tris[ti++] = b;
                tris[ti++] = b; tris[ti++] = d; tris[ti++] = e;
            }
        }

        Mesh mesh = new Mesh();
        mesh.name = gameObject.name + " Ribbon";
        mesh.vertices = verts;
        mesh.uv = uvs;
        mesh.triangles = tris;
        mesh.RecalculateNormals();
        mesh.RecalculateBounds();
        return mesh;
    }
#endif
}

#if UNITY_EDITOR
[CustomEditor(typeof(PathRibbon))]
public class PathRibbonEditor : Editor
{
    public override void OnInspectorGUI()
    {
        DrawDefaultInspector();
        PathRibbon path = (PathRibbon)target;
        EditorGUILayout.Space();
        if (GUILayout.Button("Generate Ribbon Mesh", GUILayout.Height(36)))
        {
            Mesh mesh = path.GenerateMesh();
            if (mesh != null)
            {
                string dir = "Assets/GeneratedRibbons";
                if (!Directory.Exists(dir)) Directory.CreateDirectory(dir);
                string assetPath = dir + "/" + path.gameObject.name + " Ribbon.asset";
                Mesh existing = AssetDatabase.LoadAssetAtPath<Mesh>(assetPath);
                if (existing != null)
                {
                    EditorUtility.CopySerialized(mesh, existing);
                    Object.DestroyImmediate(mesh);
                    mesh = existing;
                }
                else
                {
                    AssetDatabase.CreateAsset(mesh, assetPath);
                }
                AssetDatabase.SaveAssets();
                path.GetComponent<MeshFilter>().sharedMesh = mesh;
                EditorUtility.SetDirty(path);
                Debug.Log("PathRibbon: generated " + mesh.vertexCount + " vertices, saved to " + assetPath, path);
            }
        }
        EditorGUILayout.HelpBox(
            "After generating: assign a material using QuestShaders/Dirt Path & Ground Blend, " +
            "Mode = Ribbon, and set its Path Width to this ribbon's Width (" + path.Width + " m).",
            MessageType.Info);
    }
}
#endif
