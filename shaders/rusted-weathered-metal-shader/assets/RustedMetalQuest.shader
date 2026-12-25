// RustedMetalQuest.shader — Quest/Unity 2022.3 Built-in RP procedural
// rusted / weathered metal "smart material". Fully procedural: NO textures,
// so all 23 preset PBR sets together cost zero texture memory.
//
// Smart-material masks, computed per fragment (no baked curvature map):
//   * EDGE / CURVATURE — from screen-space derivatives of the world normal
//     divided by the world-position footprint, an estimate of surface
//     curvature in 1/metres. Bevels, bar/pipe curves, finials and sharp
//     facet edges get rust bloom and/or bright worn metal; broad flat
//     faces and gentle tank/sphere curves get little. This is the
//     Substance-style curvature mask, derived live from the mesh itself.
//   * UP-FACING POOLING — rust and dust gather where the normal points up
//     (ledges, tank tops, rail tops); grime gathers underneath.
//   * GRAVITY STREAKS — rust runs vertically down near-vertical faces,
//     over paint as well as bare metal.
//   * CAVITY — pattern seams, rivet halos, corrugation troughs and pits
//     collect rust and occlusion.
// Layers: bare metal -> rust crust (dark centre to bright orange edge,
// pitted) -> flaking/faded paint over the top, rust bursting through ->
// edge wear and scratches cutting back to bright metal -> salt, grime,
// dust, wet. Metallic/roughness follow the layers (rust and paint are
// dielectric and rough; worn edges and scratches are smooth metal).
// Patterns (uniform branch, no keywords): none, plate + rivets,
// corrugated (76 mm pitch), diamond tread, panel seams. Relief is a
// heightfield: derivative bump normal always, plus gated parallax
// occlusion mapping (POM) over seams/rivets/corrugation/tread/rust crust.
// Projection: triplanar (world metres, no UVs/tangents needed) or UV.
// NOT URP/HDRP. Quest standalone audit: target 3.0 (ES3.0-safe), no custom
// keywords or multi_compile (preset/pattern/projection are float uniforms,
// no variant explosion), no dynamic array indexing, optional layers
// (pitting, scratches, salt) uniform-gated, triplanar axes under 0.4%
// skipped, POM gated by steps, distance fade and head-on skip. UV route
// evaluates the material once and is the cheap route for hero props.
// Unity compile and Quest frame time are NOT verified — check the Console
// on import and profile in headset.
// Optimisation pass (output-identical by construction, no precision or
// property/default changes): scratch break-up noise is skipped where the
// scratch line mask is exactly zero; the POM march reuses the previous
// step's height instead of recomputing it; paint/grain/streak/POM-crust
// noise is skipped only when its controlling value is exactly zero, where
// the result provably cannot affect the output. No frame-time gain is
// claimed — profile in headset.
Shader "Quest/RustedMetal"
{
    Properties
    {
        [Header(Preset PBR set - needs Editor folder)]
        [Enum(Custom,0,Rusty Farm Gate,1,Black Cast Iron,2,Corten Weathering Steel,3,Galvanized Corrugated Sheet,4,Ship Hull Plate,5,Old Car Enamel Red,6,Industrial Grey Beam,7,Bare Mill-Scale Steel,8,Copper Verdigris,9,Bronze Tarnished,10,White Enamel, Rust Bleed,11,Riveted Water Tank,12,Diamond Tread Walkway,13,Railway Iron,14,Farm Machinery Red,15,Blue Barrel Drum,16,Forge / Burnt Iron,17,Seaside Railing,18,Bronze Polished,19,Gold Tarnished,20,Gold Polished,21,Silver Tarnished,22,Silver Polished,23)]
        _Preset ("Preset (applies set, then tweak freely)", Float) = 1
        [Header(Paint layer)]
        _PaintColor ("Paint colour", Color) = (0.0331, 0.0844, 0.0497, 1)
        _PaintCover ("Paint coverage", Range(0, 1)) = 0.72
        _PaintRoughness ("Paint roughness", Range(0.05, 1)) = 0.5
        _PaintFade ("Paint fade / chalking", Range(0, 1)) = 0.35
        _Flaking ("Paint flaking / chips", Range(0, 1)) = 0.6
        [Header(Base metal)]
        _MetalColor ("Metal colour", Color) = (0.1845, 0.2016, 0.2159, 1)
        _MetalRoughness ("Metal roughness", Range(0.05, 1)) = 0.42
        _Metallic ("Metallic (bare metal)", Range(0, 1)) = 1
        [Header(Rust / corrosion)]
        _RustAmount ("Rust amount", Range(0, 1)) = 0.55
        _RustScale ("Rust scale", Range(0.2, 4)) = 1
        _RustDark ("Rust dark (old centre)", Color) = (0.0497, 0.0137, 0.0044, 1)
        _RustBright ("Rust bright (fresh edge)", Color) = (0.3916, 0.0931, 0.0176, 1)
        _EdgeRust ("Edge / curvature rust", Range(0, 1)) = 0.65
        _UpRust ("Up-facing pooling rust", Range(0, 1)) = 0.45
        _Streaks ("Gravity rust streaks", Range(0, 1)) = 0.5
        _Pitting ("Pitting", Range(0, 1)) = 0.55
        [Header(Wear and dirt)]
        _EdgeWear ("Edge wear (bright metal)", Range(0, 1)) = 0.45
        _Scratches ("Scratches", Range(0, 1)) = 0.3
        _Grime ("Grime", Range(0, 1)) = 0.3
        _Dust ("Dust (up-facing)", Range(0, 1)) = 0.25
        _Salt ("Salt / white corrosion", Range(0, 1)) = 0
        _Wet ("Wet (darken + sheen)", Range(0, 1)) = 0
        [Header(Pattern)]
        [Enum(None,0,Plate and Rivets,1,Corrugated,2,Diamond Tread,3,Panel Seams,4)] _Pattern ("Pattern", Float) = 0
        _PlateSize ("Plate size (m)", Range(0.15, 2)) = 0.6
        _RivetSize ("Rivet radius (m)", Range(0.005, 0.06)) = 0.016
        _SeamDepth ("Seam / profile depth", Range(0, 1)) = 0.7
        [Header(Projection)]
        [Enum(Triplanar,0,UV,1)] _Projection ("Projection", Float) = 0
        _PatternScale ("Pattern scale (x, smaller = bigger features)", Range(0.25, 4)) = 1
        _BlendSharpness ("Triplanar blend sharpness", Range(1, 16)) = 6
        _UVScale ("UV scale X (m per UV unit)", Range(0.1, 20)) = 2
        _UVScaleY ("UV scale Y (m per UV unit)", Range(0.1, 20)) = 2
        _Rotation ("Projection rotation (deg)", Range(-90, 90)) = 0
        _Seed ("Variation seed", Range(0, 100)) = 7
        _AntiRepeat ("Anti-repeat macro variation", Range(0, 1)) = 0.5
        [Header(Relief and POM - Quest gate)]
        _Relief ("Relief strength (normal)", Range(0, 2)) = 1
        _Grain ("Surface grain", Range(0, 1)) = 0.5
        _POMDepth ("POM depth (m)", Range(0, 0.05)) = 0.012
        _POMSteps ("POM steps (0 = off)", Range(0, 24)) = 8
        _POMFadeDistance ("POM fade distance (m)", Range(2, 60)) = 20
        [Header(Bake - used by Editor bake window)]
        [HideInInspector] _BakeMode ("Bake Mode", Float) = 0
        [HideInInspector] _BakePeriod ("Bake Period (m)", Float) = 0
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
        float4 _PaintColor;
        float _PaintCover;
        float _PaintRoughness;
        float _PaintFade;
        float _Flaking;
        float4 _MetalColor;
        float _MetalRoughness;
        float _Metallic;
        float _RustAmount;
        float _RustScale;
        float4 _RustDark;
        float4 _RustBright;
        float _EdgeRust;
        float _UpRust;
        float _Streaks;
        float _Pitting;
        float _EdgeWear;
        float _Scratches;
        float _Grime;
        float _Dust;
        float _Salt;
        float _Wet;
        float _Pattern;
        float _PlateSize;
        float _RivetSize;
        float _SeamDepth;
        float _Projection;
        float _PatternScale;
        float _BlendSharpness;
        float _UVScale;
        float _UVScaleY;
        float _Rotation;
        float _Seed;
        float _AntiRepeat;
        float _Relief;
        float _Grain;
        float _POMDepth;
        float _POMSteps;
        float _POMFadeDistance;
        float _BakeMode;
        float _BakePeriod;
        struct Input
        {
            float3 worldPos;
            float3 worldNormal;
            float2 uv_MainTex;
            INTERNAL_DATA
        };
        // Tangent = horizontal contour in WORLD space, so meshes need no
        // tangents and the tangent-space normal lines up with the frame
        // surf() builds (T = cross(up, worldNormal)). Build the desired
        // world tangent, then transform it back to object space: Unity
        // transforms it forward again, so the frame surf() assumes is the
        // frame Unity reconstructs o.Normal in, even on rotated/scaled
        // objects.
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
// Value noise with optional cell period (per > 0 wraps cell indices, used
// by the bake window so baked textures tile; per = 0 is plain noise).
float vnoise(float2 p,float per){float2 i=floor(p),f=frac(p);f=f*f*(3.0-2.0*f);
 if(per>0.5) i=i-per*floor(i/per);
 float2 i1=i+1.0; if(per>0.5) i1=i1-per*floor(i1/per);
 float a=hash21(i),b=hash21(float2(i1.x,i.y)),c=hash21(float2(i.x,i1.y)),d=hash21(i1);
 return lerp(lerp(a,b,f.x),lerp(c,d,f.x),f.y);}
float fbm(float2 p,float per){return vnoise(p,per)*0.55+vnoise(p*2.0+13.7,per*2.0)*0.30+vnoise(p*4.0+7.3,per*4.0)*0.15;}
float fbm2(float2 p,float per){return vnoise(p,per)*0.65+vnoise(p*2.0+9.1,per*2.0)*0.35;}
// Bake helpers: snap a noise frequency so a whole number of cells fits the
// bake period, making that layer tile exactly.
float freqAdj(float f){ if(_BakePeriod>0.001) return max(1.0,round(f*_BakePeriod))/_BakePeriod; return f; }
float perFor(float f){ if(_BakePeriod>0.001) return max(1.0,round(f*_BakePeriod)); return 0.0; }
float2 rot2cs(float2 p,float2 cs){return float2(cs.x*p.x-cs.y*p.y,cs.y*p.x+cs.x*p.y);}

struct Pat { float h; float seam; float rivet; float halo; float crest; float tone; };
// Pattern heightfield + cavity/crest masks in pattern metres.
Pat patternField(float2 q, int pat)
{
    Pat r; r.h = 0.0; r.seam = 0.0; r.rivet = 0.0; r.halo = 0.0; r.crest = 0.0; r.tone = 0.5;
    if (pat == 1 || pat == 4)
    {
        float2 cell = q / _PlateSize;
        float2 f = frac(cell);
        float dEdge = min(min(f.x, 1.0 - f.x), min(f.y, 1.0 - f.y)) * _PlateSize;
        r.seam = smoothstep(0.014, 0.002, dEdge);
        r.h -= r.seam * 0.55 * _SeamDepth;
        r.tone = hash21(floor(cell) + _Seed * 3.17);
        if (pat == 1)
        {
            float spacing = _PlateSize * 0.25;
            float inset = clamp(_PlateSize * 0.09, 0.03, 0.09);
            float2 base = floor(cell) * _PlateSize;
            float2 c1 = float2(round(q.x / spacing) * spacing, base.y + inset);
            float2 c2 = float2(round(q.x / spacing) * spacing, base.y + _PlateSize - inset);
            float2 c3 = float2(base.x + inset, round(q.y / spacing) * spacing);
            float2 c4 = float2(base.x + _PlateSize - inset, round(q.y / spacing) * spacing);
            float d = min(min(length(q - c1), length(q - c2)),
                          min(length(q - c3), length(q - c4)));
            r.rivet = smoothstep(_RivetSize, _RivetSize * 0.45, d);
            r.h += r.rivet * 0.6;
            r.halo = smoothstep(_RivetSize * 3.4, _RivetSize * 1.15, d) * (1.0 - r.rivet);
            r.crest = r.rivet;
        }
    }
    else if (pat == 2)
    {
        // Corrugated sheet: standard 76 mm pitch.
        float ph = sin(q.x * 82.67);
        r.h += ph * 0.48 * _SeamDepth;
        r.crest = smoothstep(0.55, 0.95, ph);
        r.seam = smoothstep(-0.55, -0.95, ph); // trough = cavity
    }
    else if (pat == 3)
    {
        // Diamond tread: alternating diagonal bars, cell = plate/4 so the
        // bake period (whole plates) always contains whole tread cells.
        float s = _PlateSize * 0.25;
        float2 g = q / s;
        float2 id = floor(g);
        float2 f = frac(g) - 0.5;
        float parity = frac((id.x + id.y) * 0.5) * 2.0; // 0 or 1
        float ang = lerp(0.7854, -0.7854, parity);
        float2 uv = rot2cs(f, float2(cos(ang), sin(ang)));
        float2 dd = max(abs(uv) - float2(0.30, 0.055), 0.0);
        float bar = smoothstep(0.10, 0.015, length(dd));
        r.h += bar * 0.55 * _SeamDepth;
        r.crest = bar;
        r.tone = hash21(id + _Seed * 1.31);
    }
    return r;
}

// Pitted corrosion: jittered cell points, dark pits where points land.
float pitMask(float2 p)
{
    float2 id = floor(p);
    float best = 8.0;
    for (int j = -1; j <= 1; j++)
    for (int i = -1; i <= 1; i++)
    {
        float2 c = id + float2(i, j);
        float2 pt = c + float2(hash21(c + 11.3), hash21(c + 27.9));
        best = min(best, length(p - pt));
    }
    return smoothstep(0.34, 0.07, best);
}

// Thin scratch lines revealing bright metal, broken up along their length.
float scratchMask(float2 p, float macro)
{
    float rows = freqAdj(90.0);
    float y = p.y * rows + macro * 7.0;
    float f = abs(frac(y) - 0.5);
    float line = smoothstep(0.482, 0.5, f);
    // Exact early-out: breaks only multiply line, so where line is zero
    // the break-up noise cannot change the result.
    if (line <= 0.0) return 0.0;
    float breaks = smoothstep(0.42, 0.72, fbm2(p * freqAdj(2.5) + 41.7, perFor(2.5)));
    return line * breaks;
}

struct Surf { float3 albedo; float height; float roughness; float metallic; float occlusion; };

// One material evaluation in pattern metres q. edgeF/upF/streakM are the
// world-space smart masks (computed once in surf, shared by triplanar
// planes); aa fades fine detail out at distance.
Surf evalPlane(float2 q, float edgeF, float upF, float streakM, float aa, int pat)
{
    float2 sp = q + _Seed * 17.31;
    float macro = fbm(sp * freqAdj(0.35), perFor(0.35));
    Pat pf = patternField(q, pat);

    // --- rust field ---
    float rustN = fbm(sp * freqAdj(2.6 * _RustScale), perFor(2.6 * _RustScale));
    float rustFine = fbm2(sp * freqAdj(14.0 * _RustScale) + 31.7, perFor(14.0 * _RustScale));
    float rustField = rustN * 0.72 + rustFine * 0.28;
    float rustThresh = 1.08 - _RustAmount * 0.95;
    float rustMask = smoothstep(rustThresh, rustThresh + 0.22,
        rustField + edgeF * _EdgeRust * 0.27
                  + upF * _UpRust * 0.24 * (0.4 + 0.6 * rustN)
                  + pf.seam * 0.22 * _RustAmount
                  + pf.halo * 0.30 * _RustAmount);
    rustMask = saturate(rustMask + streakM * (0.35 + 0.65 * rustFine));

    // --- paint field ---
    // Exact-zero skip: at _PaintCover 0 the paint threshold is 1.02,
    // above any paint field value, so paintMask is 0 and paintN (used
    // only for the paint colour, blended by that zero mask) cannot
    // affect the output. Several presets set Paint Coverage 0.
    float paintN = 0.0;
    if (_PaintCover != 0.0)
        paintN = fbm(sp * freqAdj(3.4) + 57.3, perFor(3.4));
    float chipN = fbm2(sp * freqAdj(26.0) + 91.2, perFor(26.0));
    float paintField = paintN * 0.62 + chipN * 0.38;
    float paintThresh = 1.02 - _PaintCover * 1.12;
    float paintMask = smoothstep(paintThresh, paintThresh + 0.16,
        paintField - _Flaking * 0.20 * smoothstep(0.55, 0.82, chipN) * aa);
    paintMask *= 1.0 - edgeF * _EdgeWear * 0.85;
    paintMask *= 1.0 - pf.crest * _EdgeWear * 0.45;
    paintMask *= 1.0 - rustMask * 0.78;

    // --- detail masks (uniform-gated) ---
    float pit = 0.0;
    if (_Pitting > 0.01)
        pit = pitMask(sp * freqAdj(38.0 * _RustScale)) * _Pitting
              * (0.25 + 0.75 * rustMask) * aa;
    float scratch = 0.0;
    if (_Scratches > 0.01)
        scratch = scratchMask(sp, macro) * _Scratches * aa;
    float saltM = 0.0;
    if (_Salt > 0.01)
        saltM = smoothstep(0.60, 0.85, fbm2(sp * freqAdj(9.0) + 123.4, perFor(9.0))) * _Salt;
    // Exact-zero skip: grainN is only ever multiplied by _Grain.
    float grainN = 0.0;
    if (_Grain != 0.0)
        grainN = vnoise(sp * freqAdj(160.0), perFor(160.0));

    // --- colours ---
    float toneVar = lerp(1.0, 0.80 + 0.40 * macro, _AntiRepeat)
                  * lerp(1.0, 0.90 + 0.20 * pf.tone, step(0.5, float(pat)) * 0.7);
    float3 metalCol = _MetalColor.rgb * toneVar * (0.88 + 0.24 * grainN * _Grain);
    float rustAge = saturate(rustFine * 0.85 + (rustField - rustThresh) * 1.1);
    float3 rustCol = lerp(_RustDark.rgb, _RustBright.rgb, rustAge)
                   * (0.75 + 0.5 * chipN) * toneVar;
    float3 paintPale = lerp(_PaintColor.rgb, float3(0.55, 0.55, 0.52),
                            0.45);
    float3 paintCol = lerp(_PaintColor.rgb, paintPale,
                           _PaintFade * (0.35 + 0.65 * paintN))
                    * (0.85 + 0.30 * paintN) * toneVar;
    float3 brightMetal = metalCol * 1.45 + 0.06;

    float3 albedo = metalCol;
    albedo = lerp(albedo, rustCol, rustMask);
    albedo = lerp(albedo, paintCol, paintMask * (1.0 - rustMask * 0.85));
    // Streaks run over paint too.
    albedo = lerp(albedo, rustCol * 0.92, streakM * 0.55 * (1.0 - rustMask));
    float wearM = saturate(edgeF * _EdgeWear + pf.crest * _EdgeWear * 0.55)
                * (1.0 - rustMask * 0.85);
    albedo = lerp(albedo, brightMetal, wearM * 0.8);
    albedo = lerp(albedo, brightMetal, scratch * (1.0 - rustMask * 0.6));
    albedo = lerp(albedo, float3(0.62, 0.63, 0.60), saltM * 0.8);
    float grimeM = _Grime * smoothstep(0.52, 0.85, 1.0 - macro)
                 * (0.45 + 0.55 * (1.0 - upF));
    albedo *= 1.0 - grimeM * 0.55;
    float dustM = _Dust * upF * smoothstep(0.38, 0.75, macro);
    albedo = lerp(albedo, float3(0.42, 0.38, 0.32), dustM * 0.7);
    albedo *= 1.0 - pit * 0.45;
    albedo *= 1.0 - _Wet * 0.35;

    float roughness = _MetalRoughness;
    roughness = lerp(roughness, _PaintRoughness, paintMask);
    roughness = lerp(roughness, 0.96, rustMask);
    roughness = lerp(roughness, 0.22, saturate(wearM + scratch) * 0.85);
    roughness = saturate(roughness + saltM * 0.25 + dustM * 0.3 + pit * 0.2);
    roughness *= 1.0 - _Wet * 0.55;

    float metallic = _Metallic * (1.0 - paintMask) * (1.0 - rustMask)
                   * (1.0 - saltM);
    metallic = saturate(metallic + _Metallic * saturate(wearM + scratch));

    float occlusion = saturate(1.0 - pf.seam * 0.45 * _SeamDepth
                                 - pit * 0.5 - rustMask * 0.16
                                 - grimeM * 0.25 - pf.halo * 0.15);

    float height = 0.55 + pf.h * 0.5
                 + rustMask * (0.08 + 0.18 * rustFine)
                 - pit * 0.24 + paintMask * 0.05
                 + (grainN - 0.5) * 0.10 * _Grain * aa;

    Surf s;
    s.albedo = albedo;
    s.height = height;
    s.roughness = roughness;
    s.metallic = metallic;
    s.occlusion = occlusion;
    return s;
}

// Cheap height for the POM march: pattern + coarse rust crust only.
float heightField(float2 q, int pat)
{
    Pat pf = patternField(q, pat);
    // Exact-zero skip: crust is only multiplied by _RustAmount below.
    float crust = 0.0;
    if (_RustAmount != 0.0)
        crust = fbm(q * freqAdj(2.6 * _RustScale) + _Seed * 17.31,
                    perFor(2.6 * _RustScale));
    return 0.55 + pf.h * 0.5 + crust * 0.16 * _RustAmount;
}

float2 pomMarch(float2 p, float2 marchDir, float depth, float steps, int pat)
{
    float layerH = 1.0 / steps;
    float curLayer = 0.0;
    float2 delta = marchDir * depth / steps;
    float2 curP = p;
    float curH = heightField(curP, pat);
    // Reuse: prevH keeps the height at the previous march point, which
    // the interpolation below needs again — recomputing heightField
    // there was one wasted pattern+noise evaluation per marched
    // fragment. Same value, up to float rounding in reconstructing
    // that point as curP + delta.
    float prevH = curH;
    int marched = 0;
    [loop]
    for (int i = 0; i < 24; i++)
    {
        if (curLayer >= curH || i >= (int)steps) break;
        prevH = curH;
        curP -= delta;
        curH = heightField(curP, pat);
        curLayer += layerH;
        marched++;
    }
    float2 prevP = curP + delta;
    float afterH = curH - curLayer;
    float beforeH;
    if (marched > 0)
        beforeH = prevH - curLayer + layerH;
    else
        beforeH = heightField(prevP, pat) - curLayer + layerH;
    float w = afterH / max(afterH - beforeH, 0.0001);
    return lerp(curP, prevP, saturate(w)) - p;
}

float3 perturbNormal(float3 wp, float3 n, float height, float strength)
{
    float3 dpx = ddx(wp), dpy = ddy(wp);
    float dhx = ddx(height), dhy = ddy(height);
    float3 r1 = cross(dpy, n), r2 = cross(n, dpx);
    float det = dot(dpx, r1);
    float3 grad = sign(det) * (dhx * r1 + dhy * r2);
    return normalize(abs(det) * n - strength * grad);
}

        void surf(Input IN, inout SurfaceOutputStandard o)
        {
            float3 wp = IN.worldPos;
            float3 n = normalize(IN.worldNormal);
            int pat = (int)floor(_Pattern + 0.5);
            float rotRad = radians(_Rotation);
            float2 rotCS = float2(cos(rotRad), sin(rotRad));

            // Bake modes (Editor window): output unlit via Emission.
            // 1 albedo, 2 tangent normal, 3 height, 4 mask (rough, metal,
            // AO). World smart masks (edge/streak/up) are excluded — they
            // belong to the placed object, not the tileable base material.
            if (_BakeMode > 0.5)
            {
                float2 bp = float2(IN.uv_MainTex.x * _UVScale,
                                   IN.uv_MainTex.y * _UVScaleY);
                o.Albedo = 0; o.Metallic = 0; o.Smoothness = 0;
                o.Normal = float3(0, 0, 1); o.Occlusion = 1; o.Alpha = 1;
                if (_BakeMode < 1.5)
                {
                    o.Emission = evalPlane(bp, 0.0, 0.25, 0.0, 1.0, pat).albedo;
                }
                else if (_BakeMode < 2.5)
                {
                    float e = max(_BakePeriod, 0.1) / 512.0;
                    float h0 = evalPlane(bp, 0.0, 0.25, 0.0, 1.0, pat).height;
                    float hx = evalPlane(bp + float2(e, 0), 0.0, 0.25, 0.0, 1.0, pat).height;
                    float hy = evalPlane(bp + float2(0, e), 0.0, 0.25, 0.0, 1.0, pat).height;
                    float str = 0.02 * _Relief;
                    o.Emission = normalize(float3(-(hx - h0) * str / e,
                                                  -(hy - h0) * str / e, 1.0)) * 0.5 + 0.5;
                }
                else if (_BakeMode < 3.5)
                {
                    o.Emission = evalPlane(bp, 0.0, 0.25, 0.0, 1.0, pat).height;
                }
                else
                {
                    Surf bs = evalPlane(bp, 0.0, 0.25, 0.0, 1.0, pat);
                    o.Emission = float3(bs.roughness, bs.metallic, bs.occlusion);
                }
                return;
            }

            // --- world-space smart masks ---
            // Curvature estimate: normal change per metre of surface.
            float curv = length(fwidth(n)) / max(length(fwidth(wp)), 0.00001);
            float edgeF = smoothstep(2.0, 30.0, curv);
            float upF = saturate(n.y);
            float horiz = (abs(n.x) * wp.z + abs(n.z) * wp.x)
                        / max(abs(n.x) + abs(n.z), 0.001);
            // Exact-zero skip: streakN only feeds streakM, which is
            // multiplied by _Streaks.
            float streakN = 0.0;
            if (_Streaks != 0.0)
                streakN = vnoise(float2(horiz * 26.0, wp.y * 1.25), 0.0);
            float streakM = _Streaks * (1.0 - abs(n.y))
                          * smoothstep(0.58, 0.86, streakN)
                          * (0.30 + 0.70 * _RustAmount) * 0.75;

            float3 camVec = _WorldSpaceCameraPos - wp;
            float camDist = length(camVec);
            float3 viewDir = camVec / max(camDist, 0.0001);
            int proj = (int)floor(_Projection + 0.5);

            // --- POM over the pattern/rust heightfield, gated for Quest ---
            // Steps 0 / depth faded out skips the march (uniform branch);
            // near head-on views whose max offset is under 0.5 mm skip it
            // per fragment. UV marches in pattern space; triplanar marches
            // the dominant plane and offsets world position.
            float pomDepth = _POMDepth * saturate(1.0 - camDist / max(_POMFadeDistance, 0.01));
            float2 pUV = rot2cs(float2(IN.uv_MainTex.x * _UVScale,
                                       IN.uv_MainTex.y * _UVScaleY)
                                * _PatternScale, rotCS);
            if (_POMSteps > 0.5 && pomDepth > 0.0004)
            {
                float3 axisU, axisV;
                float2 planeP;
                if (proj == 1)
                {
                    axisU = float3(1, 0, 0); axisV = float3(0, 1, 0);
                    planeP = pUV;
                }
                else
                {
                    float3 an = abs(n);
                    if (an.x >= an.y && an.x >= an.z) { axisU = float3(0,0,1); axisV = float3(0,1,0); }
                    else if (an.y >= an.z)            { axisU = float3(1,0,0); axisV = float3(0,0,-1); }
                    else                              { axisU = float3(1,0,0); axisV = float3(0,1,0); }
                    planeP = rot2cs(float2(dot(wp, axisU), dot(wp, axisV))
                                    * _PatternScale, rotCS);
                }
                float2 viewP = rot2cs(float2(dot(viewDir, axisU),
                                             dot(viewDir, axisV)), rotCS);
                float viewN = max(abs(dot(viewDir, n)), 0.18);
                float2 marchDir = viewP / viewN;
                if (dot(marchDir, marchDir) * pomDepth * pomDepth > 2.5e-7)
                {
                    float steps = clamp(floor(_POMSteps + 0.5), 1.0, 24.0);
                    float2 off = pomMarch(planeP, marchDir,
                                          pomDepth * _PatternScale, steps, pat);
                    if (proj == 1)
                    {
                        pUV = planeP + off;
                    }
                    else
                    {
                        float2 offW = rot2cs(off, float2(rotCS.x, -rotCS.y))
                                    / max(_PatternScale, 0.001);
                        wp += axisU * offW.x + axisV * offW.y;
                    }
                }
            }

            Surf s;
            if (proj == 0)
            {
                // Triplanar in world metres: no UVs or tangents needed.
                // Axes under 0.4% weight are skipped entirely.
                float3 w = pow(abs(n), _BlendSharpness);
                w *= step(0.004, w);
                w /= max(w.x + w.y + w.z, 0.0001);
                float aaX = saturate(1.0 - length(fwidth(wp.zy)) * 220.0);
                float aaY = saturate(1.0 - length(fwidth(wp.xz)) * 220.0);
                float aaZ = saturate(1.0 - length(fwidth(wp.xy)) * 220.0);
                Surf sx; sx.albedo = 0; sx.height = 0; sx.roughness = 0; sx.metallic = 0; sx.occlusion = 0;
                Surf sy = sx, sz = sx;
                if (w.x > 0.0) sx = evalPlane(rot2cs(float2(wp.z * sign(n.x), wp.y) * _PatternScale, rotCS), edgeF, upF, streakM, aaX, pat);
                if (w.y > 0.0) sy = evalPlane(rot2cs(float2(wp.x, -wp.z * sign(n.y)) * _PatternScale, rotCS), edgeF, upF, streakM, aaY, pat);
                if (w.z > 0.0) sz = evalPlane(rot2cs(float2(wp.x * sign(n.z), wp.y) * _PatternScale, rotCS), edgeF, upF, streakM, aaZ, pat);
                s.albedo = sx.albedo * w.x + sy.albedo * w.y + sz.albedo * w.z;
                s.height = sx.height * w.x + sy.height * w.y + sz.height * w.z;
                s.roughness = sx.roughness * w.x + sy.roughness * w.y + sz.roughness * w.z;
                s.metallic = sx.metallic * w.x + sy.metallic * w.y + sz.metallic * w.z;
                s.occlusion = sx.occlusion * w.x + sy.occlusion * w.y + sz.occlusion * w.z;
            }
            else
            {
                float aa = saturate(1.0 - length(fwidth(pUV)) * 220.0);
                s = evalPlane(pUV, edgeF, upF, streakM, aa, pat);
            }

            // Relief normal in world space, then into the contour frame
            // vert() set up (T = cross(up, n), B = cross(n, T)).
            float3 Traw = cross(float3(0, 1, 0), n);
            float tl = length(Traw);
            float3 T = tl > 0.02 ? Traw / tl : float3(1, 0, 0);
            float3 B = cross(n, T);
            float3 pn = perturbNormal(IN.worldPos, n, s.height,
                                      0.02 * _Relief);
            o.Normal = normalize(float3(dot(pn, T), dot(pn, B), dot(pn, n)));
            o.Albedo = s.albedo;
            o.Metallic = s.metallic;
            o.Smoothness = 1.0 - s.roughness;
            o.Occlusion = s.occlusion;
            o.Alpha = 1.0;
        }
        ENDCG
    }
    CustomEditor "RustedMetalShaderGUI"
    FallBack "Diffuse"
}
