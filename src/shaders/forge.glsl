// the toy factory: hammers over a belt, gear train on both walls, molten rivers, iron idol at the end
//@shared
const float LEN=12.;
// hammer height: cell k strikes on every second beat, neighbours alternate
float since(float k){ return mod(BEAT+k,2.); }
float lift(float k){ float u=since(k); return 5.2*smoothstep(.2,.62,u)*(1.-pow(sat((u-1.68)/.32),2.)); }
float hit(float k){ return exp(-7.*since(k)); }
//@end
#define ZERO min(int(TIME),0)
#define IDOL 68.
float D,M=1.,gA,gB,gS,gF,TY,W=.35;     // distance, material, gear angles, margin around bounding boxes
void add(float d,float m){ if(d<D){ D=d; M=m; } }

float ell(vec3 p,vec3 s){ float k=length(p/s); return (k-1.)*min(s.x,min(s.y,s.z)); }
float box2(vec3 p,vec3 b,float r){ return sdBox(p,b-r)-r; }

// gear in the xy plane with real trapezoid teeth, n teeth on pitch radius R
float gear(vec3 p,float R,float n,float th,float h,float ho){
  float r=length(p.xy), m=R/n*1.8;
  float bd=max(r-R-m,abs(p.z)-h*1.7); if(bd>min(D,1.)) return bd;
  float an=atan(p.y,p.x)-th, a=PI/n, t=mod(an+a,2.*a)-a;
  vec2 q=r*vec2(cos(t),abs(sin(t)));
  float d=min(r-R+m*1.1,max(q.x-R-m,(q.y-R/n*1.45)*.93+(q.x-R)*.36));
  a=PI/ho; t=mod(an+a,2.*a)-a; q=r*vec2(cos(t),sin(t));
  float c=length(vec2(max(abs(q.x-R*.5)-R*.12,0.),q.y))-R*.1;
  c=min(c,length(q-vec2(R*.52,0.))-R*.2);
  d=max(d,-c);
  float w=h*(.6+.4*(smoothstep(R*.74,R*.78,r)+smoothstep(R*.3,R*.26,r)));
  vec2 e=vec2(d,abs(p.z)-w)+.03;
  d=min(max(e.x,e.y),0.)+length(max(e,0.))-.03;
  return min(d,max(r-R*.12,abs(p.z)-h*1.7));
}

float toy(vec3 p,float id){
  float ty=TY<0.?floor(h11(id*7.3+2.)*4.):TY, x=abs(p.x), d, b;
  vec3 q=vec3(x,p.yz);
  M=20.;
  if(ty<.5){                                       // present, turned to show two sides
    p.xz*=rot(-.35); q=vec3(abs(p.x),p.yz);
    d=box2(p-vec3(0,.72,0),vec3(.8,.72,.8),.05);
    b=min(box2(p-vec3(0,.73,0),vec3(.17,.75,.83),.02),box2(p-vec3(0,.73,0),vec3(.83,.75,.17),.02));
    vec3 o=q-vec3(.33,1.7,0); o.xy*=rot(-.5);
    b=min(b,length(vec2(length(o.xy*vec2(.7,1.2))-.2,max(abs(o.z)-.14,0.)))-.035);
    if(b<d){ d=b; M=21.; }
  } else if(ty<1.5){                               // nutcracker
    d=min(box2(q-vec3(.22,.1,-.08),vec3(.17,.12,.3),.05),sdCyl(p-vec3(0,2.38,0),.37+.05*(p.y-2.4),.34)-.02); M=22.;
    b=sdCaps(q,vec3(.22,.2,0),vec3(.2,.85,0),.16); if(b<d){ d=b; M=23.; }
    b=min(sdCyl(p-vec3(0,1.2,0),.4-.1*(p.y-1.2),.36)-.03,sdCaps(q,vec3(.52,1.45,0),vec3(.58,.95,-.12),.13)); if(b<d){ d=b; M=20.; }
    b=min(sdCyl(p-vec3(0,1.82,0),.3,.22)-.03,length(q-vec3(.6,.84,-.15))-.14);
    b=min(b,sdCaps(p,vec3(0,1.86,-.32),vec3(0,1.8,-.42),.07)); if(b<d){ d=b; M=24.; }
    b=min(box2(p-vec3(0,1.56,-.3),vec3(.2,.15,.1),.04),sdCaps(q,vec3(.03,1.73,-.36),vec3(.27,1.79,-.27),.05)); if(b<d){ d=b; M=25.; }
    b=min(min(sdCyl(p-vec3(0,2.06,0),.43,.04),sdCyl(p-vec3(0,.86,0),.45,.05)),length(vec3(q.x-.14,abs(p.y-1.12)-.1,p.z+.4))-.05);
    b=min(b,length(q-vec3(.5,1.52,0))-.18); if(b<d){ d=b; M=21.; }
    b=length(q-vec3(.13,1.92,-.29))-.06; if(b<d){ d=b; M=30.; }
  } else if(ty<2.5){                               // bear
    d=smin(ell(p-vec3(0,.72,0),vec3(.6,.7,.52)),length(p-vec3(0,1.6,-.05))-.47,.1);
    d=min(d,min(sdCaps(q,vec3(.5,1.05,-.1),vec3(.7,.65,-.5),.19),sdCaps(q,vec3(.32,.25,-.2),vec3(.42,.22,-.75),.22)));
    d=min(d,length(q-vec3(.36,2.,0))-.19); M=26.;
    b=min(ell(p-vec3(0,1.5,-.45),vec3(.22,.17,.17)),ell(q-vec3(.42,.24,-.93),vec3(.15,.15,.08))); if(b<d){ d=b; M=24.; }
    b=min(length(q-vec3(.17,1.72,-.43))-.07,length(p-vec3(0,1.58,-.6))-.06); if(b<d){ d=b; M=p.y<1.65?22.:30.; }
    b=min(ell(q-vec3(.17,1.17,-.46),vec3(.17,.12,.07)),length(p-vec3(0,1.17,-.5))-.07); if(b<d){ d=b; M=20.; }
  } else {                                         // locomotive
    d=box2(p-vec3(0,1.15,.55),vec3(.55,.75,.38),.05);
    d=max(d,-box2(p-vec3(0,1.45,.55),vec3(.7,.22,.22),.05)); M=20.;
    b=length(vec2(length(p.xy-vec2(0,.95))-.42,max(abs(p.z+.35)-.62,0.)))-.02; b=max(length(p.xy-vec2(0,.95))-.44,abs(p.z+.35)-.65); if(b<d){ d=b; M=23.; }
    b=min(box2(p-vec3(0,2.,.55),vec3(.68,.07,.5),.03),box2(p-vec3(0,.45,0),vec3(.5,.1,1.05),.03));
    b=min(b,sdCyl(p-vec3(0,1.6,-.7),.12+.1*sat((p.y-1.6)*2.),.35)); if(b<d){ d=b; M=22.; }
    vec3 w=vec3(x-.55,p.y-.32,mod(p.z+.93,.62)-.31); b=max(max(length(w.yz)-.3,abs(w.x)-.08),abs(p.z)-.95);
    b=max(b,-max(max(abs(length(w.yz)-.15)-.08,.01-w.x),.03-min(abs(w.y),abs(w.z))));
    b=min(b,min(max(abs(length(p.xy-vec2(0,.95))-.44)-.03,abs(abs(p.z+.3)-.35)-.05),length(p-vec3(0,1.45,-.15))-.17)); if(b<d){ d=b; M=21.; }
    b=length(p-vec3(0,.95,-1.02))-.17; if(b<d){ d=b; M=30.; }
  }
  return d;
}

void idol(vec3 p){                                 // horned head, mouth swallows the belt
  p-=vec3(0,8,IDOL-2.);
  vec3 q=vec3(abs(p.x),p.yz);
  float c=max(q.x-5.1,-5.3-p.z);
  if(p.y<-3.5&&c>.2){ add(min(c,-2.6-p.y),8.); return; }   // beside and before the mouth
  float d=smin(ell(p-vec3(0,1.6,0),vec3(4.3,5.,4.6)),ell(p-vec3(0,-4.4,-.8),vec3(3.7,4.6,4.)),1.2), b;
  if(p.y<-3.5) d=min(d,-2.5-p.y); else {           // the face, not needed between the teeth
  d=smin(d,sdCaps(q,vec3(1.4,-1.6,-4.),vec3(4.4,.5,-2.2),.75),.7);
  d=smax(d,-ell(q-vec3(2.,.35,-4.9),vec3(1.35,.95,1.3)),.4);
  d=smin(d,sdCaps(q,vec3(.3,1.2,-5.),vec3(4.7,3.6,-3.),.62),.35);
  d=smin(d,sdCaps(p,vec3(0,1.4,-4.9),vec3(0,-1.7,-6.1),.5+.13*(1.4-p.y)*step(-1.7,p.y)),.4);
  d=smin(d,length(q-vec3(.7,-1.7,-5.4))-.5,.3);
  d=smin(d,sdCaps(q,vec3(4.,.6,-.5),vec3(8.,2.4,.6),.95-.8*sat((q.x-4.)/4.)),.6);
  }
  d=smax(d,-box2(p-vec3(0,-5.7,-5),vec3(2.9-.12*(p.y+5.7),2.7,9.),1.),.3);
  // seams
  d+=.05*smoothstep(.07,.0,abs(q.x-.02))*step(2.,p.y)+.05*smoothstep(.07,0.,abs(abs(q.x-2.2)-.5*(p.y-3.)*.4-.4))*step(3.6,p.y);
  add(d,7.);
  // horns, only near them
  vec2 o; float a;
  if(p.y<-1.) add(1.-p.y,8.); else {
  o=q.xy-vec2(1.,10.); a=clamp(atan(o.y,o.x),-1.15,.9); float f=(a+1.15)/2.05;
  b=length(vec3(o-6.7*vec2(cos(a),sin(a)*1.15),p.z+1.5-4.*f*f))-1.35*(1.-.93*f)-.08*sin(a*40.);
  add(b*.8,8.);
  }
  // teeth
  if(p.y>3.) add(p.y,8.); else {
  float n=clamp(floor(q.x/.8),0.,3.), l=n==2.?1.7:.85;
  o=vec2(length(vec2(q.x-n*.8-.4,p.z+4.7-.1*n*n)),-3.-p.y);
  b=max(o.x-.36*(1.-o.y/l),-o.y-.6)*.85; add(b,9.);
  o=vec2(length(vec2(q.x-2.45,p.z+4.8)),p.y+8.2); b=max(o.x-.42*(1.-o.y/2.6),-o.y)*.85; add(b,9.);
  // beard of blades
  n=clamp(floor(atan(q.x,-p.z)/.24),2.,6.); a=(n+.5)*.24;
  o=vec2(length(q.xz-vec2(sin(a),-cos(a))*4.4),-p.y-2.);
  b=max(o.x-.55*(1.-(o.y+1.)/(8.-n*.7)),-o.y-1.)*.8; add(b,8.);
  }
  o=q.xy-vec2(1.9,.5); o*=rot(.35); b=ell(vec3(o,p.z+4.1),vec3(.95,.38,.5)); add(b,31.);
  add(max(sdBox(p-vec3(0,-5.7,-.2),vec3(3.5,3.3,3.4)),-sdBox(p-vec3(0,-5.7,-1.),vec3(3.,2.8,3.9))),32.);
}

//@copy map mapB
float map(vec3 p){
  D=1e3; M=1.;
  float k=floor(p.z/LEN+.5), z=p.z-LEN*k, X=abs(p.x), s=p.x<0.?-1.:1., b, Z=abs(z);
  vec3 q=vec3(X,p.y,z);
  vec3 h=h31(k*2.+s+71.);
  float v=19.5-length(vec2(X+6.,max(p.y-10.,0.)));
  b=v; if(p.y>20.) b=max(b,3.4-length(vec2(p.x,z)));
  if(b<1.5){                                        // wall relief: windows, panels
    float wy=p.y-15., gw=length(vec2(Z+1.2,max(wy,0.)))-3.;
    if(p.y<12.) gw=max(gw,12.-p.y);
    b=max(b,-gw);
    b-=.12*smoothstep(.0,.05,abs(fract(p.y/2.4)-.5)-.03)*step(p.y,11.);
  }
  add(b,1.); add(v+.7,35.);
  b=max(v-1.3,abs(Z-6.)-.55); b=min(b,max(v-.75,abs(Z-6.)-1.)); add(b,1.);
  b=max(v-.35,abs(Z-3.6)-.18); add(b,2.);
  // floor with two channels
  b=p.y+3.; b=max(b,-sdBox(vec2(X-6.5,p.y+3.),vec2(1.5,.9)));
  add(b,3.);
  add(sdBox(vec2(abs(X-6.5)-1.62,p.y+2.9),vec2(.14,.22)),2.);
  if(X>4.) add(p.y+3.44-(p.y<-2.5?.12*noise(vec2(p.x*1.3,p.z*.8-TIME*1.6))-.06:0.),4.);
  // belt and hammers
  b=sdBox(q-vec3(0,5.,0),vec3(4.,10.5,6.5)); 
  if(b>W) add(b,1.); else if(b<D){
    b=box2(vec3(X,p.y+.22,0.),vec3(1.75,.2,1.),.08); add(b,5.);
    b=sdBox(vec2(X-1.95,p.y+.25),vec2(.14,.42))-.03; add(b,2.);
    b=length(vec2(p.y+.85,mod(p.z,1.)-.5))-.3; add(max(b,X-1.8),3.);
    b=sdBox(vec3(X-1.7,p.y+2.,mod(p.z,3.)-1.5),vec3(.16,1.3,.2)); add(b,1.);
    float f=fract(BEAT), off=3.*smoothstep(.45,.92,f)+3.*floor(BEAT), id=floor((p.z-off)/3.+.5);
    vec3 t=vec3(p.x,p.y,p.z-off-3.*id);
    b=sdBox(t-vec3(0,1.3,0),vec3(1.,1.4,1.1));
    if(b>W) add(b,1.); else if(b<D){ float m=M; b=mix(toy(t,id)*.9,b,smoothstep(1.1,1.5,abs(t.z))); if(b<D) D=b; else M=m; }
    if(k<5.&&Z-2.<D){
      float y=p.y-lift(k)-.05;
      // head
      b=box2(vec3(X,y-1.9,z),vec3(1.75,1.85,1.5),.12);
      b=max(b,-box2(vec3(X,y-1.9,Z-1.55),vec3(1.2,1.2,.12),.03));
      b=max(b,-box2(vec3(X,y-.1,Z),vec3(1.2,.4,1.),.03));
      add(b,3.);
      add(box2(vec3(X,y-.55,z),vec3(1.85,.12,1.6),.04),2.);
      b=length(vec2(length(vec2(X,y-1.9))-.75,Z-1.5))-.12; add(b,2.);
      b=length(vec3(X-1.5,abs(y-2.05)-1.35,Z-1.5))-.11; add(b,2.);
      add(max(length(p.xz-vec2(0,12.*k))-.55,abs(y-6.7)-3.),6.);
      add(max(length(p.xz-vec2(0,12.*k))-.85,abs(y-4.)-.35),2.);
      // frame
      b=box2(q-vec3(2.75,3.5,0),vec3(.42,6.5,.95),.08);
      b=max(b,-sdBox(vec3(X-3.15,mod(p.y,2.)-1.,z),vec3(.2,.75,.6)));
      add(b,1.);
      add(box2(q-vec3(2.2,4.5,0),vec3(.16,5.,.3),.03),6.);
      add(length(vec3(X-2.75,mod(p.y,1.)-.5,Z-.95))-.1+max(0.,p.y-10.),2.);
      b=box2(q-vec3(0,10.2,0),vec3(3.6,1.,1.3),.15); add(b,1.);
      b=length(p.xz-vec2(0,12.*k)); b=sdCyl(q-vec3(0,k>2.?10.3:12.8,0),1.3+.12*step(.6,fract(p.y)),1.8-.16*(1.-smoothstep(.25,.3,abs(b-.75)))); add(b,2.);
    }
  }
  // gear walls and catwalk
  b=sdBox(vec3(X-10.7,p.y-6.,0.),vec3(2.4,9.,1.));
  if(b>W) add(b,1.); else if(b<D){
    vec3 g=vec3(z,p.y-1.5,X-10.6);
    add(gear(g,4.,24.,gA,.42,6.),10.);
    add(gear(vec3(Z-6.,g.yz)*vec3(z<0.?1.:-1.,1,1),2.,12.,gB,.5,4.),2.);
    float ph=PI*.5+(h.x-.5)*.5, r=h.y<.5?2.5:2., n=r*6.;
    vec2 c=vec2(cos(ph),sin(ph))*(4.+r);
    float th=ph+PI+(24.*(ph-gA)-PI)/n;
    g.xy-=c;
    add(gear(g,r,n,th,.45,5.),2.);
    add(gear(g-vec3(0,0,1.25),4.1,18.,th,.35,7.),10.);
    add(max(length(g.xy)-.35,abs(g.z-.3)-1.5),6.);
    add(max(length(vec2(z,p.y-1.5))-.6,abs(X-11.)-1.3),6.);
    // connecting rod on the big gear
    vec2 e=2.7*vec2(cos(gA+.4),sin(gA+.4)), w=vec2(0);
    g=vec3(z,p.y-1.5,X-9.75);
    w.y=e.y-sqrt(max(27.-e.x*e.x,0.))*.75;
    b=sdBox(vec2(length(g.xy-e-(w-e)*sat(dot(g.xy-e,w-e)/dot(w-e,w-e)))-.2,g.z),vec2(.0,.07))-.06; add(b,6.);
    add(max(length(g.xy-e)-.36,abs(g.z-.3)-.5),2.);
    // catwalk
    g=vec3(X-9.1,p.y-6.2,p.z);
    b=sdBox(g.xy,vec2(.75,.09)); b=max(b,-sdBox(vec2(mod(p.z,.3)-.15,abs(g.x)-.33),vec2(.09,.26))); add(b,1.);
    b=length(vec2(abs(g.x)-.72,abs(g.y-.75)-.3))-.045;
    b=min(b,length(vec2(abs(g.x)-.72,mod(p.z,2.)-1.))-.05+max(0.,abs(g.y-.55)-.5)); add(b,2.);
    // pipes
    b=length(vec2(X-12.4,abs(p.y-12.6)-.5))-.32-.1*step(.88,fract(p.z/3.)); add(b*.9,11.);
  }
  // chains
  if(length(vec2(X-5.7,z))-4.3<D&&p.y>7.5){
    vec3 c=vec3(X-4.9-h.z*1.6,p.y-9.-h.x*7.,z-(h.y-.5)*7.);
    c.xz+=.05*c.y*sin(TIME*1.3+k*2.+s)*vec2(1,.6);
    b=length(c.xz)-.25; b=max(b,-c.y);
    if(b>.4) add(b+.05,6.); else {
      float i=floor(c.y/.42), y=c.y-.42*i-.21; if(mod(i,2.)>.5) c.xz=c.zx;
      b=length(vec2(length(vec2(c.x,max(abs(y)-.16,0.)))-.12,c.z))-.04; b=max(b,-c.y); add(b,6.);
    }
    c.y+=.3; b=length(vec2(length(c.xy)-.3,c.z))-.075; b=max(b,-max(c.x,c.y)); add(b,6.);
  }
  // crucible on one side of every third cell
  if(p.x>3.&&abs(mod(k,3.)-1.)<.5){
    vec3 c=vec3(p.x-7.6,p.y-5.4,z); 
    b=length(c)-3.2;
    if(b>.5) add(b,1.); else {
      c.xy*=rot(-.62-.06*KICK);
      b=sdCyl(c,1.45+.12*c.y,1.5)-.08; b=max(b,-sdCyl(c-vec3(0,.6,0),1.22+.12*c.y,1.6)); add(b,1.);
      add(sdTorus(c-vec3(0,1.5,0),1.65,.13),2.); add(sdTorus(c+vec3(0,.4,0),1.45,.12),2.);
      add(sdCyl(c-vec3(0,.7,0),1.25,.3),33.);
    }
    b=sdBox(vec3(p.x-7.6,p.y-10.5,Z-1.95),vec3(.2,5.6,.09))-.03; add(b,6.);
    add(sdBox(vec3(p.x-7.6,p.y-9.5,z),vec3(.3,.35,2.3))-.05,1.);
  }
  if(p.x>0.&&abs(mod(k,3.)-1.)<.5&&p.y<7.2){                // the pour
    float y=6.1-p.y, x=6.05-.42*sqrt(max(y,0.));
    b=length(vec2(p.x-x,z))-.23-.05*noise(vec3(p.x*2.,p.y*1.5+TIME*9.,z*2.))-.1*smoothstep(8.,9.6,y); add(max(b,-y)*.7,33.);
  }
  b=sdBox(p-vec3(0,10.5,IDOL-2.),vec3(9.,14.5,6.6)); if(b<D){ if(b>.6) D=b; else idol(p); }
  // end wall with the ring gear
  if(p.z>IDOL-4.){
    vec3 g=p-vec3(0,12.,IDOL+3.);
    float r=length(g.xy);
    b=max(abs(g.z-1.)-.4,11.2-r); add(b,1.);
    add(gear(g,10.4,40.,gS,.5,6.)*.9,10.);
    add(IDOL+9.-p.z,34.);
  }
  return min(D,5.);
}
//@end

// light through roof fan k, hit point s in the roof plane
float fan(vec2 s,float w){
  float r=length(s), x=(s*rot(gF)).x/max(r,.01);
  return smoothstep(3.4+w,3.4-w,r)*smoothstep(-.3-w,.3+w,((16.*x*x-20.)*x*x+5.)*x+.35)*smoothstep(.5-w,.7+w,r);
}
const vec3 SUN=vec3(.2694,.8981,-.3473);           // direction of the shafts
float shaft(vec3 p,float w){
  vec3 s=p+SUN*(27.-p.y)/SUN.y;
  return fan(vec2(s.x,mod(s.z+6.,LEN)-6.),w);
}
// light behind the ring gear, a point source seen through the spokes
float halo(vec3 p){
  vec3 l=vec3(0,12,IDOL+16.), s=l+(p-l)*13./max(l.z-p.z,.1);
  vec2 g=s.xy-vec2(0,12); float r=length(g), x=(g*rot(-gS)).x/max(r,.01); x=2.*x*x-1.; x=(4.*x*x-3.)*x;
  return smoothstep(9.,8.5,r)*smoothstep(-.2,.3,x+.2)*smoothstep(2.8,3.6,r);
}
vec3 heat(float x){ x=max(x,0.); return vec3(1.,.2,.022)*x+vec3(0,.035,.008)*x*x; }
vec3 lava(vec3 p){
  vec2 u=vec2(p.x*.8,p.z*.45-TIME*.9);
  float n=fbm(u+1.5*noise(u*.7+TIME*.15)), c=abs(noise(u*2.3+n*2.)-.5);
  return heat(mix(2.8,.12,smoothstep(.34,.6,n))+1.6*smoothstep(.1,.0,c));
}
// soft edged light of half width h, a wider blur e spreads the same energy
float glow(float x,float h,float e){ return smoothstep(-e,e,h-x)*h/(h+e*.6); }
// what a reflection sees: melt below, moonlit glass above. w = blur, grows with the distance
vec3 env(vec3 p,vec3 r,float w){
  vec3 c=mix(vec3(.018,.006,.004),vec3(.025,.06,.11),smoothstep(-.4,.9,r.y)), s;
  float t, y=max(abs(r.y),.001), x=max(abs(r.x),.001);
  if(r.y<0.){ t=max(3.5+p.y,0.)/y; s=p+r*t;
    c+=vec3(4.6,.98,.1)*glow(abs(abs(s.x)-6.5),1.5,.2+w*min(t,9.))*exp(-t*.05); }
  else { t=max(27.-p.y,0.)/y; s=p+r*t;
    c+=vec3(1.1,2.,3.1)*glow(length(vec2(s.x,mod(s.z+6.,LEN)-6.)),3.4,.3+w*min(t,9.))*exp(-t*.02); }
  t=max(13.3-sign(r.x)*p.x,0.)/x; s=p+r*t; float e=.3+w*min(t,9.);
  c+=vec3(.55,.96,1.4)*glow(abs(mod(s.z+6.,LEN)-6.),1.8,e)*glow(abs(s.y-15.),3.,e)*exp(-t*.03);
  if(r.z>.001){ t=max(IDOL-p.z,0.)/r.z; s=p+r*t;
    x=length(s.xy-vec2(0,11)); e=1.+w*8.; c+=vec3(4.,.8,.09)*max(glow(x,9.,e)-glow(x,6.,e+3.),0.)*exp(-t*.02-.32*max(s.y-1.,0.)); }   // the idol stands in front
  return c;
}

void main(){
  float f=fract(BEAT), st=floor(BEAT)+1.-exp(-9.*f)*cos(f*14.);
  TY=PB<0.?-1.:floor(PB+.5);
  gA=st*PI/12.; gB=PI+(-24.*gA-PI)/12.; gS=st*PI/40.; gF=TIME*5.;
  vec3 r=camRay(), col=vec3(0); float t=.05, j=dith(), m;
  for(int i=0;i<76;i++){ float d=map(CAM+r*t); if(d<.0013*t+.0005) break; t+=d*.97; if(t>140.) break; }
  t=min(t,140.);
  vec3 p=CAM+r*t; m=M;
  if(t<139.){
    vec3 n=vec3(0); float e=.0017*t+.002;
    for(int i=ZERO;i<4;i++){ vec3 o=.5773*(2.*vec3((((i+3)>>1)&1),((i>>1)&1),(i&1))-1.); n+=o*map(p+o*e); }
    n=normalize(n+1e-9);
    float k=floor(p.z/LEN+.5), z=p.z-LEN*k, ao=0.; W=1.;
    for(int i=ZERO;i<2;i++){ float h=.1+.5*float(i)+j*.2; ao+=(h-mapB(p+n*h))/(h*1.1+.2); }
    ao=exp(-max(ao,0.)*1.1); W=.35;
    // material: base reflectance, diffuse, roughness, emission
    vec3 F=vec3(.3,.29,.29), A=vec3(.03), E=vec3(0), g0=vec3(0); float R=.35, rust=0., cc=0.;
    float fd=1./(1.+.02*t*t), n1=fbm(p*1.1+3.), n2=noise(p*9.), sc=noise(vec3(p.x*3.,p.y*42.,p.z*3.));
    if(m==4.){ E=lava(p); R=.3; F=vec3(.02); }
    else if(m==33.) { float g=noise(p*vec3(6,1.1,6)+vec3(0,TIME*9.,0)); E=heat((.25+5.*g*g*g+.8*g)*(.35+sat(-dot(n,r)))); }
    else if(m==34.){ float g=length(p.xy-vec2(0,12)); E=heat(.2+1.7*exp(-g*.12)+.9*fbm(vec3(p.xy*.35,TIME*.6))); }
    else if(m==35.){ float g=length(vec2(z,p.y-15.)); g=abs(fract(g*1.2)-.5)*abs(fract(atan(p.y-15.,z)*2.5465+.5)-.5)*4.;
      float q=h21(floor(vec2(length(vec2(z,p.y-15.))*1.2+.5,atan(p.y-15.,z)*2.5465+.5))+k);
      E=(q<.5?vec3(1.2,.07,.02):q<.8?vec3(1.3,.4,.05):vec3(.06,.36,.14))*smoothstep(.02,.12,g)*(.6+n1); R=.2; }
    else if(m==31.) { float x=abs(p.x)-1.9; E=vec3(1.,.13,.01)*(2.2+2.*BASS+3.*KICK)*smoothstep(.05,.16,abs(x))*exp(-2.*x*x); }
    else if(m==32.) E=heat(.25+5.*pow(fbm(p*vec3(1.2,.6,.8)-vec3(0,TIME*2.5,0)),2.)*(.7+.6*KICK)+7.*pow(max(PA,0.),6.));
    else if(m==30.) E=vec3(9.,.5,.1);
    else if(m==5.){ A=vec3(.025); F=vec3(.04); R=.5; float o=3.*smoothstep(.45,.92,f), g=abs(fract((p.z-o)*2.)-.5); n.z+=.5*smoothstep(.12,.0,g)*sign(fract((p.z-o)*2.)-.5)*n.y; }
    else if(m>=20.){
      float o=3.*smoothstep(.45,.92,f)+3.*floor(BEAT), id=floor((p.z-o)/3.+.5), q=h11(id*3.7+1.), h=3.*id+o+(f<.5?.05:-.05);
      cc=1.; R=.12+.15*n2; F=vec3(.05);
      A=q<.35?vec3(.55,.02,.015):q<.6?vec3(.02,.2,.06):q<.8?vec3(.05,.07,.35):vec3(.5,.2,.02);
      if(m==21.){ F=vec3(.95,.62,.22); A=vec3(.05,.03,.01); cc=0.; R=.22; }
      if(m==22.) A=vec3(.012);
      if(m==23.) A=vec3(.05,.07,.12);
      if(m==24.) A=vec3(.6,.33,.19);
      if(m==25.) A=vec3(.7,.66,.58);
      if(m==26.){ A=vec3(.2,.085,.03)*(.6+.8*noise(p*40.)); cc=0.; R=.8; F=vec3(.03); n=normalize(n+.35*(vec3(noise(p*60.),noise(p*60.+9.),noise(p*60.+19.))-.5)); }
      A*=.3+.7*sat(p.y*.7);
      float g=mod(h,LEN), nn=sat(-dot(n,r));          // hot if the last hammer was down when it passed
      g=mod(floor(BEAT)-floor(g/3.)+floor(h/LEN),2.)<.5?exp(-g*.2):.1;
      E=heat(2.*g*g*ao*(.04+nn*nn*smoothstep(.1,.8,noise(vec3(p.xy,p.z-o)*1.4))));
    } else {
      rust=smoothstep(.52,.7,n1+.2*(n2-.5)+.1*(1.-ao));
      if(m==1.&&max(abs(p.x)-8.,p.y-13.)>0.){      // riveted plates
        vec2 g=vec2(p.y>10.?10.+19.5*atan(p.y-10.,abs(p.x)+6.):p.y,p.z)/vec2(2.4,1.5), c=fract(g)-.5; g=floor(g);
        float h=h21(g+9.); F*=.6+.7*h; R+=.25*h-.1; c=(.5-abs(c))*vec2(2.4,1.5);
        F*=.25+.75*smoothstep(.02,.06,min(c.x,c.y)); n.y+=.05*(h-.5); n.z+=.05*(fract(h*17.)-.5);
      }
      if(m==2.){ F=vec3(.95,.54,.27); R=.26; rust*=.55; }
      if(m==3.){ F=vec3(.5,.48,.47); R=.3; }
      if(m==6.){ F=vec3(.72,.7,.68); R=.16; rust*=.4; }
      if(m==7.){ F=vec3(.34,.31,.3); R=.3; }
      if(m==8.){ F=vec3(.42,.36,.32); R=.24; rust*=.5; }
      if(m==9.){ F=vec3(.9,.7,.4); R=.2; rust*=.4; }
      if(m==10.){ F=vec3(.46,.42,.4); R=.2; }
      if(m==11.){ F=vec3(.85,.42,.26); R=.3; }
      R+=.2*(n1-.4)+.12*(sc-.5)*fd;
      R+=.006*t;
      // grain of the machining, turned on gears, straight elsewhere
      g0=n;
      vec3 b=vec3(sc-.5,noise(p*vec3(38,3,3))-.5,noise(p*vec3(4,36,4)+7.)-.5);
      n=normalize(n+b*.07*fd+.03*(vec3(n2,noise(p*7.+31.),noise(p*8.+57.))-.5)*(1.+5.*rust)*fd);
      F=mix(F,vec3(.13,.05,.025),rust*.7); A=mix(vec3(.02),vec3(.12,.042,.016),rust); R=mix(R,.75,rust);
    }
    R=clamp(R,.06,1.);
    // the grain only breaks up the direct light: a mirrored edge would turn into a comb
    vec3 v=reflect(r,normalize(mix(g0,n,g0==vec3(0)?1.:.07))); float nv=sat(-dot(n,r)), fr=pow(1.-nv,5.);
    vec3 S=F+(max(vec3(1.-R),F)-F)*fr;
    // image based part
    float so=sat(ao*1.3-.1);
    col=E+S*env(p,v,R*R*1.2)*so*so*1.6+A*env(p,n,1.)*ao*2.;
    // shafts as key light
    float nl=dot(n,SUN), q=nl>0.&&m!=4.&&m<30.?shaft(p,.12):0.;
    if(q>.01){
      float h=.12+.1*j, sh=1.;
      for(int i=ZERO;i<10;i++){ float d=mapB(p+SUN*h); sh=min(sh,d*9./h); h+=clamp(d,.2,3.); if(sh<.02||h>16.) break; }
      q*=sat(sh);
      vec3 H=normalize(SUN-r); float a=R*R+.002, x=sat(dot(n,H)); x=x*x*(a*a-1.)+1.;
      col+=vec3(4.2,6.8,9.6)*q*nl*(A+S*min(a*a/(PI*x*x)*.25/(.1+nv*nl),3.));
    }
    // impact flash, river glow and mouth as local lights
    for(int i=ZERO;i<4;i++){
      vec3 l, c;
      if(i<2){ float g=k+float(i)*sign(z+.001); l=vec3(p.x>0.?1.9:-1.9,.6,g*LEN+(p.z>g*LEN?1.7:-1.7)); c=g<5.?vec3(1.,.62,.3)*55.*hit(g):vec3(0); }
      else if(i==2){ l=vec3(p.x>0.?6.5:-6.5,-3.2,p.z); c=vec3(1.,.24,.03)*17.; }
      else if(p.z<34.){ l=vec3(5.4,.5,floor((p.z-12.)/36.+.5)*36.+12.); c=vec3(1.,.27,.04)*16.; }
      else { l=vec3(0,3,IDOL-8.); c=vec3(1.,.28,.05)*20.*(.7+.5*KICK); }
      l-=p; float d2=dot(l,l)+.3; l/=sqrt(d2);
      vec3 H=normalize(l-r); float a=R*R+.03, x=sat(dot(n,H)), g=sat(dot(n,l)); x=x*x*(a*a-1.)+1.;
      if(m!=4.) col+=c/d2*ao*g*(A+S*min(a*a/(PI*x*x)*.25/(.15+nv*g),3.));
    }
  }
  // atmosphere
  vec3 fog=vec3(0); float T=1., L=min(t,75.), dt=L/7.;
  for(int i=0;i<7;i++){
    vec3 s=CAM+r*dt*(float(i)+j);
    float k=floor(s.z/LEN+.5), g=length(vec2(abs(s.x)-6.5,s.y+3.5)), de=.004+.03*pow(noise(s*.33-vec3(0,TIME*.7,TIME*.2)),2.)+.015*exp(-max(s.y+3.,0.)*.5);
    vec3 h=s-vec3(0,.6,k*LEN); float u=since(k);
    if(k<5.) de+=.13*exp(-dot(h,h)*.07/(.4+u)-2.*u)*smoothstep(.1,.5,u)*noise(s*1.6-vec3(0,TIME*3.,0));   // steam
    de*=sat(.2+.05*dt*(float(i)+j));                // clear air in front of the lens
    vec3 c=vec3(.006,.012,.017)+vec3(.006,.036,.058)*sat(s.y*.07)
      +vec3(.6,1.2,1.8)*shaft(s,.1+.04*dt*float(i))*g*g/(6.+g*g)+vec3(1.,.17,.015)*2.2/(1.+g*g*1.4)
      +(s.z>10.?halo(s):0.)*vec3(.7,.2,.03)*exp(-(IDOL-s.z)*.035)
      +(k<5.?hit(k):0.)*vec3(1.,.45,.16)*6./(1.+dot(h,h)*.4);
    float a=exp(-de*dt); fog+=T*(1.-a)*c; T*=a;
  }
  col=col*T+fog;
  O=vec4(col,t);
}
//@particles
void particle(float id,out vec3 p,out float s,out vec3 c){
  p=vec3(0); s=0.; c=vec3(0);
  if(id<16000.){                                   // sparks: eight sprites form one streak
    float g=floor(id/8.), l=mod(id,8.)/8., k=floor(CAM.z/LEN+.5)+floor(h11(g+.5)*4.)-1.;
    if(k>4.) return;
    float n=floor((BEAT+k)/2.), u=since(k)*.4-l*.013; if(u<0.) return;
    vec3 h=h31(g+n*61.7), w=h31(g*1.7+n*13.+5.);
    float a=h.x*2.*PI, v=4.+17.*h.y*h.y;
    vec3 d=vec3(cos(a)*v,1.+9.*h.z*h.z*(1.-.4*h.y),sin(a)*v);
    p=vec3(cos(a)*1.9,.1,sin(a)*1.7)+vec3(0,0,k*LEN);
    float dr=(1.-exp(-1.8*u))/1.8; p+=d*dr; p.y-=7.*u*u;
    if(p.y<-2.9) p.y=-2.9+abs(p.y+2.9)*.25;
    float life=.25+.55*w.x, q=sat(1.-u/life);
    s=.022*(1.-.5*l)*step(.001,q); c=mix(vec3(6.,.9,.1),vec3(16.,9.,4.),q*q)*q*(1.-l*.8);
  } else {                                         // embers
    vec3 h=h31(id);
    p=h*vec3(26,22,30)+vec3(sin(TIME*.9+id)*.7+sin(TIME*2.3+id*1.3)*.2,TIME*(.7+1.8*h.x),cos(TIME*.7+id*1.7)*.7);
    p=CAM+CF*9.+mod(p-CAM-CF*9.,vec3(26,22,30))-vec3(13,11,15);
    s=.012+.02*h.y*h.y; float q=.55+.45*sin(TIME*(5.+9.*h.z)+id);
    c=vec3(5.,1.1,.14)*q*(.6+KICK);
    if(abs(p.x)>12.5||p.y<-3.) s=0.;
  }
}
