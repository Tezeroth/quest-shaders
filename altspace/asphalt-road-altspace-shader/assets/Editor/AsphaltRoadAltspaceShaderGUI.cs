// AsphaltRoadAltspaceShaderGUI.cs - preset picker for Altspace/AsphaltRoad.
// AltspaceVR / Unity 6000.3.21f1 / URP 17.4.0 / Creator SDK 4.0.46.
// Editor-only; preset values identical to the VRChat original.
// Keep in an Editor folder inside Assets. The shader works without
// it; README.md lists every preset value for manual entry.
using UnityEditor;
using UnityEngine;

public class AsphaltRoadAltspaceShaderGUI : ShaderGUI
{
    struct Preset
    {
        public string name;
        public float markType; public Color mark; public Color mark2; public float markWear; public float markWidth; public float roadWidth; public float roadCentre; public float roadAngle; public Color base; public Color stone; public float aggAmt; public float aggScale; public float crackAmt; public float crackScale; public float gutter; public float relief; public float rough; public float seed; public float wear; public float dirt; public float oil; public float fade; public float wet; public float holeOn; public float holeAcross; public float holeAlong; public float holeW; public float holeL; public float holeRepeat; public float projection; public float uvScale; public float triSharp; public float cull;
        public Preset(string n, float markType, Color mark, Color mark2, float markWear, float markWidth, float roadWidth, float roadCentre, float roadAngle, Color base, Color stone, float aggAmt, float aggScale, float crackAmt, float crackScale, float gutter, float relief, float rough, float seed, float wear, float dirt, float oil, float fade, float wet, float holeOn, float holeAcross, float holeAlong, float holeW, float holeL, float holeRepeat, float projection, float uvScale, float triSharp, float cull)
        {
            name = n;
            this.markType = markType; this.mark = mark; this.mark2 = mark2; this.markWear = markWear; this.markWidth = markWidth; this.roadWidth = roadWidth; this.roadCentre = roadCentre; this.roadAngle = roadAngle; this.base = base; this.stone = stone; this.aggAmt = aggAmt; this.aggScale = aggScale; this.crackAmt = crackAmt; this.crackScale = crackScale; this.gutter = gutter; this.relief = relief; this.rough = rough; this.seed = seed; this.wear = wear; this.dirt = dirt; this.oil = oil; this.fade = fade; this.wet = wet; this.holeOn = holeOn; this.holeAcross = holeAcross; this.holeAlong = holeAlong; this.holeW = holeW; this.holeL = holeL; this.holeRepeat = holeRepeat; this.projection = projection; this.uvScale = uvScale; this.triSharp = triSharp; this.cull = cull;
        }
    }
    // Preset colours are written as sRGB hex in the web preview;
    // Lin() converts to the linear values Unity materials store, so
    // the Inspector colour matches the preview swatch.
    static Color Lin(float r, float g, float b)
    {
        return new Color(Mathf.Pow(r, 2.2f), Mathf.Pow(g, 2.2f),
                         Mathf.Pow(b, 2.2f), 1f);
    }
    static readonly Preset[] Presets =
    {
        new Preset("Wet City Street", 4f, Lin(0.9098f,0.9020f,0.8745f), Lin(0.9490f,0.7608f,0.1882f), 0.3f, 1f, 7.3f, 0f, 0f, Lin(0.1255f,0.1333f,0.1529f), Lin(0.3608f,0.3765f,0.4000f), 0.38f, 85f, 0.12f, 1.6f, 0.07f, 0.55f, 0.8f, 11f, 0.5f, 0.3f, 0.35f, 0.1f, 0.85f, 1f, 0.93f, 2f, 0.45f, 0.6f, 8f, 1f, 8f, 6f, 2f),
        new Preset("Fresh Tarmac Road", 3f, Lin(0.9098f,0.9020f,0.8745f), Lin(0.9490f,0.7608f,0.1882f), 0.08f, 1f, 7.3f, 0f, 0f, Lin(0.1412f,0.1490f,0.1647f), Lin(0.4157f,0.4314f,0.4510f), 0.34f, 85f, 0f, 1.6f, 0.05f, 0.55f, 0.88f, 3f, 0.06f, 0.05f, 0.03f, 0f, 0f, 0f, 0.93f, 2f, 0.45f, 0.6f, 8f, 1f, 8f, 6f, 2f),
        new Preset("Worn Country Lane", 1f, Lin(0.9098f,0.9020f,0.8745f), Lin(0.9490f,0.7608f,0.1882f), 0.65f, 1f, 5.5f, 0f, 0f, Lin(0.2275f,0.2314f,0.2353f), Lin(0.5412f,0.5216f,0.4706f), 0.48f, 70f, 0.3f, 1.6f, 0f, 0.55f, 0.95f, 19f, 0.6f, 0.45f, 0.1f, 0.45f, 0f, 0f, 0.93f, 2f, 0.45f, 0.6f, 8f, 1f, 8f, 6f, 2f),
        new Preset("Car Park", 5f, Lin(0.9098f,0.9020f,0.8745f), Lin(0.9490f,0.7608f,0.1882f), 0.45f, 1f, 10f, 0f, 0f, Lin(0.1725f,0.1804f,0.1922f), Lin(0.4157f,0.4314f,0.4510f), 0.38f, 85f, 0.18f, 1.6f, 0f, 0.55f, 0.88f, 23f, 0.5f, 0.3f, 0.42f, 0.2f, 0f, 0f, 0.93f, 2f, 0.45f, 0.6f, 8f, 1f, 8f, 6f, 2f),
        new Preset("Back Alley", 0f, Lin(0.9098f,0.9020f,0.8745f), Lin(0.9490f,0.7608f,0.1882f), 0.15f, 1f, 3.6f, 0f, 0f, Lin(0.1490f,0.1412f,0.1216f), Lin(0.3686f,0.3451f,0.2980f), 0.4f, 85f, 0.45f, 2.2f, 0.04f, 0.55f, 0.88f, 31f, 0.35f, 0.8f, 0.4f, 0.2f, 0.35f, 1f, 0.88f, 2f, 0.45f, 0.6f, 8f, 1f, 8f, 6f, 2f),
        new Preset("Runway / Apron", 7f, Lin(0.9098f,0.9020f,0.8745f), Lin(0.9490f,0.7608f,0.1882f), 0.2f, 1.6f, 14f, 0f, 0f, Lin(0.2000f,0.2118f,0.2275f), Lin(0.4667f,0.4863f,0.5098f), 0.32f, 70f, 0.08f, 1.6f, 0f, 0.55f, 0.88f, 41f, 0.35f, 0.15f, 0.1f, 0.25f, 0f, 0f, 0.93f, 2f, 0.45f, 0.6f, 8f, 1f, 8f, 6f, 2f),
        new Preset("Cycle Path", 8f, Lin(0.9098f,0.9020f,0.8745f), Lin(0.1176f,0.4784f,0.2902f), 0.25f, 1f, 3.5f, 0f, 0f, Lin(0.1804f,0.1961f,0.1882f), Lin(0.3725f,0.4784f,0.4078f), 0.34f, 100f, 0.05f, 1.6f, 0f, 0.55f, 0.88f, 13f, 0.25f, 0.2f, 0.02f, 0.15f, 0f, 0f, 0.93f, 2f, 0.45f, 0.6f, 8f, 1f, 8f, 6f, 2f),
        new Preset("Tar & Chip", 2f, Lin(0.9098f,0.9020f,0.8745f), Lin(0.9490f,0.7608f,0.1882f), 0.5f, 1f, 6f, 0f, 0f, Lin(0.2941f,0.2667f,0.2196f), Lin(0.6627f,0.6039f,0.5020f), 0.66f, 55f, 0.05f, 1.6f, 0f, 0.7f, 0.97f, 29f, 0.3f, 0.3f, 0.05f, 0.35f, 0f, 0f, 0.93f, 2f, 0.45f, 0.6f, 8f, 1f, 8f, 6f, 2f),
    };
    int chosen = 0;
    public override void OnGUI(MaterialEditor editor, MaterialProperty[] props)
    {
        string[] names = new string[Presets.Length];
        for (int i = 0; i < Presets.Length; i++) names[i] = Presets[i].name;
        EditorGUILayout.LabelField("Preset", EditorStyles.boldLabel);
        chosen = EditorGUILayout.Popup(chosen, names);
        if (GUILayout.Button("Apply preset (overwrites values below)"))
        {
            foreach (Object t in editor.targets)
            {
                Material m = (Material)t;
                Undo.RecordObject(m, "Apply asphalt preset");
                Apply(m, Presets[chosen]);
                EditorUtility.SetDirty(m);
            }
        }
        EditorGUILayout.HelpBox(
            "Default Projection is World XZ: no UVs needed. Set Road " +
            "Width / Centre / Angle to your road after applying. " +
            "Cut Drain Holes alpha-clips holes for grid meshes " +
            "(visual only - colliders unchanged).",
            MessageType.Info);
        base.OnGUI(editor, props);
    }
    static void Apply(Material m, Preset p)
    {
        m.SetFloat("_MarkingType", p.markType);
        m.SetColor("_MarkingColor", p.mark);
        m.SetColor("_MarkingColor2", p.mark2);
        m.SetFloat("_MarkingWear", p.markWear);
        m.SetFloat("_MarkingWidth", p.markWidth);
        m.SetFloat("_RoadWidth", p.roadWidth);
        m.SetFloat("_RoadCentre", p.roadCentre);
        m.SetFloat("_RoadAngle", p.roadAngle);
        m.SetColor("_BaseColor", p.base);
        m.SetColor("_StoneColor", p.stone);
        m.SetFloat("_AggregateAmount", p.aggAmt);
        m.SetFloat("_AggregateScale", p.aggScale);
        m.SetFloat("_CrackAmount", p.crackAmt);
        m.SetFloat("_CrackScale", p.crackScale);
        m.SetFloat("_GutterWidth", p.gutter);
        m.SetFloat("_ReliefStrength", p.relief);
        m.SetFloat("_Roughness", p.rough);
        m.SetFloat("_Seed", p.seed);
        m.SetFloat("_TyreWear", p.wear);
        m.SetFloat("_Dirt", p.dirt);
        m.SetFloat("_OilStains", p.oil);
        m.SetFloat("_SunFade", p.fade);
        m.SetFloat("_Wetness", p.wet);
        m.SetFloat("_HoleOn", p.holeOn);
        m.SetFloat("_HoleAcross", p.holeAcross);
        m.SetFloat("_HoleAlong", p.holeAlong);
        m.SetFloat("_HoleWidth", p.holeW);
        m.SetFloat("_HoleLength", p.holeL);
        m.SetFloat("_HoleRepeat", p.holeRepeat);
        m.SetFloat("_Projection", p.projection);
        m.SetFloat("_UVScale", p.uvScale);
        m.SetFloat("_TriplanarSharpness", p.triSharp);
        m.SetFloat("_Cull", p.cull);
    }
}
