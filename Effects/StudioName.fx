// A single material for every Studio recipe. Mask and output match the game's
// name compositor; decorative light stays close to the top and edges of the ink.
Texture2D MaskTexture;
sampler MaskSampler = sampler_state
{
    Texture = <MaskTexture>;
    AddressU = Clamp; AddressV = Clamp;
    MinFilter = Linear; MagFilter = Linear; MipFilter = None;
};
float Time, Width, Height;
float GlyphX, GlyphY, GlyphWidth, GlyphHeight;
float4 InkLow, InkHigh, Accent;
float4 Craft;     // mode, detail, pattern scale, glow
float4 Ornament;  // air mode, density, direction, stroke mode + fractional cycle
float4 Motion;    // displacement mode, amount, rate, right ornament
float4 Finish;    // finish mode, amount, ornament rate, ornament pulse
float4 SideSlots; // x1, x2, y, size
float4 SideLook;  // shape, opacity, ink min x, ink max x

float hash21(float2 p)
{
    p = frac(p * float2(0.1031, 0.11369));
    p += dot(p, p.yx + 33.33);
    return frac((p.x + p.y) * p.x);
}

float noise2(float2 p)
{
    float2 i = floor(p), f = frac(p);
    f = f*f*(3-2*f);
    return lerp(lerp(hash21(i), hash21(i+float2(1,0)), f.x),
        lerp(hash21(i+float2(0,1)), hash21(i+1), f.x), f.y);
}

float inkMask(float2 p)
{
    float inside = step(0,p.x)*step(0,p.y)*step(p.x,Width)*step(p.y,Height);
    return tex2D(MaskSampler,p/float2(Width,Height)).a*inside;
}

float pattern(float2 p, float2 uv, float t)
{
    float2 v = p / Craft.z;
    if (Craft.x < 0.5) { return saturate(1-uv.y); }
    if (Craft.x < 1.5)
    {
        float f = frac((t*0.48 - (uv.x+0.09*uv.y)/Craft.z) * 0.64);
        return 0.27+0.67*smoothstep(0.79,0.995,1-abs(f-0.5)*2);
    }
    if (Craft.x < 2.5)
    {
        float ember = noise2(v*float2(0.19,0.26)+float2(t*0.35,t*2.4));
        float veins = sin(0.66*v.y+1.3*ember+t*3.4+v.x*0.33)*0.5+0.5;
        return saturate(0.13+0.67*ember+0.28*veins);
    }
    if (Craft.x < 3.5)
    {
        float wave = sin(v.x*0.33+t*3+sin(v.y*0.52-t*2)*1.8);
        float fine = sin(v.x*0.72-v.y*0.52+t*3.6);
        return 0.30+0.51*smoothstep(0.10,1.42,wave+0.54*fine)+0.13*saturate(1-uv.y);
    }
    if (Craft.x < 4.5)
    {
        float2 facets = float2(v.x+v.y, v.y-v.x*0.62)*0.28;
        float2 cell = floor(facets);
        float2 sub = frac(facets);
        float id = hash21(cell*2+step(sub.x,sub.y));
        return saturate(0.20+0.57*id+0.25*smoothstep(0.90,1.0,sin(t*4+id*29)*0.5+0.5));
    }
    if (Craft.x < 5.5) { return 0.20+0.70*pow(0.5+0.5*sin(t*3.6-(uv.x-0.5)*4.8/Craft.z),2.2); }
    if (Craft.x < 6.5) // brushed steel
    {
        float grain = noise2(float2(v.x*0.09,v.y*0.95));
        float strip = smoothstep(0.30,0.93,0.5+0.5*sin(uv.y*8+uv.x*2+t*1.5));
        return 0.21+0.22*grain+0.45*strip;
    }
    if (Craft.x < 7.5) // stepped circuit traces
    {
        float2 cell = floor(v*0.19);
        float h = hash21(cell);
        float2 f = frac(v*0.19);
        float track = 1-smoothstep(0.03,0.24,abs((h<0.5 ? f.x : f.y)-0.5));
        float charge = 0.5+0.5*sin(t*4-cell.x*0.9+cell.y);
        return saturate(0.20 + 0.22*charge + track*(0.21+0.34*charge));
    }
    if (Craft.x < 8.5) // lacquer with a soft reflected curve
    {
        float d = abs(uv.y-0.33-0.11*cos(uv.x*5+t*1.2));
        return saturate(0.16+0.49*saturate(1-uv.y)+0.35*(1-smoothstep(0.01,0.14,d)));
    }
    if (Craft.x < 9.5) // marble veins
    {
        float n = noise2(v*0.15);
        float vein = sin((v.x*0.21+v.y*0.42)+n*6.5+t*0.60);
        return saturate(0.29+0.24*n+0.42*smoothstep(0.50,0.84,vein));
    }
    float stroke = 0.5+0.5*cos(v.y*2.3+t*2.2);
    return 0.20+0.54*stroke+0.16*(0.5+0.5*sin(v.x*0.56-t*2.0));
}

// Work in the sampled glyph's coordinates so a displaced stroke carries its ink.
// Mirror the travel axis for reverse playback while keeping the charge/release order.
float3 glyphMaterial(float2 sampleP)
{
    const float turn = 6.2831853;
    float2 p = sampleP-float2(GlyphX,GlyphY);
    float w = max(GlyphWidth,1), h = max(GlyphHeight,1);
    float x = Ornament.z < 0 ? w-p.x : p.x;
    float y = p.y/h;
    float unit = h*Craft.z;

    if (Craft.x < 11.5) // Kissaki: one silver edge crosses a still blade.
    {
        float phase = frac(Time/4.8);
        float width = max(1.7,min(h*0.26,w*0.14)*Craft.z);
        float margin = width + h*0.22;
        float head = lerp(-margin,w+margin,smoothstep(0.64,0.88,phase));
        float d = (x+(y-0.5)*h*0.42-head)/width;
        float band = 1-smoothstep(0.08,1.0,abs(d));
        float3 steel = lerp(InkLow.rgb,InkHigh.rgb,0.28+0.17*saturate(1-y));
        float3 silver = lerp(InkHigh.rgb,float3(0.84,0.87,0.91),0.32);
        return lerp(steel,silver,0.72*band);
    }
    if (Craft.x < 12.5) // Rime: the spine leads, then pairs of side branches freeze.
    {
        float pitch = max(6,0.72*unit);
        float axis = h*(0.5+0.10*sin(turn*x/(pitch*3)));
        float lateral = abs(p.y-axis);
        float along = frac(x/pitch)*pitch;
        float forkDist = abs(lateral-0.76*along);
        float crystalDist = min(lateral,forkDist);
        float rib = 1-smoothstep(0.2,max(1.4,0.105*unit),crystalDist);
        float phase = frac(Time/4.2);
        float reach = lerp(-3,w+h*1.9+3,smoothstep(0.07,0.62,phase));
        float depth = reach-(x+0.8*lateral+2.1*crystalDist);
        float aa = max(1.1,h*0.08);
        float frozen = smoothstep(-aa,aa,depth)*(1-smoothstep(0.77,0.99,phase));
        float front = 1-smoothstep(0,2.8*aa,abs(depth));
        float3 ice = lerp(Accent.rgb,InkHigh.rgb,0.52+0.46*max(rib,front));
        return lerp(lerp(InkLow.rgb,InkHigh.rgb,0.24),ice,frozen*(0.58+0.36*max(rib,front)));
    }
    if (Craft.x < 13.5) // Orrery: conjunctions of three projected orbits.
    {
        float cycle = Time*0.37;
        float angle = turn*(floor(cycle)+smoothstep(0.06,0.94,frac(cycle)));
        float u = turn*x/max(10,unit*1.30);
        float3 lanes = float3(sin(u-0.60*angle),sin(1.3*u+0.46*angle+2.1),sin(0.78*u-0.92*angle+4.2));
        float3 dist = abs(p.y-h*(0.50+lanes*float3(0.34,0.28,0.35)));
        float3 orbit = 1-smoothstep(0.24,max(1.65,h*0.14),dist);
        float pair = max(orbit.x*orbit.y,max(orbit.y*orbit.z,orbit.z*orbit.x));
        float star = saturate(pair*0.81+orbit.x*orbit.y*orbit.z*0.35);
        float3 sky = lerp(InkLow.rgb,Accent.rgb,0.16+0.31*max(orbit.x,max(orbit.y,orbit.z)));
        return lerp(sky,InkHigh.rgb,star);
    }
    if (Craft.x < 14.5) // AuroraCoil: wind around a magnetic axis, then pass the charge along it.
    {
        float phase = frac(Time/3.8);
        float wind = smoothstep(0.07,0.50,phase);
        float pitch = max(8,unit*1.12);
        float theta = turn*(x/pitch-wind);
        float axis = h*(0.50+0.08*sin(x/pitch*1.8));
        float radius = h*0.28;
        float strand = 1-smoothstep(0.25,max(1.55,unit*0.15),abs(p.y-axis-radius*sin(theta)));
        strand *= 0.65+0.35*cos(theta);
        float spread = max(2.5,unit*0.38);
        float head = lerp(min(w*0.18,spread),w+spread,smoothstep(0.50,0.86,phase));
        float packet = (1-smoothstep(0.06,1,abs(x-head)/spread))*wind;
        float core = 1-smoothstep(0.1,max(1.8,radius),abs(p.y-axis));
        float3 coil = lerp(InkLow.rgb,Accent.rgb,0.19+strand*(0.26+0.29*wind*(1-smoothstep(0.56,0.90,phase))));
        return lerp(coil,InkHigh.rgb,packet*(0.34+0.64*max(core,strand)));
    }
    if (Craft.x < 15.5) // Capillary: adjacent ink supplies a stroke and holds a pool at joins.
    {
        float stepPx = clamp(h*0.10,1,2.8);
        float horizontal = 0.5*(inkMask(sampleP+float2(stepPx,0))+inkMask(sampleP-float2(stepPx,0)));
        float vertical = 0.5*(inkMask(sampleP+float2(0,stepPx))+inkMask(sampleP-float2(0,stepPx)));
        float pooled = min(horizontal,vertical);
        float course = max(3,unit*0.29);
        float fiber = noise2(float2(x/(course*2.7),p.y/course));
        float delay = saturate(0.63*x/w+0.20*fiber+0.17*saturate(y)+0.12*(vertical-horizontal));
        float phase = frac(Time/4.5);
        float enter = 0.03+0.41*delay, drain = 0.55+0.22*delay+0.08*pooled;
        float wet = smoothstep(enter,enter+0.10,phase)*(1-smoothstep(drain,drain+0.14,phase));
        float3 paper = lerp(InkLow.rgb,InkHigh.rgb,0.68+0.15*fiber);
        float3 dye = lerp(Accent.rgb,InkLow.rgb,0.62+0.33*pooled);
        return lerp(paper,dye,wet);
    }
    // Gilding: staggered tiles with two foil planes catch and lose the light in order.
    float tileH = max(3.2,unit*0.31), tileW = tileH*1.65;
    float row = floor(p.y/tileH);
    float offset = frac(row*0.5);
    float2 tile = float2((x+0.18*p.y)/tileW+offset,p.y/tileH);
    float2 cell = floor(tile), face = frac(tile);
    float seed = hash21(cell);
    float plane = smoothstep(-0.10,0.10,face.x+face.y-(0.74+0.46*seed));
    float delay = saturate(((cell.x+0.5-offset)*tileW)/w)*0.37+seed*0.085;
    float phase = frac(Time/3.9);
    float age = phase-delay-0.035*plane;
    float lit = smoothstep(0.02,0.10,age)*(1-smoothstep(0.23,0.38,age));
    float3 ground = lerp(InkLow.rgb,InkHigh.rgb,0.21+0.10*seed+0.15*plane);
    float3 foil = lerp(InkHigh.rgb,float3(1.0,0.78,0.40),0.46);
    return lerp(ground,foil,lit*(0.64+0.30*plane));
}

float specks(float2 p, float t)
{
    if (Ornament.x < 0.5 || Ornament.y < 0.003) { return 0; }
    const float cellWidth = 6;
    float column = floor(p.x / cellWidth);
    float seed = hash21(float2(column,8.3));
    float age = frac(seed + abs(t)*lerp(0.5,0.84,seed));
    float x = cellWidth*(column+0.5) + sin(t*1.6+seed*14)*1.4;
    float y = (Ornament.z > 0 ? -age : -(1-age))*7 + 1.0;
    float2 d = p-float2(x,y);
    float shape = Ornament.x < 1.5 ? 1-length(d*float2(1.5,0.85)) :
        Ornament.x < 2.5 ? 1-length(d)*0.73 : 1-abs(d.x - d.y*0.45)*1.15-abs(d.y)*0.58;
    if (Ornament.x >= 3.5)
    {
        shape = Ornament.x < 4.5 ? 1-length(float2(d.x+d.y*0.45,d.y)*float2(0.66,1)) :
            max(1-abs(d.x)*2.1-abs(d.y)*0.48,1-abs(d.x)*0.58-abs(d.y)*2.1);
    }
    float envelope = smoothstep(0.0,0.2,age)*(1-smoothstep(0.60,1.0,age));
    float edges = smoothstep(-2,2,p.x)*(1-smoothstep(GlyphWidth-2,GlyphWidth+2,p.x));
    return saturate(shape)*envelope*edges*saturate((Ornament.y-seed)*4)*lerp(0.44,0.82,seed);
}

float2 displacement(float2 uv, float2 p, float t)
{
    float power = Motion.y*min(4.2,max(1.6,GlyphHeight*0.22));
    t *= Motion.z;
    if (Motion.x < 0.5) { return 0; }
    if (Motion.x < 1.5) { return float2(0.20*cos(t*4+p.y*0.19),sin(uv.x*8.0-t*4))*power; }
    if (Motion.x < 2.5) { return float2(0,(1-pow(saturate(abs(uv.x-0.5)*2),2))*(0.65+0.35*cos(t*2.7)))*power; }
    if (Motion.x < 3.5) { return float2(clamp(uv.y-0.5,-0.6,0.6)*1.6*sin(t*3.0),0)*power; }
    if (Motion.x < 4.5) { return float2(0,clamp(uv.y-0.5,-0.6,0.6)*sin(t*3.1)*2)*power; }
    if (Motion.x < 5.5)
    {
        float h = hash21(float2(floor(p.y*0.31),floor(t*8)));
        return float2((h-0.5)*2*step(0.50,h),0)*power;
    }
    if (Motion.x < 6.5)
    {
        float u = clamp(uv.x*2-1,-1,1);
        return float2(u*(0.5+0.5*sin(t*2.5)),(1-abs(u))*0.7*sin(t*2.5))*power;
    }
    return float2(0,round(sin(uv.x*7-t*4)*1.5)*0.66)*power;
}

float stroke(float d, float aa) { return 1-smoothstep(aa*0.15,aa*1.2,abs(d)); }

float2 jewel(float2 p, float time, float aa, float mode)
{
    float r = length(p);
    float angle = atan2(p.y,p.x);
    float spin = time*2.4;
    float shine = 0.55+0.45*cos(angle-spin);
    if (mode < 1.5)
    {
        float d = abs(p.x)*1.1+abs(p.y)*0.86;
        return float2(stroke(d-0.58,aa), (1-smoothstep(0.15,0.55,d))*shine*0.70);
    }
    if (mode < 2.5)
    {
        float a = length(p*float2(0.9,2.1));
        float b = length(float2(p.x+p.y,p.y-p.x)*float2(0.65,1.18));
        return float2(max(stroke(a-0.73,aa),stroke(b-0.60,aa)*0.58), (1-smoothstep(0.08,0.25,r))*shine);
    }
    if (mode < 3.5)
    {
        float bracket = max(stroke(abs(p.x)-0.47,aa)*(1-smoothstep(0.40,0.59,abs(p.y))),
            stroke(abs(p.y)-0.49,aa)*smoothstep(0.17,0.30,abs(p.x))*(1-smoothstep(0.47,0.59,abs(p.x))));
        return float2(bracket, max(stroke(abs(p.x)+abs(p.y)-0.30,aa)*0.55, (1-smoothstep(0.05,0.32,r))*shine));
    }
    if (mode < 4.5)
    {
        float2 dir = float2(cos(spin),sin(spin));
        float lineR = length(p-dir*0.48);
        float arc = stroke(r-0.52,aa)*pow(saturate(0.5+0.5*cos(angle-spin+0.5)),4);
        return float2(arc,1-smoothstep(0.08,0.27,lineR));
    }
    if (mode < 5.5) // an arc with a center that stays dark
    {
        float ring = stroke(r-0.58,aa);
        float corona = ring*(0.45+0.55*smoothstep(-0.45,0.8,cos(angle-spin)));
        return float2(corona, stroke(r-0.73,aa)*shine*shine*0.50);
    }
    if (mode < 6.5)
    {
        float contour = 0.40+0.19*cos(angle*5+spin*0.55);
        return float2(stroke(r-contour,aa), (1-smoothstep(0.08,contour,r))*shine*0.78);
    }
    if (mode < 7.5)
    {
        float2 v = float2(p.x-p.y*.3,p.y);
        float prism = abs(v.x)*1.42+abs(v.y)*0.76;
        return float2(stroke(prism-0.60,aa), (1-smoothstep(0.16,0.58,prism))*shine*(v.x>0 ? 0.9 : 0.35));
    }
    if (mode < 8.5) // fan crest
    {
        float window = step(0,p.y*-1)*step(abs(angle+1.57),1.10);
        float ribs = stroke(sin((angle+1.57)*4.3)*r,aa*0.7);
        return float2(window*max(stroke(r-0.65,aa),ribs*(1-smoothstep(0.60,0.79,r))*0.75),
            window*(1-smoothstep(0.28,0.67,r))*shine);
    }
    if (mode < 9.5)
    {
        float eye = abs(p.y)+p.x*p.x*0.82;
        float iris = length(float2(p.x-0.11*sin(spin),p.y)*float2(1.45,1));
        return float2(stroke(eye-0.39,aa)*(1-smoothstep(0.58,0.78,abs(p.x))),1-smoothstep(0.08,0.30,iris));
    }
    if (mode < 11.5)
    {
        float run = stroke(p.y+0.22,aa)*step(-0.64,p.x)*step(p.x,-0.12) +
            stroke(p.x+0.12,aa)*step(-0.22,p.y)*step(p.y,0.23) +
            stroke(p.y-0.23,aa)*step(-0.12,p.x)*step(p.x,0.57);
        float chip = stroke(abs(p.x-0.53)+abs(p.y+0.24)-0.25,aa);
        float lamp = 1-smoothstep(0.07,0.22,length(p-float2(0.59,0.23)));
        return float2(saturate(run+chip),lamp*(0.60+0.40*cos(spin)));
    }
    if (mode < 12.5)
    {
        float2 q = float2(p.x+0.11*sin(p.y*5+spin),p.y);
        float shape = abs(q.x-0.25*q.y)+abs(q.y+0.10)*(q.y<0 ? 0.60 : 0.95);
        float wick = length((q-float2(0.05,0.15))*float2(1.8,1));
        return float2(1-smoothstep(0.38,0.51,shape),1-smoothstep(0.10,0.30,wick));
    }
    if (mode < 13.5)
    {
        float edge = stroke(p.y+0.34*p.x+p.x*p.x*0.13,aa)*step(abs(p.x),0.76);
        float guard = stroke(p.x+0.41,aa)*step(abs(p.y-0.12),0.30);
        return float2(max(edge,guard),edge*shine);
    }
    if (mode < 14.5)
    {
        float2 q = float2(dot(p,float2(cos(spin),sin(spin))),dot(p,float2(-sin(spin),cos(spin))));
        float split = q.x + 0.24*sin(q.y*4.2);
        float dot1 = 1-smoothstep(0.08,0.13,length(q-float2(0,0.29)));
        float dot2 = 1-smoothstep(0.08,0.13,length(q+float2(0,0.29)));
        return float2(1-smoothstep(0.57,0.65,r),saturate(smoothstep(-0.065,0.065,split)-dot1+dot2));
    }
    float star = max(1-abs(p.x)*5.6-abs(p.y)*1.55,1-abs(p.x)*1.55-abs(p.y)*5.6);
    return float2(saturate(star)*1.4,saturate(star)*shine);
}

#include "WeaponStrokes.fxh"

float4 mainPS(float4 position : SV_POSITION, float4 tint : COLOR0, float2 uv : TEXCOORD0) : COLOR0
{
    float2 pixel = uv*float2(Width,Height);
    float2 p = pixel-float2(GlyphX,GlyphY);
    float2 inkUV = p/max(float2(GlyphWidth,GlyphHeight),1);
    float t = Time*Ornament.z;
    bool right = abs(pixel.x-SideSlots.x) >= abs(pixel.x-SideSlots.y);
    float sideMode = right ? Motion.w : SideLook.x;
    if (sideMode > 0.5 && abs(sideMode-10) > 0.5)
    {
        float sideX = right ? SideSlots.y : SideSlots.x;
        float2 s = (pixel-float2(sideX,SideSlots.z))*(2/SideSlots.w);
        if (max(abs(s.x),abs(s.y)) < 1)
        {
            float sideTime = t*Finish.z;
            float2 art = jewel(s,sideTime,2/SideSlots.w,sideMode);
            float pulse = lerp(1,0.70+0.30*cos(sideTime*3.1),Finish.w);
            float a = saturate(max(art.x,art.y)*SideLook.y*pulse);
            return a < 1.0/255.0 ? float4(0,0,0,0) : float4(lerp(Accent.rgb,InkHigh.rgb,art.y), a)*tint;
        }
    }
    if (pixel.x < SideLook.z || pixel.x >= SideLook.w) { return float4(0,0,0,0); }
    float2 sampleP = pixel + displacement(inkUV,p,t);
    float baseA = inkMask(sampleP);
    float3 body;
    if (Craft.x < 10.5)
    {
        float ink = lerp(0.38,pattern(p,inkUV,t),Craft.y);
        body = lerp(InkLow.rgb,InkHigh.rgb,ink);
    }
    else
    {
        body = lerp(lerp(InkLow.rgb,InkHigh.rgb,0.38),glyphMaterial(sampleP),Craft.y);
    }
    float effectA = 0;
    float3 effectRGB = Accent.rgb;
    if (Finish.x > 0.5 && Finish.y > 0.001)
    {
        float f = Finish.y;
        if (Finish.x < 1.5)
        {
            float glint = frac(t*0.37-inkUV.x*0.44+inkUV.y*0.086);
            body = lerp(body,InkHigh.rgb,smoothstep(0.42,0.49,glint)*(1-smoothstep(0.51,0.56,glint))*f);
        }
        else if (Finish.x < 2.5)
        {
            float shift = 0.75+1.55*f;
            float red = inkMask(sampleP+float2(shift,0));
            float blue = inkMask(sampleP-float2(shift,0));
            effectA = max(red,blue)*0.68*f;
            effectRGB = lerp(float3(0.14,0.65,1),float3(1,0.20,0.46),red/max(0.001,red+blue));
        }
        else if (Finish.x < 3.5) { body = lerp(body,Accent.rgb,f*0.58*smoothstep(0.6,0.99,cos(p.y*2.7-t*5))); }
        else if (Finish.x < 4.5)
        {
            float boundary = 1.2*pow(0.5+0.5*sin(t*1.8),5)-0.25;
            float n = noise2(p*0.48);
            float cut = 1-smoothstep(boundary-0.1,boundary+0.12,inkUV.x+n*0.34);
            baseA *= 1-cut*f*0.96;
        }
        else if (Finish.x < 5.5)
        {
            effectA = inkMask(sampleP+float2((2.0+1.7*sin(t*3.1))*Ornament.z,1.0))*f*0.57;
        }
        else
        {
            float v = smoothstep(0.60,0.90,noise2(p*float2(0.11,0.16)+float2(-t*0.6,t*0.24)));
            body *= 1-v*f*0.44;
            effectA = inkMask(sampleP+float2(0,2.8))*v*f*0.40;
        }
    }
    float rimA = 0;
    if (Craft.w > 0.003)
    {
        float near = max(max(inkMask(sampleP+float2(1,0)),inkMask(sampleP-float2(1,0))),
                         max(inkMask(sampleP+float2(0,1)),inkMask(sampleP-float2(0,1))));
        float far = (inkMask(sampleP+float2(2,0))+inkMask(sampleP-float2(2,0))+
                     inkMask(sampleP+float2(0,2))+inkMask(sampleP-float2(0,2)))*0.25;
        rimA = Craft.w*(0.38*near+0.26*far);
    }
    float3 strokeColor = 0;
    float trailA = 0;
    float strokeInk = 0;
    float strokeMode = floor(Ornament.w);
    if (strokeMode > 0)
    {
        // Bound trails in screen space so a warped name still respects its neighbors.
        float outsideY = max(-p.y,p.y-GlyphHeight);
        float window = step(0,p.x)*step(p.x,GlyphWidth)*
            (1-smoothstep(0,clamp(GlyphHeight*0.15,1,2),outsideY));
        if (baseA > 0 || window > 0)
        {
            float2 glyphP = sampleP-float2(GlyphX,GlyphY);
            float ink, trail;
            weaponStroke(strokeMode,frac(Ornament.w),glyphP,glyphP/max(float2(GlyphWidth,GlyphHeight),1),
                strokeColor,ink,trail);
            strokeColor = saturate(strokeColor);
            strokeInk = saturate(ink)*lerp(0.80,0.96,Craft.y);
            body = lerp(body,strokeColor,strokeInk);
            trailA = 0.76*saturate(trail)*window;
        }
    }
    float airA = specks(p,t);
    float fade = saturate(min(min(pixel.x, Width-pixel.x),min(pixel.y,Height-pixel.y))-0.55);
    float fringe = effectA*(1-baseA)*fade;
    float outsideA = saturate(rimA + airA*(1-rimA))*(1-baseA)*fade*(1-effectA);
    // Composite the colored trail above the outer effects and beneath the glyph coverage.
    trailA *= fade;
    outsideA *= 1-trailA;
    fringe *= 1-trailA;
    trailA *= 1-baseA;
    // Apply the recipe's body opacity after coverage occludes the rim. Lit strokes can flare to full opacity.
    baseA *= lerp(InkLow.a,1,strokeInk);
    float alpha = baseA+outsideA+fringe+trailA;
    if (alpha < 1.0/255.0) { return float4(0,0,0,0); }
    return float4((body*baseA+Accent.rgb*outsideA+effectRGB*fringe+strokeColor*trailA)/alpha, alpha)*tint;
}

technique StudioName
{
    pass Pass1 { PixelShader = compile ps_4_0 mainPS(); }
}
