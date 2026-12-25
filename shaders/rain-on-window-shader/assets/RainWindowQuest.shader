// ============================================================================
// Quest/RainWindow - photorealistic rain on glass for VRChat standalone
// Quest, Unity 2022.3.22f1 Built-in RP, VRChat Worlds SDK 3.10.6.
// Reflection-probe cubemap, no GrabPass, no depth texture. Single file;
// no textures needed for the Reflection Probe route.
//
// AI IMPLEMENTATION NOTES (for an AI assistant working in the Unity project)
// ----------------------------------------------------------------------------
// GEOMETRY FIRST
// - Create a thin pane: a single Quad (or plane) sized to the window opening,
//   facing the viewer/interior. Do NOT use a solid block/cube - extra faces
//   cause sorting artefacts and double droplets. Cull Back is set in the
//   shader: if the pane is invisible, rotate it 180 degrees around its
//   vertical (Y) axis, keeping the top edge up (you are seeing the back).
// - Pivot: centre of pane is fine. UV contract: standard quad UV 0..1 across
//   the pane; droplets run down -V (top of UV = top of window), so keep the
//   quad upright, V increasing upward. Tangents must exist (Unity Quad has
//   them; custom mesh: import Tangents Calculate Mikktspace).
// - _Scale XY matches droplet density to pane aspect, width/height
//   (e.g. 1.6,1 for a wide pane; only XY is used, ZW is ignored). Droplet
//   size is UV-relative, so very large panes need _Scale raised.
//
// REFLECTION PROBE (this IS the background the drops refract)
// - Place a Reflection Probe (Type: Baked) covering the window and bake
//   it. Mark the scene objects you want captured as Reflection Probe
//   Static first - a baked probe does not capture other objects - and
//   leave the pane renderer's Reflection Probes setting not Off. Shader
//   samples unity_SpecCube0: bare glass blurred mip, droplets sharpen the
//   mip (lens effect). Probe res 512 recommended, 256 lowest recommended,
//   1024 only if budget allows (6 faces, memory rises fast on Quest).
//   Box Projection is not used by this shader.
// - Without a baked probe affecting this renderer, unity_SpecCube0 falls
//   back to the scene default reflection (often the skybox), so the pane
//   will not show the view outside the window. Alternative: assign a
//   cubemap with mipmaps generated to _EnvCube first, then tick
//   _UseCustomCube, for a fixed background (mips are needed for the blur).
// - _Opacity (default 0.96) scales alpha: bare glass alpha is
//   0.55 x _Opacity, rising to _Opacity at full droplet coverage. Lower
//   it to blend more real geometry behind, at the cost of the lens look.
//   _Tint multiplies only the refracted background (its alpha is unused);
//   it does not tint the reflection sample or the steam colour.
//
// MATERIAL / QUEUE
// - Material shader Quest/RainWindow. Queue Transparent, ZWrite Off (set in
//   shader). If sorting against other transparents (god rays, water) looks
//   wrong, nudge Render Queue per material. There is no material ZWrite
//   toggle; leave ZWrite Off in the shader code.
//
// QUEST COST
// - Cost scales with screen coverage of the pane. Keep panes modest, avoid
//   stacking multiple full-screen panes. One pass, no textures.
// - At default settings, per pixel the fragment shader evaluates two 3x3
//   droplet layers, three runner columns and a 4-octave steam noise
//   (about 58 hash evaluations), then samples the cubemap twice
//   (refraction + reflection). It is transparent, so that cost is paid
//   for every covered pixel in both eyes.
// - Early-outs: exact bounding tests skip the rotation/trig work for
//   droplet cells that cannot contain the pixel, runner columns skip
//   their wobble maths outside the head/trail band, and steam/rain work
//   is skipped entirely when _Steam/_RainAmount is 0. At default settings
//   the output is mathematically identical to the earlier version of
//   this shader; no half precision is used beyond the pre-existing
//   fixed4 return type and Tint declaration.
// - Opt-in performance toggles, all default OFF (= default look):
//   _PerfSkipFineDrops skips the fine mist droplet layer (fewer, larger
//   drops only); _PerfCheapSteam uses 2-octave instead of 4-octave steam
//   noise (patchier steam); _PerfSkipReflection skips the second cubemap
//   sample (loses the grazing-angle sheen). Turn on one at a time and
//   compare frame time in the same scene; no gain is claimed untested.
//
// PAIRING PIECES (separate from this shader, do not add here)
// - Rain audio, drips, wet sill/floor (see RainFloor), interior steam is
//   built in (_Steam, reduced where drops and trails clear it).
//   Condensation interaction, wiping by hand etc. would be Udon +
//   material property animation.
//
// TROUBLESHOOTING
// - Invisible pane: wrong facing (Cull Back); rotate 180 degrees around
//   the vertical axis, top edge staying up.
// - Drops run sideways/up: quad rotated, V axis not vertical.
// - Stretched drops: _Scale aspect does not match pane aspect.
// - Wrong/dark background: probe not baked, captured objects not marked
//   Reflection Probe Static, probe not affecting this renderer (scene
//   default reflection instead), _UseCustomCube ticked with no cubemap
//   assigned, or _Tint dark (it darkens the refracted background).
//
// Verification status: NOT compiled in Unity 2022.3.22f1, NOT uploaded
// through VRChat Worlds SDK 3.10.6 and NOT frame-time tested on
// standalone Quest at time of writing. No measured baseline from an
// earlier version exists, so the defaults match that earlier version
// exactly and every quality-affecting option is off by default.
// Check console on import.
// ============================================================================
Shader "Quest/RainWindow"
{
    Properties
    {
        _RainAmount ("Rain amount", Range(0,1)) = 0.8
        _Speed ("Speed", Range(0,2)) = 1
        _Refraction ("Refraction", Range(0,2)) = 1
        _Blur ("Background blur", Range(0,1)) = 0.55
        _Steam ("Interior steam", Range(0,1)) = 0.52
        _Scale ("Droplet scale (XY)", Vector) = (1,1,0,0)
        [Toggle] _UseCustomCube ("Use custom cubemap", Float) = 0
        _EnvCube ("Custom cubemap (optional)", Cube) = "" {}
        _DropSize ("Drop Size", Range(0.6,1.6)) = 1
        _Opacity ("Opacity", Range(0,1)) = 0.96
        _Tint ("Tint", Color) = (1,1,1,1)
        [Toggle] _PerfSkipFineDrops ("Performance: skip fine mist drops", Float) = 0
        [Toggle] _PerfCheapSteam ("Performance: cheap steam (2-octave)", Float) = 0
        [Toggle] _PerfSkipReflection ("Performance: skip reflection sample", Float) = 0
    }
    SubShader
    {
        Tags { "RenderType"="Transparent" "Queue"="Transparent" }
        LOD 100
        Blend SrcAlpha OneMinusSrcAlpha
        ZWrite Off
        Cull Back

        Pass
        {
            CGPROGRAM
            #pragma vertex vert
            #pragma fragment frag
            #pragma target 3.0
            #include "UnityCG.cginc"

            float _RainAmount,_Speed,_Refraction,_Blur,_DropSize,_Opacity,_Steam,_UseCustomCube;
            float _PerfSkipFineDrops,_PerfCheapSteam,_PerfSkipReflection;
            float4 _Scale;
            samplerCUBE _EnvCube;
            fixed4 _Tint;

            struct appdata
            {
                float4 vertex : POSITION;
                float2 uv : TEXCOORD0;
                float3 normal : NORMAL;
                float4 tangent : TANGENT;
            };

            struct v2f
            {
                float4 pos : SV_POSITION;
                float2 uv : TEXCOORD0;
                float3 worldPos : TEXCOORD1;
                float3 tSpace0 : TEXCOORD2;
                float3 tSpace1 : TEXCOORD3;
                float3 tSpace2 : TEXCOORD4;
            };

            v2f vert(appdata v)
            {
                v2f o;
                o.pos = UnityObjectToClipPos(v.vertex);
                o.uv = v.uv;
                o.worldPos = mul(unity_ObjectToWorld, v.vertex).xyz;
                float3 wNormal = UnityObjectToWorldNormal(v.normal);
                float3 wTangent = UnityObjectToWorldDir(v.tangent.xyz);
                float3 wBitangent = cross(wNormal, wTangent) * v.tangent.w;
                o.tSpace0 = float3(wTangent.x, wBitangent.x, wNormal.x);
                o.tSpace1 = float3(wTangent.y, wBitangent.y, wNormal.y);
                o.tSpace2 = float3(wTangent.z, wBitangent.z, wNormal.z);
                return o;
            }

            float hash12(float2 p)
            {
                float3 p3 = frac(float3(p.xyx) * 0.1031);
                p3 += dot(p3, p3.yzx + 33.33);
                return frac((p3.x + p3.y) * p3.z);
            }
            float2 hash22(float2 p)
            {
                float n = hash12(p);
                return float2(n, hash12(p + n + 17.17));
            }

            float vnoise(float2 p){
                float2 i=floor(p), f=frac(p); f=f*f*(3.0-2.0*f);
                return lerp(lerp(hash12(i),hash12(i+float2(1,0)),f.x),
                            lerp(hash12(i+float2(0,1)),hash12(i+float2(1,1)),f.x),f.y);
            }
            float fbm(float2 p){
                float a=0.55,s=0.0;
                [unroll] for(int i=0;i<4;i++){ s+=a*vnoise(p); p=p*2.13+11.7; a*=0.5; }
                return s;
            }
            float fbmCheap(float2 p){
                float a=0.55,s=0.0;
                [unroll] for(int i=0;i<2;i++){ s+=a*vnoise(p); p=p*2.13+11.7; a*=0.5; }
                return s;
            }
            float3 envSample(float3 dir,float lod){
                if(_UseCustomCube>0.5) return texCUBElod(_EnvCube,float4(dir,lod)).rgb;
                return DecodeHDR(UNITY_SAMPLE_TEXCUBE_LOD(unity_SpecCube0,dir,lod),unity_SpecCube0_HDR);
            }

            // Droplet layer: xy = surface gradient, z = coverage.
            // Distorted ellipses, not hemispheres; smooth analytic edges (no pixel steps).
            float4 dropLayer(float2 uv, float scale, float seed, float slide, float t, float rMin, float rMax)
            {
                float2 g = uv * scale;
                g.y += t * slide;
                float2 id = floor(g);
                float2 f = frac(g);
                float4 acc = 0;
                [unroll]
                for (int j = -1; j <= 1; j++)
                [unroll]
                for (int i = -1; i <= 1; i++)
                {
                    float2 cell = id + float2(i, j);
                    float2 rnd = hash22(cell + seed);
                    if (rnd.x > _RainAmount) continue;
                    float2 c = float2(i, j) + 0.15 + rnd * 0.7;
                    float r = lerp(rMin, rMax, rnd.y * sqrt(rnd.y)) * _DropSize;
                    float2 d0 = f - c;
                    // Exact early-out: after rotation the ellipse scale is at
                    // least 0.78 and rim at most 1.10, so beyond this radius
                    // dist is always >= 1 and the cell cannot contribute.
                    if (dot(d0, d0) > 2.0 * r * r) continue;
                    float ang = rnd.y * 6.2831;
                    float ca = cos(ang), sa = sin(ang);
                    float2 d = d0;
                    d = mul(float2x2(ca, -sa, sa, ca), d);
                    d.x *= lerp(0.78, 1.25, rnd.x);
                    d.y *= lerp(1.0, 1.45, rnd.y);
                    // Exact early-out before atan2: rim <= 1.10, so at this
                    // radius dist >= 1 whatever the rim modulation is.
                    if (dot(d, d) >= 1.21 * r * r) continue;
                    float rim = 1.0 + 0.10*sin(atan2(d.y,d.x)*3.0 + rnd.x*20.0);
                    float dist = length(d) / (r*rim);
                    if (dist >= 1.0) continue;
                    float dome = sqrt(max(0.0, 1.0 - dist * dist));
                    float cover = smoothstep(1.0, 0.82, dist);
                    float2 grad = (d / (r*rim)) * dome * cover;
                    grad = mul(float2x2(ca, sa, -sa, ca), grad);
                    grad.x *= lerp(0.78, 1.25, rnd.x);
                    acc.xy += grad * cover * dome;
                    acc.z = max(acc.z, cover);
                    acc.w = max(acc.w, cover*0.65);
                }
                return acc;
            }

            // Running drops with beaded trails.
            float4 runnerLayer(float2 uv, float t)
            {
                float cols = 14.0;
                float2 g = float2(uv.x * cols, uv.y);
                float2 id = floor(g);
                float fx = frac(g.x) - 0.5;
                float4 acc = 0;
                [unroll]
                for (int i = -1; i <= 1; i++)
                {
                    float col = id.x + i;
                    float2 rnd = hash22(float2(col, 7.3));
                    if (rnd.x > _RainAmount * 0.85) continue;
                    float speed = lerp(0.05, 0.16, rnd.y);
                    float cycle = frac(t * speed + rnd.x * 7.0);
                    float headY = 1.05 - cycle * 1.25;
                    float dy = uv.y - headY;
                    float hr = 0.016 * _DropSize * lerp(0.8, 1.5, rnd.y);
                    float trailLen = lerp(0.10, 0.30, rnd.x);
                    // Exact early-out: the head needs |dy| < hr/0.62 and the
                    // trail needs 0 < dy < trailLen. Outside that band this
                    // column cannot contribute, so skip the wobble maths.
                    if (dy < -1.7 * hr || (dy > trailLen && dy > 1.7 * hr)) continue;
                    float wob = sin(headY * 22.0 + rnd.y * 40.0) * 0.012
                              + sin(headY * 57.0) * 0.004;
                    float dx = (fx - i - wob * cols) / cols;
                    float widen = 1.0 + 0.55 * smoothstep(0.02, -0.03, dy);
                    float2 hd = float2(dx * widen, dy * 0.62);
                    float dist = length(hd) / hr;
                    if (dist < 1.0)
                    {
                        float dome = sqrt(max(0.0, 1.0 - dist * dist));
                        float cover = smoothstep(1.0, 0.8, dist);
                        acc.xy += (hd / hr) * dome * cover * 1.4;
                        acc.z = max(acc.z, cover);
                        acc.w = max(acc.w, cover);
                    }
                    if (dy > 0.0 && dy < trailLen)
                    {
                        float fade = 1.0 - dy / trailLen;
                        float tw = 0.006 * _DropSize * (0.5 + 0.5 * fade);
                        float td = abs(dx) / tw;
                        if (td < 1.0)
                        {
                            float beads = 0.55 + 0.45 * sin(dy * 260.0 + rnd.x * 90.0);
                            float cover = smoothstep(1.0, 0.3, td) * fade * beads;
                            acc.xy += float2(sign(dx) * td, 0.25) * cover * 0.55;
                            acc.z = max(acc.z, cover * 0.8);
                            acc.w = max(acc.w, smoothstep(1.0,0.1,td)*fade);
                        }
                    }
                }
                return acc;
            }

            fixed4 frag(v2f i) : SV_Target
            {
                float t = _Time.y * _Speed;
                float2 p = (i.uv - 0.5) * _Scale.xy;
                float4 drops = 0;
                if (_RainAmount > 0.0)
                {
                    if (_PerfSkipFineDrops < 0.5)
                        drops += dropLayer(p + 0.5, 38.0, 3.1, 0.0, t, 0.05, 0.15) * 0.38;
                    drops += dropLayer(p + 0.5, 15.0, 11.7, 0.006, t, 0.09, 0.26) * 0.9;
                    drops += runnerLayer(p + 0.5, t) * 1.15;
                }
                float cover = saturate(drops.z);
                float cleared = saturate(drops.w);
                float steam = 0.0;
                if (_Steam > 0.0)
                {
                    float steamN = (_PerfCheapSteam > 0.5)
                        ? fbmCheap(p*3.2 + float2(0.0, t*0.008))
                        : fbm(p*3.2 + float2(0.0, t*0.008));
                    float edgeBoost = smoothstep(0.15, 0.85, length(p*float2(0.8,1.15)));
                    steam = _Steam * smoothstep(0.32, 0.85, steamN*0.75 + edgeBoost*0.38 + smoothstep(0.25,-0.5,p.y)*0.18);
                    steam *= 1.0 - cleared*0.92;
                }
                float2 grad = drops.xy;

                // Tangent-space droplet normal.
                float3 nTS = normalize(float3(grad * 1.6 * _Refraction, 1.0));
                float3 nWS = normalize(float3(
                    dot(i.tSpace0, nTS),
                    dot(i.tSpace1, nTS),
                    dot(i.tSpace2, nTS)));

                float3 viewDir = normalize(_WorldSpaceCameraPos - i.worldPos);
                // Refract through the droplet lens into the reflection probe:
                // blurred mip on bare glass, sharper mip inside a drop.
                float3 refrDir = refract(-viewDir, nWS, 0.75);
                float3 reflDir = reflect(-viewDir, nWS);
                float mip = lerp(lerp(0.8,5.0,_Blur) + steam*1.6, 0.6, cover);
                float3 refrCol = envSample(refrDir, mip);
                float3 reflCol = float3(0.0, 0.0, 0.0);
                if (_PerfSkipReflection < 0.5)
                    reflCol = envSample(reflDir, 2.0);

                float fresBase = 1.0 - saturate(dot(viewDir, nWS));
                float fres = fresBase * fresBase * fresBase;
                float3 col = refrCol * _Tint.rgb;
                col += reflCol * fres * (0.25 + 0.75 * cover);
                float rimDark = smoothstep(0.25, 0.95, length(grad)) * cover;
                col *= 1.0 - rimDark*0.28;
                float3 steamCol = lerp(refrCol, float3(dot(refrCol,0.333)), 0.45)*1.05 + float3(0.045,0.055,0.070);
                col = lerp(col, steamCol, steam*0.58*(1.0-cover*0.7));
                col *= 0.90;

                float alpha = _Opacity * lerp(0.55, 1.0, cover);
                return fixed4(col, alpha);
            }
            ENDCG
        }
    }
    FallBack Off
}
