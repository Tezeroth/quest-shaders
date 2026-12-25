// CarpetFabricAltspaceSlimExport.cs — export a preset-only slim copy of
// Altspace/CarpetFabric. AltspaceVR / Unity 6000.3.21f1 / URP 17.4.0 /
// Creator SDK 4.0.46. Editor-only.
// Keep in an Editor folder inside Assets.
// Menu: Altspace > Export Slim Carpet Fabric Shader.
//
// Why: the full shader carries 31 patterns x 6 pile/weave types behind
// uniform branches. On Quest's Adreno GPU a uniform branch is coherent —
// the untaken side costs no execution — but the code still occupies
// instruction cache and compile time. No keywords for pattern/weave:
// that would multiply into 186+ variants. This exporter writes a copy
// with CARPET_SLIM_PATTERN / CARPET_SLIM_WEAVE defines injected at
// CARPET_SLIM_DEFINES_ANCHOR, so the compiler strips every other
// pattern/weave branch. Same Inspector properties (all 25, incl. Cull
// and border/edge rules), so material values carry straight over:
// duplicate the material, swap its shader to
// Altspace/CarpetFabricSlim, done. Keep the full shader for editing;
// ship the slim one. One slim shader name per project: a second export
// reuses the name — rename inside the file for two different slims.
using System.IO;
using UnityEditor;
using UnityEngine;

public class CarpetFabricAltspaceSlimExport : EditorWindow
{
    Material mat;
    string lastReport = "";

    [MenuItem("Altspace/Export Slim Carpet Fabric Shader")]
    static void Open()
    {
        var w = GetWindow<CarpetFabricAltspaceSlimExport>("Slim Carpet Export");
        if (Selection.activeObject is Material m &&
            m.shader.name == "Altspace/CarpetFabric") w.mat = m;
    }

    void OnGUI()
    {
        mat = (Material)EditorGUILayout.ObjectField(
            "Carpet/fabric material", mat, typeof(Material), false);
        EditorGUILayout.HelpBox(
            "Writes Assets/CarpetFabricAltspaceSlim/" +
            "CarpetFabricSlim_<material>.shader locked to this " +
            "material's pattern and weave. Duplicate the material " +
            "and assign Altspace/CarpetFabricSlim; all values carry over.",
            MessageType.Info);
        GUI.enabled = mat != null && mat.shader.name == "Altspace/CarpetFabric";
        if (GUILayout.Button("Export slim shader")) Export();
        GUI.enabled = true;
        if (lastReport.Length > 0)
            EditorGUILayout.HelpBox(lastReport, MessageType.None);
    }

    void Export()
    {
        string srcPath = AssetDatabase.GetAssetPath(mat.shader);
        string src = File.ReadAllText(srcPath);
        int pattern = Mathf.RoundToInt(mat.GetFloat("_Pattern"));
        int weave = Mathf.RoundToInt(mat.GetFloat("_Weave"));
        string defines =
            "\n            #define CARPET_SLIM_PATTERN " + pattern + ".0" +
            "\n            #define CARPET_SLIM_WEAVE " + weave + ".0\n";
        int cg = src.IndexOf("CARPET_SLIM_DEFINES_ANCHOR");
        if (cg < 0)
        {
            lastReport = "Could not find CARPET_SLIM_DEFINES_ANCHOR in " +
                         "the shader source; export aborted, nothing written.";
            return;
        }
        int insertAt = src.IndexOf('\n', cg) + 1;
        string slim = src.Substring(0, insertAt) + defines +
                      src.Substring(insertAt);
        slim = slim.Replace("Shader \"Altspace/CarpetFabric\"",
                            "Shader \"Altspace/CarpetFabricSlim\"");
        slim = slim.Replace("CustomEditor \"CarpetFabricAltspaceShaderGUI\"",
            "// Slim export: preset GUI removed (single pattern/weave).");
        string dir = "Assets/CarpetFabricAltspaceSlim";
        Directory.CreateDirectory(dir);
        string path = dir + "/CarpetFabricSlim_" +
                      mat.name.Replace(" ", "_") + ".shader";
        File.WriteAllText(path, slim);
        AssetDatabase.Refresh();
        lastReport = "Wrote " + path + " (pattern " + pattern +
                     ", weave " + weave + " locked). Duplicate the " +
                     "material and set its shader to " +
                     "Altspace/CarpetFabricSlim.";
        Debug.Log("[CarpetFabricAltspace] " + lastReport);
    }
}
