// RustedMetalAltspaceBakeWindow.cs — bake Altspace/RustedMetal to
// tileable PBR textures (AltspaceVR / Unity 6000.3.21f1 / URP 17.4.0).
// Renamed from VRChat RustedMetalBakeWindow; bake logic identical,
// menu/shader name and URP Lit guidance updated. Editor-only.
// Keep in an Editor folder inside Assets. Menu: Altspace > Bake Rusted Metal.
// Use when metalwork is far away / fills little screen: bake once, then use a
// plain URP Lit material (albedo + normal + mask) at zero procedural cost.
// The bake covers a whole number of plates, and noise frequencies snap to
// whole cells across it, so the result tiles seamlessly. The world smart
// masks (edge wear/rust, gravity streaks, up-facing pooling) are NOT baked:
// they belong to the placed object, so keep gates/castings procedural and
// bake sheet, plate and tread. Set the URP Lit material's tiling to
// (width / bakeMetres, height / bakeMetres) — the window reports bakeMetres.
using System.IO;
using UnityEditor;
using UnityEngine;

public class RustedMetalAltspaceBakeWindow : EditorWindow
{
    Material mat;
    int size = 1024;
    int platesAcross = 2;
    string lastReport = "";

    [MenuItem("Altspace/Bake Rusted Metal")]
    static void Open() { GetWindow<RustedMetalAltspaceBakeWindow>("Bake Rusted Metal"); }

    void OnGUI()
    {
        mat = (Material)EditorGUILayout.ObjectField("Metal material", mat, typeof(Material), false);
        size = EditorGUILayout.IntPopup("Texture size", size,
            new[] { "512", "1024", "2048" }, new[] { 512, 1024, 2048 });
        platesAcross = EditorGUILayout.IntSlider("Plates across", platesAcross, 1, 8);
        EditorGUILayout.HelpBox(
            "Bakes Albedo, Normal, Height and Mask (R=roughness, G=metallic, " +
            "B=occlusion) PNGs to Assets/RustedMetalBakes. The material is " +
            "restored afterwards. Import Normal as Normal map; set wrap to " +
            "Repeat. Edge/streak/pooling masks are not baked.",
            MessageType.Info);
        GUI.enabled = mat != null && mat.shader.name == "Altspace/RustedMetal";
        if (GUILayout.Button("Bake tileable PBR set")) Bake();
        GUI.enabled = true;
        if (lastReport.Length > 0) EditorGUILayout.HelpBox(lastReport, MessageType.None);
    }

    void Bake()
    {
        float plate = Mathf.Max(mat.GetFloat("_PlateSize"), 0.05f);
        float pattern = mat.GetFloat("_Pattern");
        float bakeMetres = platesAcross * plate;
        // Corrugated pitch is 76 mm: round the bake to whole pitches.
        if (Mathf.Abs(pattern - 2f) < 0.5f)
            bakeMetres = Mathf.Max(0.076f, Mathf.Round(bakeMetres / 0.076f) * 0.076f);

        // Save state, force a clean tileable bake, restore after.
        float oldUvX = mat.GetFloat("_UVScale");
        float oldUvY = mat.GetFloat("_UVScaleY");
        float oldScale = mat.GetFloat("_PatternScale");
        float oldRot = mat.GetFloat("_Rotation");
        mat.SetFloat("_UVScale", bakeMetres);
        mat.SetFloat("_UVScaleY", bakeMetres);
        mat.SetFloat("_PatternScale", 1f);
        mat.SetFloat("_Rotation", 0f);
        mat.SetFloat("_BakePeriod", bakeMetres);

        string dir = "Assets/RustedMetalBakes";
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
        mat.SetFloat("_BakePeriod", 0f);
        mat.SetFloat("_UVScale", oldUvX);
        mat.SetFloat("_UVScaleY", oldUvY);
        mat.SetFloat("_PatternScale", oldScale);
        mat.SetFloat("_Rotation", oldRot);
        AssetDatabase.Refresh();
        lastReport = "Baked " + platesAcross + " plates across. One tile of " +
            "texture covers " + bakeMetres.ToString("0.00") + " m x " +
            bakeMetres.ToString("0.00") + " m. On a UV 0-1 plane set URP Lit " +
            "tiling to (width/" + bakeMetres.ToString("0.00") + ", height/" +
            bakeMetres.ToString("0.00") + ").";
    }
}
