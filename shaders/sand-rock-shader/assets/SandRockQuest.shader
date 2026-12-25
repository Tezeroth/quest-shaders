// ============================================================================
// Quest/SandRock - sand over cracked rock with parallax occlusion mapping
// (POM), for VRChat standalone Quest, Unity 2022.3 Built-in RP (BIRP).
// Wind-rippled, grainy sand on top; patches where the sand has blown /
// worn away reveal cracked, stratified rock below the surface, raymarched
// with POM so cracks and strata sit in relief and shift with head motion.
// No GrabPass, no depth texture, no external textures (all procedural).
// Reflection probe (unity_SpecCube0) + one directional light (ForwardBase).
//
// AI IMPLEMENTATION NOTES (for an AI assistant working in the Unity project)
// ----------------------------------------------------------------------------
// - Geometry: any static environment surface - ground plane, dune, canyon
//   floor/walls, beach rock, terrain, ruins. No subdivision needed; detail
//   is procedural per-pixel. Normals required.
// - Projection: _Triplanar defaults ON. Sand/rock usually goes on static
//   environment geometry whose UVs would stretch/smear a UV-mapped pattern,
//   so triplanar projects the procedural fields from world space (metres)
//   on the X/Y/Z planes, blended by pow(abs(worldNormal),
//   _TriplanarSharpness). No usable UVs or tangents needed in this mode.
//   World-space pattern means STATIC geometry only: on a moving object the
//   pattern would swim. Turn _Triplanar OFF for a flat plane with clean
//   authored UVs: cheaper, exact _UvScale control. UV mode needs tangents
//   + UVs; set _UvScale so UV units read as metres (20 m plane, UV 0-1 ->
//   20). If the mesh has no tangents, enable "Tangents: Calculate
//   Mikktspace" on import, or the parallax direction will be wrong.
// - Triplanar cost choice: sand mask + sand normal detail are sampled on
//   all three axes and blended (axes with weight < 0.01 are skipped, so a
//   flat floor pays for one axis). POM raymarch runs ONCE, on the dominant
//   axis only, rather than tripling the most expensive part; expect the
//   parallax direction to follow the dominant axis near blend seams.
//   Grain/sparkle also use the dominant axis. _TriplanarScale (default 1,
//   range 0.1-4) resizes the whole pattern; at 1 pattern coordinates are
//   world metres. _TriplanarSharpness defaults to 6 (range 1-16).
// - Axes: Unity left-handed, Y-up. Ripples run across _RippleDirection
//   (degrees in the pattern plane; in triplanar mode the pattern plane is
//   the dominant world axis plane, so on flat ground direction is XZ).
// - Rendering: RenderType Opaque, Queue Geometry, ForwardBase, scene fog
//   applied. No Cull/ZWrite state set, so Unity defaults apply (Cull Back,
//   ZWrite On) - inside faces of open geometry will not draw. One
//   directional light only (the VRChat Quest norm) + ambient/SH term.
// - Colours are material properties: _SandColor, _SandShadowColor (ripple
//   troughs / grain shadow), _RockLightColor, _RockDarkColor (strata /
//   depth), _CrackColor, _SparkleColor (mica glints, sun spec, probe tint).
// - Cost: POM raymarch is the expensive part. _PomSteps defaults to 12
//   (range 4-16, hard-capped loop 16); use 8-12 on Quest. Cost scales with
//   screen coverage where the rock mask is above zero; fully sand-covered
//   pixels (mask <= 0.001) skip the march. Lower steps before depth.
// - Optimisation pass (default look unchanged, no new properties, no
//   precision change): the sand height at the dominant/UV point is reused
//   instead of recomputed, and features set to exactly 0 now skip their
//   work (ripple, grain, sand normal, sparkle, cracks, strata, reflection
//   probe, specular). Each gate only removes a term that was multiplied
//   by that exact 0, so output is identical at every value. At the
//   defaults none of the zero gates fire; only the reuse saves work.
//   Existing precision is untouched: half uniforms, fixed colours, float
//   positions/noise/hash. No half precision was added.
// - Reflection: bake/place a reflection probe over the surface for the
//   rock sheen. Without a probe, unity_SpecCube0 falls back to the scene
//   default reflection. Sand is near-matte; probe/spec mainly lift rock.
// - Pairing pieces (separate from this shader): blowing-sand particles,
//   footstep audio, heat shimmer. None belongs in this shader.
// Verification status: NOT compiled in Unity 2022.3, NOT frame-time tested
// on Quest 3 at time of writing. Check console on import.
// ============================================================================
Shader "Quest/SandRock"
{
    Properties
    {
        [Header(Colours)]
        _SandColor ("Sand colour", Color) = (0.851,0.686,0.435,1)
        _SandShadowColor ("Sand shadow / trough colour", Color) = (0.561,0.412,0.243,1)
        _RockLightColor ("Rock light colour", Color) = (0.545,0.451,0.373,1)
        _RockDarkColor ("Rock dark / strata colour", Color) = (0.290,0.231,0.184,1)
        _CrackColor ("Crack colour", Color) = (0.145,0.110,0.086,1)
        _SparkleColor ("Sparkle / reflection tint", Color) = (1,0.965,0.886,1)
        [Header(Sand mask)]
        _SandCoverage ("Sand coverage (rock shows above)", Range(0.15,0.85)) = 0.52
        _PatchScale ("Patch scale (per metre)", Range(0.05,1.2)) = 0.22
        _PatchSoftness ("Patch edge softness", Range(0.01,0.3)) = 0.06
        _EdgeCrumble ("Crumbled sand lip at patch edge", Range(0,1)) = 0.7
        _Seed ("Pattern seed", Range(0,20)) = 3
        [Header(Sand surface)]
        _RippleScale ("Ripple scale (per metre)", Range(0.5,20)) = 5
        _RippleAmount ("Ripple amount", Range(0,2.5)) = 1
        _RippleDirection ("Ripple direction (degrees)", Range(0,360)) = 35
        _RippleSharpness ("Ripple crest sharpness", Range(0.5,4)) = 1.6
        _GrainAmount ("Sand grain amount", Range(0,2.5)) = 1
        _SandNormal ("Sand normal detail", Range(0,2.5)) = 1
        _SandSparkle ("Mica sparkle", Range(0,2.5)) = 0.6
        [Header(Rock parallax)]
        _PomDepth ("POM depth", Range(0,0.6)) = 0.2
        _PomSteps ("POM steps (Quest 8-12)", Range(4,16)) = 12
        _RockScale ("Rock feature scale", Range(0.3,3)) = 1
        [Header(Rock detail)]
        _CrackAmount ("Cracks", Range(0,1.5)) = 1
        _CrackWidth ("Crack width", Range(0.02,0.3)) = 0.09
        _StrataAmount ("Strata banding", Range(0,1.5)) = 0.7
        _StrataScale ("Strata scale", Range(0.5,10)) = 3
        _DepthTint ("Depth colour strength", Range(0,2)) = 1
        [Header(Reflection)]
        _ReflectionStrength ("Reflection strength", Range(0,2)) = 0.5
        _Roughness ("Reflection roughness", Range(0,1)) = 0.55
        _FresnelPower ("Fresnel power", Range(1,8)) = 5
        _Specular ("Sun specular (rock sheen)", Range(0,2)) = 0.6
        [Header(Projection)]
        [Toggle] _Triplanar ("Triplanar projection (static env, no UVs)", Float) = 1
        _TriplanarSharpness ("Triplanar blend sharpness", Range(1,16)) = 6
        _TriplanarScale ("Triplanar world scale", Range(0.1,4)) = 1
        [Header(Scene)]
        _SunIntensity ("Sun intensity", Range(0,2)) = 1
        _UvScale ("UV scale (metres across UV 0-1, UV mode)", Range(0.1,200)) = 20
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

            fixed4 _SandColor,_SandShadowColor,_RockLightColor,_RockDarkColor,_CrackColor,_SparkleColor;
            half _SandCoverage,_PatchScale,_PatchSoftness,_EdgeCrumble,_Seed;
            half _RippleScale,_RippleAmount,_RippleDirection,_RippleSharpness;
            half _GrainAmount,_SandNormal,_SandSparkle;
            half _PomDepth,_PomSteps,_RockScale;
            half _CrackAmount,_CrackWidth,_StrataAmount,_StrataScale,_DepthTint;
            half _ReflectionStrength,_Roughness,_FresnelPower,_Specular;
            half _SunIntensity,_UvScale;
            half _Triplanar,_TriplanarSharpness,_TriplanarScale;

            struct appdata { float4 vertex:POSITION; float3 normal:NORMAL; float4 tangent:TANGENT; float2 uv:TEXCOORD0; };
            struct v2f {
                float4 pos:SV_POSITION; float2 uv:TEXCOORD0;
                float3 worldPos:TEXCOORD1;
                float3 tspace0:TEXCOORD2; float3 tspace1:TEXCOORD3; float3 tspace2:TEXCOORD4;
                UNITY_FOG_COORDS(5)
            };
            v2f vert(appdata v){
                v2f o;
                o.pos=UnityObjectToClipPos(v.vertex);
                o.uv=v.uv;
                o.worldPos=mul(unity_ObjectToWorld,v.vertex).xyz;
                float3 wNormal=UnityObjectToWorldNormal(v.normal);
                float3 wTangent=UnityObjectToWorldDir(v.tangent.xyz);
                float3 wBitangent=cross(wNormal,wTangent)*v.tangent.w;
                o.tspace0=float3(wTangent.x,wBitangent.x,wNormal.x);
                o.tspace1=float3(wTangent.y,wBitangent.y,wNormal.y);
                o.tspace2=float3(wTangent.z,wBitangent.z,wNormal.z);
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
                [unroll] for(int i=0;i<4;i++){ s+=a*vnoise(p); p=p*2.03+float2(17.3,9.1); a*=0.5; }
                return s;
            }
            float2 voro(float2 p){
                float2 ip=floor(p),fp=frac(p); float f1=8.0,f2=8.0;
                [unroll] for(int j=-1;j<=1;j++) [unroll] for(int i=-1;i<=1;i++){
                    float2 g=float2(i,j);
                    float2 o=float2(hash21(ip+g),hash21(ip+g+31.7));
                    float2 r=g+o-fp; float d=dot(r,r);
                    if(d<f1){f2=f1;f1=d;} else if(d<f2){f2=d;}
                }
                return float2(sqrt(f1),sqrt(f2)-sqrt(f1));
            }
            // sand height: wind ripples (asymmetric crests, warped) + grain
            float sandHeight(float2 p){
                float rip=0.0;
                if(_RippleAmount!=0.0){
                    float ang=radians(_RippleDirection);
                    float2 dir=float2(cos(ang),sin(ang));
                    float warp=(fbm(p*1.3+_Seed)-0.5)*1.6;
                    float ph=dot(p,dir)*_RippleScale+warp;
                    rip=pow(0.5+0.5*sin(ph*6.28318),_RippleSharpness);
                }
                float grain=0.0;
                if(_GrainAmount!=0.0)
                    grain=vnoise(p*70.0)*0.6+vnoise(p*160.0)*0.4;
                return rip*0.10*_RippleAmount+grain*0.03*_GrainAmount
                     +fbm(p*3.0)*0.05;
            }
            // rock height: 1 = surface, cracks cut deep, strata step down
            float rockHeight(float2 p){
                float base=0.78+0.22*fbm(p*1.6+_Seed*1.7);
                float crack=0.0;
                if(_CrackAmount!=0.0){
                    float2 vo=voro(p*2.2+_Seed*3.1);
                    crack=smoothstep(_CrackWidth,0.0,vo.y)*_CrackAmount;
                }
                float strata=0.0;
                if(_StrataAmount!=0.0)
                    strata=0.5+0.5*sin((p.y*_StrataScale+fbm(p*2.0)*2.5)*6.28318);
                float fine=0.08*vnoise(p*16.0);
                return clamp(base-crack*0.6-strata*0.10*_StrataAmount+fine-0.04,0.02,1.0);
            }
            float patchField(float2 p){
                return fbm(p*_PatchScale+_Seed*7.7)*0.75
                     +0.25*fbm(p*_PatchScale*3.1-_Seed);
            }
            float2 axisCoords(float3 wp,int axis){
                return axis==0?wp.zy:(axis==1?wp.xz:wp.xy);
            }
            float3 axisU(int axis){ return axis==0?float3(0,0,1):float3(1,0,0); }
            float3 axisV(int axis){ return axis==1?float3(0,0,1):float3(0,1,0); }
            fixed4 frag(v2f i):SV_Target{
                float3 V=normalize(_WorldSpaceCameraPos-i.worldPos);
                float3 Nworld=normalize(float3(i.tspace0.z,i.tspace1.z,i.tspace2.z));
                float3 sunDir=normalize(_WorldSpaceLightPos0.xyz);
                fixed3 sunCol=_LightColor0.rgb*_SunIntensity;
                fixed3 ambient=UNITY_LIGHTMODEL_AMBIENT.rgb;

                float2 p; float3 T,B,Nsurf,viewTan;
                float3 triW=float3(0,1,0); float patchF; int domAxis=1;
                if(_Triplanar>0.5){
                    triW=pow(abs(Nworld),_TriplanarSharpness);
                    triW/=max(triW.x+triW.y+triW.z,1e-4);
                    int dom=triW.x>triW.y?(triW.x>triW.z?0:2):(triW.y>triW.z?1:2);
                    domAxis=dom;
                    T=axisU(dom); B=axisV(dom);
                    Nsurf=dom==0?float3(sign(Nworld.x),0,0)
                         :(dom==1?float3(0,sign(Nworld.y),0):float3(0,0,sign(Nworld.z)));
                    p=axisCoords(i.worldPos,dom)*_TriplanarScale;
                    viewTan=float3(dot(T,V),dot(B,V),dot(Nsurf,V));
                    patchF=0.0; float wsum=0.0;
                    [unroll] for(int a=0;a<3;a++){
                        float w=a==0?triW.x:(a==1?triW.y:triW.z);
                        if(w<0.01) continue;
                        patchF+=w*patchField(axisCoords(i.worldPos,a)*_TriplanarScale);
                        wsum+=w;
                    }
                    patchF/=max(wsum,0.001);
                } else {
                    T=float3(i.tspace0.x,i.tspace1.x,i.tspace2.x);
                    B=float3(i.tspace0.y,i.tspace1.y,i.tspace2.y);
                    Nsurf=Nworld;
                    p=i.uv*_UvScale;
                    viewTan=float3(dot(T,V),dot(B,V),dot(Nsurf,V));
                    patchF=patchField(p);
                }
                float rockMask=smoothstep(_SandCoverage-_PatchSoftness,
                                          _SandCoverage+_PatchSoftness,patchF);
                float rim=smoothstep(0.14,0.0,abs(patchF-_SandCoverage))*_EdgeCrumble;

                fixed3 col;
                if(rockMask<0.999){
                    float e=0.035;
                    float3 N; float hgt=0.0;
                    if(_SandNormal==0.0){
                        // perturb/nTan would be exactly zero; N is the
                        // geometric normal in both modes (Nsurf==Nworld in UV)
                        N=normalize(Nworld);
                        hgt=sandHeight(p);
                    } else if(_Triplanar>0.5){
                        float3 perturb=float3(0,0,0); float wsum=0.0;
                        [unroll] for(int a=0;a<3;a++){
                            float w=a==0?triW.x:(a==1?triW.y:triW.z);
                            if(w<0.01) continue;
                            float2 pa=axisCoords(i.worldPos,a)*_TriplanarScale;
                            float h0=sandHeight(pa);
                            if(a==domAxis) hgt=h0; // pa==p on dominant axis
                            float hx=sandHeight(pa+float2(e,0));
                            float hz=sandHeight(pa+float2(0,e));
                            perturb+=w*(-(axisU(a)*(hx-h0)+axisV(a)*(hz-h0))/e
                                        *0.35*_SandNormal);
                            wsum+=w;
                        }
                        N=normalize(Nworld+perturb/max(wsum,0.001));
                    } else {
                        float h0=sandHeight(p);
                        hgt=h0;
                        float hx=sandHeight(p+float2(e,0));
                        float hz=sandHeight(p+float2(0,e));
                        float3 nTan=normalize(float3(-(hx-h0)/e*0.35*_SandNormal,
                                                     -(hz-h0)/e*0.35*_SandNormal,1.0));
                        N=normalize(T*nTan.x+B*nTan.y+Nsurf*nTan.z);
                    }
                    float dif=max(dot(N,sunDir),0.0);
                    fixed3 sandBase=lerp(_SandShadowColor.rgb,_SandColor.rgb,
                        clamp(0.35+hgt*4.0,0.0,1.0));
                    if(_GrainAmount!=0.0)
                        sandBase*=0.90+0.18*vnoise(p*90.0)*_GrainAmount;
                    else
                        sandBase*=0.90;
                    sandBase*=0.94+0.10*fbm(p*1.6+4.0);
                    fixed3 sand=sandBase*(ambient+sunCol*dif);
                    if(_SandSparkle!=0.0){
                        float2 cell=floor(p*110.0);
                        float g=hash21(cell);
                        float3 gn=normalize(float3(hash21(cell+1.3)-0.5,1.4,hash21(cell+2.9)-0.5));
                        float3 gnW=normalize(T*gn.x+Nsurf*gn.y+B*gn.z);
                        float glint=pow(max(dot(reflect(-sunDir,gnW),V),0.0),40.0)*step(0.94,g);
                        sand+=_SparkleColor.rgb*glint*_SandSparkle*1.6*sunCol;
                    }
                    col=sand;
                } else col=0;

                if(rockMask>0.001){
                    float2 rp=p*_RockScale;
                    float2 viewXY=viewTan.xy/max(viewTan.z,0.12);
                    float steps=max(_PomSteps,1.0);
                    float2 delta=viewXY*_PomDepth/steps;
                    float2 cur=rp; float layer=1.0; float dl=1.0/steps;
                    float h=rockHeight(cur);
                    [loop] for(int s=0;s<16;s++){
                        if(float(s)>=steps) break;
                        if(layer<=h) break;
                        cur-=delta; layer-=dl; h=rockHeight(cur);
                    }
                    float2 prev=cur+delta; float hPrev=rockHeight(prev);
                    float denom=(hPrev-(layer+dl))-(h-layer);
                    float w=denom!=0.0?clamp((hPrev-(layer+dl))/denom,0.0,1.0):0.5;
                    float2 hit=lerp(prev,cur,w);
                    float depth=1.0-clamp(lerp(layer+dl,layer,w),0.0,1.0);
                    float crackLine=0.0;
                    if(_CrackAmount!=0.0){
                        float2 vo=voro(hit*2.2+_Seed*3.1);
                        crackLine=smoothstep(_CrackWidth,0.0,vo.y)*_CrackAmount;
                    }
                    float strata=0.0;
                    if(_StrataAmount!=0.0)
                        strata=0.5+0.5*sin((hit.y*_StrataScale+fbm(hit*2.0)*2.5)*6.28318);
                    fixed3 base=lerp(_RockLightColor.rgb,_RockDarkColor.rgb,
                        clamp(depth*_DepthTint*0.7+strata*0.45*_StrataAmount
                              +0.25*fbm(hit*2.4),0.0,1.0));
                    base*=0.88+0.22*vnoise(hit*40.0);
                    base=lerp(base,_CrackColor.rgb,clamp(crackLine,0.0,1.0)*0.9);
                    // settled sand dust in shallow rock hollows
                    base=lerp(base,_SandColor.rgb,
                        smoothstep(0.35,0.05,depth)*0.25*(1.0-crackLine));
                    float e=0.05;
                    float hx=rockHeight(hit+float2(e,0))-rockHeight(hit-float2(e,0));
                    float hz=rockHeight(hit+float2(0,e))-rockHeight(hit-float2(0,e));
                    float3 nTan=normalize(float3(-hx*1.8,-hz*1.8,1.0));
                    float3 N=normalize(T*nTan.x+B*nTan.y+Nsurf*nTan.z);
                    float dif=max(dot(N,sunDir),0.0);
                    float ao=1.0-depth*0.45-clamp(crackLine,0.0,1.0)*0.35;
                    fixed3 rock=base*(ambient+sunCol*dif)*ao;
                    if(_ReflectionStrength!=0.0){
                        float fres=pow(1.0-max(dot(N,V),0.0),_FresnelPower);
                        float3 reflDir=reflect(-V,N);
                        fixed3 probe=DecodeHDR(UNITY_SAMPLE_TEXCUBE_LOD(unity_SpecCube0,reflDir,_Roughness*6.0),
                                               unity_SpecCube0_HDR);
                        rock=lerp(rock,probe*_SparkleColor.rgb,
                                  clamp((0.04+fres)*_ReflectionStrength,0.0,1.0)
                                  *(1.0-clamp(crackLine,0.0,1.0)));
                    }
                    if(_Specular!=0.0){
                        float spec=pow(max(dot(reflect(-sunDir,N),V),0.0),90.0);
                        rock+=_SparkleColor.rgb*spec*sunCol*_Specular;
                    }
                    col=lerp(col,rock,rockMask);
                }
                // crumbled darker sand lip around patch edges
                col=lerp(col,_SandShadowColor.rgb*(ambient+sunCol*0.8),
                         rim*(1.0-rockMask)*0.55);
                fixed4 outCol=fixed4(col,1.0);
                UNITY_APPLY_FOG(i.fogCoord,outCol);
                return outCol;
            }
            ENDCG
        }
    }
    FallBack "Diffuse"
}
