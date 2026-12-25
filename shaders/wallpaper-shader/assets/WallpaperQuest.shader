Shader "Quest/Wallpaper PBR"
{
    Properties
    {
        // Palette tints. The albedo texture is a PALETTE MAP, not a colour photo:
        // R = ground areas, G = motif areas, B = accent / foil-line areas.
        // Final colour = R*_GroundColor + G*_MotifColor + B*_AccentColor.
        _GroundColor ("Ground Colour", Color) = (0.36,0.42,0.33,1)
        _MotifColor ("Motif Colour", Color) = (0.78,0.72,0.58,1)
        _AccentColor ("Accent / Foil Colour", Color) = (0.85,0.68,0.30,1)
        _MainTex ("Palette Albedo (R=Ground G=Motif B=Accent) - set sRGB OFF", 2D) = "white" {}
        _BumpMap ("Normal Map (OpenGL Y+)", 2D) = "bump" {}
        _ORM ("ORM (R=AO G=Roughness B=Metallic)", 2D) = "white" {}
        _MacroTex ("Macro Ageing Map (shared, R=Stain G=Fade B=Grime)", 2D) = "gray" {}
        _TileSizeCm ("Tile Size (cm per texture tile)", Float) = 106
        _NormalStrength ("Normal Strength", Range(0,3)) = 1.2
        _RoughnessScale ("Roughness Scale", Range(0.3,1.5)) = 1.0
        _FoilIntensity ("Foil Intensity (scales metallic mask)", Range(0,1)) = 1.0
        _Age ("Age (0 = new paper, 1 = knackered)", Range(0,1)) = 0.15
        _StainStrength ("Stain Strength", Range(0,2)) = 1.0
        _Fade ("Fade / Desaturate", Range(0,1)) = 0.5
        _SeamStrength ("Paste Seams (53 cm roll drops)", Range(0,1)) = 0.7
        _BottomGrime ("Bottom Grime (rising damp / mop splashes)", Range(0,1)) = 0.0
        _GrimeHeight ("Grime Height (metres up from y=0)", Float) = 0.35
        _Triplanar ("Triplanar (1) / UV (0)", Float) = 0
        _BlendSharpness ("Triplanar Blend Sharpness", Range(1,16)) = 6
        _UVScale ("UV Scale (pattern metres per UV 0-1)", Float) = 4.0
        _Glossiness ("Smoothness (keep 0 - roughness comes from ORM)", Range(0,1)) = 0
        _Metallic ("Metallic (keep 0 - metal comes from ORM B x Foil Intensity)", Range(0,1)) = 0
    }
    SubShader
    {
        Tags { "RenderType"="Opaque" }
        LOD 200
        CGPROGRAM
        #pragma surface surf Standard fullforwardshadows vertex:vert
        #pragma target 3.0

        sampler2D _MainTex, _BumpMap, _ORM, _MacroTex;
        fixed4 _GroundColor, _MotifColor, _AccentColor;
        float _TileSizeCm, _NormalStrength, _RoughnessScale, _FoilIntensity;
        float _Age, _StainStrength, _Fade, _SeamStrength, _BottomGrime, _GrimeHeight;
        float _Triplanar, _BlendSharpness, _UVScale;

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

        float hash1(float n) { return frac(sin(n * 127.1) * 43758.5453); }

        void surf(Input IN, inout SurfaceOutputStandard o)
        {
            float tileM = max(_TileSizeCm, 1.0) / 100.0;
            float3 wN = WorldNormalVector(IN, float3(0,0,1));
            float3 absN = abs(wN);
            float3 blendW = pow(absN, _BlendSharpness);
            blendW /= max(blendW.x + blendW.y + blendW.z, 1e-4);
            float inv = 1.0 / tileM;
            float2 uvA = IN.worldPos.zy * inv; // X-facing walls
            float2 uvB = IN.worldPos.xz * inv; // floors/ceilings
            float2 uvC = IN.worldPos.xy * inv; // Z-facing walls

            fixed3 pal; fixed3 orm; float3 nrm; fixed3 macro; float wallU; float wallV;
            if (_Triplanar > 0.5)
            {
                fixed3 pX = tex2D(_MainTex, uvA).rgb; fixed3 pY = tex2D(_MainTex, uvB).rgb; fixed3 pZ = tex2D(_MainTex, uvC).rgb;
                pal = pX * blendW.x + pY * blendW.y + pZ * blendW.z;
                fixed3 rX = tex2D(_ORM, uvA).rgb; fixed3 rY = tex2D(_ORM, uvB).rgb; fixed3 rZ = tex2D(_ORM, uvC).rgb;
                orm = rX * blendW.x + rY * blendW.y + rZ * blendW.z;
                float3 tX = UnpackNormal(tex2D(_BumpMap, uvA));
                float3 tY = UnpackNormal(tex2D(_BumpMap, uvB));
                float3 tZ = UnpackNormal(tex2D(_BumpMap, uvC));
                nrm = normalize(float3(
                    tX.x * blendW.x + tZ.x * blendW.z,
                    tX.y * blendW.x + tY.y * blendW.y,
                    tY.z * blendW.y + tZ.z * blendW.z));
                float mScale = 0.25 / tileM; // macro period ~4 m
                macro = tex2D(_MacroTex, uvA * mScale).rgb * blendW.x
                      + tex2D(_MacroTex, uvB * mScale).rgb * blendW.y
                      + tex2D(_MacroTex, uvC * mScale).rgb * blendW.z;
                wallU = IN.worldPos.z * blendW.x + IN.worldPos.x * (blendW.y + blendW.z);
                wallV = IN.worldPos.y;
            }
            else
            {
                float2 uv = IN.uv_MainTex * (_UVScale / tileM);
                pal = tex2D(_MainTex, uv).rgb;
                orm = tex2D(_ORM, uv).rgb;
                nrm = UnpackNormal(tex2D(_BumpMap, uv));
                macro = tex2D(_MacroTex, uv * tileM * 0.25).rgb; // uv is in tiles; x tileM = metres; /4 = 4 m period
                wallU = IN.uv_MainTex.x * _UVScale;
                wallV = IN.worldPos.y;
            }

            // Palette remap: the only place colour is decided.
            fixed3 col = pal.r * _GroundColor.rgb + pal.g * _MotifColor.rgb + pal.b * _AccentColor.rgb;
            float rough = orm.g * _RoughnessScale;
            float ao = orm.r;
            float metal = orm.b * _FoilIntensity;

            // Paste seams: one butt seam every 53 cm of wall width, with a slight per-drop tint step.
            if (_SeamStrength > 0.001)
            {
                float drop = wallU / 0.53;
                float f = frac(drop);
                float dEdge = min(f, 1.0 - f) * 0.53; // metres from seam line
                float band = 1.0 - smoothstep(0.0, 0.004, dEdge);
                col *= 1.0 - band * 0.22 * _SeamStrength;
                ao *= 1.0 - band * 0.25 * _SeamStrength;
                float stepTint = 0.97 + 0.06 * hash1(floor(drop));
                col *= lerp(1.0, stepTint, _SeamStrength);
            }

            // Ageing from the shared macro map (period ~4 m, decoupled from the pattern period).
            if (_Age > 0.001)
            {
                float stain = saturate(macro.r * _Age * _StainStrength);
                col *= lerp(fixed3(1,1,1), fixed3(0.60,0.50,0.36), stain * 0.55);
                rough = saturate(rough - stain * 0.12); // damp paper goes slightly smoother
                float lum = dot(col, fixed3(0.333,0.334,0.333));
                col = lerp(col, fixed3(lum,lum,lum) * 1.06, saturate(_Age * _Fade * macro.g) * 0.65);
                rough = saturate(rough + _Age * macro.b * 0.08);
                ao *= 1.0 - _Age * macro.b * 0.22;
            }

            // Bottom grime band (world Y, floor assumed at y = 0).
            if (_BottomGrime > 0.001)
            {
                float g = (1.0 - saturate(wallV / max(_GrimeHeight, 0.01))) * _BottomGrime;
                g *= 0.45 + 0.55 * macro.b;
                col *= 1.0 - g * 0.38;
                rough = saturate(rough + g * 0.10);
                ao *= 1.0 - g * 0.20;
            }

            o.Albedo = col;
            nrm.xy *= _NormalStrength;
            o.Normal = normalize(nrm);
            o.Metallic = saturate(metal);
            o.Smoothness = 1.0 - saturate(rough);
            o.Occlusion = ao;
            o.Alpha = 1;
        }
        ENDCG
    }
    FallBack "Diffuse"
}
