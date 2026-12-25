Shader "Quest/Plaster & Painted Wall"
{
    Properties
    {
        _PaintColor ("Paint Colour", Color) = (0.91,0.895,0.855,1)
        _PlasterColor ("Plaster Colour (bare areas)", Color) = (0.69,0.643,0.573,1)
        _TileSize ("Tile Size (metres per tile)", Float) = 2.0
        _NormalStrength ("Normal Strength", Range(0,3)) = 1.4
        _RoughnessScale ("Roughness Scale", Range(0.3,1.5)) = 1.0
        // Base set: painted plaster in good condition
        _MainTex ("Painted Albedo", 2D) = "white" {}
        _BumpMap ("Painted Normal", 2D) = "bump" {}
        _ORM ("Painted ORM (R=AO G=Rough B=Metal)", 2D) = "white" {}
        _BareTex ("Bare Plaster Albedo", 2D) = "white" {}
        _BareBump ("Bare Plaster Normal", 2D) = "bump" {}
        _BareORM ("Bare Plaster ORM", 2D) = "white" {}
        _BareAmount ("Bare Plaster Amount (unpainted)", Range(0,1)) = 0
        // Cracked set
        _CrackTex ("Cracked Albedo", 2D) = "white" {}
        _CrackBump ("Cracked Normal", 2D) = "bump" {}
        _CrackORM ("Cracked ORM", 2D) = "white" {}
        _CrackAmount ("Hairline Cracks Amount", Range(0,1)) = 0.35
        // Peeling set
        _PeelTex ("Peeling Albedo", 2D) = "white" {}
        _PeelBump ("Peeling Normal", 2D) = "bump" {}
        _PeelORM ("Peeling ORM", 2D) = "white" {}
        _PeelAmount ("Peeling Paint Amount", Range(0,1)) = 0.3
        // Damp set
        _DampTex ("Damp Albedo", 2D) = "white" {}
        _DampBump ("Damp Normal", 2D) = "bump" {}
        _DampORM ("Damp ORM", 2D) = "white" {}
        _DampAmount ("Damp Amount", Range(0,1)) = 0
        // Scuffed set
        _ScuffTex ("Scuffed Albedo", 2D) = "white" {}
        _ScuffBump ("Scuffed Normal", 2D) = "bump" {}
        _ScuffORM ("Scuffed ORM", 2D) = "white" {}
        _ScuffAmount ("Scuffs & Dirt Amount", Range(0,1)) = 0.25
        _Triplanar ("Triplanar (1) / UV (0)", Float) = 1
        _BlendSharpness ("Triplanar Blend Sharpness", Range(1,16)) = 6
        _UVScale ("UV Scale (pattern metres per UV unit)", Float) = 2.0
        _Glossiness ("Smoothness (keep 0 - roughness comes from ORM)", Range(0,1)) = 0
        _Metallic ("Metallic (keep 0)", Range(0,1)) = 0
    }
    SubShader
    {
        Tags { "RenderType"="Opaque" }
        LOD 200
        CGPROGRAM
        #pragma surface surf Standard fullforwardshadows vertex:vert
        #pragma target 3.0

        sampler2D _MainTex, _BumpMap, _ORM;
        sampler2D _BareTex, _BareBump, _BareORM;
        sampler2D _CrackTex, _CrackBump, _CrackORM;
        sampler2D _PeelTex, _PeelBump, _PeelORM;
        sampler2D _DampTex, _DampBump, _DampORM;
        sampler2D _ScuffTex, _ScuffBump, _ScuffORM;
        fixed4 _PaintColor, _PlasterColor;
        float _TileSize, _NormalStrength, _RoughnessScale;
        float _BareAmount, _CrackAmount, _PeelAmount, _DampAmount, _ScuffAmount;
        float _Triplanar, _BlendSharpness, _UVScale;
        // _Glossiness/_Metallic are declared by the Standard surface pragma path via UnityStandard inputs;
        // smoothness/metallic are set explicitly in surf() below.

        struct Input
        {
            float2 uv_MainTex;
            float3 worldPos;
            float3 worldNormal;
            INTERNAL_DATA
        };

        void vert(inout appdata_full v, out Input o)
        {
            UNITY_INITIALIZE_OUTPUT(Input, o);
            o.worldPos = mul(unity_ObjectToWorld, v.vertex).xyz;
        }

        // Sample one PBR set (albedo, tangent normal, ORM) with the active mapping.
        // Triplanar: dominant-axis projection is NOT used here; full 3-axis blend on albedo/ORM,
        // normal blend uses whiteout-style blend of the dominant two axes for cost on Quest.
        void SampleSet(sampler2D alb, sampler2D nrm, sampler2D orm, Input IN,
                       float3 blendW, float2 uvA, float2 uvB, float2 uvC,
                       out fixed3 oAlb, out float3 oNrm, out fixed3 oOrm)
        {
            if (_Triplanar > 0.5)
            {
                fixed3 aX = tex2D(alb, uvA).rgb; fixed3 aY = tex2D(alb, uvB).rgb; fixed3 aZ = tex2D(alb, uvC).rgb;
                oAlb = aX * blendW.x + aY * blendW.y + aZ * blendW.z;
                fixed3 rX = tex2D(orm, uvA).rgb; fixed3 rY = tex2D(orm, uvB).rgb; fixed3 rZ = tex2D(orm, uvC).rgb;
                oOrm = rX * blendW.x + rY * blendW.y + rZ * blendW.z;
                float3 tX = UnpackNormal(tex2D(nrm, uvA)); tX = float3(tX.xy * float2(1,1), tX.z);
                float3 tY = UnpackNormal(tex2D(nrm, uvB));
                float3 tZ = UnpackNormal(tex2D(nrm, uvC));
                // Whiteout blend in projection space, then mapped by caller via world normal basis approximation:
                float3 bn = normalize(float3(
                    tX.x * blendW.x + tZ.x * blendW.z,
                    tX.y * blendW.x + tY.y * blendW.y,
                    tY.z * blendW.y + tZ.z * blendW.z));
                oNrm = bn;
            }
            else
            {
                float2 uv = IN.uv_MainTex * (_UVScale / max(_TileSize, 0.01));
                oAlb = tex2D(alb, uv).rgb;
                oOrm = tex2D(orm, uv).rgb;
                oNrm = UnpackNormal(tex2D(nrm, uv));
            }
        }

        void surf(Input IN, inout SurfaceOutputStandard o)
        {
            float3 wN = WorldNormalVector(IN, float3(0,0,1));
            float3 absN = abs(wN);
            float3 blendW = pow(absN, _BlendSharpness);
            blendW /= max(blendW.x + blendW.y + blendW.z, 1e-4);
            float inv = 1.0 / max(_TileSize, 0.01);
            float2 uvA = IN.worldPos.zy * inv; // X-facing
            float2 uvB = IN.worldPos.xz * inv; // Y-facing
            float2 uvC = IN.worldPos.xy * inv; // Z-facing

            fixed3 alb; float3 nrm; fixed3 orm;
            SampleSet(_MainTex, _BumpMap, _ORM, IN, blendW, uvA, uvB, uvC, alb, nrm, orm);
            alb *= _PaintColor.rgb * 1.096; // undo painted-set base tint so white paint = texture as authored

            if (_BareAmount > 0.001)
            {
                fixed3 a2; float3 n2; fixed3 r2;
                SampleSet(_BareTex, _BareBump, _BareORM, IN, blendW, uvA, uvB, uvC, a2, n2, r2);
                a2 *= _PlasterColor.rgb * 1.45;
                alb = lerp(alb, a2, _BareAmount); nrm = normalize(lerp(nrm, n2, _BareAmount)); orm = lerp(orm, r2, _BareAmount);
            }
            if (_CrackAmount > 0.001)
            {
                fixed3 a2; float3 n2; fixed3 r2;
                SampleSet(_CrackTex, _CrackBump, _CrackORM, IN, blendW, uvA, uvB, uvC, a2, n2, r2);
                a2 *= _PaintColor.rgb * 1.096;
                // Crack set albedo is mostly painted base: blend by its own darkness so only cracks/damage show
                float m = saturate((1.0 - dot(a2, float3(0.333,0.334,0.333)) * 1.15) * 2.2) * _CrackAmount;
                alb = lerp(alb, a2, m); nrm = normalize(lerp(nrm, n2, max(m, _CrackAmount*0.35))); orm = lerp(orm, r2, max(m, _CrackAmount*0.35));
            }
            if (_PeelAmount > 0.001)
            {
                fixed3 a2; float3 n2; fixed3 r2;
                SampleSet(_PeelTex, _PeelBump, _PeelORM, IN, blendW, uvA, uvB, uvC, a2, n2, r2);
                a2 *= _PaintColor.rgb * 1.096;
                float lum = dot(a2, float3(0.333,0.334,0.333));
                float m = saturate((0.92 - lum) * 3.0) * _PeelAmount; // bare patches are darker than paint
                float edge = saturate(abs(n2.z - 0.85) * 3.0) * _PeelAmount;
                float mm = saturate(m + edge*0.7);
                alb = lerp(alb, a2 * float3(1.0,0.97,0.92) + _PlasterColor.rgb*0.0, mm);
                nrm = normalize(lerp(nrm, n2, mm)); orm = lerp(orm, r2, mm);
            }
            if (_DampAmount > 0.001)
            {
                fixed3 a2; float3 n2; fixed3 r2;
                SampleSet(_DampTex, _DampBump, _DampORM, IN, blendW, uvA, uvB, uvC, a2, n2, r2);
                a2 *= _PaintColor.rgb * 1.096;
                float m = saturate((0.95 - dot(a2, float3(0.333,0.334,0.333))) * 2.6) * _DampAmount;
                alb = lerp(alb, a2, m); nrm = normalize(lerp(nrm, n2, m)); orm = lerp(orm, r2, m);
            }
            if (_ScuffAmount > 0.001)
            {
                fixed3 a2; float3 n2; fixed3 r2;
                SampleSet(_ScuffTex, _ScuffBump, _ScuffORM, IN, blendW, uvA, uvB, uvC, a2, n2, r2);
                a2 *= _PaintColor.rgb * 1.096;
                float m = saturate((0.95 - dot(a2, float3(0.333,0.334,0.333))) * 2.6) * _ScuffAmount;
                alb = lerp(alb, a2, m); nrm = normalize(lerp(nrm, n2, m*0.7)); orm = lerp(orm, r2, m);
            }

            o.Albedo = alb;
            nrm.xy *= _NormalStrength;
            o.Normal = normalize(nrm);
            o.Metallic = 0;
            o.Smoothness = 1.0 - saturate(orm.g * _RoughnessScale);
            o.Occlusion = orm.r;
            o.Alpha = 1;
        }
        ENDCG
    }
    FallBack "Diffuse"
}
