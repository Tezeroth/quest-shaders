// RoofAltspaceShaderGUI.cs — Preset PBR-set picker for Altspace/RoofTiles
// (AltspaceVR / Unity 6000.3.21f1 / URP 17.4.0). Renamed from the VRChat
// RoofShaderGUI so both can sit in one project; preset names/values/logic
// identical. Editor-only: C# does not run in published Altspace worlds.
// Keep this file in an Editor folder inside Assets.
// Selecting a preset applies that set's profile, size and appearance values
// to the material; rotation, seed, projection and POM are left alone, and
// any property can be tweaked afterwards. Sets are procedural parameter
// sets: all 19 together cost zero texture memory.
using UnityEditor;
using UnityEngine;

public class RoofAltspaceShaderGUI : ShaderGUI
{
    static readonly string[] Names = { "Custom",
        "Terracotta Pantile",
        "Welsh Slate",
        "Spanish Slate",
        "Fibre-Cement Slate",
        "Clay Plain Red",
        "Staffordshire Blue Plain",
        "Norfolk Pantile",
        "Double Roman Brown",
        "Concrete Flat Grey",
        "Concrete Flat Red",
        "Spanish Barrel",
        "Glazed Green Pantile",
        "Asphalt Shingle Charcoal",
        "Cedar Shake",
        "Zinc Standing Seam",
        "Copper Verdigris Seam",
        "Thatched",
        "Mossy Old Slate",
        "Weathered Wet Clay" };

    static readonly object[,] Defaults = {
        { "_Profile", 2.0f },
        { "_TileWidth", 0.25f },
        { "_Gauge", 0.26f },
        { "_Stagger", 0.0f },
        { "_SideGap", 0.004f },
        { "_ButtLift", 0.02f },
        { "_ProfileAmp", 0.045f },
        { "_BaseColor", "#9A4A2E" },
        { "_VarColor", "#B4623C" },
        { "_PerTileVariation", 0.55f },
        { "_Mottling", 0.45f },
        { "_GapColor", "#2E2119" },
        { "_ButtShadow", 0.65f },
        { "_Roughness", 0.85f },
        { "_Metallic", 0.0f },
        { "_Glaze", 0.0f },
        { "_Relief", 1.0f },
        { "_Grain", 0.5f },
        { "_Chips", 0.15f },
        { "_Wobble", 0.15f },
        { "_Moss", 0.08f },
        { "_Lichen", 0.05f },
        { "_Soot", 0.08f },
        { "_Efflorescence", 0.0f },
        { "_Streaks", 0.2f },
        { "_Wet", 0.0f },
        { "_Dry", 0.1f },
        { "_PatchScale", 1.0f },
        { "_AntiRepeat", 0.6f }
    };

    static readonly object[][,] Presets = {
        new object[,] { // Terracotta Pantile (defaults)
        },
        new object[,] { // Welsh Slate
            { "_Profile", 0.0f },
            { "_TileWidth", 0.25f },
            { "_Gauge", 0.205f },
            { "_Stagger", 0.5f },
            { "_SideGap", 0.004f },
            { "_ButtLift", 0.006f },
            { "_ProfileAmp", 0.002f },
            { "_BaseColor", "#3D4653" },
            { "_VarColor", "#55606E" },
            { "_PerTileVariation", 0.5f },
            { "_Mottling", 0.35f },
            { "_GapColor", "#171B20" },
            { "_Roughness", 0.62f },
            { "_Glaze", 0.12f },
            { "_Grain", 0.65f },
            { "_Chips", 0.1f },
            { "_Wobble", 0.08f },
            { "_Moss", 0.05f },
            { "_Lichen", 0.08f },
            { "_Soot", 0.05f },
            { "_Streaks", 0.25f },
            { "_Dry", 0.05f }
        },
        new object[,] { // Spanish Slate
            { "_Profile", 0.0f },
            { "_TileWidth", 0.25f },
            { "_Gauge", 0.205f },
            { "_Stagger", 0.5f },
            { "_SideGap", 0.004f },
            { "_ButtLift", 0.005f },
            { "_ProfileAmp", 0.002f },
            { "_BaseColor", "#2F353C" },
            { "_VarColor", "#454D55" },
            { "_PerTileVariation", 0.4f },
            { "_Mottling", 0.3f },
            { "_GapColor", "#121519" },
            { "_Roughness", 0.55f },
            { "_Glaze", 0.18f },
            { "_Grain", 0.55f },
            { "_Chips", 0.06f },
            { "_Wobble", 0.04f },
            { "_Moss", 0.02f },
            { "_Lichen", 0.03f },
            { "_Streaks", 0.2f }
        },
        new object[,] { // Fibre-Cement Slate
            { "_Profile", 0.0f },
            { "_TileWidth", 0.3f },
            { "_Gauge", 0.25f },
            { "_Stagger", 0.5f },
            { "_SideGap", 0.003f },
            { "_ButtLift", 0.004f },
            { "_ProfileAmp", 0.001f },
            { "_BaseColor", "#4A4D4F" },
            { "_VarColor", "#5B5E5C" },
            { "_PerTileVariation", 0.25f },
            { "_Mottling", 0.2f },
            { "_GapColor", "#1C1D1D" },
            { "_Roughness", 0.8f },
            { "_Grain", 0.35f },
            { "_Chips", 0.03f },
            { "_Wobble", 0.02f },
            { "_Moss", 0.04f },
            { "_Lichen", 0.04f },
            { "_Streaks", 0.3f },
            { "_Efflorescence", 0.05f }
        },
        new object[,] { // Clay Plain Red
            { "_Profile", 1.0f },
            { "_TileWidth", 0.165f },
            { "_Gauge", 0.1f },
            { "_Stagger", 0.5f },
            { "_SideGap", 0.003f },
            { "_ButtLift", 0.012f },
            { "_ProfileAmp", 0.004f },
            { "_BaseColor", "#8F4230" },
            { "_VarColor", "#A85A3E" },
            { "_PerTileVariation", 0.6f },
            { "_Mottling", 0.5f },
            { "_GapColor", "#2C1C14" },
            { "_Roughness", 0.88f },
            { "_Grain", 0.55f },
            { "_Chips", 0.18f },
            { "_Wobble", 0.2f },
            { "_Moss", 0.06f },
            { "_Lichen", 0.05f },
            { "_Streaks", 0.2f }
        },
        new object[,] { // Staffordshire Blue Plain
            { "_Profile", 1.0f },
            { "_TileWidth", 0.165f },
            { "_Gauge", 0.1f },
            { "_Stagger", 0.5f },
            { "_SideGap", 0.003f },
            { "_ButtLift", 0.011f },
            { "_ProfileAmp", 0.003f },
            { "_BaseColor", "#333A46" },
            { "_VarColor", "#454F5E" },
            { "_PerTileVariation", 0.35f },
            { "_Mottling", 0.25f },
            { "_GapColor", "#14181E" },
            { "_Roughness", 0.52f },
            { "_Glaze", 0.3f },
            { "_Grain", 0.3f },
            { "_Chips", 0.05f },
            { "_Wobble", 0.05f },
            { "_Moss", 0.02f },
            { "_Streaks", 0.25f }
        },
        new object[,] { // Norfolk Pantile
            { "_Profile", 2.0f },
            { "_TileWidth", 0.2f },
            { "_Gauge", 0.27f },
            { "_Stagger", 0.0f },
            { "_SideGap", 0.004f },
            { "_ButtLift", 0.02f },
            { "_ProfileAmp", 0.04f },
            { "_BaseColor", "#4C3A34" },
            { "_VarColor", "#63483C" },
            { "_PerTileVariation", 0.55f },
            { "_Mottling", 0.5f },
            { "_GapColor", "#1E1512" },
            { "_Roughness", 0.82f },
            { "_Grain", 0.5f },
            { "_Chips", 0.15f },
            { "_Wobble", 0.18f },
            { "_Moss", 0.12f },
            { "_Lichen", 0.08f },
            { "_Streaks", 0.3f }
        },
        new object[,] { // Double Roman Brown
            { "_Profile", 3.0f },
            { "_TileWidth", 0.3f },
            { "_Gauge", 0.345f },
            { "_Stagger", 0.0f },
            { "_SideGap", 0.005f },
            { "_ButtLift", 0.025f },
            { "_ProfileAmp", 0.04f },
            { "_BaseColor", "#6E4530" },
            { "_VarColor", "#84563C" },
            { "_PerTileVariation", 0.45f },
            { "_Mottling", 0.45f },
            { "_GapColor", "#241610" },
            { "_Roughness", 0.86f },
            { "_Grain", 0.55f },
            { "_Chips", 0.12f },
            { "_Wobble", 0.06f },
            { "_Moss", 0.06f },
            { "_Lichen", 0.04f },
            { "_Streaks", 0.25f },
            { "_Efflorescence", 0.06f }
        },
        new object[,] { // Concrete Flat Grey
            { "_Profile", 4.0f },
            { "_TileWidth", 0.3f },
            { "_Gauge", 0.345f },
            { "_Stagger", 0.5f },
            { "_SideGap", 0.005f },
            { "_ButtLift", 0.02f },
            { "_ProfileAmp", 0.004f },
            { "_BaseColor", "#6D6E6C" },
            { "_VarColor", "#7F807C" },
            { "_PerTileVariation", 0.35f },
            { "_Mottling", 0.4f },
            { "_GapColor", "#242524" },
            { "_Roughness", 0.92f },
            { "_Grain", 0.65f },
            { "_Chips", 0.1f },
            { "_Wobble", 0.03f },
            { "_Moss", 0.05f },
            { "_Lichen", 0.05f },
            { "_Streaks", 0.35f },
            { "_Efflorescence", 0.15f }
        },
        new object[,] { // Concrete Flat Red
            { "_Profile", 4.0f },
            { "_TileWidth", 0.3f },
            { "_Gauge", 0.345f },
            { "_Stagger", 0.5f },
            { "_SideGap", 0.005f },
            { "_ButtLift", 0.02f },
            { "_ProfileAmp", 0.004f },
            { "_BaseColor", "#7C4030" },
            { "_VarColor", "#8F5240" },
            { "_PerTileVariation", 0.4f },
            { "_Mottling", 0.45f },
            { "_GapColor", "#281812" },
            { "_Roughness", 0.9f },
            { "_Grain", 0.6f },
            { "_Chips", 0.12f },
            { "_Wobble", 0.03f },
            { "_Moss", 0.05f },
            { "_Streaks", 0.3f },
            { "_Efflorescence", 0.12f }
        },
        new object[,] { // Spanish Barrel
            { "_Profile", 5.0f },
            { "_TileWidth", 0.2f },
            { "_Gauge", 0.35f },
            { "_Stagger", 0.0f },
            { "_SideGap", 0.003f },
            { "_ButtLift", 0.03f },
            { "_ProfileAmp", 0.07f },
            { "_BaseColor", "#A85A38" },
            { "_VarColor", "#C07348" },
            { "_PerTileVariation", 0.6f },
            { "_Mottling", 0.5f },
            { "_GapColor", "#331D10" },
            { "_Roughness", 0.84f },
            { "_Grain", 0.5f },
            { "_Chips", 0.15f },
            { "_Wobble", 0.2f },
            { "_Moss", 0.03f },
            { "_Dry", 0.25f },
            { "_Streaks", 0.12f }
        },
        new object[,] { // Glazed Green Pantile
            { "_Profile", 2.0f },
            { "_TileWidth", 0.25f },
            { "_Gauge", 0.26f },
            { "_Stagger", 0.0f },
            { "_SideGap", 0.004f },
            { "_ButtLift", 0.02f },
            { "_ProfileAmp", 0.045f },
            { "_BaseColor", "#1F5A4A" },
            { "_VarColor", "#2A7260" },
            { "_PerTileVariation", 0.3f },
            { "_Mottling", 0.18f },
            { "_GapColor", "#0E241E" },
            { "_Roughness", 0.2f },
            { "_Glaze", 1.0f },
            { "_Grain", 0.12f },
            { "_Chips", 0.04f },
            { "_Wobble", 0.04f },
            { "_Moss", 0.01f },
            { "_Streaks", 0.1f },
            { "_Wet", 0.15f }
        },
        new object[,] { // Asphalt Shingle Charcoal
            { "_Profile", 6.0f },
            { "_TileWidth", 0.3f },
            { "_Gauge", 0.14f },
            { "_Stagger", 0.5f },
            { "_SideGap", 0.01f },
            { "_ButtLift", 0.008f },
            { "_ProfileAmp", 0.001f },
            { "_BaseColor", "#333336" },
            { "_VarColor", "#48484C" },
            { "_PerTileVariation", 0.5f },
            { "_Mottling", 0.55f },
            { "_GapColor", "#101012" },
            { "_Roughness", 0.95f },
            { "_Grain", 0.9f },
            { "_Chips", 0.08f },
            { "_Wobble", 0.03f },
            { "_Moss", 0.03f },
            { "_Lichen", 0.03f },
            { "_Streaks", 0.2f }
        },
        new object[,] { // Cedar Shake
            { "_Profile", 7.0f },
            { "_TileWidth", 0.2f },
            { "_Gauge", 0.19f },
            { "_Stagger", 0.5f },
            { "_SideGap", 0.006f },
            { "_ButtLift", 0.02f },
            { "_ProfileAmp", 0.006f },
            { "_BaseColor", "#7A5C40" },
            { "_VarColor", "#947452" },
            { "_PerTileVariation", 0.7f },
            { "_Mottling", 0.55f },
            { "_GapColor", "#241A10" },
            { "_Roughness", 0.94f },
            { "_Grain", 0.85f },
            { "_Chips", 0.25f },
            { "_Wobble", 0.35f },
            { "_Moss", 0.1f },
            { "_Lichen", 0.06f },
            { "_Streaks", 0.3f },
            { "_Dry", 0.2f }
        },
        new object[,] { // Zinc Standing Seam
            { "_Profile", 8.0f },
            { "_TileWidth", 0.4f },
            { "_Gauge", 2.5f },
            { "_Stagger", 0.0f },
            { "_SideGap", 0.0f },
            { "_ButtLift", 0.0f },
            { "_ProfileAmp", 0.028f },
            { "_BaseColor", "#7D868C" },
            { "_VarColor", "#939DA2" },
            { "_PerTileVariation", 0.2f },
            { "_Mottling", 0.25f },
            { "_GapColor", "#2C3236" },
            { "_Roughness", 0.42f },
            { "_Metallic", 0.85f },
            { "_Glaze", 0.2f },
            { "_Grain", 0.2f },
            { "_Chips", 0.02f },
            { "_Wobble", 0.01f },
            { "_Moss", 0.0f },
            { "_Lichen", 0.0f },
            { "_Soot", 0.04f },
            { "_Streaks", 0.35f },
            { "_ButtShadow", 0.2f }
        },
        new object[,] { // Copper Verdigris Seam
            { "_Profile", 8.0f },
            { "_TileWidth", 0.4f },
            { "_Gauge", 2.5f },
            { "_Stagger", 0.0f },
            { "_SideGap", 0.0f },
            { "_ButtLift", 0.0f },
            { "_ProfileAmp", 0.028f },
            { "_BaseColor", "#4E8A7C" },
            { "_VarColor", "#6AA894" },
            { "_PerTileVariation", 0.45f },
            { "_Mottling", 0.6f },
            { "_GapColor", "#1C332C" },
            { "_Roughness", 0.55f },
            { "_Metallic", 0.55f },
            { "_Glaze", 0.1f },
            { "_Grain", 0.35f },
            { "_Chips", 0.05f },
            { "_Wobble", 0.01f },
            { "_Moss", 0.02f },
            { "_Soot", 0.05f },
            { "_Streaks", 0.4f },
            { "_ButtShadow", 0.2f }
        },
        new object[,] { // Thatched
            { "_Profile", 9.0f },
            { "_TileWidth", 0.06f },
            { "_Gauge", 0.3f },
            { "_Stagger", 0.5f },
            { "_SideGap", 0.0f },
            { "_ButtLift", 0.045f },
            { "_ProfileAmp", 0.012f },
            { "_BaseColor", "#8A6F42" },
            { "_VarColor", "#A88954" },
            { "_PerTileVariation", 0.5f },
            { "_Mottling", 0.6f },
            { "_GapColor", "#33270F" },
            { "_Roughness", 1.0f },
            { "_Grain", 1.0f },
            { "_Chips", 0.1f },
            { "_Wobble", 0.4f },
            { "_Moss", 0.15f },
            { "_Lichen", 0.03f },
            { "_Soot", 0.06f },
            { "_Streaks", 0.25f },
            { "_Dry", 0.15f },
            { "_ButtShadow", 0.45f }
        },
        new object[,] { // Mossy Old Slate
            { "_Profile", 0.0f },
            { "_TileWidth", 0.25f },
            { "_Gauge", 0.205f },
            { "_Stagger", 0.5f },
            { "_SideGap", 0.005f },
            { "_ButtLift", 0.007f },
            { "_ProfileAmp", 0.003f },
            { "_BaseColor", "#3A4248" },
            { "_VarColor", "#4E5852" },
            { "_PerTileVariation", 0.65f },
            { "_Mottling", 0.6f },
            { "_GapColor", "#14181A" },
            { "_Roughness", 0.85f },
            { "_Grain", 0.75f },
            { "_Chips", 0.3f },
            { "_Wobble", 0.25f },
            { "_Moss", 0.85f },
            { "_Lichen", 0.55f },
            { "_Soot", 0.15f },
            { "_Streaks", 0.5f },
            { "_Wet", 0.35f },
            { "_PatchScale", 0.7f }
        },
        new object[,] { // Weathered Wet Clay
            { "_Profile", 2.0f },
            { "_TileWidth", 0.25f },
            { "_Gauge", 0.26f },
            { "_Stagger", 0.0f },
            { "_SideGap", 0.005f },
            { "_ButtLift", 0.021f },
            { "_ProfileAmp", 0.045f },
            { "_BaseColor", "#7E3F2A" },
            { "_VarColor", "#96543A" },
            { "_PerTileVariation", 0.7f },
            { "_Mottling", 0.65f },
            { "_GapColor", "#221410" },
            { "_Roughness", 0.7f },
            { "_Grain", 0.7f },
            { "_Chips", 0.35f },
            { "_Wobble", 0.3f },
            { "_Moss", 0.55f },
            { "_Lichen", 0.3f },
            { "_Soot", 0.2f },
            { "_Streaks", 0.6f },
            { "_Wet", 0.7f },
            { "_Dry", 0.0f },
            { "_PatchScale", 0.8f }
        },
    };

    public override void OnGUI(MaterialEditor editor, MaterialProperty[] props)
    {
        MaterialProperty preset = FindProperty("_Preset", props);
        EditorGUI.BeginChangeCheck();
        int current = Mathf.Clamp((int)preset.floatValue, 0, Names.Length - 1);
        int choice = EditorGUILayout.Popup("Preset PBR Set", current, Names);
        if (EditorGUI.EndChangeCheck() && choice != current)
        {
            editor.RegisterPropertyChangeUndo("Apply Roof Preset");
            preset.floatValue = choice;
            if (choice > 0) Apply(props, choice - 1);
        }
        EditorGUILayout.Space();
        foreach (MaterialProperty p in props)
        {
            if (p.name == "_Preset" || p.name == "_BakeMode") continue;
            editor.ShaderProperty(p, p.displayName);
        }
    }

    static void Apply(MaterialProperty[] props, int index)
    {
        ApplyTable(props, Defaults);
        ApplyTable(props, Presets[index]);
    }

    static void ApplyTable(MaterialProperty[] props, object[,] table)
    {
        for (int i = 0; i < table.GetLength(0); i++)
        {
            string name = (string)table[i, 0];
            MaterialProperty p = null;
            foreach (MaterialProperty q in props)
                if (q.name == name) { p = q; break; }
            if (p == null) continue;
            object v = table[i, 1];
            if (v is string)
            {
                Color c;
                if (ColorUtility.TryParseHtmlString((string)v, out c))
                    p.colorValue = c;
            }
            else p.floatValue = (float)v;
        }
    }
}
