// ============================================================================
// Quest/RockMoss - randomized triplanar PBR rock + growing moss
// VRChat standalone Quest, Unity 2022.3 Built-in RP (BIRP).
// Wild rock variety: six procedural rock types (granite, basalt, sandstone,
// slate, limestone, red rock) blended in irregular domain-warped noise
// patches (no square cells, no patch seam lines), with smoothly varying
// rotation / offset / scale, so repeated pattern is less likely to read
// as tiling. Optional albedo/normal/packed texture slots sampled
// through the same randomized pattern-plane transform. Moss layer grows on up-facing,
// crevice/damp areas. No GrabPass, no depth texture.
// Reflection probe (unity_SpecCube0) + one directional light (ForwardBase).
//
// AI IMPLEMENTATION NOTES (for an AI assistant working in the Unity project)
// ----------------------------------------------------------------------------
// - Geometry: static environment rock - boulders, cliffs, canyon walls,
//   ruins, cave. Normals required. No UVs/tangents needed in triplanar mode
//   (default ON): pattern is projected from world space in METRES on the
//   X/Y/Z planes, blended by pow(abs(worldNormal),_TriplanarSharpness).
//   STATIC geometry only - on a moving object the pattern would swim.
//   _TriplanarScale 1 = pattern coordinates are world metres; raise it for
//   finer pattern on small rocks, lower for huge cliffs. Turn _Triplanar
//   OFF only for clean authored UVs (cheaper); set _UvScale so UV units
//   read as metres (20 m plane, UV 0-1 -> _UvScale 20).
// - Randomization / patchiness: the pattern plane is domain-warped by
//   _PatchWarp, then rock types are picked and blended from a smooth noise
//   field at _CellSize-metre patch scale (property name kept from the cell
//   version). Types are ordered dark-to-warm (basalt, slate, granite,
//   limestone, sandstone, red rock) so blends stay cohesive; _CellBlend
//   sets patch-edge softness. Rotation/offset/scale vary smoothly at patch
//   scale (_RandomRotation/_RandomOffset/_RandomScale), so there are no
//   discontinuities or patch seam lines. _Variety 0 = one rock type colour
//   (_BaseColor), 1 = full type palette; the owner's tuned default
//   0.225 is a tame grey / limestone mix. _OverallColor tints all rock
//   (not moss). Change _Seed
//   to re-roll the whole cliff.
// - Rock types are parameter sets, not textures: palette colour + strata
//   amount + grain scale + crack amount + base roughness per type
//   (granite speckled grey, basalt dark fine, sandstone warm banded, slate
//   blue-grey layered, limestone pale soft, red rock rust banded). Edit the
//   six type colours freely; _TypeContrast deepens each type's dark variant.
// - Strata (pass 3): bands run on WORLD HEIGHT (world Y in metres), not on
//   the pattern plane, so bands line up across separate rocks in a cliff.
//   _StrataScale is bands per metre of world height: the owner's tuned
//   default 3.032 is one band every ~33 cm. Band position is warped by low-frequency noise
//   plus a gentle X/Z tilt, and each band gets a per-band hardness (hash
//   of the band index): hard bands sit slightly smoother (lower
//   roughness) and crack less, soft bands rougher and crack more, and the
//   band value also feeds the height field so band edges catch the light.
// - Cracks (pass 3): the Voronoi F2-F1 network is domain-warped before the
//   cell search, runs at two scales (a primary network plus a finer
//   network that fades out with distance), and each cell varies its own
//   crack width and depth from the cell hash, so the cell structure does
//   not read as a regular pattern. _CrackWidth is the F2-F1 edge-distance
//   threshold in Voronoi pattern units: 0 at a cell border, roughly 0.5
//   at a cell centre. The owner's tuned default 0.1443 is a clearly
//   visible crack at Quest resolution without going as wide as the
//   earlier 0.23; use 0.08-0.12 for a subtle photoreal network.
//   _CrackAmount is the blend strength of the whole network (owner's
//   tuned default 0.23; photoreal 0.25-0.35).
// - Normal detail (pass 3): _NormalDetail default 0.405 (owner-tuned);
//   higher values up to ~1.1 are only safe because the shader fades
//   detail with camera distance and raises roughness as it fades (Toksvig-style coupling): full detail under
//   ~4 m, fading to 25% by ~18 m, so distant rock settles instead of
//   shimmering. The same fade scales the texture normal's XY. Texture
//   normal strength is applied to the tangent XY BEFORE the whiteout
//   triplanar blend (the correct side); the authored Z is left intact.
// - Optional textures: assign _AlbedoTex/_NormalTex/_PackedTex (seamless,
//   repeat wrap) and raise _TexAmount/_NormalTexAmount/_PackedTexAmount.
//   They are sampled through the same randomized pattern-plane transform
//   (per triplanar axis, or once in UV mode), so a single tiling rock
//   texture set is less visibly repetitive. Each texture's own Tiling /
//   Offset (_ST) IS applied to its pattern-plane coordinates (pass 3 fix:
//   triplanar code must apply _ST explicitly - Unity does not do it for
//   generated coordinates). The amounts default to the owner's tuned
//   blend (0.61 / 0.78 / 0.97) - assign your own seamless set to the
//   slots to use them; set the amounts to 0 (slots empty:
//   white/bump/grey defaults) for fully procedural rock.
//   PACKED TEXTURE CONVENTION (Unity Built-in, same as Standard's
//   MetallicGloss map): _PackedTex R = metallic, G = occlusion,
//   A = smoothness. Roughness used by the shader = 1 - A; metallic = R
//   (blended over the _Metallic slider by _PackedTexAmount); G feeds
//   the _AOAmount occlusion term. B is not read. Import
//   the packed texture with sRGB OFF (it is data, not colour).
//   Normal texture: standard tangent-space normal map; it is applied
//   only in triplanar mode, with a whiteout-style axis swizzle. In UV
//   mode leave _NormalTexAmount at 0: the sampled normal is not applied
//   there at all.
// - Ambient occlusion: _AOAmount (Range 0-1, default 0.6; uniform gate,
//   0 = off, no keyword variants) scales the occlusion applied to the
//   diffuse / indirect response, Unity _OcclusionMap style:
//   factor = lerp(1, occlusion, _AOAmount). The occlusion value combines
//   (a) procedural cavity from the crack / crevice / height field -
//   crevices and crack interiors occlude most, so AO works in pure
//   Procedural mode - with (b) the packed texture's G channel
//   (occlusion), multiplied in while _PackedTexAmount is above 0.001.
// - Moss: mask = large-scale noise (_MossScale) gated by _MossAmount,
//   biased to up-facing surfaces (_MossUpBias, world +Y), to
//   crevices/damp low areas (_MossCreviceBias, from crack/height field),
//   and (pass 3) to shaded / north-facing surfaces (_MossShadeBias:
//   favours faces pointing world -Z and faces turned away from the sun;
//   0 = off). _MossDampBand (pass 3, 0 = off) darkens and smooths the
//   rock in a damp band under and around the moss, where moisture would
//   soak in. Edge softness _MossSoftness. Two moss colours mix by noise;
//   _MossFuzz adds fine colour speckle. Moss raises roughness. The moss
//   field is world-anchored in both projection modes, so on a moving
//   object in UV mode the rock pattern sticks to the UVs but the moss
//   still shifts.
// - BAKING: live triplanar is the default for hero and mid-field rock
//   (no UVs, no atlas, stays editable: seed/colours/moss). BAKE DOWN any
//   surface that is large (roughly over 10 m across), static, mostly
//   seen from a fixed-ish distance, or in a world that is already
//   fragment-bound: bake the result once onto the mesh's real UVs at
//   1024-2048 and ship it with a cheap Standard-like material (3 texture
//   fetches per pixel instead of 9-18 for the triplanar texture routes).
//   Bake routes: (1) Unity editor with custom tooling - this shader has
//   no albedo/normal/roughness bake passes and no bake script is
//   included, so a tool would have to output those maps itself;
//   (2) Blender: rebuild/approximate the look as a Blender material and
//   bake it to image textures on a UV-unwrapped copy, export maps, use
//   Standard. Neither route is verified. Either way keep the live shader
//   version for iteration.
// - Axes: Unity left-handed, Y-up. Moss up-bias is world +Y; the moss
//   shade bias treats world -Z as north. Strata band on world Y, so they
//   read horizontal on side faces and line up across meshes.
// - Rendering: RenderType Opaque, Queue Geometry, ForwardBase, scene fog.
//   Cull Back / ZWrite On defaults. One directional light + SH ambient.
// - Cost: pattern sampled per triplanar axis with weight >= 0.01 (flat
//   faces pay one axis; diagonal faces pay two-three). FBM capped 3
//   octaves, voronoi cracks 3x3 (twice while the fine network is in
//   range). Lower _TriplanarSharpness raises blend area (more axes);
//   raise it to cut cost. _CrackAmount 0 skips voronoi.
//   Optimisation pass (2026-12-17): exact-zero uniform gates only, all
//   output-identical - _PatchWarp/_RandomRotation/_RandomScale/
//   _RandomOffset/_StrataAmount/_GrainAmount(speckle only) at exactly 0
//   skip their noise; _MossFuzz 0 skips fuzz noise; _NormalDetail 0
//   skips the derivative perturb; _ReflectionStrength 0 skips the probe
//   sample; _Specular 0 skips the specular pow. No property, range,
//   default or precision changed by that pass; no keyword variants added
//   (converting _Triplanar to a keyword would break saved materials
//   whose keyword state was never set). Gates are runtime uniform
//   branches, not compile-time variants, so the saving depends on the
//   compiler/GPU honouring the branch - unmeasured.
//   Pass 3 (2026-12-23, graphics): defaults _CrackWidth 0.23 /
//   _CrackAmount 0.44 adopted; _PackedTex replaces _RoughTex with the
//   Unity Built-in packing (R metallic, A smoothness); texture _ST now
//   applied in the triplanar route; normal strength moved to the
//   correct side of the whiteout blend; distance normal fade + Toksvig
//   roughness coupling added; moss shade bias and damp band added as
//   uniform-gated sliders (0 = off, no keyword variants); crack
//   anti-cell warp/hierarchy/per-cell variation added; strata moved to
//   world-Y banding with per-band hardness coupling. Saved materials
//   keep working except the renamed packed slot: re-assign the packed
//   texture to _PackedTex and set its amount on _PackedTexAmount.
//   Owner-tuned defaults (2026-12-23): the page owner's own export from
//   the preview was adopted as the default for every property (the full
//   list is the Properties block below; headline values: Hybrid texture
//   blend 0.61 / 0.78 / 0.97, _CrackWidth 0.1443, _CrackAmount 0.23,
//   _StrataScale 3.032, _NormalDetail 0.405), superseding the pass-3
//   adopted defaults where they differ.
// - Reflection: place/bake a reflection probe for rock sheen; without one
//   unity_SpecCube0 falls back to scene default reflection.
// Verification status: NOT compiled in Unity 2022.3, NOT frame-time tested
// on Quest 3 at time of writing. Check console on import.
// ============================================================================
Shader "Quest/RockMoss"
{
    Properties
    {
        [Header(Rock type colours)]
        _OverallColor ("Overall rock tint", Color) = (1,1,1,1)
        _BaseColor ("Base rock colour (variety 0)", Color) = (0.541,0.514,0.471,1)
        _GraniteColor ("Granite colour", Color) = (0.561,0.549,0.525,1)
        _BasaltColor ("Basalt colour", Color) = (0.298,0.298,0.314,1)
        _SandstoneColor ("Sandstone colour", Color) = (0.659,0.58,0.471,1)
        _SlateColor ("Slate colour", Color) = (0.416,0.447,0.502,1)
        _LimestoneColor ("Limestone colour", Color) = (0.737,0.706,0.635,1)
        _RedRockColor ("Red rock colour", Color) = (0.588,0.376,0.29,1)
        _CrackColor ("Crack colour", Color) = (0.129,0.11,0.09,1)
        [Header(Randomization)]
        _Variety ("Rock type variety", Range(0,1)) = 0.225
        _TypeContrast ("Type dark-variant contrast", Range(0,2)) = 2
        _CellSize ("Patch size (metres)", Range(0.5,12)) = 3.605
        _PatchWarp ("Patch warp (irregularity)", Range(0,2)) = 1
        _CellBlend ("Patch blend softness", Range(0,1)) = 0.685
        _RandomRotation ("Random rotation (degrees)", Range(0,360)) = 142.2
        _RandomOffset ("Random offset (metres)", Range(0,20)) = 11.5
        _RandomScale ("Random scale jitter", Range(0,0.9)) = 0
        _Seed ("Pattern seed (re-roll cliff)", Range(0,50)) = 15.75
        [Header(Rock detail)]
        _RockScale ("Rock feature scale", Range(0.2,4)) = 1.15
        _GrainAmount ("Grain / speckle amount", Range(0,2.5)) = 1.15
        _StrataAmount ("Strata banding amount", Range(0,2)) = 0.21
        _StrataScale ("Strata scale (bands per metre)", Range(0.2,12)) = 3.032
        _CrackAmount ("Cracks amount", Range(0,2)) = 0.23
        _CrackWidth ("Crack width (F2-F1 threshold)", Range(0.01,0.35)) = 0.1443
        _CrackScale ("Crack cell scale", Range(0.2,5)) = 3.032
        _NormalDetail ("Normal detail strength", Range(0,3)) = 0.405
        [Header(Optional PBR textures)]
        _AlbedoTex ("Albedo texture (seamless, optional)", 2D) = "white" {}
        _TexAmount ("Albedo texture amount", Range(0,1)) = 0.61
        _NormalTex ("Normal texture (optional)", 2D) = "bump" {}
        _NormalTexAmount ("Normal texture amount", Range(0,2)) = 0.78
        _PackedTex ("Packed texture (R metallic, A smoothness)", 2D) = "gray" {}
        _PackedTexAmount ("Packed texture amount", Range(0,1)) = 0.97
        [Header(Moss growth)]
        _MossAmount ("Moss amount", Range(0,1)) = 0.55
        _MossColorA ("Moss colour A (deep)", Color) = (0.2,0.302,0.141,1)
        _MossColorB ("Moss colour B (bright)", Color) = (0.373,0.478,0.22,1)
        _MossScale ("Moss patch scale (per metre)", Range(0.05,3)) = 1.5545
        _MossUpBias ("Moss up-facing bias", Range(0,1)) = 0.75
        _MossCreviceBias ("Moss crevice / damp bias", Range(0,1)) = 0.245
        _MossShadeBias ("Moss shade / north bias", Range(0,1)) = 0.545
        _MossDampBand ("Moss damp band (dark wet rock)", Range(0,1)) = 0.45
        _MossSoftness ("Moss edge softness", Range(0.01,0.6)) = 0.22
        _MossFuzz ("Moss fuzz speckle", Range(0,2)) = 0.8
        [Header(PBR response)]
        _Roughness ("Base roughness", Range(0.05,1)) = 0.5583
        _RoughnessVariation ("Roughness variation", Range(0,1)) = 1
        _Metallic ("Metallic", Range(0,1)) = 0
        _ReflectionStrength ("Reflection probe strength", Range(0,2)) = 0.23
        _Specular ("Sun specular", Range(0,2)) = 0.47
        _FresnelPower ("Fresnel power", Range(1,8)) = 3.94
        _AOAmount ("Ambient occlusion (AO) strength", Range(0,1)) = 0.6
        [Header(Projection and scene)]
        [Toggle] _Triplanar ("Triplanar (static env, no UVs)", Float) = 1
        _TriplanarSharpness ("Triplanar blend sharpness", Range(1,16)) = 6
        _TriplanarScale ("Triplanar world scale", Range(0.1,4)) = 1
        _SunIntensity ("Sun intensity", Range(0,2)) = 1
        _UvScale ("UV scale (UV mode, metres)", Range(0.1,200)) = 20
    }
    SubShader
    {
        Tags { "RenderType"="Opaque" "Queue"="Geometry" }
        LOD 200
        Pass
        {
            Tags { "LightMode"="ForwardBase" }
            CGPROGRAM
            #pragma vertex vert
            #pragma fragment frag
            #pragma target 3.0
            #pragma multi_compile_fwdbase
            #pragma multi_compile_fog
            #include "UnityCG.cginc"
            #include "Lighting.cginc"

            fixed4 _OverallColor,_BaseColor,_GraniteColor,_BasaltColor,_SandstoneColor;
            fixed4 _SlateColor,_LimestoneColor,_RedRockColor,_CrackColor;
            fixed4 _MossColorA,_MossColorB;
            half _Variety,_TypeContrast,_CellSize,_CellBlend,_PatchWarp;
            half _RandomRotation,_RandomOffset,_RandomScale,_Seed;
            half _RockScale,_GrainAmount,_StrataAmount,_StrataScale;
            half _CrackAmount,_CrackWidth,_CrackScale,_NormalDetail;
            sampler2D _AlbedoTex,_NormalTex,_PackedTex;
            float4 _AlbedoTex_ST,_NormalTex_ST,_PackedTex_ST;
            half _TexAmount,_NormalTexAmount,_PackedTexAmount;
            half _MossAmount,_MossScale,_MossUpBias,_MossCreviceBias;
            half _MossShadeBias,_MossDampBand,_MossSoftness,_MossFuzz;
            half _Roughness,_RoughnessVariation,_Metallic;
            half _ReflectionStrength,_Specular,_FresnelPower,_AOAmount;
            half _Triplanar,_TriplanarSharpness,_TriplanarScale;
            half _SunIntensity,_UvScale;
            // set per-pixel in frag before the pattern runs: 1 up close,
            // fading to 0.25 by ~18 m (distance normal fade, pass 3)
            float gDetailFade;

            struct appdata { float4 vertex:POSITION; float3 normal:NORMAL; float2 uv:TEXCOORD0; };
            struct v2f {
                float4 pos:SV_POSITION; float2 uv:TEXCOORD0;
                float3 worldPos:TEXCOORD1; float3 worldNormal:TEXCOORD2;
                UNITY_FOG_COORDS(3)
            };
            v2f vert(appdata v){
                v2f o;
                o.pos=UnityObjectToClipPos(v.vertex);
                o.uv=v.uv;
                o.worldPos=mul(unity_ObjectToWorld,v.vertex).xyz;
                o.worldNormal=UnityObjectToWorldNormal(v.normal);
                UNITY_TRANSFER_FOG(o,o.pos);
                return o;
            }
            float hash21(float2 p){ return frac(sin(dot(p,float2(127.1,311.7)))*43758.5453); }
            float vnoise(float2 p){
                float2 i=floor(p),f=frac(p); f=f*f*(3.0-2.0*f);
                return lerp(lerp(hash21(i),hash21(i+float2(1,0)),f.x),
                            lerp(hash21(i+float2(0,1)),hash21(i+float2(1,1)),f.x),f.y);
            }
            float fbm(float2 p){
                float a=0.5,s=0.0;
                [unroll] for(int i=0;i<3;i++){ s+=a*vnoise(p); p=p*2.03+float2(17.3,9.1); a*=0.5; }
                return s/0.875;
            }
            // F2-F1 edge distance; cellHash = hash of the nearest cell,
            // used to vary crack width/depth per cell (anti-cell, pass 3)
            float voroEdge(float2 p, out float cellHash){
                float2 ip=floor(p),fp=frac(p); float f1=8.0,f2=8.0;
                float2 nearCell=float2(0,0);
                [unroll] for(int j=-1;j<=1;j++) [unroll] for(int i=-1;i<=1;i++){
                    float2 g=float2(i,j);
                    float2 o=float2(hash21(ip+g),hash21(ip+g+31.7));
                    float2 r=g+o-fp; float d=dot(r,r);
                    if(d<f1){f2=f1;f1=d;nearCell=ip+g;} else if(d<f2){f2=d;}
                }
                cellHash=hash21(nearCell+7.7);
                return sqrt(f2)-sqrt(f1);
            }
            // per-type params: x strata, y grainScale, z crack, w roughnessOffset
            float4 typeParams(float t){
                if(t<0.5) return float4(0.05,2.2,1.2,-0.12); // basalt
                if(t<1.5) return float4(1.35,2.6,0.8,0.0);   // slate
                if(t<2.5) return float4(0.15,3.2,0.7,-0.05); // granite
                if(t<3.5) return float4(0.45,1.1,0.5,0.1);   // limestone
                if(t<4.5) return float4(1.15,1.4,0.55,0.08); // sandstone
                return float4(1.0,1.6,0.75,0.05);            // red rock
            }
            fixed3 typeColor(float t){
                if(t<0.5) return _BasaltColor.rgb;
                if(t<1.5) return _SlateColor.rgb;
                if(t<2.5) return _GraniteColor.rgb;
                if(t<3.5) return _LimestoneColor.rgb;
                if(t<4.5) return _SandstoneColor.rgb;
                return _RedRockColor.rgb;
            }
            struct RockSample { fixed3 albedo; float height; float rough; float crevice; float3 texNormal; float packR; float packG; float packA; };
            // one pattern-plane sample: domain-warped irregular patches,
            // types blended from a smooth noise field - no cells, no seams.
            // wPos = the fragment's world position (strata band on world Y).
            RockSample rockPlane(float2 p, float planeSeed, float3 wPos){
                RockSample s;
                // exact-zero gate: _PatchWarp 0 => wp==p either way
                float2 wp=p;
                if(_PatchWarp!=0.0){
                    float2 warpVec=float2(fbm(p*0.21+planeSeed+_Seed*1.31),
                                          fbm(p*0.21+planeSeed+_Seed*1.31+19.7))-0.5;
                    wp=p+warpVec*_PatchWarp*_CellSize*1.6;
                }
                float typeField=fbm(wp/max(_CellSize,0.05)*0.85
                                    +planeSeed+_Seed*1.73);
                typeField=clamp((typeField-0.5)*1.9+0.5,0.0,1.0);
                typeField=lerp(0.42,typeField,clamp(_Variety*1.6,0.0,1.0));
                float tf=clamp(typeField,0.0,0.999)*5.0;
                float t0=floor(tf); float fr=frac(tf);
                float soft=lerp(0.06,0.42,_CellBlend);
                float blend=smoothstep(0.5-soft,0.5+soft,fr);
                float4 tp=lerp(typeParams(t0),typeParams(min(t0+1.0,5.0)),blend);
                fixed3 typeCol=lerp(typeColor(t0),typeColor(min(t0+1.0,5.0)),blend);
                // exact-zero gates: at 0 each term is the identity below
                float2 rot=float2(1.0,0.0);
                if(_RandomRotation!=0.0){
                    float ang=radians((fbm(p*0.13+planeSeed+_Seed*0.71+7.3)-0.5)
                                      *_RandomRotation*0.55);
                    rot=float2(cos(ang),sin(ang));
                }
                float scl=_RockScale;
                if(_RandomScale!=0.0)
                    scl=(1.0+(fbm(p*0.17+planeSeed+_Seed*0.53+3.9)-0.5)
                         *2.0*_RandomScale*0.6)*_RockScale;
                float2 off=float2(0.0,0.0);
                if(_RandomOffset!=0.0)
                    off=(float2(fbm(p*0.11+planeSeed+_Seed*0.97+11.1),
                                fbm(p*0.11+planeSeed+_Seed*0.97+27.9))-0.5)
                        *_RandomOffset*0.35;
                float2 q=float2(wp.x*rot.x-wp.y*rot.y,
                                wp.x*rot.y+wp.y*rot.x)*scl+off;
                // ---- strata: world-Y banding, noise-warped, per-band
                // hardness (pass 3). _StrataAmount 0 skips the field.
                float strata=0.0; float bandHard=0.5;
                if(_StrataAmount!=0.0){
                    float warpN=fbm(wPos.xz*0.33+_Seed*0.7)-0.5;
                    float tilt=(wPos.x+wPos.z)*0.045;
                    float bandPos=(wPos.y+warpN*0.9+tilt)*_StrataScale;
                    float bandId=floor(bandPos);
                    bandHard=hash21(float2(bandId,_Seed*1.7));
                    float prof=0.5+0.5*sin(bandPos*6.28318);
                    strata=prof*(0.65+0.55*bandHard);
                }
                float grain=fbm(q*tp.y*2.4);
                // speckle only enters multiplied by _GrainAmount
                float speckle=0.0;
                if(_GrainAmount!=0.0) speckle=vnoise(q*tp.y*22.0);
                // ---- cracks: domain warp + two scales + per-cell
                // variation (pass 3), so cells do not read as a pattern.
                // Soft strata bands crack more than hard ones.
                float crack=0.0;
                if(_CrackAmount>0.001){
                    float2 cw=q*_CrackScale;
                    float2 warpC=float2(fbm(cw*0.55+_Seed*2.3),
                                        fbm(cw*0.55+_Seed*2.3+13.7))-0.5;
                    float2 cp=cw+warpC*1.1;
                    float cellHash;
                    float e=voroEdge(cp+_Seed*3.1,cellHash);
                    float localWidth=_CrackWidth*(0.55+0.9*cellHash);
                    float crack1=smoothstep(localWidth,0.0,e)
                                 *(0.55+0.75*cellHash);
                    float fineHash;
                    float e2=voroEdge(cp*2.7+7.3,fineHash);
                    float crack2=smoothstep(localWidth*0.6,0.0,e2)
                                 *(0.4+0.6*fineHash);
                    float crackF=max(crack1,crack2*gDetailFade*0.7);
                    float bandCrack=lerp(1.0,1.25-0.5*bandHard,
                                         saturate(_StrataAmount*0.5));
                    crack=crackF*_CrackAmount*tp.z*bandCrack;
                }
                float height=0.72+0.28*grain-crack*0.55
                            -strata*0.10*_StrataAmount*tp.x
                            +(bandHard-0.5)*0.06*_StrataAmount;
                fixed3 col=lerp(_BaseColor.rgb,typeCol,_Variety);
                float dark=1.0-_TypeContrast*(0.35*strata*_StrataAmount*tp.x
                           +0.30*(1.0-grain)*_GrainAmount);
                col*=clamp(dark,0.35,1.25);
                col*=0.88+0.24*speckle*_GrainAmount;
                col=lerp(col,_CrackColor.rgb,saturate(crack));
                col*=_OverallColor.rgb;
                s.albedo=col;
                s.height=height;
                s.crevice=saturate(crack*1.4+(1.0-grain)*0.55);
                // per-band hardness couples into roughness: hard bands
                // sit smoother, soft bands rougher (pass 3)
                s.rough=clamp(_Roughness+tp.w
                        +(_RoughnessVariation*(grain-0.5))
                        -(bandHard-0.5)*0.14*_StrataAmount*tp.x,0.05,1.0);
                s.texNormal=float3(0,0,1);
                s.packR=0.0; s.packG=1.0; s.packA=0.5;
                // texture tiling/offset (_ST) applied explicitly to the
                // generated pattern-plane coordinates (pass 3 fix)
                float2 baseTuv=q*0.25;
                if(_TexAmount>0.001)
                    s.albedo=lerp(s.albedo,tex2D(_AlbedoTex,
                                  baseTuv*_AlbedoTex_ST.xy+_AlbedoTex_ST.zw).rgb
                                  *_OverallColor.rgb,_TexAmount);
                if(_NormalTexAmount>0.001)
                    s.texNormal=UnpackNormal(tex2D(_NormalTex,
                                  baseTuv*_NormalTex_ST.xy+_NormalTex_ST.zw));
                if(_PackedTexAmount>0.001){
                    fixed4 pk=tex2D(_PackedTex,
                                  baseTuv*_PackedTex_ST.xy+_PackedTex_ST.zw);
                    s.packR=pk.r; s.packG=pk.g; s.packA=pk.a;
                }
                return s;
            }
            float2 axisCoords(float3 wp,int axis){
                return axis==0?wp.zy:(axis==1?wp.xz:wp.xy);
            }
            // bump perturb from height screen derivatives
            float3 perturbNormal(float3 N,float3 wp,float height,float strength){
                float3 dpx=ddx(wp), dpy=ddy(wp);
                float dhx=ddx(height), dhy=ddy(height);
                float3 r1=cross(dpy,N), r2=cross(N,dpx);
                float det=dot(dpx,r1);
                float3 grad=sign(det)*(dhx*r1+dhy*r2);
                return normalize(abs(det)*N-strength*grad);
            }
            fixed4 frag(v2f i):SV_Target{
                float3 V=normalize(_WorldSpaceCameraPos-i.worldPos);
                float3 Nworld=normalize(i.worldNormal);
                float3 sunDir=normalize(_WorldSpaceLightPos0.xyz);
                fixed3 sunCol=_LightColor0.rgb*_SunIntensity;
                // distance normal fade (pass 3): full detail near, 25%
                // left at ~18 m; roughness coupling applied below
                float camDist=distance(_WorldSpaceCameraPos,i.worldPos);
                gDetailFade=1.0-smoothstep(4.0,18.0,camDist)*0.75;

                RockSample rs; rs.albedo=_BaseColor.rgb; rs.height=0.7;
                rs.rough=_Roughness; rs.crevice=0; rs.texNormal=float3(0,0,1);
                rs.packR=0.0; rs.packG=1.0; rs.packA=0.5;
                float3 texN=float3(0,0,0);
                if(_Triplanar>0.5){
                    float3 triW=pow(abs(Nworld),_TriplanarSharpness);
                    triW/=max(triW.x+triW.y+triW.z,1e-4);
                    float wsum=0.0; rs.albedo=0; rs.height=0; rs.rough=0; rs.crevice=0;
                    rs.packR=0.0; rs.packG=0.0; rs.packA=0.0;
                    [unroll] for(int a=0;a<3;a++){
                        float w=a==0?triW.x:(a==1?triW.y:triW.z);
                        if(w<0.01) continue;
                        RockSample s=rockPlane(axisCoords(i.worldPos,a)*_TriplanarScale,
                                               float(a)*17.17,i.worldPos);
                        rs.albedo+=w*s.albedo; rs.height+=w*s.height;
                        rs.rough+=w*s.rough; rs.crevice+=w*s.crevice;
                        rs.packR+=w*s.packR; rs.packG+=w*s.packG; rs.packA+=w*s.packA;
                        // whiteout blend with the strength applied to
                        // the tangent XY BEFORE blending (pass 3 fix):
                        // the authored Z stays intact, then each axis
                        // normal is re-oriented into world space
                        if(_NormalTexAmount>0.001){
                            float3 tn=s.texNormal;
                            tn=normalize(float3(tn.xy*_NormalTexAmount*gDetailFade,tn.z));
                            float3 wn=a==0?float3(tn.z,tn.y,tn.x*sign(Nworld.x))
                                     :(a==1?float3(tn.x,tn.z,tn.y*sign(Nworld.y))
                                           :float3(tn.x,tn.y,tn.z*sign(Nworld.z)));
                            texN+=w*wn;
                        }
                        wsum+=w;
                    }
                    float iw=1.0/max(wsum,0.001);
                    rs.albedo*=iw; rs.height*=iw; rs.rough*=iw; rs.crevice*=iw;
                    rs.packR*=iw; rs.packG*=iw; rs.packA*=iw;
                } else {
                    rs=rockPlane(i.uv*_UvScale,0.0,i.worldPos);
                }
                // packed texture (Unity Built-in convention): roughness
                // = 1 - A (smoothness), metallic = R (pass 3)
                float effMetallic=_Metallic;
                if(_PackedTexAmount>0.001){
                    rs.rough=lerp(rs.rough,1.0-rs.packA,_PackedTexAmount);
                    effMetallic=lerp(_Metallic,rs.packR,_PackedTexAmount);
                }
                // ---- ambient occlusion: procedural cavity from the
                // crack / crevice / height field (crevices and crack
                // interiors occlude most), with the packed texture's
                // G channel (occlusion) multiplied in while its amount
                // is up. Applied to the diffuse / indirect response
                // below, Unity _OcclusionMap style: the response is
                // lerped between full and the occlusion value by
                // _AOAmount (0 = off, uniform gate, no variants).
                float cavity=saturate(rs.crevice*0.85
                        +saturate(0.8-rs.height)*0.6);
                float occlusion=1.0-cavity*0.9;
                if(_PackedTexAmount>0.001)
                    occlusion*=lerp(1.0,rs.packG,_PackedTexAmount);
                float aoFactor=lerp(1.0,occlusion,saturate(_AOAmount));
                // Toksvig-style coupling: as detail fades with distance,
                // roughness rises to absorb the lost normal variance
                rs.rough=saturate(rs.rough
                        +(1.0-gDetailFade)*0.16*saturate(_NormalDetail));
                // _NormalDetail 0: perturb strength 0 returns Nworld
                // (except the degenerate det==0 case, where it was NaN)
                float3 N=Nworld;
                if(_NormalDetail!=0.0)
                    N=perturbNormal(Nworld,i.worldPos,rs.height,
                                    _NormalDetail*0.55*gDetailFade);
                if(_NormalTexAmount>0.001&&_Triplanar>0.5)
                    N=normalize(lerp(N,normalize(texN+float3(0,0,1e-4)),
                                     saturate(_NormalTexAmount)*0.9));

                // ---- moss growth ----
                float mossMask=0.0;
                if(_MossAmount>0.001){
                    float field=fbm(i.worldPos.xz*_MossScale+_Seed*5.3)*0.7
                               +0.3*fbm(i.worldPos.xy*_MossScale-_Seed);
                    float up=saturate(Nworld.y*0.5+0.5);
                    float gate=lerp(1.0,pow(up,1.6),_MossUpBias)
                              *lerp(1.0,0.35+0.85*rs.crevice,_MossCreviceBias);
                    // shade / north-facing bias (pass 3): moss favours
                    // faces pointing world -Z (north) and faces turned
                    // away from the sun; slider at 0 = no bias
                    if(_MossShadeBias>0.001){
                        float northness=saturate(0.5-0.5*Nworld.z);
                        float shadeF=1.0-saturate(dot(Nworld,sunDir));
                        float shelter=northness*(0.4+0.6*shadeF);
                        gate*=lerp(1.0,0.30+1.05*shelter,_MossShadeBias);
                    }
                    float thresh=1.0-_MossAmount*1.15;
                    float fieldG=field*gate+_MossAmount*0.18;
                    mossMask=smoothstep(thresh,thresh+_MossSoftness,fieldG);
                    // damp band (pass 3): rock just outside the moss
                    // edge - and lightly under the moss - reads darker
                    // and smoother, like soaked stone; 0 = off
                    if(_MossDampBand>0.001){
                        float dampF=smoothstep(thresh-_MossSoftness*2.0,
                                               thresh,fieldG);
                        float damp=saturate(dampF-mossMask)*_MossDampBand;
                        rs.albedo*=1.0-0.38*damp;
                        rs.albedo*=1.0-0.15*mossMask*_MossDampBand;
                        rs.rough=lerp(rs.rough,rs.rough*0.5,damp);
                    }
                    // fuzz only enters multiplied by _MossFuzz
                    float fuzz=0.0;
                    if(_MossFuzz!=0.0)
                        fuzz=vnoise(i.worldPos.xz*90.0+i.worldPos.y*37.0);
                    fixed3 mossCol=lerp(_MossColorA.rgb,_MossColorB.rgb,
                                        fbm(i.worldPos.xz*_MossScale*3.7));
                    mossCol*=0.75+0.5*fuzz*_MossFuzz;
                    rs.albedo=lerp(rs.albedo,mossCol,mossMask);
                    rs.rough=lerp(rs.rough,0.97,mossMask);
                    N=normalize(lerp(N,Nworld,mossMask*0.45));
                }

                // ---- PBR-ish lighting: one directional + SH + probe ----
                float ndl=max(dot(N,sunDir),0.0);
                float3 H=normalize(sunDir+V);
                // exact-zero gates: each term is multiplied by its amount
                float spec=0.0;
                if(_Specular!=0.0)
                    spec=pow(max(dot(N,H),0.0),lerp(90.0,6.0,rs.rough))
                        *_Specular*(1.0-rs.rough*0.75);
                fixed3 ambient=ShadeSH9(float4(N,1));
                fixed3 probe=fixed3(0,0,0);
                if(_ReflectionStrength!=0.0){
                    float3 R=reflect(-V,N);
                    probe=DecodeHDR(UNITY_SAMPLE_TEXCUBE_LOD(
                        unity_SpecCube0,R,rs.rough*6.0),
                        unity_SpecCube0_HDR);
                }
                float fres=pow(1.0-max(dot(N,V),0.0),_FresnelPower);
                fixed3 F0=lerp(fixed3(0.04,0.04,0.04),rs.albedo,effMetallic);
                fixed3 col=rs.albedo*(ambient+sunCol*ndl)*aoFactor*(1.0-effMetallic*0.7)
                    +sunCol*spec*(0.3+fres)
                    +probe*_ReflectionStrength*(F0+fres*(1.0-F0))
                        *(1.0-rs.rough*0.65)*aoFactor;
                fixed4 outCol=fixed4(col,1.0);
                UNITY_APPLY_FOG(i.fogCoord,outCol);
                return outCol;
            }
            ENDCG
        }
    }
    FallBack "Diffuse"
}
