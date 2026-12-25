// ============================================================================
// Quest/StarryNight - versatile starry-night skybox, VRChat standalone
// Quest 3, Unity 2022.3 Built-in RP (BIRP). Same principle as
// Quest/StormSky: direction-based skybox material. NO geometry, NO mesh,
// NO particles, NO textures required (optional moon texture), NO GrabPass, NO depth texture,
// NO raymarching, NO scripts required. One fragment pass over sky pixels.
//
// WHAT'S IN IT
//   Gradient sky + horizon light pollution, 3 procedural star layers
//   (density/size/halo/twinkle/colour temperature), Milky Way band with
//   dark dust lanes (FBM capped at 5 octaves, default 4), moon (amount/on-off) with
//   phase/crescent, procedural maria/craters or optional wrapped
//   moon texture, limb darkening, glow and earthshine, aurora borealis
//   curtains (folded rays, green->teal->purple/pink gradient), cheap
//   shooting stars, nebula glow clouds + supernova remnant shell,
//   slow sky rotation, optional cubemap base blend. Each of the 3 star
//   layers has its own density/size/brightness/colour/twinkle controls
//   on top of the master star controls. Default gradient runs slightly
//   light blue at the horizon to dark blue-black at the zenith, but
//   _SkyColor/_HorizonColor are fully user-pickable any colours (not
//   locked blue/black); presets span normal night to fantasy starscape.
//
// HOW TO APPLY (skybox material, not a cubemap texture, not a cube mesh)
//   1. Create a Material, set its Shader to Quest/StarryNight.
//   2. Window > Rendering > Lighting > Environment > Skybox Material:
//      drag the material in. (Or in code/Udon: RenderSettings.skybox.)
//   3. Tune in the Inspector; changes are live in the Scene view sky.
//   There are NO Exposure or Rotation properties (unlike Unity's
//   built-in skybox shaders) and no static sky-rotation offset:
//   _Brightness is the overall exposure control, _SkyRotationSpeed
//   only sets how fast stars/Milky Way/nebula rotate (0 stops
//   them), and azimuth controls position only their own features.
//   Unity renders skybox materials on an internal box using view
//   direction only; this shader receives that direction per pixel, so
//   there is no dome/cube-face distortion and no UV seams to manage.
//   Optional: assign _CubeMap + raise _CubeBlend to mix a baked/photo
//   sky underneath; procedural stars/moon/aurora still draw over it.
//   MOON: _MoonAmount 0 = moon fully off (disc+glow skipped), so you
//   can place your own moon mesh/sprite instead. _MoonTex is OPTIONAL:
//   assign a moon image and it wraps the spherical disc (tangent-basis
//   disc coords, limb darkening + phase terminator still applied).
//   _MoonTexMode 0 = DISC MAP (square image, moon disc fills the frame
//   edge-to-edge, as in a full-moon photo; corners are never sampled).
//   _MoonTexMode 1 = EQUIRECTANGULAR map (2:1 wrap-around moon map,
//   e.g. NASA-style; centre of map faces you). Texture is treated as
//   an albedo multiplier normalised to mid-grey, so the default grey
//   texture is neutral and procedural maria show; assigning a real
//   moon image takes effect immediately at _MoonTexStrength 1.
//   Lower _MoonTexStrength to blend texture with procedural maria,
//   0 = pure procedural. _MoonTexRotation rotates the surface.
//
// PRECISION (the lowp/mediump trap)
//   Direction, cell-hash and noise maths are float (highp). Colour
//   uniforms and the final output are fixed4. Do NOT downgrade direction/hash maths to
//   half/fixed: star cells and the moon disc break up / shimmer at low
//   precision on Quest. The cost is controlled by capped octaves and
//   capped star layers instead.
//
// QUEST COST / TOUCHINESS LIMITS
//   A skybox fragment runs on every sky pixel, both eyes, 72-90 Hz.
//   Guards built in: star layers capped at 3 (_StarLayers), FBM capped
//   at 5 octaves (_Quality, default 4), aurora/Milky Way/shooting-star/moon
//   blocks skipped entirely when their Amount is 0. Moon texture is
//   one sample, only inside the moon disc bounding area.
//   Optimisation pass 2026-12-17 (output-identical at defaults, no
//   precision change): nebula/supernova/Milky Way/star work is skipped
//   where dim is exactly 0 (below horizon / full pollution dimming,
//   where its contribution was multiplied by 0); exact-zero gates for
//   light pollution, star brightness, per-layer brightness, twinkle,
//   dust lanes, moon glow, moon surface detail and moon texture
//   strength (0 = no texture sample); integer pow(x,2)/pow(x,3)
//   written as multiplies. Quality reductions stay opt-in via the
//   existing _Quality and _StarLayers controls, defaults unchanged.
//   If frame time suffers, in order: _Quality 4->3->2, _StarLayers
//   3->2, _AuroraAmount/_MilkyWayAmount down or off. There is no
//   per-frame CPU cost and nothing to break at runtime.
//
// REFLECTION PROBES / LIGHTING
//   Probes do NOT track an animated skybox. Bake probes once (one
//   moment of sky) or give probes a custom cubemap. Ambient from
//   Skybox samples at bake time only. The shader does not read scene
//   lights; match your one directional (moon) light's angle/colour to
//   _MoonDirection/_MoonColor by eye if you want moonlit surfaces.
//
// AXES: Unity left-handed, Y up. Horizon is dir.y = 0, zenith +Y.
//   Azimuths (_AuroraAzimuth, _MilkyWayRotation) are degrees around Y,
//   0 = +Z, increasing toward +X. _SkyRotationSpeed rotates stars,
//   Milky Way and nebula around Y; supernova, moon and aurora stay
//   fixed to their own controls.
//
// AI IMPLEMENTATION NOTES
//   - Tags PreviewType=Skybox, ZWrite Off, Cull Off, vertex passes
//     object-space position as direction (standard Unity skybox
//     pattern). Do not add ForwardBase/light loops or geometry.
//   - Stars: 3D cell hash on direction*scale, radial component removed
//     (tangent-plane distance) so stars sit on the celestial sphere.
//     Keep layers <=3 and _Quality <=5; do not add raymarching.
//   - Moon: disc coords p = tangent-plane offset / _MoonSize, sphere
//     z = sqrt(1-|p|^2) for limb darkening; disc-map UV = p*0.5+0.5,
//     equirect UV from atan2(p.x,z)/asin(p.y). _MoonAmount<=0.001
//     skips disc and glow entirely (own moon instead).
//   - Aurora is direction-space: azimuth folds + elevation profile,
//     colour by relative height in the curtain. No volume, no mesh.
//   - Stereo: skybox direction is per-eye automatically.
//   - Unverified: Unity 2022.3 compile, Quest 3 frame time.
// ============================================================================
Shader "Quest/StarryNight"
{
    Properties
    {
        [Header(Sky)]
        _SkyColor ("Sky Colour (dark zenith)", Color) = (0.008,0.02,0.065,1)
        _HorizonColor ("Horizon Colour (light blue)", Color) = (0.10,0.17,0.28,1)
        _HorizonFade ("Horizon Fade Height", Range(0.01,0.6)) = 0.14
        _GradientPower ("Gradient Power", Range(0.2,3)) = 0.6
        _Brightness ("Brightness", Range(0.2,2.5)) = 1.0
        _LightPollutionColor ("Light Pollution Colour", Color) = (0.45,0.32,0.18,1)
        _LightPollution ("Light Pollution Amount", Range(0,1.5)) = 0.12
        _PollutionHeight ("Light Pollution Height", Range(0.03,0.8)) = 0.16
        _SkyRotationSpeed ("Sky Rotation (deg per sec)", Range(0,1)) = 0.03
        [Header(Stars)]
        _StarDensity ("Star Density", Range(0,1)) = 0.55
        _StarBrightness ("Star Brightness", Range(0,3)) = 1.15
        _StarSize ("Star Size", Range(0.01,0.2)) = 0.05
        _StarHalo ("Star Halo", Range(0,1.5)) = 0.25
        _StarLayers ("Star Layers (capped 3)", Range(1,3)) = 3
        _TwinkleAmount ("Twinkle Amount", Range(0,1)) = 0.35
        _TwinkleSpeed ("Twinkle Speed", Range(0,6)) = 1.6
        _StarColourVariation ("Colour Variation", Range(0,1)) = 0.75
        _StarCoolColor ("Cool Star Colour", Color) = (0.62,0.76,1.0,1)
        _StarWarmColor ("Warm Star Colour", Color) = (1.0,0.82,0.58,1)
        _StarSeed ("Star Seed", Range(0,100)) = 7
        [Header(Star Layer 1 Bright Sparse)]
        _Layer1Density ("Layer 1 Density", Range(0,1)) = 0.32
        _Layer1Size ("Layer 1 Size x", Range(0.2,3)) = 1.3
        _Layer1Brightness ("Layer 1 Brightness x", Range(0,3)) = 1.35
        _Layer1Color ("Layer 1 Colour Tint", Color) = (1,1,1,1)
        _Layer1Twinkle ("Layer 1 Twinkle x", Range(0,2)) = 0.7
        [Header(Star Layer 2 Medium)]
        _Layer2Density ("Layer 2 Density", Range(0,1)) = 0.5
        _Layer2Size ("Layer 2 Size x", Range(0.2,3)) = 1.0
        _Layer2Brightness ("Layer 2 Brightness x", Range(0,3)) = 0.9
        _Layer2Color ("Layer 2 Colour Tint", Color) = (0.9,0.95,1,1)
        _Layer2Twinkle ("Layer 2 Twinkle x", Range(0,2)) = 1.0
        [Header(Star Layer 3 Dense Faint)]
        _Layer3Density ("Layer 3 Density", Range(0,1)) = 0.75
        _Layer3Size ("Layer 3 Size x", Range(0.2,3)) = 0.75
        _Layer3Brightness ("Layer 3 Brightness x", Range(0,3)) = 0.55
        _Layer3Color ("Layer 3 Colour Tint", Color) = (0.8,0.88,1,1)
        _Layer3Twinkle ("Layer 3 Twinkle x", Range(0,2)) = 1.3
        [Header(Nebula Glow Clouds)]
        _NebulaAmount ("Nebula Amount (0 off)", Range(0,2)) = 0.35
        _NebulaColorA ("Nebula Colour A (blue teal)", Color) = (0.08,0.35,0.55,1)
        _NebulaColorB ("Nebula Colour B (purple pink)", Color) = (0.5,0.16,0.55,1)
        _NebulaColorC ("Nebula Highlight Colour", Color) = (1.0,0.55,0.35,1)
        _NebulaScale ("Nebula Scale", Range(0.3,5)) = 1.6
        _NebulaDensity ("Nebula Density", Range(0,1)) = 0.55
        _NebulaContrast ("Nebula Contrast", Range(0.5,3.5)) = 1.7
        _NebulaSeed ("Nebula Seed", Range(0,100)) = 21
        [Header(Supernova Remnant)]
        _NovaAmount ("Supernova Amount (0 off)", Range(0,2)) = 0.0
        _NovaColor ("Supernova Colour", Color) = (0.45,0.85,1.0,1)
        _NovaSize ("Supernova Shell Size", Range(0.02,0.6)) = 0.18
        _NovaAzimuth ("Supernova Azimuth (deg)", Range(0,360)) = 215
        _NovaElevation ("Supernova Elevation (sin)", Range(0.05,0.95)) = 0.55
        _NovaSharpness ("Supernova Shell Sharpness", Range(0.5,4)) = 1.6
        [Header(Milky Way)]
        _MilkyWayAmount ("Milky Way Amount (0 off)", Range(0,2)) = 0.85
        _MilkyWayColor ("Milky Way Colour", Color) = (0.55,0.62,0.78,1)
        _MilkyWayWidth ("Milky Way Width", Range(0.04,0.6)) = 0.22
        _MilkyWayTilt ("Milky Way Tilt (degrees)", Range(0,90)) = 62
        _MilkyWayRotation ("Milky Way Rotation (degrees)", Range(0,360)) = 40
        _DustAmount ("Dark Dust Lanes", Range(0,1)) = 0.65
        _DustColor ("Dust Colour", Color) = (0.02,0.025,0.045,1)
        _Quality ("Quality (FBM octaves capped 5)", Range(1,5)) = 4
        [Header(Moon)]
        _MoonAmount ("Moon Amount (0 = off, own moon)", Range(0,1)) = 1
        _MoonTex ("Moon Texture (optional, disc or equirect)", 2D) = "gray" {}
        _MoonTexStrength ("Moon Texture Strength (0 procedural)", Range(0,1)) = 1
        _MoonTexMode ("Moon Texture Mode (0 disc, 1 equirect)", Range(0,1)) = 0
        _MoonTexRotation ("Moon Texture Rotation (degrees)", Range(0,360)) = 0
        _MoonDirection ("Moon Direction (xyz)", Vector) = (0.22,0.34,0.8,0)
        _MoonColor ("Moon Colour", Color) = (0.92,0.95,1.0,1)
        _MoonBrightness ("Moon Brightness", Range(0,2.5)) = 0.85
        _MoonSize ("Moon Size (angular)", Range(0.008,0.12)) = 0.034
        _MoonPhase ("Moon Phase (-1..1, 0 full)", Range(-1,1)) = 0.25
        _MoonGlow ("Moon Glow", Range(0,2)) = 0.5
        _MoonGlowSize ("Moon Glow Size", Range(0,1)) = 0.45
        _Earthshine ("Earthshine (dark side)", Range(0,0.4)) = 0.05
        _MoonSurfaceDetail ("Surface Detail (maria)", Range(0,1)) = 0.85
        [Header(Aurora Borealis)]
        _AuroraAmount ("Aurora Amount (0 off)", Range(0,1.5)) = 0.0
        _AuroraIntensity ("Aurora Intensity", Range(0,2.5)) = 1.0
        _AuroraColorLow ("Aurora Low Colour (green)", Color) = (0.15,1.0,0.45,1)
        _AuroraColorMid ("Aurora Mid Colour (teal)", Color) = (0.1,0.75,0.8,1)
        _AuroraColorHigh ("Aurora High Colour (purple pink)", Color) = (0.72,0.3,0.95,1)
        _AuroraHeight ("Aurora Height (centre elevation)", Range(0.05,0.95)) = 0.42
        _AuroraWidth ("Aurora Width (vertical extent)", Range(0.04,0.7)) = 0.26
        _AuroraAzimuth ("Aurora Horizon Position (azimuth deg)", Range(0,360)) = 0
        _AuroraSpread ("Aurora Spread (azimuth deg)", Range(20,180)) = 130
        _AuroraSpeed ("Aurora Speed", Range(0,2)) = 0.35
        _AuroraWaviness ("Aurora Waviness", Range(0,1.5)) = 0.65
        _AuroraFoldFrequency ("Aurora Fold Frequency", Range(1,24)) = 9
        _AuroraSoftness ("Aurora Softness", Range(0,1)) = 0.55
        [Header(Shooting Stars)]
        _ShootingAmount ("Shooting Star Chance (0 off)", Range(0,1)) = 0.6
        _ShootingRate ("Shooting Star Rate", Range(0.1,3)) = 1.0
        _ShootingColor ("Shooting Star Colour", Color) = (0.85,0.92,1.0,1)
        _ShootingLength ("Shooting Star Length (deg)", Range(4,60)) = 24
        _ShootingSpeed ("Shooting Star Speed", Range(0.3,3)) = 1.0
        _ShootingWidth ("Shooting Star Width", Range(0.001,0.02)) = 0.004
        [Header(Optional Cubemap Base)]
        _CubeMap ("Base Cubemap (optional)", Cube) = "" {}
        _CubeBlend ("Cubemap Blend", Range(0,1)) = 0.0
    }
    SubShader
    {
        Tags { "Queue"="Background" "RenderType"="Background" "PreviewType"="Skybox" }
        Cull Off ZWrite Off
        Pass
        {
            CGPROGRAM
            #pragma vertex vert
            #pragma fragment frag
            #include "UnityCG.cginc"
            struct appdata { float4 vertex : POSITION; };
            struct v2f { float4 pos : SV_POSITION; float3 dir : TEXCOORD0; };
            samplerCUBE _CubeMap;
            sampler2D _MoonTex;
            fixed4 _SkyColor,_HorizonColor,_LightPollutionColor;
            fixed4 _StarCoolColor,_StarWarmColor,_MilkyWayColor,_DustColor;
            fixed4 _MoonColor,_AuroraColorLow,_AuroraColorMid,_AuroraColorHigh;
            fixed4 _ShootingColor;
            fixed4 _Layer1Color,_Layer2Color,_Layer3Color;
            fixed4 _NebulaColorA,_NebulaColorB,_NebulaColorC,_NovaColor;
            float _Layer1Density,_Layer1Size,_Layer1Brightness,_Layer1Twinkle;
            float _Layer2Density,_Layer2Size,_Layer2Brightness,_Layer2Twinkle;
            float _Layer3Density,_Layer3Size,_Layer3Brightness,_Layer3Twinkle;
            float _NebulaAmount,_NebulaScale,_NebulaDensity;
            float _NebulaContrast,_NebulaSeed;
            float _NovaAmount,_NovaSize,_NovaAzimuth,_NovaElevation;
            float _NovaSharpness;
            float _HorizonFade,_GradientPower,_Brightness,_LightPollution;
            float _PollutionHeight,_SkyRotationSpeed;
            float _StarDensity,_StarBrightness,_StarSize,_StarHalo;
            float _StarLayers,_TwinkleAmount,_TwinkleSpeed;
            float _StarColourVariation,_StarSeed;
            float _MilkyWayAmount,_MilkyWayWidth,_MilkyWayTilt;
            float _MilkyWayRotation,_DustAmount,_Quality;
            float4 _MoonDirection;
            float _MoonAmount,_MoonTexStrength,_MoonTexMode,_MoonTexRotation;
            float _MoonBrightness,_MoonSize,_MoonPhase,_MoonGlow;
            float _MoonGlowSize,_Earthshine,_MoonSurfaceDetail;
            float _AuroraAmount,_AuroraIntensity,_AuroraHeight,_AuroraWidth;
            float _AuroraAzimuth,_AuroraSpread,_AuroraSpeed,_AuroraWaviness;
            float _AuroraFoldFrequency,_AuroraSoftness;
            float _ShootingAmount,_ShootingRate,_ShootingLength;
            float _ShootingSpeed,_ShootingWidth,_CubeBlend;

            v2f vert(appdata v){ v2f o; o.pos=UnityObjectToClipPos(v.vertex); o.dir=v.vertex.xyz; return o; }

            float hash21(float2 p){ p=frac(p*float2(234.34,435.345)); p+=dot(p,p+34.23); return frac(p.x*p.y); }
            float hash13(float3 p){ p=frac(p*0.1031); p+=dot(p,p.zyx+31.32); return frac((p.x+p.y)*p.z); }
            float3 hash33(float3 p){ p=frac(p*float3(0.1031,0.1030,0.0973));
                p+=dot(p,p.yxz+33.33); return frac((p.xxy+p.yxx)*p.zyx); }
            float vnoise(float2 p){ float2 i=floor(p),f=frac(p); f=f*f*(3.0-2.0*f);
                float a=hash21(i),b=hash21(i+float2(1,0));
                float c=hash21(i+float2(0,1)),d=hash21(i+float2(1,1));
                return lerp(lerp(a,b,f.x),lerp(c,d,f.x),f.y); }
            float fbm(float2 p){ float v=0.0,a=0.55;
                int oct=(int)clamp(_Quality,1.0,5.0);
                [loop] for(int i=0;i<5;i++){ if(i>=oct) break;
                    v+=a*vnoise(p); p=p*2.03+float2(17.3,9.1); a*=0.52; }
                return v; }
            float3 rotY(float3 d,float ang){ float c=cos(ang),s=sin(ang);
                return float3(c*d.x+s*d.z,d.y,-s*d.x+c*d.z); }

            float3 starLayer(float3 d,float scale,float seedOff,
                             float layerDensity,float brightMul,float sizeMul,
                             float3 layerTint,float twinkleMul)
            {
                if(brightMul==0.0) return float3(0,0,0); // exact zero
                float3 p=d*scale+seedOff+_StarSeed;
                float3 cell=floor(p);
                float3 f=frac(p)-0.5;
                float gate=hash13(cell+7.13);
                if(gate>_StarDensity*layerDensity*1.8) return float3(0,0,0);
                float3 h=hash33(cell);
                float3 delta=f-(h-0.5)*0.72;
                delta-=d*dot(delta,d);            // tangent-plane distance
                float dist=length(delta);
                float radius=_StarSize*sizeMul*(0.55+0.9*h.x);
                float core=exp(-dist*dist/max(radius*radius,1e-6));
                float halo=exp(-dist/max(radius*3.0,1e-5))*_StarHalo*0.22;
                float twAmt=saturate(_TwinkleAmount*twinkleMul);
                float tw=1.0;
                if(twAmt>0.0)
                    tw=1.0-twAmt*0.5
                        +twAmt*0.5*sin(_Time.y*_TwinkleSpeed*(1.0+h.y*2.0)+h.y*39.0);
                float bright=(0.3+1.9*h.x*h.x*h.x)*brightMul;
                float3 tint=lerp(_StarCoolColor.rgb,_StarWarmColor.rgb,
                                 smoothstep(0.25,0.85,h.z));
                float3 col=lerp(float3(1,1,1),tint,_StarColourVariation);
                return col*layerTint*(core+halo)*bright*tw;
            }

            fixed4 frag(v2f i) : SV_Target
            {
                float3 dir=normalize(i.dir);
                float h=clamp(dir.y,-1.0,1.0);
                float horizonMask=smoothstep(-0.02,_HorizonFade,h);

                // gradient sky + optional cubemap base
                float3 col=lerp(_HorizonColor.rgb,_SkyColor.rgb,
                                pow(saturate(h),_GradientPower));
                if(_CubeBlend>0.001)
                    col=lerp(col,texCUBE(_CubeMap,dir).rgb,_CubeBlend);

                // horizon light pollution (also dims celestial layers)
                float poll=0.0;
                if(_LightPollution!=0.0)
                    poll=_LightPollution*exp(-max(h,0.0)/max(_PollutionHeight,0.01))
                         *smoothstep(-0.06,0.02,h);
                col+=_LightPollutionColor.rgb*poll;
                float dim=saturate(1.0-poll*0.75)*horizonMask;

                // rotating celestial direction for stars + Milky Way
                float3 cdir=rotY(dir,radians(_Time.y*_SkyRotationSpeed));

                // ---- nebula glow clouds (exploding-star background) ----
                if(_NebulaAmount>0.001 && dim>0.0){
                    float2 nuv=cdir.xz/(1.15+max(cdir.y,-0.4))
                               *_NebulaScale*2.2+_NebulaSeed;
                    float neb=fbm(nuv);
                    float neb2=fbm(nuv*1.7+31.4);
                    float cloud=pow(smoothstep(1.0-_NebulaDensity-0.25,
                                               1.0-_NebulaDensity+0.35,neb),
                                    _NebulaContrast);
                    float3 ncol=lerp(_NebulaColorA.rgb,_NebulaColorB.rgb,
                                     smoothstep(0.3,0.8,neb2));
                    ncol+=_NebulaColorC.rgb*cloud*cloud*cloud*0.6;
                    col+=ncol*cloud*_NebulaAmount*0.4*dim;
                }

                // ---- supernova remnant: shell ring + core + filaments ----
                if(_NovaAmount>0.001 && dim>0.0){
                    float naz=radians(_NovaAzimuth);
                    float nce=sqrt(max(1.0-_NovaElevation*_NovaElevation,0.0));
                    float3 novaDir=float3(sin(naz)*nce,_NovaElevation,
                                          cos(naz)*nce);
                    float nd=length(dir-novaDir);
                    float shellW=max(_NovaSize*0.38/_NovaSharpness,0.004);
                    float shellD=(nd-_NovaSize)/shellW;
                    float shell=exp(-shellD*shellD);
                    float3 nt=normalize(cross(float3(0,1,0),novaDir)
                                        +float3(0.001,0,0));
                    float3 nb=cross(novaDir,nt);
                    float nang=atan2(dot(dir,nb),dot(dir,nt));
                    float fil=0.55+0.75*vnoise(float2(cos(nang),sin(nang))*4.0
                                               +nd*22.0);
                    float inner=exp(-nd*nd/max(_NovaSize*_NovaSize,1e-5))*0.35;
                    float core=exp(-nd*nd/0.00012)*1.6;
                    col+=_NovaColor.rgb*(shell*fil+inner+core)
                         *_NovaAmount*0.7*dim;
                }

                // ---- Milky Way band with dark dust lanes ----
                if(_MilkyWayAmount>0.001 && dim>0.0){
                    float tilt=radians(_MilkyWayTilt);
                    float3 n=float3(sin(tilt),cos(tilt),0.0);
                    n=rotY(n,radians(_MilkyWayRotation));
                    float3 t1=normalize(cross(n,float3(0,0,1))+float3(0.001,0,0));
                    float3 t2=cross(n,t1);
                    float2 buv=float2(dot(cdir,t1),dot(cdir,t2));
                    float bandDist=dot(cdir,n);
                    float band=exp(-bandDist*bandDist
                                   /max(_MilkyWayWidth*_MilkyWayWidth,1e-5));
                    float neb=fbm(buv*3.4+4.7);
                    float dustMask=0.0;
                    if(_DustAmount!=0.0){
                        float dust=fbm(buv*5.3+13.1);
                        dustMask=smoothstep(0.52,0.85,dust)*band*_DustAmount;
                    }
                    float glow=band*(0.25+0.95*pow(neb,1.6))
                               *(1.0-dustMask*0.85);
                    col+=_MilkyWayColor.rgb*glow*_MilkyWayAmount*0.55*dim;
                    col=lerp(col,_DustColor.rgb,dustMask*0.45*dim);
                }

                // ---- star layers (capped at 3) ----
                if(dim>0.0 && _StarBrightness!=0.0){
                    float3 stars=starLayer(cdir,26.0,0.0,_Layer1Density,
                        _Layer1Brightness,_Layer1Size,_Layer1Color.rgb,_Layer1Twinkle);
                    if(_StarLayers>1.5)
                        stars+=starLayer(cdir,44.0,31.7,_Layer2Density,
                            _Layer2Brightness,_Layer2Size,_Layer2Color.rgb,_Layer2Twinkle);
                    if(_StarLayers>2.5)
                        stars+=starLayer(cdir,72.0,67.3,_Layer3Density,
                            _Layer3Brightness,_Layer3Size,_Layer3Color.rgb,_Layer3Twinkle);
                    col+=stars*_StarBrightness*dim;
                }

                // ---- aurora borealis curtains ----
                if(_AuroraAmount>0.001 && horizonMask>0.0){
                    float az=atan2(dir.x,dir.z);              // radians, 0=+Z
                    float azDeg=degrees(az);
                    float dAz=abs(frac((azDeg-_AuroraAzimuth)/360.0+0.5)-0.5)*360.0;
                    float spreadMask=smoothstep(_AuroraSpread,_AuroraSpread*0.5,dAz);
                    if(spreadMask>0.0){
                    float t=_Time.y*_AuroraSpeed;
                    float2 circ=float2(cos(az),sin(az));      // seam-free
                    float sway=vnoise(circ*2.3+float2(t*0.35,3.7))-0.5;
                    float centre=_AuroraHeight
                        +_AuroraWaviness*(0.07*sin(az*3.0+t*0.8)+0.16*sway);
                    float rel=(h-centre)/max(_AuroraWidth,0.01);
                    float sharp=lerp(3.2,0.9,_AuroraSoftness);
                    float profile=exp(-rel*rel*(rel<0.0?sharp*1.7:sharp));
                    float folds=vnoise(circ*_AuroraFoldFrequency
                                       +float2(t*0.9,h*1.6));
                    float rays=0.3+1.15*pow(folds,2.2);
                    float edge=exp(-pow((h-(centre-_AuroraWidth*0.55))
                                         /max(_AuroraWidth*0.2,0.01),2.0));
                    float v=saturate(rel*0.5+0.5);
                    float3 acol=lerp(_AuroraColorLow.rgb,_AuroraColorMid.rgb,
                                     smoothstep(0.05,0.55,v));
                    acol=lerp(acol,_AuroraColorHigh.rgb,smoothstep(0.55,1.0,v));
                    float a=_AuroraAmount*_AuroraIntensity*spreadMask
                            *horizonMask*(profile*rays+edge*0.55);
                    col+=acol*a*0.6*saturate(1.0-poll*0.5);
                    }
                }

                // ---- moon: on/off, spherical disc, texture or procedural
                //      maria/craters, phase terminator, limb, glow ----
                if(_MoonAmount>0.001){
                    float3 moonDir=normalize(_MoonDirection.xyz);
                    if(_MoonGlow!=0.0 && horizonMask>0.0){
                        float md=max(dot(dir,moonDir),0.0);
                        float glowPow=lerp(220.0,10.0,_MoonGlowSize);
                        col+=_MoonColor.rgb*pow(md,glowPow)*_MoonGlow*0.5
                             *horizonMask*_MoonAmount;
                    }
                    float3 mt=normalize(cross(float3(0,1,0),moonDir)
                                        +float3(0.001,0,0));
                    float3 mb=cross(moonDir,mt);
                    float2 mxy=float2(dot(dir,mt),dot(dir,mb));
                    float mdist=length(mxy);
                    if(mdist<_MoonSize){ // disc is exactly 0 at/after _MoonSize
                        float2 p=mxy/max(_MoonSize,0.001);   // disc coords
                        float r2=dot(p,p);
                        float disc=smoothstep(1.0,0.965,sqrt(r2));
                        float z=sqrt(saturate(1.0-r2));      // sphere depth
                        // phase terminator (soft edge)
                        float sgn=_MoonPhase<0.0?-1.0:1.0;
                        float off=(1.0-abs(_MoonPhase))*2.0*sgn;
                        float shadowDist=length(p-float2(off,0.0));
                        float lit=smoothstep(0.90,1.02,shadowDist);
                        // procedural surface: large maria + medium detail
                        // + fine crater speckle + a few dark mare patches
                        float surf=0.90;
                        if(_MoonSurfaceDetail!=0.0){
                        float maria=fbm(p*2.4+9.2);
                        float detail=fbm(p*6.5+3.7);
                        float crater=vnoise(p*26.0+11.0);
                        float mare=0.0;
                        mare+=exp(-dot(p-float2(-0.28,0.30),p-float2(-0.28,0.30))/0.055);
                        mare+=exp(-dot(p-float2(0.18,0.42),p-float2(0.18,0.42))/0.038);
                        mare+=exp(-dot(p-float2(-0.05,-0.12),p-float2(-0.05,-0.12))/0.085);
                        mare+=exp(-dot(p-float2(0.42,-0.28),p-float2(0.42,-0.28))/0.030);
                        mare+=exp(-dot(p-float2(-0.48,-0.38),p-float2(-0.48,-0.38))/0.042);
                        surf=clamp(0.90-_MoonSurfaceDetail*(
                            0.48*smoothstep(0.32,0.85,maria)
                            +0.30*smoothstep(0.38,0.9,detail)
                            +0.22*smoothstep(0.6,0.95,crater)
                            +0.48*saturate(mare)),0.20,0.92);
                        }
                        // optional wrapped texture (disc or equirect);
                        // strength exactly 0 skips the sample entirely
                        float3 albedo=surf;
                        if(_MoonTexStrength!=0.0){
                        float ra=radians(_MoonTexRotation);
                        float2 rp=float2(cos(ra)*p.x-sin(ra)*p.y,
                                         sin(ra)*p.x+cos(ra)*p.y);
                        float2 discUV=rp*0.5+0.5;
                        float2 equiUV=float2(atan2(rp.x,max(z,0.001))/6.28318+0.5,
                                             asin(clamp(rp.y,-1.0,1.0))/3.14159+0.5);
                        float2 moonUV=lerp(discUV,equiUV,step(0.5,_MoonTexMode));
                        float3 tex=tex2D(_MoonTex,moonUV).rgb;
                        // mid-grey-normalised multiplier: default grey
                        // texture = neutral, real moon image takes over
                        float3 texFactor=pow(saturate(tex*2.0),0.75);
                        albedo=surf*lerp(float3(1,1,1),texFactor,
                                         _MoonTexStrength);
                        }
                        // limb darkening from sphere geometry
                        float limb=0.52+0.48*pow(z,0.55);
                        col+=_MoonColor.rgb*albedo*disc*_MoonBrightness
                             *_MoonAmount
                             *(lit*limb+_Earthshine*(1.0-lit));
                    }
                }

                // ---- shooting stars (cheap arc streak) ----
                if(_ShootingAmount>0.001){
                    float period=14.0/max(_ShootingRate,0.01);
                    float ct=_Time.y/period;
                    float cycle=floor(ct);
                    float phase=frac(ct);
                    float r1=hash21(float2(cycle,3.1));
                    float dur=0.10/max(_ShootingSpeed,0.05);
                    if(r1<_ShootingAmount && phase<dur && horizonMask>0.0){
                        float r2=hash21(float2(cycle,7.7));
                        float r3=hash21(float2(cycle,11.3));
                        float az0=r2*6.28318;
                        float el0=0.45+r3*0.45;               // sin(elevation)
                        float ce=sqrt(max(1.0-el0*el0,0.0));
                        float3 start=float3(sin(az0)*ce,el0,cos(az0)*ce);
                        float3 east=normalize(cross(float3(0,1,0),start));
                        float3 north=cross(start,east);
                        float head2=r1*6.28318;
                        float3 tang=normalize(east*cos(head2)
                                              +north*sin(head2)-float3(0,0.35,0));
                        float3 perpN=cross(start,tang);
                        float s=atan2(dot(dir,tang),dot(dir,start));
                        float perp=asin(clamp(dot(dir,perpN),-1.0,1.0));
                        float len=radians(_ShootingLength);
                        float headS=(phase/dur)*len*1.4;
                        float w=max(_ShootingWidth,0.0005);
                        float trail=0.0;
                        if(s<headS && s>headS-len){
                            float fade=1.0-(headS-s)/len;
                            trail=fade*fade*exp(-perp*perp/(w*w));
                        }
                        float headGlow=exp(-((s-headS)*(s-headS)+perp*perp)
                                           /(w*w*4.0));
                        float life=sin(3.14159*phase/dur);
                        col+=_ShootingColor.rgb*(trail+headGlow*1.4)
                             *life*horizonMask;
                    }
                }

                col*=_Brightness;
                return fixed4(col,1.0);
            }
            ENDCG
        }
    }
    Fallback Off
}
