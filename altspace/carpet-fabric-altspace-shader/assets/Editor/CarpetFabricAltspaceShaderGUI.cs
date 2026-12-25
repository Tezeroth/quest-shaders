// CarpetFabricAltspaceShaderGUI.cs — preset dropdown for
// Altspace/CarpetFabric. AltspaceVR / Unity 6000.3.21f1 / URP 17.4.0 /
// Creator SDK 4.0.46. Editor-only: C# does not run in published
// Altspace worlds; values written here live in the material.
// Keep in an Editor folder inside Assets. The shader works without it;
// README.md lists every preset value for manual entry. Preset names,
// values and logic identical to the VRChat CarpetFabricShaderGUI.
using UnityEditor;
using UnityEngine;

public class CarpetFabricAltspaceShaderGUI : ShaderGUI
{
    struct Preset
    {
        public string name; public int pattern, weave;
        public float uvScale, scale; public Color a, b, c, edge;
        public float border, pile, sheen, fuzz, rough, wear, dirt, fade, variation;
        public int proj; // 0 = UV (rug/fabric), 1 = Triplanar (wall-to-wall)
        public Preset(string n, int pat, int wv, float uv, float sc,
                      Color ca, Color cb, Color cc, Color ce,
                      float bo, float pi, float sh, float fu, float ro,
                      float we, float di, float fa, float va, int pr)
        {
            name = n; pattern = pat; weave = wv; uvScale = uv; scale = sc;
            a = ca; b = cb; c = cc; edge = ce; border = bo; pile = pi;
            sheen = sh; fuzz = fu; rough = ro; wear = we; dirt = di;
            fade = fa; variation = va; proj = pr;
        }
    }

    static readonly Preset[] Presets =
    {
        new Preset("Persian Red Medallion", 1, 0, 1f, 2.4f, new Color(0.4784f,0.1216f,0.1412f), new Color(0.9098f,0.851f,0.6902f), new Color(0.1529f,0.2627f,0.4314f), new Color(0.3608f,0.0863f,0.1059f), 0.14f, 0.55f, 0.35f, 0.5f, 0.92f, 0.25f, 0.15f, 0.1f, 0.4f, 0),
        new Preset("Persian Indigo", 1, 0, 1f, 2.4f, new Color(0.1333f,0.2078f,0.3686f), new Color(0.8902f,0.8275f,0.6588f), new Color(0.6118f,0.1686f,0.1804f), new Color(0.0941f,0.1529f,0.2784f), 0.14f, 0.55f, 0.35f, 0.5f, 0.92f, 0.2f, 0.12f, 0.08f, 0.4f, 0),
        new Preset("Kilim Anatolian", 2, 3, 3f, 0.9f, new Color(0.651f,0.2275f,0.1647f), new Color(0.9098f,0.8627f,0.7529f), new Color(0.1804f,0.2902f,0.3686f), new Color(0.4941f,0.1725f,0.1255f), 0.07f, 0.3f, 0.15f, 0.35f, 0.95f, 0.35f, 0.2f, 0.2f, 0.5f, 0),
        new Preset("Kilim Sand", 2, 3, 3f, 0.9f, new Color(0.851f,0.7843f,0.651f), new Color(0.5412f,0.3529f,0.2275f), new Color(0.3686f,0.4314f,0.3529f), new Color(0.7216f,0.6392f,0.4941f), 0.07f, 0.3f, 0.15f, 0.35f, 0.95f, 0.3f, 0.18f, 0.15f, 0.5f, 0),
        new Preset("Tartan Royal Stewart", 3, 5, 4f, 0.55f, new Color(0.6588f,0.1373f,0.1647f), new Color(0.1176f,0.2275f,0.1804f), new Color(0.9098f,0.8784f,0.7843f), new Color(0.4941f,0.102f,0.1255f), 0f, 0.25f, 0.25f, 0.3f, 0.9f, 0.15f, 0.1f, 0.05f, 0.3f, 0),
        new Preset("Tartan Black Watch", 3, 5, 4f, 0.55f, new Color(0.1098f,0.1804f,0.2275f), new Color(0.0784f,0.1412f,0.1098f), new Color(0.2275f,0.3529f,0.4314f), new Color(0.0706f,0.1176f,0.149f), 0f, 0.25f, 0.25f, 0.3f, 0.9f, 0.15f, 0.1f, 0.05f, 0.3f, 0),
        new Preset("Runner Stripes Indigo", 4, 3, 2f, 1.1f, new Color(0.1804f,0.2667f,0.3765f), new Color(0.8784f,0.8392f,0.7373f), new Color(0.6902f,0.3373f,0.2275f), new Color(0.1333f,0.2f,0.2902f), 0.05f, 0.35f, 0.2f, 0.4f, 0.94f, 0.3f, 0.2f, 0.15f, 0.4f, 0),
        new Preset("Art Deco Gold", 5, 0, 5f, 0.5f, new Color(0.1176f,0.1647f,0.1882f), new Color(0.7882f,0.6353f,0.2941f), new Color(0.9098f,0.8627f,0.7529f), new Color(0.0863f,0.1255f,0.1412f), 0.04f, 0.45f, 0.45f, 0.45f, 0.9f, 0.1f, 0.08f, 0.05f, 0.3f, 0),
        new Preset("Chevron Grey Wool", 6, 0, 6f, 0.45f, new Color(0.5451f,0.5529f,0.5647f), new Color(0.902f,0.8863f,0.8471f), new Color(0.2902f,0.298f,0.3137f), new Color(0.4314f,0.4392f,0.451f), 0f, 0.5f, 0.3f, 0.5f, 0.93f, 0.2f, 0.15f, 0.05f, 0.4f, 0),
        new Preset("Damask Sage", 7, 5, 4f, 0.6f, new Color(0.6157f,0.6902f,0.6039f), new Color(0.9137f,0.9255f,0.8667f), new Color(0.4314f,0.5098f,0.4078f), new Color(0.4941f,0.5725f,0.4784f), 0f, 0.2f, 0.4f, 0.35f, 0.88f, 0.1f, 0.08f, 0.05f, 0.3f, 0),
        new Preset("Berber Oatmeal", 8, 1, 3f, 0.8f, new Color(0.8667f,0.8235f,0.7294f), new Color(0.5412f,0.4353f,0.302f), new Color(0.3686f,0.3373f,0.2824f), new Color(0.7686f,0.7137f,0.5804f), 0.03f, 0.45f, 0.2f, 0.55f, 0.96f, 0.25f, 0.2f, 0.1f, 0.55f, 0),
        new Preset("Sisal Natural", 9, 3, 8f, 0.3f, new Color(0.7608f,0.6588f,0.4706f), new Color(0.651f,0.5412f,0.3608f), new Color(0.5412f,0.4431f,0.2824f), new Color(0.651f,0.5412f,0.3608f), 0.02f, 0.2f, 0.1f, 0.3f, 0.97f, 0.2f, 0.2f, 0.1f, 0.5f, 0),
        new Preset("Shag Burnt Orange", 10, 2, 3f, 0.8f, new Color(0.7686f,0.3529f,0.1569f), new Color(0.8784f,0.5412f,0.2902f), new Color(0.5412f,0.2275f,0.1098f), new Color(0.6118f,0.2824f,0.1255f), 0f, 0.95f, 0.4f, 0.8f, 0.95f, 0.2f, 0.15f, 0.15f, 0.6f, 0),
        new Preset("Shag Cream", 10, 2, 3f, 0.8f, new Color(0.9137f,0.8784f,0.8f), new Color(0.9569f,0.9255f,0.851f), new Color(0.7882f,0.7216f,0.5882f), new Color(0.8275f,0.7686f,0.6431f), 0f, 0.95f, 0.4f, 0.8f, 0.95f, 0.2f, 0.18f, 0.08f, 0.5f, 0),
        new Preset("Velvet Emerald Sofa", 11, 4, 2f, 1f, new Color(0.0784f,0.3137f,0.2431f), new Color(0.1176f,0.4314f,0.3294f), new Color(0.0471f,0.2196f,0.1725f), new Color(0.0549f,0.251f,0.1961f), 0f, 0.35f, 0.85f, 0.6f, 0.82f, 0.1f, 0.06f, 0.05f, 0.35f, 0),
        new Preset("Velvet Burgundy Curtain", 11, 4, 2f, 1f, new Color(0.3686f,0.102f,0.149f), new Color(0.4941f,0.1569f,0.2196f), new Color(0.2431f,0.0627f,0.0941f), new Color(0.2902f,0.0784f,0.1176f), 0f, 0.35f, 0.85f, 0.6f, 0.82f, 0.1f, 0.06f, 0.05f, 0.35f, 0),
        new Preset("Linen Natural Curtain", 12, 5, 10f, 0.25f, new Color(0.8863f,0.8471f,0.7686f), new Color(0.8118f,0.7529f,0.6431f), new Color(0.7216f,0.6588f,0.5333f), new Color(0.8118f,0.7529f,0.6431f), 0f, 0.12f, 0.2f, 0.3f, 0.94f, 0.12f, 0.1f, 0.08f, 0.45f, 0),
        new Preset("Tweed Donegal", 13, 5, 8f, 0.3f, new Color(0.4314f,0.3843f,0.3216f), new Color(0.6588f,0.5961f,0.502f), new Color(0.5412f,0.2902f,0.2275f), new Color(0.3529f,0.3137f,0.2588f), 0f, 0.18f, 0.2f, 0.4f, 0.95f, 0.2f, 0.12f, 0.08f, 0.6f, 0),
        new Preset("Corduroy Rust", 14, 4, 14f, 0.18f, new Color(0.6588f,0.3294f,0.1804f), new Color(0.7686f,0.4314f,0.251f), new Color(0.4941f,0.2353f,0.1255f), new Color(0.5412f,0.2667f,0.149f), 0f, 0.3f, 0.55f, 0.5f, 0.9f, 0.25f, 0.15f, 0.12f, 0.4f, 0),
        new Preset("Denim Indigo", 15, 5, 12f, 0.2f, new Color(0.1725f,0.2667f,0.4078f), new Color(0.4941f,0.5882f,0.7059f), new Color(0.1176f,0.1882f,0.298f), new Color(0.1412f,0.2196f,0.3373f), 0f, 0.15f, 0.3f, 0.3f, 0.92f, 0.4f, 0.15f, 0.3f, 0.45f, 0),
        new Preset("Office Tile Charcoal", 16, 1, 6f, 0.5f, new Color(0.2353f,0.2471f,0.2667f), new Color(0.3529f,0.3686f,0.3922f), new Color(0.1647f,0.1725f,0.1882f), new Color(0.1882f,0.2f,0.2196f), 0f, 0.3f, 0.12f, 0.35f, 0.97f, 0.35f, 0.3f, 0.05f, 0.5f, 1),
        new Preset("Office Tile Blue Fleck", 16, 1, 6f, 0.5f, new Color(0.2118f,0.2824f,0.4157f), new Color(0.3686f,0.4863f,0.651f), new Color(0.149f,0.2f,0.298f), new Color(0.1725f,0.2353f,0.3451f), 0f, 0.3f, 0.12f, 0.35f, 0.97f, 0.35f, 0.3f, 0.05f, 0.5f, 1),
        new Preset("Pub Carpet Classic", 17, 0, 7f, 0.4f, new Color(0.4314f,0.1176f,0.1412f), new Color(0.7882f,0.6353f,0.2941f), new Color(0.1804f,0.2902f,0.2275f), new Color(0.3216f,0.0863f,0.1059f), 0f, 0.5f, 0.25f, 0.5f, 0.94f, 0.55f, 0.45f, 0.2f, 0.5f, 1),
        new Preset("Worn Hall Runner", 18, 0, 2f, 1.2f, new Color(0.5412f,0.2902f,0.2588f), new Color(0.7961f,0.7216f,0.5804f), new Color(0.2902f,0.3529f,0.4314f), new Color(0.4314f,0.2275f,0.2039f), 0.08f, 0.25f, 0.12f, 0.3f, 0.96f, 0.9f, 0.5f, 0.55f, 0.6f, 0),
        new Preset("Herringbone Wool", 19, 5, 8f, 0.3f, new Color(0.4784f,0.4471f,0.3922f), new Color(0.6588f,0.6118f,0.5333f), new Color(0.3529f,0.3255f,0.2745f), new Color(0.3961f,0.3686f,0.3137f), 0f, 0.18f, 0.25f, 0.4f, 0.94f, 0.2f, 0.12f, 0.08f, 0.5f, 0),
        new Preset("Bouclé Ivory Sofa", 20, 1, 10f, 0.25f, new Color(0.9255f,0.8941f,0.8235f), new Color(0.9647f,0.9412f,0.8784f), new Color(0.8275f,0.7686f,0.651f), new Color(0.8667f,0.8157f,0.7059f), 0f, 0.4f, 0.3f, 0.65f, 0.95f, 0.12f, 0.1f, 0.05f, 0.55f, 0),
        new Preset("Moroccan Trellis", 21, 0, 5f, 0.5f, new Color(0.902f,0.8667f,0.7922f), new Color(0.2275f,0.2902f,0.3686f), new Color(0.6902f,0.3373f,0.2275f), new Color(0.7961f,0.749f,0.6353f), 0.04f, 0.45f, 0.3f, 0.5f, 0.93f, 0.2f, 0.15f, 0.08f, 0.4f, 0),
        new Preset("Tribal Bands Earth", 22, 3, 3f, 0.9f, new Color(0.7216f,0.6353f,0.5176f), new Color(0.4941f,0.2275f,0.1647f), new Color(0.2f,0.2588f,0.3059f), new Color(0.6039f,0.5255f,0.4078f), 0.05f, 0.3f, 0.15f, 0.35f, 0.95f, 0.35f, 0.22f, 0.2f, 0.5f, 0),
        new Preset("Gingham Red Curtain", 23, 5, 8f, 0.3f, new Color(0.9412f,0.9098f,0.8549f), new Color(0.6902f,0.2275f,0.2275f), new Color(0.4941f,0.1569f,0.1569f), new Color(0.8471f,0.7961f,0.698f), 0f, 0.12f, 0.2f, 0.3f, 0.92f, 0.1f, 0.08f, 0.1f, 0.3f, 0),
        new Preset("Ikat Indigo", 24, 3, 4f, 0.6f, new Color(0.8902f,0.8627f,0.7843f), new Color(0.1804f,0.2667f,0.4078f), new Color(0.5412f,0.6353f,0.7373f), new Color(0.7882f,0.749f,0.6431f), 0.03f, 0.3f, 0.2f, 0.4f, 0.94f, 0.25f, 0.15f, 0.15f, 0.5f, 0),
        new Preset("Leopard Lounge", 25, 0, 5f, 0.5f, new Color(0.7882f,0.6039f,0.3608f), new Color(0.2275f,0.1647f,0.1098f), new Color(0.5412f,0.3725f,0.2039f), new Color(0.6588f,0.4941f,0.2824f), 0f, 0.5f, 0.4f, 0.55f, 0.92f, 0.2f, 0.12f, 0.08f, 0.5f, 0),
        new Preset("Pinstripe Charcoal Suit", 26, 5, 10f, 0.25f, new Color(0.1804f,0.1882f,0.2039f), new Color(0.7882f,0.8f,0.8235f), new Color(0.2902f,0.3059f,0.3294f), new Color(0.1412f,0.149f,0.1647f), 0f, 0.12f, 0.35f, 0.25f, 0.9f, 0.1f, 0.08f, 0.05f, 0.3f, 0),
        new Preset("Oriental All-Over Blue", 27, 0, 6f, 0.45f, new Color(0.1725f,0.2667f,0.4078f), new Color(0.8784f,0.8235f,0.6588f), new Color(0.6118f,0.2275f,0.2039f), new Color(0.1333f,0.2039f,0.3059f), 0.1f, 0.5f, 0.35f, 0.5f, 0.92f, 0.25f, 0.15f, 0.1f, 0.45f, 0),
        new Preset("Seventies Swirl", 28, 0, 4f, 0.6f, new Color(0.7686f,0.4157f,0.1882f), new Color(0.9098f,0.7882f,0.5412f), new Color(0.4314f,0.2902f,0.1647f), new Color(0.6118f,0.3294f,0.149f), 0f, 0.6f, 0.35f, 0.6f, 0.93f, 0.3f, 0.2f, 0.25f, 0.5f, 0),
        new Preset("Chintz Rose Sofa", 29, 5, 4f, 0.6f, new Color(0.9412f,0.902f,0.8314f), new Color(0.7686f,0.4157f,0.4941f), new Color(0.4314f,0.5412f,0.3529f), new Color(0.8471f,0.7843f,0.6824f), 0f, 0.15f, 0.3f, 0.35f, 0.9f, 0.15f, 0.1f, 0.12f, 0.4f, 0),
        new Preset("Houndstooth Coat", 30, 5, 9f, 0.28f, new Color(0.9098f,0.8941f,0.8549f), new Color(0.149f,0.1569f,0.1725f), new Color(0.5412f,0.5529f,0.5725f), new Color(0.8118f,0.7882f,0.7294f), 0f, 0.15f, 0.25f, 0.35f, 0.93f, 0.15f, 0.1f, 0.05f, 0.35f, 0),
        new Preset("Plain Twist Greige Carpet", 0, 0, 3f, 0.8f, new Color(0.6588f,0.6118f,0.549f), new Color(0.7373f,0.6902f,0.6275f), new Color(0.5412f,0.4941f,0.4314f), new Color(0.5804f,0.5333f,0.4627f), 0f, 0.55f, 0.35f, 0.55f, 0.94f, 0.25f, 0.22f, 0.08f, 0.5f, 1),
        new Preset("Plain Twist Deep Teal", 0, 0, 3f, 0.8f, new Color(0.1176f,0.2902f,0.3059f), new Color(0.1647f,0.3686f,0.3843f), new Color(0.0784f,0.2118f,0.2196f), new Color(0.0941f,0.2353f,0.251f), 0f, 0.55f, 0.35f, 0.55f, 0.94f, 0.2f, 0.15f, 0.05f, 0.5f, 1),
    };

    static readonly string[] Names =
    {
            "Persian Red Medallion",
            "Persian Indigo",
            "Kilim Anatolian",
            "Kilim Sand",
            "Tartan Royal Stewart",
            "Tartan Black Watch",
            "Runner Stripes Indigo",
            "Art Deco Gold",
            "Chevron Grey Wool",
            "Damask Sage",
            "Berber Oatmeal",
            "Sisal Natural",
            "Shag Burnt Orange",
            "Shag Cream",
            "Velvet Emerald Sofa",
            "Velvet Burgundy Curtain",
            "Linen Natural Curtain",
            "Tweed Donegal",
            "Corduroy Rust",
            "Denim Indigo",
            "Office Tile Charcoal",
            "Office Tile Blue Fleck",
            "Pub Carpet Classic",
            "Worn Hall Runner",
            "Herringbone Wool",
            "Bouclé Ivory Sofa",
            "Moroccan Trellis",
            "Tribal Bands Earth",
            "Gingham Red Curtain",
            "Ikat Indigo",
            "Leopard Lounge",
            "Pinstripe Charcoal Suit",
            "Oriental All-Over Blue",
            "Seventies Swirl",
            "Chintz Rose Sofa",
            "Houndstooth Coat",
            "Plain Twist Greige Carpet",
            "Plain Twist Deep Teal"
    };

    int selected = 0;

    public override void OnGUI(MaterialEditor editor, MaterialProperty[] props)
    {
        var mat = editor.target as Material;
        EditorGUILayout.Space();
        EditorGUILayout.LabelField("Preset", EditorStyles.boldLabel);
        int next = EditorGUILayout.Popup(selected, Names);
        if (next != selected || GUILayout.Button("Apply preset"))
        {
            selected = next;
            Apply(mat, Presets[selected]);
        }
        EditorGUILayout.HelpBox(
            "Drag-and-drop: pick a preset, then drag the material onto " +
            "the mesh. A preset sets pattern, weave, scale, colours, " +
            "edge, border, finish AND Projection to match its surface " +
            "(rug/fabric = UV, wall-to-wall = Triplanar). It leaves " +
            "Rotation, Seed, Weave Relief, Triplanar Sharpness and Cull " +
            "alone. Rugs need a " +
            "thick slab mesh with UV 0-1 on top — sides take the solid " +
            "Edge Colour. Sofas/curtains: fabric preset (Border 0) on " +
            "the fabric mesh. Wall-to-wall: Triplanar preset on the floor.",
            MessageType.None);
        EditorGUILayout.Space();
        base.OnGUI(editor, props);
    }

    static void Apply(Material mat, Preset p)
    {
        Undo.RecordObject(mat, "Apply carpet preset");
        mat.SetFloat("_Pattern", p.pattern);
        mat.SetFloat("_Weave", p.weave);
        mat.SetFloat("_UVScale", p.uvScale);
        mat.SetFloat("_PatternScale", p.scale);
        mat.SetColor("_ColorA", p.a);
        mat.SetColor("_ColorB", p.b);
        mat.SetColor("_ColorC", p.c);
        mat.SetColor("_EdgeColor", p.edge);
        mat.SetFloat("_BorderWidth", p.border);
        mat.SetFloat("_PileHeight", p.pile);
        mat.SetFloat("_Sheen", p.sheen);
        mat.SetFloat("_Fuzz", p.fuzz);
        mat.SetFloat("_Roughness", p.rough);
        mat.SetFloat("_Wear", p.wear);
        mat.SetFloat("_Dirt", p.dirt);
        mat.SetFloat("_Fade", p.fade);
        mat.SetFloat("_Variation", p.variation);
        mat.SetFloat("_Projection", p.proj);
        EditorUtility.SetDirty(mat);
    }
}
