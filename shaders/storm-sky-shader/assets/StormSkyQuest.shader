// ============================================================================
// Quest/StormSky - versatile stormy cloud skybox, VRChat standalone Quest 3,
// Unity 2022.3 Built-in RP. Direction-based skybox material: NO geometry,
// NO mesh, NO particles, NO GrabPass, NO depth texture, NO raymarching.
// One fragment pass over the sky pixels only.
//
// WHY CLOUD SHADERS ARE "TOUCHY" ON QUEST (read this first)
//   A skybox fragment shader runs on EVERY pixel the sky covers, in both
//   eyes, at 72-90 Hz. Volumetric raymarching (dozens of steps/pixel) or
//   6-8 octave FBM will melt a Quest frame budget. This shader is built
//   the cheap stable way: a flat cloud layer projected from view
//   direction, value-noise FBM with octaves CAPPED at 5 (default 4),
//   two scrolling layers, one domain warp. If frame time suffers, the
//   first knob is _Quality (octaves 4 -> 3 -> 2, opt-in; default stays
//   4). _Coverage changes the look only; it does not reduce fragment
//   work. There is no per-frame CPU cost and nothing to "break" at
//   runtime: no scripts required, no textures required.
//
// OPTIMISATION PASS (2026-12-17) - output-identical gates only
//   Cloud FBM is skipped only where alpha was multiplied by exactly 0
//   (below the horizon fade, or _Density exactly 0). The warp field is
//   skipped only at _Turbulence exactly 0, the second layer only at
//   _LayerBlend exactly 0, each sun pow() only when its strength is
//   exactly 0, and the lightning pow()/sin() only between strikes,
//   where the pulse was exactly 0. Defaults, ranges and the 25
//   properties are unchanged; no keywords/variants were added, so
//   saved materials are unaffected. NO half precision was added and
//   existing precision is untouched: direction/noise maths stays
//   float, colour uniforms and output stay fixed4. Above the horizon
//   at defaults the same FBM work runs as before, so no default frame
//   gain is claimed. Unity compile / Quest frame time unverified.
//
// TILING FIX (2026-12-24) - square-patch fault
//   The value-noise lattice was visible as axis-aligned square patches:
//   every FBM octave scaled by 2.03 with translation only, so all
//   octaves shared one square lattice orientation, and the cubic
//   interpolation (zero slope at cell corners) flattened each cell
//   into a plateau bounded by cell edges. Reproduced in exact fp32
//   maths off-device, so it was not a precision fault: direction and
//   noise maths were already float, fixed4 is colour-only, and the
//   hash is sin-free. Fix: each octave is now rotated ~37 degrees as
//   it scales (x2.02), so no two octaves share a lattice orientation,
//   and interpolation is quintic (C2) so cell plateaus are gone. Same
//   hash, same octave counts and cost, same 25 properties, ranges and
//   defaults; the cloud pattern itself shifts, which is the fix.
//   Lattice indices are also wrapped modulo 256 inside vnoise, so
//   hash inputs stay small at any drift time or view distance (a
//   precision defence; the noise is periodic at 256 in its own
//   space, far beyond any visible span of the cloud plane).
//
// HOW TO APPLY (skybox material, not a cubemap texture)
//   1. Create a Material, set its Shader to Quest/StormSky.
//   2. Window > Rendering > Lighting > Environment > Skybox Material:
//      drag the material in. (Or in code/Udon: RenderSettings.skybox.)
//   3. Tune in the Inspector; changes are live in the Scene view sky.
//   This is NOT applied to a cube mesh and NOT painted onto cubemap
//   faces. Unity renders skybox materials on an internal box using view
//   direction only; the shader receives that direction per pixel.
//   Optional: assign _CubeMap (any cubemap) and raise _CubeBlend to mix
//   a baked/photo sky underneath the procedural clouds.
//
// REFLECTION PROBES / LIGHTING
//   Probes do NOT update automatically from an animated skybox. Bake
//   reflection probes once (they capture one moment of the sky), or use
//   a custom cubemap on probes for a stable look. Ambient lighting set
//   to Skybox in Lighting settings samples the sky at bake time only.
//   Match your one directional light's colour/angle to _SunDirection
//   and _SunColor by eye; the shader does not read scene lights (a
//   skybox has no surface to light), sun position is a property.
//
// AXES: Unity left-handed, Y up. Clouds live on a virtual plane above
//   the horizon (+Y); _WindDirection rotates drift in the XZ plane.
//   Below the horizon fade the cloud fields are not evaluated at all
//   and the colour fades to _HorizonColor.
//
// LIGHTNING: _LightningAmount > 0 enables cheap uniform-driven flashes
//   (hash pulse in-shader, no script). For synced/scripted strikes,
//   an Udon behaviour can animate _LightningAmount on the material;
//   note material property changes are local unless you sync them.
//
// AI IMPLEMENTATION NOTES
//   - Skybox shader: Tags PreviewType=Skybox, ZWrite Off, Cull Off,
//     vertex passes object-space position as direction (standard Unity
//     skybox pattern). Do not add ForwardBase/light loops.
//   - Keep _Quality capped <=5; do not "improve" with raymarching.
//   - Keep the exact-zero gates in frag(); do not convert them to
//     shader keywords (that would add variants and can break saved
//     materials) and do not add half precision anywhere.
//   - Stereo: skybox direction is per-eye automatically; no instancing
//     macros needed for skybox materials.
//   - Unverified: Unity 2022.3 compile, Quest 3 frame time.
// ============================================================================
Shader "Quest/StormSky"
{
    Properties
    {
        [Header(Sky)]
        _SkyColor ("Sky Colour (zenith)", Color) = (0.32,0.38,0.46,1)
        _HorizonColor ("Horizon Colour", Color) = (0.62,0.66,0.70,1)
        _HorizonFade ("Horizon Fade Height", Range(0.01,0.6)) = 0.18
        _Brightness ("Brightness", Range(0.2,2.5)) = 1.0
        [Header(Clouds)]
        _CloudDark ("Cloud Dark Colour", Color) = (0.16,0.18,0.22,1)
        _CloudLight ("Cloud Light Colour", Color) = (0.78,0.80,0.84,1)
        _Coverage ("Coverage", Range(0,1)) = 0.62
        _Density ("Density / Opacity", Range(0,1)) = 0.92
        _CloudScale ("Cloud Scale", Range(0.2,4)) = 0.95
        _Contrast ("Contrast", Range(0.5,3)) = 1.5
        _Turbulence ("Turbulence (domain warp)", Range(0,1.5)) = 0.55
        _Quality ("Quality (FBM octaves, capped 5)", Range(1,5)) = 4
        [Header(Motion)]
        _Speed ("Drift Speed", Range(0,0.2)) = 0.018
        _WindDirection ("Wind Direction (degrees XZ)", Range(0,360)) = 35
        _LayerBlend ("Second Layer Blend", Range(0,1)) = 0.45
        _LayerSpeed ("Second Layer Speed x", Range(0.2,3)) = 1.7
        [Header(Sun)]
        _SunDirection ("Sun Direction (xyz)", Vector) = (-0.45,0.28,0.62,0)
        _SunColor ("Sun Colour", Color) = (1.0,0.82,0.58,1)
        _SunGlow ("Sun Glow", Range(0,2)) = 0.55
        _SunDisc ("Sun Disc (behind cloud)", Range(0,2)) = 0.7
        [Header(Lightning)]
        _LightningAmount ("Lightning Amount (0 off)", Range(0,2)) = 0.0
        _LightningSpeed ("Lightning Rate", Range(0.1,3)) = 0.7
        _LightningColor ("Lightning Colour", Color) = (0.75,0.82,1.0,1)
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
            fixed4 _SkyColor,_HorizonColor,_CloudDark,_CloudLight,_SunColor,_LightningColor;
            float _HorizonFade,_Brightness,_Coverage,_Density,_CloudScale,_Contrast;
            float _Turbulence,_Quality,_Speed,_WindDirection,_LayerBlend,_LayerSpeed;
            float4 _SunDirection; float _SunGlow,_SunDisc;
            float _LightningAmount,_LightningSpeed,_CubeBlend;
            v2f vert(appdata v){ v2f o; o.pos=UnityObjectToClipPos(v.vertex); o.dir=v.vertex.xyz; return o; }
            float hash21(float2 p){ p=frac(p*float2(234.34,435.345)); p+=dot(p,p+34.23); return frac(p.x*p.y); }
            float vnoise(float2 p){ float2 i=floor(p),f=frac(p); f=f*f*f*(f*(f*6.0-15.0)+10.0);
                float2 i0=fmod(i,256.0),i1=fmod(i+1.0,256.0);
                float a=hash21(float2(i0.x,i0.y)),b=hash21(float2(i1.x,i0.y)),c=hash21(float2(i0.x,i1.y)),d=hash21(float2(i1.x,i1.y));
                return lerp(lerp(a,b,f.x),lerp(c,d,f.x),f.y); }
            float fbm(float2 p){ float v=0.0,a=0.55; int oct=(int)clamp(_Quality,1.0,5.0);
                [loop] for(int i=0;i<5;i++){ if(i>=oct) break; v+=a*vnoise(p);
                    float2 q=p*2.02; p=float2(0.79608*q.x-0.60519*q.y,0.60519*q.x+0.79608*q.y)+float2(17.3,9.1); a*=0.52; }
                return v; }
            fixed4 frag(v2f i) : SV_Target
            {
                float3 dir=normalize(i.dir);
                float h=clamp(dir.y,-1.0,1.0);
                float3 sky=lerp(_HorizonColor.rgb,_SkyColor.rgb,pow(saturate(h),0.55));
                if(_CubeBlend>0.001) sky=lerp(sky,texCUBE(_CubeMap,dir).rgb,_CubeBlend);
                // Sun behind cloud. Each pow() is skipped only when its
                // strength is exactly 0, where its term contributed 0.
                float3 sunDir=normalize(_SunDirection.xyz);
                float sd=max(dot(dir,sunDir),0.0);
                if(_SunGlow!=0.0 && _SunDisc!=0.0)
                    sky+=_SunColor.rgb*(pow(sd,18.0)*_SunGlow*0.35+pow(sd,350.0)*_SunDisc);
                else if(_SunGlow!=0.0)
                    sky+=_SunColor.rgb*(pow(sd,18.0)*_SunGlow*0.35);
                else if(_SunDisc!=0.0)
                    sky+=_SunColor.rgb*(pow(sd,350.0)*_SunDisc);
                // Clouds are skipped only where alpha was multiplied by
                // exactly 0 (below the horizon fade, or _Density exactly
                // 0), so col stays sky and alpha stays 0, as before.
                float horizonMask=smoothstep(-0.02,_HorizonFade,h);
                float alpha=0.0;
                float3 col=sky;
                if(horizonMask>0.0 && _Density!=0.0){
                    // Cloud plane projection (only meaningful above horizon).
                    float2 uv=dir.xz/max(dir.y+0.22,0.08)*_CloudScale;
                    float ang=radians(_WindDirection);
                    float2 wind=float2(cos(ang),sin(ang));
                    float t=_Time.y*_Speed;
                    float2 p1=uv+wind*t*8.0;
                    // Warp field skipped only at _Turbulence exactly 0,
                    // where both warp terms were 0.
                    float warp=0.0;
                    if(_Turbulence!=0.0) warp=fbm(p1*0.7+3.7)-0.5;
                    float n1=fbm(p1+warp*_Turbulence*2.2);
                    // Second layer skipped only at _LayerBlend exactly 0,
                    // where lerp(n1,n2,0) returned n1.
                    float n=n1;
                    if(_LayerBlend!=0.0){
                        float2 p2=uv*1.9-wind*t*8.0*_LayerSpeed+31.0;
                        float n2=fbm(p2+warp*_Turbulence);
                        n=lerp(n1,n2,_LayerBlend*0.6);
                    }
                    float cover=smoothstep(1.0-_Coverage-0.28,1.0-_Coverage+0.28,n);
                    float shade=pow(saturate(n*1.25),_Contrast);
                    float3 cloud=lerp(_CloudDark.rgb,_CloudLight.rgb,shade);
                    cloud+=_SunColor.rgb*pow(sd,6.0)*0.18; // silver lining toward sun
                    alpha=cover*_Density*horizonMask;
                    col=lerp(sky,cloud,alpha);
                }
                // Cheap lightning: hash pulse, brighter inside cloud.
                // Between strikes step() made the pulse exactly 0, so the
                // pow()/sin() are only evaluated on a strike phase.
                if(_LightningAmount>0.001){
                    float ph=fmod(floor(_Time.y*_LightningSpeed*2.0),64.0);
                    float rnd=hash21(float2(ph,7.0));
                    if(rnd>=0.86){
                        float pulse=pow(frac(_Time.y*_LightningSpeed*2.0),0.35);
                        pulse*=0.6+0.4*sin(_Time.y*47.0);
                        col+=_LightningColor.rgb*pulse*_LightningAmount*(0.25+alpha);
                    }
                }
                col*= _Brightness;
                return fixed4(col,1.0);
            }
            ENDCG
        }
    }
    Fallback Off
}
