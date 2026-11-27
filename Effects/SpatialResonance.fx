// Refraction of the completed world scene. No luminous lines or color overlay.
Texture2D SceneTexture;
sampler SceneSampler = sampler_state
{
    Texture = <SceneTexture>;
    AddressU = Clamp;
    AddressV = Clamp;
    MinFilter = Linear;
    MagFilter = Linear;
    MipFilter = None;
};

float CenterX;
float CenterY;
float Aspect;
float Radius;
float Pulse;
float Age;

float4 mainPS(float4 position : SV_POSITION, float4 tint : COLOR0, float2 uv : TEXCOORD0) : COLOR0
{
    float2 p = (uv-float2(CenterX,CenterY))*float2(Aspect,1.0);
    float r = length(p);
    float2 direction = p/max(r,0.012);
    float front = Age*(1.40/2.15)*Radius;
    float width = max(Radius*0.19,0.08);
    float x = (r-front)/width;
    // A broad signed pressure packet bends straight lines through compression
    // and rarefaction; the wake adds two slower, weaker spatial oscillations.
    float packet = sin(x*3.14159265)*exp(-x*x*1.35);
    float behind = max(front-r,0.0)/max(Radius,0.1);
    float wake = sin(behind*18.0)*exp(-behind*3.8)*step(r,front);
    float centerFade = smoothstep(0.0,0.07,r);
    float displacement = (packet*0.033 + wake*0.009)*Pulse*centerFade;
    float2 delta = direction*displacement;
    // Slight shear gives the passing wave volume without changing scene colors.
    delta += float2(-direction.y,direction.x)*packet*Pulse*0.004;
    float2 sampleUv = uv + delta/float2(Aspect,1.0);
    return tex2D(SceneSampler,saturate(sampleUv))*tint;
}

technique SpatialResonance
{
    pass Pass1 { PixelShader = compile ps_4_0 mainPS(); }
}
