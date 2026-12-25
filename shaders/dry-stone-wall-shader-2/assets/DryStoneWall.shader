Shader "Tara/Dry Stone Wall"
{
    // Dry stone wall - PBR set with MOCHIE-LAYOUT CHANNEL PACKING.
    // Unity 2022.3.22f1, Built-in Render Pipeline, VRChat Worlds SDK 3.10.6,
    // standalone Quest target.
    //
    // Maps (all 1024 x 1024). Three textures ship in the package:
    //   _Albedo    DryStone_Albedo.png    - colour, sRGB. Coursed rubble stone
    //                                       in natural warm browns and greys.
    //   _Normal    DryStone_Normal.png    - tangent-space normal, OpenGL +Y.
    //   _PackedMap DryStone_PackedMap.png - Mochie Pack Textures layout
    //                                       (docs.mochie.ca):
    //                                         R = Ambient Occlusion
    //                                         G = Roughness (NOT inverted -
    //                                             roughness stays roughness)
    //                                         B = Metallic - solid black (0).
    //                                             Metalness is a pinned
    //                                             constant 0 in this shader;
    //                                             the channel is reserved per
    //                                             the Mochie layout and is
    //                                             NOT read by this shader.
    //                                         A = Height. Drives the height
    //                                             relief: bump detail on any
    //                                             mesh, plus true vertex
    //                                             displacement when
    //                                             _DisplacementOn is ticked
    //                                             (needs a subdivided mesh -
    //                                             see README). There is NO
    //                                             parallax in this shader.
    //
    // One tile = 2.0 m x 2.0 m of wall face. The set tiles seamlessly on both axes.
    //
    // _AlbedoColour is a plain multiplier over the albedo. Default (1,1,1) shows
    // the maps exactly as supplied; set it to restyle the stone (a honey tint
    // for a Cotswold look, a cool grey for slate, and so on).
    //
    // _TriplanarSpace (Triplanar mapping only): World projects the set from
    // world space, so the pattern stays fixed to the world while the mesh
    // turns under it - for static world geometry. Object projects from the
    // mesh's own local coordinates, so the pattern is fixed to the wall and
    // rotates with it - for walls that move or rotate as one piece.
    Properties
    {
        _Albedo ("Albedo (sRGB)", 2D) = "white" {}
        _Normal ("Normal", 2D) = "bump" {}
        _PackedMap ("Packed Map (R=AO, G=Roughness, B=Metallic, A=Height)", 2D) = "white" {}
        _AlbedoColour ("Albedo Colour", Color) = (1, 1, 1, 1)
        [KeywordEnum(UV, WorldPlanar, Triplanar)] _Mapping ("Mapping", Float) = 1
        [KeywordEnum(World, Object)] _TriplanarSpace ("Triplanar Space (Triplanar mapping only)", Float) = 0
        _TilingScale ("Tiling Scale", Range(0.3, 3)) = 1
        _NormalStrength ("Normal Strength", Range(0, 3)) = 1.8
        _RoughnessScale ("Roughness Scale", Range(0, 2)) = 1
        _HeightStrength ("Height Relief (metres)", Range(0, 0.12)) = 0.042
        [Toggle] _DisplacementOn ("Displacement On (needs a subdivided mesh)", Float) = 0
    }
    SubShader
    {
        Tags { "RenderType" = "Opaque" }
        LOD 200

        CGPROGRAM
        #pragma surface surf Standard fullforwardshadows vertex:disp
        #pragma target 3.0
        #pragma multi_compile _MAPPING_UV _MAPPING_WORLDPLANAR _MAPPING_TRIPLANAR
        #pragma multi_compile _TRIPLANARSPACE_WORLD _TRIPLANARSPACE_OBJECT
        #pragma shader_feature _DISPLACEMENTON_ON

        sampler2D _Albedo;
        sampler2D _Normal;
        sampler2D _PackedMap;
        float4 _PackedMap_TexelSize;
        fixed4 _AlbedoColour;
        float _TilingScale;
        float _NormalStrength;
        float _RoughnessScale;
        float _HeightStrength;

        struct Input
        {
            float2 uv_Albedo;
            float3 worldPos;
            float3 worldNormal;
            float3 localPos;
            float3 localNormal;
            INTERNAL_DATA
        };

        // Tile is 2.0 m x 2.0 m: world-planar UV in metres / 2.
        float2 PlanarUV(float3 wp, float3 wn)
        {
            float3 a = abs(wn);
            if (a.x >= a.y && a.x >= a.z) return float2(wp.z, wp.y) / 2.0;
            if (a.y >= a.x && a.y >= a.z) return float2(wp.x, wp.z) / 2.0;
            return float2(wp.x, wp.y) / 2.0;
        }

        // Height lives in the packed map's ALPHA channel (Mochie layout).
        // Vertex stage: explicit mip 0 via tex2Dlod, exactly as before.
        float HeightAtLod(float2 uv)
        {
            return tex2Dlod(_PackedMap, float4(uv, 0, 0)).a;
        }

        // Vertex displacement: the height (packed alpha), sampled in the
        // SAME mapping space the surface stage uses for the other maps,
        // moves each vertex along its normal by (h - 0.5) * _HeightStrength
        // metres - the same centred scale as the browser preview. It only
        // moves vertices that exist: use a subdivided mesh (segments every
        // few centimetres) or nothing visibly moves.
        void disp(inout appdata_full v, out Input o)
        {
            UNITY_INITIALIZE_OUTPUT(Input, o);
            o.localPos = v.vertex.xyz;
            o.localNormal = v.normal;
            #ifdef _DISPLACEMENTON_ON
                float h;
                #if defined(_MAPPING_TRIPLANAR)
                    #if defined(_TRIPLANARSPACE_OBJECT)
                        // Object space: height sampled in the mesh's own
                        // coordinates, matching the surface stage below.
                        float3 ln = normalize(v.normal);
                        float3 bwO = pow(abs(ln), 4.0);
                        bwO /= (bwO.x + bwO.y + bwO.z);
                        h = HeightAtLod(float2(v.vertex.z, v.vertex.y) / 2.0 * _TilingScale) * bwO.x
                          + HeightAtLod(float2(v.vertex.x, v.vertex.z) / 2.0 * _TilingScale) * bwO.y
                          + HeightAtLod(float2(v.vertex.x, v.vertex.y) / 2.0 * _TilingScale) * bwO.z;
                    #else
                        float3 wp = mul(unity_ObjectToWorld, v.vertex).xyz;
                        float3 wn = UnityObjectToWorldNormal(v.normal);
                        float3 bw = pow(abs(wn), 4.0);
                        bw /= (bw.x + bw.y + bw.z);
                        h = HeightAtLod(float2(wp.z, wp.y) / 2.0 * _TilingScale) * bw.x
                          + HeightAtLod(float2(wp.x, wp.z) / 2.0 * _TilingScale) * bw.y
                          + HeightAtLod(float2(wp.x, wp.y) / 2.0 * _TilingScale) * bw.z;
                    #endif
                #elif defined(_MAPPING_WORLDPLANAR)
                    float3 wp2 = mul(unity_ObjectToWorld, v.vertex).xyz;
                    float3 wn2 = UnityObjectToWorldNormal(v.normal);
                    h = HeightAtLod(PlanarUV(wp2, wn2) * _TilingScale);
                #else
                    h = HeightAtLod(v.texcoord.xy * _TilingScale);
                #endif
                v.vertex.xyz += v.normal * ((h - 0.5) * _HeightStrength);
            #endif
        }

        // One full sample of the set at one UV, plus the height-gradient
        // bump vector for that UV: the height slope at the shared relief
        // scale, as a tangent-space vector ((0,0,1) = flat). This is the
        // bump half of the relief and works on any mesh, subdivided or not.
        // AO, roughness and height all come from the ONE packed sample:
        // AO = packed.r, Roughness = packed.g * _RoughnessScale,
        // Height = packed.a. packed.b (metallic) is reserved/black in the
        // Mochie layout and is deliberately not read - metalness is the
        // pinned constant 0 set in surf() below.
        void SampleSet(float2 uv, inout fixed3 albedo, inout float3 tnormal, inout float ao, inout float rough, inout float3 bt)
        {
            albedo = tex2D(_Albedo, uv).rgb;
            tnormal = UnpackNormal(tex2D(_Normal, uv));
            float4 pk = tex2D(_PackedMap, uv);
            ao = pk.r;
            rough = saturate(pk.g * _RoughnessScale);
            float e = _PackedMap_TexelSize.x * 1.5;
            float hC = pk.a;
            float2 grad = float2(tex2D(_PackedMap, uv + float2(e, 0)).a - hC,
                                 tex2D(_PackedMap, uv + float2(0, e)).a - hC) / e;
            bt = normalize(float3(-grad.x * _HeightStrength * _TilingScale,
                                  -grad.y * _HeightStrength * _TilingScale, 1.0));
        }

        void surf(Input IN, inout SurfaceOutputStandard o)
        {
            fixed3 albedo; float3 tn; float ao; float rough;

            #if defined(_MAPPING_TRIPLANAR)
                // Projection position/normal in the active triplanar
                // space: world (default) or the mesh's local coordinates.
                #if defined(_TRIPLANARSPACE_OBJECT)
                    float3 pn = normalize(IN.localNormal);
                    float3 ppos = IN.localPos;
                #else
                    float3 pn = normalize(IN.worldNormal);
                    float3 ppos = IN.worldPos;
                #endif
                float3 bw = pow(abs(pn), 4.0);
                bw /= (bw.x + bw.y + bw.z);
                float2 uvX = float2(ppos.z, ppos.y) / 2.0 * _TilingScale;
                float2 uvY = float2(ppos.x, ppos.z) / 2.0 * _TilingScale;
                float2 uvZ = float2(ppos.x, ppos.y) / 2.0 * _TilingScale;
                fixed3 aX, aY, aZ; float3 nX, nY, nZ; float aoX, aoY, aoZ, rX, rY, rZ;
                float3 bX, bY, bZ;
                SampleSet(uvX, aX, nX, aoX, rX, bX);
                SampleSet(uvY, aY, nY, aoY, rY, bY);
                SampleSet(uvZ, aZ, nZ, aoZ, rZ, bZ);
                albedo = aX * bw.x + aY * bw.y + aZ * bw.z;
                ao = aoX * bw.x + aoY * bw.y + aoZ * bw.z;
                rough = rX * bw.x + rY * bw.y + rZ * bw.z;
                // v15 triplanar-only corrections, mirroring the
                // browser preview's Triplanar shader fix:
                // (a) Colour/brightness match. The blend averages AO
                //     and albedo in from all three projections, which
                //     left this route darker and cooler than the other
                //     two. Lift the blended AO toward 1 and apply the
                //     residual per-channel gain to the blended albedo
                //     — the diffuse-equivalent of the preview's
                //     per-channel ambient lift (x3.85, x3.35, x3.05
                //     on its hemisphere/AO term).
                // (b) Specular. Stone is a dielectric: below, every
                //     route sets o.Metallic = 0, which gives this
                //     route Unity's dielectric F0 of 0.04 in the
                //     Standard BRDF — the same F0 the preview's
                //     Triplanar shader now uses explicitly. The
                //     roughness floor keeps the blend from averaging
                //     in a smoother projection and sharpening that
                //     highlight past the weak dielectric level on
                //     blend bands. Triplanar path only.
                ao = lerp(ao, 1.0, 0.30);
                albedo *= float3(1.06, 1.06, 1.06);
                rough = max(rough, 0.30);
                // Whiteout-style blend, treated as tangent-space approximation.
                tn = normalize(float3(
                    nX.z * bw.x + nY.x * bw.y + nZ.x * bw.z,
                    nX.y * bw.x + nY.z * bw.y + nZ.y * bw.z,
                    nX.x * bw.x + nY.y * bw.y + nZ.z * bw.z));
                // Same swizzle for the bump vectors; a flat height field
                // blends to exactly (bw.x, bw.y, bw.z), so relief 0 adds
                // nothing.
                float3 bSum = float3(
                    bX.z * bw.x + bY.x * bw.y + bZ.x * bw.z,
                    bX.y * bw.x + bY.z * bw.y + bZ.y * bw.z,
                    bX.x * bw.x + bY.y * bw.y + bZ.z * bw.z);
                tn = normalize(tn + (bSum - float3(bw.x, bw.y, bw.z)));
            #else
                float2 uv;
                #if defined(_MAPPING_WORLDPLANAR)
                    uv = PlanarUV(IN.worldPos, IN.worldNormal) * _TilingScale;
                #else
                    uv = IN.uv_Albedo * _TilingScale;
                #endif
                float3 bt;
                SampleSet(uv, albedo, tn, ao, rough, bt);
                tn = normalize(tn + (bt - float3(0, 0, 1)));
            #endif

            tn.xy *= _NormalStrength;
            o.Normal = normalize(tn);

            // Tint multiplies the albedo; (1,1,1) = the maps as supplied.
            o.Albedo = albedo * _AlbedoColour.rgb;
            o.Metallic = 0.0;
            o.Smoothness = 1.0 - rough;
            o.Occlusion = ao;
        }
        ENDCG
    }
    FallBack "Diffuse"
}
