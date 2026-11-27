// 雾和浮尘走世界坐标，推镜头时不会跟着屏幕跑。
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

float4 Lights[32];
int LightCount;
float4 Zones[16];
float ZoneDensities[16];
int ZoneCount;
float2 WorldOrigin;
float2 WorldStepX;
float2 WorldStepY;
float WorldPixelSize;
float FogTime;

float hashCell(float2 p)
{
    float3 h = frac(p.xyx * 0.1031);
    h += dot(h, h.yzx + 33.33);
    return frac((h.x + h.y) * h.z);
}

float noise(float2 p)
{
    float2 cell = floor(p);
    float2 f = frac(p);
    f = f * f * (3.0 - 2.0 * f);
    return lerp(
        lerp(hashCell(cell), hashCell(cell + float2(1, 0)), f.x),
        lerp(hashCell(cell + float2(0, 1)), hashCell(cell + 1.0), f.x), f.y);
}

float fogMotes(float2 world)
{
    float2 field = (world + FogTime * float2(-8.0, 4.0)) / 62.0;
    float2 cell = floor(field);
    float seed = hashCell(cell);
    float2 center = 0.24 + 0.52 * float2(seed, hashCell(cell + float2(17.7, 29.3)));
    float distanceToMote = length((frac(field) - center) * float2(1.0, 1.45));
    float mote = 1.0 - smoothstep(0.014, 0.073, distanceToMote);
    float fade = 1.0 - smoothstep(2.0, 5.5, WorldPixelSize);
    return mote * fade * (0.55 + 0.45 * sin(FogTime * 1.1 + seed * 19.0)) * step(0.46, seed);
}

float4 mainPS(float4 position : SV_POSITION, float4 tint : COLOR0, float2 uv : TEXCOORD0) : COLOR0
{
    float4 scene = tex2D(SceneSampler, uv);
    float2 world = WorldOrigin + WorldStepX * uv.x + WorldStepY * uv.y;

    float density = 0.0;
    for (int z = 0; z < 16; z++)
    {
        if (z >= ZoneCount) break;
        float2 halfSize = Zones[z].zw;
        float2 inside = halfSize - abs(world - Zones[z].xy);
        float2 feather = max(float2(1.0, 1.0), min(halfSize * 0.46, 58.0));
        float edge = smoothstep(0.0, 1.0, min(inside.x / feather.x, inside.y / feather.y));
        density = max(density, ZoneDensities[z] * edge);
    }
    if (density <= 0.0) return scene * tint;

    float nearestSquared = 4.0;
    for (int i = 0; i < 32; i++)
    {
        if (i >= LightCount) break;
        float2 d = (world - Lights[i].xy) * Lights[i].z;
        nearestSquared = min(nearestSquared, dot(d, d));
    }

    float radius = sqrt(nearestSquared);
    float shade = smoothstep(0.63, 1.0, radius);
    float spill = smoothstep(0.43, 0.76, radius) * (1.0 - smoothstep(0.79, 1.18, radius));

    float2 wind = float2(FogTime * 9.0, -FogTime * 2.8);
    float bend = noise((world - wind * 0.45) * float2(0.004, 0.005));
    float2 billow = world - wind + float2(0.0, (bend - 0.5) * 105.0);
    float broad = noise(billow * float2(0.005, 0.012));
    float wisps = noise((billow + wind * 0.28) * float2(0.012, 0.026));
    float clouds = smoothstep(0.22, 0.78, broad * 0.74 + wisps * 0.26);

    // 远处只剩冷色雾影，灯边的暖光只照出薄雾和浮尘。
    float opacity = (1.0 - (1.0 - density) * (1.0 - density)) * shade;
    opacity *= lerp(0.955, 1.0, clouds);
    float3 darkness = lerp(float3(0.009, 0.015, 0.024), float3(0.052, 0.075, 0.105), clouds);
    float3 result = lerp(scene.rgb, darkness, opacity);
    result += float3(0.20, 0.108, 0.042) * density * spill * (0.26 + 0.74 * clouds);
    if (spill > 0.0)
        result += float3(0.31, 0.21, 0.12) * density * spill * fogMotes(world);

    return float4(saturate(result), scene.a) * tint;
}

technique FogVeil
{
    pass Pass1 { PixelShader = compile ps_4_0 mainPS(); }
}
