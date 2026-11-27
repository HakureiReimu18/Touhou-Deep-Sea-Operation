// EUROPA / BLACK SPINE -- procedural geometry with a shared mipmapped material atlas.
// Exactly eight scalar uniforms / 32 bytes; keep this interface MGFX8 compatible.
// 0-.75 mark | .75-2.55 retreat | 2.55-3.65 establish | 3.65-5.35 flyby
// 5.35-7.75 sequential induction | 7.75-8.35 broadside discharge
// 8.35-11.4 surface shock | 11.4-14.2 gaze | 14.1-14.95 ice occlusion
// Hard cut at 14.52 behind opaque ice | 14.95-18.1 moving-lance vista
// 18.1-19.05 physical catch-up | 19.05-23.4 full-speed coflight
// 23.4-24 live-world handoff | 24-30 pressure. Authoritative hit at Age=24.
Texture2D SceneTexture;
sampler SceneSampler : register(s0) = sampler_state
{
    Texture = <SceneTexture>;
    AddressU = Clamp;
    AddressV = Clamp;
    MinFilter = Linear;
    MagFilter = Linear;
    MipFilter = None;
};
Texture2D MaterialTexture;
sampler MaterialSampler : register(s1) = sampler_state
{
    Texture = <MaterialTexture>;
    AddressU = Clamp; AddressV = Clamp;
    MinFilter = Linear; MagFilter = Linear; MipFilter = Linear;
};

// Each source occupies its own rectangle. Mirror repeat avoids a hard transition
// between the unrelated edges of a photographic tile; inset each mip's footprint.
float3 materialTile(float2 uv,float lod,float2 corner,float2 span)
{
    float l=clamp(lod,0.0,6.0);
    float2 repeat=1.0-abs(frac(uv*.5)*2.0-1.0);
    float2 border=exp2(ceil(l))*.5/float2(2048,1024);
    return tex2Dlod(MaterialSampler,float4(corner+lerp(border,span-border,repeat),0,l)).rgb;
}
float3 armorPlate(float2 uv,float lod) {return materialTile(uv,lod,float2(0,0),float2(.25,.5));}
float3 iceFace(float2 uv,float lod) {return materialTile(uv,lod,float2(.25,0),float2(.25,.5));}
float3 iceSurface(float2 uv,float lod) {return materialTile(uv,lod,float2(0,.5),float2(.25,.5));}
float3 railContact(float2 uv,float lod) {return materialTile(uv,lod,float2(.25,.5),float2(.25,.5));}
float3 tidalIcePlate(float2 uv,float lod) {return materialTile(uv,lod,float2(.5,0),float2(.5,.5));}
float3 jupiterBands(float2 uv,float lod) {return materialTile(uv,lod,float2(.5,.5),float2(.5,.5));}

float Age = 0.0;
float Aspect = 1.7777778;
float CenterX = 0.5;
float CenterY = 0.5;
float Intensity = 1.0;
float Cinematic = 1.0;
float ScreenWidth = 1920.0;
float ScreenHeight = 1080.0;

static const float PI = 3.14159265359;
static const float3 KEY = float3(-0.43644,0.87287,-0.21822);

float2 rotate2(float2 p, float a)
{
    float s=sin(a), c=cos(a);
    return float2(c*p.x-s*p.y,s*p.x+c*p.y);
}
float hash21(float2 p)
{
    p=frac(p*float2(123.34,456.21));
    p+=dot(p,p+45.32);
    return frac(p.x*p.y);
}
float hash31(float3 p)
{
    p=frac(p*0.1031);
    p+=dot(p,p.yzx+33.33);
    return frac((p.x+p.y)*p.z);
}
float noise3(float3 p)
{
    float3 i=floor(p), f=frac(p);
    f=f*f*(3.0-2.0*f);
    return lerp(lerp(lerp(hash31(i),hash31(i+float3(1,0,0)),f.x),
                     lerp(hash31(i+float3(0,1,0)),hash31(i+float3(1,1,0)),f.x),f.y),
                lerp(lerp(hash31(i+float3(0,0,1)),hash31(i+float3(1,0,1)),f.x),
                     lerp(hash31(i+float3(0,1,1)),hash31(i+1.0),f.x),f.y),f.z);
}
float grain(float3 p)
{
    return noise3(p)*0.62+noise3(p*2.07+19.2)*0.26+noise3(p*4.13)*0.12;
}
float faults(float3 p)
{
    float3 w=float3(noise3(p*.31),noise3(p*.31+17.1),noise3(p*.31-11.6));
    p+=(w-.5)*1.9;
    float a=abs(noise3(p*.71+3.7)-.49)*3.2;
    float b=abs(noise3(p*1.93-9.2)-.51)*3.1+.018;
    return min(a,b);
}
float2 icePlate(float2 p)
{
    // Warped polygonal floes. Noise level sets alone produce closed contour
    // loops that read as drawn squiggles rather than fractured ice.
    p+=(float2(noise3(float3(p*.31,7.2)),noise3(float3(p*.31,19.7)))-.5)*.55;
    float2 cell=floor(p), local=frac(p), nearestCell=cell;
    float first=20.0, second=20.0;
    [unroll] for(int y=-1;y<=1;y++)
    [unroll] for(int x=-1;x<=1;x++)
    {
        float2 offset=float2(x,y), id=cell+offset;
        float2 seed=.17+.66*float2(hash21(id+17.1),hash21(id+83.4));
        float2 delta=offset+seed-local;
        float d=dot(delta,delta);
        if(d<first){second=first;first=d;nearestCell=id;}
        else second=min(second,d);
    }
    return float2(sqrt(second)-sqrt(first),hash21(nearestCell+39.7));
}
float sdBox(float3 p, float3 b)
{
    float3 q=abs(p)-b;
    return length(max(q,0.0))+min(max(q.x,max(q.y,q.z)),0.0);
}
float shardDistance(float3 p,float size)
{
    return max(sdBox(p,float3(size,size*.62,size*.32)),
               dot(abs(p),float3(.57735,.57735,.57735))-size*.65);
}
float sdCylinder(float3 p, float r, float h)
{
    float2 q=float2(length(p.xy)-r,abs(p.z)-h);
    return min(max(q.x,q.y),0.0)+length(max(q,0.0));
}
float sdSegment(float3 p,float3 a,float3 b,float r)
{
    float3 v=b-a;
    return length(p-a-v*saturate(dot(p-a,v)/dot(v,v)))-r;
}
float octagon(float2 p)
{
    p=abs(p);
    return max(max(p.x,p.y),(p.x+p.y)*.70710678);
}
float2 nearer(float2 a,float2 b) { return a.x<b.x?a:b; }
float2 sphereHit(float3 ro,float3 rd,float3 c,float radius)
{
    float3 q=ro-c;
    float b=dot(q,rd), h=b*b-dot(q,q)+radius*radius;
    if(h<0.0) return -1.0;
    h=sqrt(h);
    return float2(-b-h,-b+h);
}
float2 boxHit(float3 ro,float3 rd,float3 b)
{
    float3 inv=(step(0.0,rd)*2.0-1.0)/max(abs(rd),.00001);
    float3 a=(-b-ro)*inv, c=(b-ro)*inv;
    float3 lo=min(a,c), hi=max(a,c);
    return float2(max(lo.x,max(lo.y,lo.z)),min(hi.x,min(hi.y,hi.z)));
}
void camera(float3 origin,float3 target,float bank,float2 p,float focal,
            out float3 ro,out float3 rd)
{
    float3 f=normalize(target-origin);
    float3 r=normalize(cross(f,float3(0,1,0)));
    float3 u=cross(r,f);
    p=rotate2(p,bank);
    ro=origin;
    rd=normalize(f*focal+r*p.x+u*p.y);
}
float2 screenPlane(float2 uv)
{
    return (uv-.5)*float2(max(Aspect,.1),-1.0)*2.0;
}

// The eleven launch stages share an open bore. Fold the cartridge into one
// of its eight machined sectors without evaluating any angular functions.
float2 weapon(float3 p)
{
    float stage=clamp(floor(p.z/4.4+.5),-5.0,5.0);
    float z=p.z-stage*4.4;
    float2 xy=abs(p.xy);
    float radial=length(p.xy);
    float rim=max(max(xy.x,xy.y),(xy.x+xy.y)*.70710678);
    float tangent=min(min(xy.x,xy.y),abs(xy.x-xy.y)*.70710678);
    float3 sector=float3(rim,tangent,z);

    // Continuous dorsal backbone and a forked ventral load path.
    float spine=sdBox(p-float3(0,3.88,-1.0),float3(.76,.40,27.04))-.09;
    float keel=sdBox(float3(xy.x-.98,p.y+3.82,p.z+1.32),float3(.23,.37,26.32))-.09;
    float2 d=float2(min(spine,keel),2);
    float belly=sdBox(float3(p.x,p.y+3.67,z),float3(1.51,.29,1.71))-.12;
    belly=max(belly,(abs(p.x)+abs(z)-2.86)*.707107);
    d=nearer(d,float2(belly,1));
    float drain=sdBox(float3(xy.x-.55,p.y+4.02,z),float3(.14,.12,1.50))-.045;
    d=nearer(d,float2(drain,9));

    // Wide gray castings, nickel flanges and the inner induction winding.
    float ring=max(max(rim-3.25,2.72-rim),abs(z)-.32);
    float flange=max(max(rim-3.48,3.02-rim),abs(z+.32)-.12);
    d=nearer(d,float2(ring-.055,1));
    d=nearer(d,float2(flange-.035,2));
    d=nearer(d,float2(length(float2(radial-1.87,z))-.14,3));
    float hanger=sdBox(sector-float3(2.40,0,0),float3(.44,.13,.14))-.045;
    float jacket=sdBox(sector-float3(2.59,0,0),float3(.205,.21,.215))-.04;
    d=nearer(d,float2(hanger,2));
    d=nearer(d,float2(jacket,9));
    float rail=sdBox(float3(xy.x-2.12,xy.y-2.12,p.z+.35),float3(.16,.16,25.95))-.055;
    d=nearer(d,float2(rail,2));

    // The side armor is a U-section. Its open inspection pocket reveals the
    // recoil cylinders and their bearings, and cuts through the side silhouette.
    float3 side=float3(xy.x-3.48,p.y,z);
    float shell=sdBox(side,float3(.54,1.45,1.65))-.13;
    shell=max(shell,(abs(side.y)+abs(z)-2.71)*.707107);
    float pocket=sdBox(side-float3(.64,0,0),float3(.49,.60,1.14))-.10;
    shell=max(shell,-pocket);
    d=nearer(d,float2(shell,1));
    float3 ram=float3(xy.x-3.90,xy.y-.29,z);
    d=nearer(d,float2(max(length(ram.xy)-.11,abs(z)-1.25),2));
    d=nearer(d,float2(max(length(ram.xy)-.19,abs(abs(z)-.84)-.18),9));
    // Bridge the gap between modules with two diagonals in each quadrant.
    float2 web=float2(abs(rim-3.36),abs(tangent-abs(z)*.80)*.78087);
    float brace=max(max(web.x-.095,web.y-.115),abs(z)-2.25);
    d=nearer(d,float2(brace,2));
    float pipe=max(length(float2(xy.x-3.77,xy.y-1.68))-.105,abs(p.z+.15)-25.40);
    d=nearer(d,float2(pipe,6));

    float3 cooler=float3(xy.x-1.77,p.y-3.65,z);
    d=nearer(d,float2(sdBox(cooler,float3(.59,.28,1.62))-.065,4));
    float finZ=z-clamp(floor(z/.49+.5),-3.0,3.0)*.49;
    d=nearer(d,float2(sdBox(float3(cooler.xy-float2(0,.23),finZ),float3(.63,.20,.070))-.025,2));

    // Behind the last winding a recessed plasma iris sits in its own housing.
    float aft=max(sdCylinder(p-float3(0,0,-28.0),3.58,2.30),1.38-radial);
    d=nearer(d,float2(aft,1));
    d=nearer(d,float2(sdCylinder(p-float3(0,0,-29.85),1.42,.24),5));
    float3 pod=float3(xy-float2(2.45,2.45),p.z+27.7);
    float pods=sdBox(pod,float3(.92,.92,2.64))-.15;
    d=nearer(d,float2(max(pods,(abs(pod.x)+abs(pod.y)-1.63)*.707107),1));

    // A sunken continuous collar carries eight separately extruded muzzle
    // shoes. Front faces step down to a protected, open induction lip.
    float muzzleZ=p.z-26.04;
    float support=max(max(rim-3.53,1.96-rim),abs(muzzleZ+.39)-.42);
    d=nearer(d,float2(support-.065,2));
    // The face of each shoe is ground across the radial direction. Its facets
    // catch the same light at different angles as the camera crosses the bore.
    float faceZ=.66-(rim-3.12)*.245-tangent*.052;
    float shoe=max(max(rim-3.79,2.25-rim),max(-muzzleZ-.68,(muzzleZ-faceZ)*.97));
    shoe=max(shoe,(tangent-.41421356*rim+.085)*.9238795);
    shoe=max(shoe,(rim+muzzleZ-4.17)*.707107);
    shoe=max(shoe,(2.47-rim+muzzleZ-.67)*.707107);
    d=nearer(d,float2(shoe-.026,1));
    float cutback=max(max(rim-2.29,1.97-rim),abs(muzzleZ-.05)-.33);
    d=nearer(d,float2(cutback,9));
    d=nearer(d,float2(length(float2(radial-1.97,p.z-26.55))-.135,3));
    // Individual nickel actuator ends protrude from their graphite shoes.
    float boss=sdCylinder(float3(rim-3.12,tangent-.69,muzzleZ-.644),.128,.073)-.023;
    d=nearer(d,float2(boss,2));

    // Each radiator is three separate banks with two through-gaps. All
    // three share a hinge, perimeter spars and a pair of ventral struts.
    float x=xy.x;
    float wingZ=-19.8+(x-4.0)*.42;
    float3 wing=float3(x-8.0,p.y-.48,p.z-wingZ);
    float bankZ=wing.z-clamp(floor(wing.z/2.74+.5),-1.0,1.0)*2.74;
    float bank=sdBox(float3(wing.xy,bankZ),float3(3.30,.086,1.16))-.045;
    d=nearer(d,float2(bank*.91,7));
    float rootRail=sdSegment(float3(x,p.y,p.z),float3(3.14,.48,-20.15),float3(4.88,.48,-19.54),.29);
    float outer=sdBox(float3(abs(wing.x)-3.29,wing.y,wing.z),float3(.118,.135,4.08))-.045;
    float crossbar=sdBox(float3(wing.xy,abs(wing.z)-4.07),float3(3.30,.135,.12))-.04;
    d=nearer(d,float2(min(rootRail,min(outer,crossbar)*.91),2));
    float strut=sdSegment(float3(x,p.y,abs(p.z+19.85)),float3(3.1,-1.58,3.08),float3(9.6,.40,2.30),.145);
    d=nearer(d,float2(strut,2));
    d=nearer(d,float2(sdSegment(p,float3(-.85,3.9,-25.2),float3(-.85,6.12,-25.75),.13),2));
    d=nearer(d,float2(length(p-float3(-.85,6.12,-25.75))-.21,8));
    d=nearer(d,float2(length(float3(x-11.43,p.y-.58,wing.z+4.0))-.15,8));
    return d;
}

float3 weaponNormal(float3 p,float eps)
{
    float2 e=float2(1,-1)*eps;
    return normalize(e.xyy*weapon(p+e.xyy).x+e.yyx*weapon(p+e.yyx).x+
                     e.yxy*weapon(p+e.yxy).x+e.xxx*weapon(p+e.xxx).x);
}

float stageCharge(float z,float age)
{
    float stage=saturate((z+22.0)/44.0);
    float progress=saturate((age-5.38)/2.13);
    return smoothstep(stage*.82,stage*.82+.16,progress)*smoothstep(5.35,5.48,age);
}

float3 shadeWeapon(float3 p,float3 rd,float mat,float age,float footprint)
{
    float3 n=weaponNormal(p,clamp(footprint*.72,.004,.08));
    float3 v=-rd;
    float ao=.35+.65*saturate(weapon(p+n*.32).x/.32);
    float charge=stageCharge(p.z,age);
    float3 absN=abs(n);
    float2 axes=absN.z>max(absN.x,absN.y)?p.xy:(absN.x>absN.y?p.zy:p.xz);
    float2 uv=axes*.215+float2(.17,.31);
    float pixel=max(.009,footprint*2.6)/max(saturate(dot(n,v)),.25);
    float lod=clamp(log2(max(1.0,512.0*.215*pixel)),0.0,8.0);
    float textureValue;
    float3 texel;
    float3 luma=float3(.299,.587,.114);
    bool bearing=mat>8.5 || (mat>1.5 && mat<2.5 && max(abs(p.x),abs(p.y))<2.42 && abs(n.z)<.55);
    if(bearing)
    {
        // Tool marks run down the guide rails. They wrap around the inner
        // muzzle contact so the sliding direction also follows the ring.
        float2 contactUV=float2(absN.x>absN.y?p.y:p.x,p.z)*float2(.68,.34);
        if(p.z>24.8 && mat>8.5)
            contactUV=float2(length(p.xy)*.68,atan2(p.y,p.x)*(4.0/PI));
        float contactLod=clamp(log2(max(1.0,512.0*.68*pixel)),0.0,8.0);
        texel=railContact(contactUV,contactLod);
        textureValue=dot(texel,luma);
    }
    else
    {
        texel=armorPlate(uv,lod);
        textureValue=dot(texel,luma);
        if(mat<2.5)
        {
            // The pressed seams, scuffs and brushed edges in the source plate
            // alter the reflected highlight as well as the gunmetal's albedo.
            float du=exp2(lod)/512.0;
            float2 slope=float2(dot(armorPlate(uv+float2(du,0),lod),luma)-textureValue,
                                dot(armorPlate(uv+float2(0,du),lod),luma)-textureValue);
            float3 bump=absN.z>max(absN.x,absN.y)?float3(slope,0):
                        (absN.x>absN.y?float3(0,slope.y,slope.x):float3(slope.x,0,slope.y));
            n=normalize(n-(bump-n*dot(n,bump))*1.65);
        }
    }
    float ndv=saturate(dot(n,v));
    float3 reflection=reflect(rd,n);
    float radial=length(p.xy), rim=octagon(p.xy);
    float tangent=min(min(abs(p.x),abs(p.y)),abs(abs(p.x)-abs(p.y))*.70710678);
    float3 base=float3(.111,.127,.143);
    float3 specular=float3(.40,.45,.51);
    float roughness=.37;
    float3 emission=0;
    if(mat<1.5)
    {
        // Two depths of machined relief have different scale and fade out
        // before their edge widths drop below one projected pixel.
        float2 panelUV=axes/float2(2.15,1.44);
        float2 panels=abs(frac(panelUV+.5)-.5);
        float edgeDist=min((.5-panels.x)*2.15,(.5-panels.y)*1.44);
        float relief=(1.0-smoothstep(.023,.056+pixel*.48,edgeDist))*(1.0-smoothstep(.035,.14,pixel));
        float shoulder=(1.0-smoothstep(.0,.031+pixel*.25,abs(edgeDist-.074)))*(1.0-smoothstep(.025,.095,pixel));
        base*=1.0-.24*relief+.045*shoulder;
        if(p.z>25.4)
        {
            // Segmented faceplates sit on a common circular mounting track.
            float seat=1.0-smoothstep(.022,.055+pixel*.35,abs(rim-2.84));
            float indexing=1.0-smoothstep(.017,.052+pixel*.35,abs(tangent-.16));
            float tangentialBand=1.0-smoothstep(.075,.12+pixel*.4,abs(rim-2.57));
            base*=1.0-.42*seat*(1.0-smoothstep(.055,.19,pixel));
            float outerBevel=smoothstep(.085,.43,length(n.xy))*smoothstep(3.20,3.57,rim);
            float edgeWear=outerBevel*smoothstep(.47,.66,textureValue);
            base=lerp(base,float3(.225,.233,.228),edgeWear*.63);
            roughness-=edgeWear*.11;
            emission+=float3(1.18,.068,.012)*indexing*tangentialBand*(.12+.88*charge);
        }
    }
    else if(mat<2.5)
    {
        base=float3(.175,.193,.202); specular=float3(.62,.68,.72); roughness=.28;
        if(p.z>26.70 && abs(n.z)>.7)
        {
            float2 socket=float2(rim-3.12,tangent-.69);
            float radius=max(abs(socket.x),abs(socket.y)*.866+abs(socket.x)*.50);
            float socketLight=smoothstep(.049,.070+pixel*.32,radius);
            base*=lerp(.11,1.0,socketLight);
            specular*=lerp(.18,1.0,socketLight);
        }
    }
    else if(mat<3.5)
    {
        base=float3(.123,.042,.039); specular=float3(.39,.19,.14); roughness=.23;
        float stripe=sin(atan2(p.y,p.x)*16.0+p.z*.55);
        float current=.68+.32*stripe*(1.0-smoothstep(.065,.24,pixel));
        emission=float3(2.45,.035,.058)*charge*current;
        emission+=float3(1.28,.39,.12)*pow(charge,4.0)*pow(saturate(current),6.0);
    }
    else if(mat<4.5)
    {
        base=float3(.069,.087,.088); specular=float3(.26,.30,.30); roughness=.67;
    }
    else if(mat<5.5)
    {
        base=float3(.051,.021,.026); specular=float3(.30,.16,.15); roughness=.30;
        float iris=pow(saturate(sin(atan2(p.y,p.x)*12.0+radial*5.0)),4.0);
        emission=(float3(4.5,.055,.082)*exp(-radial*radial*1.5)+float3(.65,.022,.05)*iris)*charge;
        emission+=float3(7.6,3.25,2.65)*exp(-radial*radial*15.0)*pow(charge,7.0);
    }
    else if(mat<6.5)
    {
        base=float3(.047,.054,.062); specular=float3(.13,.15,.16); roughness=.75;
    }
    else if(mat<7.5)
    {
        float2 tile=p.xz*float2(1.07,.81);
        float2 cell=abs(frac(tile+.5)-.5);
        float panelGap=smoothstep(.424,.475,max(cell.x,cell.y))*(1.0-smoothstep(.08,.34,pixel));
        base=lerp(float3(.095,.174,.212),float3(.045,.058,.060),panelGap);
        specular=float3(.30,.39,.43); roughness=.38;
    }
    else if(mat<8.5)
    {
        base=float3(.25,.127,.047); specular=float3(.42,.24,.12); roughness=.27;
        emission=float3(1.45,.58,.13)*(.26+.74*pow(saturate(sin(age*5.8+p.x)),3.0));
    }
    else
    {
        // Heat-stained copper and brass remain identifiable before ignition.
        base=float3(.235,.147,.087); specular=float3(.60,.37,.22); roughness=.35;
        float facing=saturate(1-abs(n.z));
        base*=lerp(float3(.77,.75,.83),float3(1.05,.98,.89),facing);
    }

    float finish=bearing?clamp(.31+textureValue*1.65,.32,1.62):
                         clamp(.82+(textureValue-.57)*3.65,.18,1.52);
    base*=finish;
    base*=clamp(1.0+(texel-textureValue)*1.5,.78,1.21);
    roughness=clamp(roughness+(.55-textureValue)*.44,.19,.82);
    float key=saturate(dot(n,KEY));
    float planet=saturate(dot(n,float3(.63,-.59,.50)));
    float grazing=pow(1.0-ndv,4.0);
    float hemi=.5+.5*n.y;
    float3 irradiance=lerp(float3(.055,.073,.088),float3(.137,.165,.194),hemi);
    float3 col=base*(irradiance+float3(1.05,1.13,1.19)*key+float3(.18,.18,.15)*planet)*ao;
    // Broad bands of sky and Europa reflected in the casing give the
    // chamfers a consistent edge and a silver highlight at the lower hull.
    float sky=pow(saturate(reflection.y*.5+.5),lerp(9.5,3.8,roughness));
    float limb=exp2(-abs(dot(reflection,float3(.37,.90,-.22))+.09)*lerp(18.0,7.3,roughness));
    float bandDirection=smoothstep(-.44,.66,dot(reflection,float3(-.85,.29,.45)));
    float glint=pow(saturate(dot(n,normalize(KEY+v))),lerp(112.0,10.0,roughness));
    col+=specular*((float3(.102,.158,.217)*sky+float3(.22,.30,.37)*limb*bandDirection)*(.57+.43*grazing)+glint*.72)*ao;
    float hollow=saturate(-dot(n.xy,p.xy/max(radial,.001)));
    col+=float3(.31,.022,.016)*hollow*charge*exp2(-abs(radial-2.2)*1.55);
    return col+emission;
}

float3 starfield(float3 rd)
{
    float2 sky=float2(atan2(rd.x,rd.z),asin(clamp(rd.y,-1.0,1.0)));
    float band=dot(rd,normalize(float3(.38,.83,-.40)));
    float nebula=exp(-band*band*23.0);
    float clouds=grain(rd*9.0+14.3);
    float dust=pow(saturate(noise3(rd*27.0-8.7)*1.5-.25),2.0);
    float3 col=float3(.0003,.00055,.0015);
    col+=lerp(float3(.008,.009,.019),float3(.028,.022,.032),clouds)*nebula*.55;
    col*=1.0-dust*nebula*.78;
    [unroll] for(int k=0;k<3;k++)
    {
        float scale=175.0+float(k)*173.0;
        float2 p=sky*scale, cell=floor(p);
        float2 off=float2(hash21(cell+17.2),hash21(cell+59.7))*.7+.15;
        float2 d=frac(p)-off;
        float pixel=max(fwidth(p.x),fwidth(p.y));
        float size=max(.0012,pixel*pixel*.23);
        // Roughly 74% fewer stars in each layer; the rare bright tail survives.
        float star=exp(-dot(d,d)/size)*step(.979+float(k)*.004,hash21(cell+float(k)*13.0));
        float lum=hash21(cell+float(k)*29.0+108.2);
        float magnitude=.008+.052*pow(lum,5.0)+1.1*pow(lum,60.0);
        col+=star*magnitude*lerp(float3(.45,.64,1),float3(1,.79,.57),hash21(cell+91.1));
    }
    return col;
}
float2 europaIce(float3 n)
{
    // Each linea is a different small circle of the globe. Some double ridges
    // die in the chaos terrain and the younger, continuous ones cross them.
    float w = noise3(n*5.1+13.4)-.5;
    float bend = w*.046 + (noise3(n*15.0-7.3)-.5)*.013;
    float older = abs(dot(n,float3(.631,.459,.625))-.18+bend);
    float young = abs(dot(n,float3(-.337,.883,.328))+.225-bend*.67);
    float pair = abs(dot(n,float3(.861,-.211,.462))+.49+bend*.52);
    float arc = abs(dot(n,float3(.131,.586,.800))+.61-bend*.81);
    float splay = abs(dot(n,float3(.474,.861,-.184))-.12+bend*.8);
    float chaos = smoothstep(.36,.69,grain(n*6.7+21.7));
    older += .028*smoothstep(.31,.78,n.y+chaos*.39);
    arc += .047*smoothstep(.24,.64,n.x+chaos*.6);
    splay += .036*smoothstep(.4,.67,chaos);
    return float2(min(min(older,young),min(pair,min(arc,splay))),chaos);
}

float europaRelief(float3 n)
{
    // Low-angle relief crosses the salt plains, rather than tracing the
    // sphere's latitude-longitude parameterization.
    float major = abs(dot(n,float3(-.337,.883,.328))+.225
                      -(noise3(n*5.1+13.4)-.5)*.03);
    float ridge = exp(-abs(major-.012)*102.0);
    return .41*noise3(n*20.0)+.13*noise3(n*55.0+7.2)+.12*ridge;
}

float3 europaSurfaceSample(float3 n,float3 weights,float lod)
{
    float3 x = iceSurface(n.zy*2.65+float2(.29,.44),lod);
    float3 y = iceSurface(n.xz*2.65+float2(.71,.18),lod);
    float3 z = iceSurface(n.xy*2.65+float2(.04,.57),lod);
    return x*weights.x+y*weights.y+z*weights.z;
}

float3 jupiterClouds(float3 n,float3 rd,float distance)
{
    // Fixed pole and planetographic chart keep cloud lanes attached as the
    // camera recedes. Longitude is periodic through the storm's wrap point.
    float3 p = n;
    p.xy = rotate2(p.xy,-.125);
    p.yz = rotate2(p.yz,.095);
    float lat = asin(clamp(p.y,-1.0,1.0));
    float lon = atan2(p.x,-p.z);
    float delta = lon-.30;
    float2 center = float2(atan2(sin(delta),cos(delta)),lat+.365);
    float2 stormUV = center/float2(.238,.095);
    float oval = length(stormUV);
    float curl = exp(-oval*oval*.65);
    float2 eddy = rotate2(stormUV,2.05*curl);
    float lane = lat + (noise3(p*6.4+9.1)-.5)*.042
                   + (noise3(p*float3(15,25,15)+4.1)-.5)*.019;
    // The south equatorial belt flows around the wake of the Great Red Spot.
    lane += .052*exp(-pow((oval-1.10)/.54,2.0))*eddy.y/max(oval,.28);
    float neb = exp(-pow((lane-.196)/.069,2.0));
    float seb = exp(-pow((lane+.216)/.091,2.0));
    float temperate = exp(-pow((abs(lane)-.45)/.049,2.0))
                    + .58*exp(-pow((abs(lane)-.64)/.055,2.0));
    float weather = noise3(float3(p.x*12.0,lane*84.0,p.z*12.0)+6.8);
    float filaments = noise3(float3(p.x*34.0+weather,lane*175.0,p.z*34.0));
    float band = saturate((neb*.90+seb*.95+temperate*.72)
                        *(.80+.30*weather)+.18*smoothstep(.57,1.22,abs(lat)));
    float3 cream = lerp(float3(.57,.49,.38),float3(.90,.84,.68),weather);
    float3 ochre = lerp(float3(.30,.145,.073),float3(.50,.315,.195),filaments);
    float3 cloud = lerp(cream,ochre,band);
    cloud *= .94+.095*filaments;
    float polarScale=max(.15,sqrt(saturate(1.0-p.y*p.y)));
    float viewScale=max(.12,dot(n,-rd));
    float footprint=distance/(64.0*max(ScreenHeight,180.0)*viewScale);
    float lod=clamp(log2(max(1.0,footprint*163.0/polarScale)),0.0,6.0);
    // Use the authored band map once around the planet. Only the local
    // streamlines curl near the oval, preserving its real irregular filaments.
    float2 uv=float2(.51+lon/(2.0*PI),.50-lat/PI)
             +float2((eddy.x-stormUV.x)*.017*curl,(lane-lat)*.14);
    float3 observed=jupiterBands(uv,lod);
    cloud=lerp(cloud,observed*(float3(.96,.92,.86)+weather*.10),.68);
    float collar = exp(-pow((oval-1.04)/.19,2.0));
    cloud = lerp(cloud,float3(.85,.74,.56),collar*.66);
    float vortex = noise3(float3(eddy*float2(3.4,5.2),7.0));
    float3 red = lerp(float3(.47,.178,.099),float3(.71,.342,.184),vortex);
    cloud = lerp(cloud,red,1.0-smoothstep(.68,1.0,oval));
    float mu = dot(n,KEY);
    float dusk = smoothstep(-.05,.10,mu);
    float limb = 1.0-saturate(dot(n,-rd));
    return cloud*(.017+dusk*(.80*max(mu,0.0)+.085))
         + float3(.030,.024,.018)*pow(limb,4.0)*dusk;
}

float3 planets(float3 ro,float3 rd,float age,out float depth)
{
    depth=900.0;
    float3 col=starfield(rd);
    float3 jc=float3(-180,88,400);
    float2 j=sphereHit(ro,rd,jc,64.0);
    if(j.x>0.0)
    {
        col=jupiterClouds(normalize(ro+rd*j.x-jc),rd,j.x);
        depth=j.x;
    }

    float3 ec=float3(0,-8,170);
    float2 e=sphereHit(ro,rd,ec,26.0);
    if(e.x>0.0 && e.x<depth)
    {
        float3 pos=ro+rd*e.x, n=normalize(pos-ec);
        float3 mapN=n;
        mapN.xz=rotate2(mapN.xz,.34);
        float2 terrain=europaIce(mapN);
        float3 w=pow(abs(mapN),4.0);
        w/=max(w.x+w.y+w.z,.001);
        float facing=max(.10,dot(n,-rd));
        float lod=clamp(log2(max(e.x*190.0/(max(ScreenHeight,180.0)*facing),1.0)),0.0,6.0);
        float3 frost=europaSurfaceSample(mapN,w,lod);
        // The orbital close-up sees the same neutral, fractured ice sheet as
        // the Tidal survey. Keep the local outcrop registered to the sphere.
        float2 plateUV=float2(.47+dot(mapN,float3(.82,.22,-.30))*.58,
                              .44+dot(mapN,float3(-.12,.82,.22))*.64);
        float3 plate=tidalIcePlate(plateUV,lod);
        float mantle=dot(plate,float3(.27,.55,.18));
        plate=lerp(plate,mantle*float3(.96,1.03,1.06),.63);
        float mineral=dot(frost,float3(.24,.68,.08));
        float aa=clamp(e.x/(26.0*max(ScreenHeight,180.0)*facing),.00028,.009);
        float stain=1.0-smoothstep(.011,.045+aa,terrain.x);
        float twin=1.0-smoothstep(.0013,.0048+aa,abs(terrain.x-.0105));
        float cleft=1.0-smoothstep(.0014,.006+aa,terrain.x);
        float3 ice=lerp(lerp(float3(.76,.84,.88)*mineral,frost,.41),plate,.69)*(.89+.23*mineral);
        ice=pow(max(ice,.001),1.8);
        ice*=lerp(float3(1,1,1),float3(.79,.54,.41),stain*(.28+.29*terrain.y));
        ice*=1.0-cleft*.17;
        ice+=float3(.036,.039,.036)*twin;

        float3 tangent=normalize(cross(abs(n.y)<.94?float3(0,1,0):float3(0,0,1),n));
        float3 across=cross(n,tangent);
        float3 tx=tangent, ty=across;
        tx.xz=rotate2(tx.xz,.34); ty.xz=rotate2(ty.xz,.34);
        float walk=max(.0045,aa);
        float base=europaRelief(mapN);
        float gx=europaRelief(normalize(mapN+tx*walk))-base;
        float gy=europaRelief(normalize(mapN+ty*walk))-base;
        float3 normal=normalize(n-1.16*(gx*tangent+gy*across));
        float mu=dot(normal,KEY);
        float sun=max(0.0,mu)*smoothstep(-.025,.09,mu);
        float limb=1.0-saturate(dot(n,-rd));
        float frostGlint=pow(saturate(dot(normal,normalize(KEY-rd))),25.0)*sun;
        col=ice*(float3(.018,.026,.034)+sun*float3(.97,.95,.88))
           +float3(.14,.17,.17)*frostGlint
           +float3(.018,.029,.035)*pow(limb,4.0)*smoothstep(-.10,.48,mu);
        float impact=dot(pos.xy,pos.xy);
        float fire=smoothstep(7.98,8.12,age);
        col+=fire*(float3(5.0,.07,.022)*exp(-impact*.29)
                  +float3(7.0,3.7,2.7)*exp(-impact*3.25));
        depth=e.x;
    }
    return col;
}

// Clipped analytic Gaussian column. Physical axial and ray-depth bounds prevent
// the beam and its corona from being drawn on top of foreground armor or ice.
float3 column(float3 ro,float3 rd,float depth,float z0,float z1,float width,float power)
{
    float lo=0.0, hi=depth;
    if(abs(rd.z)>.0001)
    {
        float a=(z0-ro.z)/rd.z, b=(z1-ro.z)/rd.z;
        lo=max(lo,min(a,b)); hi=min(hi,max(a,b));
    }
    else if(ro.z<z0 || ro.z>z1) return 0.0;
    if(hi<lo) return 0.0;
    float xy=max(dot(rd.xy,rd.xy),.0001);
    float t=clamp(-dot(ro.xy,rd.xy)/xy,lo,hi);
    float r2=dot((ro+rd*t).xy,(ro+rd*t).xy)/(width*width);
    float path=min(2.5,width/sqrt(xy));
    float jacket=exp(-r2*1.8), core=exp(-r2*52.0), corona=exp(-r2*.29);
    return (float3(5.5,.012,.008)*jacket+float3(22,18,15)*core+
            float3(.24,.002,.012)*corona)*power*path;
}
float3 induction(float3 ro,float3 rd,float depth,float age)
{
    float3 col=0.0;
    if(age<5.35 || age>8.35 || abs(rd.z)<.0001) return col;
    [loop] for(int i=0;i<11;i++)
    {
        float z=-22.0+float(i)*4.4;
        float t=(z-ro.z)/rd.z;
        if(t>0.0 && t<depth+.08)
        {
            float2 p=(ro+rd*t).xy;
            float r=length(p), angle=atan2(p.y,p.x);
            float charge=stageCharge(z,age);
            float ring=exp(-pow((r-1.87)/.20,2.0));
            col+=float3(.26,.0003,.012)*ring*charge;
            // Jagged spokes converge on the bore, attached to each real stage.
            float arcAngle=angle*3.0+z*.23+sin(r*17.0+z*3.1+age*28.0)*.16;
            float bolt=exp(-pow(sin(arcAngle)*r/.045,2.0));
            float window=smoothstep(.15,.4,r)*(1.0-smoothstep(1.5,1.88,r));
            col+=float3(1.8,.045,.23)*bolt*window*pow(charge,3.0)*.50;
        }
    }
    float gather=pow(smoothstep(6.30,7.75,age),3.0);
    col+=column(ro,rd,depth,-24,26,.28,gather*.16);
    return col;
}
float3 acceleratorParticles(float3 ro,float3 rd,float depth,float age)
{
    float3 light=0.0;
    if(age<4.9 || age>=8.35) return 0.0;
    float advance=max(0.0,age-7.74)*154.0;
    float2 bounds=boxHit(ro-float3(0,0,24.5+advance*.5),rd,float3(6.4,6.4,3.1+advance*.5));
    if(bounds.y<=max(bounds.x,0.0) || bounds.x>=depth) return 0.0;
    float charge=smoothstep(4.9,6.3,age);
    float fired=smoothstep(7.74,7.86,age);
    [loop] for(int i=0;i<26;i++)
    {
        float j=float(i);
        float seed=hash21(float2(j,93.1));
        float phase=frac((age-2.6)*(lerp(.40,.81,seed))+hash21(float2(j,31.6)));
        float theta=6.28318*hash21(float2(j,71.1))+phase*lerp(1.4,3.8,seed);
        float radius=lerp(4.3+seed*1.4,.48,pow(phase,.86));
        float axial=lerp(22.0,27.0,phase);
        if(age>=7.74)
        {
            float travel=max(0.0,age-7.74-seed*.18);
            axial=27.0+travel*lerp(47,154,seed);
            radius=.15+seed*1.2+travel*(.55+seed);
        }
        float3 spot=float3(cos(theta)*radius,sin(theta)*radius,axial);
        float distance=dot(spot-ro,rd);
        if(distance<=0 || distance>=depth) continue;
        float3 offset=spot-ro-rd*distance;
        float footprint=max(.014,distance/max(ScreenHeight,180.0)*.50);
        float size=.038+.082*seed+footprint;
        float spread=dot(offset,offset)/(size*size);
        float density=exp2(-spread*1.65)+.13*exp2(-spread*.30);
        float life=sin(phase*PI)*charge*(1.0-fired)+fired*exp2(-max(0.0,age-7.78)*2.6)*(1.0-smoothstep(8.23,8.35,age));
        light+=lerp(float3(.29,.68,1.04),float3(1.45,.54,.15),.22+fired*.63+seed*.13)*density*life*1.23;
    }
    return light;
}
// Cubic Hermite clock. The values are distance parameters on the camera arc
// and the derivatives are measured per second, including across knot times.
float orbitTravel(float age,float a,float b,float u0,float u1,float v0,float v1)
{
    float t=saturate((age-a)/(b-a));
    return lerp(u0,u1,t*t*(3.0-2.0*t))+(b-a)*t*(1.0-t)*lerp(v0,-v1,t);
}

float3 orbitalShot(float2 uv,float age)
{
    float3 origin,target;
    float focal, bank;
    if(age<4.15)
    {
        // One moving camera backs past the muzzle, then turns around its port
        // side. Both arcs share position and world velocity at the outer turn.
        float3 turn=float3(74,25,-58);
        float3 turnVelocity=float3(22,9,-39);
        float3 p0,p1,p2,p3;
        float t;
        if(age<2.77)
        {
            // Give the muzzle room to cross the frame boundary. The dolly
            // slows near that crossing, where perspective magnifies motion.
            if(age<1.46) t=orbitTravel(age,.75,1.46,0,.51,.42,.19);
            else if(age<2.12) t=orbitTravel(age,1.46,2.12,.51,.64,.19,.26);
            else t=orbitTravel(age,2.12,2.77,.64,1,.26,1.0/1.62);
            p0=float3(.2,.1,141); p1=float3(28,8,119);
            p3=turn; p2=turn-turnVelocity*(1.62/3.0);
        }
        else
        {
            t=saturate((age-2.77)/1.38);
            p0=turn; p1=turn+turnVelocity*(1.38/3.0);
            // Meet the established flyby at 4.15 s, including its velocity.
            float flybyT=.50/1.70;
            float3 flybyTravel=float3(7,-2,44);
            p3=float3(44,19,-15)+flybyTravel*smoothstep(0.0,1.0,flybyT);
            p2=p3-flybyTravel*(6.0*flybyT*(1.0-flybyT)/1.70)*(1.38/3.0);
        }
        float s=1.0-t;
        origin=s*s*s*p0+3.0*s*s*t*p1+3.0*s*t*t*p2+t*t*t*p3;

        // Pick up the gun as it enters in the foreground. An angular handoff
        // keeps the moon on the other end of its aim line during the reveal.
        float3 toMoon=normalize(float3(0,-4,170)-origin);
        float3 toGun=normalize(float3(0,0,1.5)-origin);
        target=origin+lerp(toMoon,toGun,smoothstep(1.86,3.30,age));
        float track=(age-3.65)/1.70;
        float settle=smoothstep(2.70,3.90,age);
        focal=lerp(lerp(.82,1.34,smoothstep(1.14,2.68,age)),lerp(1.34,1.20,track),settle);
        bank=lerp(-.10*sin(saturate((age-.75)/2.30)*PI),lerp(-.11,.045,track),
                  smoothstep(1.87,3.90,age));
    }
    else if(age<5.35)
    {
        float t=saturate((age-3.65)/1.7);
        // Wide profile keeps the whole accelerator readable during charging.
        origin=lerp(float3(44,19,-15),float3(51,17,29),smoothstep(0.0,1.0,t));
        target=float3(0,0,1.5);
        focal=lerp(1.34,1.20,t); bank=lerp(-.11,.045,t);
    }
    else if(age<7.75)
    {
        float t=smoothstep(5.35,6.25,age);
        float dolly=smoothstep(6.25,7.75,age);
        // Reverse axial close-up: the open muzzle reveals eleven charged rings.
        origin=lerp(float3(9.0,5.0,45.0),float3(1.15,.55,34.2),t);
        origin=lerp(origin,float3(1.05,.42,32.2),dolly);
        target=lerp(float3(0,0,1.0),float3(0,0,-18.0),t);
        focal=lerp(1.7,1.30,t); bank=lerp(.10,-.06,t);
    }
    else
    {
        float t=smoothstep(7.75,8.04,age);
        origin=lerp(float3(1.05,.42,32.2),float3(55,22,56),t);
        target=lerp(float3(0,0,-18),float3(0,-2,58),t);
        focal=lerp(1.3,1.06,t); bank=lerp(-.06,-.22,t);
    }
    float2 p=screenPlane(uv);
    // Tiny convergent lens deflection develops only during the final charge.
    float gravity=pow(smoothstep(6.6,7.75,age),3.0)*(1.0-smoothstep(7.75,7.95,age));
    float radius=length(p);
    p*=1.0+gravity*.025*exp(-radius*radius*2.0);
    float3 ro,rd;
    camera(origin,target,bank,p,focal,ro,rd);
    float sceneDepth;
    float3 col=planets(ro,rd,age,sceneDepth);
    // Use physical visibility throughout the pass, including the first
    // glimpse of the muzzle at the edge of the retreating planetary shot.
    {
        float2 bound=boxHit(ro-float3(0,.1,-1.5),rd,float3(4.9,4.6,30.0));
        float2 wings=boxHit(ro-float3(0,.82,-19.5),rd,float3(11.8,5.65,7.4));
        if(wings.y>max(0.0,wings.x))
            bound=bound.y>max(0.0,bound.x)?float2(min(bound.x,wings.x),max(bound.y,wings.y)):wings;
        if(bound.y>max(0.0,bound.x))
        {
            float t=max(.0,bound.x), end=min(bound.y,sceneDepth);
            float mat=0.0, footprint=.003;
            // Outside this tight box no SDF work is performed. 84 bounded steps.
            [loop] for(int i=0;i<84;i++)
            {
                if(t>end) break;
                float2 d=weapon(ro+rd*t);
                footprint=max(.003,t/max(ScreenHeight,180.0)*.36);
                if(d.x<footprint) { mat=d.y; break; }
                t+=max(d.x*.78,.003);
            }
            if(mat>0.0 && t<sceneDepth)
            {
                col=shadeWeapon(ro+rd*t,rd,mat,age,footprint);
                sceneDepth=t;
            }
        }
        col+=induction(ro,rd,sceneDepth,age);
        col+=acceleratorParticles(ro,rd,sceneDepth,age);
    }
    // Before ignition a slender crimson vector connects muzzle and ice.
    if(age<7.75)
        col+=column(ro,rd,sceneDepth,26.7,145.26,.022,.13)*smoothstep(.8,1.25,age);
    else
    {
        float fire=smoothstep(7.75,7.80,age);
        float front=min(145.26,26.7+(age-7.75)*430.0);
        col+=column(ro,rd,sceneDepth,26.7,front,.83,fire);
        float3 muzzle=float3(0,0,26.7);
        float t=dot(muzzle-ro,rd);
        float d=length(ro+rd*t-muzzle);
        if(t>0.0 && t<sceneDepth+.1)
        {
            col+=float3(.75,.003,.065)*exp(-d*d*.24)*fire;
            col+=float3(4.0,1.3,1.1)*exp(-d*d*7.0)*fire;
        }
        // The muzzle has a spatial flare, not an extra expanding neon hoop.
    }
    if(age<2.25)
    {
        // Perspective streaks use angular lanes and a translating depth phase.
        float2 v=screenPlane(uv);
        float r=length(v), a=atan2(v.y,v.x);
        float lane=floor((a+PI)*180.0);
        float seed=hash21(float2(lane,13.8));
        float laneDistance=abs(frac((a+PI)*180.0)-.5);
        float head=frac(log(max(r,.01))*.55+age*(2.8+seed*2.0)+seed*19.0);
        float streak=exp(-laneDistance*laneDistance*180.0)*pow(head,22.0);
        float warp=sin(smoothstep(.75,2.25,age)*PI);
        col+=lerp(float3(.11,.16,.23),float3(.40,.013,.042),seed)*streak*warp*smoothstep(.12,.7,r);
    }
    return col;
}

// A finite ice shell with a real underside. Local +Z is depth; the ocean
// is open space below z=104, not a widening tunnel painted blue.
float shellTop(float2 p)
{
    float massif=noise3(float3(p*.025,13.8));
    float ridge=abs(noise3(float3(p*.073+massif*2.0,4.3))-.5);
    return (massif-.5)*5.0+ridge*3.0+(noise3(float3(p*.64,7.9))-.5)*.20;
}
float shellBottom(float2 p)
{
    // Broad hanging plates and sharper pressure ridges break the flat ceiling.
    float mass=noise3(float3(p*.043,37.1));
    float cleft=abs(noise3(float3(p*.14+mass*1.3,8.7))-.48);
    return 103.0+(mass-.5)*12.0+cleft*9.0;
}

float2 beamLocal(float3 p)
{
    // The post-impact beam is coaxial with the orbital lance, tilted through
    // the frame instead of dropping vertically from a ceiling hatch.
    return p.xy-float2(p.z*.075,p.z*.028);
}
float holeRadius(float3 p,float age)
{
    float opened=smoothstep(8.35,8.72,age);
    float3 q=float3(beamLocal(p),p.z);
    float broad=noise3(q*float3(.10,.10,.043)+float3(11.7,4.9,23.6));
    float fracture=noise3(q*.24+(broad-.5)*2.1+27.9);
    float mouth=exp(-abs(p.z)*.10)*5.0+exp(-abs(p.z-104.0)*.13)*7.0;
    return lerp(.20,11.0+mouth+(broad-.5)*5.0+(fracture-.5)*1.4,opened);
}
float3 beamColumn(float3 ro,float3 rd,float depth,float z0,float z1,
                  float width,float power)
{
    float3 sr=float3(beamLocal(ro),ro.z);
    // Preserve the original ray parameter: shear does not preserve length,
    // and depth belongs to the unsheared, unit world ray.
    float3 sd=float3(rd.xy-float2(rd.z*.075,rd.z*.028),rd.z);
    return column(sr,sd,depth,z0,z1,width,power);
}
void verticalCamera(float3 origin,float3 target,float bank,float2 p,
                    float focal,out float3 ro,out float3 rd)
{
    float3 forward=normalize(target-origin);
    float3 right=normalize(cross(forward,float3(0,0,-1)));
    float3 up=cross(right,forward);
    p=rotate2(p,bank);
    ro=origin;
    rd=normalize(forward*focal+right*p.x+up*p.y);
}

// The leading compression bends the crust. Seconds later the split blocks
// settle at different heights along the three pre-existing geological faults.
float waveArrival(float2 p)
{
    float2 axis=rotate2(p,.40)*float2(.82,1.08);
    return max(0.0,(length(axis)+2.5*sin(p.x*.052)*sin(p.y*.065))/61.0);
}
float faultJoint(float coordinate,float row)
{
    float cell=floor(coordinate);
    return lerp(hash21(float2(cell,row)),hash21(float2(cell+1.0,row)),frac(coordinate))-.5;
}
float3 regionalFaults(float2 p)
{
    float2 q=rotate2(p,.49);
    // The broad, dark ice ridge in Tidal's ground photograph steers the
    // transverse fault. Read its long wavelengths; individual flecks do not
    // cause cracks or sparkle as the camera withdraws.
    float2 uv=rotate2(p,.61)*float2(.0058,.0153)+float2(.53,.51);
    float3 plate=tidalIcePlate(uv,4.6);
    float ridge=1.0-smoothstep(.23,.59,dot(plate,float3(.25,.57,.18)));
    float main=q.y+.19*q.x+3.6*sin(q.x*.084)+4.3*faultJoint(q.x*.13,3.7)+.88*faultJoint(q.x*.47,6.8);
    float cross=.79*q.x-.60*q.y-8.1+4.6*faultJoint(q.y*.107,11.4)+1.7*faultJoint(q.y*.36,9.3);
    cross+=ridge*4.8+smoothstep(4.0,11.0,main)*5.2-smoothstep(16.,28.,q.y)*3.8;
    float branch=.52*q.x+.83*q.y+13.6+4.2*faultJoint(q.x*.113,19.7)+1.45*faultJoint(q.x*.35,4.1);
    branch-=ridge*2.0+smoothstep(-6.,4.,cross)*3.6;
    float3 widths=float3(.52+1.23*pow(saturate(faultJoint(q.x*.13,31.2)+.55),.68),
                         .30+.89*saturate(faultJoint(q.y*.16,63.7)+.56),
                         .23+.59*saturate(faultJoint(q.x*.21,39.5)+.67));
    return float3(main,cross,branch)/widths;
}
float3 breakExtent(float2 p,float3 faults)
{
    float2 q=rotate2(p,.49);
    // The main bank continues beneath an unbroken bridge. The two younger
    // faults are confined to opposing plates and taper into their old beds.
    float bridge=smoothstep(7.,12.,q.x)*(1.0-smoothstep(17.,22.,q.x));
    float principal=(1.-bridge*.84)*(1.-smoothstep(49.,86.,abs(q.x+4.)));
    float cross=smoothstep(-2.,6.5,-faults.x)*(1.-smoothstep(24.,53.,abs(q.y+6.)));
    float splay=smoothstep(1.,13.,faults.x)*(1.-smoothstep(16.,41.,abs(q.x-4.)));
    return saturate(float3(principal,cross,splay));
}
float faultRelief(float3 faults,float3 extent,float width)
{
    float3 lip=faults/float3(1.08,-1.36,1.25);
    float3 rise=smoothstep(width*.66,width*1.5,lip)*exp(-max(lip,0.0)*.077);
    float3 gap=1.0-smoothstep(width*.51,width*1.09,abs(lip));
    return dot((gap*.63-rise)*extent,float3(5.45,3.65,2.30));
}
float surfaceHeight(float2 p,float age)
{
    float a=max(age-8.35,0.0), arrival=waveArrival(p);
    float since=a-arrival;
    float wave=exp(-pow((since-.04)/(.090+.040*arrival),2.0));
    float tail=exp(-pow((since-.26)/(.12+.035*arrival),2.0));
    float lift=smoothstep(-.03,.23,since);
    float3 faults=regionalFaults(p);
    float displacement=faultRelief(faults,breakExtent(p,faults),.19+.79*smoothstep(.05,1.05,since));
    float distanceFade=exp(-arrival*.38);
    float geo=1.0+.25*sin(p.x*.116+p.y*.053)+.18*sin(p.y*.195-.6);
    return shellTop(p)*.66
        +distanceFade*((-3.35*wave+1.25*tail)*geo+lift*displacement)
        +smoothstep(.6,1.95,a)*2.4*exp(-dot(p,p)/310.0);
}

float surfaceOpening(float age)
{
    return smoothstep(8.84,10.49,age);
}

float surfaceMouthEdge(float3 p,float age)
{
    float2 q=beamLocal(p);
    float r=length(q);
    float opening=surfaceOpening(age);
    // The heated footprint spreads horizontally while the drilling front
    // recedes independently. A solid ice floor persists until breakthrough.
    float angle=atan2(q.y,q.x+.00001);
    float scallop=.071*sin(3.0*angle+.7)+.042*cos(5.0*angle-.9)+.022*sin(8.0*angle+1.9);
    float shoulder=exp(-max(p.z,0.0)*.047);
    r=lerp(r,length(q*float2(.91,1.025)),shoulder);
    float mature=holeRadius(p,11.4);
    // Undercutting and broken bedding are localized to one bank. A continuous
    // light grey tube would lose both the thickness and the direction of entry.
    float2 lipDir=q/max(r,.1);
    float flank=saturate(.49+.55*dot(lipDir,float2(.83,-.56)));
    float beds=p.z+.21*p.x-.10*p.y+1.4*sin(p.y*.22);
    float shelf=smoothstep(.18,.70,abs(frac(beds*.12+.37)-.5)*2.0)-.43;
    float chip=flank*(1.65*shelf+1.7*sin(angle*6.0+.8))*exp(-max(p.z,0.0)*.049);
    float cornice=smoothstep(.63,.91,dot(lipDir,float2(-.23,.973)))*
                  exp(-pow((p.z+1.3)/3.7,2.0))*(3.6+1.2*sin(angle*13.0));
    float radius=lerp(-.35,mature*(1.0+scallop*shoulder)+chip-cornice,opening);
    float front=lerp(1.8,128.0,smoothstep(8.91,10.75,age));
    float floorEdge=(p.z-front)*.76+max(0.0,r-1.0)*.34;
    return max(r-radius,floorEdge);
}

float3 shadeSurfacePlain(float3 pos,float3 rd,float3 normal,float dist,float age)
{
    float a=max(age-8.35,0.0);
    float since=a-waveArrival(pos.xy);
    float3 faults=regionalFaults(pos.xy);
    float opened=smoothstep(-.01,.23,since)*exp(-waveArrival(pos.xy)*.33);
    float2 slip=float2(smoothstep(-1.0,1.0,faults.x)-.5,
                       smoothstep(-1.3,1.3,faults.y)-.5)*opened*1.9;
    float2 q=rotate2(pos.xy-slip,.61);
    float pixel=max(.035,dist/max(ScreenHeight*.5,180.0));
    // A wide swath of the Tidal photograph covers the approach. Matching its
    // aspect ratio preserves the original shape of the joints and ridges.
    float2 uv=q*float2(.0058,.0153)+float2(.53,.51);
    float lod=clamp(log2(max(1.0,pixel*7.0)),0.0,5.0);
    // Continue the photograph across the ground with overlapping edge strips.
    // Each strip uses the opposite edge at its original scale and orientation.
    float2 tile=frac((uv-.16)/.79)*.79+.16;
    float2 blend=smoothstep(.79,.95,tile);
    float3 photo=tidalIcePlate(tile,lod);
    if(blend.x>0.0)
        photo=lerp(photo,tidalIcePlate(tile-float2(.79,0),lod),blend.x);
    if(blend.y>0.0)
    {
        float3 strip=tidalIcePlate(tile-float2(0,.79),lod);
        if(blend.x>0.0)
            strip=lerp(strip,tidalIcePlate(tile-.79,lod),blend.x);
        photo=lerp(photo,strip,blend.y);
    }
    float grain=dot(iceSurface(q*.051+float2(.34,.18),lod+.7),float3(.24,.56,.20));
    float3 albedo=pow(max(photo,.004),1.72)*lerp(.91,1.07,grain);
    float3 sun=normalize(float3(-.54,.34,-.77));
    float nDotL=saturate(dot(normal,sun));
    float3 col=albedo*(float3(.26,.32,.38)+float3(.67,.64,.58)*nDotL);
    float3 extent=breakExtent(pos.xy,faults);
    float3 buriedCrack=abs(faults)+6.8*(1.0-extent);
    float crease=min(buriedCrack.x,min(buriedCrack.y,buriedCrack.z));
    float width=.31+smoothstep(.07,.9,since);
    float exposure=(1.0-smoothstep(width*.65,width*1.72,crease))*opened;
    float3 face=iceFace(float2(dot(pos.xy,float2(.018,.011)),pos.z*.109)+.37,lod);
    float rubble=noise3(float3(pos.xy*.79,pos.z*.23))*.67+grain*.33;
    float3 buried=face*float3(.19,.33,.38)*(.23+.65*nDotL)+albedo*(.11+.29*rubble);
    col=lerp(col,buried,exposure*(.65+.29*smoothstep(.36,.62,rubble)));
    float roughEdge=exp(-abs(crease-width*1.53)*1.48)*opened;
    col+=float3(.095,.13,.14)*roughEdge*smoothstep(.37,.68,rubble)*nDotL;
    float forwardShadow=saturate(normal.z*.48+.63)*opened;
    col*=1.0-.34*forwardShadow;
    float2 local=beamLocal(pos);
    float r=length(local);
    float edge=max(surfaceMouthEdge(pos,age),0.0);
    float mottled=noise3(float3(local*.40,4.17));
    float wet=exp(-edge*(.46+.36*mottled))*smoothstep(.08,.48,a);
    col*=1.0-wet*(.49+.16*mottled);
    float gloss=pow(1.0-saturate(dot(normal,-rd)),3.5);
    col+=float3(.30,.40,.43)*wet*(.16+1.4*gloss)*(.42+mottled);
    // Specular flecks and exposed slush follow the moving melt boundary.
    float rim=exp(-edge/(.20+.28*mottled))*wet;
    float facing=.35+.65*saturate(dot(local/max(r,.1),float2(-.79,.61)));
    col+=float3(.61,.38,.20)*rim*facing*smoothstep(.29,.70,mottled);
    float direct=exp(-r*r/(1.4+3.5*smoothstep(.0,.48,a)));
    float reflected=exp(-r*r/21.0);
    float grounded=1.0-smoothstep(.52,1.07,a);
    float delivered=exp(-a*4.3)+.54*exp(-pow((a-.29)/.11,2.0));
    float radialLight=exp(-r*.060);
    col+=grounded*(float3(7.5,4.6,2.1)*direct+float3(2.1,.49,.12)*reflected);
    col+=float3(1.50,.51,.18)*radialLight*delivered*(.36+albedo)*(.5+.5*nDotL);
    float jointLight=exp(-crease/(.28+width*.33))*exp(-r*.062)*opened;
    col+=float3(.61,.19,.065)*jointLight;
    return col;
}

float3 shadeBoreWall(float3 p,float3 rd,float age,float distance)
{
    float e=max(.10,distance/max(ScreenHeight,180.0)*.73);
    float s=surfaceMouthEdge(p,age);
    float3 grad=float3(surfaceMouthEdge(p+float3(e,0,0),age)-s,
                       surfaceMouthEdge(p+float3(0,e,0),age)-s,
                       surfaceMouthEdge(p+float3(0,0,e),age)-s);
    float3 n=-normalize(grad+float3(.00001,0,0));
    float lod=clamp(log2(max(1.0,distance/max(ScreenHeight,180.0)*34.0)),0.0,5.0);
    float mixX=abs(n.x)/(abs(n.x)+abs(n.y)+.0001);
    float3 crust=lerp(iceFace(float2(p.x*.044,p.z*.032)+float2(.21,.15),lod),
                      iceFace(float2(p.y*.044,p.z*.032)+float2(.54,.39),lod),mixX);
    float layer=p.z+.14*p.x+2.7*sin(p.y*.11)+1.6*noise3(p*.16+9.4);
    float bedding=smoothstep(.47,.84,noise3(float3(p.xy*.046,layer*.36)));
    float topLight=exp(-max(p.z,0.0)*.041);
    float sun=saturate(dot(n,normalize(float3(-.53,.34,-.78))));
    float value=dot(crust,float3(.23,.56,.21));
    float3 mineral=lerp(float3(.105,.23,.28),float3(.52,.67,.68),value);
    float backlit=saturate(dot(normalize(p.xy+float2(.001,.001)),float2(-.85,.52))*.66+.43);
    float3 col=mineral*(.034+topLight*(.085+sun*.68))*(.55+.76*value);
    col+=float3(.028,.095,.11)*backlit*topLight*(.14+.98*bedding);
    col+=float3(.085,.135,.135)*bedding*topLight;
    float moisture=smoothstep(.62,.81,noise3(float3(p.xy*.83,p.z*.072)));
    col+=float3(.076,.120,.117)*moisture*topLight;
    float r=length(beamLocal(p));
    float glancing=pow(1.0-saturate(dot(n,-rd)),3.0);
    col+=float3(.085,.14,.16)*glancing*topLight*(.22+.78*backlit)*value;
    // Direct irradiation makes the still-solid drilling front incandescent;
    // the walls receive a weaker grazing reflection from the scarlet beam.
    col+=float3(1.12,.206,.054)*exp(-r*.12)*(.14+.87*(1.0-backlit))*(.41+.48*bedding);
    col+=float3(4.7,2.6,1.25)*exp(-r*r/3.2)*saturate(-n.z);
    return col;
}

// Intersect a fracture plane with the slab interval and remember the actual
// entry face. This leaves chipped tips and slant-cut faces in the silhouette.
void clipEjectaPlane(float3 origin,float3 ray,float3 normal,float limit,
                     inout float2 interval,inout float3 entryNormal)
{
    float speed=dot(ray,normal);
    float gap=limit-dot(origin,normal);
    if(abs(speed)<.00002)
    {
        if(gap<0.0)interval.y=-1.0;
        return;
    }
    float hit=gap/speed;
    if(speed<0.0)
    {
        if(hit>interval.x){interval.x=hit;entryNormal=normal;}
    }
    else interval.y=min(interval.y,hit);
}

float3 surfaceBreachShot(float2 uv,float age)
{
    float t=smoothstep(8.92,11.16,age), a=max(age-8.35,0.0);
    float3 origin=lerp(float3(34,27,-35),float3(10,-3,-81),t);
    // The observer recoils when the travelling front actually reaches the
    // foreground. The energy is carried by the landscape before camera motion.
    float thump=max(0.0,a-waveArrival(origin.xy));
    float recoil=sin(thump*16.0)*exp(-thump*6.0);
    origin+=float3(1.35,-.73,-2.2)*recoil;
    float3 ro,rd;
    verticalCamera(origin,lerp(float3(-1.7,.7,-.8),float3(-1.1,-.5,2),t),
                   lerp(-.072,.016,t)+recoil*.023,
                   screenPlane(uv),lerp(1.38,1.60,t),ro,rd);
    float3 horizon=float3(.026,.042,.053);
    float3 col=lerp(float3(.004,.009,.015),horizon,exp(-abs(rd.z)*14.0));
    // The withdrawal sees the far side of the plain at >430 units. Keep its
    // oblique surface continuous through the entire upper edge of the shot.
    float depth=1500.0;
    if(rd.z>.0001)
    {
        // Find the first intersection, including a tilted plate masking the
        // fault behind it. Fixed-point projection folds back on steep ice lips.
        float nearDepth=max(0.0,(-19.0-ro.z)/rd.z);
        float farDepth=min(depth,(12.0-ro.z)/rd.z);
        float stride=(farDepth-nearDepth)/18.0;
        float hit=depth, before=nearDepth;
        [loop] for(int k=1;k<=18;k++)
        {
            float current=nearDepth+float(k)*stride;
            float3 test=ro+rd*current;
            if(test.z>=surfaceHeight(test.xy,age))
            {
                [unroll] for(int j=0;j<5;j++)
                {
                    float middle=(before+current)*.5;
                    float3 m=ro+rd*middle;
                    if(m.z>=surfaceHeight(m.xy,age))current=middle;else before=middle;
                }
                hit=(before+current)*.5;
                break;
            }
            before=current;
        }
        if(hit>0.0 && hit<depth)
        {
            float3 pos=ro+rd*hit;
            float mouth=surfaceMouthEdge(pos,age);
            if(mouth>=0.0)
            {
                float e=max(.15,hit/max(ScreenHeight,180.0)*.83);
                float h=surfaceHeight(pos.xy,age);
                float dx=surfaceHeight(pos.xy+float2(e,0),age)-h;
                float dy=surfaceHeight(pos.xy+float2(0,e),age)-h;
                float3 normal=normalize(float3(dx,dy,-e));
                col=shadeSurfacePlain(pos,rd,normal,hit,age);
                depth=hit;
            }
            else
            {
                // A ray that enters the opening continues to the far wall.
                // This gives the beam a real occluding near lip and a deep,
                // moving parallax reveal as the camera climbs away.
                col=float3(.012,.045,.054);
                float travel=hit, previous=hit, edge=mouth;
                [loop] for(int k=0;k<62;k++)
                {
                    previous=travel;
                    travel+=max(.18,min(13.0,-edge*.72));
                    float3 inside=ro+rd*travel;
                    if((inside.z>96.0 && inside.z>shellBottom(inside.xy)) || travel>330.0)break;
                    float previousEdge=edge;
                    edge=surfaceMouthEdge(inside,age);
                    if(edge>=0.0 || (edge>-.065 && edge>previousEdge))
                    {
                        [unroll] for(int refine=0;refine<3;refine++)
                        {
                            float mid=(previous+travel)*.5;
                            if(surfaceMouthEdge(ro+rd*mid,age)>0.0)travel=mid;
                            else previous=mid;
                        }
                        depth=(previous+travel)*.5;
                        col=shadeBoreWall(ro+rd*depth,rd,age,depth);
                        break;
                    }
                }
            }
            col=lerp(horizon,col,exp(-depth*.0013)*(1.0-smoothstep(900.0,1450.0,depth)));
        }
    }

    // A finite number of thick slabs lift from the lip and then fall back.
    // Camera-space bounds never replace the ray depth used to occlude them.
    if(a>.045)
    {
        [loop] for(int i=0;i<17;i++)
        {
            float id=float(i);
            float seed=hash21(float2(id,19.1));
            float angle=id*2.39996+seed*.51;
            float2 dir=float2(cos(angle),sin(angle));
            // The first perforation strips nearby splinters. Heavier ice shears
            // later, at the arriving fractures, with a much smaller takeoff speed.
            float outer=step(8.5,id);
            float baseRadius=lerp(1.2+seed*2.3,9.0+seed*24.0,outer);
            float2 source=dir*baseRadius;
            float phase=a-.055-seed*.19-waveArrival(source)*outer;
            if(phase<0.0)continue;
            float spread=baseRadius+phase*(8.0+seed*10.0)*(1.0-.58*outer);
            float z=shellTop(source)*.66-.3-(15.0+seed*13.0)*(1.0-.31*outer)*phase+10.8*phase*phase;
            if(z>6.5)continue;
            float3 center=float3(dir*spread,z);
            float size=lerp(.43+seed*.95,1.4+2.2*seed,outer);
            float split=hash21(float2(id,37.9));
            float3 halfSize=size*float3(1.08+.88*split,.53+.24*seed,.20+.19*split);
            float3 local=ro-center, ray=rd;
            local.xy=rotate2(local.xy,-angle);ray.xy=rotate2(ray.xy,-angle);
            float roll=(phase*(1.1+seed*1.9)+seed*.64)*(split<.47?-1.0:1.0);
            local.xz=rotate2(local.xz,roll);ray.xz=rotate2(ray.xz,roll);
            float2 slab=boxHit(local,ray,halfSize);
            if(slab.y<slab.x||slab.x<=0.0||slab.x>=depth)continue;
            float3 cutNormal=0.0;
            clipEjectaPlane(local,ray,float3(.55,.72,.42),size*(.65+.19*split),slab,cutNormal);
            clipEjectaPlane(local,ray,float3(-.62,.27,.73),size*(.56+.32*seed),slab,cutNormal);
            clipEjectaPlane(local,ray,float3(.26,-.68,-.63),size*(.40+.25*split),slab,cutNormal);
            if(slab.y<slab.x||slab.x>=depth)continue;
            float3 face=local+ray*slab.x;
            float3 axis=abs(face)/halfSize;
            float3 n=axis.x>axis.y&&axis.x>axis.z?float3(sign(face.x),0,0):
                     (axis.y>axis.z?float3(0,sign(face.y),0):float3(0,0,sign(face.z)));
            if(dot(cutNormal,cutNormal)>.1)n=normalize(cutNormal);
            float3 detail=abs(n.z)>.76?iceSurface(face.xy*.16+seed,1.0):
                                      iceFace(float2(face.x+face.y,face.z)*.17+seed,1.0);
            n.xz=rotate2(n.xz,-roll);n.xy=rotate2(n.xy,angle);
            float light=.20+.70*saturate(dot(n,normalize(float3(-.53,.34,-.78))));
            float mottled=dot(detail,float3(.25,.55,.2));
            col=lerp(float3(.090,.14,.17),float3(.56,.67,.68),mottled)*light;
            col*=.81+.36*noise3(face*.93+seed*25.0);
            float glow=exp(-length(center.xy)*.046)*exp(-phase*1.44);
            col+=float3(.43,.11,.028)*glow*saturate(dot(n,normalize(-center+float3(0,0,-1))));
            depth=slab.x;
        }
    }
    float piercing=1.0-smoothstep(.19,.78,a);
    col+=beamColumn(ro,rd,depth,-180,350,.82+piercing*.69,.69+piercing*.53);
    col+=beamColumn(ro,rd,depth,-35,7,2.5+1.6*piercing,.042+.058*piercing);

    // Integrate only the near-surface altitude interval; sampling the full
    // camera ray would miss the small initial puff, then thicken it at random.
    float trans=1.0;
    float3 mist=0.0;
    if(rd.z>.001)
    {
        float start=max(0.0,(-35.0-ro.z)/rd.z);
        float finish=min(depth,(4.0-ro.z)/rd.z);
        float stepSize=max(0.0,(finish-start)/16.0);
        float strength=smoothstep(.0,.085,a)*(1.0-smoothstep(.88,2.36,a));
        [loop] for(int i=0;i<16;i++)
        {
            float3 p=ro+rd*(start+(float(i)+.5)*stepSize);
            float altitude=max(-p.z,0.0);
            float2 drift=float2(-.73,.38)*altitude;
            float2 spread=p.xy-drift-float2(-3,.55)*a;
            float radius=2.0+min(a,1.3)*6.0+altitude*.23;
            float plume=exp(-dot(spread,spread)/(radius*radius));
            float vertical=exp(-altitude/(4.6+a*11.0))*smoothstep(-.7,2.,a*38.0-altitude);
            float broken=noise3(p*.25+float3(-a*.55,a*.36,a*1.45));
            float lobes=noise3(p*.091+float3(a*.31,2.,a*.62));
            float density=plume*vertical*smoothstep(.23,.77,broken*.52+lobes*.48)*strength*1.25;
            // Shock-entrained surface ice rolls along an asymmetric crest; the
            // fault mouths develop separate curtains after the crest has passed.
            float arrival=waveArrival(p.xy);
            float since=a-arrival;
            float crest=exp(-pow((since-.09)/(.087+.032*arrival),2.0));
            float3 faults=regionalFaults(p.xy);
            float3 score=abs(faults)+8.0*(1.0-breakExtent(p.xy,faults));
            float seam=min(score.x,min(score.y,score.z));
            float vent=exp(-seam/(1.8+.18*altitude))*smoothstep(.01,.24,since)*exp(-max(0.,since)*1.75);
            float air=exp(-altitude/(3.9+lobes*7.2))*(1.0-smoothstep(13.,25.,altitude));
            float outer=(crest*(.37+.64*lobes)+vent*.71)*air
                       *smoothstep(.19,.80,broken*.54+lobes*.46)*exp(-arrival*.58);
            float alpha=1.0-exp(-(density+outer)*stepSize*.32);
            float light=exp(-length(p.xy)*.074-altitude*.079)*(.41+exp(-a*1.4));
            float3 scatter=lerp(float3(.29,.39,.45)*(.50+1.15*lobes),
                                float3(1.65,.63,.22),saturate(light));
            mist+=trans*alpha*scatter;
            trans*=1.0-alpha;
        }
    }
    return col*trans+mist;
}

float iceDistance(float3 p,float age)
{
    return max(max(shellTop(p.xy)-p.z,p.z-shellBottom(p.xy)),
               (holeRadius(p,age)-length(beamLocal(p)))*.76);
}

// Dense near-field floc and a clearer, dark water column behind it. Extinction
// acts on both solid surfaces and the lance, rather than tinting the background.
float3 oceanMedium(float3 col,float3 ro,float3 rd,float depth,float age,float churn)
{
    float distance=min(depth,420.0), stepSize=distance/18.0;
    float trans=1.0;
    float3 scatter=0.0;
    [loop] for(int v=0;v<18;v++)
    {
        float d=(float(v)+.5)*stepSize;
        float3 p=ro+rd*d;
        float broad=noise3(p*.021+float3(age*.024,-age*.017,0));
        float floc=noise3(p*.087+float3(4.7,11.8,-age*.045));
        float density=.45+broad*.8+smoothstep(.46,.79,floc)*.7;
        float height=exp(-max(p.z-108.0,0.0)*.006);
        float r=length(beamLocal(p));
        float lamp=exp(-r*.055);
        float phase=.45+.55*pow(saturate(-rd.z),3.0);
        float alpha=1.0-exp(-density*stepSize*.013*(1.0+churn*.20));
        float3 ambient=lerp(float3(.004,.019,.022),float3(.017,.050,.053),broad)*phase;
        ambient+=float3(.016,.050,.055)*height*pow(saturate(floc),3.0);
        // Light is visible in suspended water, with a softer scarlet halo than
        // the direct beam. No repeated hoops or screen-space bloom circles.
        float3 lit=ambient+float3(.18,.016,.005)*lamp*(.3+floc*.7);
        scatter+=trans*alpha*lit;
        trans*=1.0-alpha;
    }
    float farDistance=max(depth-420.0,0.0);
    float3 extinction=exp(-float3(.00065,.00036,.00028)*farDistance);
    float3 deep=float3(.001,.006,.008);
    return col*extinction*trans+deep*(1.0-extinction)*trans+scatter;
}

float3 oceanSnow(float3 col,float3 ro,float3 rd,float depth,float age,float3 movement)
{
    float signZ=rd.z<0.0?-1.0:1.0;
    [loop] for(int i=0;i<20;i++)
    {
        float z=(floor(ro.z/12.0)+signZ*(float(i)+1.0))*12.0;
        float distance=(z-ro.z)/rd.z;
        if(distance<=.8 || distance>min(depth,250.0))continue;
        float3 p=ro+rd*distance;
        float2 cell=floor(p.xy/6.0);
        float seed=hash21(cell+z*.173);
        if(seed<.973)continue;
        float2 off=float2(hash21(cell+z*.31+17.4),hash21(cell-z*.27+59.3));
        float3 particle=float3((cell+off)*6.0,z);
        particle.xy+=float2(sin(age*.24+seed*13.0),cos(age*.17+seed*19.0))*.10;
        float3 a=particle-ro, b=movement;
        float ab=dot(rd,b), den=max(dot(b,b)-ab*ab,.000001);
        float u=saturate((ab*dot(rd,a)-dot(b,a))/den);
        float3 nearest=a+b*u;
        float along=dot(rd,nearest);
        if(along<=0.0 || along>=depth)continue;
        float d=length(rd*along-nearest);
        float radius=.035+seed*.075+distance/max(ScreenHeight,180.0)*.28;
        float mote=exp(-d*d/(radius*radius));
        float fade=smoothstep(.8,4.0,distance)*exp(-distance*.011);
        float beamLight=exp(-length(beamLocal(p))*.08);
        col+=lerp(float3(.025,.075,.083),float3(.15,.055,.026),beamLight)*mote*fade;
    }
    return col;
}

float3 submergedLight(float3 light,float distance)
{
    // The light has its own optical depth. The wall behind a nearby lance
    // must not attenuate that lance as if it lay on the distant wall.
    float optical=.012*min(distance,150.0)+.00035*max(distance-150.0,0.0);
    return light*exp(-float3(1.1,.8,.65)*optical);
}
float3 oceanLance(float3 ro,float3 rd,float depth,float z0,float z1,float width,float power)
{
    float3 local=float3(beamLocal(ro),ro.z);
    float3 direction=float3(rd.xy-float2(rd.z*.075,rd.z*.028),rd.z);
    float low=0.0,high=depth;
    if(abs(rd.z)>.0001)
    {
        float a=(z0-ro.z)/rd.z,b=(z1-ro.z)/rd.z;
        low=max(low,min(a,b));high=min(high,max(a,b));
    }
    if(high<low)return 0.0;
    float closest=clamp(-dot(local.xy,direction.xy)/max(dot(direction.xy,direction.xy),.0001),low,high);
    float footprint=closest/max(ScreenHeight,180.0)*1.2;
    float filteredWidth=max(width,footprint);
    float filteredPower=power*width/filteredWidth;
    return submergedLight(beamColumn(ro,rd,depth,z0,z1,filteredWidth,filteredPower),closest);
}

float wipeIceDistance(float3 p)
{
    float slab=sdBox(p,float3(8.6,5.8,1.8));
    float bevel=dot(abs(p),float3(.51,.57,.64))-6.5;
    return max(slab,bevel)+(noise3(p*1.8)-.5)*.035;
}
float3 driftingIceWipe(float3 background,float2 uv,float age)
{
    if(age<14.08 || age>15.02)return background;
    // This near-camera block crosses continuously in camera space on both
    // sides of the edit. At 14.52 every viewport ray hits its opaque body.
    float cross=smoothstep(14.10,14.95,age);
    float3 center=float3(lerp(16.0,-16.0,cross),.28,4.5);
    float3 ro=-center,rd=normalize(float3(screenPlane(uv),1.14));
    float angle=.16+(age-14.52)*.06;
    ro.xy=rotate2(ro.xy,angle);rd.xy=rotate2(rd.xy,angle);
    ro.yz=rotate2(ro.yz,.12);rd.yz=rotate2(rd.yz,.12);
    float2 bound=boxHit(ro,rd,float3(8.65,5.85,1.85));
    if(bound.y<max(0.0,bound.x))return background;
    float d=max(0.0,bound.x),hit=0.0;
    [loop] for(int k=0;k<20;k++)
    {
        float field=wipeIceDistance(ro+rd*d);
        if(field<.006){hit=1.0;break;}
        d+=max(field*.90,.004);
        if(d>bound.y)break;
    }
    if(hit<.5)return background;
    float3 p=ro+rd*d,e=float3(.018,0,0);
    float3 n=normalize(float3(wipeIceDistance(p+e.xyy)-wipeIceDistance(p-e.xyy),
                              wipeIceDistance(p+e.yxy)-wipeIceDistance(p-e.yxy),
                              wipeIceDistance(p+e.yyx)-wipeIceDistance(p-e.yyx)));

    // Two planes are visible on the bevel. Keep both UVs anchored to the slab.
    float3 weights=abs(n);
    float2 side=float2(lerp(p.x,p.y,weights.x/(weights.x+weights.y+.001)),p.z);
    float3 face=iceFace(p.xy*float2(.079,.10)+float2(.37,.28),.5);
    float3 edge=iceFace(side*.14+float2(.24,.37),.8);
    float3 sampleIce=lerp(edge,face,smoothstep(.30,.82,weights.z));
    float pale=dot(sampleIce,float3(.22,.57,.21));
    float3 ice=sampleIce*float3(.34,.46,.49)*(.60+.42*pale);
    ice*=.60+.48*saturate(dot(n,normalize(float3(-.3,.45,-.8))));
    float fresnel=pow(1.0-saturate(dot(n,-rd)),3.0);
    ice+=float3(.022,.054,.062)*fresnel;

    // An actual opaque fragment, never a full-screen fade or a scaled screenshot.
    return ice;
}

float cliffDistance(float3 p)
{
    float2 q=beamLocal(p);
    float ledge=noise3(float3(q*.025,p.z*.013));
    float fracture=noise3(float3(q*.067,p.z*.052)+float3(13.4,7.1,1.2));
    return q.x+72.0+(ledge-.5)*32.0+(fracture-.5)*10.0;
}

// One world-space leading edge for the establishing view, pursuit and follow.
// Changing shots never restarts its clock or its velocity.
float lanceFront(float age)
{
    return 104.0+620.0*max(age-11.40,0.0);
}
float3 lancePoint(float z)
{
    return float3(z*.075,z*.028,z);
}
void waterCameraPose(float age,out float3 origin,out float3 target,out float focal,out float bank)
{
    float gaze=smoothstep(11.40,14.20,age);
    origin=lerp(float3(30,-22,151),float3(69,-43,220),gaze);
    target=lerp(float3(11,1,106),float3(17,1,126),gaze);
    focal=lerp(1.22,1.07,gaze);bank=lerp(.27,.22,gaze);
    if(age<14.52)return;

    // Same fourteen-fold observing distance, reframed along the flight path.
    // This side of the axis is shared by the close tracking position below.
    float3 distantOrigin=float3(4500,-1200,1600);
    float3 distantTarget=float3(180,65,2400);
    origin=distantOrigin;target=distantTarget;focal=.95;bank=.04;
    if(age<18.10)return;

    float front=lanceFront(age);
    float cameraZ=front-125.0;
    float3 followingOrigin=lancePoint(cameraZ)+float3(28,-22,0);
    float3 followingTarget=lancePoint(front)+float3(-2,1,22);
    float join=smoothstep(18.10,19.05,age);
    // A real translation and reorientation into an already moving subject.
    // Cubic endpoint derivatives match the stationary vista at entry and the
    // 620-unit/s following position at capture; there is no second cold start.
    origin=lerp(distantOrigin,followingOrigin,join);
    target=lerp(distantTarget,followingTarget,join);
    focal=lerp(.95,1.06,join);
    bank=lerp(.04,.02,join)-sin(join*PI)*.10;
}

float3 underwaterShot(float2 uv,float age)
{

    float a=age-11.40;
    float distant=step(14.52,age),join=smoothstep(18.10,19.05,age);
    float front=lanceFront(age);
    float3 tip=lancePoint(front);
    float3 origin,target;
    float focal,bank;
    waterCameraPose(age,origin,target,focal,bank);
    float3 ro,rd;
    verticalCamera(origin,target,bank,screenPlane(uv),focal,ro,rd);
    float3 fog=float3(.001,.006,.008);
    float3 col=fog;
    float depth=14000.0, material=0.0;
    if(rd.z<-.0001)
    {
        float d=max(0.0,(120.0-ro.z)/rd.z);
        [loop] for(int k=0;k<56;k++)
        {
            float3 p=ro+rd*d;
            if(p.z<-3.0 || d>14000.0) break;
            float field=iceDistance(p,age);
            if(field<.10) { depth=d;material=1.0;break; }
            d+=max(field*.66,.12);
        }
    }
    if(material>0.0)
    {
        float3 p=ro+rd*depth;
        float3 e=float3(.12,0,0);
        float3 n=normalize(float3(iceDistance(p+e.xyy,age)-iceDistance(p-e.xyy,age),
                                  iceDistance(p+e.yxy,age)-iceDistance(p-e.yxy,age),
                                  iceDistance(p+e.yyx,age)-iceDistance(p-e.yyx,age)));
        float r=length(beamLocal(p)), rim=abs(r-holeRadius(p,age));

        // Topography and melt follow the actual ice intersection. The broad,
        // downward-facing plates expose the underside; the bore cuts its layers.
        if (distant<.5)
        {
            float2 iceUV=p.xy*.024+float2(.17,.38);
            float lod=clamp(log2(max(1.0,depth*19.0/max(ScreenHeight*.5,180.0))),0.0,6.0);
            float3 ceiling=iceFace(rotate2(iceUV,-.32),lod);
            float3 strata=iceFace(float2(p.z*.047,(p.x+p.y)*.027)+float2(.54,.26),lod);
            float3 glacier=lerp(strata,ceiling,smoothstep(.32,.88,abs(n.z)));
            float feature=dot(glacier,float3(.23,.58,.19));
            float cold=.38+.54*saturate(dot(n,normalize(float3(-.52,.32,.79))));
            col=(glacier*float3(.28,.40,.44)*(.58+.75*feature)+float3(.009,.022,.028))*cold;
            col+=glacier*float3(.15,.13,.085)*exp(-rim*.098)*exp(-a*.25);
        }
        else
        {
            float2 floe=icePlate(p.xy*.16+p.z*.013);
            float detail=exp(-depth*.017);
            float face=.28+lerp(grain(p*.12),grain(p*.53),detail)*.45+floe.y*.04;
            float crack=(1.0-smoothstep(.008,.032,floe.x))*detail;
            float3 base=lerp(float3(.035,.085,.10),float3(.18,.32,.35),face);
            base*=(1.0-crack*.15)*(.90+.20*grain(p*.48));
            float cold=.26+.45*saturate(dot(n,normalize(float3(-.4,.35,.8))));
            col=base*cold;
        }

        float molten=exp(-rim*.68)*exp(-a*.20);
        float heat=exp(-rim*.11)*exp(-a*.35);
        col+=float3(.95,.11,.022)*molten+float3(.10,.022,.009)*heat;
        // Fade into water before the bounded intersection range; its far
        // limit must never become the apparent outer rim of the ice shell.
        col=lerp(fog,col,1.0-smoothstep(10000.0,13500.0,depth));
    }
    // Angular falling slabs give the aperture a foreground, a wall and a back plane.
    [unroll] for(int f=0;f<16;f++)
    {
        float seed=hash21(float2(f,71.3));
        float theta=float(f)*2.39996;
        float fall=max(a-seed*.8,0.0);
        float2 radial=float2(cos(theta),sin(theta));
        float3 center=float3(8,3,106)+float3(radial*(12.0+fall*(2.5+seed*3.0)),fall*fall*1.5);
        float3 local=ro-center, dir=rd;
        local.xy=rotate2(local.xy,theta+fall*.13);dir.xy=rotate2(dir.xy,theta+fall*.13);
        local.yz=rotate2(local.yz,seed*2.7+fall*.21);dir.yz=rotate2(dir.yz,seed*2.7+fall*.21);
        float size=.20+seed*1.20;
        float2 hit=boxHit(local,dir,float3(size,size*.62,size*.32));
        if(hit.x>0.0 && hit.x<depth && hit.y>hit.x)
        {
            float d=hit.x;
            float landed=0.0;
            [loop] for(int s=0;s<12;s++)
            {
                float field=shardDistance(local+dir*d,size);
                if(field<.015){landed=1.0;break;}
                d+=max(field,.01);
                if(d>hit.y)break;
            }
            if(landed>0.0)
            {
                float3 fragmentPoint=local+dir*d;
                float3 e=float3(.015,0,0);
                float3 n=normalize(float3(shardDistance(fragmentPoint+e.xyy,size)-shardDistance(fragmentPoint-e.xyy,size),
                                          shardDistance(fragmentPoint+e.yxy,size)-shardDistance(fragmentPoint-e.yxy,size),
                                          shardDistance(fragmentPoint+e.yyx,size)-shardDistance(fragmentPoint-e.yyx,size)));
                float exposed=saturate(dot(n,normalize(float3(.4,.6,1))));
                col=lerp(float3(.025,.065,.085),float3(.20,.33,.36),exposed);
                col+=float3(.20,.033,.012)*exp(-length(center.xy-float2(8,3))*.08);
                depth=d;
            }
        }
    }


    float3 priorOrigin,priorTarget;
    float priorFocal,priorBank;
    waterCameraPose(age-1.0/75.0,priorOrigin,priorTarget,priorFocal,priorBank);
    float3 movement=origin-priorOrigin;
    if(distant>.5)
    {
        float march=.15,wallDepth=14000.0;
        [loop] for(int k=0;k<46;k++)
        {
            float3 p=ro+rd*march;
            float field=cliffDistance(p);
            if(field<.12){wallDepth=march;break;}
            march+=max(field*.70,.15);
            if(march>min(depth,13500.0))break;
        }
        if(wallDepth<depth)
        {
            depth=wallDepth;
            float3 p=ro+rd*depth,e=float3(.2,0,0);
            float3 n=normalize(float3(cliffDistance(p+e.xyy)-cliffDistance(p-e.xyy),
                                      cliffDistance(p+e.yxy)-cliffDistance(p-e.yxy),
                                      cliffDistance(p+e.yyx)-cliffDistance(p-e.yyx)));
            float3 shutter=movement*.60;
            float face=(grain(p*.27)+grain((p-shutter)*.27))*.5;
            float strata=noise3(p*float3(.12,.025,.18));
            float3 rock=lerp(float3(.008,.020,.025),float3(.055,.12,.13),face)*(.65+strata*.55);
            float2 q=beamLocal(p);
            float light=.28+.50*saturate(dot(n,normalize(float3(-q,16.0))));
            col=rock*light+float3(.028,.004,.001)*face;
            col=lerp(fog,col,1.0-smoothstep(10000.0,13500.0,depth));
        }
    }
    col=oceanMedium(col,ro,rd,depth,age,join);
    if(distant<.5)
    {
        col+=oceanLance(ro,rd,depth,-220,front,.83,.58);
    }
    else
    {
        // Dim connection plus a clearly traveling packet. The leading edge
        // descends at full speed throughout the three-second wide hold.
        col+=oceanLance(ro,rd,depth,104.0,front,.68,lerp(.18,.10,join));
        col+=oceanLance(ro,rd,depth,max(104.0,front-700.0),front,.83,lerp(3.80,.68,join));
        float3 aperture=lancePoint(104.0);
        float along=dot(aperture-ro,rd);
        float radius=length(ro+rd*along-aperture);
        if(along>0.0 && along<depth)
            col+=submergedLight(float3(18.0,.96,.21)*exp(-radius*radius/(18.0*18.0)),along);
    }
    float tipAlong=dot(tip-ro,rd);
    if(tipAlong>0.0 && tipAlong<depth)
    {
        float d=length(ro+rd*tipAlong-tip);
        float size=lerp(18.0,1.6,join);
        float3 emission=lerp(float3(32.0,8.0,2.0),float3(1.7,.14,.026),join);
        col+=submergedLight(emission*exp(-d*d/(size*size)),tipAlong)*distant;
        col+=submergedLight(float3(.18,.012,.003)*exp(-d*d/(size*size*9.0)),tipAlong)*distant;
    }
    col=oceanSnow(col,ro,rd,depth,age,movement);
    col+=float3(.05,.012,.004)*exp(-pow(a/.055,2.0));
    return driftingIceWipe(col,uv,age);
}


float3 breachShot(float2 uv,float age)
{
    float3 col;
    if(age<11.40) col=surfaceBreachShot(uv,age);
    else col=underwaterShot(uv,age);
    return col;
}
float3 filmic(float3 x)
{
    x=max(x,0.0);
    return pow(saturate((x*(2.51*x+.03))/(x*(2.43*x+.59)+.14)),.454545);
}
float3 cinema(float2 uv,float age)
{
    float3 col;
    // The orbital accelerator and bore use unrelated local scales, so the shot
    // change happens inside four frames of impact exposure. The preceding and
    // following frames converge on the same warm white point, hiding the cut
    // without blending two competing camera geometries across the screen.
    if(age<8.29)
        col=orbitalShot(uv,age);
    else if(age<8.35)
        col=lerp(orbitalShot(uv,age),float3(1.25,.22,.13),
                 smoothstep(8.29,8.35,age));
    else
        col=breachShot(uv,age);
    col=lerp(col,float3(1.25,.22,.13),exp(-pow((age-8.35)/.020,2.0)));
    float2 p=(uv-.5)*2.0;
    col*=1.0-.21*saturate(dot(p,p)*.45);
    col=filmic(col*.85);
    float luminance=dot(col,float3(.2126,.7152,.0722));
    col=lerp(float3(luminance,luminance,luminance),col,.83);
    float2 pixel=uv*float2(max(ScreenWidth,320.0),max(ScreenHeight,180.0));
    col+=(hash21(pixel)-.5)*.0018;
    float bar=smoothstep(.075,.080,min(uv.y,1.0-uv.y));
    return saturate(col)*bar;
}
float3 sceneAt(float2 uv) { return tex2D(SceneSampler,saturate(uv)).rgb; }
float3 worldScatter(float3 source)
{
    // White cores keep a neutral shoulder; transparent scarlet jackets and
    // violet electricity scatter below the ordinary white bright-pass cutoff.
    float scarlet=max(source.r-max(source.g,source.b*.65)-.12,0.0);
    float violet=max(source.b-max(source.g,source.r*.70)-.08,0.0);
    return max(source-.65,0.0)*.23+
           float3(.18,.001,.028)*scarlet+float3(.052,.001,.13)*violet;
}
float3 pressureWave(float2 uv,float time,float strength)
{
    float2 ratio=float2(max(Aspect,.1),1.0), center=float2(CenterX,CenterY);
    float2 q=(uv-center)*ratio;
    float r=length(q), attack=smoothstep(0.0,.025,time);
    float3 domain=float3(q*1.7,time*.16);
    float2 bend=float2(noise3(domain+float3(16.7,3.1,8.2)),
                       noise3(domain+float3(2.9,21.6,4.7)))-.5;
    float2 field=q+bend*.12*saturate(time*2.0);
    float densityRadius=length(field);
    float2 dir=field/max(densityRadius,.001);
    float2 extent=max(abs(center),abs(1.0-center))*ratio;
    float frontNoise=noise3(domain*.61+float3(5.2,9.6,14.3));
    float front=time*max(length(extent),.5)*.95*(.92+frontNoise*.15);
    float width=(.09+time*.046)*(.82+frontNoise*.38);
    float x=(densityRadius-front)/width;
    // A single density gradient: one continuous compression / rarefaction pair.
    // No periodic packet, oscillating wake, or succession of concentric lobes.
    float density=exp(-x*x*.5);
    float packet=-x*density;
    float envelope=exp(-time*.88)*(1.0-smoothstep(3.7,5.0,time));
    float power=envelope*attack*strength;
    float disp=packet*.044*power*smoothstep(0.0,.035,r);
    float2 warp=dir*disp+bend*density*power*.010;
    float2 vibration=float2(noise3(float3(time*23.0,3.2,7.8)),
                            noise3(float3(time*19.0,17.6,4.1)))-.5;
    float2 shake=vibration*exp(-time*4.0)*.0055*attack*strength;
    float2 sampleUv=uv+(warp+shake)/ratio;
    float2 chroma=dir*(.004+abs(packet)*.010)*power/ratio;
    float3 col=float3(sceneAt(sampleUv+chroma).r,sceneAt(sampleUv).g,sceneAt(sampleUv-chroma).b);
    float2 velocity=q/ratio*(.053*power*exp(-time*.8));
    float3 blur=0.0;
    [unroll] for(int i=1;i<=6;i++) blur+=sceneAt(sampleUv-velocity*(float(i)/6.0));
    col=lerp(col,blur/6.0,saturate(power*.57));
    float2 pixel=1.0/float2(max(ScreenWidth,1.0),max(ScreenHeight,1.0));
    float2 bloomSize=pixel*(4.0+15.0*envelope);
    float3 scatter=worldScatter(sceneAt(sampleUv+float2(bloomSize.x,0)))+
                   worldScatter(sceneAt(sampleUv-float2(bloomSize.x,0)))+
                   worldScatter(sceneAt(sampleUv+float2(0,bloomSize.y)))+
                   worldScatter(sceneAt(sampleUv-float2(0,bloomSize.y)));
    col+=scatter*power;
    // Pressure collars, ground discs, column width and material fragments all
    // come from the C# world compositor. This pass adds no screen-space column
    // or luminous ring that could disagree with the game's camera zoom.
    float flash=(1.0-exp(-time*110.0))*exp(-time*11.0)*.56*strength;
    col=lerp(col,float3(1.0,.72,.56),saturate(flash));
    float afterglow=exp(-time*1.05)*attack*strength*(1.0-smoothstep(3.7,5.0,time));
    col+=float3(.028,.0003,.004)*afterglow;
    float2 v=(uv-.5)*2.0;
    col*=1.0-.19*saturate(dot(v,v)*.5)*power;
    return saturate(col);
}
#ifndef EOS_SHARED_ONLY

float4 mainPS(float4 position:SV_POSITION,float4 tint:COLOR0,float2 uv:TEXCOORD0):COLOR0
{
    float4 world=tex2D(SceneSampler,saturate(uv));
    float strength=clamp(Intensity,0.0,2.0);
    float age=max(Age,0.0);
    // These paths are exact texture passes, including source alpha.
    if(strength<=0.0 || age>=30.0) return world;
    if(age<24.0 && Cinematic<.5) return world;
    if(age>=24.0) return float4(pressureWave(uv,age-24.0,strength),world.a);
    if(age<.75)
    {
        float2 q=(uv-float2(CenterX,CenterY))*float2(max(Aspect,.1),1.0);
        float r=length(q), t=smoothstep(0.0,.32,age);
        float ring=exp(-pow((r-(.035+.035*(1.0-t)))/.0014,2.0));
        float crosshair=exp(-pow(q.x/.0009,2.0))*step(abs(q.y),.026)+
                        exp(-pow(q.y/.0009,2.0))*step(abs(q.x),.026);
        float3 mark=float3(.48,.003,.038)*(ring+crosshair*.5)*t*strength;
        return float4(saturate(world.rgb+mark),world.a);
    }
    float3 shot=cinema(uv,age);
    float coverage=smoothstep(.75,.96,age)*(1.0-smoothstep(23.4,24.0,age))*saturate(strength);
    return float4(lerp(world.rgb,shot,coverage),world.a);
}
technique OrbitalCinema
{
    pass Pass1 { PixelShader=compile ps_4_0 mainPS(); }
}
#endif

