// AsphaltRoadBakeWindow.cs - bake Quest/AsphaltRoad to PBR textures.
// Keep in an Editor folder inside Assets.
// Menu: Quest > Bake Asphalt Road.
//
// Read this first: the procedural pattern does not tile seamlessly,
// so this bakes ONE road stretch (UV 0..1 across the stretch, wrap
// Clamp) - not a repeating tile. Use it for a fixed, finished stretch
// of road on plain Standard material at zero procedural cost. If the
// road must repeat, stay procedural or accept a visible seam where
// the bake repeats. Markings and drain holes bake in as painted /
// alpha; set Bake Metres Across to your Road Width so marking line
// widths come out right.
using System.IO;
using UnityEditor;
using UnityEngine;

public class AsphaltRoadBakeWindow : EditorWindow
{
    Material mat;
    int size = 1024;
    float metres = 8f;
    string lastReport = "";

    [MenuItem("Quest/Bake Asphalt Road")]
    static void Open() { GetWindow<AsphaltRoadBakeWindow>("Bake Asphalt Road"); }

    void OnGUI()
    {
        mat = (Material)EditorGUILayout.ObjectField(
            "Asphalt material", mat, typeof(Material), false);
        size = EditorGUILayout.IntPopup("Texture size", size,
            new[] { "512", "1024", "2048" }, new[] { 512, 1024, 2048 });
        metres = EditorGUILayout.Slider("Metres across bake", metres, 2f, 40f);
        EditorGUILayout.HelpBox(
            "Bakes Albedo (alpha = drain-hole cutout), Normal and Mask " +
            "(R=roughness, G=unused, B=height) PNGs to " +
            "Assets/AsphaltRoadBakes. The material is restored " +
            "afterwards. Import Normal as Normal map; set wrap to " +
            "Clamp on all three (one stretch, not a tile). On the " +
            "Standard material set Smoothness source to Albedo Alpha " +
            "only if you feed it a smoothness map - the Mask R channel " +
            "is roughness, so invert it or use it as a guide. For a " +
            "cutout hole set Rendering Mode to Cutout.",
            MessageType.Info);
        GUI.enabled = mat != null && mat.shader.name == "Quest/AsphaltRoad";
        if (GUILayout.Button("Bake PBR set (one stretch)")) Bake();
        GUI.enabled = true;
        if (lastReport.Length > 0) EditorGUILayout.HelpBox(lastReport, MessageType.None);
    }

    void Bake()
    {
        float oldMode = mat.GetFloat("_BakeMode");
        float oldMetres = mat.GetFloat("_BakeMetres");
        mat.SetFloat("_BakeMetres", metres);
        string dir = "Assets/AsphaltRoadBakes";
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
        mat.SetFloat("_BakeMode", oldMode);
        mat.SetFloat("_BakeMetres", oldMetres);
        AssetDatabase.Refresh();
        lastReport = "Baked " + baseName + " Albedo/Normal/Mask (" + size +
                     "px, " + metres + " m across) to " + dir +
                     ". Wrap = Clamp; Normal texture type = Normal map.";
        Debug.Log("[AsphaltRoad] " + lastReport);
    }
}
