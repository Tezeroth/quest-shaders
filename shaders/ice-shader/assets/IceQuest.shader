// ============================================================================
// Quest/Ice - snow-covered ice with parallax occlusion mapped (POM) dark blue
// ice underneath, for VRChat standalone Quest, Unity 2022.3 Built-in RP.
// Snow layer on top; puddle-like clear patches in the snow mask reveal POM
// ice below the surface. No GrabPass, no depth texture, no external textures
// (all procedural). Reflection probe (unity_SpecCube0) on exposed ice.
//
// AI IMPLEMENTATION NOTES (for an AI assistant working in the Unity project)
// ----------------------------------------------------------------------------
// - Projection: _Triplanar defaults ON. Ice usually goes on static
//   environment geometry (rocks, banks, walls, terrain) whose UVs would
//   stretch/smear a UV-mapped pattern, so triplanar projects the procedural
//   fields from world space (metres) on the X/Y/Z planes, blended by
//   pow(abs(worldNormal), _TriplanarSharpness). No usable UVs or tangents
//   needed in this mode (normals still required). World-space pattern means
//   STATIC geometry only: on a moving object the pattern would swim.
//   Turn _Triplanar OFF for a flat lake plane with clean authored UVs:
//   cheaper, exact _UvScale control. UV mode needs tangents + UVs; set
//   _UvScale so UV units read as metres (20 m plane, UV 0-1 -> 20). If the
//   mesh has no tangents, enable "Tangents: Calculate Mikktspace" on
//   import, or the parallax direction will be wrong.
// - Triplanar cost choice: snow mask + snow normal detail are sampled on
//   all three axes and blended (axes with weight < 0.01 are skipped, so a
//   flat floor pays for one axis). POM raymarch runs ONCE, on the dominant
//   axis only, rather than tripling the most expensive part; expect the
//   parallax direction to follow the dominant axis near blend seams.
//   Grain/drift/sparkle also use the dominant axis. _TriplanarScale
//   (default 1, range 0.1-4) resizes the whole pattern; at 1 the pattern
//   coordinates are world metres. _TriplanarSharpness defaults to 6
//   (range 1-16); higher = harder axis transitions.
// - Rendering: RenderType Opaque, Queue Geometry, ForwardBase, scene fog
//   applied. No Cull/ZWrite state is set, so Unity defaults apply
//   (Cull Back, ZWrite On) - inside faces of open geometry will not draw.
// - Colours are material properties: _SnowColor, _ShallowColor,
//   _DeepColor, _CrackColor (cracks/bubbles/trapped air) and
//   _SparkleColor (snow glints, sun specular and reflection tint).
// - Ice detail field: Crystal Gem style, NO voronoi. The height base is a
//   ridged surfHeight() in the Crystal Gem style; cracks are ridged
//   inclusion veins (1-|2n-1|)^6 from a 2-octave value-noise fbm with the
//   Crystal Gem 0.65/0.35 weights; bubbles are soft cloudy inclusions
//   from a second, offset fbm of the same kind. One height evaluation is
//   32 hashes (surfHeight 16 + vein fbm 8 + cloud fbm 8), or 16 with
//   _CrackAmount and _BubbleAmount both at 0 (fields gated, see below).
// - Cost: POM raymarch is the expensive part. _PomSteps defaults to 12
//   (range 4-16); use 8-12 on Quest. Cost scales with screen coverage
//   where the ice mask is above zero; fully snow-covered pixels
//   (mask <= 0.001) skip the march. Avoid huge full-screen ice areas
//   at grazing angles if frame time suffers; lower steps before depth.
// - Reflection: bake/place a reflection probe over the ice. Without a
//   probe affecting the renderer, unity_SpecCube0 falls back to the
//   scene default reflection, which may not match the local surroundings.
// - Pairing pieces (separate from this shader): footstep crunch audio,
//   slippery movement feel, crack decals, breath fog. None of that
//   belongs in this shader; check current VRChat Udon player-movement
//   API exposure before assuming any particular call is available.
// - Performance (optimisation pass): default look/behaviour is intended to
//   be unchanged. The POM refinement reuses the height already computed at
//   the previous march position instead of evaluating iceHeight(prev)
//   again (identical value, one fewer height evaluation per ice pixel
//   whenever the march takes at least one step). Zero-settings now skip
//   their work: _SnowNormal=0 skips the snow gradient, _SnowSparkle=0
//   skips the glint hashes, _ReflectionStrength=0 skips the probe sample,
//   and _CrackAmount=0 with _BubbleAmount=0 skips the crystal vein /
//   cloud fields in iceHeight and at the hit point; in each case the skipped term was
//   multiplied by 0, so output is unchanged. _PerfSingleAxisSnow is an
//   opt-in quality trade-off, OFF by default: in triplanar mode the snow
//   mask and snow normal use the dominant axis only instead of blending
//   up to three axes, which can show seams where the dominant axis flips
//   on angled geometry. No half precision was added; existing half/fixed
//   declarations are untouched. No new shader keywords/variants: toggles
//   stay runtime uniform branches, so saved materials keep working.
// Verification status: NOT compiled in Unity 2022.3, NOT frame-time tested
// on Quest 3 at time of writing, and the optimisation pass above has not
// been baseline-tested against the previous version yet. Check console on
// import and compare the default look before enabling the opt-in toggle.
// ============================================================================
Shader "Quest/Ice"
{
    Properties
    {
        [Header(Colours)]
        _SnowColor ("Snow colour", Color) = (0.957,0.969,0.984,1)
        _ShallowColor ("Shallow ice colour", Color) = (0.180,0.498,0.659,1)
        _DeepColor ("Deep ice colour", Color) = (0.024,0.157,0.247,1)
        _CrackColor ("Crack / bubble tint", Color) = (0.749,0.902,0.961,1)
        _SparkleColor ("Sparkle / reflection tint", Color) = (1,1,1,1)
        [Header(Snow mask)]
        _SnowCoverage ("Snow coverage (ice shows above)", Range(0.15,0.85)) = 0.46
        _PatchScale ("Patch scale (per metre)", Range(0.05,1.2)) = 0.26
        _PatchSoftness ("Patch edge softness", Range(0.01,0.3)) = 0.07
        _EdgeFrost ("Frosty rim", Range(0,1)) = 0.6
        _Seed ("Pattern seed", Range(0,20)) = 3
        [Header(Snow surface)]
        _SnowNormal ("Snow normal detail", Range(0,2.5)) = 1
        _SnowSparkle ("Snow sparkle", Range(0,2.5)) = 1
        [Header(Ice parallax)]
        _PomDepth ("POM depth", Range(0,0.6)) = 0.22
        _PomSteps ("POM steps (Quest 8-12)", Range(4,16)) = 12
        _IceScale ("Ice feature scale", Range(0.3,3)) = 1
        [Header(Ice detail)]
        _CrackAmount ("Cracks", Range(0,1.5)) = 1
        _BubbleAmount ("Bubbles", Range(0,1.5)) = 0.8
        _DepthTint ("Depth colour strength", Range(0,2)) = 1
        [Header(Reflection)]
        _ReflectionStrength ("Reflection strength", Range(0,2)) = 1
        _Roughness ("Reflection roughness", Range(0,1)) = 0.25
        _FresnelPower ("Fresnel power", Range(1,8)) = 5
        [Header(Projection)]
        [Toggle] _Triplanar ("Triplanar projection (static env, no UVs)", Float) = 1
        _TriplanarSharpness ("Triplanar blend sharpness", Range(1,16)) = 6
        _TriplanarScale ("Triplanar world scale", Range(0.1,4)) = 1
        [Header(Scene)]
        _SunIntensity ("Sun intensity", Range(0,2)) = 1
        _UvScale ("UV scale (metres across UV 0-1, UV mode)", Range(0.1,200)) = 20
        [Header(Performance)]
        [Toggle] _PerfSingleAxisSnow ("Performance: single-axis snow (opt-in)", Float) = 0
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

            fixed4 _SnowColor,_ShallowColor,_DeepColor,_CrackColor,_SparkleColor;
            half _SnowCoverage,_PatchScale,_PatchSoftness,_EdgeFrost,_Seed;
            half _SnowNormal,_SnowSparkle;
            half _PomDepth,_PomSteps,_IceScale;
            half _CrackAmount,_BubbleAmount,_DepthTint;
            half _ReflectionStrength,_Roughness,_FresnelPower;
            half _SunIntensity,_UvScale;
            half _Triplanar,_TriplanarSharpness,_TriplanarScale;
            half _PerfSingleAxisSnow;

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
            // Crystal Gem style detail field, adapted to this 2D POM field
            // with the existing vnoise (no voronoi anywhere). One vnoise is
            // 4 hashes, so one fbm2 is 8 hashes.
            // 2-octave fbm with the Crystal Gem weights (0.65 / 0.35).
            float fbm2(float2 p){
                return vnoise(p)*0.65+vnoise(p*2.13)*0.35;
            }
            // surfHeight in the Crystal Gem style, in 2D: fbm base +
            // ridged crystalline grain squared + fine grain = 16 hashes.
            float surfHeight(float2 p){
                float n=fbm2(p);
                float r=1.0-abs(vnoise(p*2.71+13.1)*2.0-1.0);
                float g=vnoise(p*5.3+27.7);
                return n*0.55+r*r*0.30+g*0.15;
            }
            // Inclusion fields at one point, shared by iceHeight and the
            // hit-point colouring so both read the identical field:
            // .x = ridged inclusion vein (1-|2n-1|)^6 by multiply chain
            // (the Crystal Gem vein power), the fracture term;
            // .y = second, offset fbm, the soft cloudy-inclusion term.
            // 8 + 8 = 16 hashes.
            float2 iceFields(float2 p){
                float n=fbm2(p);
                float vein=1.0-abs(n*2.0-1.0);
                float vein2=vein*vein;
                float vein6=vein2*vein2*vein2;
                return float2(vein6,fbm2(p+float2(23.7,11.3)));
            }
            // 1 = surface, lower = deeper. Vein fractures cut down,
            // cloudy inclusions dome up, over a surfHeight base.
            // Hash cost: 32 (surfHeight 16 + fields 16); 16 when the
            // fields are gated off (cracks and bubbles both at 0).
            float iceHeight(float2 p){
                float base=0.70+0.30*surfHeight(p*1.4+_Seed);
                float crack=0.0; float bubble=0.0;
                // Gated: with cracks and bubbles both at 0 both terms are
                // multiplied by 0, so skipping the fields is identical.
                if(_CrackAmount>0.0 || _BubbleAmount>0.0){
                    float2 f=iceFields(p*2.6+_Seed*3.1);
                    crack=f.x*_CrackAmount;
                    bubble=smoothstep(0.58,0.88,f.y)*_BubbleAmount;
                }
                return clamp(base-crack*0.55+bubble*0.18,0.02,1.0);
            }
            // snow coverage field: puddle-like clear patches
            float patchField(float2 p){
                return fbm(p*_PatchScale+_Seed*7.7)*0.75
                     +0.25*fbm(p*_PatchScale*3.1-_Seed);
            }
            // triplanar axis frames: 0 = X plane (coords zy), 1 = Y (xz), 2 = Z (xy)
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

                // Surface frame (T,B,Nsurf) + pattern coords p in metres.
                // UV mode: authored tangents/UVs. Triplanar: world-space
                // projection, dominant axis frame for POM/detail, blended
                // sampling for mask + snow normal (see header notes).
                float2 p; float3 T,B,Nsurf,viewTan;
                float3 triW=float3(0,1,0); float patch;
                if(_Triplanar>0.5){
                    triW=pow(abs(Nworld),_TriplanarSharpness);
                    triW/=max(triW.x+triW.y+triW.z,1e-4);
                    int dom=triW.x>triW.y?(triW.x>triW.z?0:2):(triW.y>triW.z?1:2);
                    T=axisU(dom); B=axisV(dom);
                    Nsurf=dom==0?float3(sign(Nworld.x),0,0)
                         :(dom==1?float3(0,sign(Nworld.y),0):float3(0,0,sign(Nworld.z)));
                    p=axisCoords(i.worldPos,dom)*_TriplanarScale;
                    viewTan=float3(dot(T,V),dot(B,V),dot(Nsurf,V));
                    if(_PerfSingleAxisSnow>0.5){
                        // Opt-in performance mode: dominant axis only
                        // (p already holds its coords). Seams possible
                        // where the dominant axis flips.
                        patch=patchField(p);
                    } else {
                        // triplanar-blended snow mask, skip negligible axes
                        patch=0.0; float wsum=0.0;
                        [unroll] for(int a=0;a<3;a++){
                            float w=a==0?triW.x:(a==1?triW.y:triW.z);
                            if(w<0.01) continue;
                            patch+=w*patchField(axisCoords(i.worldPos,a)*_TriplanarScale);
                            wsum+=w;
                        }
                        patch/=max(wsum,0.001);
                    }
                } else {
                    T=float3(i.tspace0.x,i.tspace1.x,i.tspace2.x);
                    B=float3(i.tspace0.y,i.tspace1.y,i.tspace2.y);
                    Nsurf=Nworld;
                    p=i.uv*_UvScale;                    // metres
                    viewTan=float3(dot(T,V),dot(B,V),dot(Nsurf,V));
                    patch=patchField(p);
                }
                float iceMask=smoothstep(_SnowCoverage-_PatchSoftness,
                                         _SnowCoverage+_PatchSoftness,patch);
                float rim=smoothstep(0.16,0.0,abs(patch-_SnowCoverage))*_EdgeFrost;

                fixed3 col;
                if(iceMask<0.999){
                    // snow: normal perturbation from noise gradient.
                    // Triplanar: per-axis gradients blended by triW (axes
                    // under 1% weight skipped); UV: single tangent-space tap.
                    float e=0.06;
                    float3 N;
                    if(_SnowNormal<=0.0){
                        // Gated: the perturbation is multiplied by
                        // _SnowNormal, so at 0 the normal is exactly the
                        // surface normal and the gradient can be skipped.
                        N=Nworld;
                    } else if(_Triplanar>0.5 && _PerfSingleAxisSnow<0.5){
                        float3 perturb=float3(0,0,0); float wsum=0.0;
                        [unroll] for(int a=0;a<3;a++){
                            float w=a==0?triW.x:(a==1?triW.y:triW.z);
                            if(w<0.01) continue;
                            float2 pa=axisCoords(i.worldPos,a)*_TriplanarScale;
                            float h0=fbm(pa*6.0);
                            float hx=fbm(pa*6.0+float2(e,0));
                            float hz=fbm(pa*6.0+float2(0,e));
                            perturb+=w*(-(axisU(a)*(hx-h0)+axisV(a)*(hz-h0))/e
                                        *0.10*_SnowNormal);
                            wsum+=w;
                        }
                        N=normalize(Nworld+perturb/max(wsum,0.001));
                    } else if(_Triplanar>0.5){
                        // Opt-in single-axis snow normal: dominant axis
                        // frame only (T/B), same formula as one blended
                        // axis. Seams possible at axis flips.
                        float h0=fbm(p*6.0);
                        float hx=fbm(p*6.0+float2(e,0));
                        float hz=fbm(p*6.0+float2(0,e));
                        float3 perturb=-(T*(hx-h0)+B*(hz-h0))/e*0.10*_SnowNormal;
                        N=normalize(Nworld+perturb);
                    } else {
                        float h0=fbm(p*6.0);
                        float hx=fbm(p*6.0+float2(e,0));
                        float hz=fbm(p*6.0+float2(0,e));
                        float3 nTan=normalize(float3(-(hx-h0)/e*0.10*_SnowNormal,
                                                     -(hz-h0)/e*0.10*_SnowNormal,1.0));
                        N=normalize(T*nTan.x+B*nTan.y+Nsurf*nTan.z);
                    }
                    float dif=max(dot(N,sunDir),0.0);
                    fixed3 snow=_SnowColor.rgb*(ambient+sunCol*dif);
                    snow*=0.92+0.13*fbm(p*22.0);
                    snow*=0.94+0.10*fbm(p*1.8+4.0);
                    // Gated: the glint term is multiplied by _SnowSparkle,
                    // so at 0 the hashes/pow can be skipped identically.
                    if(_SnowSparkle>0.0){
                        float2 cell=floor(p*90.0);
                        float g=hash21(cell);
                        float3 gn=normalize(float3(hash21(cell+1.3)-0.5,1.4,hash21(cell+2.9)-0.5));
                        float3 gnW=normalize(T*gn.x+Nsurf*gn.y+B*gn.z);
                        float glint=pow(max(dot(reflect(-sunDir,gnW),V),0.0),40.0)*step(0.93,g);
                        snow+=_SparkleColor.rgb*glint*_SnowSparkle*2.2*sunCol;
                    }
                    col=snow;
                } else col=0;

                if(iceMask>0.001){
                    // POM raymarch into the ice (surface frame; in
                    // triplanar mode this is the dominant axis only)
                    float2 ip=p*_IceScale;
                    float2 viewXY=viewTan.xy/max(viewTan.z,0.12);
                    float steps=max(_PomSteps,1.0);
                    float2 delta=viewXY*_PomDepth/steps;
                    float2 cur=ip; float layer=1.0; float dl=1.0/steps;
                    float h=iceHeight(cur);
                    float hPrev=h; bool stepped=false;
                    [loop] for(int s=0;s<16;s++){
                        if(float(s)>=steps) break;
                        if(layer<=h) break;
                        // Cache the height at the position about to be
                        // left: after the loop that position is prev, so
                        // this is exactly iceHeight(prev), evaluated once.
                        hPrev=h; stepped=true;
                        cur-=delta; layer-=dl; h=iceHeight(cur);
                    }
                    float2 prev=cur+delta;
                    if(!stepped) hPrev=iceHeight(prev);
                    float denom=(hPrev-(layer+dl))-(h-layer);
                    float w=denom!=0.0?clamp((hPrev-(layer+dl))/denom,0.0,1.0):0.5;
                    float2 hit=lerp(prev,cur,w);
                    float depth=1.0-clamp(lerp(layer+dl,layer,w),0.0,1.0);
                    float crackLine=0.0; float bubble=0.0;
                    // Gated as in iceHeight: both amounts at 0 makes both
                    // terms 0, so the vein / cloud fields can be skipped
                    // identically. Same iceFields sampling as iceHeight.
                    if(_CrackAmount>0.0 || _BubbleAmount>0.0){
                        float2 f=iceFields(hit*2.6+_Seed*3.1);
                        crackLine=f.x*_CrackAmount;
                        bubble=smoothstep(0.58,0.88,f.y)*_BubbleAmount;
                    }
                    float strata=0.5+0.5*sin(depth*22.0+fbm(hit*3.0)*5.0);
                    fixed3 base=lerp(_ShallowColor.rgb,_DeepColor.rgb,
                        clamp(depth*_DepthTint+0.25*fbm(hit*2.0),0.0,1.0));
                    base*=0.85+0.30*strata*depth;
                    base=lerp(base,_CrackColor.rgb,crackLine*0.85);
                    base=lerp(base,_CrackColor.rgb*1.15,bubble*0.45);
                    float e=0.05;
                    float hx=iceHeight(hit+float2(e,0))-iceHeight(hit-float2(e,0));
                    float hz=iceHeight(hit+float2(0,e))-iceHeight(hit-float2(0,e));
                    float3 nTan=normalize(float3(-hx*1.6,-hz*1.6,1.0));
                    float3 N=normalize(T*nTan.x+B*nTan.y+Nsurf*nTan.z);
                    float dif=max(dot(N,sunDir),0.0);
                    fixed3 ice=base*(ambient+sunCol*dif);
                    // Reflection probe with fresnel. Gated: at strength 0
                    // the lerp factor is 0, so skipping the probe sample
                    // is identical.
                    if(_ReflectionStrength>0.0){
                        float fres=pow(1.0-max(dot(N,V),0.0),_FresnelPower);
                        float3 reflDir=reflect(-V,N);
                        fixed3 probe=DecodeHDR(UNITY_SAMPLE_TEXCUBE_LOD(unity_SpecCube0,reflDir,_Roughness*6.0),
                                               unity_SpecCube0_HDR);
                        ice=lerp(ice,probe*_SparkleColor.rgb,
                                 clamp((0.06+fres)*_ReflectionStrength,0.0,1.0));
                    }
                    float spec=pow(max(dot(reflect(-sunDir,N),V),0.0),220.0);
                    ice+=_SparkleColor.rgb*spec*sunCol*1.8;
                    float air=step(0.985,hash21(floor(hit*60.0)))*depth;
                    ice+=_CrackColor.rgb*air*0.8;
                    col=lerp(col,ice,iceMask);
                }
                col=lerp(col,_SnowColor.rgb*(ambient+sunCol),rim*(1.0-iceMask)*0.7);
                fixed4 outCol=fixed4(col,1.0);
                UNITY_APPLY_FOG(i.fogCoord,outCol);
                return outCol;
            }
            ENDCG
        }
    }
    FallBack "Diffuse"
}
