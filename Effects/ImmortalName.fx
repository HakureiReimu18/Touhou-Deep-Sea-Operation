// Immortal_Moon_Smoke: a cold plume leaves the embers, then the last stroke rekindles.
// Windows DX11 pixel shader. Output is straight RGBA for GUI NonPremultiplied.
Texture2D MaskTexture;
sampler MaskSampler = sampler_state
{
    Texture = <MaskTexture>;
    AddressU = Clamp;
    AddressV = Clamp;
    MinFilter = Linear;
    MagFilter = Linear;
    MipFilter = None;
};
float Time;
float Width;
float Height;

float hash(float2 p)
{
    return frac(sin(dot(p, float2(127.1, 311.7))) * 43758.5453);
}
float noise(float2 p)
{
    float2 i = floor(p), f = frac(p);
    f = f*f*(3.0-2.0*f);
    return lerp(lerp(hash(i),hash(i+float2(1,0)),f.x),
                lerp(hash(i+float2(0,1)),hash(i+1),f.x),f.y);
}
float coverage(float2 p)
{
    float2 uv = p / float2(Width, Height);
    // Clamping alone would smear edge glyphs beyond the mask bounds.
    float inside = step(0.0,p.x)*step(0.0,p.y)*step(p.x,Width)*step(p.y,Height);
    return tex2D(MaskSampler,uv).a*inside;
}
float4 mainPS(float4 position : SV_POSITION, float4 tint : COLOR0, float2 uv : TEXCOORD0) : COLOR0
{
    float2 p = uv*float2(Width,Height);
    float a = coverage(p);
    float phase = frac(Time/4.0);
    float turn = phase*6.2831853;
    float grain = noise(p*float2(0.19,0.28)+0.55*float2(cos(turn),sin(turn)));
    float3 core = lerp(float3(0.92,0.22,0.09),float3(1.0,0.61,0.19),
                       saturate(0.26+0.66*grain+0.24*(0.65-uv.y)));

    // The renderer pads this nine-cell title on both sides. In cell space
    // the comma is cell 4, the moon is cell 2 and the final ember is cell 8.
    float cellPx = (Width-max(6.0,Width*0.057))/9.0;
    float leftPad = 0.5*(Width-9.0*cellPx);
    float cell = (p.x-leftPad)/cellPx;
    float along = (6.35-cell)/3.85;
    float u = saturate(along);
    float travel = smoothstep(0.04,0.45,phase);
    float age = travel-along;
    float plume = smoothstep(-0.035,0.055,age)*(1.0-smoothstep(0.27,0.54,age))
                * smoothstep(-0.07,0.04,along)*(1.0-smoothstep(0.98,1.06,along))
                * (1.0-smoothstep(0.42,0.56,phase));
    float smokeY = Height*lerp(0.70,0.26,u)
                 + cellPx*(0.13*sin(9.0*u-0.8*turn)+0.055*sin(16.0*u+turn));
    float d = p.y-smokeY;
    float smoke = plume*(1.0-smoothstep(0.22,1.35,abs(d)));
    float curl = plume*sin(3.14159*u)*(1.0-smoothstep(0.15,1.05,
        abs(d+2.6*sin(6.28318*u-0.4*turn))));
    float ash = plume*(1.0-smoothstep(1.2,0.43*cellPx,abs(d)));
    core = lerp(core,float3(0.51,0.64,0.71),ash*0.93);

    // A compact coal runs back through the lower strokes of "bu si zhi yan".
    float coalX = lerp(5.24,8.76,smoothstep(0.41,0.70,phase));
    float coalY = Height*0.69-cellPx*0.14*sin((coalX-5.24)*3.6);
    float2 coalP = p-float2(leftPad+coalX*cellPx,coalY);
    float coalTime = smoothstep(0.35,0.44,phase)*(1.0-smoothstep(0.69,0.76,phase));
    float bead = 1.0-smoothstep(0.80,2.05,length(coalP));
    float tail = (1.0-smoothstep(0.20,1.08,abs(coalP.y+0.18*coalP.x)))
               * smoothstep(-4.8,-2.7,coalP.x)*(1.0-smoothstep(-0.8,0.3,coalP.x));
    float spark = coalTime*max(bead,0.83*tail);
    float ember = coalTime*(1.0-smoothstep(0.06,0.48,abs(cell-coalX)))
                * (1.0-smoothstep(1.5,0.55*cellPx,abs(p.y-coalY)));
    float cinder = (1.0-smoothstep(0.12,0.83,abs(cell-coalX)))
                 * (1.0-smoothstep(1.6,0.53*cellPx,abs(p.y-coalY)));
    core = lerp(core,float3(0.62,0.18,0.10),coalTime*cinder);
    core = lerp(core,float3(1.0,0.74,0.13),ember);
    core = lerp(core,float3(1.0,0.91,0.52),spark);

    // Start on the closing bottom stroke of yan. A white-hot front climbs its
    // ink and lifts two short tongues from the sampled tops of its strokes.
    float last = smoothstep(7.98,8.11,cell);
    float burn = smoothstep(0.67,0.735,phase)*(1.0-smoothstep(0.84,0.97,phase));
    float rise = smoothstep(0.69,0.84,phase);
    float front = (uv.y-lerp(0.76,0.30,rise))*Height
                - cellPx*0.13*sin(9.0*(cell-8.0)+turn);
    float hot = last*burn*smoothstep(-2.9,0.7,front);
    float ignition = last*burn*(1.0-smoothstep(0.03,0.38,abs(cell-8.73)))
                   * (1.0-smoothstep(0.8,3.0,abs(p.y-0.72*Height)));
    core = lerp(core,float3(1.0,0.97,0.83),max(ignition,hot));

    float halo = (coverage(p+float2(1,0))+coverage(p-float2(1,0))
                +coverage(p+float2(0,1))+coverage(p-float2(0,1)))*0.25;
    float glowA = halo*(0.10+hot*0.28);
    float smokeA = saturate(smoke*0.87+curl*0.39);
    float tongues = 0.5+0.5*cos(13.0*(cell-8.0)-turn);
    float flame = last*burn*tongues*(1.0-smoothstep(0.31,0.39,uv.y))
                * coverage(p+float2(0.48*sin(turn+p.y*0.32),1+3.8*rise*tongues));
    float fireA = saturate(glowA+spark*0.95+flame*0.82);
    float outsideA = fireA+smokeA*(1.0-fireA);
    float3 outsideRGB = float3(1,0.35,0.055)*glowA+float3(1,0.81,0.21)*spark*0.95
                      +float3(1,0.72,0.38)*flame*0.82
                      +float3(0.66,0.78,0.84)*smokeA*(1.0-fireA);
    // Stable full mask coverage, translucent ornament only outside strokes.
    float alpha = a+(1.0-a)*outsideA;
    float3 rgb = core*a+(1.0-a)*outsideRGB;
    // Keep alpha-zero texels black. The game's GUI multiplies straight RGB by alpha.
    // Remove sub-byte coverage before UNORM conversion, avoiding colored alpha-zero texels.
    if (alpha < (1.0/255.0)) { return float4(0,0,0,0); }
    return float4(saturate(rgb/alpha),alpha)*tint;
}
technique ImmortalName
{
    pass Pass1 { PixelShader = compile ps_4_0 mainPS(); }
}
