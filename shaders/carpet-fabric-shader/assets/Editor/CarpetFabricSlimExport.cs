// CarpetFabricSlimExport.cs — export a preset-only slim shader.
// Keep in an Editor folder inside Assets. Menu: Quest > Export Slim
// Carpet Fabric Shader. Locks pattern + weave as compile-time defines
// so the compiler strips every other pattern/weave branch.
using System.IO;
using UnityEditor;
using UnityEngine;

public class CarpetFabricSlimExport : EditorWindow
{
    Material mat;
    string lastReport = "";

    [MenuItem("Quest/Export Slim Carpet Fabric Shader")]
    static void Open() { GetWindow<CarpetFabricSlimExport>("Slim Carpet Export"); }

    void OnGUI()
    {
        mat = (Material)EditorGUILayout.ObjectField(
            "Carpet/fabric material", mat, typeof(Material), false);
        EditorGUILayout.HelpBox(
            "Writes Assets/CarpetFabricSlim/CarpetFabricSlim_<material>.shader " +
            "locked to this material's pattern and weave. Duplicate the " +
            "material and assign the slim shader; all values carry over.",
            MessageType.Info);
        GUI.enabled = mat != null && mat.shader.name == "Quest/CarpetFabric";
        if (GUILayout.Button("Export slim shader")) Export();
        GUI.enabled = true;
        if (lastReport.Length > 0) EditorGUILayout.HelpBox(lastReport, MessageType.None);
    }

    void Export()
    {
        string srcPath = AssetDatabase.GetAssetPath(mat.shader);
        string src = File.ReadAllText(srcPath);
        int pattern = Mathf.RoundToInt(mat.GetFloat("_Pattern"));
        int weave = Mathf.RoundToInt(mat.GetFloat("_Weave"));
        string safe = mat.name.Replace(" ", "_");
        string defines =
            "#define CARPET_SLIM_PATTERN " + pattern + ".0\n" +
            "#define CARPET_SLIM_WEAVE " + weave + ".0\n";
        string slim = src
            .Replace("Shader \"Quest/CarpetFabric\"",
                     "Shader \"Quest/CarpetFabricSlim\"")
            .Replace("        CGINCLUDE\n",
                     "        CGINCLUDE\n        " +
                     defines.Replace("\n", "\n        "))
            .Replace("    CustomEditor \"CarpetFabricShaderGUI\"\n", "");
        string dir = "Assets/CarpetFabricSlim";
        Directory.CreateDirectory(dir);
        string path = dir + "/CarpetFabricSlim_" + safe + ".shader";
        File.WriteAllText(path, slim);
        AssetDatabase.Refresh();
        lastReport = "Wrote " + path + " (pattern " + pattern +
                     ", weave " + weave + " locked). Duplicate the material " +
                     "and set its shader to Quest/CarpetFabricSlim.";
        Debug.Log("[CarpetFabric] " + lastReport);
    }
}
