#ifndef TOUHOU_ALLIED_STROKES_FXH
#define TOUHOU_ALLIED_STROKES_FXH

float alliedBand(float distancePx, float radius)
{
    return saturate(radius + 0.5 - abs(distancePx));
}

float alliedBeat(float t, float start, float crest, float release, float endTime)
{
    return smoothstep(start,crest,t)*(1-smoothstep(release,endTime,t));
}

// Anchors use character advances in x and fractions of the ink height in y.
// Evaluate distances in pixels so wide titles do not flatten a petal or spark.
float alliedNib(float2 p, float2 cell, float2 from, float2 to, float radius)
{
    float2 v = (to-from)*cell;
    float2 q = p-from*cell;
    float u = saturate(dot(q,v)/max(0.001,dot(v,v)));
    return saturate(radius+0.5-length(q-v*u));
}

float alliedDot(float2 p, float2 cell, float2 at, float radius)
{
    return saturate(radius+0.5-length(p-at*cell));
}

void alliedStroke(float mode,float phase,float2 p,float2 uv,
                  out float3 color,out float ink,out float trail)
{
    color = 0;
    ink = 0;
    trail = 0;
    if (mode < 15 || mode > 29 || mode != floor(mode)) return;

    float count = mode == 19 ? 8 : ((mode >= 22 && mode <= 24) ? 7 :
                  ((mode == 18 || mode == 25 || mode == 26) ? 5 : 4));
    float h = max(1,GlyphHeight);
    float2 cell = float2(max(1,GlyphWidth)/count,h);
    float x = uv.x*count;
    float t = phase;
    float w = max(1,GlyphWidth);
    float r = max(0.95,0.095*h);

    if (mode == 15) // Touhou_Rose_Wand | Koishi: heart tip -> two grass radicals -> closed eye
    {
        float2 start = float2(4.16,0.68);
        float2 first = float2(0.34,0.15), second = float2(1.65,0.15);
        float grow = smoothstep(0.08,0.26,t);
        float relay = smoothstep(0.33,0.47,t);
        float retract = smoothstep(0.57,0.78,t);
        float2 head = lerp(lerp(lerp(start,first,grow),second,relay),start,retract);
        head.y -= 0.12*sin(3.14159*retract);
        float thread = alliedNib(p,cell,head-float2(0.18,0.045),head,r)
                     *alliedBeat(t,0.08,0.15,0.74,0.78);
        float leftBud = alliedBeat(t,0.21,0.27,0.33,0.40);
        float rightBud = alliedBeat(t,0.42,0.48,0.54,0.61);
        float2 offset = x<1 ? first : second;
        float bud = x<1 ? leftBud : rightBud;
        float2 petal = abs(p-cell*offset);
        float rose = saturate(0.5+h*(0.09+0.115*bud)-min(petal.x+1.9*petal.y,1.8*petal.x+petal.y))*bud;
        color = lerp(float3(0.52,0.94,0.71),float3(1,0.61,0.79),rose);
        ink = max(thread,rose);
        trail = 0.10*thread*(1-smoothstep(3.86,4.0,x))+0.10*rose;
    }
    else if (mode == 16) // Touhou_Pellen_Gun | Yuuka: one pollen cluster leaves the mouth of Pen
    {
        float charge = alliedBeat(t,0.09,0.21,0.38,0.51);
        float2 mouth = float2(2.16,0.46);
        float2 q = abs(p-mouth*cell);
        float rim = alliedBand(q.x-0.105*cell.x,0.80*r)*step(q.y,0.29*h);
        rim = max(rim,alliedBand(q.y-0.25*h,0.80*r)*step(q.x,0.16*cell.x));
        float flight = smoothstep(0.30,0.64,t);
        float2 center = float2(2.34+1.76*flight,0.46-0.12*sin(3.14159*flight));
        float clump = alliedDot(p,cell,center,1.68*r)*alliedBeat(t,0.20,0.28,0.63,0.67);
        color = lerp(float3(0.57,0.40,0.18),float3(1,0.98,0.68),clump);
        ink = max(rim*charge,clump);
        trail = 0.95*clump;
    }
    else if (mode == 17) // Touhou_Leaves_Thorns | Sanae: short Ji strokes sprout; Ci's knife snaps out
    {
        float grow = smoothstep(0.17,0.35,t);
        float2 budRoot = float2(2.23,0.47);
        float2 budTip = budRoot+float2(0.25,-0.20)*grow;
        float bud = alliedNib(p,cell,budRoot,budTip,1.24*r)*alliedBeat(t,0.11,0.24,0.35,0.44);
        float2 seedPos = lerp(budTip,float2(3.93,0.15),smoothstep(0.36,0.46,t));
        float seed = alliedDot(p,cell,seedPos,r)*alliedBeat(t,0.33,0.38,0.45,0.49);
        float extend = alliedBeat(t,0.46,0.51,0.60,0.73);
        float2 root = float2(3.93,0.18);
        float2 heel = float2(3.93,lerp(0.24,1.02,extend));
        float2 tip = heel+float2(-0.38,-0.18)*extend;
        float knife = alliedNib(p,cell,root,heel,1.30*r)*extend;
        float hook = alliedNib(p,cell,heel,tip,1.08*r)*extend;
        color = lerp(float3(0.45,0.87,0.60),float3(0.91,1,0.78),max(knife,hook));
        ink = max(max(seed,bud),max(knife,hook));
        trail = 0.13*seed+0.42*hook;
    }
    else if (mode == 18) // Touhou_Cyclone_Electromagnetic_Gun | Aya: feather gust, then one arc in Dian
    {
        float sweep = smoothstep(0.08,0.27,t);
        float spine = h*(0.24+0.48*uv.x-0.11*sin(uv.x*4.4));
        float reach = smoothstep(-0.12,0.06,uv.x-(1-sweep));
        float gust = alliedBand(p.y-spine,1.10*r)*reach*alliedBeat(t,0.04,0.16,0.27,0.35);
        // The bottom turn of Dian is at y=12/14 or 16/18 in the two native masks.
        float arc = alliedNib(p,cell,float2(2.50,0.83),float2(2.53,0.90),0.90*r);
        arc = max(arc,alliedNib(p,cell,float2(2.53,0.90),float2(2.71,0.90),0.78*r));
        arc *= alliedBeat(t,0.42,0.46,0.60,0.65);
        color = lerp(float3(0.28,0.59,0.64),float3(1,1,1),arc);
        ink = max(gust,arc);
        trail = 0.12*gust+0.22*arc;
    }
    else if (mode == 19) // Touhou_Tengu_Special_Task_Assault_Rifle | Momiji: Bai, Lang, then recoil on Ji
    {
        float2 bai = float2(0.41,0.57), lang = float2(1.65,0.37), ji = float2(5.48,0.44);
        float2 head = lerp(float2(0,0.66),bai,smoothstep(0.07,0.18,t));
        head = lerp(head,lang,smoothstep(0.23,0.35,t));
        head = lerp(head,ji,smoothstep(0.41,0.58,t));
        float patrol = alliedBeat(t,0.05,0.12,0.59,0.63);
        float sentry = alliedNib(p,cell,head-float2(0.27,0),head,1.45*r)*patrol;
        float kick = alliedBeat(t,0.64,0.675,0.715,0.79);
        float lower = smoothstep(0.51,0.62,uv.y)*smoothstep(5.02,5.10,x)*(1-smoothstep(5.88,5.99,x));
        float2 source = p+float2(GlyphX,GlyphY);
        float original = inkMask(source);
        float shifted = inkMask(source+float2(max(1,h/14)*kick,0));
        float recoil = lower*kick*max(original,shifted);
        float3 steel = lerp(float3(0.49,0.56,0.64),InkHigh.rgb,shifted);
        color = lerp(float3(1,0.60,0.53),steel,lower*kick);
        ink = max(sentry,recoil);
        trail = 0.19*sentry+0.88*lower*kick*saturate(shifted-original);
    }
    else if (mode == 20) // Touhou_Lunar_Phantasm | Reisen: pupil to Ni, then left to the right upright of Yue
    {
        // At phase 0.5 the pupil in the right-hand eye reaches its leftmost position.
        float glance = alliedBeat(t,0.41,0.48,0.55,0.61);
        float rightHalf = smoothstep(3.37,3.44,x)*(1-smoothstep(3.98,4.02,x));
        float2 source = p+float2(GlyphX,GlyphY);
        float offset = max(1,h/13.5);
        float etched = inkMask(source+float2(offset,0));
        float shifted = inkMask(source-float2(offset,0));
        float contour = (1-etched)*rightHalf*glance;
        float next = smoothstep(0.60,0.72,t);
        float2 top = float2(2.77,0.14);
        float vertical = alliedNib(p,cell,top,float2(top.x,0.24+0.56*next),1.10*r)
                       *alliedBeat(t,0.59,0.65,0.74,0.81);
        color = lerp(float3(1,0.27,0.54),float3(1,0.78,0.88),vertical);
        ink = max(contour,vertical);
        trail = 0.92*contour*shifted+0.12*vertical;
    }
    else if (mode == 21) // Touhou_Bloom_Herald | Lily White: petal delivered to Xun, final bar of Zhe unfolds
    {
        float drift = smoothstep(0.16,0.40,t);
        float2 petal = float2(lerp(0.03,1.20,drift),0.49-0.30*sin(3.14159*drift)-0.23*drift);
        float landing = alliedNib(p,cell,petal,petal+float2(0.13,-0.10),1.55*r)*alliedBeat(t,0.11,0.21,0.46,0.52);
        float relay = smoothstep(0.48,0.63,t);
        float mote = alliedDot(p,cell,lerp(float2(1.20,0.28),float2(3.30,0.89),relay),r)
                   *alliedBeat(t,0.45,0.51,0.61,0.66);
        float bar = alliedNib(p,cell,float2(3.29,0.90),float2(3.29+0.49*smoothstep(0.60,0.69,t),0.90),1.40*r)
                  *alliedBeat(t,0.58,0.65,0.73,0.83);
        color = lerp(float3(1,0.84,0.57),float3(1,0.77,0.68),landing);
        ink = max(landing,max(mote,bar));
        trail = 0.36*landing+0.12*mote+0.13*bar;
    }
    else if (mode == 22) // Touhou_Unidentified_Phenomena_Emitter | Nue: three UFO signal banks lose register
    {
        float row = clamp(floor(uv.y*3),0,2);
        float beat = alliedBeat(t,0.16,0.35,0.59,0.73);
        float jump = smoothstep(0.32,0.36,t)-smoothstep(0.49,0.54,t);
        float bankX = uv.x*3+(row-1)*0.59*jump;
        float bank = floor(bankX)+row;
        float channel = bank-3*floor(bank/3);
        float3 signal = channel < 0.5 ? float3(0.98,0.33,0.40) :
                        (channel < 1.5 ? float3(0.33,0.89,0.53) : float3(0.36,0.61,1));
        float packet = alliedBand((frac(bankX)-0.50)*w/3,w*0.127);
        float seam = alliedBand((frac(uv.y*3)-0.52)*h/3,0.66);
        color = lerp(signal,signal*0.54,seam);
        ink = packet*beat;
        trail = 0.25*packet*seam*beat*step(0.67,frac(bankX));
    }
    else if (mode == 23) // Touhou_Superconducting_Electromagnetic_Gun | Nitori: four inductors hand charge to Dian
    {
        float winding = clamp(floor(x),0,3);
        float2 q = (p-float2(winding+0.50,0.52)*cell)/h;
        q.x += 0.33*q.y;
        float coil = saturate(0.5+1.25*r-abs(length(q*float2(1.15,0.88))-0.32)*h);
        // Atlas coil maxima fall 0.9 rad apart; leave a distinct fourth crest before the arc.
        float innerGap = 1-saturate(1.15-abs(p.y-0.49*h))*step(2,x)*step(x,4);
        float charge = alliedBeat(t-0.135*winding,0.01,0.075,0.12,0.19)*coil*innerGap;
        float2 bend = float2(4.50,0.84);
        float hook = max(alliedNib(p,cell,float2(4.5,0.16),bend,1.45*r),
                         alliedNib(p,cell,bend,float2(4.91,0.74),1.30*r));
        float arc = hook*alliedBeat(t,0.53,0.58,0.68,0.76);
        color = lerp(float3(0.52,0.93,0.75),float3(0.96,1,0.88),arc);
        ink = max(charge,arc);
        trail = 0.14*charge+0.23*arc;
    }
    else if (mode == 24) // Touhou_TidalInk_Rail_Caster | Akyuu: the nib inks Mo, Gui and Pao between two rails
    {
        float head = lerp(-0.06,2.52,smoothstep(0.12,0.31,t));
        head = lerp(head,4.58,smoothstep(0.37,0.52,t));
        head = lerp(head,6.69,smoothstep(0.57,0.70,t));
        float y = 0.53+0.15*smoothstep(2.4,4.6,x)-0.22*smoothstep(4.9,6.6,x);
        float d = p.y-y*h;
        float rail = saturate(0.5+0.75*r-abs(abs(d)-0.22*h))*alliedBeat(t,0.05,0.21,0.59,0.78)
                   *(1-smoothstep(0.35,1.0,abs(x-head)));
        float deposit = smoothstep(-0.09,0.07,head-x)*(1-smoothstep(0.32,0.88,head-x))
                      *alliedBeat(t,0.12,0.25,0.71,0.84);
        float lineInk = saturate(0.5+1.28*r-abs(d))*deposit;
        float nib = alliedDot(p,cell,float2(head,y),2.1*r)*alliedBeat(t,0.10,0.18,0.73,0.80);
        color = lerp(InkHigh.rgb,float3(0.46,0.69,0.70),lineInk);
        color = lerp(color,float3(0.74,0.59,0.80),nib);
        float gui = alliedNib(p,cell,float2(4.08,0.62),float2(4.78,0.62),1.35*r)
                  *alliedBeat(t,0.48,0.52,0.63,0.72);
        float2 heel = float2(6.54,0.83);
        float finish = max(alliedNib(p,cell,float2(6.54,0.50),heel,1.25*r),
                           alliedNib(p,cell,heel,float2(6.91,0.76),1.30*r))*alliedBeat(t,0.67,0.72,0.77,0.85);
        color = lerp(color,float3(0.51,0.74,0.70),gui);
        color = lerp(color,float3(0.81,0.68,0.85),finish);
        ink = max(max(gui,finish),max(0.72*rail,max(nib,lineInk)));
        trail = 0.07*rail+0.10*lineInk+0.14*nib+0.13*finish;
    }
    else if (mode == 25) // Touhou_Hourai_Bullet_Branches | Kaguya: four fruits touch Peng/Lai; gold falls on Zhi
    {
        // Same order and intervals as the four fruits on the branch atlas.
        float fruit = clamp(floor((t-0.085)/0.17),0,3);
        float local = t-(0.085+0.17*fruit);
        float2 end = fruit<1 ? float2(0.31,0.13) : (fruit<2 ? float2(0.75,0.87) :
                     (fruit<3 ? float2(1.73,0.16) : float2(1.18,0.88)));
        float3 jade = fruit<1 ? float3(0.46,0.96,0.68) : (fruit<2 ? float3(1,0.60,0.80) :
                     (fruit<3 ? float3(0.48,0.83,1) : float3(1,0.82,0.43)));
        float fall = smoothstep(0.015,0.073,local);
        float2 bead = end+float2(0.15,-0.29)*(1-fall);
        float2 wood = float2(4.22,0.75);
        if (fruit==3) bead = lerp(bead,wood,smoothstep(0.675,0.745,t));
        float gem = alliedNib(p,cell,bead,bead+float2(0.10,0.10),1.65*r)
                  *alliedBeat(local,0.005,0.055,fruit==3 ? 0.195 : 0.09,fruit==3 ? 0.27 : 0.13);
        float catchGold = alliedBeat(t,0.742,0.767,0.834,0.888);
        float catchStroke = alliedNib(p,cell,wood,wood-float2(0,0.59*catchGold),1.35*r)*catchGold;
        color = jade;
        ink = max(gem,catchStroke);
        trail = 0.20*gem+0.14*catchStroke;
    }
    else if (mode == 26) // Touhou_Chimeric_Dreamer | Shinki: folded inner pair; three axial wing beats
    {
        float folded = alliedNib(p,cell,float2(1.49,0.68),float2(1.49,0.28),1.30*r)
                     *alliedBeat(t,0.05,0.12,0.18,0.28);
        float pair = clamp(floor((t-0.16)/0.205),0,2);
        float local = t-(0.16+0.205*pair);
        float fan = smoothstep(0.015,0.11,local);
        float beat = alliedBeat(local,0.0,0.065,0.125,0.193);
        float axis = 1.5+pair;
        float2 root = float2(axis,0.67);
        float2 mirrored = float2(abs(p.x-cell.x*axis),p.y);
        float2 tip = float2(lerp(0.025,0.30+0.075*pair,fan),0.20+0.095*pair);
        float blade = alliedNib(mirrored,cell,float2(0,root.y),tip,1.42*r)*beat;
        float shaft = alliedNib(p,cell,root,float2(axis,0.28),1.12*r)*beat;
        color = lerp(float3(0.86,0.53,0.71),float3(1,0.88,0.89),shaft);
        ink = max(folded,max(blade,shaft));
        trail = 0.19*blade+0.10*shaft;
        if (pair == 2)
        {
            // The low hooked stroke on Yan answers the widest lower pinions.
            float2 bend = float2(3.86,0.87);
            float foot = max(alliedNib(p,cell,float2(3.86,0.66),bend,1.12*r),
                             alliedNib(p,cell,bend,float2(3.74,0.90),1.18*r));
            float prep = alliedBeat(local,0.01,0.045,0.074,0.11);
            float accent = alliedBeat(local,0.072,0.109,0.128,0.185);
            float mark = foot*max(prep,accent);
            color = lerp(color,lerp(float3(0.64,0.32,0.48),float3(1,0.95,0.94),accent),mark);
            ink = max(ink,mark);
            trail = max(trail,0.25*foot*accent);
        }
    }
    else if (mode == 27) // Touhou_Calamity_Torrent | Hina: counter-rotating ribbons meet between Hong and Liu
    {
        float whirl = smoothstep(0.12,0.43,t);
        float join = smoothstep(0.43,0.62,t);
        float2 seam = float2(3,0.51);
        float2 hong = lerp(float2(2.16+0.05*sin(3.14159*whirl),0.15+0.67*whirl),seam,join);
        float2 liu = lerp(float2(3.82,0.86-0.66*whirl),seam,join);
        float2 tail = lerp(float2(0,0.21),float2(0.24,-0.08),join)*(1-join);
        float spin = alliedBeat(t,0.09,0.22,0.62,0.69);
        float red = alliedNib(p,cell,hong-tail,hong,1.45*r)*spin;
        float green = alliedNib(p,cell,liu+tail,liu,1.45*r)*spin;
        float knot = alliedDot(p,cell,float2(3,0.51),1.85*r)*alliedBeat(t,0.54,0.61,0.66,0.74);
        float lift = alliedBeat(t,0.19,0.24,0.31,0.36)+alliedBeat(t,0.38,0.43,0.51,0.57);
        float3 mint = lerp(float3(0.53,0.88,0.62),float3(0.89,1,0.91),lift);
        color = lerp(mint,float3(0.99,0.62,0.64),red);
        color = lerp(color,InkHigh.rgb,knot);
        ink = max(knot,max(red,green));
        trail = max(0.19*red,(0.19+0.33*lift)*green)+0.22*knot;
    }
    else if (mode == 28) // Touhou_Calamity_Wither_Bloom | Shion: Rong withers and greens again from the same twig
    {
        float wilt = smoothstep(0.14,0.49,t);
        float spring = smoothstep(0.61,0.85,t);
        float2 fork = float2(3.51,0.61), tip = float2(3.91,0.88);
        float2 end = lerp(tip,fork,wilt);
        float limb = alliedNib(p,cell,fork,tip,1.50*r);
        float blue = alliedNib(p,cell,fork,end,1.53*r)*alliedBeat(t,0.12,0.20,0.44,0.54);
        float ash = limb*alliedBeat(t,0.19,0.48,0.69,0.84);
        float leaf = alliedNib(p,cell,tip,lerp(tip,fork,spring),1.51*r)*alliedBeat(t,0.57,0.68,0.81,0.88);
        float refill = alliedNib(p,cell,float2(3.51,0.85),float2(3.51,lerp(0.85,0.20,spring)),1.40*r)
                     *alliedBeat(t,0.58,0.69,0.81,0.88);
        leaf = max(leaf,refill);
        float stem = alliedNib(p,cell,float2(2.20,0.23),float2(2.20,0.85),1.22*r)
                   *alliedBeat(t,0.76,0.80,0.85,0.89);
        float fall = smoothstep(0.28,0.55,t);
        float petal = alliedDot(p,cell,tip+float2(-0.21,0.19)*fall,r)*alliedBeat(t,0.24,0.34,0.48,0.58);
        color = lerp(float3(0.72,0.75,0.86),float3(0.62,0.79,1),blue);
        color = lerp(color,float3(0.60,0.92,0.75),max(leaf,0.8*stem));
        ink = max(max(stem,ash),max(blue,max(petal,leaf)));
        trail = 0.23*petal+0.15*max(blue,leaf);
    }
    else // 29 | Touhou_Bustling_World | Joon: Hua's copper interior and gold rim; gilding returns from Shi
    {
        // Hua's crossbar is at 11/15 and 12/18; its two ends retain their gold.
        float crossbar = alliedNib(p,cell,float2(1.12,0.74),float2(1.88,0.74),1.12*r);
        float interior = 1-smoothstep(0.25,0.36,abs(x-1.50));
        float thin = alliedBeat(t,0.11,0.225,0.295,0.42);
        float shell = crossbar*thin;
        float foil = 0;
        [unroll] for (int i=0; i<3; ++i)
        {
            float local = t-0.085*i;
            float2 a = i==0 ? float2(2.18,0.20) : (i==1 ? float2(2.20,0.44) : float2(3.24,0.29));
            float2 b = i==0 ? float2(2.18,0.86) : (i==1 ? float2(2.87,0.44) : float2(3.79,0.29));
            float2 brush = lerp(a,b,smoothstep(0.44,0.58,local));
            foil = max(foil,alliedNib(p,cell,a,brush,1.35*r)*alliedBeat(local,0.43,0.50,0.60,0.70));
        }
        color = lerp(float3(1,0.89,0.54),float3(0.54,0.31,0.18),interior*shell);
        ink = max(shell,foil);
        trail = 0.16*foil;
    }

    float2 edge = min(p,float2(GlyphWidth,h)-p);
    trail = saturate(trail)*saturate(2.8+min(edge.x,edge.y));
    ink = saturate(ink);
    color = saturate(color);
}
#endif
