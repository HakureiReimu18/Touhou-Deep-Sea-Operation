// Aphelion: circle appears, consumes the word, fades to a true blank, word returns.
// Common bounded-name shader contract; straight RGBA for the game's GUI.
Texture2D MaskTexture;
sampler MaskSampler = sampler_state
{
    Texture = <MaskTexture>;
    AddressU = Clamp; AddressV = Clamp;
    MinFilter = Linear; MagFilter = Linear; MipFilter = None;
};
float Time;
float Width;
float Height;
float GlyphX;
float GlyphY;
float GlyphWidth;
float GlyphHeight;
float4 Early, Late, Look, Ink, TintColor;

float coverage(float2 p)
{
    float inside = step(0,p.x)*step(0,p.y)*step(p.x,Width)*step(p.y,Height);
    return tex2D(MaskSampler,p/float2(Width,Height)).a*inside;
}
float softBand(float d,float width) { float v=saturate(1-abs(d)/width); return v*v*(3-2*v); }
float hash21(float2 p) { return frac(sin(dot(p,float2(127.1,311.7)))*43758.5453); }
float noise2(float2 p)
{
    float2 i=floor(p), f=frac(p); f=f*f*(3-2*f);
    return lerp(lerp(hash21(i),hash21(i+float2(1,0)),f.x),
                lerp(hash21(i+float2(0,1)),hash21(i+1),f.x),f.y);
}
float turbulence(float2 p)
{
    return noise2(p)*0.57+noise2(p*2.03+17.1)*0.28+noise2(p*4.17-5.7)*0.15;
}

// Opt-in sequences are composed back to front in premultiplied space.
float4 overInk(float4 back, float3 color, float alpha)
{
    alpha=saturate(alpha);
    return float4(color*alpha,alpha)+back*(1-alpha);
}
float shape(float distance) { return 1-smoothstep(-.055,.055,distance); }
float2 turn(float2 p,float angle)
{
    float s=sin(angle), c=cos(angle);
    return float2(c*p.x-s*p.y,s*p.x+c*p.y);
}

float4 ofuda(float4 back,float2 q,float angle,float life)
{
    q=turn(q,angle);
    // Taper the paper below the square head. The pale crossbar and
    // seal share the vermilion field even at the native 14 px size.
    float width=.50-.075*q.y;
    float sheet=shape(max(abs(q.x)-width,abs(q.y)-.97));
    float inset=shape(max(abs(q.x)-width+.12,abs(q.y)-.84));
    float head=shape(abs(q.y+.58)-.12);
    float seal=shape(abs(q.x)+abs(q.y-.08)-.33);
    float stroke=shape(max(abs(q.x+.06)-.10,abs(q.y-.35)-.29));
    float3 red=lerp(float3(.78,.11,.16),TintColor.rgb,.28);
    float3 color=lerp(float3(1,.72,.46),red,inset);
    return overInk(back,lerp(color,float3(1,.95,.77),max(head,max(seal,stroke))),sheet*life);
}

float4 onmyo(float4 back,float2 q,float life)
{
    float r=length(q);
    float body=shape(r-1);
    // Two opposed semicircles cut the S into the disc. Each eye sits
    // in the broad head of its fish and takes the opposite ink.
    float upper=length(q-float2(0,-.43)), lower=length(q-float2(0,.43));
    float light=max(smoothstep(-.05,.05,q.x),shape(upper-.43))*(1-shape(lower-.43));
    light=lerp(light,0,shape(upper-.15));
    light=lerp(light,1,shape(lower-.15));
    float3 fish=lerp(float3(.24,.045,.11),float3(1,.96,.85),light);
    return overInk(back,lerp(float3(.98,.48,.34),fish,shape(r-.86)),body*life);
}

float4 sealScene(float2 p,float phase,float u,out float light)
{
    float rise=smoothstep(Early.x,Early.y,phase);
    float gather=smoothstep(Early.z,Early.w,phase);
    float shrink=smoothstep(Late.x,Late.y,phase);
    float quiet=1-smoothstep(Late.z,Late.w,phase);
    float2 local=p-float2(GlyphX,GlyphY);
    float left=lerp(min(.86*u,GlyphWidth*.25),GlyphWidth*.5,gather);
    float arc=sin(gather*3.14159);
    float y=(-.83-.48*arc-.22*rise)*u;
    float2 a=float2(local.x-left,local.y-y)/u;
    float2 b=float2(local.x-(GlyphWidth-left),local.y-y)/u;
    float life=rise*(1-smoothstep(.72,1,gather))*Look.z;
    float lean=.24+.34*arc+.09*sin(Time*5)*arc*Look.w;
    float4 art=ofuda(0,a,-lean,life);
    art=ofuda(art,b,lean,life);
    float lock=smoothstep(.67,1,gather);
    float radius=u*lerp(.78,1.19,lock)*lerp(1,.64,shrink);
    float2 ball=(local-float2(GlyphWidth*.5,-1.22*u))/radius;
    art=onmyo(art,turn(ball,(1-lock)*1.3+.55*shrink),lock*quiet*Look.z);
    // Project each paper's passage onto the strokes beneath it. A second
    // wave leaves the seal and reaches both ends as the orb contracts.
    float outward=abs(local.x-GlyphWidth*.5)-shrink*(GlyphWidth*.5+u);
    light=saturate(max(softBand(min(abs(a.x),abs(b.x)),2.4)*life,
        softBand(outward,2.65*u)*lock*quiet*Look.z));
    return art;
}

float4 sakuraPetal(float4 back,float2 q,float angle,float life)
{
    q=turn(q,angle);
    // A single falling petal has a split lip and narrows to a stalk.
    float width=max(.08,.48+.20*q.y);
    float blade=length(float2(q.x/width,q.y/.89))-1;
    float notch=.30-abs(q.x)*1.4-(.89-q.y);
    float fill=shape(max(blade,notch));
    return overInk(back,lerp(TintColor.rgb,float3(1,.86,.90),saturate(.50+.52*q.y)),life*fill);
}

float4 spiritButterfly(float4 back,float2 q,float flap,float life)
{
    q=turn(q,-.22);
    float2 side=float2(abs(q.x)/flap,q.y);
    // Long pointed forewings and round lower wings flank a dark body.
    float2 top=turn(side-float2(.62,-.34),.73);
    float fore=length(top/float2(.82,max(.12,.40-.22*top.x)))-1;
    float2 bottom=turn(side-float2(.45,.34),-.65);
    float hind=length(bottom/float2(.55,.34))-1;
    float body=length(q/float2(.12,.60))-1;
    float wing=min(fore,hind);
    float spot=shape(length((side-float2(.82,-.48))/float2(.18,.15))-1);
    float3 violet=lerp(float3(.45,.20,.57),TintColor.rgb,.20);
    float3 color=lerp(float3(1,.85,.96),lerp(violet,TintColor.rgb,saturate(.25-side.y)),shape(wing+.29));
    color=lerp(color,float3(1,.96,.87),spot);
    color=lerp(color,float3(.31,.12,.36),shape(body));
    return overInk(back,color,shape(min(wing,body))*life);
}

float4 butterflyScene(float2 p,float phase,float u,out float light)
{
    float fall=smoothstep(Early.x,Early.z,phase);
    float petals=smoothstep(Early.x,Early.y,phase)*(1-smoothstep(Early.z,Early.w,phase));
    float2 local=p-float2(GlyphX,GlyphY);
    float4 art=0;
    [unroll] for(int i=0;i<3;i++)
    {
        float drift=sin(4*fall+i*2.1);
        float2 center=float2((.17+.29*i)*GlyphWidth+drift*.85*u,
            u*(-1.94+.28*i+1.46*fall));
        art=sakuraPetal(art,(local-center)/(.77*u),drift*.70,petals*Look.z);
    }
    float flight=smoothstep(Early.z,Late.x,phase);
    float perch=smoothstep(Late.x,Late.y,phase);
    float life=smoothstep(Early.y,Early.z,phase)*(1-smoothstep(Late.z,Late.w,phase));
    float x=lerp(min(1.25*u,GlyphWidth*.25),GlyphWidth-min(1.25*u,GlyphWidth*.25),flight);
    float y=u*(-.88-.55*sin(flight*3.14159)+.22*sin(flight*12.57));
    float flap=lerp(.88+.18*cos(flight*31.42*Look.w),.72,perch);
    art=spiritButterfly(art,(local-float2(x,y))/u,flap,life*Look.z);
    float wake=(local.x-x)/u;
    light=saturate(life*Look.z*softBand(wake,lerp(3.1,1.5,step(0,wake)))*(1-.65*perch));
    return art;
}

float4 paperSequence(float2 p,float phase)
{
    float light;
    // Size by actual glyph height, capped to fit the reserved header.
    float u=max(1,min(.64*GlyphHeight*Look.y,.38*GlyphY));
    float4 art;
    if(TintColor.w<6.5) art=butterflyScene(p,phase,u,light);
    else art=sealScene(p,phase,u,light);
    float3 paper=lerp(Ink.rgb,float3(1,.975,.93),.70);
    // A coloured wake frames the bright contact point. Both are restricted
    // to the mask, so counters remain open on the smaller characters.
    float3 wake=lerp(TintColor.rgb,float3(1,.90,.93),.18);
    float3 stroke=lerp(paper,wake,smoothstep(.03,.47,light));
    stroke=lerp(stroke,float3(1,1,.96),smoothstep(.53,.94,light));
    float strength=lerp(.72,1,Ink.w);
    float mask=coverage(p);
    // Reserve a narrow dark gap where a prop brushes antialiased strokes.
    art*=1-smoothstep(.02,.40,mask);
    float4 result=overInk(art,stroke,mask*lerp(strength,1,light));
    return float4(result.rgb/max(result.a,.00001),result.a);
}

float4 sequence(float2 p, float phase)
{
    float2 field=(p-float2(GlyphX,GlyphY))/float2(max(GlyphWidth,1),max(GlyphHeight,1));
    float mask=coverage(p);
    float3 ink=Ink.rgb;
    float3 fx=TintColor.rgb;
    float amp=Look.z;
    float timer=Time*Look.w;
    float active=smoothstep(Early.x,Early.y,phase)*(1-smoothstep(Late.x,Late.y,phase));
    float emerge=smoothstep(Late.z,Late.w,phase);
    float passMix=smoothstep(Early.z,Early.w,phase);
    float area=smoothstep(-.22,.03,field.x)*(1-smoothstep(.97,1.21,field.x))*
        smoothstep(-.72,-.30,field.y)*(1-smoothstep(1.05,1.45,field.y));
    float ornament=0;
    if(TintColor.w<1.5)
    {
        float beam=lerp(-.20,1.21,smoothstep(Early.y,Early.w,phase));
        float edge=(field.x-beam)*GlyphWidth+field.y*3-1.5;
        float core=exp(-abs(edge)/max(.6,Look.y)) * active;
        float trace=exp(-abs(edge)/max(3.5,4*Look.y)) * active;
        float charge=softBand(field.x+.15,.11)*smoothstep(Early.x,Early.y,phase)*(1-smoothstep(Early.y,Early.z,phase));
        float echo=softBand(field.y-.58,.25)*passMix*(1-smoothstep(Early.w,Late.x,phase))*trace;
        ornament=saturate((core*.92+trace*.33+charge*.36+echo*.42)*amp)*area;
        ink=lerp(ink,lerp(fx,float3(1,1,1),saturate(core)),saturate((core+trace*.5)*amp));
        float after=smoothstep(Late.y,Late.z,phase)*(1-emerge)*.20*amp;
        ink=lerp(ink,fx,saturate(after));
    }
    else if(TintColor.w<2.5)
    {
        float n=turbulence(float2(p.x*.32,p.y*.23)+float2(timer*.41,-timer*.56));
        float burn=lerp(-.35,1.32,passMix);
        float edge=field.y+(.5-n)*.48-burn;
        float visible=phase>=Late.z ? emerge : smoothstep(-.085,.07,edge);
        float heat=softBand(edge,.22*Look.y)*active;
        float flames=heat*smoothstep(.30,.84,n)*smoothstep(-.58,-.12,field.y);
        float ember=softBand(edge+.12,.23)*smoothstep(.53,.81,noise2(p*.67+timer*.85));
        ornament=saturate((flames*.71+ember*.42)*amp*active)*area;
        if(phase>=Late.y && phase<Late.z) { mask=0; ornament=0; }
        mask*=visible;
        ink=lerp(ink,lerp(fx,float3(1,.90,.54),heat),saturate(heat*amp));
        fx=lerp(fx,float3(1,.72,.19),saturate(heat*amp));
    }
    else if(TintColor.w<3.5)
    {
        float water=-.29+passMix*1.58;
        float wave=sin(field.x*13+timer*2.6)*.08+sin(field.x*23-timer*1.6)*.04;
        float lineY=water+wave*Look.y;
        float topOut=1-smoothstep(lineY-.045,lineY+.10,field.y);
        float reveal=topOut*smoothstep(Early.y,Early.z,phase);
        float dissolve=smoothstep(Late.x,Late.y,phase);
        mask*=reveal*(1-dissolve);
        float stretch=softBand(field.y-lineY,.33*Look.y);
        float ripple=0.5+0.5*sin((field.y-lineY)*17-field.x*9+timer*3);
        float pool=saturate((stretch*.53+softBand(field.y-lineY,.09)*.33+ripple*stretch*.28)*amp);
        float forming=softBand(field.y-1.02,.25*Look.y)*smoothstep(Early.x,Early.y,phase)*.48;
        ornament=max(pool*smoothstep(Early.y,Early.z,phase),forming)*active*area;
        ink=lerp(ink,lerp(ink,fx,.55),stretch*(1-dissolve));
    }
    else if(TintColor.w<4.5)
    {
        float lead=lerp(-.24,1.30,passMix);
        float2 star=float2((field.x-lead)*GlyphWidth,(field.y-(.84-.65*lead))*GlyphHeight);
        float longTail=max(0,-star.x);
        float travel=(1-smoothstep(Early.w,Late.x,phase))*smoothstep(Early.x,Early.z,phase);
        float head=exp(-length(star/float2(2.3,1.4))/Look.y)*travel;
        float trail=exp(-abs(star.y-longTail*.18)/max(1.0,1.9*Look.y))*
            exp(-longTail/max(7.0,17*Look.y))*step(star.x,0)*travel;
        float seed=hash21(floor(p/max(1.0,GlyphHeight*.14)));
        float twinkle=smoothstep(.85,.99,seed)*(.55+.45*cos(timer*5+seed*28));
        ornament=saturate((head*1.42+trail*.65+trail*twinkle*.35)*amp)*area;
        float reveal=1-smoothstep(lead-.13,lead-.015,field.x);
        float rest=smoothstep(Late.z,Late.w,phase);
        mask*=max(reveal*(1-smoothstep(Late.x,Late.y,phase)),rest);
        ink=lerp(ink,float3(1,.98,.97),saturate((head+trail*.42)*amp));
    }
    else if(TintColor.w<5.5)
    {
        // The seam opens from the middle, then both lips close together.
        float open=passMix*(1-smoothstep(Late.x,Late.y,phase));
        float slit=abs(field.y-.49-.10*sin(field.x*7+timer*1.8));
        float lip=open*.62*Look.y+.025;
        float bracket=smoothstep(-.14,.08,field.x)*(1-smoothstep(.9,1.13,field.x));
        float energy=softBand(slit-lip,.095)*active;
        float eyes=softBand(frac(field.x*3.6+.1)-.5,.17)*softBand(slit-lip*.66,.075);
        ornament=saturate((energy*.8+eyes*.34*active)*amp)*bracket*area;
        mask*=max((1-smoothstep(lip-.065,lip+.04,slit))*smoothstep(Early.y,Early.z,phase),emerge);
        ink=lerp(ink,fx,saturate(energy*.38));
    }
    else if(TintColor.w<6.5)
    {
        float petalLife=smoothstep(Early.x,Early.y,phase)*(1-smoothstep(Early.y,Early.z,phase));
        float2 petal=(field-float2(.20+passMix*.19,-.25+(phase-Early.x)*4))*float2(GlyphWidth,GlyphHeight);
        float pet=1-smoothstep(.4,2.15*Look.y,abs(petal.x-petal.y*.65)+abs(petal.y)*.88);
        float butterflyLife=smoothstep(Early.z,Early.w,phase)*(1-smoothstep(Late.x,Late.y,phase));
        float2 b=(field-float2(.53,.05-passMix*.25))*float2(GlyphWidth,GlyphHeight);
        float flap=lerp(1.15,2.4,.5+.5*cos(timer*11));
        float wings=1-smoothstep(.45,1.6*Look.y,length(float2(abs(b.x)-flap,b.y+.3)*float2(.75,1.15)));
        float sparks=smoothstep(.89,.98,hash21(floor(p*.63)))*softBand(field.y+.08,.28)*butterflyLife;
        ornament=saturate((pet*petalLife*.84+wings*butterflyLife+sparks*.44)*amp)*area;
        mask*=max(smoothstep(Early.z,Early.w,phase)*(1-smoothstep(Late.x,Late.y,phase)),emerge);
    }
    else
    {
        float gathers=smoothstep(Early.x,Early.y,phase);
        float bar=smoothstep(Early.y,Early.w,phase);
        float2 c=float2((field.x-.5)*GlyphWidth, (field.y-.52)*GlyphHeight);
        float sweep=min(abs(field.x-bar),abs(field.x-(1-bar)));
        float paper=softBand(sweep,.061*Look.y)*smoothstep(-.42,-.26,field.y)*(1-smoothstep(.9,1.20,field.y));
        float seal=softBand(abs(c.x*.55)+abs(c.y)-GlyphHeight*.59*Look.y,1.6);
        float lockFade=1-smoothstep(Late.x,Late.y,phase);
        ornament=saturate((paper*.7*gathers+seal*.68*passMix)*amp*lockFade)*area;
        mask*=max(passMix*lockFade,emerge);
        ink=lerp(ink,lerp(fx,float3(1,.96,.76),passMix),saturate((paper+seal)*active*.45));
    }
    float alpha=mask+ornament*(1-mask);
    if(alpha<1.0/255.0) return 0;
    return float4((ink*mask+fx*ornament*(1-mask))/alpha,alpha);
}

float4 mainPS(float4 position:SV_POSITION,float4 tint:COLOR0,float2 uv:TEXCOORD0):COLOR0
{
    if (GlyphWidth<=0 || GlyphHeight<=0) { return float4(0,0,0,0); }
    float2 p=uv*float2(Width,Height);
    float phase=frac(Time/Look.x);
    if(Ink.w>0 && TintColor.w>5.5) { return paperSequence(p,phase)*tint; }
    if(TintColor.w>0.5) { return sequence(p,phase)*tint; }
    // Deliberately return exact zero during the blank interval: no surviving halo.
    if (Ink.w==0 && phase>=Late.y && phase<Late.z) { return float4(0,0,0,0); }
    float2 center=float2(GlyphX+GlyphWidth*0.5,GlyphY+GlyphHeight*0.5);
    float px=max(GlyphHeight/14.0,0.5);
    float radius=(length(float2(GlyphWidth,GlyphHeight)*0.5)+GlyphHeight*0.21)*Look.y;
    float2 q=p-center;
    float distance=length(q);
    float appearance=smoothstep(Early.x,Early.y,phase);
    float effectLife=appearance*(1-smoothstep(Late.x,Late.y,phase));
    float consume=smoothstep(Early.z,Early.w,phase);
    float2 field=q/max(radius,1);
    float churn=Time*Look.w;
    float frontNoise=(turbulence(field*7.0+float2(churn*0.13,-churn*0.24))-0.5)*1.3*px*sin(consume*3.14159)*Look.w;
    float occult=1-smoothstep(radius*consume-0.65*px,radius*consume+0.65*px,distance+frontNoise);
    occult*=step(Early.z,phase);
    if (phase>=Early.w) { occult=1.0; }
    float reappear=smoothstep(Late.z,Late.w,phase);
    float visibleLife=phase<Late.z ? (1-occult) : reappear;

    float mask=coverage(p);
    float visible=mask*visibleLife;
    // Original entity name: #FF6464. Heating is local to the consuming frontier.
    float3 ink=Ink.rgb;
    float contact=softBand(distance+frontNoise-radius*consume,1.15*px)*mask*step(Early.z,phase)*(1-step(Early.w,phase));
    ink=lerp(ink,float3(1.0,0.73,0.64)*TintColor.rgb,contact*0.48);
    if(Ink.w>0)
    {
        // White-hot face, cool carmine underprint. Occultation consumes only
        // the former, leaving the original antialiased glyph silhouette.
        float3 hotFace=lerp(ink,float3(1,.91,.81),effectLife*.92);
        float3 carmine=lerp(float3(.77,.36,.43),Ink.rgb,.12);
        ink=lerp(carmine,hotFace,visibleLife);
        visible=mask*lerp(.60+.40*Ink.w,1,visibleLife);
    }

    // This is a true circle in pixel coordinates, not an ellipse fitted to the word.
    float edge=distance-radius;
    float outside=max(edge,0.0);
    float outward=smoothstep(-0.55*px,0.9*px,edge);
    float large=turbulence(field*3.2+float2(churn*0.10,-churn*0.07));
    float2 advected=field*(9.0+large*2.4)+float2(churn*0.18,-churn*0.27);
    float folds=turbulence(advected+float2(large*1.8,large*-1.4));
    float fine=noise2(field*31.0+float2(-churn*0.42,churn*0.63));
    float upperLeft=pow(saturate(dot(normalize(q+0.001),normalize(float2(-0.55,-0.84)))*0.5+0.5),1.7);
    float asymmetry=0.45+0.85*upperLeft+large*0.32;

    // Bright inner photosphere, turbulent plasma folds, and deep red scattered light.
    float hot=exp(-abs(edge)/(0.40*px))*(0.78+upperLeft*0.62+fine*0.18);
    float dense=exp(-outside/(1.5*px+large*2.4*px))*(0.28+folds*0.72)*outward;
    float height=(3.4+large*4.8+folds*2.3)*px;
    float loops=pow(saturate(1.0-abs(folds-0.55)*6.0),2.0);
    float prominences=loops*pow(saturate(1.0-outside/height),1.5)*outward*smoothstep(0.38,0.65,large);
    float redHaze=exp(-outside/(4.6*px))*(0.22+0.78*large)*outward;
    float3 energy=float3(1.0,0.055,0.018)*redHaze*0.42*asymmetry
        +float3(1.0,0.20,0.035)*dense*1.35*asymmetry
        +float3(1.0,0.40,0.095)*prominences*1.75
        +float3(1.0,0.66,0.36)*hot*3.5;
    float3 light=(1.0-exp(-energy*1.65*Look.z))*TintColor.rgb;
    light*=1-smoothstep(radius+8.0*px,radius+12.0*px,distance);
    float lightAlpha=max(light.r,max(light.g,light.b))*effectLife;
    float disk=1-smoothstep(radius-0.65*px,radius+0.15*px,distance);
    float alpha=disk*effectLife*0.98;
    float3 rgb=float3(0.023,0.002,0.005)*(0.82+large*0.18)*alpha;
    rgb=light*effectLife+rgb*(1-lightAlpha);
    alpha=lightAlpha+alpha*(1-lightAlpha);
    rgb=ink*visible+rgb*(1-visible);
    alpha=visible+alpha*(1-visible);

    float envelope=smoothstep(px,3*px,p.x)*(1-smoothstep(Width-3*px,Width-px,p.x))
        *smoothstep(px,3*px,p.y)*(1-smoothstep(Height-3*px,Height-px,p.y));
    alpha*=envelope; rgb*=envelope;
    if (alpha<1.0/255.0) { return float4(0,0,0,0); }
    return float4(saturate(rgb/alpha),alpha)*tint;
}
technique AphelionName { pass Pass1 { PixelShader=compile ps_4_0 mainPS(); } }
