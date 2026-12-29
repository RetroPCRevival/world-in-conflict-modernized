// World in Conflict Modernized: SCREEN-SPACE RAY-TRACED GLOBAL ILLUMINATION (one bounce) + ray-traced ambient occlusion.
// For every half-resolution pixel, RAYS cosine-distributed rays leave the surface. Each ray is marched through the depth buffer to its FIRST HIT
// (depth interval test, then 5 bisection steps). The lit colour found at the hit point is the light that ray brings back; rays that hit nothing count as open sky.
// A depth- and normal-aware a-trous filter removes the noise. No temporal accumulation, so no ghosting.
// This is NOT hardware (RTX/DXR) ray tracing: rays can only hit what is visible on screen.
// The Insert key switches between this and the v2.0 method (horizon slices with a visibility bitmask, Therrien/Levesque/Gilet 2023).
#include "WiCModern_Common.fxh"
uniform float AO < ui_type = "slider"; ui_min = 0; ui_max = 2; ui_label = "Ambient shading"; > = 1.0;
uniform float GI < ui_type = "slider"; ui_min = 0; ui_max = 6; ui_label = "Bounce light (v2.0 method)"; > = 3.0;
uniform float RADIUS < ui_type = "slider"; ui_min = 5; ui_max = 80; ui_label = "Light reach (game units)"; > = 34.0;
uniform float THICK < ui_type = "slider"; ui_min = 0.2; ui_max = 6; ui_label = "Object thickness"; > = 1.6;
uniform float SKY < ui_type = "slider"; ui_min = 0; ui_max = 2; ui_label = "Skylight in the shade"; > = 1.3;
uniform int VIEW < ui_type = "combo"; ui_items = "Picture\0Ambient shading only\0Bounce light only\0Surface directions\0"; > = 0;
texture WG1 { Width = W2; Height = H2; Format = RGBA16F; }; SAMP(sG1, WG1, POINT)
texture WG2 { Width = W2; Height = H2; Format = RGBA16F; }; SAMP(sG2, WG2, POINT)
texture WRad { Width = W2; Height = H2; Format = RGBA16F; MipLevels = 6; }; SAMP(sR, WRad, LINEAR)
#define SLICES 4
#define STEPS 12
#define RAYS 6
#define RAYSTEPS 24
uniform float RAYLEN < ui_type = "slider"; ui_min = 10; ui_max = 200; ui_label = "Ray length (game units)"; > = 150.0;
uniform float RTGAIN < ui_type = "slider"; ui_min = 0; ui_max = 10; ui_label = "Ray-traced bounce light strength"; > = 5.0;
uniform bool OFF < source = "key"; keycode = 45; mode = "toggle"; >;      // Insert

void PS_Prep(float4 p : SV_Position, float2 uv : TEXCOORD, out float z : SV_Target0, out float4 rad : SV_Target1) {
    z = DepthAt((floor(p.xy) * 2 + 0.5) * BUFFER_PIXEL_SIZE); float3 c = tex2Dlod(ReShade::BackBuffer, float4(uv, 0, 0)).rgb; rad = float4(z < FAR * 0.9 ? min(ToLin(c), 6.0) : 0, 1); }
float4 PS_Normal(float4 p : SV_Position, float2 uv : TEXCOORD) : SV_Target {
    int2 i = int2(p.xy); float2 px = float2(1.0 / W2, 1.0 / H2); float2 c = (floor(p.xy) * 2 + 0.5) * BUFFER_PIXEL_SIZE; float z = tex2Dfetch(sZ, i, 0).x; float3 P = Pos(c, z);
    float l = tex2Dfetch(sZ, i - int2(1, 0), 0).x, r = tex2Dfetch(sZ, i + int2(1, 0), 0).x, u = tex2Dfetch(sZ, i - int2(0, 1), 0).x, d = tex2Dfetch(sZ, i + int2(0, 1), 0).x;
    float l2 = tex2Dfetch(sZ, i - int2(2, 0), 0).x, r2 = tex2Dfetch(sZ, i + int2(2, 0), 0).x, u2 = tex2Dfetch(sZ, i - int2(0, 2), 0).x, d2 = tex2Dfetch(sZ, i + int2(0, 2), 0).x;
    float el = abs(2 / l - 1 / l2 - 1 / z), er = abs(2 / r - 1 / r2 - 1 / z), eu = abs(2 / u - 1 / u2 - 1 / z), ed = abs(2 / d - 1 / d2 - 1 / z);       // pick the side that lies on the same surface
    float3 dx = el < er ? P - Pos(c - float2(px.x, 0), l) : Pos(c + float2(px.x, 0), r) - P; float3 dy = eu < ed ? P - Pos(c - float2(0, px.y), u) : Pos(c + float2(0, px.y), d) - P;
    float3 n = normalize(cross(dy, dx)); if (dot(n, P) > 0) n = -n;
    float bad = saturate(max(min(el, er), min(eu, ed)) * z * 14.0 - 0.15); n = normalize(lerp(n, -normalize(P), bad * 0.9));      // leaves and wires have no usable surface: face the camera, no dark outlines
    return float4(n * 0.5 + 0.5, 1); }

uint Bits(float a, float b) { uint s = uint(saturate(min(a, b)) * 32.0), e = uint(ceil(saturate(max(a, b)) * 32.0)); uint n = e > s ? e - s : 0u; return n == 0u ? 0u : (0xFFFFFFFFu >> (32u - n)) << s; }
float Count(uint v) { v = v - ((v >> 1) & 0x55555555u); v = (v & 0x33333333u) + ((v >> 2) & 0x33333333u); return float((((v + (v >> 4)) & 0x0F0F0F0Fu) * 0x01010101u) >> 24); }
float2 Acos2(float2 x) { float2 a = min(abs(x), 1.0), r = (-0.156583 * a + 1.5707963) * sqrt(1 - a); return x >= 0 ? r : 3.14159265 - r; }

float4 Rays(float4 p) {
    int2 ip = int2(p.xy); float2 c = (floor(p.xy) * 2 + 0.5) * BUFFER_PIXEL_SIZE; float z = tex2Dfetch(sZ, ip, 0).x; if (z > 1500.0) return float4(0, 0, 0, 1);
    float3 N = normalize(tex2Dfetch(sN, ip, 0).xyz * 2 - 1), P = Pos(c, z) * (1 - 0.0008); P += N * (0.03 + z * 0.0012);
    float3 T = normalize(abs(N.z) < 0.9 ? cross(N, float3(0, 0, 1)) : cross(N, float3(1, 0, 0))), B = cross(N, T);
    float2 xi0 = float2(IGN(p.xy), IGN(p.yx * float2(1, 1.37) + 71.3)); float jit = IGN(p.xy + 23.7); float3 gi = 0; float open = 0;
    for (int r = 0; r < RAYS; r++) {
        float2 xi = float2((r + xi0.x) / RAYS, frac(xi0.y + r * 0.61803399)); float2 sc; sincos(6.2831853 * xi.y, sc.x, sc.y);
        float3 d = normalize((T * sc.y + B * sc.x) * sqrt(xi.x) + N * sqrt(1 - xi.x)); float L = max(RAYLEN, z * 0.12);                    // cosine-weighted direction
        if (P.z + d.z * L < NEAR * 1.5) L = (P.z - NEAR * 1.5) / -d.z; float3 E = P + d * L; float2 u0 = ToUV(P), u1 = ToUV(E); float k0 = 1 / P.z, k1 = 1 / E.z;   // straight on screen, 1/z is linear along it
        float tp = 0, rp = P.z; bool hit = false; float th = 0, j = frac(jit + r * 0.7548777);
        [loop] for (int i = 0; i < RAYSTEPS; i++) {
            float t = (i + 0.3 + j * 0.7) / RAYSTEPS; t *= t; float2 u = lerp(u0, u1, t); if (any(abs(u - 0.5) > 0.5)) break;
            float rz = 1 / lerp(k0, k1, t), sz = tex2Dlod(sZ, float4(u, 0, 0)).x, behind = rz - sz;
            if (behind > 0.02 + sz * 0.0015 && behind < THICK + sz * 0.006 + abs(rz - rp)) { hit = true; th = t; break; }
            tp = t; rp = rz; }
        if (!hit) { open += 1; continue; }
        for (int b = 0; b < 5; b++) { float m = (tp + th) * 0.5, rz = 1 / lerp(k0, k1, m), sz = tex2Dlod(sZ, float4(lerp(u0, u1, m), 0, 0)).x; if (rz - sz > 0.02 + sz * 0.0015) th = m; else tp = m; }   // bisect to the surface
        float2 hu = lerp(u0, u1, th); float len = length(Pos(hu, tex2Dlod(sZ, float4(hu, 0, 0)).x) - P); open += smoothstep(0, RADIUS * 0.8, len);
        if (dot(NormalAt(hu), d) < 0.1) gi += min(tex2Dlod(sR, float4(hu, 0, clamp(log2(1 + length((hu - c) * float2(W2, H2)) * 0.06), 0, 3))).rgb, 3.0); }
    return float4(gi / RAYS, open / RAYS); }
float4 PS_Trace(float4 p : SV_Position, float2 uv : TEXCOORD) : SV_Target {
    if (!OFF) return Rays(p);
    int2 ip = int2(p.xy); float2 c = (floor(p.xy) * 2 + 0.5) * BUFFER_PIXEL_SIZE; float z = tex2Dfetch(sZ, ip, 0).x; if (z > 1500.0) return float4(0, 0, 0, 1);
    float3 P = Pos(c, z), V = -normalize(P), N = tex2Dfetch(sN, ip, 0).xyz * 2 - 1; P += N * z * 0.0006;
    float rpx = clamp(RADIUS / (z * TANF.x) * 0.5 * W2, 14.0, 0.28 * W2); float n1 = IGN(p.xy), n2 = frac(IGN(p.yx + 47.0) + 0.5 * n1);
    float vis = 0, wn = 0; float3 gi = 0;
    for (int s = 0; s < SLICES; s++) {
        float phi = (s + n1) * 3.14159265 / SLICES; float2 om; sincos(phi, om.y, om.x);
        float3 D = float3(om, 0), O = D - dot(D, V) * V, A = normalize(cross(D, V)), pn = N - A * dot(N, A); float pl = length(pn);
        float cn = saturate(dot(pn, V) / max(pl, 1e-4)); float n = sign(dot(O, pn)) * Acos2(cn.xx).x; uint occ = 0u, occA = 0u;
        for (int side = -1; side <= 1; side += 2) for (int k = 0; k < STEPS; k++) {
            float t = (k + n2) / STEPS; t = t * t; float2 q = om * side * (t * rpx + 1.4); float2 suv = c + q / float2(W2, H2); if (any(abs(suv - 0.5) > 0.5)) break;
            float lod = clamp(log2(length(q)) - 3.6, 0, 4); float sz = tex2Dlod(sZ, float4(suv, 0, lod * 0.7)).x; float3 S = Pos(suv, sz), dl = S - P; float len = length(dl); float3 dn = dl / len;
            float2 h = Acos2(float2(dot(dn, V), dot(normalize(dl - V * THICK * (1 + z * 0.004)), V))); h = saturate((side * -h + n + 1.5707963) / 3.14159265);
            uint b = Bits(h.x, h.y); float fresh = Count(b & ~occ) / 32.0;
            if (fresh > 0) { float nl = saturate(dot(N, dn)); float3 sn = NormalAt(suv); gi += fresh * nl * saturate(2.0 - len / RADIUS) * saturate(dot(sn, -dn) * 1.5 + 0.15) * tex2Dlod(sR, float4(suv, 0, lod)).rgb; }
            occ |= b; if (len < RADIUS * 0.45) occA |= b; }
        vis += (1 - Count(occA) / 32.0) * pl; wn += pl; }
    return float4(gi / SLICES * 3.14159265 * 0.5, saturate(vis / max(wn, 1e-3))); }

float4 Blur(sampler s, int2 i, int st) {
    float z = tex2Dfetch(sZ, i, 0).x; float3 n = tex2Dfetch(sN, i, 0).xyz * 2 - 1; float2 c = (i * 2 + 0.5) * BUFFER_PIXEL_SIZE; float3 P = Pos(c, z); float4 a = 0; float w = 0;
    for (int y = -2; y <= 2; y++) for (int x = -2; x <= 2; x++) { int2 j = clamp(i + int2(x, y) * st, 0, int2(W2 - 1, H2 - 1)); float sz = tex2Dfetch(sZ, j, 0).x; float3 S = Pos((j * 2 + 0.5) * BUFFER_PIXEL_SIZE, sz);
        float k = exp(-0.28 * (x * x + y * y)) * exp(-abs(dot(S - P, n)) * 28.0 / (z * 0.06 + 1.0)) * pow(saturate(dot(n, tex2Dfetch(sN, j, 0).xyz * 2 - 1)), 6) + 1e-5 * (x == 0 && y == 0); float4 v = tex2Dfetch(s, j, 0); v.rgb /= 1 + Luma(v.rgb); a += v * k; w += k; }
    a /= w; a.rgb /= max(1 - Luma(a.rgb), 0.02); return a; }
float4 PS_B1(float4 p : SV_Position, float2 uv : TEXCOORD) : SV_Target { return Blur(sG1, int2(p.xy), 1); }
float4 PS_B2(float4 p : SV_Position, float2 uv : TEXCOORD) : SV_Target { return Blur(sG2, int2(p.xy), 2); }
float4 PS_B3(float4 p : SV_Position, float2 uv : TEXCOORD) : SV_Target { return Blur(sG1, int2(p.xy), OFF ? 5 : 4); }
float4 PS_B4(float4 p : SV_Position, float2 uv : TEXCOORD) : SV_Target { return OFF ? tex2Dfetch(sG2, int2(p.xy), 0) : Blur(sG2, int2(p.xy), 8); }

float4 PS_Out(float4 p : SV_Position, float2 uv : TEXCOORD) : SV_Target {
    float3 src = tex2Dfetch(ReShade::BackBuffer, int2(p.xy), 0).rgb; float z = Lin(tex2Dfetch(ReShade::DepthBuffer, int2(p.xy), 0).x); if (z > 1500.0) return float4(src, 1);
    int2 b = int2(floor((p.xy - 0.5) * 0.5)); float2 f = frac((p.xy - 0.5) * 0.5); float4 g = 0; float w = 0;
    for (int k = 0; k < 4; k++) { int2 o = int2(k & 1, k >> 1); int2 j = min(b + o, int2(W2 - 1, H2 - 1)); float e = (o.x ? f.x : 1 - f.x) * (o.y ? f.y : 1 - f.y) * rcp(0.02 + abs(tex2Dfetch(sZ, j, 0).x - z) / z * 8) + 1e-5; g += tex2Dfetch(sG1, j, 0) * e; w += e; } g /= w;
    float fade = saturate((1400.0 - z) / 900.0); float3 c = ToLin(src); float lum = Luma(c); float ao = pow(saturate(g.a * 1.15), 1.15 * AO);
    float3 alb = saturate(src * src * 1.5 + 0.03); float3 m = max(ao.xxx, ((ao * (2.0404 * alb - 0.3324) - (4.7951 * alb - 0.6417)) * ao + (2.7552 * alb + 0.6903)) * ao);     // coloured multi-bounce occlusion (Jimenez 2016)
    m = lerp(m, 1, smoothstep(0.12, 0.8, lum) * 0.7);                                       // direct sunlight is not ambient light: shade it less
    float gain = OFF ? GI : RTGAIN; float3 gi = g.rgb * gain * alb; float3 hue = src * src / (max(src.r, max(src.g, src.b)) * max(src.r, max(src.g, src.b)) + 0.004);                // colour of dark surfaces, for light the game never gave them
    float dark = 1 - smoothstep(0.0, 0.22, lum); float3 lift = 1 + float3(0.62, 0.70, 0.86) * SKY * dark * dark * g.a;                       // skylight in the shade: a gain, so texture contrast and edges stay intact
    gi += g.rgb * gain * (OFF ? 0.05 : 0.11) * hue * dark;
    float3 o = c * lerp(1, m * lift, fade) + gi * fade;
    if (VIEW == 1) o = ao; if (VIEW == 2) o = g.rgb * gain; if (VIEW == 3) return float4(NormalAt(uv) * 0.5 + 0.5, 1);
    return float4(ToGam(o) + (IGN(p.xy) - 0.5) / 255.0, 1); }
float4 PS_Keep(float4 p : SV_Position, float2 uv : TEXCOORD) : SV_Target { return float4(ToLin(tex2Dlod(ReShade::BackBuffer, float4(uv, 0, 0)).rgb), 1); }
// never visible: an enabled technique is needed so that ReShade keeps the key state up to date
texture WKey { Width = 1; Height = 1; Format = R8; };
float4 PS_Key(float4 p : SV_Position, float2 uv : TEXCOORD) : SV_Target { return OFF; }
technique WiCModern_RTKey { pass { VertexShader = PostProcessVS; PixelShader = PS_Key; RenderTarget = WKey; } }
technique WiCModern_RTGI {
    pass { VertexShader = PostProcessVS; PixelShader = PS_Prep; RenderTarget0 = WZ; RenderTarget1 = WRad; }
    pass { VertexShader = PostProcessVS; PixelShader = PS_Normal; RenderTarget = WN; }
    pass { VertexShader = PostProcessVS; PixelShader = PS_Trace; RenderTarget = WG1; }
    pass { VertexShader = PostProcessVS; PixelShader = PS_B1; RenderTarget = WG2; }
    pass { VertexShader = PostProcessVS; PixelShader = PS_B2; RenderTarget = WG1; }
    pass { VertexShader = PostProcessVS; PixelShader = PS_B3; RenderTarget = WG2; }
    pass { VertexShader = PostProcessVS; PixelShader = PS_B4; RenderTarget = WG1; }
    pass { VertexShader = PostProcessVS; PixelShader = PS_Out; RenderTargetWriteMask = 7; }
    pass { VertexShader = PostProcessVS; PixelShader = PS_Keep; RenderTarget = WOpaque; }
}
