// Krampus. Head space: face looks to +z, chin at y=-1, eyes at y=.15, 1 unit = half a head
//@shared
float hump(float f){ f=.5+.5*cos(f*2.*PI); return f*f; }
// slow threat before the drop, head-banging on the grid after it
float drop(){ return step(352.,BEAT); }
mat3 headM(){
  float b=BEAT, k=drop();
  float a=mix(.05*sin(b*.4),.34*hump(b)-.16,k), y=mix(.12*sin(b*.27),.3*sin(b*PI*.25),k), r=mix(.04*sin(b*.31),.16*sin(b*PI*.5),k);
  mat3 X=mat3(1,0,0, 0,cos(a),-sin(a), 0,sin(a),cos(a));
  mat3 Y=mat3(cos(y),0,-sin(y), 0,1,0, sin(y),0,cos(y));
  mat3 Z=mat3(cos(r),sin(r),0, -sin(r),cos(r),0, 0,0,1);
  return X*Y*Z;
}
const vec3 NECK=vec3(0,-.9,-.5);
// order in which he burns away: outside first, eyes last
float ash(vec3 p){ return .5*noise(p*4.)+.2*noise(p*11.)+.4*sat(1.-length(p-vec3(0,.1,.6))/3.); }
//@end
mat3 HM; mat2 JM;
vec3 BC; float JA, TL, EO, DT=1., cav=0., gA=0., gH=0.;
vec3 LK, LM, FC; vec2 F1, F2, F3;

float ell(vec3 p,vec3 r){ float k=length(p/r); return k*(k-1.)/max(length(p/(r*r)),1e-4); }
float cone(vec3 p,vec3 a,vec3 b,float r,float s){ p-=a; b-=a; float h=sat(dot(p,b)/dot(b,b)); return length(p-b*h)-mix(r,s,h); }
float groove(float x){ return 1.-sqrt(abs(sin(x))+.02); }

float horn(vec3 q){
  q=(q-vec3(1.55,1.1,-.25))/1.25;
  q.yz*=rot(-.45); q.xz*=rot(.25);
  float a=atan(q.y+1e-6,-q.x); if(a<-1.3) a+=2.*PI;
  float h=sat((a+.6)/4.3); a=h*4.3-.6; gH=h;
  float R=mix(1.02,.55,h), w=(.27*pow(1.-h,.75)+.012);
  vec3 o=q-vec3(-R*cos(a),R*sin(a),.9*h*h-.25*sin(h*3.));
  gA=atan(o.z+1e-6,length(q.xy)-R);
  w*=1.+.1*sin(gA*2.+h*7.);
  w-=(1.-h)*.035*groove(h*58.+.35*sin(gA+1.));
  return (length(o)-w)*.9;
}

float skin(vec3 p,vec3 q,vec3 j,vec3 g){          // head space, mirrored, jaw space, half-open jaw space
  float d=ell(p-vec3(0,.42,-.2),vec3(.64,.7,.8));
  d=smin(d,ell(p-vec3(0,-.14,.2),vec3(.44,.5,.62)),.2);
  d=smin(d,cone(q,vec3(.36,.62,.1),vec3(.45,.95,-.06),.24,.26),.15);            // horn roots
  d=smin(d,cone(q,vec3(.32,-.08,.68),vec3(.62,.1,.1),.11,.13),.13);               // cheekbone
  d=smin(d,cone(q,vec3(.13,-.16,.92),vec3(.44,-.34,.5),.065,.05),.14);              // fold from nose to mouth
  vec3 k=vec3(abs(j.x),j.yz);
  float jw=smin(cone(k,vec3(.47,-.32,.0),vec3(.2,-.8,.6),.12,.13),ell(j-vec3(0,-.95,.78),vec3(.15,.22,.19)),.2);
  jw=smin(jw,ell(j-vec3(0,-.74,.5),vec3(.34,.16,.36)),.1);
  jw=smin(jw,ell(vec3(abs(g.x)-.36,g.y+.5,g.z-.22),vec3(.11,.4,.34)),.12);          // cheeks stretch
  jw=smin(jw,ell(p-vec3(0,-.75,-.25),vec3(.42,.7,.42)),.15);                     // throat
  d=smin(d,jw,.12);
  // brow, sockets
  float br=cone(q,vec3(.05,.21,.88),vec3(.55,.54,.4),.1,.11);
  d=smin(d,br,.16);
  d=smin(d,cone(q,vec3(.52,.46,.42),vec3(.53,.08,.45),.08,.07),.1);
  d=smax(d,-(length(q-vec3(.29,.12,.84))-.18),.09);
  // nose
  vec3 n=p; n.x+=.035*sin(p.y*7.)+.02;
  d=smin(d,cone(n,vec3(0,.2,.8),vec3(0,-.03,1.0),.085,.1),.13);
  d=smin(d,cone(n,vec3(0,-.03,1.0),vec3(0,-.3,1.1),.09,.1),.08);
  d=smin(d,length(vec3(abs(n.x),n.yz)-vec3(.12,-.25,.96))-.085,.06);
  d=smax(d,-(length(vec3(abs(n.x),n.yz)-vec3(.075,-.36,1.0))-.05),.03);
  // mouth: everything between a plane in head space and a plane in jaw space
  float up=p.y+.47-.05*cos(q.x*15.)-.3*q.x*q.x, lo=-.55-.2*q.x*q.x-j.y;
  float m=smax(smax(up,lo,.05),q.x-.35,.14);
  d-=.05*exp(-m*m*250.)*smoothstep(.2,.5,p.z);
  cav=0.;
  if(d<.12&&DT>0.){
    // wrinkles: forehead follows the brow, nose bridge, bags under the eyes, cheeks
    float w=noise(p*7.)*.8, e=length(q.xy-vec2(.29,.12));
    cav=groove(br*24.+w*2.)*smoothstep(.1,.25,p.y-q.x*.5)*smoothstep(1.05,.6,p.y)*.9;
    cav+=groove(p.y*38.+q.x*20.+w)*smoothstep(.2,.05,q.x)*smoothstep(-.1,.05,p.y)*smoothstep(.35,.2,p.y);
    cav+=groove(e*42.+w)*smoothstep(.1,-.02,p.y)*smoothstep(.2,.24,e)*smoothstep(.42,.3,e)*.7;
    cav+=groove((q.x*.8-q.y*.45)*30.+w*2.)*smoothstep(-.12,-.25,p.y)*smoothstep(.2,.35,q.x)*.6;
    cav*=smoothstep(0.,.3,p.z);
    vec2 l=p.xy-vec2(.2,.62), m2=vec2(.2,-.95);                                  // old scar across one eye, warts
    float sc=length(l-m2*sat(dot(l,m2)/dot(m2,m2)))+.012*sin(p.y*40.);
    cav+=exp(-sc*sc*4000.); d-=.012*exp(-(sc-.035)*(sc-.035)*4000.);
    d=smin(d,length(p-vec3(-.13,-.1,1.03))-.035,.03);
    d=smin(d,length(p-vec3(-.33,-.3,.7))-.045,.03);
    d+=.018*cav+.012*(noise(p*13.)-.5);
  }
  d=smax(d,-max(m,.05-p.z),.03);
  return d;
}

float teeth(vec3 p,float s,float y,float r){                // row of teeth, s = 1 up, -1 down
  float a=atan(p.x/.31+1e-6,(p.z-.28)/.49), i=clamp(floor(a/.27+.5),-4.,4.);
  float h=h11(i*7.+s*3.+9.), l=(.1+.09*h)*r;
  a=i*.27; vec3 c=vec3(.31*sin(a),y,.28+.49*cos(a));
  return cone(p,c,c+vec3((h-.5)*.05,-s*l,.02),.05,.006);
}

vec2 U2(vec2 a,vec2 b){ return a.x<b.x?a:b; }

float link(vec2 a,float z,float i){               // chain link i, a = along and across
  a.x-=i*.17; if(mod(i,2.)>.5){ float y=a.y; a.y=z; z=y; }
  a.x-=clamp(a.x,-.05,.05); return length(vec2(length(a)-.062,z))-.024;
}
vec2 iron(vec3 p){                                // chain across the chest, three bells
  float x=abs(p.x), y=p.y+2.05-.62*x*x+.1*x, z=p.z-.76+.5*x*x, c=1./sqrt(1.+1.6*x*x), l=p.x*(1.+.45*x);
  z-=.03*sin(BEAT*PI)*sat(1.-x);
  vec2 a=vec2(l,y*c); float i=floor(l/.17);
  vec2 r=vec2(min(link(a,z,i),link(a,z,i+1.))*.7,6);
  p.x-=clamp(floor(p.x/.62+.5),-1.,1.)*.62; x=abs(p.x);
  p-=vec3(0,-2.17+step(.1,abs(l-p.x))*.18,.74); p.yz*=rot(.16*sin(BEAT*PI+l*2.)); p.xy*=rot(.12*sin(BEAT*PI*.5+l));
  y=-p.y; float R=.13+.02*sin(y*14.)+.10*smoothstep(.25,.5,y);
  float d=max(abs(length(p.xz)-R)-.014,abs(y-.26)-.2);
  d=min(d,length(p.xz)>R?1e3:abs(y-.07)-.014);
  d=min(d,length(p-vec3(0,-.46,0))-.06);
  return U2(r,vec2(d*.8,7));
}
// clawed hands, held up in front of the shoulders
const vec3 WR=vec3(1.95,-1.35,.95);
vec2 hand(vec3 p){
  p=vec3(abs(p.x),p.yz)-WR; p.xy*=rot(-.25); p.yz*=rot(-.15);
  float d=smin(ell(p-vec3(0,.24,0),vec3(.2,.24,.09)),cone(p,vec3(0,-.3,-.05),vec3(0,.1,0),.13,.1),.1), n=1e3;
  for(float i=0.;i<5.;i++){
    float x=i-1.5, l=1.-.1*x*x; vec3 a=vec3(x*.11,.42,0), b, c, e;
    if(i>3.){ a=vec3(-.13,.12,.02); b=a+vec3(-.17,.12,.12); c=b+vec3(-.05,.14,.13); e=c+vec3(.05,.1,.2); }
    else { b=a+vec3(x*.05,F1*.27)*l; c=b+vec3(x*.03,F2*.23)*l; e=c+vec3(0,F3*.26)*l; }
    d=smin(d,min(cone(p,a,b,.06,.055),min(cone(p,b,c,.055,.045),length(p-b)-.064)),.035);
    n=min(n,cone(p,c-(e-c)*.15,e,.042,.003));
  }
  return d<n?vec2(d,1):vec2(n,8);
}
vec2 body(vec3 p){
  vec3 h=HM*(p-NECK)+NECK, q=vec3(abs(h.x),h.yz);
  // nearest part first, everything else only when its bound is closer than what we have
  vec3 j=h; j.yz-=vec2(-.2,-.05); vec2 m=j.yz*JM; j.yz=m+vec2(-.2,-.05);
  vec3 g=vec3(h.x,(h.yz-vec2(-.2,-.05)+m)*.5+vec2(-.2,-.05)), k=vec3(abs(j.x),j.yz), e;
  float b=length(h-vec3(0,-.3,.2))-1.3;
  vec2 r=vec2(b>.3?b:skin(h,q,j,g),1);
  b=length(q-vec3(1.5,1.3,-.1))-1.8;
  if(b<r.x) r=U2(r,vec2(horn(q),2));
  b=sdBox(p-vec3(0,-1.9,.6),vec3(1.35,.95,.3));
  if(b<r.x) r=U2(r,iron(p));
  b=length(vec3(abs(p.x),p.yz)-WR-vec3(.1,.35,.15))-.75;
  if(b<r.x) r=U2(r,hand(p));
  // ears
  b=length(q-vec3(1.05,.42,-.1))-.68;
  if(b<r.x){
    e=(q-vec3(.6,.1,-.02))/1.4; e.xy*=rot(-.55); e.xz*=rot(.3);
    float l=sat(e.x/.75), w=.3*sqrt(l+.12)*(1.-l);
    r=U2(r,vec2((length(vec3(e.x-l*.75,max(abs(e.y)-w,0.),e.z-e.y*e.y*2.+.05*l))-.018),1));
  }
  // eyes and lids
  e=q-vec3(.285,.13,.61);
  b=length(e)-.135;
  if(b-.04<r.x){
    r=U2(r,vec2(b,3));
    vec2 o=vec2(e.y-.25*e.x,e.z);
    vec2 u=o*rot(EO), v=o*rot(-EO*.6);
    float ld=max(abs(b-.016)-.016+.006*groove(o.x*45.),min(-u.x,v.x));
    if(ld<r.x) r=vec2(ld,1);
  }
  // teeth, gums, fangs, tusks
  b=sdBox(h-vec3(0,-.85,.7),vec3(.45,.85,.7));
  if(b<r.x){
    float t=teeth(h,1.,-.43,1.);
    t=min(t,teeth(j+vec3(0,0,.05),-1.,-.6,.8));
    t=min(t,cone(q,vec3(.19,-.42,.74),vec3(.21,-.76,.82),.06,.004));
    t=min(t,min(cone(k,vec3(.24,-.7,.64),vec3(.36,-.42,.84),.05,.04),cone(k,vec3(.36,-.42,.84),vec3(.38,-.13,.74),.04,.004)));
    r=U2(r,vec2(t*.9,4));
    // tongue: quadratic bezier in the yz plane, flat in x
    vec2 A=vec2(-.62,.2), B=mix(vec2(-.5,.5),vec2(-.4,1.25),TL), C=mix(vec2(-.6,.62),vec2(-1.45,1.0),TL);
    vec2 y=vec2(1e9,0);
    for(float i=0.;i<7.;i++){ float s=i/6.; vec2 x=mix(mix(A,B,s),mix(B,C,s),s)-j.yz; s=dot(x,x)>y.x?y.y:s; y=vec2(min(y.x,dot(x,x)),s); }
    float s=y.y;
    for(int i=0;i<2;i++){ vec2 x=mix(mix(A,B,s),mix(B,C,s),s)-j.yz; y=2.*mix(B-A,C-B,s); s=sat(s-dot(x,y)/dot(y,y)); }
    vec2 x=mix(mix(A,B,s),mix(B,C,s),s)-j.yz;
    float dx=abs(j.x-TL*s*s*.22*sin(BEAT*PI-s*4.)), W=.17*sqrt(1.02-s*s*s);
    t=length(vec2(dx*(.055*(1.2-s)+.012)/W,length(x)))-.055*(1.2-s)-.012+.02*exp(-dx*dx*900.);
    r=U2(r,vec2(t*.8,5));
  }
  return r;
}

vec2 map(vec3 p){ vec2 r=body(p); if(PA>0.) r.x=max(r.x,(PA*1.2-.05-ash(p))*.16); return r; }

// ---- fur: a shell around head and shoulders filled with strands ----
float furS(vec3 p,out vec3 u,out vec3 T){
  u=T=vec3(0);
  vec3 h=HM*(p-NECK)+NECK, c=h-vec3(0,-.1,-.3), e=p-vec3(0,-1.2,-.7);
  float a=ell(c,vec3(1.35,1.45,.85));
  a=smax(a,-ell(h-vec3(0,-.12,.7),vec3(.66,1.02,.82)),.15);
  float b=ell(e+vec3(0,2.4,0),vec3(1.7,2.65,1.35));
  vec3 q=vec3(abs(e.x),e.yz); b=smin(b,min(sdCaps(q,vec3(1.25,-.6,0),vec3(2.3,-1.9,.5),.72),sdCaps(q,vec3(2.3,-1.9,.5),vec3(1.98,-.5,1.6),.45)),.4);
  float g=cone(h,BC,BC+vec3(.06,-.85,.12),.24,.03);
  float d=min(smin(a,b,.3),g); if(d>0.) return d;
  if(g<min(a,b)){
    u=vec3(h.x*30.,h.y*2.5,h.z*30.); T=transpose(HM)*normalize(vec3(h.x,-1,.1)); return g*3.;
  }
  if(a<b){
    float r=length(c.xy)+.01; c.y+=.3*r*r; c.xy*=rot(.5*noise(vec3(c.xy/r*4.,r*2.6+h.z*3.))-.25); r=length(c.xy)+.01;
    u=vec3(c.xy/r*34.,(c.z+r*.6)*30.);
    T=transpose(HM)*normalize(vec3(c.xy/r-vec2(0,.6*r),-.6));
  } else {
    float r=length(e.xz)+.01; e.xz*=rot(.4*noise(vec3(e.xz/r*6.,e.y*2.5))-.2);
    u=vec3(e.x/r*50.,(e.y+.45*r*r)*26.,e.z/r*50.);
    T=normalize(vec3(e.x/r,-.9*r,e.z/r));
  }
  return d;
}

vec4 fire(vec3 ro,vec3 rd,float tm,float dt){                // flames behind him: light, transmittance
  vec4 s=vec4(0,0,0,1);
  if(rd.z>-.02) return s;
  float z=-2.2-ro.z, t0=z/rd.z, t1=(z-4.5)/rd.z;
  t0=max(t0,0.); t1=min(t1,min(tm,t0+9.));
  if(t1<=t0) return s;
  float st=(t1-t0)/15.;
  for(float i=0.;i<15.;i++){
    vec3 p=ro+rd*(t0+(i+dt)*st);
    float y=p.y+3.4; p.x+=.35*sin(p.y*1.3+TIME*2.)+.15*sin(p.y*3.1-TIME*5.);
    vec3 q=p*vec3(1.3,.6,1.)-vec3(0,TIME*2.8,0);
    float n=noise(q)+.5*noise(q*2.1+vec3(0,-TIME*1.5,3))+.25*noise(q*4.3-vec3(0,TIME*2.,0));
    float d=sat(n*2.3-1.75-y*.16+.25*sin(p.x*.8+1.)+(.12+.2*KICK)*FC.y)*smoothstep(11.,6.,abs(p.x));
    s.rgb+=s.w*mix(vec3(1.,.07,.004),vec3(1.9,.62,.10),d*d*1.3)*d*d*st;
    s.w*=exp(-st*d*.45);
  }
  s.rgb*=1.3*FC.x; return s;
}

vec3 sky(vec3 r){
  vec3 c=mix(vec3(.012,.02,.045),vec3(.004,.006,.016),sat(r.y));
  float a=dot(r,LM), n=fbm(r.xy/(abs(r.z)+.4)*2.5+TIME*.02);
  float o=smoothstep(.986,.9872,a);
  c+=vec3(.3,.42,.7)*(.5*pow(sat(a),60.)+.12*pow(sat(a),6.))*(.3+1.3*n*n*2.);
  if(o>0.) c+=o*vec3(1.6,1.75,2.)*(.55+.6*fbm(r.xy*9.))*smoothstep(.75,.35,n);
  vec3 g=vec3(.5,.1,.012)*FC.x;
  c+=g*.5*exp(-max(r.y+.25,0.)*4.);
  if(r.y<-.01){                                     // snow, lit by the fire
    vec2 p=CAM.xz+r.xz*(CAM.y+3.6)/-r.y; float n=fbm(p*1.3), d=length((p-vec2(0,-4.))*vec2(.35,.6));
    c=mix((vec3(.05,.075,.13)+g*2.*exp(-d*.7))*(.35+n*n*2.2),c,sat(1.+r.y*9.));
  }
  // two rows of spruces against the glow
  for(float i=0.;i<2.;i++){
    float x=atan(r.x,-r.z)*(9.-i*3.)+i*7.3, k=floor(x), e=h11(k+i*50.), y=(.2+.22*e+.08*i)-r.y*(1.+.3*i);
    float w=fract(y*17.)*.35+.65, q=abs(fract(x)-.5+.2*(e-.5));
    c=mix(c,vec3(.002,.004,.008)+g*(.10-.07*i)*exp(-y),smoothstep(.02,-.02,max(q-y*w*.9,-y))*sat(1.-r.z*9.)*sat(2.+r.y*14.));
  }
  return c;
}

float ggx(vec3 n,vec3 v,vec3 l,float a,float k){
  vec3 h=normalize(v+l); float x=sat(dot(n,h)); a*=a; a*=a;
  x=x*x*(a-1.)+1.; float f=k+(1.-k)*pow(1.-sat(dot(v,h)),5.);
  return a/(PI*x*x)*f*sat(dot(n,l))/(.4+.6*sat(dot(n,v)));
}

void main(){
  vec3 ro=CAM, rd=camRay(); float dt=dith(), k=drop();
  HM=headM();
  JA=mix(.12+.04*sin(BEAT*.8),.66-.3*hump(BEAT+.5),k); JM=rot(-JA); BC=vec3(0,vec2(-.2,-.05)+JM*vec2(-.78,.68));
  TL=k; EO=mix(.36,.55,k)*smoothstep(-.75,-.35,PA)-.1*smoothstep(-.35,-.75,PA);
  LK=normalize(vec3(mix(.75,-.75,sat(-CAM.x-1.)),-.62,.62)); LM=normalize(vec3(-.5,.42,-.75));
  { float z=.25+.2*k*hump(BEAT*.5)+.1*sin(BEAT*.7); F1=vec2(cos(z),sin(z)); z=z*2.+.35; F2=vec2(cos(z),sin(z)); z+=.55; F3=vec2(cos(z),sin(z)); }
  FC=vec3(PB*(1.+.4*KICK*k+.5*RISE*(1.-k)),k,0);
  // solid parts
  float t=max(length(ro-vec3(0,.6,0))-3.7,.02), tE=length(ro)+4.; vec2 m=vec2(1,0);
  for(int i=0;i<100;i++){ m=map(ro+rd*t); if(m.x<.002*t/FOC||t>tE) break; t+=m.x*.95; }
  bool hit=t<tE;
  float T1=hit?t:FAR;
  // fur
  float f=max(length(ro)-4.5,.02), al=0.; vec3 fc=vec3(0), u, T; float ft=FAR;
  for(int i=0;i<48;i++){
    vec3 p=ro+rd*f; float d=furS(p,u,T);
    if(f>min(T1,tE+1.)||al>.97) break;
    if(d<.0){
      float c=smoothstep(.2,.8,noise(u*.13)), n=noise(u+c*3.)*.4+noise(u*2.1)*.3+noise(u*5.3)*.3;
      float h=-d/.6;                                         // 0 tips .. 1 skin
      float g=smoothstep(0.,.2,h*1.3-c*.6-n*.5+.1)*.88;
      if(g>0.){
        float o=sat(h*1.2-n*.25);
        vec3 b=mix(vec3(.17,.10,.06),vec3(.008,.006,.006),sat(o*1.8))*(.1+9.*n*n*n)*(.5+1.2*c), H=normalize(LM-rd), s;
        float kl=sqrt(sat(1.-pow(dot(T,LK),2.))), ml=sqrt(sat(1.-pow(dot(T,LM),2.)));
        float ao=exp(-o*4.);
        vec3 N=normalize(p-vec3(0,mix(-2.8,0.,smoothstep(-1.7,-.8,p.y)),-.5));
        s=b*kl*vec3(4.,1.6,.55)*1.7*FC.x*ao*pow(.5+.5*dot(N,LK),1.5);
        s+=(b*ml+.12*pow(sqrt(sat(1.-pow(dot(T,H),2.))),30.))*vec3(.5,.75,1.3)*2.2*ao*sat(dot(N,LM)+.1);
        s+=b*(vec3(.05,.08,.16)+vec3(1.,.3,.06)*FC.x*(.9-.7*N.z))*ao;
        if(PA>0.){ float w=ash(p)-PA*1.2+.05; if(w<0.) g=0.; s+=vec3(6.,1.3,.12)*smoothstep(.07,0.,w); }
        if(al==0.) ft=f;
        fc+=(1.-al)*g*s; al+=(1.-al)*g;
      }
      f+=.034+.014*dt;
    } else f+=max(d*.9,.03)+(d<.1?dt*.015:0.);
  }
  vec3 c=vec3(0);
  if(hit){
    vec3 p=ro+rd*t, h=HM*(p-NECK)+NECK, n=vec3(0);
    float cv=cav, gh=gH, ga=gA; vec2 M=m;
    for(int i=min(int(TIME),0);i<4;i++){ vec3 e=.5773*(2.*vec3(((i+3)>>1)&1,(i>>1)&1,i&1)-1.); n+=e*map(p+e*.0012*max(t,.6)).x; }
    n=normalize(n+1e-7); DT=0.;
    float ao=1.,s=.03; for(int i=0;i<3;i++){ ao-=max(s-map(p+n*s).x,0.)*(1.5-float(i)*.35); s*=2.4; } ao=sat(ao); ao*=ao;
    // bump
    vec3 al2=vec3(.3,.07,.04), B=vec3(0); float ro2=.45, sss=.6, bs=0., f0=.04; vec3 em=vec3(0);
    vec3 x=h*60.;
    if(M.y==1.){
      float a=noise(h*9.), b=noise(h*28.);
      B=vec3(noise(x),noise(x+31.),noise(x+77.))-.5+(vec3(noise(x*2.3),noise(x*2.3+31.),noise(x*2.3+77.))-.5)*.7;
      B+=(vec3(noise(x*.35),noise(x*.35+31.),noise(x*.35+77.))-.5)*.8; bs=.36;
      al2=mix(vec3(.10,.034,.026),vec3(.21,.085,.058),a)*(.6+.6*b);
      al2*=mix(1.,.35,sat(smoothstep(.45,1.,h.y)+smoothstep(.55,1.,length(vec3(abs(p.x),p.yz)-WR))*step(1.4,abs(p.x))*step(p.y,0.)));
      al2=mix(al2,vec3(.4,.2,.12),.2*smoothstep(.55,.8,b)*ao);            // worn high spots
      al2=mix(al2,vec3(.012,.006,.005),sat(cv*1.3+.6-.8*ao));
      ro2=.38+.25*b-.1*a; 
    }
    if(M.y==2.){
      float a=noise(vec3(ga*3.,gh*14.,3.)), b=noise(vec3(ga*14.,gh*20.,9.));
      al2=mix(vec3(.05,.035,.025),vec3(.42,.33,.22),gh*gh)*(.5+a*.6+b*.5);
      al2*=1.-.7*groove(gh*58.+.35*sin(ga+1.))*(1.-gh);
      B=vec3(noise(x*.6),noise(x*.6+31.),noise(x*.6+77.))-.5; bs=.35; ro2=.42+.2*b; sss=.1;
    }
    if(M.y>5.){ float a=fbm(p*9.); vec3 g=M.y==6.?vec3(.13,.12,.11):vec3(.42,.27,.1); al2=mix(g,vec3(.09,.035,.015),smoothstep(.42,.62,a)); ro2=.25+.5*a; sss=0.; B=vec3(noise(p*40.),noise(p*40.+31.),noise(p*40.+77.))-.5; bs=.25; f0=.5*(1.-a); }
    if(M.y==8.){ al2=vec3(.02,.017,.015); ro2=.22; sss=0.; }
    if(M.y==4.){ al2=mix(vec3(.75,.6,.36),vec3(.22,.1,.04),sat(noise(h*30.)*.6-.12)); ro2=.22; sss=.4; }
    if(M.y==5.){ al2=vec3(.3,.03,.03)*(.7+.6*noise(h*vec3(40,20,40))); B=vec3(noise(x*.8),noise(x*.8+31.),noise(x*.8+77.))-.5; bs=.35; ro2=.2; sss=.8; }
    n=normalize(n+(M.y>5.?B:transpose(HM)*B)*bs);
    // shadows of fire and moon
    vec2 sh=vec2(1);
    for(int l=0;l<2;l++){ vec3 L=l==0?LK:LM; float q=.03+.02*dt, r=step(-.1,dot(n,L)); if(r>0.) for(int i=0;i<7;i++){ float d=map(p+n*.01+L*q).x; r=min(r,d*(l==0?7.:12.)/q); q+=clamp(d,.05,.5); if(r<.02||q>1.7) break; } if(l==0) sh.x=sat(r); else sh.y=sat(r); }
    vec3 lk=vec3(1.,.47,.17)*6.*FC.x, lm=vec3(.45,.65,1.)*2.6, lb=vec3(1.,.3,.06)*3.*FC.x, LB=normalize(vec3(.8,-.1,-.6));
    float a=dot(n,LK), b=dot(n,LM), e=dot(n,LB);
    vec3 w=vec3(.45,.12,.06)*sss;
    c=al2*(lk*clamp((a+w)/(1.+w),0.,1.)*mix(sh.x,1.,.12)*(.4+.6*ao)+lm*clamp((b+w*.5)/(1.+w*.5),0.,1.)*sh.y+lb*sat(e)*ao
      +ao*(vec3(.05,.08,.16)*(.7+.5*n.y)+vec3(.25,.07,.02)*FC.x*(.6-.4*n.y)));
    c+=lk*ggx(n,-rd,LK,ro2,f0)*sh.x+lm*ggx(n,-rd,LM,ro2,f0)*sh.y+lb*ggx(n,-rd,LB,ro2,f0)*ao;
    c+=lk*al2*vec3(1,.15,.05)*sss*.15*sat(1.-ao)*sh.x;
    float fr=pow(1.-sat(dot(n,-rd)),4.); c+=fr*ao*(vec3(.05,.08,.15)+vec3(.3,.09,.02)*FC.x)*(1.-ro2);
    if(PA>0.) em+=vec3(6.,1.3,.12)*smoothstep(.09,0.,ash(p)-PA*1.2+.05);
    // eyes shine into their sockets
    vec3 E=vec3(abs(h.x),h.yz)-vec3(.29,.13,.86); float ee=(1.+2.*KICK*k)*(.4+.6*k);
    if(M.y!=3.) c+=al2*vec3(1.,.35,.05)*ee*.03/(dot(E,E)+.012)*(.3+.7*ao);
    if(M.y==3.){
      vec2 g=vec2(h.x>0.?h.x-.29:h.x+.29,h.y-.13)/.135; g+=vec2(.05*sin(TIME*1.7),.12);
      float r=length(g), i=atan(g.y+1e-6,g.x), sl=smoothstep(.05,.11,abs(g.x)+g.y*g.y*.22);
      float fi=.5+noise(vec2(i*9.,r*4.-TIME*.3))*.9;
      em+=mix(vec3(1.,.42,.045),vec3(1.,.07,.006),smoothstep(.1,.75,r))*fi*smoothstep(.95,.6,r)*(sl+.01)*2.4*ee;
      c=c*.25+ggx(n,-rd,LK,.12,.04)*lk;
    }
    c+=em;
  }
  vec3 bg=vec3(0);
  if(!hit&&al<.99) bg=sky(rd);
  if(al<.99) { vec4 F=fire(ro,rd,T1,dt); bg=bg*F.w+F.rgb; }
  c=hit?c+bg:bg;
  c=c*(1.-al)+fc;
  // breath steaming out of the mouth
  vec3 o=ro-vec3(0,-.45,1.9); float bb=dot(o,rd), cc=bb*bb-dot(o,o)+1.3;
  if(cc>0.&&k<.5&&FOC<4.5){
    cc=sqrt(cc); float a=max(-bb-cc,0.), st=(min(-bb+cc,min(T1,ft))-a)/9.;
    if(st>0.) for(float i=0.;i<9.;i++){
      vec3 p=o+rd*(a+(i+dt)*st); float z=p.z+.95, w=.12+.42*z, ph=fract(BEAT/8.)*2.6;
      float d=sat(noise(p*2.6-vec3(0,-TIME*.2,TIME*1.1))*.95+noise(p*6.-vec3(0,0,TIME*2.))*.7-.5)*exp(-dot(p.xy-vec2(0,.12*z*z),p.xy-vec2(0,.12*z*z))/(w*w)*2.)*smoothstep(0.,.25,z)*smoothstep(1.1,0.,abs(z-ph)-.1)*smoothstep(1.3,.3,dot(p,p));
      d=sat(d*st*1.1); c=mix(c,vec3(.30,.42,.62)+vec3(1.2,.4,.1)*FC.x,d);
    }
  }
  O=vec4(c,al>.5?min(ft,T1):T1);
}
//@particles
// embers in a turbulent column around him
void particle(float id,out vec3 p,out float s,out vec3 c){
  vec3 r=h31(id); float l=fract(r.x*7.+TIME*(.15+.3*r.y)), a=r.z*6.28+TIME*.4+l*3.*(r.y-.2), k=step(352.,BEAT);
  float R=mix(1.6,7.,h11(id+.5)), y=-3.5+l*8.5;
  p=vec3(cos(a)*R,y,sin(a)*R-1.5);
  // gusts: sparks of one gust stay together
  float g=h11(floor(id/60.)); p+=(vec3(noise(vec2(y*.6+g*99.,TIME*.4)),.5,noise(vec2(y*.6,TIME*.4+g*77.)))-.5)*2.5;
  p+=.12*vec3(sin(TIME*5.+id),0,cos(TIME*6.+id*2.));
  float b=r.y*r.y; b*=b*b;
  s=(.005+.017*b)*step(fract(id*.618),.04+.5*k)*smoothstep(.4,.7,noise(p*.7-vec3(0,TIME,0)))*smoothstep(1.,.6,l);
  c=mix(vec3(4.,.6,.03),vec3(10.,3.2,.5),b)*(1.-l*.85)*(.6+.4*sin(TIME*9.*r.z+id));
  if(PA>0.&&mod(id,4.)>.5){
    // points on head, horns and shoulders; each one flies when the burning front passes
    vec3 q=h31(id+.7), n=normalize(q-.5+1e-4);
    p=n*vec3(.8,1.1,.8);
    if(q.x<.3){ a=q.y*4.3-.6; p=vec3(1.55-1.27*cos(a),1.1+1.2*sin(a),-.2); p.x*=sign(r.x-.5); p+=n*.2; }
    if(q.x>.6) p=vec3(0,-2.4,-.5)+n*vec3(2.3,1.5,1.2);
    float t=(PA*1.2-.05-ash(p))*1.6;
    p=transpose(headM())*(p-NECK)+NECK;
    a=t*(1.2+r.y); p.xz*=rot(a*sat(t)); p+=vec3(0,t*t*(1.5+3.*r.z),0)+(r-.5)*t*2.5; p.xz*=1.-.4*sat(t*.8)-.5*sat(t)*sat(p.y*.2+.3);   // towards the shape of a tree
    s=t>0.?(.006+.012*b)*smoothstep(2.4,1.,t):0.; c=mix(vec3(12.,5.,1.2),vec3(9.,1.6,.15),sat(t));
  }
}
