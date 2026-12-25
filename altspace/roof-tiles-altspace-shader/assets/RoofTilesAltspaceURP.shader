// Roof Tiles - AltspaceVR / Unity 6000.3.21f1 / URP 17.4.0
// Creator SDK 4.0.46 (13 Dec 2026), standalone Quest assumed, Forward.
// Port of Quest/RoofTiles (Unity 2022.3 Built-in RP surface shader).
// 45 properties (the VRChat version's 46th, _PerfCheapPatches,
// is absent here), shared ranges/defaults, 19 preset PBR sets, ten
// profiles (slate, clay plain, pantile, double roman, concrete flat,
// spanish barrel, asphalt shingle, cedar shake, standing seam metal,
// thatch); overlapping courses, butt shadow, channel AO, gated POM.
// Fully procedural: NO textures, zero texture memory. Maths and
// constants unchanged; URP includes/HLSL (see README Deviations).
// Editor/Editor scripts: RoofAltspaceShaderGUI.cs (preset dropdown)
// and RoofAltspaceBakeWindow.cs (tileable PBR bake, _BakeMode),
// editor-only; C# does not run in published Altspace worlds.
//
// PROJECTION / GEOMETRY (static roofs; 1 unit = 1 m)
//   Slope-aligned (default, _Projection 0): courses level, run down
//   any pitch, ONE pattern evaluation, no UVs/tangents needed.
//   Triplanar (1): sculpted masses, up to 3 evaluations; a 45-degree
//   roof ghosts under the blend - slope mode avoids that. UV (2):
//   moving objects / ridge-hip cap logs (U around log, V along it,
//   metres, UV Scale X/Y 1). Cone wrap (3): turret-cone duplicate
//   only, courses as level rings. World-anchored modes swim on moving
//   meshes. Keep roofs within ~200 m of origin (hash precision).
//   Relief/POM shading-only: silhouettes do not move.
//
// RENDERING / LIGHTING
//   Opaque, Queue Geometry, Cull Back, ZWrite On explicit. Main
//   directional RECEIVING its shadow (GetMainLight(shadowCoord);
//   hard, one cascade, 1024 on Quest; no _SCREEN variant - Windows
//   screen-space shadows fall back unshadowed) + additional Forward
//   lights (Quest max 4/object, no lamp shadows; Windows Forward+
//   lamps NOT looped, use Forward) + SampleSH ambient (no
//   lightmap/APV sample - stated deviation) + baked reflection
//   probe (GlossyEnvironmentReflection; Type Baked, realtime probes
//   frozen on Quest; Probe Blending/Box Projection on incl.
//   Android). Metallic honoured (zinc/copper seams): diffuse scaled
//   by (1-metallic), F0 tinted by albedo. Occlusion on indirect.
//   ShadowCaster + DepthOnly explicit (replace FallBack "Diffuse");
//   no DepthNormals (Windows SSAO/decals get no normals; Quest has
//   neither). MixFog scene fog. _BakeMode>0 outputs unlit bake
//   channels (1 albedo, 2 normal, 3 height, 4 mask) for the Editor
//   bake window; leave 0 in worlds.
//
// UNITY 6 / URP PERFORMANCE (kept in)
//   All 45 properties in one UnityPerMaterial CBUFFER in Properties
//   order = SRP Batcher compatible (cheaper material binds than
//   Built-in per-material uploads); half4 output; [loop] POM march;
//   reflection-probe atlas/blending/box-projection variants so URP
//   17 selects probes without extra passes; explicit ShadowCaster/
//   DepthOnly instead of a FallBack shader's extra variants;
//   multi_compile_instancing for GPU-instanced repeats. No custom
//   keywords beyond URP's own light/probe/fog variants.
//
// NO GrabPass, NO Scene Color, NO Scene Depth / depth texture read,
// NO opaque texture (OFF on Quest in AltspaceVR; never needed).
// No Stencil block: does not write passthrough stencil bit 128.
// Safe BS/Mobile restriction = other players' avatars/inventory,
// not world materials. Stereo macros in this file, every pass
// (Builder VR-shaders check reads it). Centre camera position, so
// POM/specular agree in both eyes.
//
// COST: zero texture taps. Slope/UV/cone = one shadeProj eval,
// ~87 hash/pixel at defaults where moss lands (wobble 8, layout
// hash reused as per-tile h1, per-tile h2/h3 2, mottling fbm 12,
// grain 4, chips 4, two patch fbm 24, moss 4 only where the moss
// mask is >0, lichen fbm 12, streaks 4, dry fbm 12; vnoise=4,
// fbm=12); ~83 where the moss mask is 0. Triplanar 2-3 axes
// ~174/261 (axes <0.4% skipped). POM gated (steps 0 / faded /
// head-on <0.5mm skips); 8 steps ~9 layout evals ~9 hash (the
// pre-step height is reused, not re-evaluated). Layers at 0
// uniform-gated, never evaluated. Plus probe (skipped where
// roughness is exactly 1) + shadow samples. Invocation counts,
// not frame times; no frame-time gain is claimed.
// OPTIMISATION PASS (17 Dec 2026): output-identical early-outs
// and reuse only - only the selected projection is computed
// (cone atan2 no longer runs on slope/UV/triplanar roofs), the
// layout hash is reused, POM reuses its previous height, moss
// detail noise runs only where moss lands, back-facing lights
// and roughness-1 probe samples are skipped, exact-zero
// per-tile/relief work is skipped. No property, range, default,
// preset or precision changed; no half precision added. No
// _PerfCheapPatches or other Performance toggle exists in this
// Altspace version: the gates are the existing uniform material
// values (POM steps, weathering amounts), not keywords.
// Verification: NOT compiled in Unity 6000.3.21f1, NOT Altspace
// Builder upload-validated, NOT Quest frame-time tested.
Shader "Altspace/RoofTiles"
{
    Properties
    {
        [Header(Preset PBR set - needs Editor folder)]
        [Enum(Custom,0,Terracotta Pantile,1,Welsh Slate,2,Spanish Slate,3,Fibre-Cement Slate,4,Clay Plain Red,5,Staffordshire Blue Plain,6,Norfolk Pantile,7,Double Roman Brown,8,Concrete Flat Grey,9,Concrete Flat Red,10,Spanish Barrel,11,Glazed Green Pantile,12,Asphalt Shingle Charcoal,13,Cedar Shake,14,Zinc Standing Seam,15,Copper Verdigris Seam,16,Thatched,17,Mossy Old Slate,18,Weathered Wet Clay,19)]
        _Preset ("Preset (applies set, then tweak freely)", Float) = 1
        [Header(Profile & size)]
        [Enum(Slate,0,Clay Plain,1,Pantile,2,Double Roman,3,Concrete Flat,4,Spanish Barrel,5,Asphalt Shingle,6,Cedar Shake,7,Standing Seam Metal,8,Thatch,9)] _Profile ("Tile profile", Float) = 2
        _TileWidth ("Cover width (m)", Range(0.05, 0.6)) = 0.25
        _Gauge ("Gauge / exposed row (m)", Range(0.05, 3.0)) = 0.26
        _Stagger ("Course stagger (0–1 of width)", Range(0, 1)) = 0
        _SideGap ("Side gap / keyway (m)", Range(0, 0.03)) = 0.004
        _ButtLift ("Butt lift / overlap step (m)", Range(0, 0.06)) = 0.02
        _ProfileAmp ("Profile curve height (m)", Range(0, 0.09)) = 0.045
        _Rotation ("Projection rotation (deg)", Range(-90, 90)) = 0
        _Seed ("Variation seed", Range(0, 100)) = 7
        [Header(Tile colour)]
        _BaseColor ("Base colour", Color) = (0.3231, 0.0685, 0.0273, 1)
        _VarColor ("Variation colour", Color) = (0.4564, 0.1221, 0.0452, 1)
        _PerTileVariation ("Per-tile variation", Range(0, 1)) = 0.55
        _Mottling ("Within-tile mottling", Range(0, 1)) = 0.45
        _GapColor ("Gap / shadow colour", Color) = (0.0273, 0.0152, 0.0097, 1)
        _ButtShadow ("Butt shadow (course AO)", Range(0, 1)) = 0.65
        [Header(Surface)]
        _Roughness ("Roughness", Range(0, 1)) = 0.85
        _Metallic ("Metallic", Range(0, 1)) = 0
        _Glaze ("Glaze / sheen", Range(0, 1)) = 0
        _Relief ("Relief strength (normal)", Range(0, 2)) = 1
        _Grain ("Surface grain / cleft", Range(0, 1)) = 0.5
        _Chips ("Chips / pitting", Range(0, 1)) = 0.15
        _Wobble ("Tile jitter / handmade wobble", Range(0, 1)) = 0.15
        [Header(Weathering)]
        _Moss ("Moss", Range(0, 1)) = 0.08
        _Lichen ("Lichen", Range(0, 1)) = 0.05
        _Soot ("Soot / grime", Range(0, 1)) = 0.08
        _Efflorescence ("Efflorescence (salt)", Range(0, 1)) = 0
        _Streaks ("Water / rust streaks (down-slope)", Range(0, 1)) = 0.2
        _Wet ("Wet (darken + sheen)", Range(0, 1)) = 0
        _Dry ("Dry / dusty patches", Range(0, 1)) = 0.1
        _PatchScale ("Weathering patch scale", Range(0.2, 3)) = 1
        [Header(Projection)]
        [Enum(Slope-aligned,0,Triplanar,1,UV,2,Cone wrap,3)] _Projection ("Projection", Float) = 0
        _BlendSharpness ("Triplanar blend sharpness", Range(1, 16)) = 6
        _UVScale ("UV scale X (m per UV unit)", Range(0.1, 20)) = 2
        _UVScaleY ("UV scale Y (m per UV unit)", Range(0.1, 20)) = 2
        _AntiRepeat ("Anti-repeat macro variation", Range(0, 1)) = 0.6
        [Header(Cone wrap - turret cone duplicate only)]
        _ConeCenterX ("Cone centre X (m)", Float) = 0
        _ConeCenterZ ("Cone centre Z (m)", Float) = 0
        _ConeRadius ("Cone eave radius (m)", Range(0.05, 10)) = 1
        _ConeBaseY ("Cone eave height Y (m)", Float) = 0
        _ConeSeam ("Cone seam angle (deg)", Range(-180, 180)) = -110
        [Header(Overlap depth — POM (Quest gate))]
        _POMDepth ("POM depth (m)", Range(0, 0.08)) = 0.03
        _POMSteps ("POM steps (0 = off)", Range(0, 24)) = 8
        _POMFadeDistance ("POM fade distance (m)", Range(2, 60)) = 25
        [Header(Bake - used by Editor bake window)]
        [HideInInspector] _BakeMode ("Bake Mode", Float) = 0
    }
    SubShader
    {
        Tags { "RenderType"="Opaque" "Queue"="Geometry" "RenderPipeline"="UniversalPipeline" }
        LOD 300
        Cull Back
        ZWrite On

        Pass
        {
            Name "UniversalForward"
            Tags { "LightMode"="UniversalForward" }
            HLSLPROGRAM
            #pragma vertex vert
            #pragma fragment frag
            #pragma target 3.5
            #pragma multi_compile_instancing
            #pragma multi_compile_fog
            #pragma multi_compile _ _MAIN_LIGHT_SHADOWS _MAIN_LIGHT_SHADOWS_CASCADE
            #pragma multi_compile _ _ADDITIONAL_LIGHTS
            #pragma multi_compile_fragment _ _REFLECTION_PROBE_BLENDING
            #pragma multi_compile_fragment _ _REFLECTION_PROBE_BOX_PROJECTION
            #if UNITY_VERSION >= 60000100
            #pragma multi_compile_fragment _ _REFLECTION_PROBE_ATLAS
            #endif
            #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Core.hlsl"
            #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Lighting.hlsl"

            CBUFFER_START(UnityPerMaterial)
                float _Preset;
                float _Profile;
                float _TileWidth;
                float _Gauge;
                float _Stagger;
                float _SideGap;
                float _ButtLift;
                float _ProfileAmp;
                float _Rotation;
                float _Seed;
                float4 _BaseColor;
                float4 _VarColor;
                float _PerTileVariation;
                float _Mottling;
                float4 _GapColor;
                float _ButtShadow;
                float _Roughness;
                float _Metallic;
                float _Glaze;
                float _Relief;
                float _Grain;
                float _Chips;
                float _Wobble;
                float _Moss;
                float _Lichen;
                float _Soot;
                float _Efflorescence;
                float _Streaks;
                float _Wet;
                float _Dry;
                float _PatchScale;
                float _Projection;
                float _BlendSharpness;
                float _UVScale;
                float _UVScaleY;
                float _AntiRepeat;
                float _ConeCenterX;
                float _ConeCenterZ;
                float _ConeRadius;
                float _ConeBaseY;
                float _ConeSeam;
                float _POMDepth;
                float _POMSteps;
                float _POMFadeDistance;
                float _BakeMode;
            CBUFFER_END

            struct Attributes
            {
                float4 positionOS : POSITION;
                float3 normalOS : NORMAL;
                float2 uv : TEXCOORD0;
                UNITY_VERTEX_INPUT_INSTANCE_ID
            };
            struct Varyings
            {
                float4 positionCS : SV_POSITION;
                float3 positionWS : TEXCOORD0;
                float3 normalWS : TEXCOORD1;
                float2 uv : TEXCOORD2;
                float fogFactor : TEXCOORD3;
                float4 shadowCoord : TEXCOORD4;
                UNITY_VERTEX_INPUT_INSTANCE_ID
                UNITY_VERTEX_OUTPUT_STEREO
            };
            Varyings vert(Attributes input)
            {
                Varyings output;
                UNITY_SETUP_INSTANCE_ID(input);
                UNITY_TRANSFER_INSTANCE_ID(input, output);
                UNITY_INITIALIZE_VERTEX_OUTPUT_STEREO(output);
                output.positionWS = TransformObjectToWorld(input.positionOS.xyz);
                output.positionCS = TransformWorldToHClip(output.positionWS);
                output.normalWS = TransformObjectToWorldNormal(input.normalOS);
                output.uv = input.uv;
                output.fogFactor = ComputeFogFactor(output.positionCS.z);
                output.shadowCoord = TransformWorldToShadowCoord(output.positionWS);
                return output;
            }

float hash21(float2 p){p=frac(p*float2(123.34,456.21));p+=dot(p,p+45.32);return frac(p.x*p.y);}
float vnoise(float2 p){float2 i=floor(p),f=frac(p);f=f*f*(3.0-2.0*f);
 float a=hash21(i),b=hash21(i+float2(1.0,0.0)),c=hash21(i+float2(0.0,1.0)),d=hash21(i+float2(1.0,1.0));
 return lerp(lerp(a,b,f.x),lerp(c,d,f.x),f.y);}
float fbm(float2 p){return vnoise(p)*0.6+vnoise(p*2.13+7.7)*0.28+vnoise(p*4.41+3.1)*0.12;}
float2 rot2cs(float2 p,float2 cs){return float2(cs.x*p.x-cs.y*p.y,cs.y*p.x+cs.x*p.y);}

// Cross-section shape across one tile, 0 = channel/pan low, 1 = roll/seam high.
// One closed-form curve per profile: no textures, no arrays, uniform branch.
float profileShape(float fx,int prof){
 if(prof==0) return 0.22+0.10*sin(fx*3.14159);                    // slate: near flat, slight camber
 if(prof==1) return 0.18+0.55*sin(fx*3.14159);                    // clay plain: cambered
 if(prof==2) return 0.5+0.5*sin((fx-0.25)*6.28318);               // pantile: S-curve roll + pan
 if(prof==3){float d=(fx-0.78)/0.17; return 0.22+0.78*exp(-d*d);} // double roman: flat + roll
 if(prof==4){float d=(fx-0.93)/0.045; return 0.30+0.10*sin(fx*3.14159)-0.22*exp(-d*d);} // concrete flat + interlock groove
 if(prof==5) return pow(max(sin(fx*3.14159),0.0),0.75);           // spanish barrel: half-round
 if(prof==6) return 0.22;                                         // asphalt shingle: flat tab
 if(prof==7) return 0.25+0.30*sin(fx*3.14159);                    // cedar shake: split, slight crown
 if(prof==8){float e=min(fx,1.0-fx)/0.035; return 0.16+0.10*sin(fx*3.14159)+0.84*exp(-e*e);} // standing seam pan + seam
 return 0.45+0.25*sin(fx*3.14159);                                // thatch: soft bundle crown
}

struct Layout{float2 id;float fx;float fy;float shape;float gapM;float height;float h1;};
// p in metres: x across the slope, y up the slope. fy 0 = butt (lower edge),
// fy 1 = top of the exposed gauge, tucked under the butt of the course above.
Layout roofLayout(float2 p){
 Layout L;
 int prof=int(floor(_Profile+0.5));
 float gauge=max(_Gauge,0.01), tw=max(_TileWidth,0.01);
 float row=floor(p.y/gauge);
 float fy=(p.y-row*gauge)/gauge;
 float parity=row-2.0*floor(row*0.5);
 float x=p.x+parity*_Stagger*tw;
 float col=floor(x/tw);
 float fx=(x-col*tw)/tw;
 if(_Projection>2.5){float wrapTiles=max(1.0,floor(6.28318*_ConeRadius/tw+0.5));col=col-wrapTiles*floor(col/wrapTiles);} // cone wrap: tile id repeats around the cone
 L.id=float2(col,row); L.fx=fx;
 float h=hash21(L.id+_Seed*17.31);
 L.h1=h;                                    // reused by shadeProj (was hashed twice)
 L.fy=fy+(h-0.5)*_Wobble*0.06;              // per-tile butt jitter
 L.shape=profileShape(fx,prof);
 float dx=min(fx,1.0-fx)*tw;                 // metres to side edge
 L.gapM=_SideGap>0.0005 ? 1.0-smoothstep(_SideGap*0.5,_SideGap*0.5+0.0035,dx) : 0.0;
 float total=_ProfileAmp+_ButtLift;
 float hh=total>0.0005 ? (L.shape*_ProfileAmp+(1.0-saturate(L.fy))*_ButtLift)/total : L.shape;
 L.height=saturate(hh-L.gapM*0.45);
 return L;
}
float layoutHeight(float2 p){return roofLayout(p).height;}

// Gated parallax occlusion march over the overlap heightfield.
// Caller gates on steps/depth/distance/head-on; steps 0 never reaches here.
float2 pomMarch(float2 p,float2 marchDir,float depth,float steps){
 float layerH=1.0/steps;
 float2 delta=marchDir*depth/steps;
 float2 cur=p; float curLayer=1.0; float curH=layoutHeight(cur);
 float prevH=curH; bool moved=false;
 [loop]
 for(int i=0;i<24;i++){
  if((float)i>=steps)break;
  if(curLayer<=curH)break;
  prevH=curH; moved=true;                   // height at cur+delta, already known
  cur-=delta; curLayer-=layerH; curH=layoutHeight(cur);
 }
 float2 prev=cur+delta;
 float after=curH-curLayer;
 // Reuse prevH when the march moved; only the no-move case (hit at
 // the entry point) still evaluates layoutHeight(prev), as before.
 float beforeH=prevH;
 if(!moved) beforeH=layoutHeight(prev);
 float before=beforeH-(curLayer+layerH);
 float t=after/max(after-before,0.0001);
 return lerp(cur,prev,saturate(t))-p;
}

struct Surf{float3 albedo;float height;float roughness;float metallic;float occlusion;};
// aa: distance fade for fine detail, computed by caller unconditionally so
// skipped triplanar axes never evaluate derivatives under a branch.
// Every optional layer is uniform-gated: amount 0 = noise never evaluated.
Surf shadeProj(float2 p,float3 wp,float upness,float aa){
 int prof=int(floor(_Profile+0.5));
 if(_Wobble>0.001){
  float2 w=float2(vnoise(p*7.0+_Seed),vnoise(p*7.0+31.7+_Seed))-0.5;
  p+=w*_Wobble*0.01;
 }
 Layout L=roofLayout(p);
 float h1=L.h1;
 // Exact-zero early-out: at _PerTileVariation 0 the h2/h3 terms
 // below all multiply by 0 (h3 is still hashed when chips use it).
 float h2=0.0,h3=0.0;
 if(_PerTileVariation!=0.0){
  h2=hash21(L.id+43.7+_Seed*9.13);
  h3=hash21(L.id+91.3+_Seed*3.71);
 }else if(_Chips>0.001){
  h3=hash21(L.id+91.3+_Seed*3.71);
 }
 float3 alb=lerp(_BaseColor.rgb,_VarColor.rgb,h1*_PerTileVariation);
 alb*=0.82+0.36*h2*_PerTileVariation+(1.0-_PerTileVariation)*0.18;
 alb=lerp(alb,alb*float3(1.08,0.94,0.88),(h3-0.5)*_PerTileVariation);
 if(_Mottling>0.001) alb*=1.0+(fbm(p*16.0+h1*40.0)-0.5)*0.55*_Mottling*max(aa,0.25);
 // grain: direction follows the material — cleft/split/straw run down-slope
 if(_Grain>0.001){
  float gr;
  if(prof==9) gr=vnoise(float2(p.x*340.0,p.y*9.0));        // thatch straws
  else if(prof==7) gr=vnoise(float2(p.x*200.0,p.y*7.0));   // shake split grain
  else if(prof==0) gr=vnoise(float2(p.x*170.0,p.y*11.0));  // slate cleft
  else if(prof==8) gr=vnoise(float2(p.x*260.0,p.y*3.0));   // brushed metal
  else gr=vnoise(p*300.0);                               // clay/concrete/asphalt granule
  alb*=1.0+(lerp(0.5,gr,aa)-0.5)*0.38*_Grain;
 }
 // channel AO: pans and grooves sit darker than rolls (curved profiles)
 float chanAO=clamp(_ProfileAmp*13.0,0.0,0.85);
 alb*=lerp(1.0,0.70+0.30*L.shape,chanAO);
 // butt shadow: the course above shades the top of this exposed gauge
 float shadowBand=smoothstep(0.84,1.0,L.fy)*_ButtShadow;
 alb*=1.0-shadowBand*0.55;
 alb*=1.0+(1.0-smoothstep(0.0,0.05,L.fy))*0.07;          // butt edge catch-light
 alb=lerp(alb,_GapColor.rgb,L.gapM*0.92);
 float rough=_Roughness*(1.0-_Glaze*0.75);
 rough=lerp(rough,1.0,L.gapM*0.5);
 float height=L.height;
 if(_Chips>0.001){
  float pit=smoothstep(0.78,0.95,vnoise(p*140.0+h3*30.0))*aa;
  height-=pit*0.30*_Chips; alb*=1.0-pit*0.28*_Chips;
 }
 float patchN=0.5,patchM=0.5;
 if(_AntiRepeat>0.001||_Efflorescence>0.001||_Lichen>0.001)
  patchN=fbm(float2(wp.x+wp.z,wp.y)*0.55*_PatchScale+_Seed);
 if(_Moss>0.001||_Soot>0.001||_Wet>0.001||_Dry>0.001)
  patchM=fbm(float2(wp.z-wp.x,wp.y*1.3)*0.8*_PatchScale+13.1);
 if(_AntiRepeat>0.001) alb*=1.0+(patchN-0.5)*0.36*_AntiRepeat;
 if(_Moss>0.001){
  // moss prefers side gaps, channels, butt lines and up-facing slopes
  float mossM=smoothstep(0.52,0.8,patchM+L.gapM*0.22+(1.0-L.shape)*0.14
              +(1.0-smoothstep(0.0,0.25,L.fy))*0.10+upness*0.10)*_Moss;
  if(mossM>0.0){ // detail noise only where moss actually lands
   float3 mossCol=lerp(float3(0.012,0.03,0.004),float3(0.05,0.10,0.014),lerp(0.5,vnoise(p*120.0),aa));
   alb=lerp(alb,mossCol,mossM*0.88); rough=lerp(rough,1.0,mossM); height+=mossM*0.05;
  }
 }
 if(_Lichen>0.001){
  float lich=smoothstep(0.66,0.8,fbm(p*6.5+patchN*8.0+4.7))*_Lichen;
  alb=lerp(alb,float3(0.32,0.38,0.26),lich*0.75); rough=lerp(rough,1.0,lich*0.6);
 }
 if(_Efflorescence>0.001){
  float salt=smoothstep(0.62,0.85,patchN+L.gapM*0.12)*_Efflorescence;
  alb=lerp(alb,float3(0.65,0.65,0.60),salt*0.7);
 }
 float sootM=_Soot*(0.45+0.55*patchM);
 if(_Streaks>0.001){
  // streaks run down-slope: fast variation across, slow along the fall
  float st=smoothstep(0.55,0.92,vnoise(float2(p.x*9.0,p.y*0.65)))*_Streaks;
  if(_Metallic>0.3) alb=lerp(alb,float3(0.16,0.07,0.03),st*0.55); // rust weep on metal
  else sootM+=st*0.5;
 }
 alb*=1.0-saturate(sootM)*0.72;
 if(_Wet>0.001){
  // wet: darker, more saturated, sheen — channels and gaps wettest
  float wetM=_Wet*saturate(0.55+0.45*patchM+(1.0-L.shape)*0.25+L.gapM*0.2);
  alb=lerp(alb,alb*alb*1.35,wetM*0.8);
  rough*=1.0-wetM*0.55;
 }
 if(_Dry>0.001){
  float dryM=_Dry*smoothstep(0.52,0.85,fbm(float2(wp.x-wp.z,wp.y)*0.7*_PatchScale+31.7));
  alb=lerp(alb,alb*1.28+float3(0.07,0.06,0.045),dryM*0.75);
  rough=lerp(rough,1.0,dryM*0.6);
 }
 Surf s; s.albedo=alb; s.height=height; s.roughness=saturate(rough);
 s.metallic=_Metallic*(1.0-L.gapM);
 s.occlusion=1.0-L.gapM*0.55-shadowBand*0.35;
 return s;
}
float3 perturbNormal(float3 wp,float3 n,float height,float strength){
 float3 dpx=ddx(wp),dpy=ddy(wp);
 float dhx=ddx(height),dhy=ddy(height);
 float3 r1=cross(dpy,n),r2=cross(n,dpx);
 float det=dot(dpx,r1);
 float3 grad=sign(det)*(dhx*r1+dhy*r2);
 return normalize(abs(det)*n-strength*grad);
}

            float3 shadeLight(float3 albedo, float metallic, float3 n,
                              float3 v, float roughness, Light light)
            {
                float ndl = saturate(dot(n, light.direction));
                if (ndl <= 0.0) return float3(0.0, 0.0, 0.0); // back-facing: was atten*0*(...)
                float3 h = normalize(light.direction + v);
                float ndh = saturate(dot(n, h));
                float vdh = saturate(dot(v, h));
                float3 f0 = lerp(float3(0.04, 0.04, 0.04), albedo, metallic);
                float3 fres = f0 + (1.0 - f0) * pow(1.0 - vdh, 5.0);
                float shininess = exp2((1.0 - roughness) * 10.0 + 1.0);
                float3 spec = pow(ndh, shininess) * fres * (1.0 - roughness);
                float3 atten = light.color * light.distanceAttenuation
                             * light.shadowAttenuation;
                return atten * ndl * (albedo * (1.0 - metallic) + spec);
            }

            half4 frag(Varyings input) : SV_Target
            {
                UNITY_SETUP_INSTANCE_ID(input);
                UNITY_SETUP_STEREO_EYE_INDEX_POST_VERTEX(input);
                float3 wp = input.positionWS;
                float3 n = normalize(input.normalWS);
                float3 camVec = GetCameraPositionWS() - wp;
                float camDist = length(camVec);
                float3 viewDir = camVec / max(camDist, 0.0001);
                // Exact-zero rotation: cos(0)=1, sin(0)=0, so rot2cs
                // is the identity and the trig can be skipped.
                float2 rotCS = float2(1.0, 0.0);
                if (_Rotation != 0.0)
                {
                    float rotRad = radians(_Rotation);
                    rotCS = float2(cos(rotRad), sin(rotRad));
                }
                int proj = (int)floor(_Projection + 0.5);

                // Bake modes (Editor window): unlit channels, as original.
                // Checked before any projection maths: bake needs only bp.
                if (_BakeMode > 0.5)
                {
                    float2 bp = float2(input.uv.x * _UVScale,
                                       input.uv.y * _UVScaleY);
                    if (_BakeMode < 1.5)
                    {
                        Surf bs = shadeProj(bp, float3(bp.x, bp.y, 0), 0.6, 1.0);
                        return half4(bs.albedo, 1.0);
                    }
                    else if (_BakeMode < 2.5)
                    {
                        float e = max(_TileWidth, _Gauge) / 256.0;
                        float h0 = layoutHeight(bp);
                        float hx = layoutHeight(bp + float2(e, 0));
                        float hy = layoutHeight(bp + float2(0, e));
                        float str = (_ProfileAmp + _ButtLift) * _Relief * 2.2 / max(e, 0.0001);
                        float3 bn = normalize(float3(-(hx - h0) * str * e,
                                                     -(hy - h0) * str * e, 1.0)) * 0.5 + 0.5;
                        return half4(bn, 1.0);
                    }
                    else if (_BakeMode < 3.5)
                    {
                        return half4(layoutHeight(bp).xxx, 1.0);
                    }
                    else
                    {
                        Surf bs = shadeProj(bp, float3(bp.x, bp.y, 0), 0.6, 1.0);
                        return half4(bs.roughness, bs.metallic, bs.occlusion, 1.0);
                    }
                }

                float pomDepth = _POMDepth * saturate(1.0 - camDist / max(_POMFadeDistance, 0.01));

                // Only the selected projection is computed (uniform
                // branch, no divergence). Before this pass every pixel
                // paid for slope + UV + cone (atan2, sqrt) whichever
                // projection was selected. Values are unchanged.
                // T/B are needed for slope projection and for the POM
                // view direction; UV/cone with POM gated off skip them.
                float3 T = float3(1, 0, 0);
                float3 B = float3(0, 0, 1);
                if (proj <= 1 || (_POMSteps > 0.5 && pomDepth > 0.0004))
                {
                    float3 Traw = cross(float3(0, 1, 0), n);
                    float tl = length(Traw);
                    T = tl > 0.02 ? Traw / tl : float3(1, 0, 0);
                    B = cross(n, T);
                }
                float2 pSlope = float2(0.0, 0.0);
                float2 pomP;
                if (proj == 2)
                {
                    pomP = rot2cs(float2(input.uv.x * _UVScale,
                                         input.uv.y * _UVScaleY), rotCS);
                }
                else if (proj == 3)
                {
                    float2 coneRel = wp.xz - float2(_ConeCenterX, _ConeCenterZ);
                    float coneTheta = atan2(coneRel.y, coneRel.x);
                    float tilesAround = max(1.0, floor(6.28318 * _ConeRadius / max(_TileWidth, 0.01) + 0.5));
                    float coneU = frac((coneTheta - radians(_ConeSeam)) / 6.28318) * tilesAround * _TileWidth;
                    float sinPitch = max(sqrt(max(1.0 - n.y * n.y, 0.0)), 0.2);
                    pomP = float2(coneU, (wp.y - _ConeBaseY) / sinPitch);
                }
                else
                {
                    pSlope = rot2cs(float2(dot(wp, T), dot(wp, B)), rotCS);
                    pomP = pSlope;
                }
                if (_POMSteps > 0.5 && pomDepth > 0.0004)
                {
                    float3 axisU = T, axisV = B;
                    float2 planeP = pomP;
                    if (proj == 1)
                    {
                        float3 an = abs(n);
                        if (an.x >= an.y && an.x >= an.z) { axisU = float3(0,0,1); axisV = float3(0,1,0); }
                        else if (an.y >= an.z)            { axisU = float3(1,0,0); axisV = float3(0,0,-1); }
                        else                              { axisU = float3(1,0,0); axisV = float3(0,1,0); }
                        planeP = rot2cs(float2(dot(wp, axisU), dot(wp, axisV)), rotCS);
                    }
                    float2 viewP = rot2cs(float2(dot(viewDir, axisU), dot(viewDir, axisV)), proj == 3 ? float2(1, 0) : rotCS);
                    float viewN = max(abs(dot(viewDir, n)), 0.18);
                    float2 marchDir = viewP / viewN;
                    if (dot(marchDir, marchDir) * pomDepth * pomDepth > 2.5e-7)
                    {
                        float steps = clamp(floor(_POMSteps + 0.5), 1.0, 24.0);
                        float2 off = pomMarch(planeP, marchDir, pomDepth, steps);
                        if (proj == 1)
                        {
                            float2 offW = rot2cs(off, float2(rotCS.x, -rotCS.y));
                            wp += axisU * offW.x + axisV * offW.y;
                            pSlope = rot2cs(float2(dot(wp, T), dot(wp, B)), rotCS);
                        }
                        else pomP = planeP + off;
                    }
                }

                Surf s;
                if (proj == 1)
                {
                    float3 w = pow(abs(n), _BlendSharpness);
                    w *= step(0.004, w);
                    w /= max(w.x + w.y + w.z, 0.0001);
                    float aaX = saturate(1.0 - length(fwidth(wp.zy)) * 160.0);
                    float aaY = saturate(1.0 - length(fwidth(wp.xz)) * 160.0);
                    float aaZ = saturate(1.0 - length(fwidth(wp.xy)) * 160.0);
                    Surf sx; sx.albedo = 0; sx.height = 0; sx.roughness = 0; sx.metallic = 0; sx.occlusion = 0;
                    Surf sy = sx, sz = sx;
                    if (w.x > 0.0) sx = shadeProj(rot2cs(float2(wp.z * sign(n.x), wp.y), rotCS), wp, 0.0, aaX);
                    if (w.y > 0.0) sy = shadeProj(rot2cs(float2(wp.x, -wp.z * sign(n.y)), rotCS), wp, saturate(n.y), aaY);
                    if (w.z > 0.0) sz = shadeProj(rot2cs(float2(wp.x * sign(n.z), wp.y), rotCS), wp, 0.0, aaZ);
                    s.albedo = sx.albedo * w.x + sy.albedo * w.y + sz.albedo * w.z;
                    s.height = sx.height * w.x + sy.height * w.y + sz.height * w.z;
                    s.roughness = sx.roughness * w.x + sy.roughness * w.y + sz.roughness * w.z;
                    s.metallic = sx.metallic * w.x + sy.metallic * w.y + sz.metallic * w.z;
                    s.occlusion = sx.occlusion * w.x + sy.occlusion * w.y + sz.occlusion * w.z;
                }
                else
                {
                    float aa = saturate(1.0 - length(fwidth(pomP)) * 160.0);
                    s = shadeProj(pomP, wp, saturate(n.y), aa);
                }

                float strength = (_ProfileAmp + _ButtLift) * _Relief * 2.2;
                // Exact-zero relief: perturbNormal reduces to n.
                float3 pn = n;
                if (strength != 0.0)
                    pn = perturbNormal(input.positionWS, n, s.height, strength);

                float3 col = s.albedo * (1.0 - s.metallic) * SampleSH(pn) * s.occlusion;
                Light mainLight = GetMainLight(input.shadowCoord);
                if (length(mainLight.direction) > 0.0001)
                    col += shadeLight(s.albedo, s.metallic, pn, viewDir,
                                      s.roughness, mainLight);
                #if defined(_ADDITIONAL_LIGHTS)
                uint pixelLightCount = GetAdditionalLightsCount();
                for (uint lightIndex = 0; lightIndex < pixelLightCount; lightIndex++)
                {
                    Light additionalLight = GetAdditionalLight(
                        lightIndex, input.positionWS, half4(1, 1, 1, 1));
                    col += shadeLight(s.albedo, s.metallic, pn, viewDir,
                                      s.roughness, additionalLight);
                }
                #endif
                // envWeight carries a (1-roughness) factor, so at
                // roughness exactly 1 the probe sample contributed
                // probeCol*0; skip the sample there (e.g. full moss).
                if (s.roughness < 1.0)
                {
                    float3 reflDir = reflect(-viewDir, pn);
                    float3 probeCol = GlossyEnvironmentReflection(
                        reflDir, input.positionWS, s.roughness, s.occlusion);
                    float fresEnv = 0.04 + 0.96 * pow(
                        1.0 - saturate(dot(pn, viewDir)), 5.0);
                    float3 envWeight = lerp(float3(fresEnv, fresEnv, fresEnv),
                                            s.albedo, s.metallic)
                                     * (1.0 - s.roughness);
                    col += probeCol * envWeight;
                }

                col = MixFog(col, input.fogFactor);
                return half4(col, 1.0);
            }
            ENDHLSL
        }

        Pass
        {
            Name "ShadowCaster"
            Tags { "LightMode"="ShadowCaster" }
            ZWrite On
            ZTest LEqual
            ColorMask 0
            Cull Back
            HLSLPROGRAM
            #pragma vertex vert
            #pragma fragment frag
            #pragma target 3.5
            #pragma multi_compile_instancing
            #pragma multi_compile_vertex _ _CASTING_PUNCTUAL_LIGHT_SHADOW
            #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Core.hlsl"
            #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Shadows.hlsl"
            struct Attributes
            {
                float4 positionOS : POSITION;
                float3 normalOS : NORMAL;
                UNITY_VERTEX_INPUT_INSTANCE_ID
            };
            struct Varyings
            {
                float4 positionCS : SV_POSITION;
                UNITY_VERTEX_INPUT_INSTANCE_ID
                UNITY_VERTEX_OUTPUT_STEREO
            };
            Varyings vert(Attributes input)
            {
                Varyings output;
                UNITY_SETUP_INSTANCE_ID(input);
                UNITY_TRANSFER_INSTANCE_ID(input, output);
                UNITY_INITIALIZE_VERTEX_OUTPUT_STEREO(output);
                float3 positionWS = TransformObjectToWorld(input.positionOS.xyz);
                float3 normalWS = TransformObjectToWorldNormal(input.normalOS);
                output.positionCS = GetShadowPositionHClip(positionWS, normalWS);
                return output;
            }
            half4 frag(Varyings input) : SV_Target
            {
                UNITY_SETUP_INSTANCE_ID(input);
                UNITY_SETUP_STEREO_EYE_INDEX_POST_VERTEX(input);
                return 0;
            }
            ENDHLSL
        }

        Pass
        {
            Name "DepthOnly"
            Tags { "LightMode"="DepthOnly" }
            ZWrite On
            ColorMask R
            Cull Back
            HLSLPROGRAM
            #pragma vertex vert
            #pragma fragment frag
            #pragma target 3.5
            #pragma multi_compile_instancing
            #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Core.hlsl"
            struct Attributes
            {
                float4 positionOS : POSITION;
                UNITY_VERTEX_INPUT_INSTANCE_ID
            };
            struct Varyings
            {
                float4 positionCS : SV_POSITION;
                UNITY_VERTEX_INPUT_INSTANCE_ID
                UNITY_VERTEX_OUTPUT_STEREO
            };
            Varyings vert(Attributes input)
            {
                Varyings output;
                UNITY_SETUP_INSTANCE_ID(input);
                UNITY_TRANSFER_INSTANCE_ID(input, output);
                UNITY_INITIALIZE_VERTEX_OUTPUT_STEREO(output);
                output.positionCS = TransformObjectToHClip(input.positionOS.xyz);
                return output;
            }
            half4 frag(Varyings input) : SV_Target
            {
                UNITY_SETUP_INSTANCE_ID(input);
                UNITY_SETUP_STEREO_EYE_INDEX_POST_VERTEX(input);
                return 0;
            }
            ENDHLSL
        }
    }
    CustomEditor "RoofAltspaceShaderGUI"
    FallBack Off
}
