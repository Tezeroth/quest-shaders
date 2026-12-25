// CarpetFabricAltspaceBakeWindow.cs — bake Altspace/CarpetFabric to
// tileable PBR textures. AltspaceVR / Unity 6000.3.21f1 / URP 17.4.0 /
// Creator SDK 4.0.46. Editor-only.
// Keep in an Editor folder inside Assets.
// Menu: Altspace > Bake Carpet Fabric. Best for wall-to-wall carpet
// and distant fabric: bake once, use plain URP Lit at zero procedural
// cost (Lit also samples lightmaps, which the procedural port does
// not). Note: a baked rug loses pile sheen, fuzz, live presets and
// the solid-edge/border/backing behaviour — bake the field pattern
// and keep border/edge geometry separate, or keep hero rugs
// procedural. Mask is R=roughness, G=unused, B=height: URP Lit has
// no roughness slot, so set Smoothness by hand (~1 - Roughness) or
// repack into Lit Metallic map (R=metallic 0, A=smoothness=1-Mask R).
using System.IO;
using UnityEditor;
using UnityEngine;

public class CarpetFabricAltspaceBakeWindow : EditorWindow
{
    Material mat;
    int size = 1024;
    int tilesAcross = 4;
    string lastReport = "";

    [MenuItem("Altspace/Bake Carpet Fabric")]
    static void Open() { GetWindow<CarpetFabricAltspaceBakeWindow>("Bake Carpet Fabric"); }

    void OnGUI()
    {
        mat = (Material)EditorGUILayout.ObjectField(
            "Carpet/fabric material", mat, typeof(Material), false);
        size = EditorGUILayout.IntPopup("Texture size", size,
            new[] { "512", "1024", "2048" }, new[] { 512, 1024, 2048 });
        tilesAcross = EditorGUILayout.IntSlider("Pattern repeats across bake",
                                               tilesAcross, 1, 16);
        EditorGUILayout.HelpBox(
            "Bakes Albedo, Normal and Mask (R=roughness, G=unused, " +
            "B=height) PNGs to Assets/CarpetFabricAltspaceBakes. The material is " +
            "restored afterwards. Import Normal as Normal map; set wrap " +
            "to Repeat on all three. Persian medallion and border rugs " +
            "do not tile — keep those procedural.",
            MessageType.Info);
        GUI.enabled = mat != null && mat.shader.name == "Altspace/CarpetFabric";
        if (GUILayout.Button("Bake tileable PBR set")) Bake();
        GUI.enabled = true;
        if (lastReport.Length > 0) EditorGUILayout.HelpBox(lastReport, MessageType.None);
    }

    void Bake()
    {
        float scale = mat.GetFloat("_PatternScale");
        float bakeMetres = tilesAcross * scale;
        float oldMode = mat.GetFloat("_BakeMode");
        float oldTiles = mat.GetFloat("_BakeTiles");
        mat.SetFloat("_BakeTiles", tilesAcross);
        string dir = "Assets/CarpetFabricAltspaceBakes";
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
        mat.SetFloat("_BakeMode", oldMode);
        mat.SetFloat("_BakeTiles", oldTiles);
        AssetDatabase.Refresh();
        lastReport = "Baked " + baseName + " at " + size + "px. One bake " +
            "tile = " + bakeMetres.ToString("0.00") + " m square (" +
            tilesAcross + " repeats of " + scale.ToString("0.00") +
            " m). On a URP Lit material set Tiling to (surfaceWidth / " +
            bakeMetres.ToString("0.00") + ", surfaceDepth / " +
            bakeMetres.ToString("0.00") + ").";
        Debug.Log("[CarpetFabricAltspace] " + lastReport);
    }
}
