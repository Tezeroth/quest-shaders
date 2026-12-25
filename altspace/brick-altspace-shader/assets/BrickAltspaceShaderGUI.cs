// BrickAltspaceShaderGUI.cs — Preset PBR-set picker for Altspace/Brick.
// AltspaceVR / Unity 6000.3.21f1 / URP 17.4.0 / Creator SDK 4.0.46.
// Editor-only: C# does not run in published Altspace worlds; the
// preset values it writes live in the material and upload with it.
// Renamed from BrickShaderGUI so both versions can sit in one project;
// preset names/values/logic identical to the VRChat original.
// Keep this file in an Editor folder inside Assets.
// Selecting a preset applies that set's appearance values to the
// material; bond, rotation, seed, projection and POM are left alone,
// and any property can be tweaked afterwards (preset shows Custom
// only when you set it back yourself — values are never forced).
// Sets are procedural parameter sets: all 17 cost zero texture memory.
using UnityEditor;
using UnityEngine;

public class BrickAltspaceShaderGUI : ShaderGUI
{
    static readonly string[] Names = { "Custom",
        "Red",
        "Staffordshire Blue",
        "London Stock",
        "Engineering",
        "Reclaimed",
        "White Painted",
        "Black",
        "Handmade",
        "Tumbled",
        "Glazed",
        "Weathered / Mossy",
        "Soot",
        "Accrington Nori",
        "Ruabon Red",
        "Cheshire Handmade",
        "Red Rubber",
        "Gault Buff",
    };

    // appearance defaults, reset before a preset is applied
    static readonly object[,] Defaults = {
        { "_BrickLength", 0.215f },
        { "_BrickHeight", 0.065f },
        { "_MortarWidth", 0.01f },
        { "_BaseColor", "#7E3520" },
        { "_VarColor", "#9C4C30" },
        { "_PerBrickVariation", 0.55f },
        { "_Mottling", 0.45f },
        { "_MortarColor", "#9E9480" },
        { "_MortarRecess", 0.65f },
        { "_MortarRoughness", 0.95f },
        { "_Roughness", 0.82f },
        { "_Glaze", 0f },
        { "_Relief", 1f },
        { "_EdgeRound", 0.35f },
        { "_Grain", 0.5f },
        { "_Pitting", 0.15f },
        { "_Wobble", 0.1f },
        { "_PaintColor", "#E8E4DA" },
        { "_PaintAmount", 0f },
        { "_PaintWear", 0.5f },
        { "_Moss", 0f },
        { "_Soot", 0.08f },
        { "_Efflorescence", 0.05f },
        { "_Streaks", 0.15f },
        { "_Damp", 0f },
        { "_Dry", 0f },
        { "_PatchScale", 1f },
        { "_AntiRepeat", 0.6f },
    };

    static readonly object[][,] Presets = {
        new object[,] { // Red
        },
        new object[,] { // Staffordshire Blue
            { "_BaseColor", "#2E3440" },
            { "_VarColor", "#454E5E" },
            { "_PerBrickVariation", 0.35f },
            { "_Mottling", 0.25f },
            { "_MortarColor", "#8D8574" },
            { "_MortarRecess", 0.5f },
            { "_Roughness", 0.55f },
            { "_Glaze", 0.25f },
            { "_Grain", 0.25f },
            { "_Pitting", 0.05f },
            { "_Wobble", 0.03f },
            { "_EdgeRound", 0.2f },
        },
        new object[,] { // London Stock
            { "_BaseColor", "#B08D57" },
            { "_VarColor", "#C4A26B" },
            { "_PerBrickVariation", 0.5f },
            { "_Mottling", 0.6f },
            { "_MortarColor", "#A99E88" },
            { "_Soot", 0.35f },
            { "_Streaks", 0.4f },
            { "_Efflorescence", 0.1f },
            { "_Roughness", 0.9f },
            { "_Grain", 0.6f },
            { "_Pitting", 0.2f },
            { "_Wobble", 0.2f },
        },
        new object[,] { // Engineering
            { "_BaseColor", "#6E2F22" },
            { "_VarColor", "#7D3A28" },
            { "_PerBrickVariation", 0.25f },
            { "_Mottling", 0.2f },
            { "_MortarColor", "#7E7668" },
            { "_MortarRecess", 0.4f },
            { "_Roughness", 0.45f },
            { "_Glaze", 0.15f },
            { "_Grain", 0.2f },
            { "_Pitting", 0.02f },
            { "_Wobble", 0.02f },
            { "_EdgeRound", 0.15f },
            { "_Soot", 0.05f },
        },
        new object[,] { // Reclaimed
            { "_BaseColor", "#7C3A28" },
            { "_VarColor", "#9C5A3A" },
            { "_PerBrickVariation", 0.9f },
            { "_Mottling", 0.7f },
            { "_MortarColor", "#B3A68C" },
            { "_MortarRecess", 0.8f },
            { "_Roughness", 0.95f },
            { "_Grain", 0.8f },
            { "_Pitting", 0.5f },
            { "_Wobble", 0.45f },
            { "_Moss", 0.15f },
            { "_Soot", 0.15f },
            { "_Streaks", 0.25f },
            { "_EdgeRound", 0.6f },
            { "_Damp", 0.3f },
            { "_Dry", 0.3f },
        },
        new object[,] { // White Painted
            { "_PaintColor", "#E8E4DA" },
            { "_PaintAmount", 0.92f },
            { "_PaintWear", 0.45f },
            { "_Roughness", 0.8f },
            { "_Grain", 0.4f },
        },
        new object[,] { // Black
            { "_BaseColor", "#232323" },
            { "_VarColor", "#33302C" },
            { "_PerBrickVariation", 0.4f },
            { "_Mottling", 0.35f },
            { "_MortarColor", "#4A4741" },
            { "_Roughness", 0.7f },
            { "_Glaze", 0.1f },
            { "_Soot", 0.2f },
            { "_Grain", 0.4f },
        },
        new object[,] { // Handmade
            { "_BaseColor", "#9A4A30" },
            { "_VarColor", "#B46A42" },
            { "_PerBrickVariation", 0.75f },
            { "_Mottling", 0.65f },
            { "_Wobble", 0.85f },
            { "_Grain", 0.75f },
            { "_Pitting", 0.35f },
            { "_EdgeRound", 0.55f },
            { "_MortarRecess", 0.75f },
            { "_MortarColor", "#B0A28A" },
            { "_Roughness", 0.92f },
            { "_BrickLength", 0.22f },
            { "_BrickHeight", 0.07f },
            { "_MortarWidth", 0.012f },
        },
        new object[,] { // Tumbled
            { "_BaseColor", "#8F4630" },
            { "_VarColor", "#A86A48" },
            { "_PerBrickVariation", 0.65f },
            { "_Mottling", 0.55f },
            { "_Wobble", 0.5f },
            { "_EdgeRound", 0.95f },
            { "_Grain", 0.6f },
            { "_Pitting", 0.3f },
            { "_MortarRecess", 0.7f },
            { "_MortarColor", "#A89A80" },
            { "_Roughness", 0.9f },
        },
        new object[,] { // Glazed
            { "_BaseColor", "#1F5F5B" },
            { "_VarColor", "#2A7A72" },
            { "_PerBrickVariation", 0.3f },
            { "_Mottling", 0.15f },
            { "_Roughness", 0.18f },
            { "_Glaze", 1f },
            { "_Grain", 0.1f },
            { "_Pitting", 0.02f },
            { "_Wobble", 0.02f },
            { "_MortarRecess", 0.45f },
            { "_MortarColor", "#CFC8B8" },
            { "_EdgeRound", 0.2f },
            { "_Soot", 0.02f },
            { "_Streaks", 0.05f },
        },
        new object[,] { // Weathered / Mossy
            { "_BaseColor", "#7A3C2A" },
            { "_VarColor", "#8F5A3C" },
            { "_PerBrickVariation", 0.65f },
            { "_Mottling", 0.6f },
            { "_Moss", 0.8f },
            { "_Streaks", 0.55f },
            { "_Efflorescence", 0.35f },
            { "_Soot", 0.25f },
            { "_PatchScale", 0.7f },
            { "_MortarRecess", 0.8f },
            { "_Grain", 0.8f },
            { "_Pitting", 0.4f },
            { "_MortarColor", "#8F8672" },
            { "_Roughness", 0.95f },
            { "_Damp", 0.55f },
            { "_Dry", 0.15f },
        },
        new object[,] { // Soot
            { "_BaseColor", "#5A3428" },
            { "_VarColor", "#6E4232" },
            { "_PerBrickVariation", 0.5f },
            { "_Mottling", 0.5f },
            { "_Soot", 0.85f },
            { "_Streaks", 0.7f },
            { "_Efflorescence", 0.05f },
            { "_MortarColor", "#6B6257" },
            { "_Roughness", 0.95f },
            { "_Grain", 0.65f },
            { "_Pitting", 0.25f },
            { "_Damp", 0.25f },
        },
        new object[,] { // Accrington Nori
            { "_BaseColor", "#7E2F1E" },
            { "_VarColor", "#93402A" },
            { "_PerBrickVariation", 0.3f },
            { "_Mottling", 0.2f },
            { "_MortarColor", "#8A8072" },
            { "_MortarRecess", 0.45f },
            { "_Roughness", 0.42f },
            { "_Glaze", 0.2f },
            { "_Grain", 0.18f },
            { "_Pitting", 0.02f },
            { "_Wobble", 0.02f },
            { "_EdgeRound", 0.12f },
            { "_Soot", 0.04f },
        },
        new object[,] { // Ruabon Red
            { "_BaseColor", "#9C4630" },
            { "_VarColor", "#B05A3C" },
            { "_PerBrickVariation", 0.4f },
            { "_Mottling", 0.35f },
            { "_MortarColor", "#A79A84" },
            { "_Roughness", 0.72f },
            { "_Grain", 0.35f },
            { "_Pitting", 0.06f },
            { "_Wobble", 0.05f },
            { "_EdgeRound", 0.2f },
        },
        new object[,] { // Cheshire Handmade
            { "_BaseColor", "#96452E" },
            { "_VarColor", "#B06A44" },
            { "_PerBrickVariation", 0.8f },
            { "_Mottling", 0.65f },
            { "_MortarColor", "#B3A68C" },
            { "_MortarRecess", 0.75f },
            { "_Roughness", 0.92f },
            { "_Grain", 0.7f },
            { "_Pitting", 0.3f },
            { "_Wobble", 0.6f },
            { "_EdgeRound", 0.5f },
            { "_BrickLength", 0.23f },
            { "_BrickHeight", 0.07f },
            { "_MortarWidth", 0.012f },
            { "_Dry", 0.2f },
        },
        new object[,] { // Red Rubber
            { "_BaseColor", "#A04A34" },
            { "_VarColor", "#AC5A40" },
            { "_PerBrickVariation", 0.35f },
            { "_Mottling", 0.3f },
            { "_MortarColor", "#C2B49A" },
            { "_MortarWidth", 0.004f },
            { "_MortarRecess", 0.3f },
            { "_Roughness", 0.78f },
            { "_Grain", 0.55f },
            { "_Pitting", 0.08f },
            { "_Wobble", 0.25f },
            { "_EdgeRound", 0.3f },
        },
        new object[,] { // Gault Buff
            { "_BaseColor", "#C9B18A" },
            { "_VarColor", "#D8C49C" },
            { "_PerBrickVariation", 0.45f },
            { "_Mottling", 0.5f },
            { "_MortarColor", "#B8AB90" },
            { "_Roughness", 0.88f },
            { "_Grain", 0.55f },
            { "_Pitting", 0.15f },
            { "_Wobble", 0.15f },
            { "_Soot", 0.12f },
            { "_Streaks", 0.2f },
            { "_Dry", 0.25f },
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
            editor.RegisterPropertyChangeUndo("Apply Brick Preset");
            preset.floatValue = choice;
            if (choice > 0) Apply(props, choice - 1);
        }
        EditorGUILayout.Space();
        foreach (MaterialProperty p in props)
        {
            if (p.name == "_Preset") continue;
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
