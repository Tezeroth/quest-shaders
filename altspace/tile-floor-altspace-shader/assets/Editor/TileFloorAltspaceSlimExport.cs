// TileFloorAltspaceSlimExport.cs — export a preset-only slim copy of
// Altspace/TileFloor. AltspaceVR / Unity 6000.3.21f1 / URP 17.4.0 /
// Creator SDK 4.0.46. Editor-only.
// Keep in an Editor folder inside Assets.
// Menu: Altspace > Export Slim Tile Floor Shader (selected material).
//
// Why: the full shader carries 6 layouts x 13 materials behind uniform
// branches. On Quest's Adreno GPU a uniform branch is coherent — the untaken
// side costs no execution — but the code still occupies instruction cache
// and shader compile time. There are deliberately no keywords/multi_compile
// for layouts or materials: that would multiply into 78+ variants to
// compile, ship and keep warm. Instead this exporter writes a copy of the
// shader with TILE_SLIM_LAYOUT / TILE_SLIM_MATERIAL (and optionally
// TILE_SLIM_NO_POM) defines injected, so the preprocessor physically
// removes every other layout and material. The slim shader keeps all the
// same Inspector properties, so your material values carry straight over:
// duplicate the material, swap its shader to Altspace/TileFloorSlim, done.
// Keep the full shader in the project for editing; ship the slim one.
using System.IO;
using UnityEditor;
using UnityEngine;

public class TileFloorAltspaceSlimExport : EditorWindow
{
    Material mat;
    bool stripPOM = false;
    string lastReport = "";

    [MenuItem("Altspace/Export Slim Tile Floor Shader")]
    static void Open()
    {
        var w = GetWindow<TileFloorAltspaceSlimExport>("Slim Tile Floor");
        if (Selection.activeObject is Material m &&
            m.shader.name == "Altspace/TileFloor") w.mat = m;
    }

    void OnGUI()
    {
        mat = (Material)EditorGUILayout.ObjectField(
            "Tile floor material", mat, typeof(Material), false);
        stripPOM = EditorGUILayout.Toggle(
            "Also strip POM parallax code", stripPOM);
        EditorGUILayout.HelpBox(
            "Writes Assets/TileFloorAltspaceSlim/TileFloorSlim_<material>.shader " +
            "containing only this material's layout and material type. " +
            "Then duplicate the material and set its shader to " +
            "Altspace/TileFloorSlim — all values carry over.",
            MessageType.Info);
        GUI.enabled = mat != null && mat.shader.name == "Altspace/TileFloor";
        if (GUILayout.Button("Export slim shader")) Export();
        GUI.enabled = true;
        if (lastReport.Length > 0)
            EditorGUILayout.HelpBox(lastReport, MessageType.None);
    }

    void Export()
    {
        string srcPath = AssetDatabase.GetAssetPath(mat.shader);
        string src = File.ReadAllText(srcPath);
        int layout = Mathf.RoundToInt(mat.GetFloat("_Layout"));
        int material = Mathf.RoundToInt(mat.GetFloat("_MaterialType"));

        string defines =
            "\n            #define TILE_SLIM_LAYOUT " + layout +
            "\n            #define TILE_SLIM_MATERIAL " + material +
            (stripPOM ? "\n            #define TILE_SLIM_NO_POM 1" : "") + "\n";
        int cg = src.IndexOf("TILE_SLIM_DEFINES_ANCHOR");
        if (cg < 0)
        {
            lastReport = "Could not find TILE_SLIM_DEFINES_ANCHOR in " +
                         "the shader source; export aborted, nothing written.";
            return;
        }
        int insertAt = src.IndexOf('\n', cg) + 1;
        string slim = src.Substring(0, insertAt) + defines +
                      src.Substring(insertAt);
        slim = slim.Replace("Shader \"Altspace/TileFloor\"",
                            "Shader \"Altspace/TileFloorSlim\"");
        slim = slim.Replace("CustomEditor \"TileFloorAltspaceShaderGUI\"",
                            "// Slim export: preset GUI removed (single layout/material).");

        string dir = "Assets/TileFloorAltspaceSlim";
        Directory.CreateDirectory(dir);
        string file = dir + "/TileFloorSlim_" +
                      mat.name.Replace(" ", "_") + ".shader";
        File.WriteAllText(file, slim);
        AssetDatabase.Refresh();

        lastReport = "Wrote " + file + " (layout " + layout + ", material " +
            material + (stripPOM ? ", POM stripped" : "") + "). Duplicate " +
            "the material and set its shader to Altspace/TileFloorSlim.";
        Debug.Log("[TileFloorAltspace] " + lastReport);
    }
}
