// Timed events in name-local pixels. The core and the light outside it composite independently.
#include "AlliedStrokes.fxh"
#include "RelicStrokes.fxh"

float titleBand(float distancePx, float radiusPx)
{
    return 1-smoothstep(radiusPx*.18, radiusPx+.6, abs(distancePx));
}

float beat(float phase,float rise,float peak,float fall)
{
    return smoothstep(rise,peak,phase)*(1-smoothstep(peak,fall,phase));
}

void weaponStroke(float mode,float phase,float2 p,float2 uv,out float3 color,out float ink,out float trail)
{
    color=InkHigh.rgb; ink=0; trail=0;
    if(mode<.5) { return; }
    if(mode<1.5) // Instant Blue: one breaking crest from the eye radical to the bottom of the second glyph.
    {
        float w=max(1,GlyphWidth), h=max(1,GlyphHeight);
        float f=phase*32;
        float run=saturate((f-8)/3.8);
        float head=lerp(.065,1.02,run)*w;
        float behind=(head-p.x)/h;
        float wake=smoothstep(-.11,0,behind)*(1-smoothstep(.04,.67,behind));
        float curl=exp(-14*(behind-.09)*(behind-.09));
        float water=lerp(.49,.92,smoothstep(.08,.78,uv.x))-.27*curl;
        float surface=titleBand((uv.y-water)*h,max(.88,.073*h));
        float life=beat(f,7.4,8.7,13.4);
        float foam=surface*wake;
        float wall=titleBand(behind*h,.16*h)*(1-smoothstep(.11,.46,abs(uv.y-water-.12)));
        float land=beat(f,10.8,12,14)*smoothstep(.52,.64,uv.x)*titleBand((uv.y-.90)*h,.14*h);
        color=lerp(float3(.16,.71,.88),float3(.91,1,1),saturate(foam+wall+.8*land));
        ink=saturate(life*(foam+wall+.42*wake)+land);
        trail=life*foam*.86;
        return;
    }
    if(mode<4.5) { return; }
    if(mode>=31.5) { relicStroke(mode,phase,p,uv,color,ink,trail); return; }
    if(mode>=14.5) { alliedStroke(mode,phase,p,uv,color,ink,trail); return; }
    const float pi=3.14159265;
    float w=max(1,GlyphWidth), h=max(1,GlyphHeight);
    float aa=max(.8,h*.062);
    float inside=smoothstep(-.05,.02,uv.x)*(1-smoothstep(.98,1.05,uv.x));
    if(mode<5.5) // Sparkfire: kindle at the third glyph. Three diverging traces reach the opening star at frame 16.
    {
        float f=phase*32;
        float2 q=p-float2(.50*w,.53*h);
        float u=q.x/max(1,.50*w);
        float reach=smoothstep(10,16.5,f);
        float lengthMask=smoothstep(-aa,aa,q.x)*(1-smoothstep(reach,reach+.035,u));
        float fan=h*(.04+.33*saturate(u));
        float lanes=min(abs(q.y+fan),min(abs(q.y+.025*h),abs(q.y-fan*.87)));
        float wire=titleBand(lanes,aa*.85)*lengthMask;
        float head=titleBand((u-reach)*w*.5,h*.31);
        float flint=beat(f,4,9.8,14)*exp(-dot(q,q)/(.10*h*h));
        float forkCore=titleBand(lanes,aa*.58)*lengthMask;
        float fire=smoothstep(9,11,f)*(1-smoothstep(16.6,20.2,f));
        float hit=beat(f,14.8,16.5,19.5)*smoothstep(.86,.98,uv.x);
        color=lerp(float3(1,.36,.11),float3(1,.98,.78),saturate(head+.90*forkCore+flint+hit));
        ink=saturate(.95*flint+fire*(wire*.95+head*.34*lengthMask)+hit);
        trail=inside*(fire*wire*(.78+.22*head)+flint*.43);
    }
    else if(mode<6.5) // The wing folds behind the root, then opens as the spear point exits the name.
    {
        float f=32*phase;
        float u=smoothstep(12.5,17.5,f);
        float head=lerp(.012,1.01,u)*w;
        float back=(head-p.x)/h;
        float axis=(.66-.30*uv.x)*h;
        float shaft=titleBand(p.y-axis,aa)*smoothstep(-.10,.04,back)*(1-smoothstep(.32,1.9,back));
        float pointDist=abs(p.y-axis)/h + abs(back-.12)*.45;
        float spearPoint=1-smoothstep(.06,.28,pointDist);
        float flight=smoothstep(12.1,13.4,f)*(1-smoothstep(17.6,21,f));
        float gather=beat(f,5,12,14.2)*titleBand(p.x-.06*w,.34*h);
        float flare=beat(f,15.5,17.5,20)*smoothstep(.82,.98,uv.x);
        color=lerp(float3(.96,.12,.31),float3(1,.97,.82),saturate(spearPoint+flare+shaft*.33));
        ink=saturate(gather*.73+flight*(spearPoint+shaft+.26*titleBand(back*h,.46*h))+flare);
        trail=inside*flight*(.88*shaft+.64*spearPoint);
    }
    else if(mode<7.5) // Only the right vertical and its inward hook catch the extended half-ghost tail.
    {
        float f=32*phase;
        float right=w-h*.051;
        float foot=.917*h;
        float shaft=titleBand(p.x-right,max(1.05,.095*h))*(1-smoothstep(.91,1.01,uv.y));
        float hook=titleBand(p.y-foot,aa)*smoothstep(right-.27*h,right-.17*h,p.x)*(1-smoothstep(right,right+aa,p.x));
        float flash=beat(f,15.8,18.5,20.8);
        float sweep=titleBand((uv.y-lerp(.06,.94,smoothstep(16.1,18.5,f)))*h,.27*h);
        color=lerp(float3(.76,.91,.95),float3(1,1,.98),saturate(.6+sweep));
        // Catch 3 more native pixels on the upstroke at the bend. Keep the silver
        // bevel inside the sampled stroke, including its antialiased inner edge.
        float aboveBend=foot-p.y;
        float lengthPx=clamp(h*.17,2.35,3.0);
        float atBend=smoothstep(-1.1,.0,aboveBend)*(1-smoothstep(lengthPx,lengthPx+.85,aboveBend));
        float bevel=titleBand(p.x-(right-.29),1.22)*atBend;
        float polish=flash*bevel;
        color=lerp(color,float3(1,1,1),polish);
        ink=saturate(flash*(shaft*(.85+.3*sweep)+hook)+polish);
        float coverage=inkMask(p+float2(GlyphX,GlyphY));
        trail=polish*smoothstep(.035,.20,coverage);
    }
    else if(mode<8.5) // Sword of Scarlet Perception: the keystone lands; a scarlet fault crosses the blue inscription.
    {
        float reach=smoothstep(.26,.77,phase);
        float x=w*lerp(-.08,1.03,reach);
        float d=p.x-x;
        float fold=abs(frac(uv.x*3.1+.16)-.5)*2;
        float fault=p.y-h*(.74-.35*fold-.17*uv.x);
        float rumble=beat(phase,.20,.37,.87);
        float wake=1-smoothstep(0,h*2.3,max(0,-d));
        float faultLine=titleBand(fault,aa*1.15)*wake*(1-smoothstep(0,h*.27,d));
        float pin=beat(phase,.04,.22,.40)*smoothstep(.29,.77,uv.y)*(1-smoothstep(.08,.27,uv.x));
        float tip=titleBand(d,h*.8)*rumble;
        color=lerp(float3(1,.30,.35),float3(1,.87,.67),saturate(faultLine*.82+tip*.15));
        ink=saturate(.90*pin+tip*.95+faultLine*rumble);
        trail=inside*rumble*faultLine*.83;
    }
    else if(mode<9.5) // Laevatein: crystal facets converge on an eye; three hot cracks break away.
    {
        float2 q=p-float2(w*.57,h*.50);
        float pinch=beat(phase,.10,.38,.48);
        float burst=smoothstep(.40,.69,phase);
        float life=beat(phase,.39,.48,.79);
        float radius=length(q*float2(.80,1));
        float iris=titleBand(radius-(1-pinch)*h*.74,aa);
        float fracture=min(abs(q.y-q.x*.23),min(abs(q.y+q.x*.34+.8),abs(q.y-q.x*.05-h*.18)));
        float arc=titleBand(radius-(h*.2+burst*w*.63),h*.44)*life;
        float streak=titleBand(fracture,aa*.8)*arc;
        color=lerp(float3(.99,.26,.42),float3(1,.97,.72),saturate(iris*pinch+arc*.75));
        float cinder=beat(phase,.63,.72,.86)*smoothstep(.74,.91,uv.x);
        color=lerp(color,float3(1,.96,.74),cinder);
        ink=saturate(pinch*titleBand(q.x,h*1.35)*.84+arc+streak+cinder);
        trail=inside*(iris*pinch*.48+streak*.9);
    }
    else if(mode<10.5) // A single vein survives in the central counters. Branches resume at the last glyph.
    {
        float f=phase*32;
        float head=lerp(-.05,1.09,smoothstep(3,19,f))*w;
        float spine=h*(.72-.24*uv.x);
        float pitch=max(7,.96*h);
        float tooth=frac((p.x+aa)/pitch)*pitch;
        float dist=abs(p.y-spine);
        float twig=titleBand(dist-.71*tooth,aa*.85)*(1-smoothstep(.29,.46,dist/h));
        float outer=(1-smoothstep(.30,.40,uv.x))+smoothstep(.80,.88,uv.x);
        float run=smoothstep(-aa,aa,head-p.x-dist*.73)*(1-smoothstep(21,29,f));
        float vein=titleBand(dist,aa*.85);
        float tip=titleBand(head-p.x-dist*.73,.34*h)*(1-smoothstep(20,25,f));
        color=lerp(float3(.37,.68,.90),float3(.89,1,1),saturate(.72*twig+tip+.37*vein));
        ink=saturate(run*(.12+.40*vein+.57*twig*outer)+tip*(.21+.78*outer));
        trail=inside*outer*run*twig*(.23+.34*tip);
    }
    else if(mode<11.5) // The blue star falls at frame 17 while the third character sends a single tongue upward.
    {
        float f=phase*32;
        float dx=(uv.x-.626)*w/h;
        float hot=smoothstep(10,17.5,f)*(1-smoothstep(18.2,23,f));
        float taper=saturate(1-abs(dx+.06*sin(uv.y*5))/.46);
        float top=.88-.86*hot*taper;
        float core=smoothstep(top-.05,top+.12,uv.y)*smoothstep(.04,.51,taper);
        float tip=titleBand((uv.y-top)*h,aa*1.15)*taper;
        float bank=beat(f,19.8,23.4,27)*smoothstep(.77,.95,uv.y);
        color=lerp(float3(1,.34,.12),float3(1,.98,.71),saturate(tip+core*.66));
        ink=saturate(hot*(core*.90+tip*.90)+.25*bank);
        trail=inside*hot*tip*.79;
    }
    else if(mode<12.5) // A still dial snaps a blade across its face on frame 23. The final glyph takes the edge.
    {
        float f=phase*32;
        float lx=(uv.x-.80)*5;
        float mask=smoothstep(-.01,.08,lx)*(1-smoothstep(.98,1.04,lx));
        float axis=h*(1.23-1.66*lx);
        float d=p.y-axis;
        float flash=beat(f,21.6,23.5,25.3);
        float reach=smoothstep(21.6,23.5,f);
        float razor=titleBand(d,aa*1.08)*(1-smoothstep(reach,reach+.10,lx));
        float bevel=titleBand(d-.085*h,.16*h);
        color=lerp(float3(.43,.65,.82),float3(.97,1,1),saturate(razor+.36*bevel));
        ink=flash*mask*saturate(.24+razor+.48*bevel);
        trail=flash*mask*razor*.87;
    }
    else if(mode<13.5) // Sun, moon and star each own one glyph for one beat. The star passes its light to the cannon.
    {
        float f=phase*32;
        float col=uv.x*9;
        float sun=beat(f,3.8,6.5,9.0)*(1-smoothstep(.98,1.02,col));
        float moon=beat(f,10.9,13.5,16.2)*smoothstep(.97,1.03,col)*(1-smoothstep(1.97,2.03,col));
        float star=beat(f,18.9,21.5,23.2)*smoothstep(1.97,2.03,col)*(1-smoothstep(2.97,3.03,col));
        float shot=beat(f,21.5,23.2,26.3)*smoothstep(7.99,8.12,col);
        float head=lerp(.31,.94,smoothstep(20.8,23.1,f));
        float bolt=titleBand((uv.x-head)*w,.32*h)*titleBand((uv.y-.61)*h,aa*.86)*beat(f,20.8,22.3,23.6);
        color=sun>0 ? float3(1,.78,.24) : moon>0 ? float3(.74,.94,1) : float3(.84,.64,1);
        color=lerp(color,float3(1,.96,.67),saturate(shot+bolt));
        ink=saturate(sun+moon+star+shot+bolt*.54);
        trail=inside*(bolt*.75+shot*.40*titleBand((uv.y-.61)*h,aa));
    }
    else // One facet faces the viewer on frame 14, then the lotus-purple inscription rests.
    {
        float f=phase*32;
        float flash=beat(f,12.7,14.5,16.1);
        float head=lerp(.45,.76,smoothstep(12.7,15.8,f));
        float d=(uv.x-head)*w+(.52-uv.y)*h*.52;
        float edge=titleBand(d,aa*1.25);
        float face=titleBand(d,.34*h);
        color=lerp(float3(1,.76,.53),float3(1,.99,.92),edge);
        ink=flash*saturate(.52*face+.90*edge);
        trail=inside*edge*flash*.55;
    }
}

