// A folded Sierpinski tetrahedral crystal. All motion is evaluated on the GPU.
// SpriteBatch supplies its own vertex shader and world/camera transform.
float Time;
float Pulse;
float Age;
float Seed;

float2 rotate2(float2 p, float a)
{
    float s = sin(a), c = cos(a);
    return float2(c*p.x-s*p.y, s*p.x+c*p.y);
}

float3 objectPoint(float3 p)
{
    p.xy = rotate2(p.xy, 0.32 + 0.12*sin(Time*0.13) + Seed);
    p.yz = rotate2(p.yz, 0.45 + Time*0.065);
    p.xz = rotate2(p.xz, 0.24 + 0.18*sin(Time*0.17));
    return p;
}

float distanceField(float3 wp)
{
    float3 p = objectPoint(wp)*1.38;
    float scale = 1.0;
    // Four child tetrahedra at each level: large triangular bays, then
    // self-similar crystal branches. Folding keeps the distance evaluation small.
    [unroll] for (int i=0; i<3; ++i)
    {
        if (p.x+p.y < 0.0) p.xy = -p.yx;
        if (p.x+p.z < 0.0) p.xz = -p.zx;
        if (p.y+p.z < 0.0) p.yz = -p.zy;
        p = p*2.0 - 1.0;
        // Slow angular circulation of the smaller crystal generations.
        if (i == 1) p.xy = rotate2(p.xy, 0.15*sin(Time*0.28));
        scale *= 2.0;
    }
    float plane = max(max(-p.x-p.y-p.z, p.x+p.y-p.z), max(-p.x+p.y+p.z, p.x-p.y+p.z));
    return (plane-1.0)/(1.7320508*scale*1.38) - 0.007;
}

float4 mainPS(float4 position : SV_POSITION, float4 tint : COLOR0, float2 uv : TEXCOORD0) : COLOR0
{
    float2 screen = (uv-0.5)*3.8;
    float r = length(screen);
    // A damped travelling wave physically bends the projected object.
    float shock = Pulse*sin(r*43.0 - Age*30.0)*exp(-abs(r-Age*0.8)*3.5);
    float2 warped = screen + screen/max(r,0.001)*shock*0.11;
    warped += Pulse*0.022*float2(sin(Age*90.0), cos(Age*71.0));
    float3 ro = float3(warped, 3.0);
    float3 rd = float3(0.0, 0.0, -1.0);
    float travel = 1.55;
    float hit = 0.0;
    if (r < 1.43)
    {
        [loop] for (int step=0; step<80; ++step)
        {
            float d = distanceField(ro+rd*travel);
            if (d < 0.0015) { hit = 1.0; break; }
            travel += max(d*0.72, 0.001);
            if (travel > 4.45) break;
        }
    }
    float3 rgb = 0.0;
    float alpha = 0.0;
    if (hit > 0.0)
    {
        float3 p = ro+rd*travel;
        float e = 0.0028;
        float3 n = normalize(float3(
            distanceField(p+float3(e,0,0))-distanceField(p-float3(e,0,0)),
            distanceField(p+float3(0,e,0))-distanceField(p-float3(0,e,0)),
            distanceField(p+float3(0,0,e))-distanceField(p-float3(0,0,e))));
        float3 light = normalize(float3(-0.6,-0.8,1.3));
        float diffuse = max(dot(n,light),0.0);
        float fresnel = pow(1.0-abs(n.z),3.0);
        float specular = pow(max(dot(reflect(-light,n),-rd),0.0),48.0);
        float ao = saturate(distanceField(p+n*0.06)/0.06)*0.6+0.4;
        float3 op = objectPoint(p);
        float flow = pow(0.5+0.5*sin(dot(op,float3(19.0,27.0,23.0))-Time*1.6),12.0);
        float inner = pow(0.5+0.5*sin(dot(abs(op),float3(61.0,47.0,71.0))+Time*1.2),18.0);
        // Smoky neutral glass: translucent faces, dense silver rims.
        rgb = (float3(0.31,0.33,0.34)+diffuse*0.34)*ao;
        rgb += fresnel*float3(0.48,0.50,0.51) + specular*0.8;
        rgb += (flow*0.10+inner*0.055)*float3(0.90,0.94,0.96);
        rgb += Pulse*(0.07+0.17*flow);
        alpha = saturate(0.26 + fresnel*0.48 + specular*0.35 + flow*0.08);
    }
    return float4(saturate(rgb)*tint.rgb, alpha*tint.a);
}

technique FractalGlass
{
    pass Pass1 { PixelShader = compile ps_4_0 mainPS(); }
}
