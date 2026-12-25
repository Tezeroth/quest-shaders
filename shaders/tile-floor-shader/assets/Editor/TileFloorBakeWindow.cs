// TileFloorBakeWindow.cs — bake Quest/TileFloor to tileable PBR textures.
// Keep in an Editor folder inside Assets. Menu: Quest > Bake Tile Floor.
// Use when a floor is far away, fills little screen, or you want the
// procedural cost gone entirely: bake once, then use a plain Standard
// material (albedo + normal; the Mask PNG is R=roughness, G=unused,
// B=height and is not a direct Standard slot) at zero procedural cost.
// The bake renders the pattern unrotated in UV space, ignoring the
// material's Projection, Pattern Rotation and POM settings. Repeat is
// seamless only for Square / Running bond / Octagon and dot layouts
// (even tiles-across for checker/parity patterns); Diamond, Hexagon and
// Plank bakes will seam where the texture repeats. Set the Standard
// material's tiling to (floorWidth / bakeMetres, floorDepth / bakeMetres)
// — the window reports the metre size the whole bake texture covers.
using System.IO;
using UnityEditor;
using UnityEngine;

public class TileFloorBakeWindow : EditorWindow
{
    Material mat;
    int size = 1024;
    int tilesAcross = 4;
    string lastReport = "";

    [MenuItem("Quest/Bake Tile Floor")]
    static void Open() { GetWindow<TileFloorBakeWindow>("Bake Tile Floor"); }

    void OnGUI()
    {
        mat = (Material)EditorGUILayout.ObjectField("Tile floor material", mat, typeof(Material), false);
        size = EditorGUILayout.IntPopup("Texture size", size,
            new[] { "512", "1024", "2048" }, new[] { 512, 1024, 2048 });
        tilesAcross = EditorGUILayout.IntSlider("Tiles across bake", tilesAcross, 1, 16);
        EditorGUILayout.HelpBox(
            "Bakes Albedo, Normal and Mask (R=roughness, G=unused, " +
            "B=height) PNGs to Assets/TileFloorBakes. Assign the material " +
            "above first; it is restored afterwards. The bake is unrotated " +
            "UV space and ignores Projection, Pattern Rotation and POM. " +
            "Import Normal as Normal map; set wrap to Repeat. Seamless " +
            "repeat only for Square / Running bond / Octagon and dot " +
            "(even tiles-across for checker/parity); Diamond, Hexagon " +
            "and Plank will seam. Mask is not a direct Standard slot.",
            MessageType.Info);
        GUI.enabled = mat != null && mat.shader.name == "Quest/TileFloor";
        if (GUILayout.Button("Bake tileable PBR set")) Bake();
        GUI.enabled = true;
        if (lastReport.Length > 0) EditorGUILayout.HelpBox(lastReport, MessageType.None);
    }

    void Bake()
    {
        float tileSize = mat.GetFloat("_TileSize");
        float bakeMetres = tilesAcross * tileSize;

        float oldBakeMode = mat.GetFloat("_BakeMode");
        float oldBakeTiles = mat.GetFloat("_BakeTiles");
        mat.SetFloat("_BakeTiles", tilesAcross);

        string dir = "Assets/TileFloorBakes";
        Directory.CreateDirectory(dir);
        string baseName = mat.name.Replace(" ", "_");
        string[] names = { "Albedo", "Normal", "Mask" };
        var rt = new RenderTexture(size, size, 0, RenderTextureFormat.ARGB32);
        var tex = new Texture2D(size, size, TextureFormat.RGBA32, false);
        for (int mode = 1; mode <= 3; mode++)
        {
            mat.SetFloat("_BakeMode", mode);
            Graphics.Blit(null, rt, mat);
            RenderTexture.active = rt;
            tex.ReadPixels(new Rect(0, 0, size, size), 0, 0);
            tex.Apply();
            File.WriteAllBytes(dir + "/" + baseName + "_" + names[mode - 1] + ".png",
                               tex.EncodeToPNG());
        }
        RenderTexture.active = null;
        DestroyImmediate(rt);
        DestroyImmediate(tex);
        mat.SetFloat("_BakeMode", oldBakeMode);
        mat.SetFloat("_BakeTiles", oldBakeTiles);
        AssetDatabase.Refresh();

        lastReport = "Baked " + baseName + " at " + size + "px. The bake texture covers " +
            bakeMetres.ToString("0.00") + " m square (" + tilesAcross +
            " tiles of " + tileSize.ToString("0.00") + " m). On a Standard " +
            "material set Tiling to (floorWidth / " + bakeMetres.ToString("0.00") +
            ", floorDepth / " + bakeMetres.ToString("0.00") + ").";
        Debug.Log("[TileFloor] " + lastReport);
    }
}
