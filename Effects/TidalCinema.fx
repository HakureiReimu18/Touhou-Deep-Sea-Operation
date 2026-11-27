#define EOS_SHARED_ONLY
#include "OrbitalCinema.fx"

// Tidal Lens: three physical jaws close around a suspended caustic.
// Local +Z points toward Europa. Distances here describe the cinematic miniature.
float tidalClose(float t) { return .48*smoothstep(2.65,5.20,t) + .52*smoothstep(5.68,7.04,t); }
float2 tidalFold(float2 q)
{
    float sector = 2.0943951;
    float a = floor(atan2(q.y, q.x) / sector + .5) * sector;
    return rotate2(q, -a);
}
float2 tidalPart(float3 p, float closed)
{
    // The fixed bearing sits behind three moving, offset crescent vanes.
    float r = length(p.xy);
    float2 bearing = float2(length(float2(r - 2.64, p.z - .31)) - .085, 2);
    float2 brace = tidalFold(p.xy);
    float rail = sdBox(float3(brace - float2(2.10-.42*closed, .02), p.z - .25), float3(.56+.42*closed, .105, .16)) - .045;
    float2 result = nearer(bearing, float2(rail, 2));
    // Layered armour shoes, recessed service rail and radiator combs give the ring depth in profile.
    float around=atan2(p.y,p.x);
    float tile=frac(around*3.8197186+.5);
    float chamfer=abs(r-2.78)+.46*abs(p.z-.61)-.168;
    float shoe=max(max(abs(p.z-.61)-.19,chamfer),(.036-min(tile,1-tile))*.60);
    result=nearer(result,float2(shoe,4));
    float frameR=length(float2(r-2.61,p.z-.92))-.048;
    result=nearer(result,float2(frameR,2));
    float2 local=tidalFold(p.xy);
    float banks=sdBox(float3(local-float2(2.54,-.24),p.z-.62),float3(.21,.28,.62))-.035;
    result=nearer(result,float2(banks,4));
    float fin=max(sdBox(float3(local-float2(2.64,-.44),p.z-.71),float3(.27,.22,.43)),
        abs(frac((p.z-.71)*7+.5)-.5)/7-.026);
    result=nearer(result,float2(fin,2));
    float3 blade = p;
    blade.xy = tidalFold(rotate2(blade.xy, -.52 * closed));
    blade.xy -= float2(2.10 - 1.19 * closed, 0);
    blade.xy = rotate2(blade.xy, .34 + .78 * closed);
    // Difference of two swept discs gives each jaw a hook and a broad machined shoulder.
    float outer = length((blade.xy - float2(-.34, .08)) * float2(.65, 1.0)) - .84;
    float inner = .76 - length((blade.xy - float2(-.82, .46)) * float2(.88, 1.0));
    float profile = max(max(outer, inner), -blade.x - 1.56);
    float edge = max(profile, abs(blade.z) - .21);
    float bevel = (profile + abs(blade.z) - .19) * .7071;
    result = nearer(result, float2(max(edge, bevel), 1));
    float hub = length(float2(length(blade.xy - float2(.36, -.06)) - .195, blade.z + .215)) - .065;
    return nearer(result, float2(hub, 3));
}
float3 tidalSurface(float3 p, float3 normal, float3 ray, float id, float closed)
{
    float2 b = tidalFold(rotate2(p.xy, -.52 * closed)) - float2(2.10 - 1.19 * closed,0);
    b = rotate2(b, .34 + .78 * closed);
    float3 sun = normalize(float3(-.45, .68, -.60));
    float diffuse = saturate(dot(normal, sun));
    float3 halfDir = normalize(sun - ray);
    float fresnel = pow(1.0 - saturate(dot(normal, -ray)), 3.0);
    float radius = length(p.xy);
    float noise = noise3(float3(b * float2(68, 130),p.z * 15));
    float panels = abs(frac((b.x + .16 * b.y) * 3.2 + .12) - .5);
    float seam = (1.0-smoothstep(.008,.034,panels)) * smoothstep(.08,.18,abs(b.y)) * saturate(-normal.z);
    float inlay = abs(length((b-float2(-.34,.08))*float2(.65,1)) - .695);
    float3 paint = float3(.042,.085,.10) * (.93 + .14 * noise);
    paint = lerp(paint, float3(.43,.236,.085), id > 1.5 && id < 3.5 ? .90 : .07);
    float3 col = paint * (.13 + 1.18 * diffuse) * (1.0 - seam*.8);
    col += float3(.70,.80,.78) * pow(saturate(dot(normal,halfDir)), 26) * (.4 + noise*.4);
    col += float3(.11,.22,.25) * fresnel;
    if(id < 1.5)
    {
        float engraved = exp(-inlay * 82) * saturate(-normal.z);
        col += float3(.92,.55,.21) * engraved * (.24+.7*closed);
        // Unequal bands and dark engraved registration marks survive the close-up.
        float teeth = smoothstep(.50,.56,frac((b.x + .11*b.y)*14)) * (1-smoothstep(.76,.82,frac((b.x+.11*b.y)*14)));
        col += float3(.45,.68,.61) * teeth * (1-smoothstep(.016,.025,abs(b.y+.41))) * saturate(-normal.z);
    }
    if(id > 2.5) col += float3(.08,.42,.36) * (.35+closed);
    if(id > 3.5)
    {
        float a=atan2(p.y,p.x), s=frac(a*3.8197186+.5);
        float lamp=exp(-abs(radius-2.77)*95)*step(.14,s)*step(s,.68)*saturate(-normal.z);
        float vent=step(.72,s)*(.45+.55*cos(1800*a));
        col=col*.27*(1-.54*vent)+float3(.36,.70,.61)*lamp*(.35+closed);
    }
    return col;
}
float3 tidalSky(float2 q, float t)
{
    float3 dir = normalize(float3(q.x-.2, q.y+.14, 1.5));
    float3 col = starfield(dir)*1.7;
    // A broad, fractured limb and a small distant Jovian disc bracket the dark machinery.
    float2 disk = q - float2(-.92 - t*.012, -2.55 - t*.011);
    float radius = 2.28;
    float limb = length(disk) - radius;
    col += float3(.019,.084,.104)*exp(-abs(limb)*110);
    if(limb < 0)
    {
        float2 nxy = disk/radius;
        float3 n = float3(nxy,sqrt(saturate(1-dot(nxy,nxy))));
        float crater = grain(n*19 + 6.1);
        float cracks = europaIce(n*1.4).x;
        float3 crust = lerp(float3(.16,.195,.208),float3(.64,.73,.73), crater);
        crust *= 1.0-.56*(1-smoothstep(.008,.035,cracks));
        float sun = saturate(dot(n,normalize(float3(-.87,.42,.04))));
        col = crust*(.024 + sun*.78) + float3(.025,.070,.084)*exp(-abs(limb)*58);
    }
    float2 j = (q-float2(1.17-.011*t,.56+.004*t))/.158;
    if(dot(j,j)<1)
    {
        float3 n=float3(j,sqrt(saturate(1-dot(j,j))));
        float bands=noise3(n*float3(3,28,6) + noise3(n*9)*.85);
        col=lerp(float3(.17,.11,.073),float3(.50,.34,.22),bands)*
            (.04+.76*saturate(dot(n,normalize(float3(-.82,.50,.24)))));
    }
    return col;
}
float3 tidalOrbit(float2 uv, float t)
{
    float2 q=(uv-.5)*float2(2*Aspect,-2);
    float close=tidalClose(t), approach=smoothstep(6.9,9.40,t);
    float establish=smoothstep(.65,3.25,t);
    float angle=lerp(-.94,-.42,establish)+.34*close;
    float dist=9.8-establish*1.15-close*.54-approach*4.6;
    // The cut-in tracks one moving shoe from underneath; the cut back reveals the whole closing iris.
    float3 aim=float3(0,0,0);
    angle=lerp(-1.22,-.63,establish)+.55*close;
    if(t>=3.10 && t<5.30)
    {
        float track=smoothstep(3.10,5.30,t);
        angle=lerp(.88,.53,track);
        dist=lerp(4.50,4.04,track);
        aim=float3(1.41-.18*track,.22,-.1);
    }
    if(t>=5.30) dist=8.8-.75*close-5.2*approach;
    float3 ro=aim+normalize(float3(sin(angle),lerp(.56,.13,close),-cos(angle)))*dist;
    float3 forward=normalize(aim-ro);
    float3 right=normalize(cross(float3(0,1,0),forward));
    float3 up=cross(forward,right);
    float2 frame=rotate2(q, -.19+.095*close) + float2(lerp(.20,0,establish),-.04);
    float3 rd=normalize(forward*2.0+right*frame.x+up*frame.y);
    float3 col=tidalSky(q,t);
    float2 interval=sphereHit(ro,rd,float3(0,0,0),3.45);
    float hit=1e4, id=0;
    if(interval.x>0)
    {
        float depth=interval.x;
        [loop] for(int i=0;i<70;i++)
        {
            float2 part=tidalPart(ro+rd*depth,close);
            if(part.x<.0035) {hit=depth; id=part.y; break;}
            depth+=max(.0035,part.x*.80);
            if(depth>interval.y) break;
        }
        if(id>0)
        {
            float3 p=ro+rd*hit;
            float2 e=float2(.005,0);
            float3 n=normalize(float3(tidalPart(p+e.xyy,close).x-tidalPart(p-e.xyy,close).x,
                tidalPart(p+e.yxy,close).x-tidalPart(p-e.yxy,close).x,
                tidalPart(p+e.yyx,close).x-tidalPart(p-e.yyx,close).x));
            col=tidalSurface(p,n,rd,id,close);
        }
    }
    // Thin lens seen through the open aperture; the furnace behind it is occulted by each jaw.
    float plane=(-.35-ro.z)/rd.z;
    if(plane>0 && plane<hit+.015)
    {
        float2 disc=(ro+rd*plane).xy;
        float r=length(disc), a=atan2(disc.y,disc.x);
        float lens=lerp(1.23,.042,close)+.047*sin(a*3-t*.6)*(1-close);
        float band=abs(r-lens);
        float lit=smoothstep(.75,3,t);
        float spiral=noise3(float3(rotate2(disc,t*.17)*4,t*.13));
        float hot= .58+.42*cos(a-1.65);
        float3 cyan=float3(.14,.86,.84), copper=float3(1.7,.79,.25);
        float3 light=lerp(cyan,copper,smoothstep(-.0,.88,cos(a-.4)));
        col=lerp(col,col*.32+float3(.002,.006,.009),lit*(1-smoothstep(.65*lens,lens,r)));
        float filaments=exp(-abs(band-(.023+.034*spiral)) * 115) * (.35+spiral);
        col+=light*lit*(exp(-band*130)*1.4 + filaments*.44 + exp(-band*12)*.16)*(.28+hot);
        float wisps=abs(r-lens-(.07+.25*(1-close))*sin(2*a-t*.55+r*4.5)*(.35+.65*spiral));
        col+=cyan*exp(-wisps*43)*lit*.11;
        float ignition=smoothstep(5.8,7.06,t)*(1-smoothstep(8.02,8.55,t));
        float streaks=sin(a*3-log(max(r,.018))*3.6-t*2.2+spiral*.73);
        float fire=exp(-abs(streaks)*8)*exp(-r*2.8)*smoothstep(4.8,6.45,t);
        col+=lerp(copper,cyan,saturate(r))*fire*.45*(1-smoothstep(7.48,8.10,t));
        col+=float3(4.4,2.4,1.0)*exp(-r*r/.023)*ignition;
        col+=float3(1.4,.98,.55)*exp(-abs(disc.y+.24*disc.x)*64-abs(disc.x)*2.2)*ignition;
    }
    col *= 1-.18*saturate(dot(q,q)*.36);
    float dither = hash21(floor(uv * float2(ScreenWidth, ScreenHeight) * .5));
    return saturate(filmic(col*.86) + (dither-.5)/255.0);
}
float3 tidalWater(float2 uv, float age, float radius)
{
    float2 center=float2(CenterX,CenterY);
    float2 metric=float2(Aspect,1);
    float2 p=(uv-center)*metric/max(radius,.001);
    float r=length(p), a=atan2(p.y,p.x+.000001);
    float2 radial=p/max(.001,r);
    float t=age-12, pull=smoothstep(8.6,11.90,age);
    float recoil=exp(-max(t,0)*1.72);
    float life=1-smoothstep(1.15,5.0,t);
    if (life<=0 || r>2.6 || age<8.45) return sceneAt(uv);
    float turbulence=noise3(float3(p*4.8,age*.36));
    float front=.045+.99*(1-exp(-max(t,0)*2.2));
    float scallop=.08*sin(a*3+.9)+.055*cos(a*5.0-.7)+.17*(turbulence-.5);
    float wave=r-front*(1+scallop);
    float compression=exp(-r*r*6)*pull*(1-smoothstep(-.01,.16,t));
    float rim=exp(-wave*wave/.0075)*step(0,t)*recoil;
    float2 sideways=float2(-radial.y,radial.x);
    float2 bend=radial*(compression*.23*r + rim*.18*wave/(.055+abs(wave))) +
        sideways*(.07*sin(3*a+1.3)*rim+.047*compression);
    float2 sampleUv=uv + bend*radius/metric;
    float3 col=sceneAt(sampleUv);
    float3 teal=float3(.20,.71,.63), gold=float3(1.0,.69,.32);
    float ringR=lerp(.39,.043,pull);
    float edge=r-ringR*(1+.08*sin(3*a+age*.22));
    float caustic=exp(-abs(edge)*115)*smoothstep(8.45,9.8,age)*(1-smoothstep(-.01,.18,t));
    col*=1-.45*compression*(1-smoothstep(.04,.12,r));
    col+=teal*(caustic*.68+rim*(.19+.66*turbulence));
    float filament=exp(-abs(wave-.09*(turbulence-.5))*85);
    col+=lerp(teal,gold,.23)*filament*smoothstep(.03,.14,t)*(1-smoothstep(.38,1.16,t))*(.34+.5*turbulence);
    float seed=smoothstep(9.15,10.6,age)*(1-smoothstep(-.001,.115,t));
    col+=gold*exp(-r*r/.0028)*seed + teal*exp(-abs(p.y+.18*p.x)*73-abs(p.x)*10)*seed*.43;
    float glint=exp(-abs(p.y+.18*p.x)*125-abs(p.x)*7)*exp(-max(0,t)*5)*step(0,t);
    col+=gold*glint*.9;
    return col;
}
float4 tidalFrame(float4 position:SV_POSITION, float4 tint:COLOR0, float2 uv:TEXCOORD0):COLOR0
{
    float4 world = tex2D(SceneSampler,saturate(uv));
    float3 col=tidalWater(uv,Age,Intensity);
    if(Cinematic>2.5 && Age>=.68 && Age<9.60)
    {
        // The aperture itself reveals the live target. Its opaque rim travels across
        // the image; the steel and the submarine never occupy the same surface.
        float2 center=lerp(float2(.5,.5),float2(CenterX,CenterY),smoothstep(8.12,9.48,Age));
        float2 p=(uv-center)*float2(Aspect,1);
        float sweep=smoothstep(8.38,9.60,Age)*1.65;
        float edge=length(p)*(1+.045*sin(atan2(p.y,p.x+.000001)*3+.4))-sweep;
        if(Age < 8.38 || edge>-.014)
        {
            float3 machine=tidalOrbit(uv,Age);
            if(Age>=8.38)
            {
                machine=lerp(col,machine,smoothstep(-.013,.003,edge));
                machine+=float3(.46,.77,.61)*exp(-abs(edge)*155)*(1-smoothstep(9.15,9.60,Age));
            }
            col=machine;
        }
    }
    return float4(col,world.a);
}
technique OrbitalCinema
{
    pass Pass1 { PixelShader=compile ps_4_0 tidalFrame(); }
}
