// Development pictures of the REAL data the lighting uses. Off in normal play. Changes view every HOLD frames.
#include "WiCModern_Common.fxh"
uniform int ONLY = -1;
#define HOLD 360                                                                     // frames per view: 3 seconds at 120 FPS
texture WCntA { Format = R32F; }; SAMP(sCA, WCntA, POINT)
texture WCntB { Format = R32F; }; SAMP(sCB, WCntB, POINT)
float PS_CntB(float4 p : SV_Position, float2 uv : TEXCOORD) : SV_Target { return tex2Dfetch(sCA, int2(0, 0), 0).x + 1; }
float PS_CntA(float4 p : SV_Position, float2 uv : TEXCOORD) : SV_Target { return tex2Dfetch(sCB, int2(0, 0), 0).x; }
texture WG2 { Width = W2; Height = H2; Format = RGBA16F; }; SAMP(sG2, WG2, LINEAR)
texture WF { Width = BUFFER_WIDTH / 4; Height = BUFFER_HEIGHT / 4; Format = RGBA16F; }; SAMP(sF, WF, LINEAR)
float4 PS_Views(float4 p : SV_Position, float2 uv : TEXCOORD) : SV_Target {
    int v = ONLY >= 0 ? ONLY : int(tex2Dfetch(sCA, int2(0, 0), 0).x / HOLD) % 6; float z = DepthAt(uv); float depth = pow(saturate(log2(z / NEAR) / log2(FAR / NEAR)), 2.2); float3 n = NormalAt(uv) * 0.5 + 0.5; float4 g = tex2Dlod(sG2, float4(uv, 0, 0)); float3 pic = tex2Dfetch(ReShade::BackBuffer, int2(p.xy), 0).rgb; bool sky = z > 2000.0;
    if (v == 0) return float4(depth.xxx, 1);                                            // distance: near black, far white
    if (v == 1) return float4(sky ? 0.5 : n, 1);                                        // which way each surface faces
    if (v == 2) { if (abs(uv.x - 0.5) < 0.0008) return 1; return float4(uv.x < 0.5 ? (sky ? 0.5 : n) : depth.xxx, 1); }
    if (v == 3) return float4(sky ? 1.0.xxx : pow(saturate(g.a * 1.15), 0.7).xxx, 1);      // ambient occlusion
    if (v == 4) return float4(sky ? 0.0.xxx : ToGam(g.rgb * 3.0), 1);                    // bounced light only
    return float4(ToGam(tex2Dlod(sF, float4(uv, 0, 0)).rgb * 2.0 + ToLin(pic * 0.25)), 1); }   // light cast by fire, over a dimmed picture
technique WiCModern_Views {
    pass { VertexShader = PostProcessVS; PixelShader = PS_CntB; RenderTarget = WCntB; }
    pass { VertexShader = PostProcessVS; PixelShader = PS_CntA; RenderTarget = WCntA; }
    pass { VertexShader = PostProcessVS; PixelShader = PS_Views; RenderTargetWriteMask = 7; } }
