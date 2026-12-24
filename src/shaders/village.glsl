// snowed-in village: a postcard until bar 32, then something walks in and the lights die
//@shared
// a light that burns until beat b and flickers before it dies
float lit(float b){ return BEAT>b?0.:BEAT>b-.8?.25+.75*step(.5,h11(floor(BEAT*13.)+b*7.)):1.; }
#define TURN max(BEAT-128.,0.)
#define TREE vec3(-2.6,0,17)
// the darkness walks down the street towards the camera, the last rows hold out longest
float off(float z){ return z>-34.?134.6-z*.075:153.3-z*.03; }
// he walks one step per beat, prints and shadow share this
float walk(){ return 23.7-1.35*(floor(TURN)+smoothstep(0.,.45,fract(TURN))); }
float base(vec2 p){ return 15.*smoothstep(19.,100.,abs(p.x))+4.*smoothstep(32.,56.,p.y)+9.*smoothstep(75.,140.,p.y); }
// one building per 20x13 cell. LO centre, H half width/half depth/wall height/roof slope, S seed,
// F direction of the ridge, TT eaves face the street
vec3 LO=vec3(0); vec4 H=vec4(0); float S=0.; vec2 F=vec2(1,0); bool TT=false;
vec2 loc(vec2 p){ return vec2(dot(p,vec2(-F.y,F.x)),dot(p,F)); }
void cell(vec2 p){
  vec2 c=floor(p/vec2(20,13)), m=vec2(c.x<0.?-1.:1.,1);
  S=h21(c+7.3);
  LO=vec3(c*vec2(20,13)+vec2(10,6.5),0);
  bool in1=abs(c.x+.5)<1.;
  if(in1) LO.x=m.x*(c.y==0.||c.y==1.?13.8:10.6+S*1.5);
  H=vec4(3.5+.8*fract(S*7.1),4.+.7*fract(S*13.3),S>.3?5.35:3.2,.85+.35*fract(S*23.7));
  if(in1?c.y<-5.||c.y>2.:S<.35||abs(c.y)>5.||abs(c.x+.5)>4.) H.x=0.;
  float a=(fract(S*91.)-.5)*.25;
  F=vec2(-m.x*cos(a),sin(a)); TT=fract(S*37.)>.6;
  if(TT) F=vec2(-F.y,F.x);
  if(p.y>39.&&abs(p.x)<20.){ LO.xy=vec2(3,68); H=vec4(5.6,10,9,1.15); F=vec2(0,-1); TT=false; S=.77; }
  LO=vec3(LO.x,base(LO.xy),LO.y);
}
vec3 warm=vec3(1.,.52,.18), ember=vec3(1.,.04,.01), white=vec3(.8,.86,.95);
vec3 lamp(float i){ return vec3(mod(i,2.)*9.2-4.6,3.55,13.*floor(i/2.)-52.); }
float lampOn(float i){ return i==2.?BEAT>159.?0.:BEAT>155.8&&fract(BEAT)<.2?.04:1.:lit(off(13.*floor(i/2.)-52.)+.35+mod(i,2.)*.3); }
//@end

float R=0.,M=0.; vec3 Q=vec3(0),RD=vec3(0,1,0); vec2 CC=vec2(99); bool LOW=false; // RD: marching direction, LOW: no small details
float GAP=.01; // step past a cell border, wide while sampling normals so that borders leave no lines
void u(float d,float m){ if(d<R){ R=d; M=m; } }
// way along the ray to the border of a grid cell
float leave(vec2 p,vec2 s){ p=(s*.5-(mod(p,s)-s*.5)*sign(RD.xz))/max(abs(RD.xz),1e-4); return min(p.x,p.y)+GAP; }

float arch(vec2 p,float r,float h){ return p.y>h?length(p-vec2(0,h))-r:max(abs(p.x)-r,-h-p.y); }
// relief of a house wall (GZ gable side, WA coordinate along it). x height, y part: 0 plaster 1 timber 2 glass 3 frame 4 shutter 5 door 6 planks
bool GZ=false; float WA=0.;
vec2 wall(vec3 p){
  GZ=abs(p.z)-H.y>abs(p.x)-H.x; WA=GZ?p.x:p.z;
  bool gab=GZ, front=TT?!gab&&p.x<0.:gab&&p.z>0.; float a=WA, y=p.y, hl=gab?H.x:H.y;
  bool ch=H.z>8., tim=fract(S*51.)>.45;
  float sp=ch?(gab?4.1:3.2):1.95, st=ch?30.:2.7, n=floor((hl-.95)/sp), f=max(floor(y/st),0.), i=clamp(round(a/sp),-n,n);
  if(f>1.5) i=0.;
  vec2 q=vec2(a-i*sp,y-f*st-(ch?4.8:1.55)), r=vec2(0);
  float top=H.z+H.x*H.w;
  bool win=gab?(abs(i*sp)+.75)*H.w+f*st+2.5<top:f*st+2.4<H.z;
  if(ch) win=!gab||i!=0.;
  if(!ch){
    if(y>2.7){
      if(tim){
        float e=min(min(abs(y-2.8),abs(y-5.42)),abs(sp*.5-abs(q.x))), yl=y-f*2.7;
        if(yl<.95) e=min(e,abs(abs(q.x)-sp*.5*(yl-.1)/.8)*.75);
        e=min(e,abs(yl-.93));
        r=e<.085?vec2(.04,1):vec2(0);
      } else r=vec2(.03-.025*smoothstep(.45,.5,abs(fract(y*4.)-.5)),6);
    }
    if(front&&f==0.&&i==0.){
      q.y+=.45; float e=sdBox(q,vec2(.5,1.05));
      if(e<.12) r=e>0.?vec2(.06,1):vec2(-.12+.04*step(.12,abs(q.x))*step(.2,abs(q.y-.1)),5);
      return r;
    }
  } else r.x=.12*smoothstep(.05,0.,sp*.5-abs(q.x)-.3);
  if(win){
    float e=ch?arch(q,.62,1.5):sdBox(q,vec2(.46,.62));
    if(e<0.) r=min(abs(q.x),abs(abs(q.y-.1)-(ch?.6:0.)))<.025?vec2(-.06,3):vec2(-.13,2);
    else if(e<.09) r=vec2(.05,ch?0.:3.);
    else if(!ch&&abs(q.y+.75)<.07&&abs(q.x)<.6) r=vec2(.13,7);
    else if(!ch&&abs(abs(q.x)-.73)<.18&&abs(q.y)<.64) r=vec2(.05-.02*step(.35,fract(q.y*9.)),4);
  }
  return r;
}

float fir(vec3 p,float h){
  float y=p.y/h, r=length(p.xz);
  if(y>1.1||r>h*.34+.6) return max(r-h*.3,p.y-h);
  float a=atan(p.z,p.x+1e-5), k=y*10.+.3*sin(a*5.+h)+.15*sin(a*13.), f=fract(k), b=abs(sin(a*6.+floor(k)*2.4));
  float d=r-(1.-y)*h*.3*(1.1-.5*f-.2*b*(1.-f))-.03;
  if(d<.5&&!LOW) d-=.16*noise(p*4.5)+.1*noise(p*11.)-.12;
  return max(d,p.y-h)*.55;
}

float hoofs(vec2 p){                           // depth of the prints, one per beat
  float z=23.-p.y, k=round(z/1.35), t=BEAT-128.-k;
  if(k<0.||t<0.) return 0.;
  vec2 q=vec2(p.x-(mod(k,2.)*2.-1.)*.42,z-k*1.35);
  q.x=abs(q.x)-.12-.06*q.y; q.y-=.02;
  float d=length(q*vec2(1.6-q.y*1.,.8))-.2;
  return (.21*smoothstep(.05,-.05,d)-.07*smoothstep(.16,.05,d)*smoothstep(.0,.05,d))*smoothstep(0.,.05,t);
}
float ground(vec2 g,bool fine){
  float x=abs(g.x+sin(g.y*.2)*.5), w=smoothstep(3.3,2.2,x)*step(g.y,60.), h=base(g)+.3*noise(g*.35)+.07*noise(g*1.6);
  h+=.16*exp(-(x-3.5)*(x-3.5)*1.7)-w*.16;
  if(fine){
    vec2 c=g*vec2(2.6,1.5), i=floor(c); c=fract(c)-.5+(h32(i).xy-.5)*.5;
    h-=w*(.05*(1.-smoothstep(0.,9.,TURN))*step(.35,h32(i).z)*smoothstep(.3,.12,length(c*vec2(1.2,1)))+.05*noise(g*7.)*(1.-.7*smoothstep(0.,9.,TURN)));
    h-=hoofs(g);
  }
  return h;
}

//@copy map mapB
float map(vec3 p){
  R=1e3; M=0.;
  bool cz=p.z>39.&&abs(p.x)<20.;               // church yard
  vec2 id=cz?vec2(50):floor(p.xz/vec2(20,13));
  if(id!=CC){ CC=id; cell(p.xz); }
  vec3 q=p-LO; q.xz=loc(q.xz);
  Q=q;
  float dw=9.;
  if(H.x>0.){
    float top=H.z+H.x*H.w; vec2 e=abs(q.xz)-H.xy, sl=normalize(vec2(H.w,1));
    bool ch=H.z>8.;
    dw=max(e.x,e.y);
    float ax=abs(q.x), v=dot(vec2(ax,q.y-top),sl), w=dot(vec2(ax,q.y-top),vec2(sl.y,-sl.x)), L=H.x/sl.y+.75;
    float bd=max(dw,v)-1.7;
    if(ch) bd=min(bd,sdBox(q-vec3(0,14.5,12.3),vec3(3,16.5,3)));
    if(bd>.6) u(bd,1.);
    else{
      float b=max(dw,v);
      if(LOW) u(b,1.);
      else if(b>.22) u(b-.13,1.);
      else u((b-wall(q).x)*.85,1.);
      b=max(max(abs(v-.3)-.5,w-L-.3),abs(q.z)-H.y-.7);
      if(b>.25) u(b,2.);
      else{
        u(sdBox(vec3(v-.09,w-L*.5,q.z),vec3(.09,L*.5,H.y+.7)),2.);
        float th=.13+.3*noise(q.xz*.55+S*9.)+.07*noise(q.xz*2.1), a2=sqrt(q.x*q.x+.06);
        v=dot(vec2(a2,q.y-top),sl)+.12*smoothstep(L-.7,L+.1,w);
        u((sdBox(vec3(v-.2-th*.7,w-L*.5+.02,q.z),vec3(th*.6,L*.5-.04,H.y+.62))-.13)*.9,0.);
        // icicles
        vec2 ic=vec2(ax-L*sl.y+.05,q.y-top+L*sl.x+.06);
        if(!ch&&!LOW&&length(ic+vec2(0,.3))<.7){
          float zi=round(clamp(q.z,-H.y-.6,H.y+.6)/.17), l=.08+.65*pow(h11(zi+S*99.),3.);
          u(max(length(vec2(ic.x+.03*sin(zi*9.),q.z-zi*.17))-.034*sat(1.+ic.y/l),ic.y)*.7,4.);
        }
      }
      if(!ch){
        vec3 c=q-vec3(H.x*.45,top-.2,-H.y*.3);
        u(sdBox(c,vec3(.36,1.1,.36)),2.);
        u(sdBox(c-vec3(0,1.25,0),vec3(.3,.05,.3))-.14,0.);
        if(fract(S*51.)<.45&&!TT&&q.z>H.y-.4){             // balcony of the wooden houses
          c=q-vec3(0,2.7,H.y+.5); c.x=abs(c.x);
          float d=sdBox(c,vec3(H.x-.3,.08,.5));
          vec3 k=c-vec3(0,.5,.45); k.x=mod(k.x,.24)-.12;
          d=min(d,max(sdBox(k,vec3(.08-.03*cos(k.y*12.),.45,.02)),c.x-H.x+.3)*.8);
          u(min(d,sdBox(c-vec3(0,.95,.45),vec3(H.x-.3,.04,.06))),2.);
          u(sdBox(c-vec3(0,1.03,.45),vec3(H.x-.36,.02,.03))-.06,0.);
        }
      } else {                                 // tower
        vec3 c=q-vec3(0,0,12.3); float y=c.y-19.;
        vec2 a=abs(c.xz); float m=max(a.x,a.y), d=max(m-2.7,y);
        vec2 k=vec2(min(a.x,a.y),c.y-16.2);
        if(arch(k,.8,1.)<0.||c.z>0.&&arch(c.xy-vec2(0,1.6),1.1,1.)<0.) d+=.35;
        u(d*.9,8.);
        u(max(length(c-vec3(0,12.2,2.7))-1.35,abs(c.z-2.72)-.08),9.);
        float r=length(c.xz), w1=sat(y/8.5);
        if(y>-.6){
          float n=2.5*(1.-smoothstep(0.,1.,w1))+1.3*exp(-(w1-.3)*(w1-.3)*30.);
          u(max(r-n-.08,max(y-8.5,-y-.2))*.6,10.);
          u(max(max(a.x,a.y)-3.05,abs(y)-.12),0.);
          u(min(sdBox(c-vec3(0,29,0),vec3(.06,1.7,.06)),sdBox(c-vec3(0,29.8,0),vec3(.5,.06,.06))),11.);
        }
      }
    }
  }
  u(max(leave(p.xz,vec2(20,13)),(p.y-LO.y-12.)*.9),-1.);
  // ground, banked up against the walls
  float bs=base(p.xz), gd=p.y-bs-.9;
  if(gd<.3){
    float h=ground(p.xz,false); gd=p.y-h-.4*exp(-max(dw,0.)*1.6)*step(.1,H.x);
    if(gd<.25&&!LOW) gd+=h-ground(p.xz,true);
    gd*=.85;
  }
  u(gd,0.);
  // firs
  if(length(p.xz-TREE.xz)<4.) u(fir(p-TREE,9.),5.);
  else if(p.y<bs+12.){
    u(length(p.xz-TREE.xz)-3.3,5.);
    if(abs(p.x)<14.&&p.z<80.) u(min((14.-p.x*sign(RD.x))/max(abs(RD.x),1e-4),RD.z>0.?(80.-p.z)/RD.z:1e3)+GAP,-1.);
    else{
      vec2 fc=floor(p.xz/7.), r2=h32(fc+3.).xy; vec3 fp=vec3(fc.x*7.+3.5,0,fc.y*7.+3.5);
      fp.xz+=r2-.5; fp.y=base(fp.xz);
      vec2 hc=abs(mod(fp.xz,vec2(20,13))-vec2(10,6.5));
      if(abs(fp.x)>17.&&r2.x+abs(fp.x)*.012>.62&&(abs(fp.x)>80.||hc.x>7.2)||fp.z>84.) u(fir(p-fp,5.+5.*r2.y),5.);
      u(leave(p.xz,vec2(7)),-1.);
    }
  } else u(p.y-bs-11.5,-1.);
  float wy=p.y-4.63-.0205*p.x*p.x;
  if(abs(wy)>.4) u(abs(wy)-.2,-1.);
  else if(!LOW&&abs(p.x)<9.5&&p.z<30.){
    float k=round((p.z+45.5)/13.), x=0.; k=clamp(k,0.,5.); x=p.x/(k>3.?10.2:8.2);
    if(abs(x)<1.) u((length(vec2(wy-.06*sin(TIME*1.3+k+x*3.)*(1.+TURN*.3),p.z+45.5-13.*k-x*(mod(k,2.)*4.-2.)-.1*sin(TIME+k)*(1.-x*x)))-.012)*.8,6.);
  }
  if(p.y>5.||abs(p.x)>8.6) u(max(p.y-4.6,abs(p.x)-8.2),-1.);
  else{
    // street lamps
    q=vec3(abs(p.x)-4.6,p.y,p.z-13.*clamp(round(p.z/13.),-4.,2.));
    float r=length(q.xz);
    if(r>.8) u(r-.4,6.);
    else{
      vec3 c=q-vec3(0,3.5,0); float w=.17+.1*c.y;
      u(max(r-.05-.05*smoothstep(1.,.3,q.y),q.y-3.15),6.);
      vec2 a=abs(c.xz);
      u(max(max(a.x,a.y)-w-.02,max(abs(c.y)-.36,min(w-.012-min(a.x,a.y),.32-abs(c.y))))*.8,6.);
      u(max(r*.75+(c.y-.36)*.65-.25,.34-c.y),6.);
      c.y-=.52; u(length(c*vec3(1,1.35,1))-.2,0.);
      c.y+=.55; u(length(c*vec3(1,.6,1))-.055,7.);
    }
    // market stalls
    q=vec3(abs(p.x)-6.7,p.y,abs(p.z-6.5)-2.5);
    float d=sdBox(q-vec3(0,1.6,0),vec3(1.,1.7,1.8));
    if(d>.8) u(d-.3,2.);
    else{
      vec3 c=q;
      u(sdBox(q-vec3(-.65,.5,0),vec3(.3,.5,1.55)),16.);
      u(max(sdBox(q-vec3(0,1.2,0),vec3(.95,1.3,1.6)),-sdBox(q-vec3(-.2,1.3,0),vec3(.95,1.2,1.5))),16.);
      float v=q.y-3.+abs(q.x)*.55;
      u(sdBox(vec3(q.x,v*.85,q.z),vec3(1.25,.04,1.75)),12.);
      u(sdBox(vec3(q.x,v*.85-.17,q.z),vec3(1.12,.03,1.62))-.12,0.);
      u(sdBox(vec3(q.x+1.24,q.y-2.18-.05*abs(sin(q.z*9.)),q.z),vec3(.02,.14,1.72)),12.);
      c=q-vec3(-.65,1.07,0); float i=round(clamp(c.z,-1.4,1.4)/.22);
      c.z-=i*.22; c.x=abs(c.x)-.13; u(length(c)-.095,13.+i*.01);
    }
    if(TURN>7.&&TURN<16.&&abs(p.x-1.1)>1.) u(abs(p.x-1.1)-.6,-1.);
    else if(TURN>7.&&TURN<16.){                     // a chain, dragged by nobody
      float z=walk()-p.z;
      float x=p.x-1.1-.3*sin(p.z*.9), y=p.y-.1-ground(p.xz,false)+.02-1.1*pow(sat(1.-z*.45),2.)*4.;
      float g=length(vec2(x,y))-.2;
      if(g>.3||z<-.3) u(max(g,-z-.3)*.6+.05,6.);
      else for(int i=0;i<2;i++){
        float w=z+float(i)*.21; w-=round(w/.42)*.42; vec2 a=i==0?vec2(x,y):vec2(y,x);
        u(max(length(vec2(length(vec2(max(abs(w)-.1,0.),a.x))-.075,a.y))-.03,-z)*.6,15.);
      }
    }
    // snowman, loses his head when the thing passes
    q=p-vec3(2.5,.1,4.6);
    d=length(q-vec3(0,.9,0))-1.4;
    if(d>.3) u(d,0.);
    else{
      float k=sat((BEAT-141.)*1.2);
      d=smin(length(q-vec3(0,.4,0))-.52,length(q-vec3(0,1.12,0))-.37,.08);
      vec3 c=q-vec3(-.75*k,mix(1.68,.2,k*k),-.5*k);
      c.xy=c.xy*rot(k*2.);
      u(min(d,length(c)-.26),0.);
      u(sdCaps(c,vec3(0,0,-.22),vec3(.03,-.03,-.55),.035),14.);
      u(min(sdCyl(c-vec3(0,.22,0),.3,.02),sdCyl(c-vec3(0,.4,0),.2,.18)),6.);
      vec3 e=vec3(abs(c.x)-.09,c.y-.07,c.z+.235); u(length(e)-.03,6.);
      e=q-vec3(0,1.1,-.36); e.y-=clamp(round(e.y/.17),-1.,1.)*.17; u(length(e)-.032,6.);
    }
  }
  return R;
}
//@end
// the shadow, in units of its own height
float kram(vec2 p){
  float s=p.x<0.?-1.:1., x=abs(p.x), n=noise(p*24.)*.028+noise(p*60.)*.012, d=length(vec2(x,(p.y-.87)*.75))-.062;
  if(length(p-vec2(0,.65))>1.) return .3;
  vec3 q=vec3(x,p.y,0);
  d=smin(d,length(vec2(x*.8,p.y-.68))-.135,.06);
  d=smin(d,length(vec2(x,(p.y-.5)*.7))-.115,.1);
  d=smin(d,sdCaps(q,vec3(.07,.42,0),vec3(.12,.25,0),.06),.05);
  d=smin(d,sdCaps(q,vec3(.12,.25,0),vec3(.09,.12,0),.032),.03);
  d=min(d,sdCaps(q,vec3(.09,.12,0),vec3(.12,.0,0),.026));
  vec3 e=s>0.?vec3(.32,.73,0):vec3(.29,.52,0), h=s>0.?vec3(.43,.92,0):vec3(.37,.34,0), g=vec3(.04,.9,0);
  d=smin(d,sdCaps(q,vec3(.14,.72,0),e,.045),.05);
  d=smin(d,sdCaps(q,e,h,.032),.03)-n;
  for(int i=0;i<8;i++){
    float a=(float(i)-1.5)*(s>0.?.34:.42)+(s>0.?1.5:2.9), t=float(i+1)/8.;
    if(i<4) d=min(d,sdCaps(q,h,h+vec3(sin(a),cos(a),0)*.17,.015-.013*sat(length(q-h)*6.)));
    vec3 k=vec3(.04+.2*sin(t*2.5),.9+.4*t-.07*sin(t*5.),0);      // horns
    d=min(d,sdCaps(q,g,k,.042*(1.06-t))); g=k;
  }
  return min(d,sdCaps(q,vec3(.05,.88,0),vec3(.13,.93,0),.016));
}
vec3 L=vec3(0,1,0),KP=vec3(0); float KS=0.;
float shade(vec3 p){                           // 0 inside the horned shadow
  if(KS<=0.) return 1.;
  vec2 l=normalize(L.xz); float s=dot(KP.xz-p.xz,l)/max(length(L.xz),.1);
  if(s<0.) return 1.;
  p+=L*s-KP;
  return smoothstep(-.012,.03+.0005*s,kram(vec2(dot(p.xz,vec2(l.y,-l.x)),p.y)/KS));
}
// light falling out of the windows of one wall
float pane(float a,float d,float y,float hl){
  if(d<0.) return 0.;
  float k=3./(3.+d), x=a*k, yy=mix(2.75,y,k), s=.05+.035*d;
  float n=floor((hl-.95)/1.95), i=clamp(round(x/1.95),-n,n);
  x=abs(x-i*1.95); yy=abs(yy-1.55);
  return (smoothstep(.46+s,.46-s,x)*smoothstep(.62+s,.62-s,yy)*(1.-.6*smoothstep(.03+s*.5,.0,min(x,yy)))*k*k*2.2+.16*exp(-d*.5))*smoothstep(12.,5.,d);
}

vec3 sky(vec3 r,float red,vec3 fc){
  float y=r.y, a=atan(r.x,r.z);
  vec3 c=mix(vec3(.035,.06,.15),vec3(.004,.009,.032),sat(y*2.2));
  c=c*(1.-.85*red)+vec3(1.3,.07,.0)*red*(.85+.35*RISE)*exp(-max(y,0.)*9.)*(.35+.65*exp(-a*a))*(.4+1.1*fbm(vec2(a*3.,y*5.-TIME*.15)));
  float m=max(dot(r,normalize(vec3(.62,.36,.78))),0.);
  c+=vec3(.6,.8,1.2)*(4.*smoothstep(.9996,.9997,m)*(.6+.4*noise(r*60.))+.2*pow(m,40.)+.5*pow(m,900.))*(1.-red);
  float h=.13+.13*(fbm(vec2(a*4.,.5))-.4);     // mountains
  if(y<h){
    vec2 g=vec2(a*11.,y*14.);
    float n=fbm(g), l=sat(.45+(n-fbm(g+vec2(.12,.16)))*6.);
    c=mix(mix(vec3(.012,.02,.05),vec3(.08,.12,.24),l*smoothstep(-.02,.09,y-h+.12+.1*n)),fc,.35+.45*smoothstep(h,0.,y));
  }
  return c;
}

vec3 nv(vec3 p){ return vec3(noise(p),noise(p+31.),noise(p+57.))-.5; }
float LL=0.; vec3 N=vec3(0,1,0);
// light of a soft point source, w = wrap
float pt(vec3 l,float e,float w){ LL=dot(l,l); return max(dot(N,l)*inversesqrt(LL)*(1.-w)+w,0.)/(LL+e); }

void main(){
  vec3 r=camRay(), o=CAM, p=o, n=vec3(0), c=vec3(0);
  float red=smoothstep(2.,16.,TURN), t=.05+dith()*.05, d=1., j=dith(), E=smoothstep(155.,156.,BEAT), hell=smoothstep(148.5,151.5,BEAT)*(1.2+KICK);
  RD=r; L=normalize(vec3(.6,.75,.55)); KS=0.; KP=vec3(0);
  if(SHOTI==4.){ L=normalize(vec3(.2,.55,.87)); KS=4.6; KP=vec3(.1,0,walk()); }
  if(SHOTI==5.){ L=normalize(vec3(-.35,.2,-.9)); KS=12.5; KP=vec3(PA,PB+.7*abs(sin(BEAT*PI*.5)),42); }
  bool hit=false;
  for(int i=0;i<110;i++){
    p=o+r*t; d=map(p);
    if(d<.0018*t+.0005&&M>=0.){ hit=true; break; }
    t+=d; LOW=t>32.; if(t>170.||p.y>45.) break;
  }
  LOW=t>32.;
  if(M>=0.&&d<.05+.006*t&&t<170.) hit=true;    // ran out of steps right at a surface
  if(!hit) t=FAR;
  else{
    float m=M, s=S, ao=0., sh=1.; vec3 q=Q, lo=LO; vec4 h=H; bool tt=TT;
    float e=max(.0012*t,.003); GAP=1.;
    for(int i=min(int(TIME),0);i<(t>50.?5:8);i++){ // 4 taps for the normal, the rest for occlusion
      vec3 k=.5773*(2.*vec3((((i+3)>>1)&1),((i>>1)&1),(i&1))-1.);
      if(i<4) n+=k*map(p+k*e);
      else { if(i==4){ n=normalize(n+1e-7); LOW=true; RD=n; } float a=.06+.3*pow(float(i-4)+j,1.5); d=mapB(p+n*a); if(M>=0.) ao+=max(a-d,0.)/a*.3; }
    }
    ao=sat(1.-ao); ao*=ao; GAP=.01;
    H=h; S=s;
    vec3 al=white, em=vec3(0); float gl=0.;
    if(m==0.){
      vec3 g=p.xzy*vec3(9,9,5);
      n=normalize(n+nv(g)*.22+nv(g*4.1)*.16*smoothstep(25.,4.,t));
      al*=1.-3.5*max(hoofs(p.xz),0.)*step(p.y,1.);
    }
    if(m==1.){
      TT=tt; float id=wall(q).y, a=WA, gr=fbm(q*3.);
      al=(vec3(.63,.5,.37)+.13*cos(s*77.+vec3(0,2,3)))*(.6+.5*gr);
      if(h.z>8.) al=vec3(.72,.68,.6)*(.7+.4*gr);
      if(id==1.||id==6.) al=vec3(.13,.065,.035)*(.4+1.2*noise(q*vec3(4,40,4)));
      if(id==3.) al=vec3(.7,.68,.62);
      if(id==4.) al=fract(s*77.)>.5?vec3(.05,.17,.09):vec3(.3,.04,.03);
      if(id==5.) al=vec3(.2,.05,.03)*(.6+.8*noise(q*vec3(30,3,30)));
      if(id==7.) al=white;
      if(id==2.){
        al=vec3(.02); gl=1.;
        float sp=h.z>8.?(GZ?4.1:3.2):1.95, i=round(a/sp), fl=floor(q.y/2.7), x=a-i*sp, y=q.y-fl*2.7-1.55, k=h21(vec2(i+fl*7.,s*57.+sign(GZ?q.z:q.x)*(GZ?3.:5.)));
        if(h.z>8.){
          vec2 u2=vec2(a*3.,q.y*2.5); float cv=h21(floor(u2)+i);
          em=mix(vec3(1.,.25,.06),mix(vec3(.9,.6,.12),vec3(.12,.25,.9),step(.6,cv)),step(.35,cv))*2.6*lit(129.)+ember*(.4+.5*cv)*hell;
        } else {
          float cu=smoothstep(.1,.16,.46-abs(x)-.12*sat(.5-y))*.75+.25;
          em=vec3(1.,.46,.13)*(1.3+2.2*exp(-dot(vec2(x,y-.2),vec2(x,y-.2))*5.))*cu*(.55+.7*k)*(k>.12?1.:.06);
          em*=lit(off(lo.z)+(h.x-3.5)+(lo.x<0.?.3:0.));
          float w2=abs(x), z=y+.42; if(z<.5) em+=vec3(1.,.7,.3)*9.*smoothstep(.028,.0,length(vec2(mod(w2+.05,.1)-.05,z-.4*sqrt(max(.16-w2*w2,0.))-.02)))*step(w2,.36)*lit(off(lo.z)+.5);
        }
      }
    }
    if(m==2.) al=vec3(.16,.08,.04)*(.35+1.3*noise(q*vec3(5,30,5)));
    if(m==16.) al=vec3(.42,.23,.11)*(.5+.8*noise(p*vec3(5,34,5)));
    if(m==4.){ al=vec3(.5,.65,.8); gl=2.; }
    if(m==5.){ al=mix(vec3(.012,.035,.022)*(.5+noise(p*14.)*1.5),al,smoothstep(.2,.6,n.y+.9*noise(p*4.)-.45)); }
    if(m==6.){ al=vec3(.015); gl=.6; }
    if(m==7.) em=warm*28.*lampOn((o.x+r.x*t>0.?1.:0.)+2.*round(p.z/13.+4.));
    if(m==8.){
      al=vec3(.72,.68,.6)*(.65+.5*fbm(p*2.));
      vec3 k=abs(q-vec3(0,0,12.3)); float e2=max(k.x,k.z);
      if(e2<2.6) em=vec3(1.,.5,.15)*lit(129.3)*(q.y>8.?1.6*smoothstep(18.2,14.5,q.y):.5*step(.06,abs(fract(q.x*2.)-.5)*step(.05,k.x)))+ember*hell*.7*step(8.,q.y);
    }
    if(m==9.){
      vec3 k=p-lo; k.y-=12.2; k.z=0.; float b=length(k), mn=(129.-BEAT)*.02;
      em=(warm*2.*lit(129.6)+.3*lit(129.6)+ember*hell*.7)*smoothstep(1.3,1.25,b)*smoothstep(0.,.03,abs(b-1.1)-.02)*smoothstep(0.,.03,min(sdCaps(k,vec3(0),vec3(sin(mn),cos(mn),0),.03),sdCaps(k,vec3(0),vec3(0,.6,0),.05)));
      al=vec3(.3);
    }
    if(m==10.){ al=mix(vec3(.06,.16,.13)*(.6+noise(p*3.)),al,smoothstep(.1,.5,n.y+noise(p*2.)*.7-.35)); gl=.4; }
    if(m==11.){ al=vec3(.9,.6,.2)*.6; gl=1.; }
    if(m==12.) al=mix(vec3(.7,.65,.55),vec3(.5,.03,.02),step(.5,fract(p.z*1.8)));
    if(m>12.9&&m<13.9){ al=.1+vec3(.8,.18,.04)*h11(floor(m*100.+.5)); gl=1.; }
    if(m==15.){ al=vec3(.06); gl=3.; }
    if(m==14.) al=vec3(.9,.25,.03);
    bool sn=al.b>.6;
    // moon
    float nl=dot(n,L), ks=shade(p);
    if(nl>0.&&ks>0.){
      float a=.06+.1*j; RD=L;
      for(int i=min(int(TIME),0);i<(t>50.?7:14);i++){ float k=mapB(p+n*.03+L*a); if(M>=0.) sh=min(sh,.5+14.*k/a); a+=clamp(k,.06+a*.09,8.); if(sh<.01||a>30.||p.y+L.y*a>15.+base(p.xz)) break; }
      sh=smoothstep(0.,1.,sat(sh));
    }
    float dark=(1.-.45*red)*(SHOTI==5.?3.:SHOTI==4.?2.3:1.)*(1.-.85*E);
    vec3 mo=vec3(.42,.58,1.)*.55*dark, V=-r, hf=normalize(L+V);
    c=al*(mo*max(nl,0.)*sh*ks+vec3(.045,.075,.16)*dark*ao*(.6+.4*n.y)+ember*.5*red*ao*max(.25+.75*dot(n,normalize(vec3(.2,.25,1))),0.)*.45);
    if(sn) c+=mo*sh*ks*(.1*pow(abs(1.-max(dot(n,V),0.)),3.)+step(.992,h21(floor(p.xz*60.)+floor(p.y*60.)))*pow(max(dot(normalize(n+h32(floor(p.xz*60.))-.5),hf),0.),12.)*2.*smoothstep(14.,3.,t));
    if(gl>0.){
      float fr=.04+.96*pow(abs(1.-max(dot(n,V),0.)),5.);
      c+=mo*sh*ks*pow(max(dot(n,hf),0.),60.)*gl*2.+mix(vec3(.05,.08,.18),vec3(.3,.03,.01),red)*fr*gl*ao;
    }
    // lamps, windows, tree, stalls
    vec3 w=vec3(0), l=V; N=n;
    if(abs(p.x)<22.) for(int j=0;j<6;j++){
      float i=clamp(floor(p.z/13.+3.5),0.,4.)*2.+float(j); l=lamp(i)-p;
      w+=warm*lampOn(i)*8.*pt(l,.6,.15)*smoothstep(300.,60.,LL)*sat(.9+l.y*inversesqrt(LL)*2.);
    }
    if(abs(p.x)<15.) for(int i=0;i<4;i++){
      cell(vec2(i<2?-5.:5.,(floor(p.z/13.-.5)+float(i%2)+.5)*13.));
      if(H.x>0.&&H.z<8.){
        vec3 k=p-LO; vec2 l=loc(k.xz), nn=(.35+n.y*.4)-.65*loc(n.xz)*sign(l), e2=abs(l)-H.xy;
        w+=warm*2.6*lit(off(LO.z)+H.x-3.4)*smoothstep(4.4,2.4,k.y)*(pane(l.x,e2.y,k.y,H.x)*sat(nn.y)+pane(l.y,e2.x,k.y,H.y)*sat(nn.x));
      }
    }
    w+=warm*lit(133.4)*12.*pt(TREE+vec3(0,2.5,0)-p,5.,.4);
    if(m==5.&&LL<40.) w+=warm*lit(133.4)*.8*ao;
    w+=warm*lit(134.2)*9.*pt(vec3((p.x<0.?-1.:1.)*6.5,2.05,p.z<6.5?4.:9.)-p,.4,.2)*smoothstep(30.,8.,LL);
    if(h.z>8.) w+=vec3(1.,.66,.34)*lit(130.)*150.*pt(vec3(3,5,46)-p,20.,0.); // the church is floodlit
    c+=al*w*(.35+.65*ao)+em;
    if(m==4.) c+=w*.25;
  }
  // air
  float fg=1.-exp(-t*(.0065+.006*red));
  vec3 fc=mix(vec3(.03,.05,.12),vec3(.16,.014,.01),red*.75)*(1.+vec3(1.5,1.7,2.)*pow(max(dot(r,L),0.),6.)*(1.-red));
  if(hit) c=mix(c,fc,fg); else c=mix(sky(r,red,fc),fc,step(r.y,.05)*step(p.y,40.)*step(length(p-o),165.));
  // drifting snow and mist, torn by the storm
  float gust=smoothstep(0.,18.,TURN), wt=TIME*.5+2.2*max(TIME-51.2,0.);
  for(int i=0;i<5;i++){
    float k=2.+(float(i)+j)*(float(i)+j)*2.2; if(k>t) break;
    p=o+r*k;
    vec3 q=p*vec3(.22,.5,.22)+vec3(wt*.35,0,wt*.5);
    d=noise(q)*.65+noise(q*2.7+5.)*.35;
    d=smoothstep(.42,.85,d)*exp(-max(p.y-base(p.xz)-.5,0.)*mix(.8,.22,gust))*(.1+.42*gust);
    c=mix(c,(vec3(.1,.13,.24)*(SHOTI==5.?1.6:1.)+ember*.12*red+warm*.12*(1.-gust))*(1.-.8*E),d*.6);
  }
  // chimney smoke
  if(max(o.y,o.y+r.y*t)>5.) for(int i=0;i<10;i++){
    cell(vec2(i%2==0?-5.:5.,(float(i/2)-2.5)*13.));
    if(H.x>0.){
      vec3 q=LO+vec3(0,H.z+H.x*H.w+1.,0)-o; q.xz+=vec2(-F.y,F.x)*H.x*.45-F*H.y*.3;
      float k=dot(q.xz,r.xz)/max(dot(r.xz,r.xz),1e-3); p=o+r*k-(q+o);
      if(k>0.&&k<t&&p.y>0.&&p.y<16.){
        float x=(dot(p.xz,normalize(vec2(r.z,-r.x)))+p.y*p.y*(.02+.05*red)-.25*sin(p.y*.8-TIME+S*9.))/(.22+p.y*.13);
        float a=exp(-x*x)*smoothstep(0.,.5,p.y)*smoothstep(16.,3.,p.y);
        if(a>.01) c=mix(c,vec3(.09,.12,.2)+ember*red*.25,a*smoothstep(.2,.8,fbm(vec3(x*(.3+p.y*.17),p.y*.7-TIME*1.1,S*50.)))*.75);
      }
    }
  }
  // glow of the lamps in the frosty air, closed form
  for(int i=0;i<15;i++){
    vec3 q=lamp(float(i))-o; float a=lampOn(float(i))+(i==2&&BEAT>159.?exp((159.-BEAT)*7.)*9.:0.), e=.05;
    if(i==14){ q=TREE+vec3(0,3.5,0)-o; a=lit(133.4)*2.; e=4.; }
    float b=dot(q,r), g=sqrt(max(dot(q,q)-b*b,0.)+e);
    c+=warm*a*.024*(atan((t-b)/g)+atan(b/g))/g*exp(-g*.12);
  }
  // he comes closer every time the last lamp fails
  if(BEAT>155.){
    float k=floor(BEAT-155.); p=o+r*((-61.+4.7*k-o.z)/min(r.z,-.01)); k=length(p-o);
    if(r.z<-.1&&k<t){
      float a=smoothstep(.012,-.004,kram((p.xz*vec2(1,0)+vec2(.2,p.y+.25))/7.5))*min(k,1.);
      c+=vec3(.5,.022,.002)*exp(-dot(p.xy-vec2(0,5),p.xy-vec2(0,5))*.022)*sat((t-k)*.25)*(.6+.8*fbm(vec3(p.xy*.3,TIME)))*(1.-smoothstep(159.,159.6,BEAT));
      c=mix(c,vec3(.004,.001,.001),a); if(a>.5) t=k;
    }
  }
  c*=1.-.6*E*smoothstep(3.,8.,t);
  O=vec4(c,t);
}
//@particles
void particle(float id,out vec3 p,out float s,out vec3 c){
  vec3 r=h31(id+1.); float q;
  c=warm*26.; s=.035; p=vec3(0,-50,0);
  if(id<80.){                                  // garlands of the stalls
    float k=mod(id,4.), x=floor(id/4.)/9.5-1.;
    p=vec3((k<2.?-1.:1.)*(6.7-1.27),2.02-.05*cos(x*12.),6.5+(mod(k,2.)*2.-1.)*2.5+x*1.7);
    s=.03; c=(mod(floor(id/4.),2.)<1.?warm:ember)*24.*lit(134.2);
    return;
  }
  if(id<320.){                                 // festoons across the street
    id-=80.;
    float k=floor(id/40.), x=fract(id/40.)*2.-.975, z=k*13.-45.5;
    q=x*(k>3.?10.2:8.2); p=vec3(q,4.58+.0205*q*q+.06*sin(TIME*1.3+k+x*3.)*(1.+TURN*.3),z+x*(mod(k,2.)*4.-2.)+.1*sin(TIME+k)*(1.-x*x));
    c*=lit(off(z)+.7+x*.2)*(.8+.35*LEAD);
    return;
  }
  id-=320.;
  if(id<1120.){                                // eaves and gables
    float k=floor(id/70.), x=fract(id/70.)*2.-1.;
    cell(vec2(mod(k,2.)*10.-5.,(floor(k/2.)-4.5)*13.));
    if(H.x<=0.){ s=0.; return; }
    vec2 e=TT?vec2(-H.x-.6,x*(H.y+.6)):vec2(x*(H.x+.55),H.y+.74);
    p=LO+vec3(0,H.z+(H.x-abs(e.x))*H.w-.03,0); p.xz+=vec2(-F.y,F.x)*e.x+F*e.y;
    c*=lit(off(LO.z)+.2)*.8;
    return;
  }
  id-=1120.;
  if(id<420.){                                 // tree
    float y=id/420., a=id*2.39996;
    p=TREE+vec3(cos(a),0,sin(a))*(1.-y)*2.75+vec3(0,.6+y*8.3,0);
    s=.045; c=r.x<.55?warm:r.x<.7?ember:r.x<.85?vec3(.1,.35,1.):vec3(.1,.9,.2);
    c*=26.*(.7+.3*sin(TIME*3.+id*7.))*(.8+.6*BELL)*lit(133.4+r.y*.3);
    if(id==0.){ p=TREE+vec3(0,9.2,0); s=.22; c=warm*30.*lit(133.7); }
    return;
  }
  id-=420.;
  if(id<700.){                                 // snow thrown up by the hoofs
    float k=floor(id/35.), a=(BEAT-128.-k)*.4;
    if(a<0.||a>1.2){ s=0.; return; }
    p=vec3((mod(k,2.)*2.-1.)*.42,.05,23.-1.35*k)+vec3(r.x-.5,0,r.z-.5)*(.35+a*2.5)+vec3(0,a*(1.2+2.5*r.y)-4.*a*a,0);
    s=.08+.12*r.z+a*.2; c=vec3(.1,.09,.14)*(1.2-a);
    return;
  }
  id-=700.;
  if(id<500.){                                 // the last lamp bursts, two eyes before that
    float a=(BEAT-159.)*.4;
    if(id<2.&&BEAT>156.){
      p=vec3(id*.44-.42,6.32,-61.+4.7*floor(BEAT-155.)+.3); s=.1; c=ember*40.*(1.-lampOn(2.)*.4)*step(BEAT,159.6);
      return;
    }
    if(a<0.){ s=0.; return; }
    q=6.28*r.x; r.y=r.y*2.-1.;
    p=lamp(2.)+vec3(cos(q)*sqrt(1.-r.y*r.y),r.y,sin(q)*sqrt(1.-r.y*r.y))*(.15+(1.+9.*fract(r.z*7.))*(1.-exp(-a*3.))*.7)-vec3(0,4.*a*a,0);
    s=.004+.02*r.z*r.z; c=mix(warm,ember+vec3(0,.08,0),sat(a*6.))*70.*exp(-a*3.);
    return;
  }
  id-=500.;
  // snow, the storm picks up after bar 32
  // and every flake becomes a short streak
  float g=TIME>51.2?6.:1., k=mod(id,g), T=TIME-k*.022/(1.+max(TIME-50.,0.)), w=max(T-51.2,0.); w=.4*T+.5*w*w;
  id=floor(id/g); r=h31(id+3.);
  p=r*26.+vec3(sin(T*.7+id)*.4-w*.5,-T*(.8+r.x*.6)-w*.25,cos(T*.6+id*1.7)*.4-w*.8);
  p=CAM+mod(p-CAM,26.)-13.;
  s=.011+.013*r.z; c=vec3(.3,.4,.65)*(1.-.3*smoothstep(0.,16.,TURN));
  float i=clamp(floor(p.z/13.+4.5),0.,6.)*2.+step(0.,p.x); r=lamp(i)-p;
  c+=warm*lampOn(i)*5./(dot(r,r)+.6);
}
