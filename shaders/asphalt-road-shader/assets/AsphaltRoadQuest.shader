// AsphaltRoadQuest.shader - Quest/AsphaltRoad
// Procedural asphalt / tarmac smart material for standalone Quest
// VRChat worlds. Unity 2022.3.22f1, Built-in Render Pipeline (BIRP -
// NOT drop-in URP), VRChat Worlds SDK 3.10.6. No textures.
//
// What it is: bitumen binder with crisp aggregate stones (no
// cellular pattern), layered branching fissure cracks a few
// millimetres wide (ridged-noise contours, no Voronoi), tyre-polished
// lanes, oil stains, dirt, sun fade, gutter channel, painted road
// markings (centre dashes / edges / double yellow / car-park bays /
// zebra / runway / cycle lane) and a wet sheen. Full PBR response:
// albedo + roughness from the procedure, derivative normal relief,
// GGX specular, reflection-probe and lightmap/SH ambient.
//
// Drag-and-drop: default Projection is World XZ, so it needs no UVs -
// drag the material onto the road mesh, set Road Width / Centre /
// Angle to your road, pick a preset in the Inspector. UV and
// Triplanar projections are there when you want them.
//
// Drain holes: Cut Drain Holes alpha-clips rectangular holes (with
// repeat along the road) so a drain grid mesh can sit in the hole.
// Hole Width/Length are real metres (default 0.45 x 0.60 m gully):
// measure your grid mesh and set them to match. The hole is visual
// only - colliders are unchanged, so put the grid
// mesh + its collider in the hole. On in the Wet City Street and
// Back Alley presets, off in the others; gated, so a solid road
// pays nothing for it.
//
// Rain puddles: Wet Sheen is damp darkening only - the asphalt
// stays matte (roughness floored at 0.62, wet target 0.70) and
// never mirrors. For
// standing puddles and ripples use the separate Quest/RainFloor
// overlay plane 0.01-0.02 m above this road (use +0.015 m); that
// shader already sets Offset -1,-1. See the web page, Part 4.
//
// Anti-repeat: two-scale domain warp + macro patch variation (tone,
// aggregate density, stone warmth, roughness). Grain layers are NOT
// rotated against each other - that interfered as a crosshatch.
// Tyre wear wanders and segments along the road; with car-park bay
// markings it becomes patchy aisle turning scuff + per-bay mouth
// polish, never constant one-way streaks.
//
// Spotlights and the reflection probe: a baked probe is a cubemap
// snapshot from the probe position - it captures emissive lamp
// fixtures and the static scene, not the light itself (a light has
// no visible geometry). The glint a realtime spotlight throws on
// this road / the puddle overlay is direct GGX specular in the
// ForwardAdd pass, not the probe. Bake the probe 1-1.5 m above the
// road, box bounds over the stretch, rebake after moving fixtures.
//
// Cost: opaque, one ForwardBase pass (+ ForwardAdd only where extra
// realtime lights touch it - that pass re-evaluates the whole surface
// per light, so bake lighting and keep realtime lights few - plus
// ShadowCaster). Features are UNIFORM-gated: amount 0 = branch not
// executed, but the code is still in the one compiled program. There
// are NO feature keywords (10 features as keywords = up to 1024
// variants); the only multi_compile lines are Unity's built-in
// lighting/fog/instancing sets. To get unticked code out of the
// program entirely, slim-export a finished material
// (Editor/AsphaltRoadSlimExport.cs): tick-boxes choose the features,
// ASPHALT_SLIM_NO_* defines exclude the rest at compile time. Or bake
// one road stretch to PBR textures (Editor/AsphaltRoadBakeWindow.cs).
//
// Optimisation pass (2026-12-17): exact-zero early-outs and reuse
// only - crack segments with zero presence, paint wear where there
// is no paint, the dash pattern only for dash marking types,
// aggregate speckle/mid-scale layers where their detail fade is
// exactly 0, wear/gutter/markings where markFade is exactly 0
// (side faces), zero-weight triplanar samples, zero-strength
// relief, and specular/probe/ForwardAdd work whose factor is
// exactly 0. No property, range, default or preset changed, no
// half precision added, and the default look is unchanged by
// construction. No frame-time gain is claimed: Unity compile and
// Quest frame time remain unverified until tested in headset.
Shader "Quest/AsphaltRoad"
{
    Properties
    {
        [Enum(None,0,Centre dashes,1,Edge lines,2,Centre + edges,3,Double yellow,4,Car-park bays,5,Zebra crossing,6,Runway,7,Cycle lane,8)] _MarkingType ("Marking Type", Float) = 4
        _MarkingColor ("Marking Colour", Color) = (0.910, 0.902, 0.875, 1)
        _MarkingColor2 ("Marking Colour 2", Color) = (0.949, 0.761, 0.188, 1)
        _MarkingWear ("Marking Wear", Range(0, 1)) = 0.3
        _MarkingWidth ("Marking Width Scale", Range(0.4, 2.5)) = 1
        _RoadWidth ("Road Width (m)", Range(2, 20)) = 7.3
        _RoadCentre ("Road Centre X (m)", Range(-20, 20)) = 0
        _RoadAngle ("Road Angle (deg)", Range(-180, 180)) = 0
        _BaseColor ("Base Colour (bitumen)", Color) = (0.125, 0.133, 0.153, 1)
        _StoneColor ("Stone Colour (aggregate)", Color) = (0.361, 0.376, 0.400, 1)
        _AggregateAmount ("Aggregate Amount", Range(0, 1)) = 0.38
        _AggregateScale ("Aggregate Grain Scale (per m)", Range(20, 180)) = 85
        _CrackAmount ("Hairline Cracks", Range(0, 1)) = 0.12
        _CrackScale ("Crack Density (per m)", Range(0.4, 4)) = 1.6
        _GutterWidth ("Gutter Width", Range(0, 0.2)) = 0.07
        _ReliefStrength ("Relief Strength", Range(0, 2)) = 0.55
        _Roughness ("Roughness (matte floor 0.62)", Range(0.62, 1)) = 0.8
        _Seed ("Seed", Range(0, 50)) = 11
        _TyreWear ("Tyre Wear", Range(0, 1)) = 0.5
        _Dirt ("Dirt & Grit", Range(0, 1)) = 0.3
        _OilStains ("Oil Stains", Range(0, 1)) = 0.35
        _SunFade ("Sun Fade", Range(0, 1)) = 0.1
        _Wetness ("Wet Sheen", Range(0, 1)) = 0.85
        [Enum(Off — solid road,0,On — cut holes for grids,1)] _HoleOn ("Cut Drain Holes", Float) = 1
        _HoleAcross ("Hole Across", Range(0.02, 0.98)) = 0.93
        _HoleAlong ("Hole Along (m)", Range(-20, 20)) = 2
        _HoleWidth ("Hole Width (m)", Range(0.15, 1.5)) = 0.45
        _HoleLength ("Hole Length (m)", Range(0.15, 2)) = 0.6
        _HoleRepeat ("Hole Repeat (m)", Range(0, 30)) = 8
        [Enum(UV,0,World XZ (drag-and-drop),1,Triplanar,2)] _Projection ("Projection", Float) = 1
        _UVScale ("UV Scale (m)", Range(1, 40)) = 8
        _TriplanarSharpness ("Triplanar Sharpness", Range(1, 16)) = 6
        [Enum(UnityEngine.Rendering.CullMode)] _Cull ("Cull (Back = one-sided)", Float) = 2
        [HideInInspector] _BakeMode ("Bake Mode", Float) = 0
        [HideInInspector] _BakeMetres ("Bake Metres Across", Float) = 8
    }
    SubShader
    {
        Tags { "RenderType" = "Opaque" "Queue" = "Geometry" }
        LOD 200
        Cull [_Cull]

        CGINCLUDE
        #include "UnityCG.cginc"
        #include "Lighting.cginc"
        #include "AutoLight.cginc"

        float4 _BaseColor, _StoneColor, _MarkingColor, _MarkingColor2;
        float _MarkingType, _MarkingWear, _MarkingWidth;
        float _RoadWidth, _RoadCentre, _RoadAngle;
        float _AggregateAmount, _AggregateScale, _CrackAmount, _CrackScale;
        float _GutterWidth, _ReliefStrength;
        float _Roughness, _Seed, _TyreWear, _Dirt, _OilStains, _SunFade;
        float _Wetness, _HoleOn, _HoleAcross, _HoleAlong, _HoleWidth;
        float _HoleLength, _HoleRepeat, _Projection, _UVScale;
        float _TriplanarSharpness, _BakeMode, _BakeMetres;

        // Shared surface maths (same code as the web preview).
        #define vec2 float2
        #define vec3 float3
        #define vec4 float4
        #define fract frac
        #define mix lerp
        #define mod fmod
        #ifdef ASPHALT_SLIM_MARKING
        #define uMarkType ASPHALT_SLIM_MARKING
        #else
        #define uMarkType _MarkingType
        #endif
        #ifdef ASPHALT_SLIM_PROJECTION
        #define uProjection ASPHALT_SLIM_PROJECTION
        #else
        #define uProjection _Projection
        #endif
        #ifdef ASPHALT_SLIM_HOLE
        #define uHoleOn ASPHALT_SLIM_HOLE
        #else
        #define uHoleOn _HoleOn
        #endif
        #define uBase _BaseColor.rgb
        #define uStone _StoneColor.rgb
        #define uMark _MarkingColor.rgb
        #define uMark2 _MarkingColor2.rgb
        #define uMarkWear _MarkingWear
        #define uMarkWidth _MarkingWidth
        #define uRoadWidth _RoadWidth
        #define uAggAmt _AggregateAmount
        #define uAggScale _AggregateScale
        #define uCrackAmt _CrackAmount
        #define uCrackScale _CrackScale
        #define uGutter _GutterWidth
        #define uRough _Roughness
        #define uSeed _Seed
        #define uWear _TyreWear
        #define uDirt _Dirt
        #define uOil _OilStains
        #define uFade _SunFade
        #define uWet _Wetness
        #define uHoleAcross _HoleAcross
        #define uHoleAlong _HoleAlong
        #define uHoleW _HoleWidth
        #define uHoleL _HoleLength
        #define uHoleRepeat _HoleRepeat

// ---- Shared procedural asphalt surface (web preview + Unity) ----
// p  = surface position in metres on the sampled plane
// r  = road space: r.x across the road 0..1, r.y along it in metres
// fw = pixel footprint in metres (anti-shimmer)
// Returns vec4(albedo, roughness); height in metres-ish units via out.
float hash21(vec2 p){ p=fract(p*vec2(234.34,435.345)); p+=dot(p,p+34.23); return fract(p.x*p.y); }
float vnoise(vec2 p){ vec2 i=floor(p), f=fract(p); f=f*f*(3.0-2.0*f);
  float a=hash21(i), b=hash21(i+vec2(1,0)), c=hash21(i+vec2(0,1)), d=hash21(i+vec2(1,1));
  return mix(mix(a,b,f.x),mix(c,d,f.x),f.y); }
// Two-octave fbm, deliberately NOT rotated. Rotating every octave and
// every grain layer at a different angle made the layers interfere as
// a visible crosshatch / moire, worst at phone resolution. Repeat is
// broken by domain warp + macro patches instead (see asphaltAt), which
// displaces the pattern without giving it a direction.
float fbm(vec2 p){ float v=0.0,a=0.5;
  for(int i=0;i<2;i++){ v+=a*vnoise(p);
    p=p*2.03+vec2(17.3,9.1); a*=0.5; } return v*1.3333; }
float detailFade(float fw,float freq){ return clamp((0.55-fw*freq)/0.35,0.0,1.0); }
float band(float x,float c,float hw,float aa){ return 1.0-smoothstep(hw-aa,hw+aa,abs(x-c)); }
// Rotate a sample domain: used only to aim crack families.
vec2 rot(vec2 p,float a){ float c=cos(a), s=sin(a);
  return vec2(c*p.x-s*p.y, s*p.x+c*p.y); }

// Value noise with analytic derivative: vec3(value, d/dx, d/dy).
vec3 vnoiseD(vec2 p){ vec2 i=floor(p), f=fract(p);
  vec2 u=f*f*(3.0-2.0*f), du=6.0*f*(1.0-f);
  float a=hash21(i), b=hash21(i+vec2(1,0));
  float c=hash21(i+vec2(0,1)), d=hash21(i+vec2(1,1));
  float k=a-b-c+d;
  return vec3(a+(b-a)*u.x+(c-a)*u.y+k*u.x*u.y,
              ((b-a)+k*u.y)*du.x, ((c-a)+k*u.x)*du.y); }

// One wandering fissure layer. The crack is the zero-crossing contour
// of a ridged noise field (no cells, no polygonal network); dividing
// by the field gradient gives a true distance in metres, so the core
// width is physical and plateaus cannot blob. High-frequency terms
// kink the line, a segment mask breaks it into tapered lengths, and
// width varies along it. Returns vec2(dark core, pale worn edge).
vec2 fissure(vec2 p,float freq,float ang,float off,float halfW,
             float segFreq,float segOff,float segThr,float fw){
  // Segment presence first: where pres is exactly 0 the core and
  // halo below are both multiplied by pres, so the result is
  // exactly vec2(0) and the derivative-noise work can be skipped.
  float seg=vnoise(p*segFreq+segOff);
  float pres=smoothstep(segThr,segThr+0.16,seg);
  if(pres<=0.0) return vec2(0.0);
  vec2 q=rot(p,ang);
  vec3 t1=vnoiseD(q*freq+off);
  vec3 t2=vnoiseD(q*freq*2.17+off+31.7);
  float n=0.68*t1.x+0.32*t2.x;
  vec2 gq=0.68*freq*t1.yz+0.32*freq*2.17*t2.yz;
  float dist=abs(n-0.5)/max(length(rot(gq,-ang)),0.0001);
  float hw=max(halfW,fw*0.55)*(0.12+0.88*pres)
          *(0.5+0.95*vnoise(p*3.1+off+13.0));
  float aa=fw*0.7+0.0006;
  float core=(1.0-smoothstep(hw*0.30,hw+aa,dist))*pres;
  float halo=(1.0-smoothstep(hw+aa,hw*2.7+aa*2.0,dist))*pres
            *(0.25+0.75*vnoise(p*6.3+off+41.0));
  return vec2(core,clamp(halo-core,0.0,1.0));
}

// One aggregate grain layer: soft threshold on domain-warped noise,
// anti-aliased by pixel footprint. Returns the stone mask. Layers are
// NOT rotated relative to each other: rotated crisp layers are exactly
// what produced the crosshatch. The warp in asphaltAt bends the shared
// lattice so it never reads as a grid, and the wide threshold keeps
// stones as soft-edged grains in binder, like real tarmac close up.
float grainLayer(vec2 p,float freq,float thr,float fw,out float n){
  n=vnoise(p*freq);
  float aa=clamp(fw*freq*1.1,0.10,0.34);
  return smoothstep(thr-aa,thr+aa,n);
}

// Drain-hole signed distance in road space (metres, negative inside).
float holeSDF(vec2 r){
  float along=r.y-uHoleAlong;
  if(uHoleRepeat>0.01) along=mod(along+0.5*uHoleRepeat,uHoleRepeat)-0.5*uHoleRepeat;
  vec2 d=vec2((r.x-uHoleAcross)*uRoadWidth, along);
  vec2 q=abs(d)-0.5*vec2(uHoleW,uHoleL)+0.03;
  return length(max(q,0.0))+min(max(q.x,q.y),0.0)-0.03;
}

// Road markings. Returns vec4(colour, mask).
vec4 markingAt(vec2 r,float fw){
  float t=uMarkType;
  if(t<0.5) return vec4(0.0);
  float aa=max(fw/uRoadWidth,0.0015);          // AA width, across units
  float aaM=max(fw,0.004);                     // AA width, metres along
  float hw=0.075*uMarkWidth/uRoadWidth;        // half line width, across
  float mask=0.0; vec3 col=uMark;
  if(t<1.5){                                    // centre dashes
    float dash=1.0-smoothstep(2.5-aaM,2.5+aaM,mod(r.y,6.0));
    mask=band(r.x,0.5,hw,aa)*dash;
  } else if(t<2.5){                             // edge lines
    mask=max(band(r.x,0.045,hw,aa),band(r.x,0.955,hw,aa));
  } else if(t<3.5){                             // centre + edges
    float dash=1.0-smoothstep(2.5-aaM,2.5+aaM,mod(r.y,6.0));
    mask=max(band(r.x,0.5,hw,aa)*dash,
             max(band(r.x,0.045,hw,aa),band(r.x,0.955,hw,aa)));
  } else if(t<4.5){                             // double yellow (UK kerb)
    col=uMark2;
    float o=0.028+hw;
    mask=max(max(band(r.x,o,hw,aa),band(r.x,o+2.6*hw+0.012,hw,aa)),
             max(band(r.x,1.0-o,hw,aa),band(r.x,1.0-o-2.6*hw-0.012,hw,aa)));
  } else if(t<5.5){                             // car-park bays
    float bay=band(mod(r.y,2.5),0.0,0.05*uMarkWidth,aaM)
            + band(mod(r.y,2.5),2.5,0.05*uMarkWidth,aaM);
    float depth=smoothstep(0.44,0.40,r.x)+smoothstep(0.56,0.60,r.x);
    float back=max(band(r.x,0.40,hw,aa),band(r.x,0.60,hw,aa));
    mask=max(clamp(bay,0.0,1.0)*clamp(depth,0.0,1.0),back);
  } else if(t<6.5){                             // zebra crossing, repeats
    float zone=mod(r.y,16.0);
    float inZone=smoothstep(0.0,aaM,zone)*smoothstep(4.2,4.2-aaM,zone);
    float stripe=1.0-smoothstep(0.6-aaM,0.6+aaM,mod(zone,1.2));
    float across=smoothstep(0.07,0.07+aa,r.x)*smoothstep(0.93,0.93-aa,r.x);
    float zig=band(r.x,0.045,hw,aa)*step(0.5,fract(r.y*0.5))
            + band(r.x,0.955,hw,aa)*step(0.5,fract(r.y*0.5+0.5));
    mask=max(inZone*stripe*across,clamp(zig,0.0,1.0)*(1.0-inZone));
  } else if(t<7.5){                             // runway centreline + threshold
    float cl=band(r.x,0.5,hw*1.6,aa)
           *(1.0-smoothstep(6.0-aaM,6.0+aaM,mod(r.y,10.0)));
    float zone=mod(r.y,60.0);
    float keys=0.0;
    for(int k=0;k<4;k++){
      float cx=0.16+float(k)*0.115;
      keys=max(keys,max(band(r.x,cx,0.032,aa),band(r.x,1.0-cx,0.032,aa)));
    }
    keys*=smoothstep(0.0,aaM,zone)*smoothstep(5.0,5.0-aaM,zone);
    float edge=max(band(r.x,0.02,hw,aa),band(r.x,0.98,hw,aa));
    mask=max(max(cl,keys),edge);
  } else {                                      // cycle lane band + line
    float lane=smoothstep(0.015,0.015+aa,r.x)*smoothstep(0.21,0.21-aa,r.x);
    float line=band(r.x,0.215,hw,aa);
    col=mix(uMark2,uMark,line);
    mask=max(lane*0.85,line);
  }
  // Paint wear: aggregate breaks through, edges crumble.
  // Wear only erodes existing paint: where mask is exactly 0 it
  // stays 0, so the wear fbm can be skipped (most pixels, most
  // marking types).
  if(uMarkWear>0.001 && mask>0.0){
    float n=fbm(r*vec2(uRoadWidth,1.0)*6.7+uSeed*3.1);
    float keep=smoothstep(uMarkWear*0.75-0.18,uMarkWear*0.75+0.22,n);
    mask*=mix(1.0,keep,clamp(uMarkWear*1.6,0.0,1.0));
  }
  return vec4(col,clamp(mask,0.0,1.0));
}

vec4 asphaltAt(vec2 p, vec2 r, float fw, float markFade, out float height){
  vec2 sp=p+uSeed*13.73;
  // Anti-repeat breakup, in every preset (Fresh Tarmac most of all,
  // because it has no cracks/wear/dirt to hide a pattern behind):
  //  - a two-scale domain warp bends every noise field below, so no
  //    lattice survives in a straight row in either direction;
  //  - macro fields (~16 m and ~3.5 m patches) vary tone, aggregate
  //    density, stone warmth and roughness from place to place, so
  //    there is no uniform tile for the eye to lock onto.
  // Nothing is rotated against anything else: rotated grain layers
  // interfered as a crosshatch. Markings use r, unwarped.
  vec2 dw=(vec2(vnoise(sp*0.085+3.7),vnoise(sp*0.085+19.3))-0.5)*2.6
         +(vec2(vnoise(sp*0.41+8.1),vnoise(sp*0.41+27.9))-0.5)*0.45;
  vec2 wp=sp+dw;
  float macro=fbm(sp*0.063+41.0);       // ~16 m patches, ~0..1
  float macro2=vnoise(sp*0.29+13.0);   // ~3.5 m patches
  // Large tonal variation: laying variation, age, damp patches.
  float tone=fbm(wp*0.19);
  float tone2=vnoise(wp*1.27+7.0);
  vec3 alb=uBase*(0.76+0.48*tone)*(0.90+0.20*tone2)
                *(0.91+0.18*macro)*(0.965+0.07*macro2);
  float rough=clamp(uRough+(macro-0.5)*0.07+(macro2-0.5)*0.04,0.62,1.0);
  height=0.0;

#ifndef ASPHALT_SLIM_NO_FADE
  // Sun bleach / fade: pale, desaturated, patchy.
  if(uFade>0.001){
    float f=uFade*(0.35+0.65*vnoise(wp*0.33+3.0));
    float lum=dot(alb,vec3(0.333));
    alb=mix(alb,mix(vec3(lum),vec3(0.42,0.41,0.39),0.6),clamp(f,0.0,0.85));
    rough=mix(rough,0.97,f*0.7);
  }
#endif

#ifndef ASPHALT_SLIM_NO_AGGREGATE
  // Aggregate grain in the bitumen binder: soft-edged stones from
  // warped noise at two scales (coarse ~2 cm, fine ~8 mm) plus a
  // sparse pale speckle. Real tarmac grain has no direction and no
  // woven pattern; neither does this. No cells anywhere.
  if(uAggAmt>0.001){
    float fade=detailFade(fw,uAggScale*0.53);
    // Grain-scale warp: displaces stones by several grain widths so
    // the noise lattice never shows as rows, without rotating layers
    // against each other (that was the crosshatch).
    vec2 warp=(vec2(vnoise(wp*3.1+5.0),vnoise(wp*3.1+17.0))-0.5)*0.09;
    vec2 gp=wp+warp;
    // Grain density drifts with the macro patches: thresholds shift in
    // opposite directions per layer, so some areas are stone-rich and
    // others binder-rich instead of one even repeating density.
    float dens=(macro-0.5)*0.11+(macro2-0.5)*0.05;
    float n1,n2;
    float g1=grainLayer(gp,uAggScale*0.53,0.54-dens,fw,n1);
    float g2=grainLayer(gp+vec2(31.7,17.3),uAggScale*1.31,
                        0.56+dens*0.7,fw,n2);
    float speckFade=detailFade(fw,uAggScale*3.1);
    float speckP=0.0, speckD=0.0;
    if(speckFade>0.0){
      float cell=vnoise(gp*uAggScale*3.1+43.0);
      speckP=smoothstep(0.80,0.88,cell)*speckFade;
      speckD=smoothstep(0.20,0.12,cell)*speckFade;
    }
    vec3 stoneCol=uStone*(0.78+0.30*n1+0.18*n2);
    stoneCol*=mix(vec3(1.0),vec3(1.08,0.98,0.86),n2*0.35);
    stoneCol*=mix(vec3(0.94,0.97,1.05),vec3(1.06,1.0,0.90),macro2);
    float grain=clamp(g1*0.50+g2*0.55,0.0,1.0);
    float amt=clamp(uAggAmt*(0.82+0.36*macro),0.0,1.0);
    float gAmt=amt*(0.30+0.34*grain)*mix(0.50,1.0,fade);
    alb=mix(alb,stoneCol,gAmt);
    alb=mix(alb,min(uStone*1.35,vec3(0.48,0.46,0.42)),
            speckP*amt*0.45*detailFade(fw,uAggScale*1.2));
    float pit=clamp((1.0-g1)*(1.0-g2)*1.2+speckD*0.6,0.0,1.0);
    alb=mix(alb,uBase*0.35,pit*amt*0.35);
    // Mid-scale variation so the surface still reads as aggregate at
    // road-viewing distance, where individual grains are sub-pixel.
    // Unrotated and low contrast: tone patches, not a pattern.
    float fadeM0=detailFade(fw,3.17);
    if(fadeM0>0.0){
      float m0=vnoise(wp*3.17+3.0);
      alb*=mix(1.0,0.96+0.08*m0,amt*0.7*fadeM0);
    }
    float fadeM1=detailFade(fw,8.3);
    if(fadeM1>0.0){
      float m1=vnoise((wp+warp)*8.3+13.0);
      alb*=mix(1.0,0.95+0.10*m1,
               amt*(0.35+0.45*macro2)*fadeM1);
    }
    // Relief is deliberately gentle: strong derivative relief over
    // fine grain is what turned the sheen into a woven pattern.
    height+=((grain-0.5)*0.00035+(n2-0.5)*0.0002-pit*0.00025)*amt*fade;
    rough=mix(rough,clamp(rough*0.94+0.04+0.10*pit,0.0,1.0),amt*0.7);
  }
#endif


#ifndef ASPHALT_SLIM_NO_CRACKS
  // Layered procedural cracks: wandering, branching fissures at
  // four scales - two main fissure families crossing at an angle
  // (their intersections read as branches), a finer branch layer and
  // micro hairlines - each only a few millimetres wide, broken into
  // tapered segments and clustered in worn patches. Dark recessed
  // core, broken pale worn edge, normal relief from the height drop.
  // Ridged-noise contours only: no Voronoi, no cells, no slabs.
  if(uCrackAmt>0.001){
    float amt=uCrackAmt;
    float cover=vnoise(wp*0.15+19.0);
    float gate=0.30+0.70*smoothstep(0.72-amt*0.55,0.86-amt*0.55,cover);
    vec2 warp=(vec2(vnoise(wp*0.45+23.0),vnoise(wp*0.45+41.0))-0.5)*0.70
             +(vec2(vnoise(wp*2.3+5.0),vnoise(wp*2.3+17.0))-0.5)*0.16;
    vec2 cp=wp+warp;
    float mf=max(uCrackScale,0.05)*0.48;   // main fissures per metre
    vec2 f1=fissure(cp,mf,0.42,3.1,0.0055,0.30,7.0,
                    0.54-amt*0.20,fw);
    vec2 f2=vec2(0.0);
    if(amt>0.30) f2=fissure(cp,mf*1.23,-0.94,17.9,0.0047,0.34,23.0,
                            0.58-amt*0.20,fw);
    vec2 f3=fissure(cp,mf*2.1,-0.71,31.7,0.0032,0.55,53.0,
                    0.62-amt*0.22,fw);
    vec2 f4=vec2(0.0);
    if(amt>0.50) f4=fissure(cp,mf*4.4,1.13,71.3,0.0018,0.90,91.0,
                            0.67-amt*0.22,fw);
    float vis=(0.45+0.55*detailFade(fw,1.5))*mix(0.55,1.0,clamp(amt*1.6,0.0,1.0));
    float core=max(max(f1.x,f2.x),max(f3.x*0.75,f4.x*0.35))*gate*vis;
    float halo=max(max(f1.y,f2.y),max(f3.y*0.8,f4.y*0.45))*gate*vis;
    halo=clamp(halo-core,0.0,1.0);
    vec3 paleEdge=mix(uStone*1.35,vec3(0.42,0.40,0.36),0.45);
    alb=mix(alb,paleEdge,halo*0.38);
    alb=mix(alb,vec3(0.008,0.008,0.010),clamp(core,0.0,1.0)*0.94);
    height-=core*0.0035+halo*0.0008;
    rough=mix(rough,0.98,clamp(core+halo*0.5,0.0,1.0)*0.85);
  }
#endif


#ifndef ASPHALT_SLIM_NO_WEAR
  // Tyre-polished wear. NOT constant lanes: a lane that is identical
  // all the way down the road reads as a one-way streak (that was the
  // car-park fault). Road lanes wander sideways, change width and
  // fade in and out over metres; a car park gets patchy turning scuff
  // in the aisle and per-bay mouth polish instead of lanes at all,
  // because cars there turn in and out rather than drive straight.
  if(uWear>0.001 && markFade>0.0){  // w is scaled by markFade
    float w;
    if(uMarkType>4.5 && uMarkType<5.5){            // car-park bays
      float aisle=smoothstep(0.34,0.44,r.x)*smoothstep(0.66,0.56,r.x);
      float scuff=smoothstep(0.38,0.74,vnoise(wp*0.33+53.0));
      float mouth=exp(-pow((r.x-0.40)*9.0,2.0))
                 +exp(-pow((r.x-0.60)*9.0,2.0));
      float bayAmt=0.2+0.8*hash21(vec2(floor(r.y/2.5),uSeed*1.7+4.0));
      w=uWear*markFade
       *clamp(aisle*(0.20+0.80*scuff)+0.50*mouth*bayAmt,0.0,1.0)
       *(0.55+0.45*tone2);
    } else {
      float wander=(vnoise(vec2(r.y*0.11,4.7))-0.5)*0.05;
      float k=6.2+1.6*vnoise(vec2(r.y*0.23,9.1));
      float lane=exp(-pow((r.x-0.29-wander)*k,2.0))
                +exp(-pow((r.x-0.71+wander*0.7)*k,2.0));
      float seg=0.30+0.70*smoothstep(0.30,0.68,
                  fbm(vec2(r.y*0.13,r.x*1.7)+23.0));
      w=uWear*clamp(lane,0.0,1.0)*markFade*seg*(0.6+0.4*tone2);
    }
    alb=mix(alb,alb*1.20+vec3(0.013),w*0.5);       // polished pale
    rough=mix(rough,0.76,w*0.6);
    height-=w*0.003;
  }
#endif

#ifndef ASPHALT_SLIM_NO_OIL
  // Oil / fuel stains: dark and glossy.
  if(uOil>0.001){
    float o=vnoise(wp*0.51+31.0);
    float stain=smoothstep(0.68-uOil*0.22,0.78-uOil*0.22,o)*uOil;
    alb=mix(alb,vec3(0.008,0.009,0.012),stain*0.9);
    rough=mix(rough,0.48,stain);
  }
#endif

#ifndef ASPHALT_SLIM_NO_DIRT
  // Dirt and grit, heavier toward the kerbs.
  if(uDirt>0.001){
    float edgeDirt=markFade*(smoothstep(0.16,0.0,r.x)+smoothstep(0.84,1.0,r.x));
    float d=uDirt*clamp(0.40*fbm(wp*0.74+47.0)+0.74*edgeDirt*vnoise(wp*2.03+9.0),0.0,1.0);
    alb=mix(alb,vec3(0.13,0.11,0.085),clamp(d,0.0,0.8)*0.55);
    rough=mix(rough,1.0,d*0.6);
  }
#endif

#ifndef ASPHALT_SLIM_NO_GUTTER
  // Gutter channel: darker, smoother strip along both edges.
  if(uGutter>0.001 && markFade>0.0){  // g is scaled by markFade
    float g=markFade*(smoothstep(uGutter+0.02,uGutter-0.02,r.x)
                    +smoothstep(1.0-uGutter-0.02,1.0-uGutter+0.02,r.x));
    g=clamp(g,0.0,1.0)*(0.72+0.28*vnoise(vec2(r.y*0.35,r.x*8.0)));
    alb*=1.0-0.32*g;
    rough=mix(rough,0.76,g*0.7);
    height-=g*0.006;
  }
#endif

#ifndef ASPHALT_SLIM_NO_MARKINGS
  // Painted markings sit on top of everything except wetness.
  // markFade is exactly 0 on side faces (and the triplanar side
  // samples), where mkMask would be 0: skip markingAt entirely.
  if(markFade>0.0){
    vec4 mk=markingAt(r,fw);
    float mkMask=mk.a*markFade;
    if(mkMask>0.001){
      alb=mix(alb,mk.rgb*(0.82+0.3*tone2),mkMask);
      rough=mix(rough,0.80,mkMask*0.8);
      height+=mkMask*0.0015;
    }
  }
#endif

#ifndef ASPHALT_SLIM_NO_WET
  // Wet sheen: damp darkening only, roughness stays matte (>=0.70).
  // asphalt's own wet look; standing puddles/ripples are the separate
  // rain-floor overlay laid above it.
  if(uWet>0.001){
    float damp=0.35+0.65*vnoise(wp*0.27+61.0);
    float w=uWet*damp;
    alb*=1.0-0.46*w;
    rough=mix(rough,0.70,w*0.60);
    height*=1.0-0.5*w;
  }
#endif

#ifndef ASPHALT_SLIM_NO_HOLES
  // Dark crumbled rim around a cut drain hole.
  if(uHoleOn>0.5 && markFade>0.5){
    float sd=holeSDF(r);
    float rim=1.0-smoothstep(0.0,0.05,sd);
    alb=mix(alb,vec3(0.015),rim*0.8);
    height-=rim*0.006;
  }
#endif

  return vec4(alb,clamp(rough,0.62,1.0));
}


        struct appdata
        {
            float4 vertex : POSITION;
            float3 normal : NORMAL;
            float2 uv : TEXCOORD0;
            float2 uv1 : TEXCOORD1;
            UNITY_VERTEX_INPUT_INSTANCE_ID
        };
        struct v2f
        {
            float4 pos : SV_POSITION;
            float2 uv : TEXCOORD0;
            float3 worldPos : TEXCOORD1;
            float3 worldNormal : TEXCOORD2;
            float2 lightmapUV : TEXCOORD3;
            UNITY_FOG_COORDS(4)
            UNITY_SHADOW_COORDS(5)
            UNITY_VERTEX_INPUT_INSTANCE_ID
            UNITY_VERTEX_OUTPUT_STEREO
        };
        v2f vert(appdata v)
        {
            v2f o;
            UNITY_SETUP_INSTANCE_ID(v);
            UNITY_INITIALIZE_OUTPUT(v2f, o);
            UNITY_INITIALIZE_VERTEX_OUTPUT_STEREO(o);
            o.pos = UnityObjectToClipPos(v.vertex);
            o.uv = v.uv;
            o.worldPos = mul(unity_ObjectToWorld, v.vertex).xyz;
            o.worldNormal = UnityObjectToWorldNormal(v.normal);
            o.lightmapUV = v.uv1 * unity_LightmapST.xy + unity_LightmapST.zw;
            UNITY_TRANSFER_FOG(o, o.pos);
            UNITY_TRANSFER_SHADOW(o, v.uv1);
            return o;
        }

        // Road space from world position: rotate around the road centre
        // so the road runs along +Y of road space (along), X across.
        float2 roadSpace(float3 wp, out float2 planeP)
        {
            float a = -_RoadAngle * 0.01745329252;
            float c = cos(a), s = sin(a);
            float2 d = wp.xz - float2(_RoadCentre, 0.0);
            planeP = float2(c * d.x - s * d.y, s * d.x + c * d.y);
            return float2(planeP.x / _RoadWidth + 0.5, planeP.y);
        }

        struct AsphaltSample { float3 albedo; float rough; float height; };

        AsphaltSample sampleSurface(v2f i, float3 wn)
        {
            AsphaltSample s;
            float h = 0.0;
            if (uProjection < 0.5)
            {
                // UV: uv.x across the road, uv.y along it. UV Scale is
                // the metres covered by UV 0..1.
                float2 p = i.uv * _UVScale;
                float2 r = float2(i.uv.x, i.uv.y * _UVScale);
                float fw = length(fwidth(p));
                if (uHoleOn > 0.5 && wn.y > 0.5 && holeSDF(r) < 0.0) discard;
                float4 a = asphaltAt(p, r, fw, 1.0, h);
                s.albedo = a.rgb; s.rough = a.a;
            }
            else if (uProjection < 1.5)
            {
                // World XZ: no UVs needed. Markings/holes only on
                // up-facing surfaces, so edge faces stay plain asphalt.
                float2 p; float2 r = roadSpace(i.worldPos, p);
                float fw = length(fwidth(p));
                float top = smoothstep(0.35, 0.75, wn.y);
                if (uHoleOn > 0.5 && wn.y > 0.5 && holeSDF(r) < 0.0) discard;
                float4 a = asphaltAt(p, r, fw, top, h);
                s.albedo = a.rgb; s.rough = a.a;
            }
            else
            {
                // Triplanar: aggregate grain on every face; markings
                // and holes live on the top (XZ) projection only.
                float2 pTop; float2 r = roadSpace(i.worldPos, pTop);
                if (uHoleOn > 0.5 && wn.y > 0.5 && holeSDF(r) < 0.0) discard;
                float3 w = pow(abs(wn), _TriplanarSharpness);
                w /= (w.x + w.y + w.z);
                // A sample whose blend weight is exactly 0 (axis-
                // aligned face) contributes exactly nothing: skip it.
                float hx = 0.0, hy = 0.0, hz = 0.0;
                float4 ax = 0.0, ay = 0.0, az = 0.0;
                if (w.x > 0.0) ax = asphaltAt(i.worldPos.zy, r,
                    length(fwidth(i.worldPos.zy)), 0.0, hx);
                if (w.y > 0.0) ay = asphaltAt(pTop, r,
                    length(fwidth(pTop)),
                    smoothstep(0.35, 0.75, wn.y), hy);
                if (w.z > 0.0) az = asphaltAt(i.worldPos.xy, r,
                    length(fwidth(i.worldPos.xy)), 0.0, hz);
                float4 a = ax * w.x + ay * w.y + az * w.z;
                h = hx * w.x + hy * w.y + hz * w.z;
                s.albedo = a.rgb; s.rough = a.a;
            }
            s.height = h;
            return s;
        }

        float3 perturbNormal(float3 N, float3 wp, float h, float strength)
        {
            // Zero strength (Relief 0, or past the distance fade in
            // ForwardBase) leaves the normal exactly as it was.
            if (strength == 0.0) return N;
            float3 sx = ddx(wp), sy = ddy(wp);
            float hx = ddx(h), hy = ddy(h);
            float3 R1 = cross(sy, N), R2 = cross(N, sx);
            float det = dot(sx, R1);
            float3 grad = sign(det) * (hx * R1 + hy * R2);
            return normalize(abs(det) * N - strength * grad);
        }

        // Dielectric PBR: GGX specular, F0 0.04 (bitumen and paint).
        float3 specGGX(float3 n, float3 l, float3 v, float rough)
        {
            float3 h = normalize(l + v);
            float ndl = saturate(dot(n, l));
            float ndv = saturate(dot(n, v));
            float ndh = saturate(dot(n, h));
            float vdh = saturate(dot(v, h));
            float a = max(rough * rough, 0.003);
            float a2 = a * a;
            float d = ndh * ndh * (a2 - 1.0) + 1.0;
            float D = a2 / (3.14159265 * d * d);
            float k = a * 0.5;
            float G = (ndl / (ndl * (1.0 - k) + k))
                    * (ndv / (ndv * (1.0 - k) + k));
            float F = 0.04 + 0.96 * pow(1.0 - vdh, 5.0);
            return ((D * G * F / max(4.0 * ndl * ndv, 0.001)) * ndl).xxx;
        }

        fixed4 fragBase(v2f i, fixed facing : VFACE) : SV_Target
        {
            UNITY_SETUP_INSTANCE_ID(i);
            UNITY_SETUP_STEREO_EYE_INDEX_POST_VERTEX(i);
            if (_BakeMode > 0.5)
            {
                // Bake one road stretch: uv 0..1 = _BakeMetres across.
                float2 p = i.uv * _BakeMetres;
                float2 r = float2(i.uv.x, i.uv.y * _BakeMetres);
                float h;
                float4 a = asphaltAt(p, r, _BakeMetres / 1024.0, 1.0, h);
                if (_BakeMode < 1.5)
                {
                    float alpha = (uHoleOn > 0.5 && holeSDF(r) < 0.0)
                        ? 0.0 : 1.0;
                    return float4(a.rgb, alpha);
                }
                if (_BakeMode < 2.5)
                {
                    float e = _BakeMetres / 512.0;
                    float hx, hy;
                    asphaltAt(p + float2(e, 0), r, e, 1.0, hx);
                    asphaltAt(p + float2(0, e), r, e, 1.0, hy);
                    float3 tn = normalize(float3(
                        -(hx - h) / e * _ReliefStrength * 0.05,
                        -(hy - h) / e * _ReliefStrength * 0.05, 1.0));
                    return float4(tn * 0.5 + 0.5, 1.0);
                }
                return float4(a.a, 0.0, saturate(0.5 + h * 20.0), 1.0);
            }
            float3 wp = i.worldPos;
            float3 wn = normalize(i.worldNormal) * (facing > 0 ? 1.0 : -1.0);
            float3 viewDir = normalize(_WorldSpaceCameraPos - wp);
            AsphaltSample s = sampleSurface(i, wn);
            float camDist = distance(wp, _WorldSpaceCameraPos);
            float reliefFade = 1.0 - smoothstep(6.0, 18.0, camDist);
            float3 n = perturbNormal(wn, wp, s.height,
                _ReliefStrength * reliefFade * 0.6);

            float3 lightDir = normalize(_WorldSpaceLightPos0.xyz);
            float atten = UNITY_LIGHT_ATTENUATION(i, wp);
            float ndl = saturate(dot(n, lightDir));
            float3 ambient;
            #ifdef LIGHTMAP_ON
            ambient = DecodeLightmap(UNITY_SAMPLE_TEX2D(
                unity_Lightmap, i.lightmapUV));
            #else
            ambient = ShadeSH9(float4(n, 1.0));
            #endif
            float3 col = s.albedo * (_LightColor0.rgb * ndl * atten + ambient);
            // specGGX carries an ndl factor and is scaled by atten:
            // at exactly 0 for either, the term is exactly 0.
            if (atten > 0.0 && ndl > 0.0)
                col += _LightColor0.rgb * atten
                     * specGGX(n, lightDir, viewDir, s.rough);

            // Reflection probe: faint + heavily blurred on matte asphalt;
            // sharp reflections belong to the RainFloor puddle overlay.
            // Bake a probe 1-1.5 m above the road.
            // The probe term carries (1 - rough)^2: at roughness
            // exactly 1 it is exactly 0, so skip the cubemap sample.
            if (s.rough < 1.0)
            {
                float fres = 0.04 + 0.96 * pow(
                    1.0 - saturate(dot(n, viewDir)), 5.0);
                float3 reflDir = reflect(-viewDir, n);
                float3 probe = UNITY_SAMPLE_TEXCUBE_LOD(unity_SpecCube0,
                    BoxProjectedCubemapDirection(reflDir, wp,
                        unity_SpecCube0_ProbePosition,
                        unity_SpecCube0_BoxMin, unity_SpecCube0_BoxMax),
                    max(s.rough, 0.75) * 7.0).rgb;
                probe *= unity_SpecCube0_HDR.r;
                col += probe * fres * (1.0 - s.rough)
                     * (1.0 - s.rough) * 0.10;
            }

            UNITY_APPLY_FOG(i.fogCoord, col);
            return float4(col, 1.0);
        }

        fixed4 fragAdd(v2f i, fixed facing : VFACE) : SV_Target
        {
            UNITY_SETUP_INSTANCE_ID(i);
            UNITY_SETUP_STEREO_EYE_INDEX_POST_VERTEX(i);
            float3 wp = i.worldPos;
            float3 lightDir = normalize(UnityWorldSpaceLightDir(wp));
            float atten = UNITY_LIGHT_ATTENUATION(i, wp);
            // Every term in this pass is scaled by atten: at exactly
            // 0 (out of range / fully shadowed) the contribution is
            // exactly the fogged zero below, so skip the whole
            // procedural surface sample for this light.
            if (atten <= 0.0)
            {
                float3 zero = 0.0;
                UNITY_APPLY_FOG(i.fogCoord, zero);
                return float4(zero, 1.0);
            }
            float3 wn = normalize(i.worldNormal) * (facing > 0 ? 1.0 : -1.0);
            float3 viewDir = normalize(_WorldSpaceCameraPos - wp);
            AsphaltSample s = sampleSurface(i, wn);
            float3 n = perturbNormal(wn, wp, s.height,
                _ReliefStrength * 0.6);
            float ndl = saturate(dot(n, lightDir));
            float3 col = s.albedo * ndl * _LightColor0.rgb * atten;
            col += _LightColor0.rgb * atten
                 * specGGX(n, lightDir, viewDir, s.rough);
            UNITY_APPLY_FOG(i.fogCoord, col);
            return float4(col, 1.0);
        }
        ENDCG

        Pass
        {
            Tags { "LightMode" = "ForwardBase" }
            CGPROGRAM
            #pragma vertex vert
            #pragma fragment fragBase
            #pragma multi_compile_fwdbase
            #pragma multi_compile_fog
            #pragma multi_compile_instancing
            #pragma target 3.0
            ENDCG
        }
        Pass
        {
            Tags { "LightMode" = "ForwardAdd" }
            Blend One One
            ZWrite Off
            CGPROGRAM
            #pragma vertex vert
            #pragma fragment fragAdd
            #pragma multi_compile_fwdadd_fullshadows
            #pragma multi_compile_fog
            #pragma multi_compile_instancing
            #pragma target 3.0
            ENDCG
        }
        Pass
        {
            Tags { "LightMode" = "ShadowCaster" }
            CGPROGRAM
            #pragma vertex vertShadow
            #pragma fragment fragShadow
            #pragma multi_compile_shadowcaster
            #pragma multi_compile_instancing
            #pragma target 3.0
            // Holes cut the shadow too, so light falls through the
            // drain opening instead of a solid shadow.
            struct v2fShadow
            {
                V2F_SHADOW_CASTER;
                float3 worldPos : TEXCOORD1;
                float2 uv : TEXCOORD2;
            };
            v2fShadow vertShadow(appdata v)
            {
                v2fShadow o;
                UNITY_SETUP_INSTANCE_ID(v);
                TRANSFER_SHADOW_CASTER_NORMALOFFSET(o)
                o.worldPos = mul(unity_ObjectToWorld, v.vertex).xyz;
                o.uv = v.uv;
                return o;
            }
            fixed4 fragShadow(v2fShadow i) : SV_Target
            {
                if (uHoleOn > 0.5)
                {
                    float2 r;
                    if (uProjection < 0.5)
                        r = float2(i.uv.x, i.uv.y * _UVScale);
                    else
                    {
                        float2 p; r = roadSpace(i.worldPos, p);
                    }
                    if (holeSDF(r) < 0.0) discard;
                }
                SHADOW_CASTER_FRAGMENT(i)
            }
            ENDCG
        }
    }
    CustomEditor "AsphaltRoadShaderGUI"
    FallBack "Diffuse"
}
