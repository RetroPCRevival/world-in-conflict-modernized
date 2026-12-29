// shared by the World in Conflict Modernized effects. Camera values were measured in the game (near 1.5, far 2500).
#pragma once
#include "ReShade.fxh"
#define W2 (BUFFER_WIDTH / 2)
#define H2 (BUFFER_HEIGHT / 2)
static const float NEAR = 1.5, FAR = 2500.0;
static const float2 TANF = float2(1.09, 1.09 * BUFFER_HEIGHT * BUFFER_RCP_WIDTH);
#define SAMP(s, t, f) sampler s { Texture = t; MinFilter = f; MagFilter = f; MipFilter = f; AddressU = CLAMP; AddressV = CLAMP; };
float Lin(float z) { return NEAR * FAR / ((1.0 - z) * (FAR - NEAR) + NEAR); }
float DepthAt(float2 uv) { return Lin(tex2Dlod(ReShade::DepthBuffer, float4(uv, 0, 0)).x); }
float3 Pos(float2 uv, float z) { return float3((uv * 2 - 1) * TANF * z, z); }
float2 ToUV(float3 p) { return p.xy / (p.z * TANF) * 0.5 + 0.5; }
float Luma(float3 c) { return dot(c, float3(0.2126, 0.7152, 0.0722)); }
float3 ToLin(float3 c) { c = c * c * (c * 0.305306011 + 0.682171111) + c * 0.012522878; return c / (1.03 - 0.97 * min(max(c.r, max(c.g, c.b)), 1.0)); }     // sRGB to linear, then undo display clipping softly
float3 ToGam(float3 c) { c = max(c, 0); c = 1.03 * c / (1.0 + 0.97 * max(c.r, max(c.g, c.b))); return saturate(1.055 * pow(c + 1e-7, 1.0 / 2.4) - 0.055 * step(0.0031308, c) - (1.0 - step(0.0031308, c)) * (1.055 * pow(c + 1e-7, 1.0 / 2.4) - 12.92 * c)); }
float IGN(float2 p) { return frac(52.9829189 * frac(dot(p, float2(0.06711056, 0.00583715)))); }
texture WZ { Width = W2; Height = H2; Format = R32F; MipLevels = 6; };  SAMP(sZ, WZ, POINT)
texture WN { Width = W2; Height = H2; Format = RGBA8; };                 SAMP(sN, WN, POINT)
texture WOpaque { Width = W2; Height = H2; Format = RGBA16F; MipLevels = 7; }; SAMP(sOp, WOpaque, LINEAR)      // scene before smoke and fire
float3 NormalAt(float2 uv) { return tex2Dlod(sN, float4(uv, 0, 0)).xyz * 2 - 1; }
