#include <metal_stdlib>
#include <SwiftUI/SwiftUI_Metal.h>
using namespace metal;

// Silk, wood, seal paste and the moon blocks. The light is at the upper left.

static float hash(float2 p) {
    float3 q = fract(float3(p.xyx) * 0.1031);
    q += dot(q, q.yzx + 33.33);
    return fract((q.x + q.y) * q.z);
}

static float noise(float2 p) {
    float2 i = floor(p), f = fract(p);
    f = f * f * (3.0 - 2.0 * f);
    return mix(mix(hash(i), hash(i + float2(1, 0)), f.x), mix(hash(i + float2(0, 1)), hash(i + float2(1, 1)), f.x), f.y);
}

/// The woven figure of the silk: a net of double lozenges with a small flower in each one (菱花). 1 is on the figure.
static float figure(float2 p) {
    const float2 cell = float2(46.0, 64.0);
    float2 q = p / cell;
    float2 in_cell = fract(float2(q.x + q.y, q.x - q.y)) - 0.5;
    float line = (0.5 - max(abs(in_cell.x), abs(in_cell.y))) / length(1.0 / cell);  // points from the edge of the lozenge
    float net = max(1.0 - smoothstep(0.7, 1.2, line), smoothstep(2.9, 3.3, line) * (1.0 - smoothstep(3.8, 4.2, line)));
    float2 c = float2(in_cell.x + in_cell.y, in_cell.x - in_cell.y) * 0.5 * cell;
    float r = length(c), petal = 7.4 * (0.42 + 0.58 * abs(cos(2.0 * atan2(c.y, c.x))));
    float flower = (1.0 - smoothstep(petal - 0.5, petal + 0.3, r)) * smoothstep(1.3, 1.9, r);
    return max(net, flower);
}

/// Damask silk on the cover of a fine book. Figure and ground have one colour: only the direction of the threads differs, so the light finds them apart.
[[ stitchable ]] half4 silk(float2 pos, half4 color, half4 deep) {
    float f = figure(pos);
    float warp = noise(float2(pos.x * 1.6, pos.y * 0.03)) * 0.6 + noise(float2(pos.x * 0.05, pos.y * 1.6 + 40.0)) * 0.4;
    float twill = 0.5 + 0.5 * sin((f > 0.5 ? pos.x - pos.y : pos.x + pos.y) * 2.4);
    float light = 0.55 + 0.45 * noise(pos / 230.0 + 3.0);
    float v = 0.30 + (warp - 0.5) * 0.16 + (twill - 0.5) * 0.07 + f * 0.20 * light + (light - 0.7) * 0.22;
    return half4(mix(deep.rgb, color.rgb, half(clamp(v, 0.0, 1.0))), 1.0h) * color.a;
}

/// 紫檀: nearly black wood with a very fine and long grain, rubbed smooth.
[[ stitchable ]] half4 wood(float2 pos, half4 color, half4 deep) {
    float wave = noise(pos / float2(190.0, 60.0)) * 14.0;
    float y = pos.y + wave;
    float grain = noise(float2(pos.x / 150.0, y / 5.0)) * 0.40 + noise(float2(pos.x / 60.0, y / 1.3)) * 0.35 + noise(float2(pos.x / 26.0, y / 0.6)) * 0.25;
    float body = noise(pos / float2(160.0, 70.0) + 7.0);
    return half4(mix(deep.rgb, color.rgb, half(clamp(0.16 + grain * 0.72 + (body - 0.5) * 0.30, 0.0, 1.0))), 1.0h) * color.a;
}

/// Cinnabar paste under a stone seal: thin in places, and it misses the hollows of the paper.
[[ stitchable ]] half4 sealPaste(float2 p, half4 ink) {
    float thin = 0.92 + 0.08 * smoothstep(0.25, 0.65, noise(p / 11.0 + 13.0));
    float miss = smoothstep(0.80, 0.92, noise(p / 1.1)) * smoothstep(0.55, 0.85, noise(p / 13.0));
    return ink * half(thin * (1.0 - 0.7 * miss));
}

/// Where a horizontal line at `y` crosses one of the two edges of the moon block. `bulge` and `lead` are the curve's control points in `Crescent`.
static float crescentEdge(float y, float bulge, float lead) {
    float s = y;
    for (int i = 0; i < 5; i++) {
        float t = 1.0 - s;
        float at = 3.0 * t * t * s * lead + 3.0 * t * s * s * (1.0 - lead) + s * s * s;
        float slope = 3.0 * t * t * lead + 6.0 * t * s * (1.0 - 2.0 * lead) + 3.0 * s * s * lead;
        s = clamp(s - (at - y) / max(slope, 0.12), 0.0, 1.0);
    }
    return 0.92 * (1.0 - 3.0 * s * (1.0 - s)) + bulge * 3.0 * s * (1.0 - s);
}

/// One moon block (筊杯), cut from bamboo root: a flat side with bare grain and a round side in matte red paint.
/// `turn` is the angle of the block in radians, and `mirror` is -1 for the right one, so the lamp stays in its place.
[[ stitchable ]] half4 moonBlock(float2 p, float2 size, float turn, float mirror) {
    float2 uv = p / size;
    float outer = crescentEdge(clamp(uv.y, 0.0, 1.0), -0.32, 0.06), inner = crescentEdge(clamp(uv.y, 0.0, 1.0), 0.55, 0.28);
    float across = clamp((uv.x - outer) / max(inner - outer, 0.001), 0.0, 1.0) * 2.0 - 1.0;
    float along = uv.y * 2.0 - 1.0;
    float3 lamp = normalize(float3(-0.45 * mirror, -0.60, 0.75));
    float side = cos(turn);

    if (side >= 0.0) {
        float width = (inner - outer) * size.x;
        float grain = noise(float2(across * 9.0 + noise(p / 40.0) * 2.0, p.y / 34.0)) * 0.6 + noise(float2(across * 26.0, p.y / 12.0)) * 0.4;
        float3 wood = mix(float3(0.56, 0.37, 0.19), float3(0.75, 0.55, 0.32), grain);
        wood *= 0.94 + 0.10 * dot(float2(across, along), lamp.xy);
        float rim = smoothstep(5.0, 3.6, (1.0 - abs(across)) * width * 0.5);
        float3 paint = float3(0.42, 0.07, 0.05) * (0.9 + 0.7 * max(0.0, across * lamp.x + along * lamp.y));
        return half4(half3(mix(wood, paint, rim)), 1.0h);
    }
    float bow = across * 0.96;
    float3 n = normalize(float3(bow, along * 0.55 * -1.0, sqrt(1.0 - bow * bow)));
    float diffuse = max(0.0, dot(n, lamp));
    float worn = smoothstep(0.55, 0.85, noise(p / float2(9.0, 26.0))) * (0.35 + 0.65 * across * across);
    // Matte paint: the light only makes the form, and nothing reflects.
    float3 c = float3(0.23, 0.035, 0.03) + float3(0.38, 0.10, 0.07) * diffuse + float3(0.10, 0.08, 0.04) * worn * diffuse;
    return half4(half3(c), 1.0h);
}
