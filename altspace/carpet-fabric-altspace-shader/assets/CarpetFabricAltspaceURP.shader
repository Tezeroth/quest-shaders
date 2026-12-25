// CarpetFabricAltspaceURP.shader - Altspace/CarpetFabric
// AltspaceVR / Unity 6000.3.21f1 / URP 17.4.0
// Creator SDK 4.0.46 (13 Dec 2026), standalone Quest assumed, Forward.
// Port of Quest/CarpetFabric (Unity 2022.3.22f1, Built-in RP, VRChat
// Worlds SDK 3.10.6). Same 25 properties (names, labels, ranges,
// defaults), 31 patterns, 6 pile/weave types, 38 presets (Editor/
// CarpetFabricAltspaceShaderGUI.cs preset dropdown, editor-only).
// Fully procedural: NO textures, zero texture memory. Pattern,
// border, weave-height and sample maths/constants are verbatim from
// the VRChat original; pipeline, lighting calls and passes are URP
// (see README Deviations).
//
// DRAG-AND-DROP / EDGE + TWO-SIDED RULES (preserved exactly)
//   Pick a preset (it also sets Projection to match the surface),
//   drag the material onto the mesh. Rug presets: thick slab mesh,
//   UV 0-1 on top, Projection UV, Border Width above 0 - pattern is
//   inset inside the border, sides + outer band are solid Edge
//   Colour, underside is woven backing, pattern never wraps over
//   the edge. Wall-to-wall presets: Triplanar in world metres,
//   Border Width 0. Sofa/curtain fabric presets: UV, Border 0.
//   Cull [_Cull], default Back (2, one-sided), is correct for a
//   thick rug. Cull Off (two-sided) is ONLY for a thick rug mesh
//   with real side faces when backing must show from below at
//   glancing angles - never on a flat plane, or the pattern shows
//   through mirrored with no edge. A rug preset (Border above 0)
//   on a curtain makes it solid Edge Colour: that is the rug-edge
//   rule working, use a fabric preset / Border Width 0.
//   Face classification is by facing-flipped world normal
//   (VFACE): near-vertical = solid edge, down-facing = backing,
//   up-facing = patterned top, exactly as the original. Cull is
//   honoured in Forward, ShadowCaster and DepthOnly alike.
//   Triplanar is world-anchored: static floors only, pattern
//   swims on moving objects; keep within ~200 m of origin.
//   Relief/sheen/fuzz are shading-only: no displacement, cast
//   shadow matches the mesh silhouette.
//
// RENDERING / LIGHTING
//   Opaque, Queue Geometry, ZWrite On explicit, Cull [_Cull].
//   Lit by main directional RECEIVING its shadow
//   (GetMainLight(shadowCoord); hard shadows on Quest, one
//   cascade, 1024 map) + additional point/spot/directional lights
//   in Forward (GetAdditionalLight loop; Quest max 4 extra per
//   object, no additional-light shadows; Windows Forward+ lamps
//   are NOT looped, use Forward there). Additional lights reuse
//   the one pattern evaluation; the Built-in original re-evaluated
//   the pattern per ForwardAdd light - same pattern, cheaper, and
//   relief fade now applies to lamp response too. Wrap diffuse,
//   anisotropic pile sheen, fuzz rim and Blinn specular keep the
//   original formulas. Ambient is SH (SampleSH; NO lightmap/APV
//   sample - stated deviation, original sampled lightmaps).
//   Reflection is the baked probe via GlossyEnvironmentReflection
//   with the original fresnel/roughness amount. Casts shadows
//   (ShadowCaster replaces FallBack "Diffuse" caster) and writes
//   depth for the Windows camera depth texture (DepthOnly). No
//   DepthNormals pass. Baked Reflection Probe, Probe Blending/Box
//   Projection on incl. Android. Scene fog via MixFog.
//
// NO GrabPass, NO Scene Color, NO Scene Depth / depth texture
// read, NO opaque texture: opaque/depth screen textures are OFF
// on Quest in AltspaceVR and this shader never needed them. No
// Stencil block: does not write passthrough stencil bit 128.
// Safe-level BS/Mobile restriction applies to other players'
// avatars/inventory, not world scene materials. Stereo macros
// are in this .shader file, in every pass (Builder VR-shaders
// check reads it). Camera position is shared/centre
// (GetCameraPositionWS), so sheen/fuzz/specular agree in both eyes.
//
// UNITY 6 / URP PERFORMANCE KEPT IN
//   SRP Batcher CBUFFER (24 of 25 properties in Properties order;
//   _Cull is render state only, not read in code, as original),
//   GPU instancing, target 3.5, uniform gates (pattern/weave/
//   projection/border/wear/dirt/fade/sheen/fuzz: untaken sides
//   cost no execution on Adreno, only instruction cache),
//   triplanar axes under 1% weight skipped, footprint
//   anti-shimmer + relief distance fades, pile direction computed
//   once for all lights, half4 output. Pattern maths stays float:
//   world-space triplanar hashing needs the precision. No
//   keywords for pattern/weave (31 x 6 = 186+ variants); slim
//   export (Editor/CarpetFabricAltspaceSlimExport.cs) removes
//   unused patterns/weaves by preprocessor, bake-down (Editor/
//   CarpetFabricAltspaceBakeWindow.cs) removes procedural cost
//   entirely. See README Cost / limits.
// OPTIMISATION PASS (17 Dec 2026): exact-zero / early-out /
//   reuse gates only, output-identical, no property, default,
//   preset or precision change, no half precision added (the
//   half4 output above is pre-existing). Cell hash only for
//   Chintz (its only user); dye-variation fbm skipped at
//   Variation 0 or footprint fade 0; footprint-faded noise
//   skipped when its fade is exactly 0 (result was the flat
//   base value); weave height returns flat 0.5 when its fade
//   is exactly 0; border maths only inside the border band
//   and pattern maths skipped where the border fully covers
//   it; wear/dirt share one footprint; triplanar rotation
//   cos/sin computed once; fuzz fresnel computed once for
//   ambient + all lights; pile direction only when Sheen is
//   on; derivative relief only when Weave Relief is non-zero;
//   specular and reflection-probe sample only below
//   roughness 1 (their factor is exactly 0 at roughness 1).
//   Existing >0.001 slider gates are preserved as-is. The web
//   preview does not implement these gates; it shows the same
//   image because every gate is output-identical.
// Verification: NOT compiled in Unity 6000.3.21f1, NOT Altspace
// Builder upload-validated, NOT Quest frame-time tested.
Shader "Altspace/CarpetFabric"
{
    Properties
    {
        [Enum(Plain Twist Pile,0,Persian Medallion,1,Kilim Diamonds,2,Tartan Plaid,3,Runner Stripes,4,Art Deco Fans,5,Chevron,6,Damask,7,Berber Fleck,8,Sisal Basketweave,9,Shag,10,Velvet Plain,11,Linen Plainweave,12,Tweed,13,Corduroy,14,Denim Twill,15,Office Carpet Tile,16,Pub Carpet,17,Worn Threadbare,18,Herringbone,19,Boucle Loops,20,Moroccan Trellis,21,Tribal Bands,22,Gingham Check,23,Ikat,24,Leopard,25,Pinstripe Suiting,26,Oriental All-Over,27,Seventies Swirl,28,Chintz Floral,29,Houndstooth,30)] _Pattern ("Pattern", Float) = 1
        [Enum(Cut pile,0,Loop pile,1,Shag pile,2,Flatweave,3,Velvet,4,Woven fabric,5)] _Weave ("Pile / Weave Type", Float) = 0
        _UVScale ("UV Scale (repeats across rug)", Range(0.5, 16)) = 1
        _PatternScale ("Pattern Scale (m, triplanar)", Range(0.1, 4)) = 2.4
        _Rotation ("Pattern Rotation (deg)", Range(-180, 180)) = 0
        _Seed ("Seed", Range(0, 50)) = 7
        _ColorA ("Colour A (field)", Color) = (0.48, 0.12, 0.14, 1)
        _ColorB ("Colour B (motif)", Color) = (0.91, 0.85, 0.69, 1)
        _ColorC ("Colour C (accent)", Color) = (0.15, 0.26, 0.43, 1)
        _EdgeColor ("Edge Colour (sides + outer band)", Color) = (0.36, 0.09, 0.11, 1)
        _BorderWidth ("Border Width (fraction of rug)", Range(0, 0.25)) = 0.14
        _Variation ("Dye Variation", Range(0, 1)) = 0.4
        _PileHeight ("Pile Height", Range(0, 1)) = 0.55
        _Sheen ("Pile Sheen", Range(0, 1)) = 0.35
        _Fuzz ("Fuzz Rim", Range(0, 1)) = 0.5
        _WeaveStrength ("Weave Relief (normal)", Range(0, 2)) = 1
        _Roughness ("Roughness", Range(0.3, 1)) = 0.92
        _Wear ("Wear (crushed traffic lanes)", Range(0, 1)) = 0.25
        _Dirt ("Dirt (in pile valleys)", Range(0, 1)) = 0.15
        _Fade ("Sun Fade", Range(0, 1)) = 0.1
        [Enum(UV Rug Fabric,0,Triplanar Wall To Wall,1)] _Projection ("Projection", Float) = 0
        _TriplanarSharpness ("Triplanar Blend Sharpness", Range(1, 16)) = 6
        [Enum(UnityEngine.Rendering.CullMode)] _Cull ("Cull (Back = one-sided)", Float) = 2
        [HideInInspector] _BakeMode ("Bake Mode", Float) = 0
        [HideInInspector] _BakeTiles ("Bake Tiles Across", Float) = 4
    }
    SubShader
    {
        Tags { "RenderType"="Opaque" "Queue"="Geometry" "RenderPipeline"="UniversalPipeline" }
        LOD 200
        Cull [_Cull]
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
            // CARPET_SLIM_DEFINES_ANCHOR (slim exporter inserts
            // CARPET_SLIM_PATTERN / CARPET_SLIM_WEAVE defines
            // after this line)

            CBUFFER_START(UnityPerMaterial)
                float _Pattern;
                float _Weave;
                float _UVScale;
                float _PatternScale;
                float _Rotation;
                float _Seed;
                float4 _ColorA;
                float4 _ColorB;
                float4 _ColorC;
                float4 _EdgeColor;
                float _BorderWidth;
                float _Variation;
                float _PileHeight;
                float _Sheen;
                float _Fuzz;
                float _WeaveStrength;
                float _Roughness;
                float _Wear;
                float _Dirt;
                float _Fade;
                float _Projection;
                float _TriplanarSharpness;
                // _Cull is render state only (Cull [_Cull]); not
                // read in shader code, not declared here.
                float _BakeMode;
                float _BakeTiles;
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

        // Shared pattern maths (verbatim from VRChat original /
        // web preview). GLSL-style aliases kept so the maths is
        // byte-for-byte the original code.
        #define vec2 float2
        #define vec3 float3
        #define vec4 float4
        #define fract frac
        #define mix lerp
        #define mod fmod
        #define atan atan2
        #ifdef CARPET_SLIM_PATTERN
        #define uPattern CARPET_SLIM_PATTERN
        #else
        #define uPattern _Pattern
        #endif
        #ifdef CARPET_SLIM_WEAVE
        #define uWeave CARPET_SLIM_WEAVE
        #else
        #define uWeave _Weave
        #endif
        #define uSeed _Seed
        #define uVariation _Variation
        #define uA _ColorA.rgb
        #define uB _ColorB.rgb
        #define uC _ColorC.rgb
        #define uEdge _EdgeColor.rgb

float hash21(vec2 p){ p=fract(p*vec2(234.34,435.345)); p+=dot(p,p+34.23); return fract(p.x*p.y); }
float vnoise(vec2 p){ vec2 i=floor(p), f=fract(p); f=f*f*(3.0-2.0*f);
  float a=hash21(i), b=hash21(i+vec2(1,0)), c=hash21(i+vec2(0,1)), d=hash21(i+vec2(1,1));
  return mix(mix(a,b,f.x),mix(c,d,f.x),f.y); }
float fbm(vec2 p){ float v=0.0,a=0.5; for(int i=0;i<3;i++){ v+=a*vnoise(p); p=p*2.03+11.7; a*=0.5; } return v; }
float aas(float x,float w){ return smoothstep(-w,w,x); }
// Anti-shimmer: fw*freq = detail cycles per pixel. Full detail below
// ~0.2 cycles/px, settled to its average colour by ~0.55 (past
// Nyquist detail can only sparkle, especially on a folded curtain
// where the footprint stretches across the folds).
float detailFade(float fw,float freq){ return clamp((0.55-fw*freq)/0.35,0.0,1.0); }
vec2 rot2(vec2 p,float deg){ float a=deg*0.01745329252; float c=cos(a),s=sin(a); return vec2(c*p.x-s*p.y,s*p.x+c*p.y); }
vec2 rot2cs(vec2 p,float c,float s){ return vec2(c*p.x-s*p.y,s*p.x+c*p.y); }
// Footprint-faded noise, exact-zero gate: at fade 0 the mix result
// is the flat base value, so the noise evaluation is skipped.
float fadedFbm(vec2 p,float fade){ if(fade<=0.0) return 0.5; return mix(0.5,fbm(p),fade); }
float fadedVnoise(vec2 p,float base,float fade){ if(fade<=0.0) return base; return mix(base,vnoise(p),fade); }

// p = pattern repeats, q = 0..1 field (rug field UV in UV mode, repeat tile otherwise)
// fw = pixel footprint in p units (anti-shimmer). Returns rgb + motif mask.
vec4 patternAt(vec2 p, vec2 q, float fw){
  float pat = uPattern;
  vec3 A=uA, B=uB, C=uC;
  float w = max(fw,0.002)*1.15;
  vec2 g = fract(p)-0.5;              // centred cell
  vec2 cell = floor(p);
  float rnd = 0.0; // cell hash: Chintz (28.5-29.5) is its only user
  if(pat>=28.5 && pat<29.5) rnd = hash21(cell+uSeed);
  vec3 col = A; float mask=0.0;
  if(pat<0.5){ // Plain twist pile: dye-lot mottling only
    float m=fadedFbm(p*1.7+uSeed,detailFade(fw,4.0)); col=mix(A,B,m*0.55); mask=m*0.3;
  } else if(pat<1.5){ // Persian medallion (q = whole rug field)
    vec2 c=q-0.5; c.x*=1.35;
    float dia=abs(c.x)+abs(c.y)*1.25;
    float motif=0.0;
    vec2 mp=fract(p*3.0)-0.5; float md=abs(mp.x)+abs(mp.y);
    motif=aas(0.16-md,w*6.0)*0.8;
    col=mix(A,B,motif*0.55); col=mix(col,C,aas(0.05-length(mp),w*6.0));
    float corner=aas(dia-0.88,w*1.8); col=mix(col,C,corner*0.9);
    col=mix(col,B,aas(0.018-abs(dia-0.80),w*1.8));
    col=mix(col,B,aas(0.52-dia,w*1.8)); col=mix(col,C,aas(0.45-dia,w*1.8));
    col=mix(col,A,aas(0.37-dia,w*1.8)); col=mix(col,B,aas(0.015-abs(dia-0.33),w*1.8));
    col=mix(col,C,aas(0.25-dia,w*1.8)); col=mix(col,B,aas(0.14-dia,w*1.8));
    col=mix(col,C,aas(0.06-dia,w*1.8));
    float pend=aas(0.035-abs(c.x),w*1.4)*aas(abs(c.y)-0.30,w*1.3)*aas(0.52-abs(c.y),w*1.3);
    col=mix(col,B,pend);
    mask=max(motif,aas(0.52-dia,w*1.8));
  } else if(pat<2.5){ // Kilim diamonds, hooked stepped edges
    vec2 kp=p*vec2(1.0,1.0); vec2 kg=fract(kp)-0.5;
    float dia=abs(kg.x)+abs(kg.y);
    float hook=step(0.5,fract(kp.x*8.0))*step(0.5,fract(kp.y*8.0))*0.04*detailFade(fw,8.0);
    col=A; col=mix(col,B,aas(0.46-dia-hook,w*1.4)); col=mix(col,C,aas(0.34-dia,w*1.4));
    col=mix(col,B,aas(0.22-dia,w*1.4)); col=mix(col,A,aas(0.12-dia,w*1.4));
    float zig=aas(0.03-abs(abs(fract(p.x*2.0)-0.5)-abs(fract(p.y)-0.5)*0.5),w*2.0);
    col=mix(col,C,zig*aas(dia-0.46,w*1.4)*0.8);
    if(mod(cell.x+cell.y,2.0)>0.5){ col=mix(col,C,0.35); }
    mask=aas(0.46-dia,w*1.4);
  } else if(pat<3.5){ // Tartan: translucent warp over weft bands
    float bx=aas(abs(fract(p.x)-0.5)-0.35,max(w,0.03));
    float by=aas(abs(fract(p.y)-0.5)-0.35,max(w,0.03));
    float lx=aas(0.035-abs(fract(p.x+0.25)-0.5),w);
    float ly=aas(0.035-abs(fract(p.y+0.25)-0.5),w);
    col=A; col=mix(col,B,bx*0.75); col=mix(col,B,by*0.55);
    col=mix(col,C,max(lx,ly)*0.9); mask=max(bx,by)*0.6;
  } else if(pat<4.5){ // Runner stripes
    float s=fract(p.x); float band=0.0;
    col=A;
    band=aas(s-0.08,w)*aas(0.30-s,w); col=mix(col,B,band);
    band=aas(s-0.34,w)*aas(0.40-s,w); col=mix(col,C,band);
    band=aas(s-0.46,w)*aas(0.54-s,w); col=mix(col,B,band);
    band=aas(s-0.60,w)*aas(0.66-s,w); col=mix(col,C,band);
    band=aas(s-0.70,w)*aas(0.92-s,w); col=mix(col,B,band*0.85);
    float dash=mix(0.5,step(0.5,fract(p.y*6.0)),detailFade(fw,6.0))*aas(0.02-abs(s-0.5),w);
    col=mix(col,C,dash); mask=0.5;
  } else if(pat<5.5){ // Art deco fans / scallops
    vec2 fp=vec2(p.x+0.5*mod(floor(p.y*2.0),2.0),p.y*2.0);
    vec2 fg=fract(fp)-vec2(0.5,0.0); float r=length(fg*vec2(1.0,1.6));
    float ring=fract(r*3.0);
    col=A; col=mix(col,B,aas(0.16-abs(ring-0.5)*0.33,w*1.3)*0.85);
    col=mix(col,C,aas(0.05-abs(ring-0.16)*0.33,w*1.3));
    col=mix(col,C,aas(0.10-r,w*1.6)); mask=aas(0.5-r,w*1.6);
  } else if(pat<6.5){ // Chevron
    float zig=abs(fract(p.x)-0.5)*1.4;
    float s=fract(p.y+zig);
    col=mix(A,B,aas(s-0.5,w*1.7)); col=mix(col,C,aas(0.045-abs(s-0.5),w*1.7));
    mask=aas(s-0.5,w*1.7);
  } else if(pat<7.5){ // Floral damask, mirrored motif
    vec2 dp=abs(g)*2.0;
    float petal=sin(dp.x*3.14159)*sin(dp.y*3.14159);
    float dia=abs(g.x)+abs(g.y);
    float m=aas(petal-0.42,w*3.0)*aas(0.48-dia,w*1.4);
    float m2=aas(0.20-dia,w*1.4);
    col=mix(A,B,m*0.8); col=mix(col,C,m2*0.7);
    col=mix(col,B,aas(0.045-length(g),w));
    vec2 gp=fract(p+0.5)-0.5; col=mix(col,B,aas(0.07-(abs(gp.x)+abs(gp.y)),w*1.4)*0.6);
    mask=m;
  } else if(pat<8.5){ // Berber fleck
    float fl=hash21(floor(p*22.0)+uSeed);
    float fl2=hash21(floor(p*22.0)+57.0+uSeed);
    float fadeF=detailFade(fw,22.0);
    col=mix(A,B,step(0.86,fl)*0.8*fadeF+0.11*(1.0-fadeF));
    col=mix(col,C,step(0.93,fl2)*0.8*fadeF+0.05*(1.0-fadeF));
    float line=aas(0.012-abs(fract(p.y*0.5)-0.5),w);
    col=mix(col,C,line*0.35); mask=step(0.86,fl)*fadeF;
  } else if(pat<9.5){ // Sisal basketweave blocks
    vec2 bp=p*2.0; vec2 bc=floor(bp); vec2 bg=fract(bp);
    float horiz=mod(bc.x+bc.y,2.0);
    float strand=mix(sin(bg.y*18.85),sin(bg.x*18.85),horiz)*0.5+0.5;
    float edge=min(min(bg.x,1.0-bg.x),min(bg.y,1.0-bg.y));
    float fadeF=detailFade(fw,6.0);
    strand=mix(0.5,strand,fadeF);
    col=mix(A,B,strand*0.55); col*=0.72+0.28*aas(edge-0.03,w*2.0);
    col=mix(col,C,fadedFbm(p*6.0,fadeF)*0.25); mask=strand*0.5;
  } else if(pat<10.5){ // Shag: long streaked fibres
    float streak=fadedFbm(vec2(p.x*26.0,p.y*3.0)+uSeed,detailFade(fw,14.0));
    float streak2=fadedFbm(vec2(p.x*9.0+40.0,p.y*1.6),detailFade(fw,6.0));
    col=mix(A,B,streak); col=mix(col,C,streak2*0.35); mask=streak;
  } else if(pat<11.5){ // Velvet plain: soft tonal clouds
    float m=fadedFbm(p*0.9+uSeed,detailFade(fw,3.0)); col=mix(A,B,m*0.6); col=mix(col,C,fadedFbm(p*2.3+9.0,detailFade(fw,6.0))*0.18);
    mask=m*0.3;
  } else if(pat<12.5){ // Linen plainweave + slubs
    vec2 wp=p*16.0; float over=mod(floor(wp.x)+floor(wp.y),2.0);
    float thread=mix(sin(wp.y*3.14159),sin(wp.x*3.14159),over)*0.5+0.5;
    float slubFade=detailFade(fw,24.0);
    float slub=0.2;
    if(slubFade>0.0) slub=mix(0.2,smoothstep(0.75,0.95,vnoise(vec2(p.x*2.0,p.y*40.0))),slubFade);
    float fadeF=detailFade(fw,16.0);
    col=mix(A,B,(thread*0.5+slub*0.4)*fadeF+0.18); mask=thread*fadeF;
  } else if(pat<13.5){ // Tweed flecks over twill
    float fl=hash21(floor(p*20.0)+uSeed);
    float twill=sin((p.x+p.y)*40.0)*0.5+0.5;
    float fadeF=detailFade(fw,20.0);
    col=mix(A,B,twill*0.35*fadeF+0.1+0.08*(1.0-fadeF));
    col=mix(col,B,step(0.82,fl)*0.85*fadeF+0.15*(1.0-fadeF));
    col=mix(col,C,step(0.94,fl)*0.9*fadeF+0.05*(1.0-fadeF)); mask=step(0.82,fl)*fadeF;
  } else if(pat<14.5){ // Corduroy ribs
    float rib=sin(p.x*44.0)*0.5+0.5; rib=pow(rib,1.4);
    float fadeF=detailFade(fw,14.0);
    col=mix(C,A,rib*fadeF+(1.0-fadeF)*0.6); col=mix(col,B,pow(rib,3.0)*0.5*fadeF);
    mask=rib*fadeF;
  } else if(pat<15.5){ // Denim twill
    float twill=fract((p.x+p.y)*9.0);
    float line=aas(0.28-abs(twill-0.5),w*4.0);
    float fadeF=detailFade(fw,18.0);
    col=mix(B,A,line*fadeF+(1.0-fadeF)*0.75);
    col=mix(col,C,fadedFbm(vec2(p.x*3.0,p.y*14.0),detailFade(fw,10.0))*0.22);
    mask=line*fadeF;
  } else if(pat<16.5){ // Office carpet tile: speckle + seams
    float sp=hash21(floor(p*30.0)+uSeed);
    float fadeF=detailFade(fw,30.0);
    col=A; col=mix(col,B,step(0.78,sp)*0.75*fadeF+0.16*(1.0-fadeF));
    col=mix(col,C,step(0.92,sp)*0.8*fadeF+0.06*(1.0-fadeF));
    float seam=max(aas(0.012-abs(g.x),w),aas(0.012-abs(g.y),w));
    col*=1.0-seam*0.45; mask=step(0.78,sp)*fadeF;
  } else if(pat<17.5){ // Pub carpet: dense busy motif
    vec2 mp=fract(p*2.0)-0.5; float md=abs(mp.x)+abs(mp.y);
    vec2 fp=fract(p*2.0+0.5)-0.5; float fr=length(fp);
    col=A; col=mix(col,B,aas(0.30-md,w*2.0)*0.9);
    col=mix(col,C,aas(0.19-md,w*2.0)); col=mix(col,B,aas(0.09-md,w*2.0));
    col=mix(col,B,aas(0.16-fr,w*2.0)*0.85); col=mix(col,C,aas(0.07-fr,w*2.0));
    float dot1=aas(0.035-length(fract(p*4.0)-0.5),w*4.0);
    col=mix(col,B,dot1*0.7); mask=aas(0.30-md,w*2.0);
  } else if(pat<18.5){ // Worn threadbare: faded motif, backing showing
    float dia=abs(g.x)+abs(g.y);
    col=mix(A,B,aas(0.36-dia,w*1.4)*0.45); col=mix(col,C,aas(0.20-dia,w*1.4)*0.4);
    float bare=smoothstep(0.52,0.78,fbm(p*1.9+uSeed));
    vec3 backing=vec3(0.42,0.38,0.33)*(0.8+0.4*fadedVnoise(p*30.0,0.5,detailFade(fw,30.0)));
    col=mix(col,backing,bare*0.85); mask=bare;
  } else if(pat<19.5){ // Herringbone blocks
    vec2 hp=p*vec2(2.0,1.0); vec2 hc=floor(hp); vec2 hg=fract(hp);
    float dir=mod(hc.x+hc.y,2.0);
    float s=mix(hg.x+hg.y,hg.x-hg.y+1.0,dir);
    float stripe=fract(s*3.0);
    col=mix(A,B,aas(stripe-0.5,w*6.0)*0.85);
    float seam=min(min(hg.x,1.0-hg.x),min(hg.y,1.0-hg.y));
    col*=0.78+0.22*aas(seam-0.02,w*2.0); mask=aas(stripe-0.5,w*6.0);
  } else if(pat<20.5){ // Boucle loops
    vec2 lp=p*7.0; vec2 lc=floor(lp); vec2 lg=fract(lp)-0.5;
    lg+= (vec2(hash21(lc+uSeed),hash21(lc+31.0))-0.5)*0.35;
    float r=length(lg); float loop1=aas(0.10-abs(r-0.26),w*7.0);
    float fadeF=detailFade(fw,14.0);
    col=mix(A,B,loop1*0.8*fadeF+0.12+0.18*(1.0-fadeF));
    col=mix(col,C,aas(0.12-r,w*7.0)*0.5*fadeF+0.04*(1.0-fadeF));
    mask=loop1*fadeF;
  } else if(pat<21.5){ // Moroccan trellis
    float d1=abs(fract(p.x+p.y)-0.5); float d2=abs(fract(p.x-p.y)-0.5);
    float line=max(aas(0.055-d1,w*2.2),aas(0.055-d2,w*2.2));
    col=mix(A,B,line); col=mix(col,C,aas(0.07-length(g),w));
    mask=line;
  } else if(pat<22.5){ // Tribal bands
    float band=floor(p.y*3.0); float by=fract(p.y*3.0);
    float kind=mod(band,3.0); col=A;
    if(kind<0.5){ float tri=aas(abs(fract(p.x*2.0)-0.5)-by*0.5,w*2.0);
      col=mix(col,B,tri); }
    else if(kind<1.5){ float zig=aas(0.09-abs(by-0.5- (abs(fract(p.x*2.0)-0.5)-0.25)),w*3.0);
      col=mix(col,C,zig); col=mix(col,B,aas(0.05-abs(by-0.5),w*3.0)*0.5); }
    else { float dots=aas(0.14-length(vec2(fract(p.x*3.0)-0.5,by-0.5)),w*3.0);
      col=mix(col,B,dots); }
    col=mix(col,C,aas(0.03-abs(by-0.02),w*3.0)*0.8);
    mask=0.6;
  } else if(pat<23.5){ // Gingham check
    float bx=aas(fract(p.x)-0.5,w); float by=aas(fract(p.y)-0.5,w);
    col=A; col=mix(col,B,bx*0.55); col=mix(col,B,by*0.55);
    col=mix(col,C,bx*by*0.55); mask=max(bx,by)*0.5;
  } else if(pat<24.5){ // Ikat: blurred jittered diamond
    float jitFade=detailFade(fw,18.0);
    float jit=0.0;
    if(jitFade>0.0) jit=(vnoise(vec2(p.y*18.0,uSeed))-0.5)*0.14*jitFade;
    vec2 ip=vec2(g.x+jit,g.y); float dia=abs(ip.x)+abs(ip.y);
    float soft=w*3.0+0.035;
    col=A; col=mix(col,B,aas(0.40-dia,soft)); col=mix(col,C,aas(0.26-dia,soft));
    col=mix(col,A,aas(0.13-dia,soft)); mask=aas(0.40-dia,soft);
  } else if(pat<25.5){ // Leopard spots
    vec2 lp=p*2.2; vec2 lc=floor(lp); vec2 lg=fract(lp)-0.5;
    float best=9.0; float ringM=0.0;
    for(int i=-1;i<=1;i++) for(int j=-1;j<=1;j++){
      vec2 cc=lc+vec2(float(i),float(j));
      vec2 ctr=vec2(hash21(cc+uSeed),hash21(cc+47.0))-0.5;
      float d=length(lg-(vec2(float(i),float(j))+ctr*0.7));
      if(d<best){ best=d; ringM=hash21(cc+91.0); }
    }
    float spot=aas(0.34-best,w*2.2);
    col=mix(A,C,spot*0.75);
    float brokenFade=detailFade(fw,9.0);
    float broken=0.65;
    if(brokenFade>0.0) broken=mix(0.65,step(0.35,vnoise(p*9.0)),brokenFade);
    col=mix(col,B,aas(0.09-abs(best-0.30),w*2.2)*broken);
    mask=spot;
  } else if(pat<26.5){ // Pinstripe suiting
    float line=aas(0.018-abs(fract(p.x)-0.5),w);
    float line2=aas(0.010-abs(fract(p.x+0.5)-0.5),w);
    col=A; col=mix(col,B,line); col=mix(col,C,line2*0.7);
    col=mix(col,B,fadedFbm(p*2.0,detailFade(fw,5.0))*0.12); mask=line;
  } else if(pat<27.5){ // Oriental all-over boteh dots
    vec2 bp=fract(p*2.0)-0.5; float bd=abs(bp.x)+abs(bp.y)*1.3;
    vec2 bp2=fract(p*2.0+0.5)-0.5; float bd2=abs(bp2.x)+abs(bp2.y)*1.3;
    col=A; col=mix(col,B,aas(0.24-bd,w*2.0)); col=mix(col,C,aas(0.13-bd,w*2.0));
    col=mix(col,B,aas(0.05-bd,w*2.0));
    col=mix(col,C,aas(0.16-bd2,w*2.0)*0.85); col=mix(col,B,aas(0.06-bd2,w*2.0));
    mask=aas(0.24-bd,w*2.0);
  } else if(pat<28.5){ // Seventies swirl
    float sw=sin((p.x*1.4+sin(p.y*2.2)*0.9)*3.14159);
    float band=fract(sw*0.5+p.y*0.35);
    col=mix(A,B,aas(band-0.33,w*3.0)); col=mix(col,C,aas(band-0.66,w*3.0));
    col=mix(col,B,aas(0.05-abs(band-0.33),w*3.0)*0.6); mask=aas(band-0.33,w*3.0);
  } else if(pat<29.5){ // Chintz floral
    vec2 fp=p*1.6; vec2 fc=floor(fp); vec2 fg=fract(fp)-0.5;
    float ang=atan(fg.y,fg.x); float r=length(fg);
    float petal=0.30+0.10*sin(ang*5.0+rnd*6.28);
    float flower=aas(petal-r,w*1.6);
    col=A; col=mix(col,B,flower); col=mix(col,C,aas(0.11-r,w*1.6));
    vec2 lg=fract(fp+0.5)-0.5; float leaf=aas(0.16-(abs(lg.x)+abs(lg.y)*1.8),w*1.6);
    col=mix(col,C,leaf*0.75); mask=flower;
  } else { // Houndstooth
    vec2 hp=p*2.0; vec2 hg=fract(hp);
    float chk=mod(floor(hp.x)+floor(hp.y),2.0);
    float diag=aas(hg.x+hg.y-1.0,w*4.0);
    float tooth=mix(diag,1.0-diag,chk);
    float bar=max(aas(0.16-abs(hg.x-0.5),w*2.0),aas(0.16-abs(hg.y-0.5),w*2.0));
    col=mix(A,B,clamp(tooth*0.85+bar*chk*0.5,0.0,1.0));
    col=mix(col,C,bar*(1.0-chk)*0.35); mask=tooth;
  }
  // dye variation + fibre-level tonal break-up, footprint-faded.
  // Exact-zero gates: Variation 0 or fade 0 made the factor 1.
  if(uVariation>0.0){
    float dye=fadedFbm(p*0.8+uSeed*1.7,detailFade(fw,2.5));
    col*=1.0+(dye-0.5)*0.22*uVariation;
  }
  return vec4(col,mask);
}

// Border bands for a rug field: d = distance to field edge in UV (0..0.5),
// t = coordinate along the nearest edge for guard motifs.
vec3 borderAt(float d, float t, float bw, float fw){
  float w=max(fw,0.0015);
  vec3 col=uEdge;
  float guard=aas(d-bw*0.22,w)*aas(bw*0.78-d,w);
  col=mix(col,uC,guard);
  float dia=abs(fract(t*14.0)-0.5)+abs((d/bw)-0.5);
  col=mix(col,uB,guard*aas(0.34-dia,w*14.0)*detailFade(fw,14.0));
  col=mix(col,uB,aas(0.012-abs(d-bw*0.16),w));
  col=mix(col,uB,aas(0.012-abs(d-bw*0.86),w));
  col=mix(col,uEdge,aas(bw*0.10-d,w));       // solid outer edge band
  return col;
}

// Weave / pile height. p in pattern repeats; fibreScale ~ threads per repeat.
float weaveHeight(vec2 p, float fw){
  float fs = 34.0;
  float wv=uWeave;
  float fadeF=(wv>=3.5 && wv<4.5) ? detailFade(fw,6.0)
                                   : detailFade(fw,fs*0.9);
  if(fadeF<=0.0) return 0.5; // flat height was the mix result
  float h=0.5;
  if(wv<0.5){ // cut pile: short fibre clumps leaning one way
    h=fbm(vec2(p.x*fs,p.y*fs*0.45)+uSeed)*0.8+0.2*vnoise(p*fs*2.2);
  } else if(wv<1.5){ // loop pile: rows of loops
    vec2 lp=vec2(p.x*fs*0.6,p.y*fs*0.6);
    vec2 lg=fract(lp)-0.5; h=1.0-length(lg)*1.5;
    h=h*0.7+0.3*vnoise(p*fs);
  } else if(wv<2.5){ // shag: long wandering strands
    h=fbm(vec2(p.x*fs*0.8,p.y*fs*0.16)+uSeed);
  } else if(wv<3.5){ // flatweave: warp ribs
    h=sin(p.x*fs*1.57)*0.28+0.5+0.22*vnoise(vec2(p.x*fs,p.y*fs*0.3));
  } else if(wv<4.5){ // velvet: near-smooth, soft clouds
    h=0.5+0.25*fadedFbm(p*3.0+uSeed,fadeF);
  } else { // woven fabric: plainweave threads
    vec2 wp=p*fs*0.8;
    float over=mod(floor(wp.x)+floor(wp.y),2.0);
    h=mix(sin(wp.y*3.14159),sin(wp.x*3.14159),over)*0.5+0.5;
    h=h*0.75+0.25*vnoise(p*fs*1.4);
  }
  return mix(0.5,clamp(h,0.0,1.0),fadeF);
}

        #undef vec2
        #undef vec3
        #undef vec4
        #undef fract
        #undef mix
        #undef mod
        #undef atan

        struct CarpetSample { float3 albedo; float height; float rough; };

        // Full surface sample for one projection plane.
        // p = pattern repeats, q = rug field UV (or repeat tile),
        // uv01 = raw mesh UV for border/edge, useBorder = rug top in UV mode.
        CarpetSample sampleCarpet(float2 p, float2 q, float2 uv01,
                                  float useBorder, float2 wearP)
        {
            float fw = fwidth(p.x) + fwidth(p.y);
            // Border gates (output-identical): border maths only
            // where inBorder > 0, pattern maths skipped where the
            // border fully covers it (inBorder == 1).
            float inBorder = 0.0;
            float3 bc = float3(0, 0, 0);
            if (useBorder > 0.5 && _BorderWidth > 0.001)
            {
                float bw = _BorderWidth;
                float d = min(min(uv01.x, 1.0 - uv01.x),
                              min(uv01.y, 1.0 - uv01.y));
                float along = (d == uv01.x || d == 1.0 - uv01.x)
                              ? uv01.y : uv01.x;
                float borderFw = fwidth(uv01.x) + fwidth(uv01.y);
                inBorder = 1.0 - smoothstep(bw - 0.004, bw + 0.004, d);
                if (inBorder > 0.0)
                    bc = borderAt(d, along, bw, borderFw);
            }
            float3 albedo;
            if (inBorder >= 1.0)
            {
                albedo = bc;
            }
            else
            {
                float4 s = patternAt(p, q, fw);
                albedo = inBorder > 0.0 ? lerp(s.rgb, bc, inBorder)
                                        : s.rgb;
            }
            float height = weaveHeight(p, fw);
            // Wear / dirt / fade, gated free at 0. wearP is in surface
            // space (rug field / fabric UV / floor metres) so a vertical
            // curtain does not get world-XZ traffic streaks.
            float wearFw = 0.0;
            if (_Wear > 0.001 || _Dirt > 0.001)
                wearFw = fwidth(wearP.x) + fwidth(wearP.y);
            if (_Wear > 0.001)
            {
                float traffic = fadedFbm(wearP + _Seed * 3.0,
                    detailFade(wearFw, 3.0));
                float worn = _Wear * smoothstep(0.45, 0.85, traffic);
                albedo = lerp(albedo, albedo * 1.25 + 0.05, worn * 0.55);
                height = lerp(height, 0.35, worn * 0.6);
            }
            if (_Dirt > 0.001)
            {
                float dirtM = _Dirt * (0.35 + 0.65 * smoothstep(0.6, 0.2, height))
                            * (0.4 + 0.6 * fadedFbm(wearP * 1.7 + 7.0,
                                detailFade(wearFw, 5.0)));
                albedo *= 1.0 - dirtM * 0.45;
            }
            if (_Fade > 0.001)
            {
                float lum = dot(albedo, float3(0.333, 0.333, 0.333));
                albedo = lerp(albedo, lum * 1.06, _Fade * 0.45);
            }
            CarpetSample o;
            o.albedo = albedo; o.height = height; o.rough = _Roughness;
            return o;
        }

        float3 perturbNormal(float3 n, float3 pos, float h, float strength)
        {
            float3 dpx = ddx(pos), dpy = ddy(pos);
            float dhx = ddx(h), dhy = ddy(h);
            float3 r1 = cross(dpy, n), r2 = cross(n, dpx);
            float det = dot(dpx, r1);
            float3 grad = sign(det) * (dhx * r1 + dhy * r2);
            return normalize(abs(det) * n - grad * strength);
        }

        // Decide rug-top vs side vs backing from the world normal in UV
        // mode: near-horizontal faces are the patterned top (or the
        // backing underneath); near-vertical faces are the solid edge.
        // For sofas/curtains set Border Width 0 — every face is fabric.
        CarpetSample sampleSurface(float3 wp, float2 uv, float3 wn)
        {
            if (_Projection > 0.5) // Triplanar wall-to-wall, world metres
            {
                float3 w = pow(abs(wn), _TriplanarSharpness);
                w /= (w.x + w.y + w.z);
                float rotA = _Rotation * 0.01745329252;
                float rotC = cos(rotA), rotS = sin(rotA);
                CarpetSample s;
                s.albedo = 0; s.height = 0; s.rough = _Roughness;
                if (w.x > 0.01)
                {
                    float2 p = rot2cs(wp.zy / _PatternScale, rotC, rotS);
                    CarpetSample a = sampleCarpet(p, frac(p), uv, 0.0, wp.xz * 0.9);
                    s.albedo += a.albedo * w.x; s.height += a.height * w.x;
                }
                if (w.y > 0.01)
                {
                    float2 p = rot2cs(wp.xz / _PatternScale, rotC, rotS);
                    CarpetSample a = sampleCarpet(p, frac(p), uv, 0.0, wp.xz * 0.9);
                    s.albedo += a.albedo * w.y; s.height += a.height * w.y;
                }
                if (w.z > 0.01)
                {
                    float2 p = rot2cs(wp.xy / _PatternScale, rotC, rotS);
                    CarpetSample a = sampleCarpet(p, frac(p), uv, 0.0, wp.xz * 0.9);
                    s.albedo += a.albedo * w.z; s.height += a.height * w.z;
                }
                return s;
            }
            // UV mode.
            if (_BorderWidth > 0.001 && abs(wn.y) < 0.55)
            {
                // Side face of a thick rug: solid edge colour, fibre only.
                float fibre = fadedFbm(float2((wp.x + wp.z) * 36.0, wp.y * 36.0),
                    detailFade(fwidth(wp.x) + fwidth(wp.z), 36.0));
                CarpetSample s;
                s.albedo = _EdgeColor.rgb * (0.72 + 0.38 * fibre);
                s.height = fibre; s.rough = min(1.0, _Roughness + 0.05);
                return s;
            }
            if (_BorderWidth > 0.001 && wn.y < -0.55)
            {
                // Underside: woven backing, never the pattern.
                float weaveFade = detailFade(
                    fwidth(uv.x) + fwidth(uv.y), 35.0);
                float weave = 0.5;
                if (weaveFade > 0.0)
                    weave = lerp(0.5, sin(uv.x * 220.0)
                            * sin(uv.y * 220.0) * 0.5 + 0.5,
                            weaveFade);
                CarpetSample s;
                s.albedo = lerp(_EdgeColor.rgb * 0.45,
                                float3(0.30, 0.27, 0.23), 0.55)
                         * (0.8 + 0.35 * weave);
                s.height = weave; s.rough = 0.98;
                return s;
            }
            float bw = _BorderWidth;
            float2 fieldUv = bw > 0.001
                ? saturate((uv - bw) / (1.0 - 2.0 * bw)) : uv;
            float2 p = rot2(fieldUv * _UVScale, _Rotation);
            float2 wearP = bw > 0.001 ? fieldUv * 2.4 : uv * 1.8;
            return sampleCarpet(p, fieldUv, uv, 1.0, wearP);
        }

            // One light, original formulas: wrap diffuse +
            // anisotropic pile sheen + fuzz rim (light part) +
            // Blinn spec. Attenuation = light colour x distance
            // x shadow (URP Light fields replace _LightColor0 /
            // UNITY_LIGHT_ATTENUATION). Fuzz ambient part is
            // added once in frag, as in fragBase.
            float3 shadeLight(CarpetSample s, float3 n,
                              float3 viewDir, float3 pileDir,
                              Light light, float3 fuzzAmbient,
                              float fuzzFres)
            {
                float3 lightDir = light.direction;
                float wrap = 0.35 + _PileHeight * 0.3;
                float ndl = saturate((dot(n, lightDir) + wrap)
                                     / (1.0 + wrap));
                float3 atten = light.color
                             * light.distanceAttenuation
                             * light.shadowAttenuation;
                float3 col = s.albedo * atten * ndl;
                float3 halfDir = normalize(lightDir + viewDir);
                if (_Sheen > 0.001)
                {
                    float th = dot(pileDir, halfDir);
                    float aniso = pow(max(0.0, sqrt(max(0.0,
                        1.0 - th * th))), lerp(60.0, 8.0, s.rough));
                    col += atten * aniso * _Sheen * 0.35 * ndl
                         * lerp(float3(1,1,1), s.albedo * 2.2, 0.45);
                }
                if (_Fuzz > 0.001)
                {
                    col += fuzzFres * _Fuzz * 0.28
                         * lerp(float3(0.9,0.9,0.9), s.albedo * 2.4, 0.5)
                         * (0.35 + 0.65 * ndl) * (atten + fuzzAmbient);
                }
                if (s.rough < 1.0) // spec factor is exactly 0 at 1
                {
                    float shininess = exp2(10.0 * (1.0 - s.rough) + 1.0);
                    float spec = pow(saturate(dot(n, halfDir)), shininess)
                               * (1.0 - s.rough) * 0.25;
                    col += atten * spec * ndl;
                }
                return col;
            }

            half4 frag(Varyings input, float facing : VFACE) : SV_Target
            {
                UNITY_SETUP_INSTANCE_ID(input);
                UNITY_SETUP_STEREO_EYE_INDEX_POST_VERTEX(input);
            // Bake-down route (Editor bake window): pattern flat
            // in UV space to tileable PBR textures, then plain
            // URP Lit at zero procedural cost. Border/edge do
            // not bake (see README Route E).
            if (_BakeMode > 0.5)
            {
                float2 bp = input.uv * _BakeTiles;
                CarpetSample bs = sampleCarpet(bp, frac(bp), input.uv,
                                               0.0, bp * 0.6);
                if (_BakeMode < 1.5) return float4(bs.albedo, 1.0);
                if (_BakeMode < 2.5)
                {
                    float e = 0.01;
                    float fw = 0.002;
                    float hx = weaveHeight(bp + float2(e, 0), fw)
                             - weaveHeight(bp - float2(e, 0), fw);
                    float hy = weaveHeight(bp + float2(0, e), fw)
                             - weaveHeight(bp - float2(0, e), fw);
                    float3 tn = normalize(float3(
                        -hx * _WeaveStrength * 2.0,
                        -hy * _WeaveStrength * 2.0, 1.0));
                    return float4(tn * 0.5 + 0.5, 1.0);
                }
                return float4(bs.rough, 0.0, bs.height, 1.0);
            }
            float3 wp = input.positionWS;
            // Two-sided rule: back faces flip the normal before
            // edge/backing classification, as the original.
            float3 wn = normalize(input.normalWS)
                      * (facing > 0 ? 1.0 : -1.0);
            float3 camVec = GetCameraPositionWS() - wp;
            float camDist = length(camVec);
            float3 viewDir = camVec / max(camDist, 0.0001);
            CarpetSample s = sampleSurface(wp, input.uv, wn);

            float reliefFade = 1.0 - smoothstep(5.0, 14.0, camDist);
            float3 n = wn;
            if (_WeaveStrength != 0.0)
                n = perturbNormal(wn, wp,
                    s.height * (0.012 + _PileHeight * 0.05),
                    _WeaveStrength * reliefFade);

            // Pile lean direction, once for all lights. Rug pile
            // leans +Z-ish; curtain/fabric pile runs down. A
            // fixed +Z reference degenerates on a curtain
            // (normal ~ +Z) and sparkles across the folds.
            float3 pileDir = float3(1, 0, 0);
            if (_Sheen > 0.001) // pile direction feeds sheen only
            {
                float3 pileRef = lerp(float3(0, 1, 0),
                    float3(0.25, 0, 1),
                    smoothstep(0.55, 0.85, abs(wn.y)));
                pileDir = normalize(pileRef
                    - wn * dot(wn, pileRef) + 0.0001);
            }
            // Fuzz fresnel once, reused by ambient + every light.
            float fuzzFres = 0.0;
            if (_Fuzz > 0.001)
                fuzzFres = pow(1.0 - saturate(dot(n, viewDir)), 3.0);

            float3 ambient = SampleSH(n);
            float3 col = s.albedo * ambient;
            if (_Fuzz > 0.001)
            {
                // Fuzz ambient part (light part is per-light in
                // shadeLight; original fragBase had both, fragAdd
                // light only - preserved without double-counting).
                col += fuzzFres * _Fuzz * 0.28
                     * lerp(float3(0.9,0.9,0.9), s.albedo * 2.4, 0.5)
                     * 0.35 * ambient;
            }
            Light mainLight = GetMainLight(input.shadowCoord);
            if (length(mainLight.direction) > 0.0001)
                col += shadeLight(s, n, viewDir, pileDir, mainLight, ambient, fuzzFres);
            else if (_Fuzz > 0.001)
            {
                // No main light: keep the fuzz ambient term the
                // original fragBase always had (ndl term drops).
                col += fuzzFres * _Fuzz * 0.28
                     * lerp(float3(0.9,0.9,0.9), s.albedo * 2.4, 0.5)
                     * 0.35 * ambient;
            }
            #if defined(_ADDITIONAL_LIGHTS)
            uint pixelLightCount = GetAdditionalLightsCount();
            for (uint lightIndex = 0; lightIndex < pixelLightCount; lightIndex++)
            {
                Light additionalLight = GetAdditionalLight(
                    lightIndex, input.positionWS, half4(1, 1, 1, 1));
                col += shadeLight(s, n, viewDir, pileDir,
                                  additionalLight, float3(0,0,0),
                                  fuzzFres);
            }
            #endif

            // Reflection probe (velvet/satin-leaning fabrics).
            // Exact-zero gate: the (1-rough)^2 factor is 0 at
            // roughness 1, so the probe sample is skipped there.
            if (s.rough < 1.0)
            {
                float fres5 = pow(1.0 - saturate(dot(n, viewDir)), 5.0);
                float3 reflDir = reflect(-viewDir, n);
                float3 probe = GlossyEnvironmentReflection(
                    reflDir, wp, s.rough, 1.0);
                col += probe * lerp(0.04, 1.0, fres5)
                     * (1.0 - s.rough) * (1.0 - s.rough);
            }

            col = MixFog(col, input.fogFactor);
            return half4(col, 1.0);
            }

            ENDHLSL
        }

        // Shadow casting, replacing original FallBack "Diffuse"
        // caster. Cull [_Cull] honoured: two-sided rug casts
        // from both faces, one-sided casts as original.
        Pass
        {
            Name "ShadowCaster"
            Tags { "LightMode"="ShadowCaster" }
            ZWrite On
            ZTest LEqual
            ColorMask 0
            Cull [_Cull]

            HLSLPROGRAM
            #pragma vertex vert
            #pragma fragment frag
            #pragma target 3.5
            #pragma multi_compile_instancing
            #pragma multi_compile_vertex _ _CASTING_PUNCTUAL_LIGHT_SHADOW
            #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Core.hlsl"
            #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Shadows.hlsl"
            CBUFFER_START(UnityPerMaterial)
                float _Pattern; float _Weave; float _UVScale;
                float _PatternScale; float _Rotation; float _Seed;
                float4 _ColorA; float4 _ColorB; float4 _ColorC;
                float4 _EdgeColor; float _BorderWidth;
                float _Variation; float _PileHeight; float _Sheen;
                float _Fuzz; float _WeaveStrength; float _Roughness;
                float _Wear; float _Dirt; float _Fade;
                float _Projection; float _TriplanarSharpness;
                float _BakeMode; float _BakeTiles;
            CBUFFER_END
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

        // Camera depth texture on Windows (Quest opaque/depth
        // OFF, unused there). Never reads the depth texture.
        // Cull [_Cull] honoured as in Forward.
        Pass
        {
            Name "DepthOnly"
            Tags { "LightMode"="DepthOnly" }
            ZWrite On
            ColorMask R
            Cull [_Cull]

            HLSLPROGRAM
            #pragma vertex vert
            #pragma fragment frag
            #pragma target 3.5
            #pragma multi_compile_instancing
            #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Core.hlsl"
            CBUFFER_START(UnityPerMaterial)
                float _Pattern; float _Weave; float _UVScale;
                float _PatternScale; float _Rotation; float _Seed;
                float4 _ColorA; float4 _ColorB; float4 _ColorC;
                float4 _EdgeColor; float _BorderWidth;
                float _Variation; float _PileHeight; float _Sheen;
                float _Fuzz; float _WeaveStrength; float _Roughness;
                float _Wear; float _Dirt; float _Fade;
                float _Projection; float _TriplanarSharpness;
                float _BakeMode; float _BakeTiles;
            CBUFFER_END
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
    CustomEditor "CarpetFabricAltspaceShaderGUI"
    FallBack Off
}
