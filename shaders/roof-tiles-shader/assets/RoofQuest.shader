// RoofQuest.shader — Quest/Unity 2022.3 Built-in RP procedural roof tiles.
// Ten profiles (slate, clay plain, pantile, double roman, concrete flat,
// spanish barrel, asphalt shingle, cedar shake, standing seam metal,
// thatch), overlapping courses with butt shadow, channel AO and gated
// parallax occlusion mapping. Fully procedural: NO textures, so all preset
// PBR sets together cost zero texture memory. Default projection is
// slope-aligned (courses level, run down any pitch, one pattern evaluation);
// triplanar, UV and cone-wrap routes included. Cone wrap is for turret
// cones only: courses wrap around the cone side as level rings (slope
// projection cannot do that -- its across-coordinate is not arc length,
// so tiles bunch and mirror). Ridge/hip cap logs use the UV route
// (U around the log, V along it, metres, UV Scale 1). NOT URP/HDRP.
// Quest standalone audit: target 3.0 (ES3.0-safe), no custom keywords or
// multi_compile (profile/projection/preset are float uniforms, no variant
// explosion), no dynamic array indexing, optional weathering layers
// uniform-gated, triplanar axes under 0.4% skipped, POM gated by steps,
// distance fade and head-on skip. Unity compile and Quest frame time are
// NOT verified — check the Console on import and profile in headset.
// Performance pass: exact-zero/early-out/reuse only at defaults (cone
// atan2, rotation sin/cos and camera maths gated to the routes that use
// them, layout hash and POM previous height reused, world-only patch
// fields shared across triplanar axes, relief 0 skips the derivative
// normal). _PerfCheapPatches is the one opt-in, default OFF, that
// changes the look: one patch fbm instead of up to four. No half
// precision added, no existing toggle keyword-converted.
Shader "Quest/RoofTiles"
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
        [Header(Performance - opt-in, changes look)]
        [Toggle] _PerfCheapPatches ("Cheap patch fields (1 fbm, look changes)", Float) = 0
        [Header(Bake - used by Editor bake window)]
        [HideInInspector] _BakeMode ("Bake Mode", Float) = 0
    }
    SubShader
    {
        Tags { "RenderType" = "Opaque" }
        LOD 300
        CGPROGRAM
        // No fullforwardshadows: directional shadows received in base pass,
        // casts via ShadowCaster; point/spot shadow variants are dead
        // weight on Quest standalone.
        #pragma surface surf Standard vertex:vert
        // Target 3.0, not 3.5: derivatives + dynamic loop are ES3.0-safe;
        // 3.5 can demand ES3.1 and silently fall back to Diffuse.
        #pragma target 3.0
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
        float _PerfCheapPatches;
        float _BakeMode;
        struct Input
        {
            float3 worldPos;
            float3 worldNormal;
            float2 uv_MainTex;
            INTERNAL_DATA
        };
        // Tangent = across-slope contour in WORLD space, so meshes need
        // no tangents and the tangent-space normal lines up with the
        // pattern axes surf() uses (T = cross(up, worldNormal)). Build
        // the desired world tangent, then transform it back to object
        // space: Unity transforms it forward again, so the frame surf()
        // assumes is the frame Unity reconstructs o.Normal in, even on
        // rotated/scaled objects. (Building it from the object-space
        // normal instead rotated the relief on pitched objects, unlike
        // the web preview's world-space perturbNormal.)
        void vert(inout appdata_full v, out Input o)
        {
            UNITY_INITIALIZE_OUTPUT(Input, o);
            float3 n = UnityObjectToWorldNormal(v.normal);
            float3 t = cross(float3(0, 1, 0), n);
            float tl = length(t);
            float3 tWorld = tl > 0.02 ? t / tl : float3(1, 0, 0);
            v.tangent = float4(mul((float3x3)unity_WorldToObject, tWorld),
                               unity_WorldTransformParams.w);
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

struct Layout{float2 id;float fx;float fy;float shape;float gapM;float height;float hash;};
// p in metres: x across the slope, y up the slope. fy 0 = butt (lower edge),
// fy 1 = top of the exposed gauge, tucked under the butt of the course above.
Layout roofLayout(float2 p){
 Layout L;
 int prof=int(floor(_Profile+0.5));
 float gauge=max(_Gauge,0.01), tw=max(_TileWidth,0.01);
 float row=floor(p.y/gauge);
 float fy=(p.y-row*gauge)/gauge;
 float x=p.x;
 if(_Stagger!=0.0){float parity=row-2.0*floor(row*0.5);x+=parity*_Stagger*tw;} // stagger 0: parity term is exactly 0
 float col=floor(x/tw);
 float fx=(x-col*tw)/tw;
 if(_Projection>2.5){float wrapTiles=max(1.0,floor(6.28318*_ConeRadius/tw+0.5));col=col-wrapTiles*floor(col/wrapTiles);} // cone wrap: tile id repeats around the cone
 L.id=float2(col,row); L.fx=fx;
 float h=hash21(L.id+_Seed*17.31);
 L.hash=h;                                  // shadeProj reuses this hash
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
 float2 prev=cur+delta; float prevH=0.0; bool stepped=false;
 for(int i=0;i<24;i++){
  if((float)i>=steps)break;
  if(curLayer<=curH)break;
  prev=cur; prevH=curH; stepped=true;   // reuse: no final re-evaluation
  cur-=delta; curLayer-=layerH; curH=layoutHeight(cur);
 }
 float after=curH-curLayer;
 float beforeH=prevH; if(!stepped) beforeH=layoutHeight(prev);
 float before=beforeH-(curLayer+layerH);
 float t=after/max(after-before,0.0001);
 return lerp(cur,prev,saturate(t))-p;
}

struct Surf{float3 albedo;float height;float roughness;float metallic;float occlusion;};
// World-position-only patch fields: identical for every triplanar axis,
// so surf() computes them once and shares them (exact reuse). Cheap
// mode (opt-in, default off) collapses them to ONE fbm: patchM and the
// dry field follow patchN, and lichen (in shadeProj) follows patchN
// too — patches correlate and the look changes.
struct PatchFields{float n;float m;float dry;};
PatchFields computePatchFields(float3 wp){
 PatchFields pf; pf.n=0.5; pf.m=0.5; pf.dry=0.5;
 bool needN=_AntiRepeat>0.001||_Efflorescence>0.001||_Lichen>0.001;
 bool needM=_Moss>0.001||_Soot>0.001||_Wet>0.001||_Dry>0.001;
 if(_PerfCheapPatches>0.5){
  if(needN||needM) pf.n=fbm(float2(wp.x+wp.z,wp.y)*0.55*_PatchScale+_Seed);
  pf.m=pf.n; pf.dry=pf.n;
 }else{
  if(needN) pf.n=fbm(float2(wp.x+wp.z,wp.y)*0.55*_PatchScale+_Seed);
  if(needM) pf.m=fbm(float2(wp.z-wp.x,wp.y*1.3)*0.8*_PatchScale+13.1);
  if(_Dry>0.001) pf.dry=fbm(float2(wp.x-wp.z,wp.y)*0.7*_PatchScale+31.7);
 }
 return pf;
}
// aa: distance fade for fine detail, computed by caller unconditionally so
// skipped triplanar axes never evaluate derivatives under a branch.
// Every optional layer is uniform-gated: amount 0 = noise never evaluated.
Surf shadeProj(float2 p,float3 wp,float upness,float aa,PatchFields pf){
 int prof=int(floor(_Profile+0.5));
 if(_Wobble>0.001){
  float2 w=float2(vnoise(p*7.0+_Seed),vnoise(p*7.0+31.7+_Seed))-0.5;
  p+=w*_Wobble*0.01;
 }
 Layout L=roofLayout(p);
 float h1=L.hash; // same hash roofLayout already computed
 float h2=hash21(L.id+43.7+_Seed*9.13);
 float h3=hash21(L.id+91.3+_Seed*3.71);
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
 float patchN=pf.n,patchM=pf.m; // shared fields, see computePatchFields
 if(_AntiRepeat>0.001) alb*=1.0+(patchN-0.5)*0.36*_AntiRepeat;
 if(_Moss>0.001){
  // moss prefers side gaps, channels, butt lines and up-facing slopes
  float mossM=smoothstep(0.52,0.8,patchM+L.gapM*0.22+(1.0-L.shape)*0.14
              +(1.0-smoothstep(0.0,0.25,L.fy))*0.10+upness*0.10)*_Moss;
  float3 mossCol=lerp(float3(0.012,0.03,0.004),float3(0.05,0.10,0.014),lerp(0.5,vnoise(p*120.0),aa));
  alb=lerp(alb,mossCol,mossM*0.88); rough=lerp(rough,1.0,mossM); height+=mossM*0.05;
 }
 if(_Lichen>0.001){
  float lichField=patchN; // cheap mode: lichen follows the one field
  if(_PerfCheapPatches<=0.5) lichField=fbm(p*6.5+patchN*8.0+4.7);
  float lich=smoothstep(0.66,0.8,lichField)*_Lichen;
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
  float dryM=_Dry*smoothstep(0.52,0.85,pf.dry);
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


        void surf(Input IN, inout SurfaceOutputStandard o)
        {
            // Bake modes (Editor window): output unlit via Emission.
            // 1 albedo, 2 tangent normal, 3 height, 4 mask (rough, metal, AO).
            // Checked first: editor bake never pays for the runtime
            // slope/cone/camera frame maths below.
            if (_BakeMode > 0.5)
            {
                float2 bp = float2(IN.uv_MainTex.x * _UVScale,
                                   IN.uv_MainTex.y * _UVScaleY);
                o.Albedo = 0; o.Metallic = 0; o.Smoothness = 0;
                o.Normal = float3(0, 0, 1); o.Occlusion = 1; o.Alpha = 1;
                if (_BakeMode < 1.5)
                {
                    Surf bs = shadeProj(bp, float3(bp.x, bp.y, 0), 0.6, 1.0,
                                        computePatchFields(float3(bp.x, bp.y, 0)));
                    o.Emission = bs.albedo;
                }
                else if (_BakeMode < 2.5)
                {
                    float e = max(_TileWidth, _Gauge) / 256.0;
                    float h0 = layoutHeight(bp);
                    float hx = layoutHeight(bp + float2(e, 0));
                    float hy = layoutHeight(bp + float2(0, e));
                    float str = (_ProfileAmp + _ButtLift) * _Relief * 2.2 / max(e, 0.0001);
                    o.Emission = normalize(float3(-(hx - h0) * str * e,
                                                  -(hy - h0) * str * e, 1.0)) * 0.5 + 0.5;
                }
                else if (_BakeMode < 3.5)
                {
                    o.Emission = layoutHeight(bp);
                }
                else
                {
                    Surf bs = shadeProj(bp, float3(bp.x, bp.y, 0), 0.6, 1.0,
                                        computePatchFields(float3(bp.x, bp.y, 0)));
                    o.Emission = float3(bs.roughness, bs.metallic, bs.occlusion);
                }
                return;
            }

            float3 wp = IN.worldPos;
            float3 n = normalize(IN.worldNormal);
            int proj = (int)floor(_Projection + 0.5);
            // Rotation sin/cos only where rotation applies and is non-zero:
            // at exactly 0 degrees (and in cone wrap, which ignores
            // rotation) the identity pair is exact.
            float2 rotCS = float2(1, 0);
            if (proj != 3 && _Rotation != 0.0)
            {
                float rotRad = radians(_Rotation);
                rotCS = float2(cos(rotRad), sin(rotRad));
            }

            // Slope-aligned frame: T across the slope (horizontal contour),
            // B up the slope. Derived from world up + normal, so courses
            // stay level and run down any pitch with ONE pattern evaluation.
            float3 Traw = cross(float3(0, 1, 0), n);
            float tl = length(Traw);
            float3 T = tl > 0.02 ? Traw / tl : float3(1, 0, 0);
            float3 B = cross(n, T);

            // Only the selected route's pattern coordinate is computed:
            // cone atan2/sqrt/divisions run for cone wrap only, never on
            // the slope/UV/triplanar defaults. Triplanar needs no pomP
            // (its POM march builds the dominant-plane coordinate).
            float2 pomP = float2(0, 0);
            if (proj != 1 && proj != 2 && proj != 3)
            {
                pomP = rot2cs(float2(dot(wp, T), dot(wp, B)), rotCS);
            }
            else if (proj == 2)
            {
                pomP = rot2cs(float2(IN.uv_MainTex.x * _UVScale,
                                     IN.uv_MainTex.y * _UVScaleY), rotCS);
            }
            else if (proj == 3)
            {
                // Cone wrap (turret cone duplicate only): across = angle
                // around the cone axis scaled to a whole number of tiles at
                // the eave (joints up-slope, tiles wedge to the point, no
                // seam mismatch); up = slant distance from the eave, so
                // courses are level rings around the cone side.
                float2 coneRel = wp.xz - float2(_ConeCenterX, _ConeCenterZ);
                float coneTheta = atan2(coneRel.y, coneRel.x);
                float tilesAround = max(1.0, floor(6.28318 * _ConeRadius / max(_TileWidth, 0.01) + 0.5));
                float coneU = frac((coneTheta - radians(_ConeSeam)) / 6.28318) * tilesAround * _TileWidth;
                float sinPitch = max(sqrt(max(1.0 - n.y * n.y, 0.0)), 0.2);
                pomP = float2(coneU, (wp.y - _ConeBaseY) / sinPitch);
            }

            // --- POM over the overlap heightfield, gated for Quest ---
            // steps 0 / depth 0 skips even the camera maths; depth faded
            // out skips the march (uniform branch); near head-on views
            // whose max offset is under 0.5 mm skip it per fragment.
            // Slope/UV/cone march in pattern space; triplanar marches the
            // dominant plane and offsets world position.
            if (_POMSteps > 0.5 && _POMDepth > 0.0)
            {
                float3 camVec = _WorldSpaceCameraPos - wp;
                float camDist = length(camVec);
                float pomDepth = _POMDepth * saturate(1.0 - camDist / max(_POMFadeDistance, 0.01));
                if (pomDepth > 0.0004)
                {
                    float3 viewDir = camVec / max(camDist, 0.0001);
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
                        }
                        else pomP = planeP + off;
                    }
                }
            }

            // Patch fields depend on world position only: compute once,
            // share across triplanar axes (exact reuse, see above).
            PatchFields pf = computePatchFields(wp);
            Surf s;
            if (proj == 1)
            {
                // Triplanar: for sculpted masses. Note a 45-degree roof
                // blends two projections equally here — slope mode avoids
                // that ghosting and costs one evaluation instead of three.
                float3 w = pow(abs(n), _BlendSharpness);
                w *= step(0.004, w);
                w /= max(w.x + w.y + w.z, 0.0001);
                float aaX = saturate(1.0 - length(fwidth(wp.zy)) * 160.0);
                float aaY = saturate(1.0 - length(fwidth(wp.xz)) * 160.0);
                float aaZ = saturate(1.0 - length(fwidth(wp.xy)) * 160.0);
                Surf sx; sx.albedo = 0; sx.height = 0; sx.roughness = 0; sx.metallic = 0; sx.occlusion = 0;
                Surf sy = sx, sz = sx;
                if (w.x > 0.0) sx = shadeProj(rot2cs(float2(wp.z * sign(n.x), wp.y), rotCS), wp, 0.0, aaX, pf);
                if (w.y > 0.0) sy = shadeProj(rot2cs(float2(wp.x, -wp.z * sign(n.y)), rotCS), wp, saturate(n.y), aaY, pf);
                if (w.z > 0.0) sz = shadeProj(rot2cs(float2(wp.x * sign(n.z), wp.y), rotCS), wp, 0.0, aaZ, pf);
                s.albedo = sx.albedo * w.x + sy.albedo * w.y + sz.albedo * w.z;
                s.height = sx.height * w.x + sy.height * w.y + sz.height * w.z;
                s.roughness = sx.roughness * w.x + sy.roughness * w.y + sz.roughness * w.z;
                s.metallic = sx.metallic * w.x + sy.metallic * w.y + sz.metallic * w.z;
                s.occlusion = sx.occlusion * w.x + sy.occlusion * w.y + sz.occlusion * w.z;
            }
            else
            {
                float aa = saturate(1.0 - length(fwidth(pomP)) * 160.0);
                s = shadeProj(pomP, wp, saturate(n.y), aa, pf);
            }

            float strength = (_ProfileAmp + _ButtLift) * _Relief * 2.2;
            if (strength == 0.0)
            {
                // Relief exactly off: flat tangent normal, no derivative
                // perturb work (and no normalize(0) at degenerate pixels).
                o.Normal = float3(0, 0, 1);
            }
            else
            {
                float3 pn = perturbNormal(IN.worldPos, n, s.height, strength);
                o.Normal = normalize(float3(dot(pn, T), dot(pn, B), dot(pn, n)));
            }
            o.Albedo = s.albedo;
            o.Metallic = s.metallic;
            o.Smoothness = 1.0 - s.roughness;
            o.Occlusion = s.occlusion;
            o.Alpha = 1.0;
        }

        ENDCG
    }
    CustomEditor "RoofShaderGUI"
    FallBack "Diffuse"
}
