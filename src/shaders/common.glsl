#version 450
// ---- shared by every shader ------------------------------------------------
layout(location=0) uniform vec4 U[18];
layout(binding=0) uniform sampler2D tNoise;   // 256x256 random, R = h(x,y), G = h(x-37,y-239), B, A
layout(binding=1) uniform sampler2D tText;
layout(binding=2) uniform sampler2D tScene;
layout(binding=3) uniform sampler2D tHist;
layout(binding=4) uniform sampler2D tCur;
layout(binding=5) uniform sampler2D tPost;
layout(binding=6) uniform sampler2D tBloom;
layout(binding=15) uniform sampler2D tSrc;

#define RES   U[0].xy   // internal resolution
#define TIME  U[0].z    // seconds since start
#define BEAT  U[0].w    // beats since start (150 BPM), float
#define SHOTT U[1].x    // seconds since start of this shot
#define SHOTP U[1].y    // shot progress 0..1
#define SCT   U[1].z    // seconds since start of this scene
#define SHOTI U[1].w    // index of the shot within the scene (float)
#define KICK  U[2].x    // envelopes 0..1 from the synth
#define SNARE U[2].y
#define HAT   U[2].z
#define BASS  U[2].w
#define LEAD  U[3].x
#define PAD   U[3].y
#define BELL  U[3].z
#define RISE  U[3].w
#define CAM   U[4].xyz  // camera position
#define FOC   U[4].w    // focal length
#define CR    U[5].xyz  // camera right
#define CU    U[6].xyz  // camera up
#define CF    U[7].xyz  // camera forward
#define SCP   U[7].w    // scene progress 0..1
#define PA    U[12].x   // free parameters from the shot list
#define PB    U[12].y
#define FDIST U[12].z   // focus distance
#define APER  U[12].w
#define FAR   1000.

const float PI = 3.14159265;

mat2 rot(float a){ float c=cos(a), s=sin(a); return mat2(c,-s,s,c); }
float sat(float x){ return clamp(x,0.,1.); }
float h11(float p){ p=fract(p*.1031); p*=p+33.33; p*=p+p; return fract(p); }
float h21(vec2 p){ vec3 q=fract(p.xyx*.1031); q+=dot(q,q.yzx+33.33); return fract((q.x+q.y)*q.z); }
vec3 h31(float p){ vec3 q=fract(p*vec3(.1031,.1030,.0973)); q+=dot(q,q.yzx+33.33); return fract((q.xxy+q.yzz)*q.zyx); }
vec3 h32(vec2 p){ vec3 q=fract(p.xyx*vec3(.1031,.1030,.0973)); q+=dot(q,q.yxz+33.33); return fract((q.xxy+q.yzz)*q.zyx); }

// value noise, one texture fetch, 0..1. Good for textures and fog, too coarse for close-up terrain.
float noise(vec3 x){
  vec3 p=floor(x), f=fract(x); f=f*f*(3.-2.*f);
  vec2 r=textureLod(tNoise,(p.xy+vec2(37,239)*p.z+f.xy+.5)/256.,0.).yx;
  return mix(r.x,r.y,f.z);
}
float noise(vec2 x){ vec2 p=floor(x), f=fract(x); f=f*f*(3.-2.*f); return textureLod(tNoise,(p+f+.5)/256.,0.).x; }
float fbm(vec3 p){ float a=.5,s=0.; for(int i=0;i<5;i++){ s+=a*noise(p); p=p*2.03+17.1; a*=.5; } return s; }
float fbm(vec2 p){ float a=.5,s=0.; for(int i=0;i<5;i++){ s+=a*noise(p); p=mat2(1.6,1.2,-1.2,1.6)*p+17.1; a*=.5; } return s; }
float smin(float a,float b,float k){ float h=max(k-abs(a-b),0.)/k; return min(a,b)-h*h*k*.25; }
float smax(float a,float b,float k){ return -smin(-a,-b,k); }
float sdBox(vec3 p,vec3 b){ p=abs(p)-b; return length(max(p,0.))+min(max(p.x,max(p.y,p.z)),0.); }
float sdBox(vec2 p,vec2 b){ p=abs(p)-b; return length(max(p,0.))+min(max(p.x,p.y),0.); }
float sdCaps(vec3 p,vec3 a,vec3 b,float r){ p-=a; b-=a; return length(p-b*sat(dot(p,b)/dot(b,b)))-r; }
float sdCyl(vec3 p,float r,float h){ vec2 d=vec2(length(p.xz)-r,abs(p.y)-h); return min(max(d.x,d.y),0.)+length(max(d,0.)); }
float sdTorus(vec3 p,float R,float r){ return length(vec2(length(p.xz)-R,p.y))-r; }
