// LeafVolumeBaker.cs — Quest Shaders library #36 (Falling Leaves & Petals)
// EDITOR-ONLY script. It never runs in a build and never ships to Quest.
//
// What it does: generates ONE merged Mesh containing N bent-quad leaves
// (6 vertices / 4 triangles each). Every leaf's vertices sit at the mesh
// origin — the FallingLeaves vertex shader places, rotates, wraps and fades
// each leaf entirely on the GPU from the per-leaf random seeds this script
// writes into UV2 (TEXCOORD1). At runtime the mesh is one MeshRenderer, one
// material, one draw call, with zero CPU, Udon or ParticleSystem cost.
//
// How to use:
//   1. Put this file in a folder named Editor inside your project
//      (for example Assets/Shaders/Editor/LeafVolumeBaker.cs).
//   2. In Unity: menu Tools > Quest Shaders > Bake Falling Leaves Volume.
//   3. Set the leaf count / sizes, choose Petal Mode if this volume is
//      cherry petals, and click "Bake leaf volume mesh".
//   4. The mesh is saved as an asset at the path shown. Create a GameObject,
//      add a Mesh Filter (assign the baked mesh) and a Mesh Renderer, and
//      assign a material using the Quest/FallingLeaves shader.
//
// The mesh Bounds are deliberately huge (400 x 120 x 400 m): the shader
// moves leaves around the camera in world space, so the renderer's bounds
// must cover the whole play area or Unity will frustum-cull the entire
// field while leaves are still on screen. If your play area is bigger than
// that, enlarge Bounds on the saved mesh asset (or split the world into
// zone meshes, each with its own material _GroundY).

using UnityEngine;
using UnityEditor;

public class LeafVolumeBaker : EditorWindow
{
    private int leafCount = 250;
    private bool petalMode = false;
    private float leafSizeMin = 0.05f;   // metres across
    private float leafSizeMax = 0.12f;
    private float bend = 0.35f;          // centre-vein fold strength
    private int randomSeed = 12345;
    private string savePath = "Assets/Shaders/LeafVolume.asset";

    [MenuItem("Tools/Quest Shaders/Bake Falling Leaves Volume")]
    public static void Open()
    {
        GetWindow<LeafVolumeBaker>("Leaf Volume Baker");
    }

    private void OnGUI()
    {
        GUILayout.Label("Falling Leaves & Petals — volume baker", EditorStyles.boldLabel);
        EditorGUILayout.HelpBox(
            "Generates one merged mesh of bent quads with per-leaf seeds in UV2. " +
            "All motion happens in the Quest/FallingLeaves vertex shader; this " +
            "script is Editor-only and costs nothing at runtime.",
            MessageType.Info);

        leafCount = EditorGUILayout.IntSlider("Leaf count", leafCount, 10, 2000);
        petalMode = EditorGUILayout.Toggle("Petal mode (smaller, sakura sizes)", petalMode);
        if (petalMode)
        {
            leafSizeMin = 0.035f; leafSizeMax = 0.06f;
            EditorGUILayout.HelpBox("Petal mode: leaf size forced to 3.5–6 cm (real 1.5–3 cm petals, exaggerated for VR readability). Also set _PetalMode = 1 on the material.", MessageType.None);
        }
        else
        {
            leafSizeMin = EditorGUILayout.FloatField("Leaf size min (m)", leafSizeMin);
            leafSizeMax = EditorGUILayout.FloatField("Leaf size max (m)", leafSizeMax);
        }
        bend = EditorGUILayout.Slider("Centre-vein bend", bend, 0f, 1f);
        randomSeed = EditorGUILayout.IntField("Random seed (layout)", randomSeed);
        savePath = EditorGUILayout.TextField("Save mesh asset to", savePath);

        EditorGUILayout.Space();
        if (GUILayout.Button("Bake leaf volume mesh"))
        {
            Bake();
        }
        EditorGUILayout.HelpBox(
            "Budget guide: 200–500 leaves is the sensible Quest range. " +
            "Triangles are trivial (4 per leaf); shaded fragments are the real cost.",
            MessageType.None);
    }

    private void Bake()
    {
        var rng = new System.Random(randomSeed);

        int vertCount = leafCount * 6;
        var positions = new Vector3[vertCount];
        var normals = new Vector3[vertCount];
        var uvs = new Vector2[vertCount];
        var seeds = new Vector4[vertCount];
        var indices = new int[leafCount * 12];

        // Bent quad grid: x in {-0.5, 0, 0.5}, y in {-0.5, 0.5}.
        // z folds up away from the centre vein: z = bend * size * 2 * x^2.
        float[] gx = { -0.5f, 0f, 0.5f, -0.5f, 0f, 0.5f };
        float[] gy = { -0.5f, -0.5f, -0.5f, 0.5f, 0.5f, 0.5f };
        int[] tris = { 0, 1, 3, 1, 4, 3, 1, 2, 4, 2, 5, 4 };

        for (int leaf = 0; leaf < leafCount; leaf++)
        {
            float size = Mathf.Lerp(leafSizeMin, leafSizeMax, (float)rng.NextDouble());
            var seed = new Vector4(
                (float)rng.NextDouble(),
                (float)rng.NextDouble(),
                (float)rng.NextDouble(),
                (float)rng.NextDouble());

            int v0 = leaf * 6;
            for (int k = 0; k < 6; k++)
            {
                float x = gx[k], y = gy[k];
                float z = bend * size * 2f * x * x;
                positions[v0 + k] = new Vector3(x * size, y * size, z);
                // Fold normal from the slope dz/dx = bend * size * 4x (per metre of x*size).
                float slope = bend * 4f * x;
                normals[v0 + k] = new Vector3(-slope, 0f, 1f).normalized;
                uvs[v0 + k] = new Vector2(x + 0.5f, y + 0.5f);
                seeds[v0 + k] = seed;
            }
            int i0 = leaf * 12;
            for (int k = 0; k < 12; k++) indices[i0 + k] = v0 + tris[k];
        }

        var mesh = new Mesh();
        mesh.name = petalMode ? "PetalVolume" : "LeafVolume";
        mesh.vertices = positions;
        mesh.normals = normals;
        mesh.uv = uvs;
        mesh.SetUVs(1, seeds);
        mesh.triangles = indices;
        // Deliberately huge: the shader wraps leaves around the camera, so the
        // renderer must never be frustum-culled inside the play area.
        mesh.bounds = new Bounds(Vector3.zero, new Vector3(400f, 120f, 400f));

        string dir = System.IO.Path.GetDirectoryName(savePath);
        if (!AssetDatabase.IsValidFolder(dir))
        {
            string parent = System.IO.Path.GetDirectoryName(dir);
            string leaf = System.IO.Path.GetFileName(dir);
            if (AssetDatabase.IsValidFolder(parent)) AssetDatabase.CreateFolder(parent, leaf);
        }
        var existing = AssetDatabase.LoadAssetAtPath<Mesh>(savePath);
        if (existing != null)
        {
            EditorUtility.CopySerialized(mesh, existing);
            AssetDatabase.SaveAssets();
            Debug.Log("[LeafVolumeBaker] Updated existing mesh at " + savePath + " (" + leafCount + " leaves, " + (leafCount * 4) + " triangles).");
            DestroyImmediate(mesh);
        }
        else
        {
            AssetDatabase.CreateAsset(mesh, savePath);
            AssetDatabase.SaveAssets();
            Debug.Log("[LeafVolumeBaker] Baked mesh at " + savePath + " (" + leafCount + " leaves, " + (leafCount * 4) + " triangles).");
        }
    }
}
