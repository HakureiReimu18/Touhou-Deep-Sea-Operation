// Touhou_Starkiller / Gravity Core: Windows DX11, straight RGBA.
// Mode 0: compact companion singularity; Mode 1: full-name event horizon.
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
float GlyphX;
float GlyphY;
float GlyphWidth;
float GlyphHeight;
float Mode;

float maskAt(float2 p)
{
    float inside = step(0.0,p.x)*step(0.0,p.y)*step(p.x,Width)*step(p.y,Height);
    return tex2D(MaskSampler,p/float2(Width,Height)).a*inside;
}
float softLine(float distance, float width)
{
    float v = saturate(1.0-abs(distance)/width);
    return v*v*(3.0-2.0*v);
}
float2 rotate(float2 p, float angle)
{
    float s=sin(angle), c=cos(angle);
    return float2(c*p.x-s*p.y,s*p.x+c*p.y);
}
float4 mainPS(float4 position : SV_POSITION, float4 tint : COLOR0, float2 uv : TEXCOORD0) : COLOR0
{
    if (GlyphWidth <= 0.0 || GlyphHeight <= 0.0) { return float4(0,0,0,0); }
    float2 p=uv*float2(Width,Height);
    float t=Time;
    float phase=frac(t/5.6);
    float collapse=exp(-pow((phase-0.70)*10.0,2.0));
    float release=exp(-pow((phase-0.86)*17.0,2.0));
    float breath=0.90+0.10*sin(t*1.65)-0.21*collapse;
    float centered=step(0.5,Mode);

    // Width may include a durability suffix; keep the orb after that entire title line.
    float rightX=Width-16.0;
    float2 center=lerp(float2(rightX,GlyphY+GlyphHeight*0.5),
                       float2(GlyphX+GlyphWidth*0.5,GlyphY+GlyphHeight*0.5),centered);
    float radius=clamp(GlyphHeight*0.50,8.0,10.4)*breath;
    float2 axes=lerp(float2(radius,radius*0.39),
        float2((GlyphWidth*0.5+5.0)*(0.94+0.06*breath),GlyphHeight*0.5+0.5)*breath,centered);
    float tilt=lerp(-0.22+sin(t*0.6)*0.065,0.035*sin(t*0.7),centered);
    float2 q=rotate(p-center,-tilt);
    float2 elliptical=q/axes;
    float r=length(elliptical);
    float angle=atan2(elliptical.y,elliptical.x);

    // Real spatial lensing of the mask; never displace its sampling by more than 2.8px.
    float2 delta=center-p;
    float distance=max(length(delta),0.1);
    float2 direction=delta/distance;
    float lastGlyph=smoothstep(GlyphX+GlyphWidth*0.43,GlyphX+GlyphWidth,p.x);
    float reach=(1.0-smoothstep(16.0,58.0,distance))*lastGlyph;
    float pull=reach*(1.0+0.65*sin(t*1.45)+1.1*collapse);
    float2 rightWarp=-direction*pull+float2(-direction.y,direction.x)*reach*sin(t*1.8)*0.65;
    float2 nameCenter=float2(GlyphX+GlyphWidth*0.5,GlyphY+GlyphHeight*0.5);
    float2 local=p-nameCenter;
    float2 centerWarp=local*(collapse*0.043+0.016*sin(t*1.65));
    centerWarp+=float2(sin(local.y*0.19+t*1.2)*1.05,sin(local.x*0.105-t*1.65)*1.35);
    centerWarp*=0.76+collapse*0.44;
    float2 warp=lerp(rightWarp,centerWarp,centered);
    warp*=min(1.0,2.8/max(length(warp),0.001));
    float2 sampleP=p+warp;
    float glyph=maskAt(sampleP);
    float aura=(maskAt(sampleP+float2(1,0))+maskAt(sampleP-float2(1,0))
               +maskAt(sampleP+float2(0,1))+maskAt(sampleP-float2(0,1)))*0.032;
    float glint=pow(saturate(0.5+0.5*sin(p.x*0.16+p.y*0.24-t*2.6)),10.0);
    float3 ink=lerp(float3(185.0,135.0,185.0)/255.0,float3(0.93,0.92,1.0),0.36+glint*0.55);

    float captured=0.0;
    if (Mode < 0.5)
    {
        // Compact layout reserves a disk slot AFTER any durability suffix.
        // A wide intervening gap splits capture into two visible pieces:
        // one inside the last glyph and one wholly inside that disk slot.
        float endX=GlyphX+GlyphWidth;
        float room=Width-endX;
        float bareRoom=max(28.0,6.0*GlyphX)+GlyphX+2.0;
        float hasTail=step(bareRoom+1.0,room);
        float gather=smoothstep(0.22,0.42,phase)*(1.0-smoothstep(0.74,0.91,phase));
        float stretch=smoothstep(0.34,0.61,phase)*(1.0-smoothstep(0.73,0.88,phase));
        float h=GlyphHeight;
        float pivot=endX-0.57*h;
        float along=saturate((p.x-pivot)/(0.57*h));

        // Inverse-stretch the sampled alpha of the long crossbar and lower
        // closing stroke of zhe. Their inner ends stay riveted to the glyph.
        float reachPx=min(0.82*h,max(2.0,center.x-axes.x-endX-1.0));
        float extent=lerp(reachPx,0.24*h,hasTail);
        float lower=smoothstep(0.57,0.73,(p.y-GlyphY)/h);
        float ratio=1.0+stretch*extent*lerp(1.0,0.62,lower)/(0.57*h);
        float sourceX=pivot+(p.x-pivot)/ratio;
        float arc=saturate((sourceX-pivot)/(0.57*h));
        float bend=h*stretch*arc*arc*lerp(-0.12,-0.22,lower);
        float sy=(p.y-bend-GlyphY)/h;
        float lanes=max(1.0-smoothstep(0.06,0.16,abs(sy-0.39)),
                        1.0-smoothstep(0.045,0.125,abs(sy-0.86)));
        float tip=smoothstep(0.02,0.35,along)*lanes;
        float nameClip=lerp(1.0,1.0-smoothstep(endX-0.6,endX,p.x),hasTail);
        float stretched=maskAt(float2(sourceX,p.y-bend)+rightWarp*(1.0-stretch));
        glyph=lerp(glyph,stretched,tip*stretch*nameClip);
        float highlight=tip*nameClip*gather*smoothstep(0.12,0.84,arc);
        ink=lerp(ink,float3(1.0,0.94,1.0),highlight);

        // The silver tip sheds a tapered sliver. It travels tangent to the
        // inclined ring, curls around its front face and sinks below the rim.
        float2 takeoff=float2(endX+extent*0.86, GlyphY+h*(0.39-0.12));
        float curl=smoothstep(0.55,0.82,phase);
        float2 rim=center+rotate(float2(-axes.x,0.0),tilt);
        float2 path=lerp(takeoff,rim,saturate(curl*2.6));
        float angleIn=3.14159-3.72*saturate((curl-0.385)/0.615);
        float2 orbitOffset=float2(cos(angleIn),sin(angleIn))*axes;
        path+=rotate(orbitOffset*lerp(1.0,0.72,curl*curl)-float2(-axes.x,0.0),tilt);
        float2 tangent=normalize(lerp(float2(1,0),rotate(float2(sin(angleIn)*axes.x,-cos(angleIn)*axes.y),tilt),
                                      smoothstep(0.31,0.48,curl))+float2(0.0001,0));
        float2 chip=p-path;
        float axial=dot(chip,tangent);
        float width=lerp(0.45,1.12,saturate(1.0+axial/4.0));
        float sliver=softLine(dot(chip,float2(-tangent.y,tangent.x)),width+0.5)
                    *smoothstep(-4.0,-2.25,axial)*(1.0-smoothstep(0.0,1.35,axial));
        float diskSlot=smoothstep(Width-28.0,Width-27.0,p.x);
        captured=sliver*smoothstep(0.54,0.60,phase)*(1.0-smoothstep(0.78,0.84,phase))
                * lerp(1.0,max(nameClip,diskSlot),hasTail);
    }

    // An opaque dark event horizon sits BEHIND the glyphs, not over their centers.
    float coreRadius=radius*0.52;
    float compactCore=1.0-smoothstep(coreRadius-0.5,coreRadius+0.6,length(p-center));
    float wideCore=pow(saturate(1.0-dot(q/(axes*float2(0.96,0.76)),q/(axes*float2(0.96,0.76)))),0.60);
    float core=lerp(compactCore*0.97,wideCore*0.89,centered);
    float alpha=core;
    float3 rgb=float3(0.008,0.004,0.022)*core;

    // Fragmented accretion filaments circulate around a breathing, tilted ellipse.
    float filament=sin(angle*4.0-t*2.6+r*5.5)*0.018;
    float ring=softLine((r-1.0+filament)*min(axes.x,axes.y),0.80);
    float outerRing=softLine((r-1.15)*min(axes.x,axes.y),0.48)*0.26;
    float arcs=0.15+0.85*pow(saturate(0.5+0.5*sin(angle*3.0-t*2.0)),3.0);
    float frontLight=0.43+0.67*smoothstep(-0.35,0.65,sin(angle));
    float halo=softLine((r-1.0)*min(axes.x,axes.y),2.6)*0.15;
    float releasedRing=softLine((r-(1.04+release*0.12))*min(axes.x,axes.y),0.58)*release*0.72;
    float diskA=saturate(ring*(0.24+arcs*0.72)*frontLight+outerRing*frontLight+halo+releasedRing);
    float backOcclusion=lerp(1.0,smoothstep(coreRadius-0.2,coreRadius+0.8,length(p-center)),step(q.y,0.0));
    diskA*=lerp(backOcclusion,1.0,centered);
    // Compact version has a distinct curved photon ring surrounding its dark core.
    float photon=(1.0-centered)*softLine(length(p-center)-coreRadius-0.55,0.75)*(0.30+0.52*frontLight);
    float3 diskColor=lerp(float3(0.47,0.24,0.90),float3(0.91,0.86,1.0),arcs);
    float ringA=saturate(diskA+photon);
    float3 ringRGB=(diskColor*diskA+float3(0.85,0.72,1.0)*photon)/max(diskA+photon,0.001);
    rgb=ringRGB*ringA+rgb*(1.0-ringA);
    alpha=ringA+alpha*(1.0-ringA);

    // Analytic particles travel along genuine orbital spirals, contracting into the core.
    float dustA=0.0;
    float3 dustRGB=float3(0,0,0);
    [unroll] for (int i=0;i<12;i++)
    {
        float seed=(i+0.5)/12.0;
        float life=frac(t*(0.17+seed*0.035)+seed);
        float theta=seed*6.2831853+t*(1.45+seed*0.8)+life*5.8;
        float orbital=lerp(1.47,0.44,life);
        float2 orbitScale=float2(orbital,lerp(orbital,min(orbital,1.0),centered));
        float2 particle=rotate(float2(cos(theta),sin(theta))*axes*orbitScale,tilt)+center;
        float size=0.52+0.29*frac(seed*7.13);
        float d=length(p-particle);
        float star=softLine(d,size+0.70);
        star*=smoothstep(0.0,0.12,life)*(1.0-smoothstep(0.80,1.0,life));
        float3 starColor=lerp(float3(0.58,0.36,1.0),float3(0.95,0.93,1.0),seed);
        dustRGB+=starColor*star;
        dustA+=star;
    }
    dustRGB/=max(1.0,dustA);
    dustA=saturate(dustA);
    rgb=dustRGB+rgb*(1.0-dustA);
    alpha=dustA+alpha*(1.0-dustA);

    rgb=float3(0.94,0.84,1.0)*captured+rgb*(1.0-captured);
    alpha=captured+alpha*(1.0-captured);

    // A restrained purple outline helps the lensed silver text remain legible over the core.
    float auraA=aura*(1.0-glyph);
    rgb=float3(0.53,0.24,0.91)*auraA+rgb*(1.0-auraA);
    alpha=auraA+alpha*(1.0-auraA);
    rgb=ink*glyph+rgb*(1.0-glyph);
    alpha=glyph+alpha*(1.0-glyph);

    // Transparent safety envelope: no decoration below the name line / over body text.
    float bottom=min(Height-1.0,GlyphY+GlyphHeight+2.0);
    float envelope=smoothstep(1.0,3.0,p.x)*(1.0-smoothstep(Width-3.0,Width-1.0,p.x))
        *smoothstep(1.0,3.0,p.y)*(1.0-smoothstep(bottom-2.0,bottom,p.y));
    alpha*=envelope;
    rgb*=envelope;
    if (alpha < (1.0/255.0)) { return float4(0,0,0,0); }
    return float4(saturate(rgb/alpha),alpha)*tint;
}
technique StarkillerName
{
    pass Pass1 { PixelShader = compile ps_4_0 mainPS(); }
}

