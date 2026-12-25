// Editor-only generator for the Quest/Snow shader flake mesh.
// Put this file anywhere in Assets (an Editor folder is not required; the
// code is wrapped in UNITY_EDITOR). Menu: Tools > Quest Snow > Generate
// Flake Mesh. Creates a mesh asset + a scene object with the material slot
// left for you to assign a Quest/Snow material.
// Mesh contract: per flake 4 verts / 2 tris; POSITION = base position in a
// unit cube (same for all 4 corners), UV0 = quad corner (0,0)(1,0)(1,1)(0,1).
// Bounds are set large so the snowfall is never frustum-culled early.
#if UNITY_EDITOR
using UnityEditor;
using UnityEngine;

public static class SnowFlakeMeshGenerator
{
    [MenuItem("Tools/Quest Snow/Generate Flake Mesh (6000)")]
    static void Generate6000() { Generate(6000); }

    [MenuItem("Tools/Quest Snow/Generate Flake Mesh (3000, lighter)")]
    static void Generate3000() { Generate(3000); }

    [MenuItem("Tools/Quest Snow/Generate Flake Mesh (12000, blizzard)")]
    static void Generate12000() { Generate(12000); }

    static void Generate(int flakes)
    {
        var verts = new Vector3[flakes * 4];
        var uvs = new Vector2[flakes * 4];
        var tris = new int[flakes * 6];
        var corners = new[]
        {
            new Vector2(0, 0), new Vector2(1, 0),
            new Vector2(1, 1), new Vector2(0, 1)
        };
        var rng = new System.Random(12345);
        for (int f = 0; f < flakes; f++)
        {
            var basePos = new Vector3(
                (float)rng.NextDouble(),
                (float)rng.NextDouble(),
                (float)rng.NextDouble());
            for (int c = 0; c < 4; c++)
            {
                verts[f * 4 + c] = basePos;
                uvs[f * 4 + c] = corners[c];
            }
            int v = f * 4, t = f * 6;
            tris[t] = v; tris[t + 1] = v + 1; tris[t + 2] = v + 2;
            tris[t + 3] = v; tris[t + 4] = v + 2; tris[t + 5] = v + 3;
        }

        var mesh = new Mesh { name = "SnowFlakes_" + flakes };
        mesh.indexFormat = flakes * 4 > 65535
            ? UnityEngine.Rendering.IndexFormat.UInt32
            : UnityEngine.Rendering.IndexFormat.UInt16;
        mesh.vertices = verts;
        mesh.uv = uvs;
        mesh.triangles = tris;
        // Volume is applied in the shader; keep bounds generous (metres).
        mesh.bounds = new Bounds(new Vector3(10, 6, 10), new Vector3(60, 40, 60));

        string path = AssetDatabase.GenerateUniqueAssetPath(
            "Assets/SnowFlakes_" + flakes + ".asset");
        AssetDatabase.CreateAsset(mesh, path);
        AssetDatabase.SaveAssets();

        var go = new GameObject("Snow Volume (" + flakes + " flakes)");
        var mf = go.AddComponent<MeshFilter>();
        mf.sharedMesh = mesh;
        var mr = go.AddComponent<MeshRenderer>();
        mr.shadowCastingMode = UnityEngine.Rendering.ShadowCastingMode.Off;
        mr.receiveShadows = false;
        Selection.activeGameObject = go;
        Debug.Log("Quest Snow: created " + path + ". Assign a material using " +
                  "shader Quest/Snow, then position the object so the volume " +
                  "(origin to origin + Volume Size) covers the area. " +
                  "Do not scale the object.");
    }
}
#endif
