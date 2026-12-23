// snow globe on an old table. PB: 0 = intro, 1 = outro (candle burned down, something is trapped inside).
// PA: how much the picture drowns in snow.
//@shared
vec3 gc(){ return vec3(0,1.5,0); }            // centre of the glass, radius 1
float bang(){                                 // blows against the glass: kick, or the first two beats of a bar
  float b=mod(BEAT,4.), k=fract(b);
  return PB*max(KICK*.8,b<2.?exp(-k*5.)*smoothstep(0.,.06,k):0.);
}
vec4 bulb(float i,out vec3 c){                // a string of lights lying on the table behind the glass
  float h=fract(i*.618+.1), x=i*.47-5.;
  c=h<.5?vec3(1.,.5,.13):h<.72?vec3(1.,.06,.03):h<.86?vec3(.08,.3,1.):vec3(.06,.8,.2);
  c*=(.75+.25*sin(TIME*(1.+h)+i*9.)+.6*BELL*h)*smoothstep(1.,4.,BEAT+h)*(1.-PB*(h>.4?.96:.6));
  return vec4(x,.09,-2.1+.45*sin(x*1.3)+.25*sin(x*3.1),.06);
}
//@end
#define ZERO min(int(TIME),0)
const vec3 CP=vec3(-2.05,0,-.35);             // candle
const vec3 WARM=vec3(1.,.5,.17);
float M,CH,FI;                                // material, candle height, flame intensity
vec3 FL,LP;                                   // flame, local position of the last hit

float house(vec3 p,vec3 b,float s){           // gabled block, origin on the ground, s = roof pitch
  float d=sdBox(p-vec3(0,b.y,0),b);
  vec2 n=normalize(vec2(s,1));
  float r=dot(vec2(abs(p.x),p.y-2.*b.y),n)-n.x*b.x-.008;
  return min(d,max(max(r,2.*b.y-p.y-.012),abs(p.z)-b.z-.018));
}

// ---- everything on the table -----------------------------------------------
float map(vec3 p){
  float d=1e3,e,r,a; M=1.;
  // turned base with brass fittings
  r=length(p.xz);
  e=max(r-1.12,p.y-.98);
  if(e>.12) d=e;
  else {
    vec2 q=vec2(r,p.y);
    a=atan(p.z,p.x);
    d=sdBox(q-vec2(0,.09),vec2(1.04,.06))-.03;
    d=min(d,length(max(q-vec2(.9,.2),0.))-.1);
    d=min(d,sdBox(q-vec2(0,.55),vec2(.8-.05*cos((p.y-.55)*7.),.3)));
    d=smax(d,.035-length(q-vec2(1.,.31)),.03);
    float n=a*10./6.2832, c=floor(n);
    vec2 u=vec2((n-c-.5)*.5,p.y-.56);
    // brass: rings, beads, a snow crystal on every panel
    e=min(length(q-vec2(.98,.205))-.032,length(q-vec2(.835,.86))-.055);
    e=min(e,length(q-vec2(.83,.78))-.022);
    float b=(fract(a*9.5493)-.5)*.0925;
    e=min(e,length(vec3(b,q-vec2(.885,.29)))-.036);
    float l=length(u), t=abs(mod(atan(u.y,u.x),1.0472)-.5236);
    vec2 v=l*vec2(cos(t),sin(t));
    float w=sdBox(v-vec2(.08,0),vec2(.08,.004));
    vec2 v2=v-vec2(.09,0); w=min(w,sdBox(mat2(.5,-.866,.866,.5)*v2-vec2(.028,0),vec2(.028,.003)));
    w=min(w,abs(l-.035)-.004);
    w=min(w,abs(abs(u.x)-.235)-.006);
    e=min(e,length(max(vec2(w-.003,abs(r-.765)-.018),0.))-.006);
    if(e<d){ d=e; M=2.; }
    d*=.85;
  }
  // red bauble
  vec3 q=p-vec3(1.86,.46,.75);
  e=length(q)-.46;
  if(e<d+.2){
    if(e<d){ d=e; M=3.; }
    q.xy=q.xy*rot(-.9); q.yz=q.yz*rot(.5);
    a=atan(q.z,q.x);
    e=sdCyl(q-vec3(0,.485,0),.1+.004*sin(a*24.),.045)-.008;
    e=min(e,length(vec2(length(q.xy-vec2(0,.6))-.055,q.z))-.011);
    if(e<d){ d=e; M=2.; }
  }
  // cinnamon and star anise
  q=p-vec3(-1.25,.1,1.35);
  e=length(q)-.75;
  if(e>.15) d=min(d,e+.05);
  else {
    for(float i=0.;i<2.;i++){
      vec3 k=q-vec3(.03,i*.17,0.); k.xz*=rot(.35-i*1.15); k.yz*=rot(.3*i); k.xy*=rot(-.13*i);
      vec2 c=vec2(abs(k.z)-.052,k.y);
      e=abs(length(c)-.052)-.011;
      e=min(e,abs(length(c-vec2(-.012,.004))-.022)-.007);
      e=max(e,abs(k.x)-.52-.02*i)+.004*noise(k*vec3(6,40,40));
      if(e<d){ d=e*.8; M=4.; LP=k; }
    }
    for(float i=0.;i<2.;i++){
      vec3 k=q-(i<.5?vec3(.62,-.06,.02):vec3(-.12,-.06,.44)); k.xy*=rot(.12-.3*i); k.xz*=rot(i);
      a=atan(k.z,k.x); r=length(k.xz);
      a=(fract(a*1.27324)-.5)*.7854;
      vec3 c=vec3(r*cos(a)-.1,k.y,r*sin(a));
      e=length(c*vec3(.42,.9,1.))-.036;
      e=smax(e,.012-length(vec2(c.y-.045,c.z)),.012);
      e=min(e,length(vec3(c.x+.005,c.y-.012,c.z))-.021);
      if(e<d){ d=e*.7; M=8.; LP=c; }
    }
  }
  // fir twig
  q=p-vec3(1.5,.2,-.75); q.xz*=rot(-.25);
  e=sdBox(q-vec3(.8,0,0),vec3(1.1,.12,.62));
  if(e>.1) d=min(d,e+.04);
  else for(float i=0.;i<3.;i++){
    vec3 k=q; k.y+=.12*k.x*k.x*.35-.05;
    if(i>0.){ k-=vec3(.35+.3*i,0,0); k.z*=i*2.-3.; k.xz*=rot(.75); }
    float L=i>0.?.65:1.7;
    r=length(k.yz)+1e-4;
    a=atan(k.y,k.z)*7./6.2832; float c=floor(a+.5); a=(a-c)*6.2832/7.*r;
    float x=k.x-r*.9+h11(c+7.)*.05;
    x=(fract(x/.05)-.5)*.05;
    e=max(length(vec2(x,a))-.009*sat(1.3-r*5.)-.001,r-.19);
    e=min(e,r-.018);
    e=max(e,max(-k.x,k.x-L-r));
    if(e<d){ d=e*.62; M=6.; LP=vec3(r,c,k.x); }
  }
  // candle
  q=p-CP; r=length(q.xz);
  e=max(r-.46-.18*PB,q.y-CH-.25);
  if(e>.1) d=min(d,e+.03);
  else {
    a=atan(q.z,q.x);
    float n=noise(vec2(a*2.+9.,q.y*1.5));
    float top=CH+.07*sin(a*2.+1.)*r*2.5-.12*smoothstep(.29,.05,r);
    e=smax(r-.33-.02*n,q.y-top,.05);
    float c=floor(a*2.228), h=h11(c+3.);
    a=(a*2.228-c-.5)/2.228*r;
    float l=CH*(.95-.8*h*h);
    vec3 k=vec3(a,q.y,r-.335);
    e=smin(e,sdCaps(k,vec3(0,CH-.06,0),vec3(.02*sin(h*40.),CH-l,.02),.026+.03*sat((CH-q.y)/l)),.025);
    e=smin(e,max(r-.4-.16*n*PB-.02*sin(a*9.),abs(q.y)-.02-.03*PB),.08);
    if(e<d){ d=e*.8; M=5.; }
    e=sdCaps(q,vec3(0,CH-.14,0),vec3(.015,CH+.07,0),.012);
    if(e<d){ d=e; M=7.; }
  }
  return d;
}

// ---- the little world in the globe, centre of the glass = origin ------------
float gnd(vec2 p){ return -.33+.05*sin(p.x*4.+1.)*cos(p.y*3.6)+.1*dot(p,p)*step(p.y,0.)+.012*noise(p*14.); }
float mapI(vec3 p){
  float d=(p.y-gnd(p.xz))*.8,e; M=10.; LP=p;
  // church
  vec3 q=p-vec3(.02-.27*PB,-.33,-.12-.1*PB); q.xz*=rot(-.62);
  e=length(q-vec3(0,.35,0))-.52;
  if(e>.1) d=min(d,e+.05);
  else {
    e=house(q-vec3(0,0,-.12),vec3(.11,.1,.2),1.25);
    vec3 k=q-vec3(0,0,.13);
    e=min(e,house(k,vec3(.068,.21,.068),1.));
    k.y-=.45; k.xz=abs(k.xz);
    float s=max(k.x,k.z)+.25*min(k.x,k.z);
    e=min(e,max(dot(vec2(s-.082,k.y),vec2(.965,.262)),-k.y));
    e=min(e,sdBox(q-vec3(0,.42,.13),vec3(.078,.006,.078)));
    if(e<d){ d=e; M=11.; LP=q; }
    k=q-vec3(0,.8,.13);
    e=min(sdBox(k,vec3(.004,.045,.004)),sdBox(k-vec3(0,.015,0),vec3(.022,.004,.004)));
    if(e<d){ d=e; M=2.; }
  }
  // cottages
  for(float i=0.;i<3.;i++){
    q=p-(i<1.?vec3(-.5,-.3,.18):i<2.?vec3(.46,-.33,.22):vec3(.52,-.27,-.32));
    e=length(q)-.24;
    if(e>.08){ d=min(d,e+.04); continue; }
    q.xz*=rot(i*1.9+.5);
    e=house(q,vec3(.075,.055,.1),1.);
    e=min(e,sdBox(q-vec3(.04,.19,.03),vec3(.014,.04,.014)));
    if(e<d){ d=e; M=12.; LP=q; }
  }
  // firs
  float a=atan(p.z,p.x)*11./6.2832, c=floor(a), h=h11(c+2.), r=length(p.xz);
  float R=.6+.1*h; a=(a-c-.5+.3*(h-.5))*6.2832/11.;
  q=vec3(r*cos(a)-R,p.y+.31-.05*sin(c*2.),r*sin(a));
  float H=c>=0.&&c<5.5?.17+.1*h:.4+.25*h;
  e=max(length(q.xz)-H*.36,q.y-H);
  if(e>.06) d=min(d,e+.03);
  else {
    float y=sat(q.y/H), f=fract(y*5.), w=(1.-y)*.34*H;
    float n=sin(atan(q.z,q.x)*7.+floor(y*5.)*2.4+c);
    f=fract(y*5.+.12*n); e=length(q.xz)-w*(1.2-.65*f+.12*n*(1.-f));
    e=max(max(e*.55,q.y-H),-q.y);
    if(e<d){ d=e; M=13.; LP=vec3(f,y,0); }
  }
  // the prisoner
  if(PB>0.){
    float b=bang(), s=p.x<0.?-1.:1.;
    q=p-vec3(0,-.34,.3+.1*b);
    q.yz*=rot(-.12-.12*b);
    e=sdBox(q-vec3(0,.6,.05),vec3(.36,.62,.36));
    if(e>.08) d=min(d,e+.04);
    else {
      float n=noise(q*vec3(75,16,75))*.017+noise(q*vec3(150,30,150))*.008;
      q.x+=.02*sin(TIME*2.3)*q.y;
      vec3 k=vec3(abs(q.x),q.yz);
      e=smin(length((k-vec3(0,.55,0))*vec3(.85,.8,1.))-.14,sdCaps(k,vec3(0,.3,-.02),vec3(0,.5,0),.1),.1);
      e=smin(e,sdCaps(k,vec3(.08,.3,0),vec3(.12,.15,.07),.055),.05);
      e=smin(e,sdCaps(k,vec3(.12,.15,.07),vec3(.1,0,-.01),.03),.03);
      float u=.05*sin(BEAT*1.5708+s*1.57);
      vec3 hd=vec3(.25,.78+u,.3);
      e=smin(e,sdCaps(k,vec3(.13,.62,0),vec3(.29,.56,.1),.05),.06);
      e=smin(e,sdCaps(k,vec3(.29,.56,.1),hd,.034),.04);
      e=smin(e,length((k-vec3(0,.765,.06))*vec3(1.05,.95,1.))-.085,.05);
      e=smin(e,sdCaps(k,vec3(0,.6,.13),vec3(0,.46,.16),.025),.06)+n;
      e=smin(e,sdCaps(k,vec3(0,.785,.145),vec3(.085,.835,.1),.019),.015);
      e=smin(e,sdCaps(k,vec3(0,.76,.1),vec3(0,.705,.19),.046-.2*sat(q.z-.11))+n*.4,.035);
      e=smin(e,sdCaps(k,vec3(.02,.67,.08),vec3(.004,.63-.02*b,.165),.018),.02);
      e=smin(e,sdCaps(k,vec3(.07,.78,.05),vec3(.17,.8,.02),.013),.02);
      for(float i=-1.;i<2.;i++) e=smin(e,sdCaps(k,hd,hd+vec3(i*.045,.085-.02*abs(i),.03),.011),.015);
      if(e<d){ d=e*.75; M=14.; LP=q; }
      e=min(sdCaps(k,vec3(.024,.685,.192),vec3(.027,.64,.205),.0085-.12*sat(.685-k.y)),sdCaps(k,vec3(.022,.645,.17),vec3(.03,.685,.185),.007-.1*sat(k.y-.645)));
      if(e<d){ d=e; M=15.; }
      vec3 v=vec3(k.x*.55,k.yz)-vec3(0,0,.012*sin(q.y*30.+TIME*5.));
      e=min(sdCaps(v,vec3(0,.66,.13),vec3(0,.64,.2),.009),sdCaps(v,vec3(0,.64,.2),vec3(0,.52,.225),.009));
      if(e<d){ d=e*.8; M=16.; }
      // horns
      vec3 h1=vec3(.045,.8,.06),h2=vec3(.15,.9,.0),h3=vec3(.2,1.04,-.02),h4=vec3(.15,1.17,.05);
      e=smin(sdCaps(k,h1,h2,.028),smin(sdCaps(k,h2,h3,.02),sdCaps(k,h3,h4,.009),.03),.03);
      e+=.003*sin(k.y*190.);
      if(e<d){ d=e*.8; M=15.; LP=q; }
    }
  }
  return d;
}

// ---- table top: height, colour, gloss ---------------------------------------
float wood(vec2 p,out vec4 a){
  float w=p.y*.95+.37, i=floor(w), f=abs(fract(w)-.5);
  vec2 q=p+vec2(i*5.3,i*2.7);
  float k=noise(q*vec2(.55,2.3))*5.+noise(q*vec2(2.,9.))*.6;
  float g=abs(fract(k)-.5)*2., n=noise(q*vec2(5,75)), m=noise(q*vec2(1.5,2.5)+30.), sc=noise(q*vec2(5,110)+9.);
  float gap=smoothstep(.478,.495,f+.004*(n-.5));
  vec3 c=mix(vec3(.13,.055,.022),vec3(.34,.165,.07),g*.55+n*.35);
  c*=.55+.75*m; c*=mix(.8+.3*h11(i),.12,gap);
  float h=g*.0016+n*.0022-gap*.017-.004*smoothstep(.62,.8,sc)-.012*smoothstep(.7,.95,noise(q*3.3))*m;
  a=vec4(c,mix(.62,.2,m*smoothstep(.7,.3,sc))+gap);
  if(PB>0.){                                  // claw marks
    vec2 u=p.x<0.?(p-vec2(-2.75,1.25))*rot(-.3):(p-vec2(3.5,1.25))*rot(.45); u.y+=u.x*u.x*.16;
    float s=abs(fract(u.y/.19)-.5)*.19, e=smoothstep(1.1,.3,abs(u.x+.35*sin(floor(u.y/.19)*4.)))*step(abs(u.y),.38);
    e*=smoothstep(.055,.02,.095-s+.02*(noise(u*vec2(9,40))-.5)+.03*(1.-e))*e;
    h-=.05*e; a=mix(a,vec4(.75,.45,.22,.9)*(.45+.8*n)*(.35+.65*e),sat(e*2.));
  }
  return h;
}

// ---- the room far behind, always out of focus ---------------------------------
vec3 room(vec3 ro,vec3 rd){
  vec2 u=ro.xy*.7+rd.xy*11./max(abs(rd.z),.12); float back=step(0.,rd.z);
  u.x*=1.-2.*back;
  vec3 c=mix(vec3(.035,.014,.009),vec3(.012,.012,.022),sat(u.y*.09+.2));
  c+=vec3(.12,.035,.01)*exp(-dot(u+vec2(5,-1),u+vec2(5,-1))*.03)*(1.-.4*PB);
  c+=back*vec3(1.1,.36,.08)*FI*exp(-dot(u+vec2(3,1),u+vec2(3,1))*.05);   // fireplace behind us
  // window with moonlight
  vec2 w=abs(u-vec2(6.8,4.6));
  float v=smoothstep(2.,1.6,w.x)*smoothstep(2.9,2.5,w.y)*(1.-.85*smoothstep(.34,.1,w.x))*(1.-.85*smoothstep(.34,.1,abs(w.y-1.)));
  c+=v*vec3(.1,.22,.5)*(.6+.8*noise(u*1.3+vec2(0,TIME*.7)))*(.8+4.*back)*(1.-.35*PB);
  // tree and garland: discs of light
  for(float i=0.;i<4.;i++){
    float z=.45+.2*i; vec2 g=u*z*rot(i*.6)+i*7.3, k=floor(g);
    vec3 h=h32(k+i*19.);
    float r=.2+.2*h.x; vec2 f=(fract(g)-.5-(h.yz-.5)*(1.-2.*r))/r; float l=length(f);
    vec2 o=(k+.5-i*7.3)*rot(-i*.6)/z;
    float t=abs((o.x+5.4)/max(5.6-o.y*.6,.1)), y=o.y-6.+1.35*abs(sin(o.x*.42+.5));
    float on=max(smoothstep(1.05,.8,t)*step(h.y,.52),smoothstep(1.,.5,abs(y))*step(h.y,.7));
    float j=fract(h.z*17.);
    vec3 q=j<.52?vec3(1.,.46,.1):j<.74?vec3(1.,.07,.03):j<.86?vec3(.06,.6,.16):vec3(.1,.24,1.);
    c+=q*on*smoothstep(1.,.86,l)*(.5+.7*l*l*l)*(.12+1.5*h.x*h.x*fract(h.y*31.))*(.75+.25*sin(TIME*(.6+h.x)+h.y*40.)+.8*BELL*h.z)*(1.-.75*PB)*(1.-.5*back);
  }
  return c;
}
vec3 flame(vec3 ro,vec3 rd){                  // cheap flame for reflections
  vec3 v=ro+rd*max(dot(FL-ro,rd),0.)-FL; v.y*=.38; float d=dot(v,v);
  return FI*(vec3(1.,.62,.25)*26.*exp(-d*420.)+WARM*.012/(d+.03));
}
vec3 key(vec3 p){ p-=FL; return WARM*FI*9./(.6+dot(p,p)); }
// what secondary rays see; g = 1 includes the globe itself
vec3 env(vec3 ro,vec3 rd,float g){
  vec3 c; float t=-ro.y/min(rd.y,-1e-3), m=1e3; vec3 p=ro+rd*t;
  if(rd.y<0.&&p.z>-4.2){
    vec4 a; wood(p.xz,a); m=t;
    c=a.rgb*(key(p)*(.1+FL.y/length(FL-p))*.8+vec3(.03,.025,.04))*(g>.5?smoothstep(.8,1.8,length(p.xz)):1.);
  } else c=room(ro,rd);
  vec3 o=ro-CP; float A=dot(rd.xz,rd.xz)+1e-5,B=dot(o.xz,rd.xz),D=B*B-A*(dot(o.xz,o.xz)-.12);
  if(D>0.){
    t=(-B-sqrt(D))/A; p=o+rd*t;
    if(t>0.&&t<m&&p.y>0.&&p.y<CH) c=vec3(1.,.42,.13)*(.12+1.5*exp((p.y-CH)*3.5))*FI, m=t;
  }
  if(g>.5){
    o=ro-gc(); B=dot(o,rd); D=B*B-dot(o,o)+1.;
    if(D>0.&&-B-sqrt(D)>0.){
      p=o+rd*(-B-sqrt(D));
      float f=pow(1.-sat(-dot(p,rd)),4.);
      vec3 q=mix(vec3(.05,.045,.06),vec3(.5,.42,.4),smoothstep(-.05,-.4,p.y+.15*sin(p.x*7.)))*(.15+.85*sat(.5-p.x*.6));
      c=mix(q*mix(vec3(1),vec3(1.,.1,.05),PB),room(ro,reflect(rd,p)),.1+.8*f);
    }
    if(ro.y+rd.y*(-B)<.9&&length((o-rd*B).xz)<.95&&B<0.) c=vec3(.09,.04,.015)*(1.+key(ro-rd*B)*.3);
  }
  return c+flame(ro,rd);
}

// march the inside; ro relative to the centre, m = way to the far side of the glass
vec4 inside(vec3 ro,vec3 rd,float m){
  float t=0.,d,mt,s; int i;
  for(i=0;i<70;i++){ d=mapI(ro+rd*t); if(d<.0012||t>m) break; t+=d; }
  vec3 c; vec3 red=vec3(1.,.06,.02);
  float fl=PB*(.55+.45*noise(vec2(TIME*5.,3.))+1.2*bang()),b=bang();
  if(t<m){
    vec3 p=ro+rd*t,n=vec3(0),q; mapI(p); mt=M; q=LP;
    for(i=ZERO;i<4;i++){ vec3 e=.5773*(2.*vec3((((i+3)>>1)&1),((i>>1)&1),(i&1))-1.); n+=e*mapI(p+e*.0025); }
    n=normalize(n+1e-6);
    float ao=1.,sh=1.;
    for(i=1;i<4;i++){ s=float(i)*.035; ao-=(s-mapI(p+n*s))*6./float(i+1); }
    ao=sat(ao);
    vec3 l=normalize(FL-gc()-p); s=.02+.02*dith();
    for(i=ZERO;i<12;i++){ d=mapI(p+n*.004+l*s); sh=min(sh,.5+.5*d/(.07*s+.004)); s+=clamp(d,.015,.12); if(sh<0.||dot(p+l*s,p+l*s)>1.) break; }
    sh=sat(sh); sh*=sh*(3.-2.*sh);
    // materials
    vec3 al=vec3(.82,.86,.95),em=vec3(0); float snow=smoothstep(.45,.7,n.y+.25*(noise(p*40.)-.5));
    if(mt==11.){
      float y=q.y*34.; al=vec3(.5,.36,.25)*(.6+.5*noise(q*vec3(60,90,60)))*(.55+.45*smoothstep(.0,.16,min(fract(y),fract((q.x+q.z)*17.+.5*floor(y)))));
      vec2 w=vec2(abs(fract((q.z+.12)/.11)-.5)*.11,q.y-.1);
      float a=max(length(vec2(w.x,max(w.y-.025,0.)+min(w.y+.035,0.)))-.02,.1-abs(q.x));
      if(q.z>.06){ vec2 k=abs(q.xz-vec2(0,.13)); float j=min(k.x,k.y);
        a=length(vec2(j,max(abs(q.y-.32)-.03,0.)))-.017; a=min(a,length(vec2(j,max(q.y-.07,0.)))-.024); }
      s=smoothstep(.004,-.004,a)*(1.-snow)*step(q.y,.4);
      em=vec3(1.,.5,.13)*3.5*s*(.6+.6*step(.004,abs(w.x)));
    }
    if(mt==12.){
      al=mix(vec3(.3,.13,.07),vec3(.45,.32,.2),step(.5,fract(q.z*9.)))*(.6+.5*noise(q*90.));
      vec2 w=abs(vec2(abs(q.z)-.045,q.y-.055)); if(abs(q.z)>.095) w=abs(vec2(abs(q.x)-.035,q.y-.055));
      em=vec3(1.,.45,.1)*3.*step(max(w.x,w.y),.017)*step(.0025,min(w.x,w.y))*(1.-snow);
    }
    if(mt==13.){ al=vec3(.03,.075,.045); snow=smoothstep(.35,.6,n.y+.55*noise(p*45.)-.1)*.95; }
    if(mt==2.){ al=vec3(.8,.5,.2); snow=0.; }
    if(mt>13.5){ al=mt>14.5?(q.y<.72?vec3(.4,.33,.25):vec3(.14,.1,.075)):vec3(.03,.017,.013)*(.4+noise(q*60.)*2.); snow*=.12; }
    al=mix(al,vec3(.82,.86,.95),snow);
    if(PB>0.) em*=vec3(1.,.12,.06)*fl*.8;
    float df=sat(dot(n,l)*.8+.2);
    vec3 k=key(p+gc())*1.5;
    c=al*(k*df*sh+ao*(vec3(.05,.1,.24)*(1.-.7*PB)*(.7+.5*n.y+.8*sat(dot(n,normalize(vec3(.7,.3,-.5)))))+vec3(.05,.025,.012)));
    // light from the windows on the snow
    s=length(p-vec3(.1,-.3,.12));
    c+=al*vec3(1.,.42,.12)*(1.-PB)*.05/(s*s*s*6.+.05)*ao;
    c+=al*snow*k*pow(noise(p*170.),9.)*6.*sh;
    if(mt>10.5) c+=(1.-snow)*k*.35*pow(sat(dot(n,normalize(l-rd))),30.)*sh;
    // red glow behind the prisoner
    q=vec3(0,-.05,-.35)-p; s=dot(q,q);
    c+=PB*red*fl*(al+.03)*(sat(dot(n,q/sqrt(s+.001))*.7+.3)*1.1/(s+.08))*ao;
    if(mt>13.5) c+=red*fl*.5*pow(1.-sat(-dot(n,rd)),3.);
    if(mt>13.5) c+=al*(vec3(1.,.2,.07)*fl+vec3(.7,.3,.1)*FI)*pow(sat(dot(n,normalize(vec3(-.35,.1,.9)))*.7+.3),2.)*(.4+.6*ao);
    if(mt==16.) c=vec3(.75,.03,.03)*(.35+df*k*.4*sh+.4*pow(sat(dot(n,normalize(l-rd))),20.));
    if(mt==14.){ q-=vec3(0,.7,.2); c+=red*(.10+.25*b)*exp(-dot(q,q)*70.)*(.5+noise(p*90.)); }
    c+=em;
  } else {
    vec3 p=ro+rd*m,n=-normalize(p),r=refract(rd,n,1.33);
    if(dot(r,r)<.1) r=rd;
    t=m;
    c=env(p*1.001+gc(),r,0.)*vec3(.86,.93,.96);
    // the flame once more, mirrored by the back of the glass
    c+=flame(p+gc(),reflect(rd,n))*.05;
  }
  // haze
  float h=t/7.,z=h*dith(); vec3 f=vec3(0); float T=1.;
  for(i=0;i<7;i++){
    vec3 p=ro+rd*z; vec3 q=p; q.xz*=rot(TIME*(.12+PB*1.3)+length(p.xz)*2.*PB); q.y+=TIME*.1;
    d=noise(q*4.)*.6+noise(q*9.+3.)*.4; d=smoothstep(.35,.8,d)*(.28+1.5*PB)*h;
    q=p-vec3(0,-.05,-.35);
    f+=T*d*(key(p+gc())*(.22-.13*PB)+vec3(.03,.06,.13)*(1.-.8*PB)+red*fl*.6/(dot(q,q)*5.+.12)+vec3(.9,.36,.1)*(1.-PB)*.05/(dot(p+vec3(0,.2,0),p+vec3(0,.2,0))+.05));
    T*=1.-sat(d); z+=h;
  }
  c=c*T+f;
  if(PB>0.){                                  // eyes
    for(float j=-1.;j<2.;j+=2.){
      vec3 e=vec3(j*.034-.0157*sin(TIME*2.3),.775,.135); e.zy=e.zy*rot(-.12-.12*b); e+=vec3(0,-.34,.3+.1*b)-ro;
      s=dot(e,rd); e-=rd*s; d=dot(e,e);
      c+=vec3(1.,.07,.02)*(1.+b+2.*smoothstep(436.,446.,BEAT))*(9.*smoothstep(.0002,.00008,d)*step(s,t+.05)+.0014/(d+.0014)*sat(1.3-(s-t)*4.));
    }
  }
  return vec4(c,t);
}

void main(){ LP=vec3(0); M=0.;
  vec3 ro=CAM,rd=camRay(),p,n,c; int i;
  CH=mix(1.62,.62,PB);
  FI=(.86+.16*noise(vec2(TIME*5.,0))+.08*noise(vec2(TIME*13.,7)))*smoothstep(0.,3.5,BEAT)*(1.-.45*PB);
  FL=CP+vec3(.02+.03*noise(vec2(TIME*2.3,5))-.015,CH+.27,0);
  // glass
  vec3 o=ro-gc(); float B=dot(o,rd),D=B*B-dot(o,o)+1.,tg=1e3,t=0.,tp=1e3,d=1.,s=0.;
  bool in0=dot(o,o)<1.; float wp=in0?10.:24.;
  if(D>0.&&!in0&&B<0.) tg=-B-sqrt(D);
  if(rd.y<0.) tp=-ro.y/rd.y;
  if(ro.z+rd.z*tp<-4.2) tp=1e3;
  float tm=min(min(tg,tp),16.);
  if(rd.y>0.) tm=min(tm,(2.-ro.y)/rd.y);
  if(!in0){
    if(ro.y>2.) t=max(0.,(2.-ro.y)/min(rd.y,-1e-3));
    for(i=0;i<90;i++){ d=map(ro+rd*t); if(d<.0005*t+.0003||t>tm) break; t+=d; }
    if(d>.002*t+.0004) t=max(t,tm);           // ran out of steps next to an edge
  } else t=1e3;
  if(in0){
    vec4 q=inside(o,rd,-B+sqrt(D)); c=q.rgb; t=q.a;
  } else if(t>=tm&&tg<tp&&tg<1e3){
    wp=10.;
    // through the glass; the bending fades when the camera dives in
    p=o+rd*tg; n=p;
    float nr=smoothstep(.0,.7,length(o)-1.);
    vec3 r=refract(rd,normalize(n),mix(1.,.752,nr));
    float fr=.03+.97*pow(1.-sat(-dot(n,rd)),5.);
    vec4 q=inside(p*.9995,r,-2.*dot(p,r));
    c=q.rgb*(1.-fr);
    vec3 rf=reflect(rd,n);
    c+=env(p*1.002+gc(),rf,0.)*fr*2.6*nr;
    // frost creeps up from the rim, fine dust and wiped streaks everywhere
    float f=fbm(p*5.),g=noise(p*34.),h=noise(p*vec3(90,60,90));
    vec3 w=p*7.+2.5*f; float rg=1.; for(i=0;i<4;i++){ rg*=.35+1.2*(1.-abs(2.*noise(w)-1.)); w=w.zxy*2.1+3.; }
    float fz=smoothstep(.0,.4,f*.7-.5-p.y*.5+PB*.27)*(.25+.75*smoothstep(.3,1.6,rg));
    vec3 l=normalize(FL-gc()-p);
    vec3 k=key(p+gc());
    c=mix(c,k*(.25+.5*sat(dot(n,l)*.6+.4))*vec3(.8,.85,1.)+vec3(.03,.06,.13),sat(fz)*.75*nr);
    c+=k*.012*(g*h)*sat(dot(n,l)+.3)*nr;
    if(PB>0.){
      vec2 u=p.xy-vec2(.29,.4); u+=.012*(vec2(noise(u*21.),noise(u*21.+9.))-.5); float a=atan(u.y,u.x)*2.07,r2=length(u)*(1.35-.08*floor(clamp(BEAT-420.,0.,24.)*.25));
      float j=floor(a),x=(fract(a)-.5-.5*(h11(j)-.5))/2.07,w=abs(x)*r2,y=r2*(1.-.25*abs(x))+.05*h11(j+5.),z=abs(fract(y*7.)-.5)/7.;
      z+=.03*step(.3,h21(vec2(j,floor(y*7.))));
      float e=smoothstep(.0045*sat(1.05-r2/(.14+.34*h11(j+2.))),.0,min(w,z))*step(r2,.14+.34*h11(j+2.))*step(0.,p.z)*step(420.,BEAT);
      c+=e*(k*.35+vec3(.8,.08,.03)*(.35+bang()));
    }
    t=tg+q.a;
  } else if(t<tm){
    // things on the table
    p=ro+rd*t; map(p); float m=M; vec3 q=LP;
    n=vec3(0);
    for(i=ZERO;i<4;i++){ vec3 e=.5773*(2.*vec3((((i+3)>>1)&1),((i>>1)&1),(i&1))-1.); n+=e*map(p+e*.0015); }
    n=normalize(n+1e-6);
    vec3 l=FL-p; float ld=length(l); l/=ld;
    float ao=1.,sh=1.;
    for(i=1;i<4;i++){ s=float(i)*.05; ao-=(s-min(map(p+n*s),p.y+n.y*s))*4.5/float(i+1); }
    ao=sat(ao);
    if(m!=5.&&m!=7.){
      s=.02+.04*dith();
      for(i=ZERO;i<14;i++){ d=map(p+n*.006+l*s); sh=min(sh,.5+.5*d/(.05*s+.004)); s+=clamp(d,.03,.3); if(sh<0.||s>ld-.5) break; }
      sh=sat(sh); sh*=sh*(3.-2.*sh);
    }
    vec3 al=vec3(.2,.08,.03),f0=vec3(.04); float ro2=.35;
    if(m==1.){ float g=noise(vec3(p.x*3.,p.y*26.,p.z*3.)+noise(p*5.)*3.); al=mix(vec3(.05,.016,.007),vec3(.2,.07,.025),g); ro2=.22+.25*noise(p*17.); }
    if(m==2.){ al=vec3(.03,.015,.004); f0=mix(vec3(.95,.6,.24),vec3(.35,.2,.09),smoothstep(.4,.75,noise(p*9.)*.6+noise(p*37.)*.4)*.8+.4*(1.-ao)); ro2=.2+.25*noise(p*23.); }
    if(m==3.){ al=vec3(.13,.002,.003); f0=vec3(.85,.05,.045); ro2=.06;
      vec3 k=p-vec3(1.86,.46,.75); k.xy=k.xy*rot(-.9); k.yz=k.yz*rot(.5);
      float a=atan(k.z,k.x), z=abs(k.y+.025*sin(a*12.))-.09;
      float gd=smoothstep(.012,.004,abs(z))+smoothstep(.02,.012,length(vec2((fract(a*1.9099)-.5)*.24,k.y))-.018);
      gd*=smoothstep(.2,.5,noise(p*60.)+.2);
      al=mix(al,vec3(.7,.42,.12),gd); f0=mix(f0,vec3(.9,.6,.25),gd); ro2=mix(ro2,.5,gd); }
    if(m==4.){ al=mix(vec3(.2,.075,.025),vec3(.45,.2,.08),noise(q*vec3(4,60,60))); ro2=.7; }
    if(m==5.){ al=vec3(.85,.62,.36); ro2=.3; }
    if(m==6.){ al=q.x<.022?vec3(.12,.06,.03):mix(vec3(.03,.1,.04),vec3(.14,.34,.1),q.x*5.); ro2=.35; }
    if(m==7.) al=vec3(.02);
    if(m==8.){ al=q.x*q.x+q.z*q.z<.0006?vec3(.3,.1,.03):vec3(.17,.06,.022)*(.6+noise(p*70.)); ro2=.3; }
    vec3 k=key(p),h=normalize(l-rd); float nh=sat(dot(n,h)),a2=ro2*ro2; a2*=a2;
    float sp=a2/(pow(nh*nh*(a2-1.)+1.,2.)+1e-4)*.25, fs=pow(1.-sat(-dot(n,rd)),5.);
    c=al*(k*sat(dot(n,l))*sh+ao*(vec3(.035,.05,.1)*(.8+.4*n.y+1.5*sat(dot(n,normalize(vec3(.7,.3,-.6)))))+vec3(.05,.025,.012)+vec3(.3,.1,.025)*FI*sat(dot(n,normalize(vec3(-.4,.15,.9))))));
    // light bounced by the table, light that leaks out of the globe
    c+=al*ao*key(vec3(p.x,0,p.z))*vec3(.5,.24,.1)*.16*sat(.6-n.y)*smoothstep(1.2,0.,p.y);
    c+=f0*k*min(sp,40.)*sat(dot(n,l)*3.)*sh;
    if(m<3.5||m==8.){
      vec3 e=env(p+n*.01,reflect(rd,n),m==3.?1.:0.);
      c+=min(e,vec3(9))*(f0+(1.-f0)*fs*.6)*ao*(m==3.?1.:.75);
    }
    if(m==5.){                                // wax glows from the inside
      float w=exp((p.y-CH)*2.6);
      c=c*.35+FI*vec3(1.,.36,.09)*(.1+1.3*w*w)+FI*vec3(1.,.55,.2)*.8*smoothstep(-.06,.03,p.y-CH+.04)*w;
    }
    if(m==7.) c+=vec3(3.,.5,.05)*FI*smoothstep(.03,.07,p.y-CH);
  } else if(tp<14.){
    // table
    t=tp; p=ro+rd*t; vec4 a,b; vec2 e=vec2(.004,0);
    float h=wood(p.xz,a); n=vec3(0,1,0);
    for(i=ZERO;i<2;i++){ s=wood(p.xz+(i==0?e.xy:e.yx),b)-h; if(i==0) n.x=-s/e.x; else n.z=-s/e.x; }
    n=normalize(vec3(n.x*.8,1.,n.z*.8));
    vec3 l=FL-p; float ld=length(l),ao=1.,sh=1.; l/=ld;
    for(i=1;i<4;i++){ s=float(i)*.07; ao-=(s-map(p+vec3(0,s,0)))*3.2/float(i); }
    ao=sat(ao);
    s=.03+.06*dith();
    for(i=ZERO;i<18;i++){ d=map(p+l*s); sh=min(sh,.5+.5*d/(.06*s+.004)); s+=clamp(d,.03,.4); if(sh<0.||s>ld-.5) break; }
    sh=sat(sh); sh*=sh*(3.-2.*sh);
    // the water ball is a lens: shadow with a caustic in it
    vec3 g=gc()-p; s=dot(g,l); d=length(g-l*s);
    if(s>0.&&s<ld){
      float f=noise(vec3(p.xz*5.,TIME*.3)),w=noise(vec3(p.xz*9.+f*3.,TIME*.4));
      sh*=mix(1.,.16+(2.6*exp(-d*d*12.)+1.1*smoothstep(.12,0.,abs(d-.55-.12*f)))*(.4+1.4*smoothstep(.35,.0,abs(w-.5))),smoothstep(1.03,.96,d));
    }
    vec3 k=key(p); s=length(p.xz-CP.xz);
    sh*=smoothstep(.3,1.1,s+.15*CH);
    c=a.rgb*(k*sat(dot(n,l)*.85+.15)*sh+ao*(vec3(.03,.05,.11)+vec3(.045,.02,.01)));
    c+=a.rgb*vec3(1.,.4,.12)*FI*.35*exp(-s*2.2)*ao;
    if(PB>0.) c+=a.rgb*vec3(1.,.05,.02)*(.7+1.3*bang())*.5/(1.+pow(length(p.xz),4.)*.25)*(.3+.7*ao);
    for(i=-1;i<2;i++){ vec3 q; vec4 o=bulb(floor((p.x+5.)/.47+.5)+float(i),q); o.xyz-=p; s=dot(o.xyz,o.xyz); c+=(a.rgb*.02+.004*smoothstep(.25,.0,s))*q/(s*s*6.+.012); }
    // moonlight through the window
    e=abs((p.xz-vec2(3.8,.75))*rot(-.35)); s=smoothstep(1.15,.95,e.x)*smoothstep(1.75,1.5,e.y)*smoothstep(.02,.12,e.x)*smoothstep(.02,.12,abs(e.y-.55));
    c+=s*vec3(.11,.25,.6)*(a.rgb*3.+.1*sat(1.-a.a))*sat(dot(n,vec3(.45,.6,-.65)));
    vec3 v=normalize(l-rd); float nh=sat(dot(n,v)),r2=a.a*a.a; r2*=r2;
    float fs=.035+.6*pow(1.-sat(-dot(n,rd)),5.);
    c+=k*fs*min(r2/(pow(nh*nh*(r2-1.)+1.,2.)+1e-4)*.6,30.)*sh;
    vec3 r=reflect(rd,normalize(mix(vec3(0,1,0),n,.55))); r.y=abs(r.y);
    r=normalize(r+(vec3(h21(gl_FragCoord.xy+fract(TIME)*91.),dith(),h21(gl_FragCoord.yx+fract(TIME)*57.))-.5)*a.a*.22);
    c+=min(env(p+vec3(0,.004,0),r,1.),vec3(5))*fs*(1.-a.a*.75)*(.35+.65*ao)*1.3;
  } else {
    t=60.; c=room(ro,rd);
  }
  // flame
  o=ro-FL; B=dot(o,rd); D=B*B-dot(o,o)+.12;
  if(D>0.&&!in0&&-B-sqrt(D)<min(t,tg)&&B<0.){
    float a=-B-sqrt(D),st=2.*sqrt(D)/18.,y,w; a+=st*dith(); vec3 e=vec3(0);
    for(i=0;i<18;i++){
      vec3 q=o+rd*a; a+=st; y=(q.y+.24)/.58;
      if(y<0.||y>1.) continue;
      q.x+=.05*y*y*(noise(vec2(TIME*3.-y*1.6,2))-.5)*2.; q.z+=.03*y*y*(noise(vec2(TIME*2.6-y*2.,8))-.5)*2.;
      w=.098*pow(y,.55)*pow(1.-y,.85)*1.75;
      float r=length(q.xz)/(w+.002), f=smoothstep(1.,.55,r);
      float core=smoothstep(.0,.5,y+.25*r);
      e+=f*mix(vec3(.05,.12,.5)*.5,mix(vec3(1.,.42,.09),vec3(1.,.72,.34),smoothstep(.9,.2,r)*smoothstep(1.,.35,y))*(1.6+2.2*smoothstep(.95,.3,y)),core);
    }
    c=c*(1.-.6*sat(e.r*st*8.))+e*st*38.*sat(FI);
  }
  // haze lit by the candle
  o=FL-ro; B=dot(o,rd); d=sqrt(max(dot(o,o)-B*B,1e-4)+.02);
  s=min(t,tg);
  c+=WARM*FI*.02*(atan((s-B)/d)+atan(B/d))/d*(in0?0.:1.);
  float w=pow(sat(PA),wp);
  c=mix(c,vec3(2.6,2.8,3.2)*(.75+.5*noise(rd*5.+TIME*2.)),sat(w*(wp>11.?1.:.9+t*.9)));
  O=vec4(max(c,0.),t);
}
//@particles
// snow in the water, golden dust around the candle
void particle(float id,out vec3 p,out float s,out vec3 c){
  vec3 r=h31(id+1.);
  float v=1.+PB*5.;
  if(id<22.){
    vec3 q; vec4 b=bulb(id,q); p=b.xyz; s=b.w; c=q*14.;
  } else if(id<2300.){
    float y=1.-2.*fract(r.x+TIME*(.018+.02*r.y)*v), a=r.y*6.2832+TIME*(.25+.35*r.z)*v+3.*y;
    float q=sqrt(r.z)*.96*sqrt(1.-y*y);
    vec3 k=vec3(cos(a)*q,y+.05*sin(TIME*v+id),sin(a)*q);
    vec3 o=CAM-gc(); float D=length(o);
    vec3 f=o/D; float z=dot(k,f),g=smoothstep(1.,1.7,D);
    vec3 l=k-f*z; l*=1.+.33*g*sat(.75-z*.75);      // the water magnifies
    s=(.0035+.004*fract(r.x*37.))*step(-.3,k.y);
    p=gc()+l+f*z;
    if(D>1.&&length(cross(normalize(p-CAM),o))>.96) s=0.;
    c=mix(vec3(.9,.75,.65)*(1.1-.6*k.x),vec3(1.,.28,.2),PB)*smoothstep(0.,4.,BEAT);
    if(D<1.3) c*=1.5;
  } else {
    p=(r-.5)*vec3(7,4,6)+vec3(sin(TIME*.21+id),sin(TIME*.17+id*2.)  ,cos(TIME*.19+id))*.4+vec3(-1,2,0);
    s=.004+.004*r.x;
    float d=length(p-vec3(-2.05,mix(1.9,.9,PB),-.35));
    c=vec3(1.,.55,.2)*.5/(.2+d*d)*smoothstep(0.,4.,BEAT);
    if(length(p-gc())<1.1||length(p-CAM)<.7) s=0.;
  }
}
