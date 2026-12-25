// AsphaltRoadSlimExport.cs - export a slim shader with only the
// ticked features' code in it. Keep in an Editor folder in Assets.
// Menu: Quest > Export Slim Asphalt Road Shader.
//
// Why not keywords? A shader_feature/multi_compile keyword makes
// Unity compile a separate program variant per combination: ten
// on/off features would be up to 1024 variants to compile, store
// and load, against a global keyword budget. The main shader
// instead uniform-gates features (amount 0 = branch not executed,
// but the code is still in the one program). This exporter is the
// third route: it writes one bespoke shader file with
// ASPHALT_SLIM_NO_<FEATURE> defines for every unticked feature, so
// the preprocessor excludes that code and only ticked code is
// compiled. Marking type, projection and drain holes lock as
// compile-time constants the same way. No variants, no keywords.
using System.Collections.Generic;
using System.IO;
using UnityEditor;
using UnityEngine;

public class AsphaltRoadSlimExport : EditorWindow
{
    Material mat;
    Material syncedMat;
    string lastReport = "";

    // Tick-box per feature: label, material property that decides
    // the starting tick, define written when unticked.
    static readonly string[,] Features =
    {
        { "Aggregate grain",  "_AggregateAmount", "ASPHALT_SLIM_NO_AGGREGATE" },
        { "Hairline cracks",  "_CrackAmount",     "ASPHALT_SLIM_NO_CRACKS" },
        { "Tyre wear",        "_TyreWear",        "ASPHALT_SLIM_NO_WEAR" },
        { "Dirt & grit",      "_Dirt",            "ASPHALT_SLIM_NO_DIRT" },
        { "Oil stains",       "_OilStains",       "ASPHALT_SLIM_NO_OIL" },
        { "Sun fade",         "_SunFade",         "ASPHALT_SLIM_NO_FADE" },
        { "Gutter channel",   "_GutterWidth",     "ASPHALT_SLIM_NO_GUTTER" },
        { "Wet sheen",        "_Wetness",         "ASPHALT_SLIM_NO_WET" },
        { "Markings",         "_MarkingType",     "ASPHALT_SLIM_NO_MARKINGS" },
        { "Drain holes",      "_HoleOn",          "ASPHALT_SLIM_NO_HOLES" },
    };
    readonly bool[] keep = new bool[Features.GetLength(0)];

    [MenuItem("Quest/Export Slim Asphalt Road Shader")]
    static void Open() { GetWindow<AsphaltRoadSlimExport>("Slim Asphalt Export"); }

    void SyncTicksFromMaterial()
    {
        for (int i = 0; i < Features.GetLength(0); i++)
            keep[i] = mat.GetFloat(Features[i, 1]) > 0.001f;
        syncedMat = mat;
    }

    void OnGUI()
    {
        mat = (Material)EditorGUILayout.ObjectField(
            "Asphalt material", mat, typeof(Material), false);
        bool valid = mat != null && mat.shader.name == "Quest/AsphaltRoad";
        if (valid && mat != syncedMat) SyncTicksFromMaterial();

        EditorGUILayout.HelpBox(
            "Tick only the features this road uses. The exported " +
            "shader contains only ticked code - unticked features " +
            "are excluded at compile time, not just gated off. " +
            "Marking type, projection and holes lock to this " +
            "material's values. Duplicate the material afterwards " +
            "and assign the slim shader; values carry over. Do " +
            "this last, when the road design is finished.",
            MessageType.Info);

        GUI.enabled = valid;
        EditorGUILayout.LabelField("Include in slim shader",
            EditorStyles.boldLabel);
        for (int i = 0; i < Features.GetLength(0); i++)
            keep[i] = EditorGUILayout.ToggleLeft(Features[i, 0], keep[i]);
        if (GUILayout.Button("Export slim shader")) Export();
        GUI.enabled = true;
        if (lastReport.Length > 0)
            EditorGUILayout.HelpBox(lastReport, MessageType.None);
    }

    void Export()
    {
        string srcPath = AssetDatabase.GetAssetPath(mat.shader);
        string src = File.ReadAllText(srcPath);
        int marking = Mathf.RoundToInt(mat.GetFloat("_MarkingType"));
        int proj = Mathf.RoundToInt(mat.GetFloat("_Projection"));
        int hole = Mathf.RoundToInt(mat.GetFloat("_HoleOn"));
        string safe = mat.name.Replace(" ", "_");

        var defines = new List<string>
        {
            "#define ASPHALT_SLIM_MARKING " + marking + ".0",
            "#define ASPHALT_SLIM_PROJECTION " + proj + ".0",
            "#define ASPHALT_SLIM_HOLE " + hole + ".0",
        };
        var included = new List<string>();
        var excluded = new List<string>();
        for (int i = 0; i < Features.GetLength(0); i++)
        {
            if (keep[i]) included.Add(Features[i, 0]);
            else
            {
                defines.Add("#define " + Features[i, 2]);
                excluded.Add(Features[i, 0]);
            }
        }
        string defineBlock = string.Join("\n        ", defines) + "\n        ";
        string slim = src
            .Replace("Shader \"Quest/AsphaltRoad\"",
                     "Shader \"Quest/AsphaltRoadSlim\"")
            .Replace("        CGINCLUDE\n",
                     "        CGINCLUDE\n        " + defineBlock)
            .Replace("    CustomEditor \"AsphaltRoadShaderGUI\"\n", "");
        string dir = "Assets/AsphaltRoadSlim";
        Directory.CreateDirectory(dir);
        string path = dir + "/AsphaltRoadSlim_" + safe + ".shader";
        File.WriteAllText(path, slim);
        AssetDatabase.Refresh();
        lastReport = "Wrote " + path + ".\nIncluded: " +
            string.Join(", ", included) + ".\nExcluded code: " +
            (excluded.Count > 0 ? string.Join(", ", excluded) : "none") +
            ".\nDuplicate the material and set its shader to " +
            "Quest/AsphaltRoadSlim.";
        Debug.Log("[AsphaltRoad] " + lastReport);
    }
}
