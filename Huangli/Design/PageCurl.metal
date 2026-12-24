#include <metal_stdlib>
#include <SwiftUI/SwiftUI_Metal.h>
using namespace metal;

// The back of the lifted page. It leans toward the lamp: dark paper needs that light to show, white paper has no room for more.
static half3 lifted(half3 paper, half3 back) {
    half3 c = mix(paper, back, 0.10h);
    return mix(c, half3(1.0h), 0.20h * (1.0h - dot(c, half3(0.3h, 0.6h, 0.1h))));
}

// Rolls a page around a cylinder, from its bottom-right corner toward the finger.
// `page` is the page's rect inside the padded layer; `pull` is the vector from that corner to the finger.
// A pixel at distance x from the corner, along the pull, can show the flat page (x >= a), the page climbing
// the cylinder, or the back of the page once it has come over the top.
[[ stitchable ]] half4 pageCurl(float2 pos, SwiftUI::Layer layer, float4 page, float2 pull, float radius, half4 paper) {
    float D = length(pull);
    if (D < 1.0) return layer.sample(pos);

    float2 n = pull / D;
    float2 corner = page.xy + page.zw;
    float r = min(radius, D / M_PI_F);
    float a = (D + M_PI_F * r) * 0.5;          // where the page leaves the table
    float x = dot(pos - corner, n);

    if (x >= a) {
        half4 back = layer.sample(pos + n * (D - 2.0 * x));
        if (back.a > 0.5) {
            float lift = saturate((x - a) / (r * 2.0));
            half3 c = lifted(paper.rgb, back.rgb) * half(mix(0.90, 1.0, lift));
            return half4(c, 1.0h);
        }
        half4 front = layer.sample(pos);
        // A soft shadow under the flap: how much of the neighbourhood the flap covers.
        float shade = 0.0;
        for (int i = 0; i < 8; i++) {
            float t = float(i) * 0.785398;
            float2 q = pos + float2(cos(t), sin(t)) * (4.0 + float(i % 3) * 4.0);
            float xq = dot(q - corner, n);
            if (xq >= a) shade += layer.sample(q + n * (D - 2.0 * xq)).a;
        }
        front.rgb *= half(1.0 - 0.05 * shade);
        return front;
    }

    if (x > a - r) {
        float t = asin((a - x) / r);
        half4 back = layer.sample(pos + n * (a - r * (M_PI_F - t) - x));
        if (back.a > 0.5) {
            half3 c = lifted(paper.rgb, back.rgb) * half(0.90 - 0.22 * sin(t));
            return half4(c, 1.0h);
        }
        half4 front = layer.sample(pos + n * (a - r * t - x));
        if (front.a > 0.5) return half4(front.rgb * half(1.0 - 0.35 * sin(t)), front.a);
    }

    // The page has left this place: it still throws a shadow on the page below.
    half here = layer.sample(pos).a;
    float fade = 1.0 - saturate((a - r - x) / (r * 1.6 + 1.0));
    return half4(0.0h, 0.0h, 0.0h, here * half(0.28 * fade * fade));
}
