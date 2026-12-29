// World in Conflict Modernized: light from fire and explosions, then a restrained film-like finish. Runs before the HUD is drawn.
#include "WiCModern_Common.fxh"
uniform float FIRE < ui_type = "slider"; ui_min = 0; ui_max = 4; ui_label = "Light from fire and explosions"; > = 0.8;
uniform float CLARITY < ui_type = "slider"; ui_min = 0; ui_max = 1; ui_label = "Depth (large-area contrast)"; > = 0.50;
uniform float CONTRAST < ui_type = "slider"; ui_min = 0; ui_max = 1; ui_label = "Contrast"; > = 0.16;
uniform float NEUTRAL < ui_type = "slider"; ui_min = 0; ui_max = 1; ui_label = "Remove yellow-green cast"; > = 0.45;
uniform float VIBRANCE < ui_type = "slider"; ui_min = 0; ui_max = 1; ui_label = "Vibrance of dull colours"; > = 0.15;
uniform int VIEW < ui_type = "combo"; ui_items = "Picture\0Detected fire\0Light it casts\0"; > = 0;
texture WE { Width = BUFFER_WIDTH / 4; Height = BUFFER_HEIGHT / 4; Format = RGBA16F; MipLevels = 5; }; SAMP(sE, WE, LINEAR)
texture WF { Width = BUFFER_WIDTH / 4; Height = BUFFER_HEIGHT / 4; Format = RGBA16F; }; SAMP(sF, WF, LINEAR)
texture WF2 { Width = BUFFER_WIDTH / 4; Height = BUFFER_HEIGHT / 4; Format = RGBA16F; }; SAMP(sF2, WF2, LINEAR)
texture WL { Width = BUFFER_WIDTH / 4; Height = BUFFER_HEIGHT / 4; Format = R16F; MipLevels = 8; }; SAMP(sL, WL, LINEAR)
void PS_Emit(float4 p : SV_Position, float2 uv : TEXCOORD, out float4 e : SV_Target0, out float l : SV_Target1) {
    float3 s = tex2Dlod(ReShade::BackBuffer, float4(uv, 0, 0)).rgb, c = ToLin(s); float3 under = tex2Dlod(sOp, float4(uv, 0, 1)).rgb; float3 add = max(c - under, 0);      // what smoke, fire and tracers added to the scene
    float warm = saturate((c.r - c.b * 1.5) / (c.r + 0.05) * 2.2) * smoothstep(0.45, 1.4, c.r) * smoothstep(0.36, 0.60, s.r - ToGam(under).r) * (1 - smoothstep(0.45, 0.72, Luma(ToGam(under))));     // compared as displayed: sunlit sand made a little brighter by bloom is not fire
    e = float4(min(add, 12) * warm, 1); l = log2(Luma(c) + 0.004); }
float4 PS_Fire(float4 p : SV_Position, float2 uv : TEXCOORD) : SV_Target {
    if (Luma(tex2Dlod(sE, float4(0.5, 0.5, 0, 9)).rgb) + Luma(tex2Dlod(sE, float4(uv, 0, 4)).rgb) < -1) return 0;
    float z = tex2Dlod(sZ, float4(uv, 0, 1)).x; if (z > 1200.0) return 0; float3 P = Pos(uv, z), N = NormalAt(uv), sum = 0; float a0 = IGN(p.xy) * 6.2831853;
    float R = 26.0; float rad = clamp(R / (z * TANF.x) * 0.5, 0.03, 0.30);
    for (int i = 0; i < 40; i++) { float t = sqrt((i + 0.5) / 40.0); float2 o; sincos(a0 + i * 2.3999632, o.y, o.x); float2 q = uv + o * t * rad * float2(1, BUFFER_ASPECT_RATIO); if (any(abs(q - 0.5) > 0.5)) continue;
        float3 e = tex2Dlod(sE, float4(q, 0, 2.5)).rgb; float ez = min(tex2Dlod(sZ, float4(q, 0, 3)).x, z + R); float3 L = Pos(q, ez) - P; L.y -= 1.5; float d2 = dot(L, L) + 4.0; float w = saturate(1 - d2 / (R * R)); w *= w;
        sum += e * w * (saturate(dot(N, L * rsqrt(d2))) * 0.85 + 0.15) * (28.0 / (d2 + 28.0) + 0.12); }
    return float4(sum / 40.0 * 9.0, 1); }
float4 FB(sampler s, float2 uv, float2 d) { float z = tex2Dlod(sZ, float4(uv, 0, 1)).x; float4 a = 0; float w = 0; for (int i = -4; i <= 4; i++) { float2 q = uv + d * i * 1.5 * float2(4 * BUFFER_RCP_WIDTH, 4 * BUFFER_RCP_HEIGHT); float k = exp(-0.1 * i * i) * exp(-abs(tex2Dlod(sZ, float4(q, 0, 1)).x - z) / z * 10); a += tex2Dlod(s, float4(q, 0, 0)) * k; w += k; } return a / w; }
float4 PS_FX(float4 p : SV_Position, float2 uv : TEXCOORD) : SV_Target { return FB(sF, uv, float2(1, 0)); }
float4 PS_FY(float4 p : SV_Position, float2 uv : TEXCOORD) : SV_Target { return FB(sF2, uv, float2(0, 1)); }
float4 PS_Finish(float4 p : SV_Position, float2 uv : TEXCOORD) : SV_Target {
    float3 s = tex2Dfetch(ReShade::BackBuffer, int2(p.xy), 0).rgb; float3 c = ToLin(s); float3 fire = tex2Dlod(sF, float4(uv, 0, 0)).rgb * FIRE;
    if (VIEW == 1) return float4(ToGam(tex2Dlod(sE, float4(uv, 0, 0)).rgb), 1); if (VIEW == 2) return float4(ToGam(fire), 1);
    c += fire * saturate(s * 1.3 + 0.04) * (1 - smoothstep(0.55, 0.9, Luma(s)));                                    // light the surroundings, not the fireball itself
    float l = log2(Luma(c) + 0.004), m = tex2Dlod(sL, float4(uv, 0, 5)).x * 0.5 + tex2Dlod(sL, float4(uv, 0, 6.5)).x * 0.5; float d = l - m; c *= exp2(d * (d < 0 ? 0.5 : 1.0 - smoothstep(0.4, 1.0, Luma(s))) / (1 + abs(d) * 0.6) * CLARITY * 0.55 * (tex2Dlod(sZ, float4(uv, 0, 0)).x > 2000.0 ? 0.35 : 1.0));        // broad light and shade, not edge sharpening
    float lum = Luma(c); float3 g = c; g.g *= 1 - 0.055 * NEUTRAL; g.b *= 1 + 0.20 * NEUTRAL; g.r *= 1 + 0.012 * NEUTRAL; g *= lum / max(Luma(g), 1e-5); c = g;
    float hi = smoothstep(0.02, 0.9, lum); c *= lerp(float3(0.97, 0.995, 1.06), float3(1.02, 1.0, 0.965), hi);                                                 // sky-lit shade slightly cool, sun slightly warm
    float sat = (max(c.r, max(c.g, c.b)) - min(c.r, min(c.g, c.b))) / (max(c.r, max(c.g, c.b)) + 1e-4); c = max(lerp(Luma(c).xxx, c, 1 + VIBRANCE * (1 - sat)), 0);
    float3 o = ToGam(c); float y = Luma(o); float y2 = lerp(y, y * y * (3 - 2 * y), CONTRAST * smoothstep(0.0, 0.25, y)); o *= y2 / max(y, 1e-4);
    o = lerp(o, s, saturate(Luma(tex2Dlod(sE, float4(uv, 0, 0)).rgb) * 1.6));                                       // fire keeps the colours its artists painted
    return float4(o + (IGN(p.xy) - 0.5) / 255.0, 1); }
technique WiCModern_Finish {
    pass { VertexShader = PostProcessVS; PixelShader = PS_Emit; RenderTarget0 = WE; RenderTarget1 = WL; }
    pass { VertexShader = PostProcessVS; PixelShader = PS_Fire; RenderTarget = WF; }
    pass { VertexShader = PostProcessVS; PixelShader = PS_FX; RenderTarget = WF2; }
    pass { VertexShader = PostProcessVS; PixelShader = PS_FY; RenderTarget = WF; }
    pass { VertexShader = PostProcessVS; PixelShader = PS_Finish; RenderTargetWriteMask = 7; }
}
