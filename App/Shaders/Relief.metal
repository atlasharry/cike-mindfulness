#include <metal_stdlib>
using namespace metal;

// All dimensions refer to the same 300-unit stage, not to display pixels.
struct Relief {
    float4 frame;       // foreground seconds, drawable width & height, dark appearance
    float4 touch;       // position, contact load, luminosity
    float4 wave;        // origin, age, energy
    float4 dynamics;    // displacement, speed, breath opening
    float4 rotation;    // retained unit quaternion, independent of contact load
    uint4 model;        // scene, part, tessellation
};

enum Shape : uint { Hands, Feet, Sound, Sight, Breath, Emotion, Pool, Rain, Tide, Reeds };
enum Part : uint { Form, Pearl, Inner };
constant float pi = M_PI_F;
constant float tau = 2.0f * M_PI_F;

float sq(float a) { return a * a; }
float2 spin(float2 p, float a) {
    float c;
    float s = sincos(a, c);
    return float2(p.x*c-p.y*s, p.x*s+p.y*c);
}
float3 lens(float2 uv) {
    float a = tau*uv.x, b = pi*(uv.y-0.5);
    return float3(cos(b)*cos(a),cos(b)*sin(a),sin(b));
}
float2 grid(uint id, constant Relief &s) {
    uint stride = s.model.z+1;
    return float2(id%stride,id/stride) / float2(s.model.zw);
}

// Each leaf has a cupped underside, a turned lip and a slightly different
// hinge. Both rows finish the movement at the same breath reversal.
float3 flower(float2 uv, uint i, bool inner, constant Relief &s) {
    float t = s.frame.x;
    float slot = float(i)*pi*0.25;
    float delay = sin(slot + (inner ? 1.9 : 0.0));
    float f = s.dynamics.w;
    float open = f + 0.28*delay*f*(1-f);
    float u = 0.5-0.5*cos(pi*uv.x);
    float v = uv.y*2-1;
    float rim = sin(pi*uv.x) * (0.65+0.61*u);
    float fold = 0.054*sin(t*0.76+slot) + (inner ? 0.05 : 0.01);
    float radius = inner ? 42+29*open : 76+38*open;
    float width = inner ? 23+10*open : 36+12*open;
    float x = (inner ? 4.0 : 5.0)+radius*u + rim*rim*v*5;
    float y = width*rim*v + (0.18-0.105*open)*radius*u*u;
    float z = inner ? 6.0 : -16.0;
    z += (inner ? 48-23*open : 58-53*open)*u;
    z += rim*(width*(0.34*v*v + (0.47+fold)*v - 0.20 + 0.036*exp(-sq(v*5)))
             + 1.55*cos(5.4*u+slot*2.1));
    z += (inner ? 2.0 : 3.6)*sin(slot*3.0+t*0.55)*u*u;
    z -= (inner ? 8.0 : 11.0)*powr(u,5.0);
    float turn = slot + (inner ? 0.28 : 0.0) - 0.13*sin(t*0.34) + 0.17*open;
    float3 p = float3(spin(float2(x,y),turn),z);
    return p;
}

float3 palms(float2 uv, uint i, constant Relief &s) {
    float t = s.frame.x, side = i%2 == 0 ? -1 : 1;
    float j = float(i/2);
    float f = 0.5+0.5*sin(t*0.64-j*0.32+0.18*side);
    f *= 1-0.19*s.touch.z;
    f += 0.09*side*s.touch.x/90*s.touch.z;
    float u = 0.5-0.5*cos(pi*uv.x), v = 2*uv.y-1;
    float lobe = sin(pi*uv.x);
    float width = (35.0+3.1*j)*lobe*(0.50+0.69*u)*smoothstep(0.0f,0.13f,u);
    float rise = 96+22*j-(27-6*j)*f;
    float roll = 0.28+j*0.21+0.23*cos(3.4*u);
    float x = 0.24+u*(56+37*f-16*j)+lobe*lobe*(22+7*j);
    float y = -72 + u*rise;
    float z = (40 - j*26 + 13*lobe - u*(10.0+2*j))*smoothstep(0.0f,0.43f,u);
    float2 tilt = spin(float2(v*width,-11*v*v*lobe),roll);
    x += tilt.x;
    z += tilt.y;
    y += width*v*(0.24+0.11*j-0.31*u);
    return float3(x*side,y+6.2*sin(t*0.61),z);
}

// The cross-section of a ribbon turns in space. As the folds pass in front
// of one another the silhouette, thickness and cast shadow change together.
float3 ribbon(float2 uv, constant Relief &s) {
    float t = s.frame.x;
    float a = uv.x*tau;
    float b = uv.y*tau;
    float shift=t*0.51+s.dynamics.x*s.touch.z*0.002;
    float2 cut=spin(float2((40+5*cos(a*3-shift))*cos(b),6*sin(b)),a*0.5+shift);
    float r=70+9*sin(2*a+shift*0.67) + cut.x;
    float3 p=float3(r*cos(a),r*sin(a),cut.y + 35*cos(2*a+shift));
    p.yz=spin(p.yz,0.34*sin(shift)+0.21);
    p.xy=spin(p.xy,-0.29+0.15*sin(t*0.38));
    return p;
}

// Three water-worn stones take turns receiving the weight above them.
// A point on a higher stone lags slightly behind the lower neighbour.
float3 balance(float2 uv, uint i, constant Relief &s) {
    const float3 scale[3]={float3(95,25,56),float3(69,24,48),float3(42,23,36)};
    const float level[3]={-55.0,0.5,56.0};
    const float lateral[3]={-7.0,11.0,-7.5};
    float t = s.frame.x;
    float phase = t*0.81-0.62*i;
    float a = tau*uv.x, b=pi*(uv.y-0.5);
    float u = cos(b);
    float3 p=float3(u*cos(a),sin(b),u*sin(a));
    p*=scale[i];
    p.y+=u*u*(1.9*sin(a*2+float(i))+1.5*cos(3*a+float(i)))+3.5*u*cos(a+1.4*i);
    p.y-=3*smoothstep(0.0f,1.0f,p.x/55)*sin(b);
    p.x+=u*4*cos(b*2+float(i))*sin(a)+10.8*sin(b);
    p.x*=1+0.067*sin(3*a+float(i)*2)*u;
    p.y+=1.65*cos(a*3+float(i))*u*u + (3.9-2.0*i)*cos(a+0.8*i)*u*sin(b);
    p.xy=spin(p.xy,0.08*sin(phase)+0.038*cos(t*0.39+float(i)*2));
    p.xz=spin(p.xz,0.13*cos(phase*0.63 + i));
    p.yz=spin(p.yz,0.14);
    p.x+=lateral[i]+(6+6*i)*sin(phase*0.71);
    p.y+=level[i]+(2.4+2.0*i)*cos(phase);
    p.z+=float(i)*(-5.0);
    return p;
}

// Short travelling waves run across a thin curved diaphragm.
float3 diaphragm(float2 uv, constant Relief &s) {
    float t=s.frame.x, a=uv.x*tau, r=uv.y;
    float wave = 21*r-1.92*t+0.65*r*sin(3*a+0.43*t);
    float radius = 0.1+r*(108+2.5*sin(3*a+t*0.56)+2*cos(5*a-t*0.5));
    float z = (7-2*r)*cos(wave)+r*(4*sin(3*a+t*0.44+1.2*r)+3*cos(2*a-0.64*t));
    z+= 15*(r*r-0.43);
    float3 p=float3(radius*cos(a),radius*sin(a),z);
    p.yz=spin(p.yz,0.52+0.19*cos(0.60*t));
    p.xy=spin(p.xy,-0.093*sin(0.48*t));
    return p;
}

float3 aperture(float2 uv, uint i, constant Relief &s) {
    float t = s.frame.x, u = uv.x, v = uv.y;
    float span=0.82+0.16*sin(pi*u);
    float a=(float(i)+(v-0.5)*1.37*span)*tau/5 + 1.38*u-0.21*sin(t*0.49);
    float height=sin(t*0.52+float(i)*2.51);
    float r0=24+10*sin(0.63*t)+4*s.touch.z;
    float r=r0+u*(101-r0+5*height)+5*sin(pi*u)-(2*u-1)*(11*sq(2*v-1)+3*sq(sq(2*v-1)));
    float z = (33*(v-0.5)+18*sq(2*v-1))*span;
    z += 18*cos(u*pi-0.56)+9*sin(pi*u)*sin(v*5+t*0.65);
    z += 6*height*u + 5*sin(3*a+t*0.7);
    return float3(r*cos(a),r*sin(a),z);
}

// Rain, shore and breeze share the same material and contact calculation
// as the six practices. Each drop and its wave have exactly one phase.
float3 rainPoint(uint i, constant Relief &s) {
    const float x[7]={-3,-59,71,-95,22,57,-28};
    const float y[7]={-28,2,-16,-38,13,-47,-56};
    float phase = fract(s.frame.x/(3.6+0.29*float(i))+0.41*float(i)+0.14);
    return float3(x[i],y[i],phase);
}
float3 water(float2 uv, constant Relief &s) {
    float t=s.frame.x;
    float2 p=(uv-0.5)*float2(446,208);
    if(s.model.x==Tide) {
        float z=34*sin(p.x*0.028-t*0.72+uv.y*3.2)+18*sin(p.y*0.054+t*0.92+p.x*0.021);
        z+=6*sin(p.x*0.043+p.y*0.068-1.01*t);
        return float3(p.x,p.y*0.50+z*0.78,p.y*(-0.69)+z*0.56);
    }
    // The fine water gradient is evaluated per fragment so individual
    // raindrops do not break into tessellation-sized steps near the shore.
    return float3(p.x,p.y-23,-72-(p.y+23)*1.1);
}

float3 reeds(float2 uv, uint i, constant Relief &s) {
    const float x[6]={-74,-40,-8,12,32,69};
    const float lengths[6]={113,169,129,191,151,114};
    float t=s.frame.x, j=float(i);
    float u=0.5-0.5*cos(pi*uv.x), v=2*uv.y-1;
    float phase=0.84*t-j*0.52-u*1.28;
    float turn=1.06*u-0.49+0.52*sin(phase+0.84*j);
    float blade=sin(pi*uv.x)*smoothstep(0.0f,0.54f,u+0.01f);
    float2 section=spin(float2((11+float(i%3)*2.7)*v,6*v*v-4*abs(v)),turn)*blade;
    float bend=11*sin(pi*u+0.7*j)+21*u+29*u*u*sin(phase)+13*u*sin(phase+0.2*j);
    return float3(x[i]+bend+section.x,
                  -81+u*lengths[i]+6*u*u*cos(1.26*phase)+10*v*blade,
                  -25+9*j+17*sin(phase*0.81+u*2)+section.y);
}
float3 body(float2 uv, uint i, uint part, constant Relief &s) {
    switch (s.model.x) {
        case Hands: return palms(uv,i,s);
        case Feet: return balance(uv,i,s);
        case Sound: return diaphragm(uv,s);
        case Sight: return aperture(uv,i,s);
        case Breath: return flower(uv,i,part==Inner,s);
        case Emotion: return ribbon(uv,s);
        case Reeds: return reeds(uv,i,s);
        default: return water(uv,s);
    }
}

float3 form(float2 uv, uint i, constant Relief &s) {
    float t=s.frame.x;
    if (s.model.y == Pearl) {
        float radius=10;
        float3 c=float3(0,0,28);
        switch (s.model.x) {
            case Breath: radius=9.6+s.dynamics.w*2.8; c.z=12; break;
            case Hands: radius=15; c.y=8+8*sin(0.62*t); c.z=4; break;
            case Sight: radius=13.4; c=float3(3*sin(t*0.71),4*cos(t*0.45),6); break;
            case Sound: radius=10; c.z=19+5*sin(1.5*t); break;
            case Pool: radius=22; c=float3(0,21+9*sin(t*0.83),8); break;
            case Rain: {
                float3 drop=rainPoint(i,s);
                float u=min(1.0f,drop.z/0.26);
                radius=mix(2.85f,4.6f,float(i<3))*smoothstep(0.0f,0.19f,u)*(1-smoothstep(0.95f,1.0f,u));
                c=float3(drop.x,drop.y+116*(1-u*u),30);
                float3 bead=lens(uv);
                bead.y*=1+0.31*u;
                bead.xz*=1-0.15*bead.y*u;
                return c*(1-30.0/1800.0)+radius*bead;
            }
        }
        return c+radius*lens(uv);
    }
    return body(uv,i,s.model.y,s);
}

float reliefRipple(float2 p,constant Relief &s) {
    if (s.wave.z>=2.0 || s.wave.w<=0) return 0;
    float t = max(0.0f,s.wave.z);
    float x = length(p-s.wave.xy)-t*122;
    float train = exp(-sq(x/35.0))*cos(x*0.087);
    return train*s.wave.w*smoothstep(0.0f,0.095f,t)*(1-smoothstep(0.0f,1.95f,t));
}

float3 orient(float3 p, float4 q) {
    return p+2*cross(q.xyz,cross(q.xyz,p)+p*q.w);
}

float3 vertexPoint(float2 uv, uint i, constant Relief &s) {
    float3 p=form(uv,i,s);
    float t=s.frame.x;
    float force = s.touch.z;
    float2 drag = s.dynamics.xy;
    if (s.model.x<Pool) {
        float swing=s.model.x==Breath ? 0.11 : s.model.x==Feet ? 0.042 : s.model.x==Sound ? 0.05 : 0.12;
        p.xz = spin(p.xz,swing*sin(t*0.52+0.5));
        p.yz = spin(p.yz,0.105+swing*0.75*cos(t*0.47));
        p.y+=2.9*sin(t*0.72);
    }
    if((s.model.x==Pool || s.model.x==Rain) && s.model.y==Form) return p;
    // Keep the user's orientation through every release. Local pressure
    // only bends the surface; it can never own the rotation of the object.
    if (s.model.x < Pool || s.model.x==Reeds) p=orient(p,s.rotation);
    if (s.model.x==Feet) {
        float j=float(i);
        float response=reliefRipple(float2(0,-55+55.5*j),s);
        p.y+=response*(0.45+j*0.22)-force*0.68*j;
        return p;
    }
    if(s.model.x==Tide) {
        p.xz=spin(p.xz,0.08*s.rotation.x);
        p.yz=spin(p.yz,0.16*s.rotation.y);
    }
    if (s.model.x==Pool && s.model.y==Pearl) {
        p.y-=force*13;
        p.x+=force*drag.x*0.28;
        return p;
    }
    if (s.model.x==Rain && s.model.y==Pearl) return p;
    float2 delta=p.xy-s.touch.xy;
    float r2=dot(delta,delta);
    float near=exp(-r2*0.00052);
    float broad=exp(-r2*0.000091);
    float impulse=reliefRipple(p.xy,s);
    p.z += (4*broad-14*near)*force + 4.5*impulse;
    p.xy += (drag*0.026*broad-delta*0.068*near)*force;
    p.xy += 0.018*(p.xy-s.wave.xy)*impulse;
    if (s.model.x==Sound && s.model.y==Form) {
        p.z+=4.5*force*cos(0.183*sqrt(r2)-3.7*t)*broad;
    } else if(s.model.x==Tide) {
        p.y+=(2.8*broad-10.5*near)*force+4*impulse;
    } else if(s.model.x==Reeds) {
        p.x+=force*drag.x*(0.15+0.17*broad)*smoothstep(-63.0f,85.0f,p.y);
    }
    return p;
}

struct ReliefVertex {
    float4 position [[position]];
    float3 p [[centroid_perspective]];
    float3 normal [[centroid_perspective]];
    float2 uv [[centroid_perspective]];
    float seed [[flat]];
};
constant float3 key = float3(-0.536,0.672,0.510);

float3 keyProjection(float3 p) {
    float3 across=normalize(float3(key.z,0,-key.x));
    return float3(dot(across,p),dot(cross(key,across),p),dot(key,p));
}

vertex float4 reliefLight(uint id [[vertex_id]], uint i [[instance_id]], constant Relief &s [[buffer(0)]]) {
    float3 p=keyProjection(vertexPoint(grid(id,s),i,s));
    return float4(p.xy/168.0,0.5-p.z/520.0,1);
}

vertex ReliefVertex reliefSurface(uint id [[vertex_id]], uint i [[instance_id]], constant Relief &s [[buffer(0)]]) {
    float2 uv=grid(id,s);
    float3 p=vertexPoint(uv,i,s);
    float2 q=clamp(uv,0.0015f,0.9985f);
    float3 origin=vertexPoint(q,i,s);
    float3 du=vertexPoint(q+float2(0.00085,0),i,s)-origin;
    float3 dv=vertexPoint(q+float2(0,0.00085),i,s)-origin;
    float3 n=cross(du,dv);
    float2 ratio=min(s.frame.y,s.frame.z)/s.frame.yz;
    float distance = s.model.x>=Pool && s.model.x<=Tide ? 1800.0 : 820.0;
    float projection=1.0-p.z/distance;
    return {float4(p.xy*ratio/150.0,(0.5-p.z/520.0)*projection,projection),
            p,normalize(n+float3(0,0,1.e-13)),uv,float(i)};
}

// Two moments of distance from the key light, blurred before comparison.
// Centred light-space coordinates retain precision in a compact half texture.
kernel void reliefDistribution(depth2d<float,access::read> light [[texture(0)]],
                               texture2d<half,access::write> dst [[texture(1)]],
                               uint2 xy [[thread_position_in_grid]]) {
    int w=int(light.get_width())-1;
    float2 sum=0;
    float weight=0;
    for(int i=-8;i<=8;i++) {
        float v=(light.read(uint2(clamp(int(xy.x)+i,0,w),xy.y))-0.5)*2;
        float k=exp(-float(i*i)*0.047);
        sum+=float2(v,v*v)*k;
        weight+=k;
    }
    dst.write(half4(half2(sum/weight),0,0),xy);
}

kernel void reliefDiffuse(texture2d<half,access::read> src [[texture(0)]],
                          texture2d<half,access::write> dst [[texture(1)]],
                          uint2 xy [[thread_position_in_grid]]) {
    int h=int(src.get_height())-1;
    float2 sum=0;
    float weight=0;
    for(int i=-8;i<=8;i++) {
        float k=exp(-float(i*i)*0.047);
        sum+=float2(src.read(uint2(xy.x,clamp(int(xy.y)+i,0,h))).rg)*k;
        weight+=k;
    }
    dst.write(half4(half2(sum/weight),0,0),xy);
}

constant constexpr sampler linearSampler(filter::linear,address::clamp_to_edge);

float occlusion(float3 p, texture2d<half> moments) {
    float3 projection=keyProjection(p);
    float2 uv=0.5+projection.xy*float2(1,-1)/336;
    float2 pair=float2(moments.sample(linearSampler,uv).rg);
    float variance=max(0.00021f,pair.y-pair.x*pair.x);
    float dz=max(0.0f,-projection.z/260.0f-pair.x-0.007f);
    return smoothstep(0.01f,0.95f,dz*dz/(dz*dz+variance));
}

fragment half4 reliefDensity(ReliefVertex v [[stage_in]], constant Relief &s [[buffer(0)]]) {
    float3 n=normalize(v.normal);
    if(n.z<0) n=-n;
    float depth=clamp(0.43+sq(1-n.z)*1.17,0.14f,1.0f);
    if (s.model.y==Pearl) depth=0.74;
    float c=0.45+0.45*dot(n,key);
    return half4(depth,depth*c,depth*(v.p.z/300+0.5),1.0);
}

float3 paper(bool night) {
    return night ? float3(40,43,48)/255 : float3(254,252,247)/255;
}

vertex float4 reliefPlane(uint id [[vertex_id]]) {
    return float4(float2(id==2 ? 3 : -1,id==1 ? 3 : -1),0.999,1);
}
fragment half4 reliefAtmosphere(float4 coord [[position]], constant Relief &s [[buffer(0)]]) {
    float2 p=(coord.xy-0.5*s.frame.yz)*float2(300,-300)/min(s.frame.y,s.frame.z);
    bool night=s.frame.w>0.5;
    float t=s.frame.x;
    float decay=1-smoothstep(106.0f,149.0f,length(p));
    float field=exp(-dot(p,p)/14200)*decay;
    float3 ink=night ? float3(0.62,0.68,0.71) : float3(0.69,0.59,0.45);
    float density=0.059*field;
    if(s.model.x<Pool) {
        float center=s.model.x==Hands ? -82.0 : -106.0;
        float floating=exp(-sq((p.x-4*sin(t*0.63))/58)-sq((p.y-center)/13));
        density += 0.067*floating*(0.75+0.25*cos(t*0.72));
    }
    float d=length(p-s.touch.xy);
    float wake=reliefRipple(p,s);
    float3 color=ink*density;
    float alpha=density;
    float glow=(0.23*s.touch.w*exp(-d*d/515)+0.073*abs(wake))*decay;
    color+=mix(float3(0.79,0.77,0.66),float3(1,1,0.95),float(night || wake>0))*glow;
    alpha+=glow;
    return half4(half3(color),half(alpha));
}

// Height and the two spatial derivatives of a single spreading wave.
// Evaluate the slope analytically so it stays continuous between pixel quads,
// even on the oblique edge of a small raindrop.
float3 radialWave(float2 offset, float squeeze, float phase, float frequency, float centre,
                  float width, float damping, float gain) {
    float2 q=offset*float2(1,squeeze);
    float r=max(0.01f,length(q));
    float d=r-centre;
    float envelope=gain*exp(-sq(d/width)-r*damping);
    float a=r*frequency+phase;
    float c;
    float h=sincos(a,c);
    float slope=envelope*(frequency*c-h*(damping+2*d/sq(width)));
    return float3(envelope*h, slope*q*float2(1,squeeze)/r);
}
float3 poolWave(float2 p,constant Relief &s) {
    float t=s.frame.x;
    float2 offset=p+float2(-0.21*s.dynamics.x*s.touch.z,24);
    float3 height=radialWave(offset,3.45,-2.05*t,0.142,52,109,0.009,1.58);
    height+=radialWave(offset,3.45,1.62-2.05*t,0.256,38,55,0.009,0.28);
    return height*smoothstep(0.0f,18.0f,length(offset*float2(1,3.45)));
}
float3 rainWave(float2 p,constant Relief &s) {
    float3 h=0;
    for(uint i=0;i<7;i++) {
        float3 drop=rainPoint(i,s);
        float phase=drop.z-0.26;
        if(phase<0.0 || phase>0.68) continue;
        float2 offset=p-drop.xy;
        float travelled=phase*114;
        float amp=smoothstep(0.0f,0.034f,phase)*(1-smoothstep(0.034f,0.68f,phase));
        h+=radialWave(offset,3.46,pi*0.5-0.32*travelled,0.32,travelled,17,0.004,amp*0.97);
    }
    return h;
}
half4 liquid(float2 point,constant Relief &s) {
    bool night=s.frame.w>0.5;
    bool pool=s.model.x==Pool;
    float t=s.frame.x;
    float unit=300/min(s.frame.y,s.frame.z);
    float2 p=(point-0.5*s.frame.yz)*float2(unit,-unit);
    float3 field=pool ? poolWave(p,s) : rainWave(p,s);
    if(s.wave.z<2.0 && s.wave.w>0) {
        float radius=s.wave.z*111;
        float gain=s.wave.w*smoothstep(0.0f,0.11f,s.wave.z)*(1-smoothstep(0.12f,1.9f,s.wave.z));
        field+=radialWave(p-s.wave.xy,2.85,pi*0.5-radius*0.24,0.24,radius,29,0.002,1.82*gain);
    }
    if(s.touch.z>0.002) {
        field+=radialWave(p-s.touch.xy,2.7,pi*0.5-t*3.7,0.185,0.0,42.0,0,1.54*s.touch.z);
    }
    float2 slope=field.yz;
    float3 n=normalize(float3(-slope.x,0.78-slope.y*0.33,0.57+slope.y*0.5));
    float3 reflection=reflect(float3(0,0,-1),n);
    float horizon=0.5+0.5*tanh(2.6*(reflection.z+0.32)+reflection.x);
    float3 bright=night ? float3(0.57,0.72,0.86) : float3(1.0,1.0,0.98);
    float3 dark=night ? float3(0.015,0.026,0.056) : float3(0.23,0.424,0.555);
    float3 c=mix(dark,bright,horizon);
    float glitter=powr(saturate(dot(reflection,normalize(float3(-0.31,1,0.46)))),17.0);
    c=mix(c,float3(1,1,0.96),glitter*0.80);
    float contrast=0.48*smoothstep(0.0f,0.355f,length(slope))+0.09*saturate(abs(field.x));
    float base=0.07;
    if(pool) {
        float2 r=float2(p.x+14*slope.x-0.28*s.dynamics.x*s.touch.z,
                        p.y+35-9*slope.y+3.9*sin(0.83*t));
        float shadow=exp(-sq(r.x/26)-sq((p.y+25)/6));
        float mirror=exp(-sq(r.x/19)-sq(r.y/15));
        c=mix(c,mix(dark,bright,0.34+0.38*cos(r.y*0.22)),mirror);
        c=mix(c,dark,0.38*shadow);
        base+=0.35*mirror+0.31*shadow;
    }
    float fade=exp(-sq(p.x/145)-sq((p.y+24)/55));
    fade*=1-smoothstep(0.32f,0.48f,abs((p.y+22)/190));
    fade*=1-smoothstep(0.80f,1.0f,abs(p.x)/(0.5*s.frame.y*unit));
    float alpha=saturate(contrast+base)*fade;
    return half4(half3(c*alpha),half(alpha));
}

fragment half4 reliefMaterial(ReliefVertex v [[stage_in]], constant Relief &s [[buffer(0)]],
                              texture2d<half> shadow [[texture(0)]],
                              texture2d<half> density [[texture(1)]]) {
    bool night=s.frame.w>0.5;
    uint model=s.model.x;
    bool drop=s.model.y==Pearl;
    bool waterSurface=(model==Rain || model==Pool) && !drop;
    if (waterSurface) return liquid(v.position.xy,s);
    float3 p=v.p;
    float3 view=normalize(float3(0,0,820)-p);
    float3 n=normalize(v.normal);
    if(dot(n,view)<0) n=-n;
    float nv=saturate(dot(n,view));
    float nl=dot(n,key);
    float3 reflected=reflect(-view,n);
    float rim=powr(1-nv,2.35);
    float shade=occlusion(p,shadow);
    float keyLight=0.5+0.5*nl;
    float softbox=powr(saturate(dot(n,normalize(view+key))),29.0);
    float sky=powr(saturate(dot(n,normalize(view+float3(0.87,0.12,0.15)))),20.0);
    float back=powr(saturate(dot(n,normalize(float3(0.3,-0.8,0.45)))),11.0);
    float edge=exp(-sq((reflected.y+0.315*reflected.x-0.71)*13.0))*smoothstep(-0.6f,0.64f,reflected.z);
    // Tinted porcelain. Tonal families stay muted in the shadows;
    // the same soft ivory light ties the six forms and quiet scenes together.
    const float3 mid[10] = {
        float3(0.92,0.75,0.61), float3(0.86,0.77,0.61), float3(0.63,0.81,0.90),
        float3(0.802,0.856,0.655), float3(0.96,0.787,0.808), float3(0.60,0.827,0.878),
        float3(0.53,0.80,0.84),float3(0.56,0.77,0.87),float3(0.54,0.78,0.9),float3(0.60,0.81,0.68)
    };
    const float3 accent[10] = {
        float3(1,0.90,0.78),float3(0.99,0.906,0.737),float3(0.811,0.918,0.978),
        float3(0.935,0.966,0.814),float3(1,0.891,0.892),float3(0.80,0.957,0.967),
        float3(0.80,0.946,0.958),float3(0.77,0.91,0.98),float3(0.803,0.925,0.985),float3(0.85,0.94,0.78)
    };
    float3 pigment=mid[model];
    float warmth=0.5+0.5*sin(v.seed*2.11+v.uv.y*2.0+v.uv.x*2.3);
    float3 ink=pigment*(night ? 0.31 : 0.57);
    float3 jade=pigment*(night ? 0.86 : 1.0);
    float3 ivory=mix(accent[model],float3(1,0.995,0.977),night ? 0.34 : 0.63);
    jade=mix(jade,accent[model],0.15*warmth);
    if (model==Breath && s.model.y==Inner) {
        jade=mix(jade,float3(0.995,0.817,0.788),0.56);
        ivory=mix(ivory,float3(1.0,0.919,0.899),0.51);
    }
    if (model==Sight || model==Breath || model==Emotion) {
        ink=mix(ink,accent[model],model==Emotion ? 0.25 : 0.12);
    }
    float3 white=float3(1,1,0.982);

    // Frosted transmission. Sample adjacent rays displaced toward the normal
    // so that a second petal appears softly through the first.
    float2 uv=v.position.xy/s.frame.yz;
    float2 bend=n.xy*float2(1,-1)*0.016*(1.0-0.68*nv);
    float4 stack=float4(density.sample(linearSampler,uv+bend));
    float4 near=0;
    for (uint i=0;i<6;i++) {
        float2 d=spin(float2(0.007,0),tau*i/6.0);
        near+=float4(density.sample(linearSampler,uv+bend+d));
    }
    stack=mix(stack,near/6.0,0.70);
    float thickness=stack.x;
    float ambient=clamp(stack.y/max(0.03f,thickness),0.0f,1.0f);
    float cavity=smoothstep(0.01f,0.25f,p.z/300+0.5-stack.z/max(0.03f,thickness));
    float overlap=saturate(0.36*(stack.w-1));
    float value=0.038+0.555*keyLight+0.21*ambient+0.068*nv+p.z*0.0014;
    value+=0.069*cos(0.031*p.y+0.018*p.x);
    value-=0.09*powr(1-nv,1.3);
    value -= 0.16*shade+0.093*overlap+0.032*cavity;
    value += 0.025*cos(v.seed*1.72+v.uv.y*2);
    float3 frost=mix(ink,jade,smoothstep(-0.13f,0.59f,value));
    frost=mix(frost,ivory,smoothstep(0.47f,1.06f,value));
    float optical=1-exp(-thickness*1.17);
    float opacity=0.34+0.64*optical+0.18*rim;
    if (model==Breath || model==Hands || model==Sight || model==Reeds) {
        float border=min(v.uv.y,1-v.uv.y)*max(sin(pi*v.uv.x),0.006f);
        float lip=1-smoothstep(0.0f,0.043f,border);
        float tip=smoothstep(0.72f,1.0f,v.uv.x);
        opacity+=0.17*lip-0.054*tip;
        frost=mix(frost,ivory,0.16*tip+0.07*lip);
        frost+=float3(0.011,0.007,0.003)*sin(2.5*v.uv.x+v.seed);
    }
    if (model==Breath || model==Hands || model==Reeds) {
        float u=v.uv.x, a=v.uv.y;
        float side=smoothstep(0.63f,1.0f,a);
        float backSide=1-smoothstep(0.0f,0.40f,a);
        float marrow=sin(pi*u)*(0.16+0.07*cos(4.6*a+v.seed*1.9));
        float gilt=0.035*exp(-sq(17*(a-0.38)))*sin(pi*u);
        float edgeTint=0.16*smoothstep(0.93f,1.0f,a);
        frost=mix(frost,ink,(0.2*backSide+marrow*0.80)*(1.0-0.78*smoothstep(0.5f,1.0f,u)));
        frost=mix(frost,ivory,0.145*side+edgeTint+gilt);
        frost-=0.052*(1.0-smoothstep(0.07f,0.54f,u));
    }
    if (model==Tide) opacity=0.75;
    if (model==Feet) {
        float grad=smoothstep(-0.15f,0.90f,n.y+0.46*n.z);
        float tone=clamp(0.095+0.219*v.seed+0.38*grad+0.18*nl-0.23*shade,0.0f,1.0f);
        frost=mix(ink,ivory,tone);
        float band=0.48+0.13*v.seed+0.08*sin(10.0*v.uv.x+v.seed*1.2);
        frost=mix(frost,jade,0.16*exp(-sq(20*(v.uv.y-band))));
        float vein = 0.08*sin(0.21*p.x)+0.05*sin(0.7*p.y+0.47*p.z);
        float strata = sin(0.24*p.y + p.x*0.047 + 0.12*p.z + v.seed*4 + 0.78*sin(0.096*p.x)+vein);
        frost+=0.013*strata;
        frost+=0.038*exp(-sq((strata+0.95)*7));
        frost-=frost*exp(-sq((p.x-6)/45)-sq((p.y-24)/12))*0.17;
        opacity=0.88;
    }
    if (model==Sound) {
        float r=v.uv.y;
        float phase=r*21.0-1.92*s.frame.x+0.65*r*sin(3*tau*v.uv.x+0.43*s.frame.x);
        opacity*=0.97-0.19*r+0.17*cos(phase);
        frost=mix(frost,ivory,0.32*(0.5+0.5*cos(phase)));
    }
    if (model==Breath) {
        frost=mix(frost,ink,0.10*exp(-sq(length(p.xy)/35.0)));
    }
    float3 color=mix(paper(night),frost,saturate(opacity));
    float reflectance = (0.27*softbox+0.28*edge)*(1-0.92*shade) + 0.22*sky+0.16*back;
    reflectance+=0.21*rim*(0.68+0.32*nl);
    float3 pearlTint= 0.5+0.5*cos(float3(0.28,1.29,2.4)+4.6*nv+0.4*v.seed);
    color+= 0.026*(pearlTint-0.5);
    color=mix(color,white,saturate(reflectance)*(night ? 0.75 : 0.96));
    if (drop) {
        float fall=saturate(0.30+0.15*nl-0.29*n.y+0.37*rim);
        color=mix(ink,ivory,fall);
        color=mix(color,jade,0.24*nv);
        float glint=powr(saturate(dot(n,normalize(key+view))),100.0);
        float gleam=0.93*glint+0.53*softbox+0.29*edge+0.34*sky+0.45*rim;
        gleam+=0.57*exp(-sq((nv-0.62)*8.0))*smoothstep(0.0f,0.71f,-n.y);
        color=mix(color,white,saturate(gleam));
    }
    if (!drop) {
        float angle=dot(normalize(float2(-0.61,0.79)),n.xy);
        float glimmer=powr(1-nv,5.0);
        color=mix(color,night ? ivory : ink,0.23*glimmer*(0.74-0.26*angle));
        color+=0.07*exp(-sq((nv-0.33)*13.5))*(0.62+0.38*angle);
        // A broad satin highlight breaks into two soft lobes as the cupped
        // petal turns. The underlying tint remains common to all six scenes.
        if(model==Breath || model==Hands || model==Reeds) {
            float across=2*v.uv.y-1;
            float flank=sin(pi*v.uv.x);
            float grain=(0.012*cos(14*across+3*flank+v.seed)+0.007*cos(24*across-8*flank))*flank;
            float lip=exp(-sq((abs(across)-0.963)*17));
            color += (grain+0.058*lip*(0.68+0.32*angle))*float3(0.94,0.99,0.94);
        }
        if (night) {
            float silk=0.15*powr(1-nv,0.76)+0.046*exp(-sq((nv-0.80)*19));
            color+=silk*ivory+0.03;
        }
    }
    float r=length(p.xy-s.touch.xy);
    float highlight=exp(-sq(r/36))*s.touch.w*(0.52+0.22*s.dynamics.z);
    float sheen=0.044*exp(-sq(r/38.0))*s.touch.z;
    color=mix(color,ink,sheen);
    color=mix(color,float3(0.994,0.991,0.92),highlight*0.53);
    color+=float3(0.12,0.122,0.095)*reliefRipple(p.xy,s);
    float alpha=1;
    if (model==Tide) alpha=1-smoothstep(0.075f,0.335f,abs(v.uv.x-0.5));
    if (model==Sound && !drop) alpha=1-smoothstep(0.91f,1.0f,v.uv.y);
    return half4(half3(saturate(color)*alpha),half(alpha));
}
