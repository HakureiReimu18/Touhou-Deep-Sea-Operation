#ifndef TOUHOU_RELIC_STROKES_FXH
#define TOUHOU_RELIC_STROKES_FXH

// Distances in glyph heights. The feather stays close to one screen pixel.
float relic32Line(float d, float radius, float aa)
{
    return 1.0 - smoothstep(max(0.0, radius-aa), radius+aa, abs(d));
}

float relic32Pulse(float t, float start, float peak, float hold, float end)
{
    return smoothstep(start,peak,t) * (1.0-smoothstep(hold,end,t));
}

float relic32Segment(float2 q, float2 a, float2 b)
{
    float2 v = b-a;
    return length(q-a-v*saturate(dot(q-a,v)/max(dot(v,v),0.00001)));
}

void relicStroke(float mode, float phase, float2 p, float2 uv,
                 out float3 color, out float ink, out float trail)
{
    color = 0;
    ink = 0;
    trail = 0;
    if (mode < 32 || mode > 48 || mode != floor(mode)) return;

    float h = max(GlyphHeight,1.0);
    float w = max(GlyphWidth,1.0);
    float span = w/h;
    float x = p.x/h;
    float y = (p.y-0.5*GlyphHeight)/h;
    float2 q = float2(x,y);
    float aa = 0.65/h;
    float t = saturate(phase);
    const float tau = 6.2831853;

    // Two inks allow a moving edge to cut a dark notch into bright glyphs.
    float light = 0, cut = 0, hair = 0, trailOpacity = 0.41;
    float3 bright = InkHigh.rgb, shade = InkLow.rgb*0.46;

    if (mode == 32) // Touhou_Rippling - spirit orb / reflected concentric crests
    {
        // Three water-radical dots strike in descending order. The last one launches the wave.
        float2 drop = float2(span*0.075, -0.36);
        float taps = 0;
        [unroll] for (int i=0; i<3; ++i)
        {
            float beat = relic32Pulse(t-i*0.095,0.035,0.064,0.11,0.18);
            taps = max(taps,beat*relic32Line(length(q-drop),0.145,aa));
            drop.y += 0.285;
        }
        float fromDrop = length(float2(x-span*0.074,(y-0.23)*1.48));
        float swell = smoothstep(0.27,0.70,t);
        float lead = fromDrop-swell*(span*0.87);
        float gate = relic32Pulse(t,0.25,0.32,0.72,0.84);
        float ring = max(relic32Line(lead,0.095,aa),0.72*relic32Line(lead+0.36,0.072,aa));
        // Leave the tall central stroke of yi unbroken. Refract only its wet silhouette.
        float keepStem = 1.0-relic32Line(x-span*0.69,0.12,aa);
        float rimEnd = smoothstep(0.61,0.80,uv.x);
        float2 sampleAt = float2(GlyphX,GlyphY)+p;
        float rim = saturate(inkMask(sampleAt-float2(1.2,-0.55))-inkMask(sampleAt));
        ring *= keepStem*(1.0-0.68*rimEnd);
        float refract = gate*rimEnd*rim*relic32Line(lead,0.25,aa);
        light = max(taps,max(gate*ring,refract));
        cut = (1.0-rimEnd)*keepStem*gate*relic32Line(lead+0.17,0.085,aa);
        shade = float3(0.10,0.35,0.43);
        bright = float3(0.80,1,0.97);
        hair = max(taps*0.85,max(gate*ring*0.64,refract*1.9));
    }
    else if (mode == 33) // Touhou_Blue_Rose - Nero's Color Up, stacked shots and rose impact
    {
        // Upper percussion at .23. The lower round fires at .52 and leaves gai at .61.
        float lower = step(0,y);
        float shotTime = t-lower*0.31;
        float shot = smoothstep(0.21,0.30,shotTime);
        float muzzle = span*lerp(0.04,0.995,shot);
        float bore = y-lerp(-0.21,0.16,lower);
        float bolt = relic32Pulse(shotTime,0.18,0.218,0.30,0.322)*
                     relic32Line((x-muzzle+0.22)*0.64,0.30,aa);
        float split = smoothstep(0.63,0.71,t);
        float hold = relic32Pulse(t,0.625,0.69,0.83,0.89);
        // Two cool petal rims on gui's right half echo the muzzle without crowding the hyphen.
        float2 bud = q-float2(0.672*span,0.015);
        float2 petal = float2(abs(bud.x)-0.14*split,bud.y+0.035);
        petal.x -= 0.42*petal.y;
        float ring = relic32Line(length(petal*float2(1.52,0.76))-0.112*split,0.055,aa);
        float seam = smoothstep(0.025,0.085,abs(bud.x));
        light = max(bolt*relic32Line(bore,0.091,aa),hold*ring*seam);
        cut = max(bolt*relic32Line(bore+0.13,0.067,aa),
                  hold*(1-seam)*relic32Line(bud.y,0.16,aa));
        bright = lerp(float3(0.85,0.97,1),float3(0.52,0.77,1),hold);
        shade = float3(0.17,0.28,0.46);
        hair = max(bolt*relic32Line(bore,0.068,aa),hold*ring*seam*1.2);
    }
    else if (mode == 34) // Touhou_Tide - lunar pull raises a sea shelf, then exposes the bed
    {
        // Lapping water marks the three damp strokes; the sunset radical drains last.
        float east = smoothstep(0.52,0.73,uv.x);
        float tide = relic32Pulse(t-0.12*east,0.05,0.39,0.59,0.83);
        float waterY = 0.44-0.76*tide+0.060*cos(tau*uv.x+2*t);
        float depth = y-waterY;
        float radical = relic32Line(x-span*0.073,0.17,aa);
        float level = smoothstep(-0.07,0.05,depth);
        float wet = level*tide;
        light = tide*relic32Line(depth,0.090,aa);
        light = max(light,wet*radical*0.93);
        // The moon dot reaches the top at frame 12 of 16. Cool down xi after that crest.
        float ebb = relic32Pulse(t,0.75,0.84,0.90,0.99);
        cut = max(wet*(0.30+0.39*east),ebb*east*(0.50+0.40*smoothstep(-0.25,0.22,y)));
        shade = float3(0.035,0.37,0.44);
        bright = float3(0.84,1,0.83);
        hair = tide*relic32Line(depth,0.043,aa)*0.65;
    }
    else if (mode == 35) // Touhou_Deceit - penetrating rails converge on an exposed weak spot
    {
        trailOpacity = 0.69;
        // The upper sight line stays level. Only the lower guide enters the mouth of yan.
        float2 aim = float2(0.756*span,0.291);
        float lock = smoothstep(0.13,0.43,t)*(1-smoothstep(0.60,0.84,t));
        float upper = relic32Line(y+0.25,0.052,aa)*relic32Line(uv.x-0.30,0.265,aa/span);
        float lowerY = lerp(0.42,aim.y,lock)-0.16*(1-uv.x);
        float lower = relic32Line(y-lowerY,0.069,aa)*smoothstep(0.12,0.30,uv.x)
                    *(1-smoothstep(aim.x,aim.x+0.09,x));
        float sight = relic32Pulse(t,0.07,0.21,0.68,0.86);
        float fired = relic32Pulse(t,0.395,0.46,0.54,0.64);
        float2 d = q-aim;
        float diamond = max(abs(d.x)*0.73,abs(d.y)*1.22);
        float rim = relic32Line(diamond-0.160,0.061,aa);
        float brackets = 1.0-smoothstep(0.035,0.095,min(abs(d.x),abs(d.y)));
        float reticle = rim*(1.0-0.55*brackets);
        light = max(sight*(upper*0.46+lower*0.70)*(1-fired*0.80),fired*reticle);
        float mouth = relic32Line(x-aim.x,0.33,aa)*relic32Line(y-aim.y,0.18,aa);
        cut = fired*mouth;
        bright = float3(1,0.92,0.58);
        shade = float3(0.31,0.225,0.14);
        hair = max(sight*lower*0.55,fired*reticle*1.35);
    }
    else if (mode == 36) // Touhou_Sentient_Greatcleaver - opening eyelid becomes a bone cutting edge
    {
        float opening = 0.5-0.5*cos(tau*t);
        float2 eye = q-float2(span*0.187,-0.03);
        float lid = abs(eye.y)-0.22*opening*saturate(1.0-3.05*eye.x*eye.x);
        float eyeShape = relic32Line(eye.x,0.52,aa)*relic32Pulse(t,0.03,0.17,0.53,0.66);
        float sweep = smoothstep(0.42,0.68,t);
        float blade = span*lerp(0.24,0.67,sweep);
        float wave = relic32Pulse(t,0.40,0.49,0.68,0.77)*relic32Line(x-blade+y*0.31,0.13,aa);
        float lowerBlade = relic32Line(y-0.20,0.23,aa)*relic32Line(x-span*0.626,0.45,aa);
        float edge = relic32Line(relic32Segment(q,float2(0.552*span,0.44),float2(0.642*span,0.14)),0.094,aa);
        float land = relic32Pulse(t,0.58,0.66,0.73,0.84);
        light = max(eyeShape*relic32Line(lid,0.074,aa),max(wave,land*max(edge,lowerBlade*0.62)));
        cut = eyeShape*relic32Line(eye.x,0.073,aa)*relic32Line(eye.y,0.20,aa);
        shade = float3(0.38,0.12,0.16);
        bright = lerp(float3(1,0.68,0.34),float3(1,0.97,0.85),max(sweep,land));
        hair = max(eyeShape*relic32Line(lid,0.055,aa)*0.69,max(land*edge,wave*0.35));
    }
    else if (mode == 37) // Touhou_Mercy - the falcon arrests on min's right doorpost.
    {
        float dive = smoothstep(0.24,0.54,t)*(1-smoothstep(0.54,0.82,t));
        float2 beak = lerp(float2(span*0.20,-0.33),float2(span*0.59,0.02),dive);
        float wing = relic32Segment(q,beak-float2(0.49,0.21-0.13*dive),beak);
        float vane = relic32Segment(q,beak-float2(0.28,-0.20+0.16*dive),beak);
        // Extinguish the approach when atlas frame 17 reaches the bottom of the dive.
        float flight = relic32Pulse(t,0.13,0.28,0.49,17.0/32.0);
        float feathers = relic32Line(min(wing,vane),0.089,aa);

        // Native mask: column 26 of 28 at 14px, columns 33/34 of 35 at 18px.
        // Choose only the outer stem's ink; leave its top turn and bottom hook alone.
        float post = 1.0-smoothstep(0.058*w,0.068*w,w-p.x);
        float segment = smoothstep(0.27,0.36,uv.y)*(1.0-smoothstep(0.67,0.75,uv.y));
        float stop = relic32Pulse(t,0.50,17.0/32.0,21.0/32.0,0.82);
        light = max(flight*feathers,stop*post*segment);
        cut = flight*relic32Line(wing-0.14,0.057,aa);
        bright = lerp(float3(0.92,1,1),float3(1,0.995,0.91),stop);
        shade = float3(0.16,0.32,0.43);
        hair = flight*relic32Line(min(wing,vane),0.058,aa)*0.91;
    }
    else if (mode == 38) // Touhou_Corrupted_Deceit - paired punctures, a slipped stroke and the broken arc
    {
        float frame = t*32.0;
        // Two short drops catch the grass radical. The lower speck completes the cluster.
        float2 leftTip = float2(0.633*span,lerp(-0.47,-0.32,smoothstep(1.2,4.4,frame)));
        float2 rightTip = float2(0.691*span,lerp(-0.48,-0.30,smoothstep(2.5,5.7,frame)));
        float leftPin = relic32Line(relic32Segment(q,leftTip-float2(0.016,0.115),leftTip),0.059,aa);
        float rightPin = relic32Line(relic32Segment(q,rightTip-float2(-0.016,0.115),rightTip),0.060,aa);
        float speck = relic32Line(length((q-float2(0.663*span,-0.168))*float2(0.83,1.17)),0.077,aa);
        light = max(leftPin*relic32Pulse(frame,1.0,2.7,5.3,7.5),
                    rightPin*relic32Pulse(frame,2.4,4.0,6.1,7.8));
        light = max(light,0.87*speck*relic32Pulse(frame,4.1,5.6,6.5,8.0));
        float hush = relic32Pulse(frame,6.7,8.0,11.1,12.5);
        cut = 0.93*hush*max(max(leftPin,rightPin),0.78*speck);

        // The right half of the middle bar slips sideways; the counter below stays open.
        float2 screen = p+float2(GlyphX,GlyphY);
        float bar = relic32Line(y,0.046,aa);
        float splitX = 0.871*w;
        float tipX = 0.951*w;
        float slip = max(1.0,floor(h*0.090+0.5))*smoothstep(14.0,20.0,frame);
        float srcX = p.x-slip;
        float seat = smoothstep(splitX-0.4,splitX+0.4,p.x)*(1-smoothstep(tipX,tipX+0.65,p.x));
        float moved = smoothstep(splitX-0.4,splitX+0.4,srcX)*(1-smoothstep(tipX,tipX+0.65,srcX));
        float fracture = relic32Pulse(frame,12.9,16.1,23.3,25.0);
        float chip = fracture*bar*moved*inkMask(screen-float2(slip,0));
        float cleft = relic32Line((p.x-splitX-0.30)/h,0.051,aa);
        cut = max(cut,fracture*bar*max(seat*(1-moved),cleft));
        float catchLight = relic32Line(relic32Segment(q,float2(0.925*span,-0.315),float2(0.97*span,-0.315)),0.063,aa)
                         * relic32Pulse(frame,23.1,24.1,25.5,27.0);
        light = max(light,max(chip,catchLight));
        bright = lerp(float3(1,0.24,0.15),float3(1,0.47,0.34),max(chip,catchLight));
        shade = float3(0.17,0.012,0.038);
        trailOpacity = 1.0;
        hair = chip;
    }
    else if (mode == 39) // Touhou_Corrupted_Aphelion - three stroke ends answer the eclipse shots
    {
        // The incoming shots in the atlas first appear on frames 5, 10 and 16.
        float2 entry, tip;
        float startFrame;
        if (uv.x < 0.60) // yuan: right tip of the longer bar in yuan's upper component
        {
            entry = float2(0.508*span,-0.171);
            tip = float2(0.581*span,-0.171);
            startFrame = 4.6;
        }
        else if (uv.x < 0.80) // ri: down the outside post to its lower right foot
        {
            entry = float2(0.756*span,0.074);
            tip = float2(0.756*span,0.364);
            startFrame = 10.3;
        }
        else // dian: the single outward-slanting dot nearest the ring
        {
            entry = float2(0.960*span,0.224);
            tip = float2(0.979*span,0.388);
            startFrame = 16.1;
        }
        float beat = t*32.0-startFrame;
        float2 head = lerp(entry,tip,smoothstep(0.0,1.9,beat));
        float2 tail = lerp(entry,tip,0.48*smoothstep(1.7,4.1,beat));
        float trace = relic32Line(relic32Segment(q,tail,head),0.079,aa);
        float cap = relic32Line(length(q-tip),0.095,aa);
        float shot = relic32Pulse(beat,0.0,1.05,3.05,4.45);
        float hit = cap*relic32Pulse(beat,1.15,1.95,3.15,4.45);
        light = max(0.88*shot*trace,hit);
        bright = lerp(float3(1,0.218,0.150),float3(1,0.354,0.257),hit);
        // The last shot strikes the thick root of the rightmost dot and leaves a single red ember.
        float impact = relic32Pulse(t*32.0,16.8,18.0,19.6,21.0);
        float2 last = q-float2(0.966*span,0.282);
        float ember = impact*relic32Line(length(last*float2(0.90,1.0)),0.132,aa);
        light = max(light,ember);
        bright = lerp(bright,float3(1.0,0.53,0.35),ember);
        trailOpacity = 0.90;
        hair = 0.79*ember*inkMask(p+float2(GlyphX,GlyphY)-float2(0.65,0.60));
    }
    else if (mode == 40) // Touhou_TSM_Corrupted_Twilight - falling dusk stars lodge in desiccated roots
    {
        trailOpacity = 0.69;
        // The descending star in hun feeds the root that climbs the inside wall of tong.
        float fall = smoothstep(0.13,0.51,t);
        float2 foot = float2(span*0.882,0.24);
        float2 star = q-(foot+float2(0.15,-0.70)*(1-fall));
        float distanceStar = min(abs(star.x)*2.5+abs(star.y),abs(star.x)+abs(star.y)*2.5);
        float spark = relic32Pulse(t,0.06,0.14,0.54,0.62)*relic32Line(distanceStar,0.275-0.040*fall,aa);
        float cam = smoothstep(0.53,0.77,t);
        float along = saturate((foot.x-x)/(0.275*span));
        float rootY = lerp(0.45,-0.15,smoothstep(0.66,1.0,along))+0.055*sin(along*8);
        float reach = 1-smoothstep(cam,cam+0.055,along);
        float soil = smoothstep(0.58*span,0.61*span,x)*(1-smoothstep(foot.x,foot.x+0.10,x));
        float root = relic32Pulse(t,0.52,0.61,0.76,0.86)*reach*soil;
        float twig = relic32Line(y-rootY+0.36*saturate((along-0.35)*3.8),0.083,aa)*relic32Line(along-0.47,0.16,aa);
        cut = root*max(twig,relic32Line(y-rootY,0.11,aa));
        float landing = relic32Pulse(t,0.42,0.51,0.55,0.62)*relic32Line(x-foot.x,0.28,aa)*relic32Line(y-foot.y,0.12,aa);
        float fresh = root*relic32Line(y-rootY,0.083,aa)*(0.30+0.61*relic32Line(along-cam,0.17,aa));
        light = max(max(spark,landing),fresh);
        shade = float3(0.47,0.10,0.16);
        bright = lerp(float3(1,0.92,0.96),float3(0.94,0.49,0.34),cam);
        hair = max(spark*1.16,root*max(relic32Line(y-rootY,0.07,aa),twig)*1.12);
    }
    else if (mode == 41) // Touhou_TSM_Corrupted_AWM - a spore threads the inner diagonal of W
    {
        float2 notch = float2(0.712*span,-0.324);
        float2 valley = float2(0.663*span,0.255);
        float slide = smoothstep(0.37,0.657,t);
        float2 tip = lerp(notch,valley,slide);
        float2 tail = lerp(notch,valley,saturate(slide-0.33+0.33*smoothstep(0.67,0.80,t)));
        float thread = relic32Line(relic32Segment(q,tail,tip),0.063,aa);
        float head = relic32Line(length((q-tip)*float2(1.0,0.94)),0.122,aa);
        float bud = relic32Line(length(q-notch),0.095,aa)*relic32Pulse(t,0.09,0.17,0.20,0.30);
        float feed = relic32Pulse(t,0.31,0.39,0.69,0.79);
        float hit = relic32Pulse(t,0.616,0.654,0.685,0.743);
        float2 stem = lerp(notch,valley,0.78);
        float2 thorn = stem+float2(0.13,0.074)*hit;
        float barb = relic32Line(relic32Segment(q,stem,thorn),0.046,aa)*hit;
        light = max(bud,feed*max(head,0.81*thread));
        light = max(light,barb*0.83);
        cut = feed*0.88*relic32Line(length(q-tail),0.080,aa)*(1-head);
        shade = float3(0.28,0.015,0.045);
        bright = lerp(float3(0.97,0.19,0.17),float3(1.0,0.56,0.38),max(head*feed,hit*barb));
        trailOpacity = 0.88;
        hair = max(feed*head*0.85,barb);
    }
    else if (mode == 42) // Touhou_TSM_Corrupted_AA12 - a charge descends 1, then sparks on 2
    {
        // These are separate islands of ink. The fan opens in the ornament; no arc crosses the space between digits.
        float xOne = span*0.811;
        float down = smoothstep(0.34,0.65,t);
        float front = lerp(-0.26,0.155,down);
        float stem = relic32Line(x-xOne,max(0.047,0.66/h),aa);
        float cap = relic32Pulse(t,0.10,0.18,0.24,0.32)*relic32Line(y+0.255,0.095,aa);
        float charge = relic32Pulse(t,0.34,0.43,0.64,0.70);
        float bolt = charge*relic32Line(y-front,0.125,aa);
        float trace = smoothstep(-0.29,-0.17,y)*(1-smoothstep(front,front+0.05,y));
        float release = relic32Pulse(t,0.64,0.70,0.76,0.85);
        float2 heel = q-float2(0.964*span,0.295);
        float ember = release*relic32Line(length(heel*float2(0.78,1)),0.109,aa);
        light = max(stem*max(cap,max(bolt,0.50*charge*trace)),ember);
        bright = lerp(float3(0.98,0.20,0.20),float3(1.0,0.54,0.36),max(bolt,ember*0.68));
    }
    else if (mode == 43) // Touhou_Savior - collapsing stellar seed ignites an expanding ember shell
    {
        float2 star = float2((uv.x-0.5)*1.36,y);
        float spokes = min(abs(star.x),min(abs(star.y-star.x),abs(star.y+star.x))*0.71);
        float charge = relic32Pulse(t,0.08,0.31,0.37,0.48);
        float radius = length(star);
        light = charge*relic32Line(spokes,0.066,aa)*relic32Line(radius,0.45-charge*0.22,aa);
        float burst = relic32Pulse(t,0.34,0.44,0.64,0.82);
        float fire = smoothstep(0.34,0.76,t);
        float edge = radius-0.86*fire+0.055*sin(x*11+y*8);
        cut = burst*relic32Line(edge+0.13,0.12,aa);
        light = max(light,burst*max(relic32Line(edge,0.095,aa),0.78*relic32Line(spokes,0.070,aa)*relic32Line(edge+0.12,0.19,aa)));
        shade = float3(0.57,0.17,0.04);
        bright = lerp(float3(1,0.82,0.21),InkHigh.rgb,0.43);
        hair = light*0.74;
    }
    else if (mode == 44) // Touhou_Corrupted_Savior - two broken stellar arcs implode between the middle glyphs
    {
        // The red silhouettes stay still. Only two angled fragments and their tips orbit the empty core.
        float2 v = q-float2(0.604*span,-0.012);
        float pull = smoothstep(0.12,0.61,t);
        float reach = lerp(0.76,0.11,pull*pull);
        float arm = lerp(0.34,0.105,pull);
        float side = v.x < 0 ? -1.0 : 1.0;
        float2 local = float2(abs(v.x),v.y*side);
        float2 shoulder = float2(reach,0.005);
        float2 upper = shoulder+float2(-0.31,0.96)*arm;
        float2 lower = shoulder+float2(-0.70,-0.78)*arm;
        float edge = min(relic32Segment(local,lower,shoulder),relic32Segment(local,shoulder,upper));
        float gate = relic32Pulse(t,0.06,0.22,0.59,0.68);
        float shard = gate*relic32Line(edge,0.049,aa);
        float tip = gate*relic32Line(length(local-upper),0.079,aa);
        float flash = relic32Pulse(t,0.52,0.61,0.64,0.74);
        float diamond = abs(v.x)*1.03+abs(v.y)*0.82;
        float core = flash*relic32Line(diamond-0.115,0.040,aa);
        light = max(0.52*shard,max(tip*0.83,core*0.92));
        bright = lerp(float3(0.91,0.12,0.22),float3(1,0.44,0.36),saturate(tip*0.72+core));
        // Two impressions of the facing strokes move inward together. Their vacated edge turns oxblood.
        float shift = clamp(0.094*h,1.0,2.25)*smoothstep(0.14,0.45,t);
        float2 screen = p+float2(GlyphX,GlyphY);
        float2 source = screen+float2(side*shift,0);
        float row = relic32Line(y+0.004-0.033*side,0.183,aa);
        float slot = row*relic32Line(abs(v.x)-0.230,0.142,aa);
        float shiftedSlot = row*relic32Line(abs(v.x+side*shift/h)-0.230,0.142,aa);
        float actual = slot*inkMask(screen);
        float shifted = shiftedSlot*inkMask(source);
        float echo = relic32Pulse(t,0.13,0.29,0.58,0.71);
        float lip = echo*shifted*(1.0-0.46*actual);
        cut = echo*saturate(1.8*(actual-shifted));
        light = max(light,lip);
        shade = float3(0.29,0.012,0.035);
        bright = lerp(bright,float3(1.0,0.36,0.27),lip);
        trailOpacity = 0.93;
        hair = max(0.67*shard,max(0.83*tip,max(core,lip)));
        // Give each inward-moving stroke end its own dark socket and a warm, two-pixel tip.
        float approach = smoothstep(0.18,0.46,t);
        float2 knot = side*float2(lerp(0.34,0.082,approach),lerp(-0.162,-0.082,approach));
        float2 offset = (v-knot)*h;
        float distancePx = abs(offset.x)*0.92+abs(offset.y)*1.04;
        float cap = 1-smoothstep(max(0.66,0.060*h),max(1.5,0.125*h),distancePx);
        float socket = 1-smoothstep(max(1.2,0.106*h),max(2.3,0.180*h),distancePx);
        float beat = relic32Pulse(t,0.16,0.27,0.49,0.59);
        float border = beat*socket*(1.0-cap);
        float ember = beat*cap;
        cut = max(cut,border);
        light = max(light*(1.0-border),ember);
        bright = lerp(bright,float3(1.0,0.51,0.37),ember);
        hair = max(hair,ember);
    }
    else if (mode == 45) // Touhou_Alpha_Omega - opposite sap currents circulate through joined roots
    {
        float first = span*0.053, last = span*0.909;
        float axis = saturate((x-first)/(last-first));
        float rootY = lerp(0.32,0.34,axis)+0.15*sin(tau*axis);
        float upper = relic32Line(y-rootY,0.076,aa);
        float back = relic32Line(y+rootY*0.59-0.045,0.065,aa);
        float connect = smoothstep(first-0.05,first+0.06,x)*(1-smoothstep(last,last+0.07,x));
        float outbound = relic32Pulse(t,0.03,0.10,0.27,0.34);
        float inbound = relic32Pulse(t,0.44,0.48,0.79,0.91);
        float east = smoothstep(0.15,0.37,t);
        float west = 1-smoothstep(0.61,0.86,t);
        float nodeA = relic32Line(length(q-float2(first,0.32)),0.19,aa);
        float nodeB = relic32Line(length(q-float2(last,0.34)),0.19,aa);
        float flowA = outbound*relic32Line(x-lerp(first,last,east),0.28,aa);
        float flowB = inbound*relic32Line(x-lerp(first,last,west),0.26,aa);
        light = max(connect*max(flowA*upper,flowB*back),max(outbound*nodeA,inbound*west*nodeB));
        cut = max(connect*max(outbound*back,inbound*upper)*0.74,
                  max(outbound*nodeB,inbound*west*nodeA));
        bright = lerp(float3(1,0.85,0.68),float3(1,0.54,0.57),inbound);
        shade = float3(0.42,0.11,0.20);
        hair = max(connect*(0.36*(upper*outbound+back*inbound)),light);
    }
    else if (mode == 46) // Touhou_Monarch - a green harpoon anchor draws homing rounds to its barbs
    {
        float shoot = smoothstep(0.12,0.41,t);
        float pull = relic32Pulse(t,0.40,0.53,0.58,0.80);
        float2 catchPoint = float2(span*0.86,-0.035-0.060*pull);
        float2 muzzle = float2(span*0.11,-0.12);
        float2 hook = lerp(muzzle,catchPoint,shoot);
        float tether = relic32Segment(q,muzzle,hook);
        float barbs = min(relic32Segment(q,hook-float2(0.22,0.018),hook),
                          relic32Segment(q,hook-float2(0.035,0.20),hook));
        float hitch = relic32Pulse(t,0.10,0.24,0.59,0.79);
        float base = relic32Line(x-span*0.75,span*0.18,aa);
        float taut = smoothstep(0.36,0.53,t)*(1-smoothstep(0.59,0.79,t));
        float returnLead = relic32Segment(q,catchPoint,float2(1.015*span,lerp(0.13,catchPoint.y,taut)));
        float endStroke = base*relic32Line(y-catchPoint.y,0.081,aa);
        light = max(hitch*relic32Line(barbs,0.081,aa),pull*max(endStroke,relic32Line(returnLead,0.060,aa)));
        float chase = relic32Line(x-span*lerp(0.06,0.85,smoothstep(0.42,0.61,t)),0.20,aa);
        light = max(light,hitch*relic32Line(tether,0.066,aa)*(0.23+0.77*chase));
        cut = pull*base*relic32Line(y+0.035,0.10,aa);
        bright = float3(0.51,1,0.53);
        shade = float3(0.35,0.31,0.15);
        hair = max(hitch*relic32Line(barbs,0.060,aa),pull*max(base*relic32Line(y-catchPoint.y,0.067,aa),relic32Line(returnLead,0.072,aa))*1.37);
    }
    else if (mode == 47) // Touhou_Monorail - charge slugs compress into a single straight discharge
    {
        // The vertical core in dan charges and holds; the plate runs its rail with the point leaving at .55.
        float fill = smoothstep(0.06,0.36,t);
        float mast = relic32Line(x-0.245*span,0.093,aa)*relic32Line(y-0.11,0.36,aa);
        float charge = relic32Pulse(t,0.04,0.19,0.40,0.47)*smoothstep(0.42-0.81*fill,0.51-0.81*fill,y);
        float send = smoothstep(0.412,0.55,t);
        float axis = y-0.247;
        float bolt = x-lerp(0.247,1.03,send)*span;
        float fire = relic32Pulse(t,0.40,0.436,0.54,0.57);
        float ray = relic32Line(axis,0.088,aa)*relic32Line(bolt+0.14,0.24,aa);
        light = max(charge*mast,fire*ray);
        float spent = relic32Pulse(t,0.52,0.56,0.63,0.73);
        cut = max(fire*relic32Line(bolt+0.32,0.27,aa)*relic32Line(axis,0.09,aa),
                  spent*mast*0.76);
        bright = lerp(float3(0.65,0.94,1.0),float3(0.94,1,1),fire);
        shade = float3(0.17,0.29,0.38);
        hair = max(charge*mast*0.42,fire*ray*1.10);
    }
    else // 48 OOP1_KE - pistol recoil, hammer impact, then the sword in the stone
    {
        trailOpacity = 0.69;
        // The document changes form every third; the attack peaks at local phase .66.
        float state = min(2.0,floor(3*t));
        float u = frac(3*t);
        float lift = smoothstep(0.55,0.66,u)*(1-smoothstep(0.66,0.88,u));
        float imprint = relic32Pulse(u,0.07,0.23,0.72,0.97);
        float2 local;
        float silhouette, edge, stamp;
        if (state < 0.5)
        {
            local = q-float2(0.136*span-0.105*lift,-0.044);
            float barrel = relic32Segment(local,float2(-0.28,-0.13),float2(0.27,-0.13));
            float grip = relic32Segment(local,float2(-0.13,-0.12),float2(-0.23,0.22));
            silhouette = min(barrel,grip);
            stamp = relic32Line(local.x,0.39,aa)*relic32Line(local.y,0.27,aa);
            edge = max(relic32Line(barrel,0.084,aa),
                       lift*relic32Line(length(local-float2(0.34,-0.13)),0.121,aa));
            bright = float3(1,0.86,0.57);
        }
        else if (state < 1.5)
        {
            local = q-float2(0.371*span,-0.13+0.18*lift);
            float head = max(abs(local.x)-0.28,abs(local.y+0.07)-0.08);
            float handle = relic32Segment(local,float2(0,0),float2(-0.08,0.35));
            silhouette = min(max(0,head),handle);
            stamp = relic32Line(local.x,0.39,aa)*relic32Line(local.y,0.35,aa);
            edge = max(1.0-smoothstep(0.0,0.066,head),0.67*relic32Line(handle,0.068,aa));
            bright = float3(0.60,0.96,1);
        }
        else
        {
            local = q-float2(0.881*span,0.025-0.09*lift);
            float blade = relic32Segment(local,float2(0,0.18),float2(0,-0.37));
            float guard = relic32Segment(local,float2(-0.19,0.14),float2(0.19,0.14));
            silhouette = min(blade,guard);
            stamp = relic32Line(local.x,0.28,aa)*relic32Line(local.y,0.41,aa);
            edge = max(relic32Line(blade,0.071,aa),relic32Line(guard,0.065,aa));
            bright = float3(0.95,1,0.77);
        }
        light = imprint*edge;
        cut = imprint*max(0.76*stamp,relic32Line(silhouette,0.132,aa));
        shade = float3(0.16,0.34,0.38);
        hair = imprint*edge*(0.70+0.53*lift);
    }

    ink = saturate(max(light,cut));
    color = saturate(lerp(shade,bright,saturate(light/max(ink,0.0001))));
    // Keep exposed linework in the counters and at most two pixels off the name.
    float2 outside = max(-p,p-float2(w,h));
    trail = saturate(hair)*trailOpacity*(1-smoothstep(0.3,2.0,max(outside.x,outside.y)));
}
#endif
