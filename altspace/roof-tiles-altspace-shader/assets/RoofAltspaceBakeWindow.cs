// RoofAltspaceBakeWindow.cs — bake Altspace/RoofTiles to tileable PBR
// textures (AltspaceVR / Unity 6000.3.21f1 / URP 17.4.0). Renamed from
// the VRChat RoofBakeWindow; bake logic identical, menu/shader name and
// URP Lit guidance updated. Editor-only.
// Keep in an Editor folder inside Assets. Menu: Altspace > Bake Roof Tiles.
// Use when a roof is far away / fills little screen: bake once, then use a
// plain URP Lit material (albedo + normal; mask repacked, see README) at zero procedural cost.
// The bake covers a whole number of tiles across and courses up, so the
// tile/course layout repeats; per-tile tint, noise and weathering
// patches are not periodic, so check the repeat seam. Set the URP Lit material's tiling to
// (roofWidth / bakeWidthMetres, slopeLength / bakeHeightMetres) — the
// window reports both metre sizes after baking.
using System.IO;
using UnityEditor;
using UnityEngine;

public class RoofAltspaceBakeWindow : EditorWindow
{
    Material mat;
    int size = 1024;
    int tilesAcross = 4;
    string lastReport = "";

    [MenuItem("Altspace/Bake Roof Tiles")]
    static void Open() { GetWindow<RoofAltspaceBakeWindow>("Bake Roof Tiles"); }

    void OnGUI()
    {
        mat = (Material)EditorGUILayout.ObjectField("Roof material", mat, typeof(Material), false);
        size = EditorGUILayout.IntPopup("Texture size", size,
            new[] { "512", "1024", "2048" }, new[] { 512, 1024, 2048 });
        tilesAcross = EditorGUILayout.IntSlider("Tiles across", tilesAcross, 2, 12);
        EditorGUILayout.HelpBox(
            "Bakes Albedo, Normal, Height and Mask (R=roughness, G=metallic, " +
            "B=occlusion) PNGs to Assets/RoofBakes. The material is restored " +
            "afterwards. Import Normal as Normal map; set wrap to Repeat.",
            MessageType.Info);
        GUI.enabled = mat != null && mat.shader.name == "Altspace/RoofTiles";
        if (GUILayout.Button("Bake tileable PBR set")) Bake();
        GUI.enabled = true;
        if (lastReport.Length > 0) EditorGUILayout.HelpBox(lastReport, MessageType.None);
    }

    void Bake()
    {
        float tileW = mat.GetFloat("_TileWidth");
        float gauge = Mathf.Max(mat.GetFloat("_Gauge"), 0.01f);
        int courses = Mathf.Max(2, Mathf.RoundToInt(tilesAcross * tileW / gauge));
        float bakeW = tilesAcross * tileW;       // metres covered across
        float bakeH = courses * gauge;           // metres covered up-slope

        // Save state, force a clean tileable UV bake, restore after.
        float oldProj = mat.GetFloat("_Projection");
        float oldRot = mat.GetFloat("_Rotation");
        float oldPom = mat.GetFloat("_POMSteps");
        float oldUvX = mat.GetFloat("_UVScale");
        float oldUvY = mat.GetFloat("_UVScaleY");
        mat.SetFloat("_Projection", 2f);
        mat.SetFloat("_Rotation", 0f);
        mat.SetFloat("_POMSteps", 0f);
        mat.SetFloat("_UVScale", bakeW);
        mat.SetFloat("_UVScaleY", bakeH);

        string dir = "Assets/RoofBakes";
        Directory.CreateDirectory(dir);
        string baseName = mat.name.Replace(" ", "_");
        string[] names = { "Albedo", "Normal", "Height", "Mask" };
        var rt = new RenderTexture(size, size, 0, RenderTextureFormat.ARGB32);
        var tex = new Texture2D(size, size, TextureFormat.RGBA32, false);
        for (int mode = 1; mode <= 4; mode++)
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

        mat.SetFloat("_BakeMode", 0f);
        mat.SetFloat("_Projection", oldProj);
        mat.SetFloat("_Rotation", oldRot);
        mat.SetFloat("_POMSteps", oldPom);
        mat.SetFloat("_UVScale", oldUvX);
        mat.SetFloat("_UVScaleY", oldUvY);
        AssetDatabase.Refresh();
        lastReport = "Baked " + tilesAcross + " tiles x " + courses + " courses. " +
            "One tile of texture covers " + bakeW.ToString("0.00") + " m across x " +
            bakeH.ToString("0.00") + " m up-slope. On a UV 0-1 roof plane set " +
            "URP Lit tiling to (width/" + bakeW.ToString("0.00") +
            ", slopeLength/" + bakeH.ToString("0.00") + ").";
    }
}
