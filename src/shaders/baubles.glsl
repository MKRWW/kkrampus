// Christmas ornament tunnel. Baubles are analytic spheres in slabs along the path (sharp mirrors, real bounces),
// canes, ribbon, tinsel, neon and bulbs are a distance field in path space.
// PB = mode: 0 flight, 1 kaleidoscope, 2 glass hero with the beast inside, 3 mirror hero, beast behind us,
// 4 a bauble bursts and time stops, 5 silver hero.
// PA = z of the hero.
//@shared
vec2 P(float z){ return PB==1.?vec2(0):vec2(5.*sin(z*.045)+1.2*sin(z*.11),4.*cos(z*.037)); }
#define BT (PB==4.?min(BEAT,262.):BEAT)        // the freeze: this beat never passes
#define KK (BT<BEAT?0.:KICK)
float burst(){ return sat((BT-260.5)/1.5); }
//@end
vec3 cA,cB;                                    // backdrop and tunnel light of the section
float SEC;                                     // colour section, changes every two bars
float hT=0.,hR=1.,mI=0.; vec3 hC=vec3(0),hH=vec3(0);                    // sphere hit: distance, radius, centre, random; mI = field material
int hK=0;                                      // 0 nothing, 1 ball, 2 inner ball, 3 cap, 4 field
vec3 jewel(float h){
  h*=7.;
  return h>6.?vec3(.9,.92,1.): h<1.7?vec3(.95,.03,.035):h<3.?vec3(1.,.55,.1):h<4.?vec3(.03,.62,.16):h<5.?vec3(.25,.62,.95):vec3(.5,.06,.85);
}
vec3 neon(float j){ j=mod(j+SEC,4.); return j<1.?vec3(1,.5,.1):j<2.?vec3(1,.07,.4):j<3.?vec3(.08,.55,1):vec3(.5,.12,1); }
float fire(float j){ return 1.2+9.*pow(1.-fract(BT-j*.25),4.); }
float beast(vec3 p){
  p.x=abs(p.x);
  float d=(length(p/vec3(.36,.48,.4))-1.)*.36;
  d=smin(d,(length((p-vec3(0,-.25,-.35))/vec3(.17,.2,.26))-1.)*.17,.15);
  d=smin(d,sdCaps(p,vec3(.03,.06,-.4),vec3(.3,.24,-.25),.07),.06);
  d=smin(d,sdCaps(p,vec3(.33,.05,0),vec3(.72,.16,.12),.06),.08);
  d=smin(d,(length((p-vec3(0,-1.3,.2))/vec3(1.,.62,.5))-1.)*.5,.35);
  d-=.07*noise(p*vec3(17,5,17))*sat(-.2-2.*p.y)+.02*noise(p*vec3(30,9,30));
  vec2 q=p.xy-vec2(-.4,1.05); float a=atan(q.y,q.x)+.78, s=sat(a/1.75);
  float w=.15*pow(1.-s,.7)+.008*sin(a*45.);
  return smin(d,(length(vec2(length(q)-.92,p.z-.25*s*s))-w)*.8+max(a-1.75,0.),.05);
}
float map(vec3 p){
  float d=1e3,e,z=p.z,j=floor(z/12.+.5); vec3 q=p; vec2 u;
  if(PB==2.||PB==3.){
    vec3 b=vec3(P(PA),PA); float s=.75;
    if(PB>2.5) b.z-=15.-9.*SHOTP, s=2.9, q=p-b+vec3(.5,.6,0), q.z=-q.z; else q=p-b;
    e=length(q)-3.*s;
    d=e>.5?e:beast(q/s)*s*.8; mI=6.;
    u=vec2(abs(q.x),q.y)/s-vec2(.155,.085); if(length(vec2(u.x*.9-u.y*.45,u.y*1.7))<.075&&q.z<0.) mI=7.;
    q/=s;
    e=sdCaps(q,vec3(0,-.33,-.5),vec3(.03*sin(TIME*5.),-.8,-.68),.06)*s; if(e<d) d=e,mI=9.;
    if(PB==2.){ e=smax(length(q)-2.2,q.y+1.2+.25*noise(q*1.7)+.012*noise(q*30.),.12)*s; if(e<d) d=e,mI=10.; }
    q=p;
  }
  q.xy-=P(z);
  if(PB==1.){ float a=atan(q.y,q.x); a=abs(mod(a,PI/4.)-PI/8.); q.xy=length(q.xy)*vec2(cos(a),sin(a)); }
  float R=length(q.xy);
  e=length(vec2(R-4.9,z-j*12.))-.09; if(e<d) d=e,mI=1.;
  if(R<4.) return min(d,4.2-R);
  if(R>6.) return min(d,R-5.5);
  u=q.xy*rot(z*.15); vec2 v=q.xy*rot(-z*.13+1.);
  e=(length(vec2(abs(u.x)-5.05,u.y))-.24)*.8; if(e<d) d=e,mI=2.;
  e=(length(vec2(abs(v.x)-4.6,v.y))-.05)*.8; if(e<d) d=e,mI=3.;
  e=(sdBox(vec2(abs(v.y)-5.+.12*sin(z*2.),v.x-.1*sin(z*3.1)),vec2(.012,.36))-.02)*.7; if(e<d) d=e,mI=4.;
  vec3 g=vec3(abs(u.y)-4.8,u.x,mod(z,.9)-.45);
  e=length(g.xy)-.42;
  if(e<.1){ float a=atan(g.y,g.x); e+=.32-.3*pow(noise(vec3(a*3.2+z*6.,z*27.,1.)),2.)*1.1; e*=.45; }
  if(e<d) d=e,mI=5.;
  g=vec3(abs(u.x)-4.72,u.y*(mod(floor(z/.9),2.)*2.-1.)-.14,g.z); e=length(g)-.085; if(e<d) d=e,mI=8.;
  return d;
}
void ball(vec3 ro,vec3 rd,vec3 c,float r,vec3 h,vec4 ig,inout vec4 cp){
  vec3 o=ro-c; float b=dot(o,rd),cc=dot(o,o),q=b*b-cc+r*r,t;
  if(q<-r*r||b>r) return;
  if(q>0.&&distance(c,ig.xyz)>.01){ t=-b-sqrt(q); if(t>0.&&t<hT) hT=t,hC=c,hR=r,hH=h,hK=1; }
  if(h.x>.84){ q=b*b-cc+r*r*.2; if(q>0.){ t=-b-sqrt(q); if(t>0.&&t<hT) hT=t,hC=c,hR=r*.447,hH=h.yzx*.8,hK=2; } }
  o.y-=1.12*r; b=dot(o,rd); q=b*b-dot(o,o)+r*r*.1;       // bounds of the cap, looked at closely later
  if(q>0.){ t=-b-sqrt(q); if(t<cp.w&&t>-r*.6&&b<0.) cp=vec4(c,t),mI=r; }
}
float cap(vec3 p){                             // unit bauble
  p.y-=.98; float a=atan(p.z,p.x),l=length(p.xz);
  float d=sdCyl(p,.2+.008*cos(a*22.),.09)-.012;
  p.y-=.17; return min(d,length(vec2(length(p.xy)-.085,p.z))-.018);
}
void trace(vec3 ro,vec3 rd,vec4 ig,float tm,int st){
  hT=tm; hK=0; vec4 cp=vec4(0,0,0,tm);
  float s=rd.z<0.?-1.:1.,iz=1./abs(rd.z),k0=floor(ro.z/4.)-s;
  if(PB>1.5&&(PB!=4.||burst()<=0.)) ball(ro,rd,vec3(P(PA),PA),PB>3.5?1.5:1.7,PB==2.?vec3(.8,.1,.5):vec3(0,PB>4.5?.95:.05,.5),ig,cp);
  if(PB==4.&&burst()>0.){ float x=burst(); x=x*(2.-x);
    vec3 o=vec3(P(PA),PA); float b=dot(o-ro,rd); if(length(ro+rd*max(b,0.)-o)<3.)
    for(int i=0;i<24;i++){ float y=float(i); vec3 h=h31(y+3.); float u=1.-(y+.5)/12.,v=sqrt(1.-u*u); y*=2.39996;
      ball(ro,rd,o+vec3(cos(y)*v,u,sin(y)*v)*x*(.9+1.6*h.x),.14+.36*h.y*h.y,h.zxy,ig,cp); } }
  for(int i=0;i<26;i++){
    float k=k0+s*float(i),zc=k*4.+2.,tc=(zc-ro.z)*s*iz;
    if(tc-2.9*iz>hT) break;
    vec2 pc=P(zc); float sp=2.2*iz*length(rd.xy);
    vec2 o=ro.xy-pc,q=o+rd.xy*max(tc,0.); float ra=length(q);
    if(ra-sp>10.||ra+sp<2.6) continue;
    vec2 dp=P(zc+1.)-pc;
    for(int l=0;l<2;l++){                      // inner small ones, outer big ones
      if(l==0?(mod(k,3.)==0.||PB==4.&&abs(zc-PA)<10.||ra-sp>4.5||ra+sp<2.6):ra+sp<5.) continue;
      int m=l>0?4:sp<1.2?3:8;                  // only the neighbours in angle
      if(l>0){                                 // seen from where the ray leaves the wall
        float b=dot(o,rd.xy),a=dot(rd.xy,rd.xy)+1e-5,d=b*b-a*(dot(o,o)-56.);
        if(d>0.) q=o+rd.xy*max(clamp((sqrt(d)-b)/a,tc-2.*iz,tc+2.*iz),0.);
      }
      float an=floor(atan(q.y,q.x)*4./PI+(l>0?-1.5:-1.));
      for(int j=0;j<m;j++){
        float n=mod(float(j)+an,8.),o=.5*mod(k+float(l),2.);
        vec2 e=vec2(k*2.+float(l),PB==1.?3.:n*7.+1.); vec3 h=h32(e);
        float a=PB==1.?n+(mod(n,2.)<.5?.3+.2*h.x:.7-.2*h.x):n+o+.3*h.x-.4;
        a*=PI/4.;
        float r=l>0?mix(1.2,2.1,h.y):mix(.2,.5,h.y*h.y),R=l>0?7.1+1.2*h.z:3.4+.5*h.z,z=(h.y-.5)*1.4;
        ball(ro,rd,vec3(pc+dp*z+R*vec2(cos(a),sin(a)),zc+z),r*(1.+.05*KK),fract(h.zxy*7.3+h.x),ig,cp);
      }
    }
  }
  if(cp.w<hT){
    float r=mI,t=max(cp.w,0.); vec3 c=cp.xyz;
    for(int i=0;i<24;i++){ float d=cap((ro+rd*t-c)/r)*r*.9; t+=d; if(d<.002*r){ if(t<hT) hT=t,hK=3,hC=c,hR=r; break; } if(t>cp.w+r) break; }
  }
  float t=.01;
  for(int i=0;i<st;i++){ float d=map(ro+rd*t); if(d<.0015*t+.001){ hT=t; hK=4; break; } t+=d; if(t>hT) break; }
}
vec3 fogc(vec3 r){ return mix(cA*.16,cB*(PB==3.&&r.z<0.?3.*SHOTP:.8),pow(abs(r.z),16.)); }
// far wall: fir branches with fairy lights, returns the distance
float sky(vec3 o,vec3 r,float w,out vec3 c){  // w = size of the lights, larger in reflections
  float t=min(12./(length(r.xy)+.01),90.); vec3 p=o+r*t; vec2 q=p.xy-P(p.z);
  q=vec2(atan(q.y,q.x)*14./PI,p.z); q+=.7*noise(q*.35);
  float n=0.;
  for(float i=0.;i<(w<.1?3.:1.);i++){          // three layers of twigs
    vec2 g=q*rot(i*2.+.4)*(.5+.2*i)+i*9.; float k=floor(g.y),x=g.x+h11(k+i*40.)*9.,y=(fract(g.y)-.5)*(1.+.3*sin(x*1.3));
    float e=sat(1.-abs(y)*2.2)*(.35+.65*noise(vec2(x*.8,k*7.)));
    e*=.35+.65*smoothstep(.25,.6,noise(vec2((x-abs(y)*1.6)*16.,k*5.+sign(y))));
    n=max(n,e*(1.-.2*i));
  }
  c=(vec3(.03,.17,.08)+cA*.45+cB*.1)*n*n*(.6+2.4*noise(vec3(q*.15,3.)))+cA*.04;
  for(float i=0.;i<2.;i++){
    vec2 g=q*(.33+.25*i)+i*7.,k=floor(g); vec3 h=h32(k+i*31.);
    float d=length(g-k-.25-.5*h.xy);
    c+=mix(neon(floor(h.x*9.)),vec3(1,.6,.25),.45)*(.03/(w*w)*sat((w-d)/w*2.5)+.5*exp(-d*9.))*step(.3,h.y)*(.4+.6*pow(.5+.5*sin(BT*PI*.5+h.z*40.),2.)+KK);
  }
  c*=exp(-t*.014); return t;
}
// light of the rings the ray passes
vec3 glow(vec3 ro,vec3 rd,float tm){
  vec3 c=vec3(0); float s=rd.z<0.?-1.:1.,j=floor(ro.z/12.)+(s>0.?1.:0.);
  for(int i=0;i<7;i++){
    float t=(j*12.-ro.z)*s/max(abs(rd.z),1e-3); if(t>tm) break;
    float d=length(ro.xy+rd.xy*t-P(j*12.))-4.9;
    c+=neon(j)*fire(j)*(.012/(d*d+.03)+.025*exp(-abs(d)*.8))*exp(-t*.025); j+=s;
  }
  return c;
}
vec3 lit(vec3 p,vec3 n){
  vec3 c=mix(cA*.5,cB*.6+.15,.5+.5*n.y); float j=floor(p.z/12.);
  for(int i=0;i<2;i++){
    vec3 l=vec3(P(j*12.),j*12.),q=p-l; l.xy+=q.xy/max(length(q.xy),.01)*4.9; l-=p; float d=length(l)+.01;
    c+=neon(j)*fire(j)*(.3+.7*max(dot(n,l/d),0.))*3./(2.+d*d); j++;
  }
  return c;
}
// key light: a warm window with two bars, up left behind the camera
vec3 key(vec3 r){
  float d=dot(r,vec3(-.45,.72,-.53)); vec2 q=abs(vec2(dot(r,vec3(-.76,0,.65)),dot(r,vec3(.468,.695,.547))));
  q=abs(q-vec2(.075,.09))-vec2(.055,.07); float w=sat(1.-max(q.x,q.y)*50.);
  if(d<0.) w=0.; d=max(d,0.); d*=d; d*=d;
  return vec3(1.,.88,.7)*(12.*w+.6*d*d*d);
}
void main(){
  SEC=clamp(floor((BEAT-224.)/8.),0.,7.);
  vec3 a[16]=vec3[16](vec3(.3,.03,.4),vec3(1,.42,.12),vec3(.4,.02,.08),vec3(1,.6,.2),vec3(.02,.09,.42),vec3(.2,.75,1),vec3(.4,.02,.3),vec3(.3,.55,1),
    vec3(0,.2,.25),vec3(1,.6,.2),vec3(.06,.05,.36),vec3(1,.15,.1),vec3(.28,.02,.45),vec3(.1,.85,.8),vec3(.01,.12,.2),vec3(1,.45,.15));
  int si=int(SEC)*2; cA=a[si]; cB=a[si+1];
  vec3 rd=camRay(),ro=CAM,col=vec3(0),th=vec3(1); float D=100.; vec4 ig=vec4(0,0,-1e4,0);
  for(int b=0;b<3;b++){
    if(abs(rd.z)<1e-3) rd.z=1e-3;              // no ray parallel to the slabs
    trace(ro,rd,ig,b==0?88.:b==1?34.:14.,b==0?52:b==1?PB==2.?60:24:10);
    float t=hT,f=exp(-t*.016); int k=hK; float m=mI;
    if(b==0) D=t;
    col+=th*(glow(ro,rd,t)+fogc(rd)*(1.-f)); th*=f;
    vec3 c=vec3(0);
    if(k==0){ t=sky(ro,rd,b==0?.07:.2,c); if(b==0) D=t; col+=th*c; break; }
    vec3 p=ro+rd*t,n=normalize(p-hC+1e-6),F; float w=0.;
    ig.xyz=vec3(0,0,-1e4);
    if(k>2){
      n=vec3(0); float e=.001+.0006*t;
      for(int i=min(int(TIME),0);i<4;i++){
        vec3 o=.5773*(2.*vec3((((i+3)>>1)&1),((i>>1)&1),(i&1))-1.);
        n+=o*(k==3?cap((p+o*e-hC)/hR):map(p+o*e));
      }
      n=normalize(n+1e-6);
    }
    vec3 r=reflect(rd,n); float fr=pow(sat(1.+dot(rd,n)),5.);
    if(k==3){ c=vec3(1.,.72,.3); th*=c; col+=th*(lit(p,n)*.1+key(r)); }
    else if(k==4){
      vec3 q=p; q.xy-=P(p.z);
      if(m==1.){ col+=th*(neon(floor(p.z/12.+.5))*fire(floor(p.z/12.+.5))*2.+1.); break; }
      if(m==3.){ float x=p.z*.12; col+=th*(neon(floor(p.z/42.))*(2.+6.*pow(1.-fract(BT*.5-x*.4),6.))+.4); break; }
      if(m==8.){ float x=floor(p.z/.9); col+=th*(neon(floor(h11(x)*8.))+.12)*(1.5+9.*step(.6,h11(x+floor(BT*2.)))); break; }
      if(m==7.){ col+=th*vec3(20,2.5,.3)*(.5+KICK); break; }
      vec2 u=q.xy*rot(p.z*.15);
      if(m==2.){ float a=atan(u.y,abs(u.x)-5.05); w=smoothstep(-.1,.1,sin(a*2.+p.z*5.)); c=mix(vec3(.85,.02,.03),vec3(.95,.9,.85),w); }
      if(m==4.) c=vec3(.8,.02,.1);
      if(m==5.) c=vec3(1.,.72,.3)*1.15;
      if(m==9.) c=vec3(.9,.03,.05);
      if(m==10.) c=vec3(.8,.85,.95);
      if(m==6.) c=vec3(.05,.028,.028), col+=th*pow(sat(1.+dot(rd,n)),2.5)*(cB+neon(floor(p.z/12.+.5)))*.5;
      F=vec3(.04+.96*fr); if(m==5.) F=vec3(.8,.58,.27); if(m>9.||m==6.) F*=.25; if(m==4.) F=vec3(.5,.1,.15);
      col+=th*(c*(lit(p,n)+vec3(1.,.85,.65)*.7*sat(dot(n,vec3(-.45,.72,-.53))))*(1.-F.x)*.8+F*key(r)*.5); th*=F;
    }else{
      c=jewel(hH.y); float y=hH.x; vec3 q=n;
      if(y>.84&&k==1||PB==2.&&hR>1.6&&k==1){                       // clear glass, thin wall
        F=vec3(.05+.95*pow(sat(1.+dot(rd,n)),3.)); col+=th*F*(glow(p,r,40.)+fogc(r)*1.5+key(r)*.5);
        th*=(1.-F)*mix(vec3(1),c,.3); ro=p; ig.xyz=hC; continue;
      }
      if(y>.7){                                // glitter
        q=floor(n*60./hR*hR); n=normalize(n+(h32(q.xy+q.z*17.)-.5)*.7); r=reflect(rd,n);
      }
      F=mix(c,vec3(1),.1+.9*fr);
      col+=th*((c+.03)*lit(p,n)*(y>.7?.2:.07)+F*key(r)); th*=F*1.15;
      if(y>.5&&y<.7){                          // painted bands
        float a=atan(q.z,q.x),l=q.y+.12*abs(fract(a*2.5465)-.5)*4.-.12;
        w=sat(2.5-abs(abs(l)-.3)*50.)+sat(2.5-abs(length(vec2(fract(a*2.5465)-.5,q.y*1.3))-.12)*50.);
        w=sat(w); col+=th/F*w*lit(p,n)*vec3(1.,.8,.45); th*=1.-w*.8;
      }
    }
    ro=p+n*.01; rd=r;
    if(b==2||th.x+th.y+th.z<.5){ col+=th*(cA+cB)*.12; break; }
  }
  O=vec4(col,D);
}
//@particles
// gold dust hanging in the tunnel, snow in the glass, sparks of the burst
void particle(float id,out vec3 p,out float s,out vec3 c){
  vec3 r=h31(id),o=vec3(P(PA),PA);
  p=r*vec3(12,12,40); p.z=CAM.z+mod(p.z-CAM.z+4.,40.)-4.; p.xy+=P(p.z)-6.;
  s=.012+.02*r.y*r.y; c=mix(vec3(1.,.6,.2),vec3(1.,.8,.7),r.x)*(.4+4.*pow(.5+.5*sin(BT*1.2*(1.+r.z)+id),8.));
  if(PB==2.&&id<900.){ p=r*2.-1.; p.y=1.-mod(TIME*.25+r.y*2.,2.); p.xz+=.1*sin(TIME+id+vec2(0,2)); s=length(p)<.93?.011:0.; p=o+p*1.7; c=vec3(.8,.9,1.2)*1.5; }
  if(PB==4.&&id<3500.){
    float b=burst(),a=r.x*6.2832,u=r.y*2.-1.; p=o+vec3(cos(a)*sqrt(1.-u*u),u,sin(a)*sqrt(1.-u*u))*(.3+3.6*r.z*b*(2.-b)); s=b>0.?.012+.03*h11(id)*h11(id+.5):0.; c*=2.5;
  }
  if(length(p-CAM)<.8) s=0.;
}
