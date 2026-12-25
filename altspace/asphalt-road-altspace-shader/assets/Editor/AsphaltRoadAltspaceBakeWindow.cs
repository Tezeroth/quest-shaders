// AsphaltRoadAltspaceBakeWindow.cs - bake Altspace/AsphaltRoad to PBR
// textures. AltspaceVR / Unity 6000.3.21f1 / URP 17.4.0 /
// Creator SDK 4.0.46. Editor-only.
// Keep in an Editor folder inside Assets.
// Menu: Altspace > Bake Asphalt Road.
//
// Read this first: the procedural pattern does not tile seamlessly,
// so this bakes ONE road stretch (UV 0..1 across the stretch, wrap
// Clamp) - not a repeating tile. Use it for a fixed, finished stretch
// of road on plain URP Lit at zero procedural cost (Lit also samples
// lightmaps, which the procedural port does not). If the road must
// repeat, stay procedural or accept a visible seam where the bake
// repeats. Markings and drain holes bake in as painted / alpha; set
// Bake Metres Across to your Road Width so marking line widths come
// out right. Wet sheen / wear / dirt bake in as they are at bake
// time - a baked road cannot get wetter, and puddles still need the
// separate Altspace/RainFloor overlay plane above it. Mask is
// R=roughness, G=unused, B=height: URP Lit has no roughness slot, so
// set Smoothness by hand (~1 - Roughness) or repack into the Lit
// Metallic map (R=metallic 0, A=smoothness=1-Mask R, Smoothness
// source = Metallic Alpha).
using System.IO;
using UnityEditor;
using UnityEngine;

public class AsphaltRoadAltspaceBakeWindow : EditorWindow
{
    Material mat;
    int size = 1024;
    float metres = 8f;
    string lastReport = "";

    [MenuItem("Altspace/Bake Asphalt Road")]
    static void Open() { GetWindow<AsphaltRoadAltspaceBakeWindow>("Bake Asphalt Road"); }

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
            "Assets/AsphaltRoadAltspaceBakes. The material is restored " +
            "afterwards. Import Normal as Normal map; set wrap to " +
            "Clamp on all three (one stretch, not a tile). On URP " +
            "Lit: Base Map = Albedo, Normal Map = Normal, " +
            "Smoothness ~1 - Roughness by hand or repack Mask R " +
            "into Metallic map alpha (R=0 metallic, A=1-roughness; " +
            "Smoothness source = Metallic Alpha). For a cutout " +
            "drain hole tick Alpha Clipping on Lit (Base Map " +
            "alpha is the hole).",
            MessageType.Info);
        GUI.enabled = mat != null && mat.shader.name == "Altspace/AsphaltRoad";
        if (GUILayout.Button("Bake PBR set (one stretch)")) Bake();
        GUI.enabled = true;
        if (lastReport.Length > 0) EditorGUILayout.HelpBox(lastReport, MessageType.None);
    }

    void Bake()
    {
        float oldMode = mat.GetFloat("_BakeMode");
        float oldMetres = mat.GetFloat("_BakeMetres");
        mat.SetFloat("_BakeMetres", metres);
        string dir = "Assets/AsphaltRoadAltspaceBakes";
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
        Debug.Log("[AsphaltRoadAltspace] " + lastReport);
    }
}
