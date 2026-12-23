// night flight through the Alps. 1 unit = 10 m, the valley runs along z, the lake lies at y = 0.
// PA = moon elevation, PB = moon azimuth (radians, 0 = +z), both chosen per shot
//@shared
const vec3 VIL=vec3(-6,0,-150);               // village centre
// value noise with derivative, interpolated by hand: the texture filter is too coarse for terrain
vec3 nd(vec2 x){
  vec2 i=floor(x), f=x-i, u=f*f*f*(f*(f*6.-15.)+10.), v=30.*f*f*(f*(f-2.)+1.);
  vec4 g=textureGather(tNoise,(i+1.)/256.,0);
  float k=g.x-g.w, l=g.z-g.w, m=g.w-g.z-g.x+g.y;
  return vec3(g.w+l*u.x+k*u.y+m*u.x*u.y, v*(vec2(l,k)+m*u.yx));
}
float lake(vec2 x){ return length((x-vec2(20,105))/vec2(33,75)); }
// the village: one lane with lamps leads up to the church, a house stands in many of the cells around it
vec2 lane(vec2 x){ x-=VIL.xz; return vec2(x.x-1.3*sin(x.y*.17),x.y-clamp(x.y,2.,23.)); }
bool house(vec2 g,out vec2 x,out vec4 r){
  r=texelFetch(tNoise,ivec2(g)&255,0); x=(g+.3+.4*r.xy)*1.9;
  float l=length(x-VIL.xz), k=length(lane(x));
  return l>2.7&&l<25.&&x.x>-21.&&k>1.05&&r.z<.72-l*.02+.4*exp(-k*k*.1);
}
float turn(vec4 r){ return (r.w-.5)*.7+(fract(r.w*3.)>.5?1.57:0.); }
// peaks: x, z, height
const vec3 PK[12]=vec3[12](vec3(8,340,290),vec3(-150,205,230),vec3(165,250,250),vec3(-175,40,220),vec3(170,70,240),vec3(-140,-150,235),
  vec3(165,-130,230),vec3(-120,440,260),vec3(150,430,250),vec3(-300,300,260),vec3(310,190,260),vec3(20,-420,270));
vec2 GR=vec2(0), GN=vec2(0);                  // set by hgt(): slope of the coarse and of the full ground,
float HB=0.;                                  // height without gullies
// terrain height: three octaves of eroded noise, hand placed peaks and gullies that follow the slope.
// y: the caller only cares about ground near this height, n: number of gully octaves
float hgt(vec2 x,float y,float n){
  float u=x.x-26.*sin(x.y*.012), t=sat((abs(u)-24.)/130.), e=t*t*(3.-2.*t);
  vec3 g=nd(x*.045+7.);
  vec2 gf=g.yz*.2, lk=(x-vec2(20,105))/vec2(33,75);
  float lr=length(lk)+1e-3, fl=mix(1.,3.5+5.*g.x,smoothstep(1.1,1.9,lr)), lt=sat((1.2-lr-(g.x-.5)*.6)/.3);
  gf+=(fl+3.)*20.*lt*(1.-lt)*lk/lr/vec2(33,75);
  fl=mix(fl,-3.,lt*lt*(3.-2.*lt));
  fl=mix(fl,2.+g.x,smoothstep(40.,22.,length(x-VIL.xz)));
  vec2 d=vec2(0), G=d, p=x*.0062+3.7, q; mat2 m=mat2(1,0,0,1);
  float a=0., b=1.;
  if(e>0.) for(int i=0;i<3;i++){
    g=nd(p); d+=g.yz;
    float k=b/(1.+dot(d,d));
    a+=k*g.x; G+=k*g.yz*m; b*=.5;
    m=mat2(1.6,1.2,-1.2,1.6)*m; p=mat2(1.6,1.2,-1.2,1.6)*p;
  }
  G=110.*(e*.0062*G+vec2(6.*t*(1.-t)/130.*sign(u)*a,0));
  float h=110.*e*a, rm=99.;
  for(int i=0;i<12;i++){
    vec3 k=PK[i]; vec2 v=x-k.xy;
    if(dot(v,v)>k.z*180.-9e3) continue;
    float r=length(v)+1., s=k.z*exp(-r*.0085), f=sat((s-h-50.)/40.);
    rm=min(rm,r);
    G=mix(G,-.0085*s/r*v,f); h=mix(h,s-70.,f)+20.*f*(1.-f);
  }
  // each gully octave is a wave across the slope with a random phase per lattice corner
  a=9.*smoothstep(3.,30.,h)+6.*smoothstep(60.,130.,h); a*=.2+.8*smoothstep(0.,30.,rm); b=1./38.; GR=G; HB=h+fl;
  for(float i=0.;i<n;i++){
    if(a<.02||h+fl+2.*a<y) break;
    float l=length(G)+1e-4; d=vec2(-G.y,G.x)/l;
    p=x*b+i*vec2(7.3,3.1); q=floor(p); p-=q;
    vec2 w=p*p*p*(p*(p*6.-15.)+10.);
    vec4 z=textureGather(tNoise,(q+1.)/256.,0)+.8*((p.x-vec4(0,1,1,0))*d.x+(p.y-vec4(1,1,0,0))*d.y);
    vec4 W=vec4(1.-w.x,w.x,w.x,1.-w.x)*vec4(w.y,w.y,1.-w.y,1.-w.y);
    z=2.*fract(z)-1.; vec4 A=abs(z);                                 // cheap cosine and its derivative
    float k=a*smoothstep(0.,.9,l)*sat(n-i);
    h+=k*dot(W,A*A*(6.-4.*A)-1.); G+=k*.8*b*dot(W,24.*z*(1.-A))*d;
    a*=.5; b*=2.;
    if(i<1.) GR=G;
  }
  GN=G+gf;
  return h+fl;
}
//@end
#define GL ((PAD+BELL)*(SHOTI>4.5?.25:1.))        // green of the aurora on the snow
#define ZERO min(int(TIME),0)
vec3 L;                                       // direction to the moon
const vec3 MC=vec3(1.,.94,.84);
const vec3 WARM=vec3(1.,.5,.16);
float lodAt(float t){ return clamp(6.8-log2(1.+t*.03),2.7,5.); }
float woods(vec2 x,float h){ return smoothstep(1.2,.7,length(GR))*smoothstep(62.,30.,h+30.*noise(x*.05))*smoothstep(1.05,1.25,lake(x))*smoothstep(26.,36.,length(x-VIL.xz)); }

// one fir, 3 units high, q relative to its foot. x = distance, y = snow
vec2 fir(vec3 q,float id,float t){
  float r=length(q.xz), d=max(r-.95+.27*q.y,q.y-3.);
  if(d>.15||t>50.) return vec2(d*.94+(t>50.?.08:.02),.5);
  float y=q.y+.38*r-.22*r*r, sn=0., k=y*8., i=floor(k+(t>18.?.35:0.)), a0=atan(q.z,q.x)+id;
  d=max(r-.05,q.y-2.95);
  for(int j=0;j<(t>18.?1:2);j++){
    float l=i+float(j), c=l/8., R=.95*(1.-c/3.1);
    if(c<.3||R<.02) continue;
    float a=a0+l*2.4, n=6.2832/9., m=floor(a/n);
    a-=(m+.5)*n;
    float h=h21(vec2(mod(m,9.),l)+id); R*=.7+.4*h;                    // every branch has its own length and lift
    vec2 u=r*vec2(cos(a),sin(a));
    float z=sat(u.x/R), w=y-c-(h-.5)*.12*z, W=.36*R*sqrt(z)*(1.-z*z)+.012, v=abs(u.y);
    float tw=abs(fract((u.x-v*.8)*8.)-.5);                            // twigs
    float g=max(max(v-W*(t<18.?.4+2.2*tw:.45+1.2*tw),u.x-R),abs(w)-.004-.05*tw*sat(1.2-v/W)*(1.1-z))*.85;
    float s=length(max(vec2(max(max(v-W*(t<18.?.2+.7*tw:.35+.5*tw),u.x-R*.88),R*.25-u.x),abs(w-.03)-.004),0.))-.02-.01*sin(u.x*19.+h*40.);
    if(s<g&&s<d) sn=1.; else if(g<d) sn=0.;
    d=min(d,min(s,g));
  }
  return vec2(d*.85,sn);
}
// warm light on the snow: pools below the lamps and in front of lit houses
float glow(vec2 p){
  vec2 l=lane(p), i=floor(p/1.9-.5), x; vec4 r;
  float z=p.y-VIL.z, k=clamp(round(z/2.4),1.,9.), s=mod(k,2.)*1.2-.6, g=.07*exp(-dot(l,l)*1.3)+.9*exp(-dot(p-VIL.xz,p-VIL.xz)*.12);
  l=vec2(l.x-s,z-k*2.4); g+=.8*exp(-dot(l,l)*2.6);
  for(int k=0;k<4;k++) if(house(i+vec2(k&1,k>>1),x,r)&&fract(r.w*7.)>.3) g+=.5*r.y*exp(-3.2*max(length(p-x)-.5,0.));
  return g;
}
float HL=0.;                                  // which house was hit
// forest and village: the four nearest cells, everything stands on the ground below p.
// y: 0 needles, 1 snow, 2 wall
vec2 HC=vec2(0); bool ON=false;    // cell of the nearest tree, ON: look only there
vec2 trees(vec3 p,float h,float t){
  vec2 o=vec2(1.6,0), i=floor(p.xz/1.9), j=sign(p.xz/1.9-i-.5);         // the most likely cell first
  if(lake(p.xz)<.95) return vec2(2,0);
  bool vil=length(p.xz-VIL.xz)<26.;
  if(vil){
    vec3 q=p-VIL; q.y=p.y-h;                                          // the church
    float w=max(sdBox(q-vec3(0,2,0),vec3(.5,2.6,.5)),-9.), n=sdBox(q-vec3(0,.5,-1.5),vec3(.6,1.,1.4));
    float f=max(max(abs(q.x),abs(q.z))*.97+(q.y-7.5)*.2,4.3-q.y);
    float s=max(abs(q.x)*.8+q.y*.6-1.45,abs(q.z+1.5)-1.55);
    o=vec2(min(w,n),2); s=max(s,1.2-q.y);
    if(min(f,s)<o.x) o=vec2(min(f,s),1);
  }
  for(int k=0;k<4;k++){
    vec2 g=i+j*vec2(k&1,k>>1), x, f;
    if(ON&&g!=HC) continue;
    vec4 r; bool hs=true;
    if(vil) hs=house(g,x,r); else { r=texelFetch(tNoise,ivec2(g)&255,0); x=(g+.3+.4*r.xy)*1.9; }
    vec3 q=vec3(p.x-x.x,p.y-h-dot(GR,x-p.xz),p.z-x.y);
    if(vil){
      if(!hs||length(GR)>.6) continue;
      q.xz*=rot(turn(r));
      float b=sdBox(q,vec3(.42,.5,.55)), s=max(abs(q.x)*.7+q.y*.7-.62,max(abs(q.z)-.68,.4-q.y));
      f=b<s?vec2(b,2):vec2(s,1);
    } else {
      float s=.55+.6*r.w;
      if(max(length(q.xz)-1.*s+.27*q.y,q.y-3.*s)*.94>o.x||r.z>woods(x,h)) continue;
      f=fir(q/s,floor(r.x*40.),t); f.x*=s;
    }
    if(f.x<o.x){ o=f; HL=r.w; HC=g; }
  }
  return o;
}

// aurora: curtains hang on the contour lines of a warped noise field
#define OFS (SHOTI==2.?35.2:SHOTI==4.?2.45:1.05)
vec3 aurora(vec3 ro,vec3 rd){
  vec3 c=vec3(0);
  if(rd.y<.03) return c;
  float j=dith(), N=24.;
  for(float i=0.;i<N;i++){
    float f=(i+j)/N, H=25.+300.*f*f;
    vec2 p=(ro.xz+rd.xz*H/rd.y)*.0024+vec2(4.3+OFS,TIME*.006);
    vec3 a=nd(p*2.3+TIME*.02), v=nd(p*1.5+.16*a.yz+vec2(0,TIME*.015));
    float d=abs(abs(v.x-.5)-.13)/(length(v.yz)+.3);
    float s=.15+3.2*noise(p*63.+TIME*.2)*pow(noise(p*17.-TIME*.15),2.);           // rays
    float k=(exp(-d*44.)+.08*exp(-d*7.))*s*smoothstep(0.,.04,f)*exp(-f*(2.2+2.*a.x));
    k*=.25+1.5*noise(p*2.1+TIME*.05);
    c+=k*mix(vec3(.12,1.,.42),vec3(.5,.1,.9),smoothstep(.1,.6,f))*(.5+f);
  }
  return c*smoothstep(.03,.2,rd.y)*(.3+.25*PAD+.3*BELL+.1*KICK)*(SHOTI==2.?.7:SHOTI==3.?.3+.9*smoothstep(.65,.95,SHOTP):1.);
}
vec3 sky(vec3 ro,vec3 rd){
  float m=dot(rd,L);
  vec3 c=mix(vec3(.02,.05,.115),vec3(.004,.009,.03),sat(rd.y*1.7));
  // stars: one per cell of a cube map like grid
  vec3 a=abs(rd); vec2 u=a.x>a.y&&a.x>a.z?rd.yz/rd.x:a.y>a.z?rd.zx/rd.y+7.:rd.xy/rd.z+19.;
  float mw=dot(rd,normalize(vec3(.75,.42,-.5))), b=exp(-mw*mw*14.);
  float dust=fbm(rd*7.);
  b*=smoothstep(.25,.75,fbm(rd*4.+3.))*(1.-.8*smoothstep(.42,.65,dust)*exp(-mw*mw*90.));
  c+=b*vec3(.05,.05,.075);
  vec3 au=aurora(ro,rd); c+=au; float dim=1./(1.+12.*au.y+6.*au.z);
  for(float i=0.;i<2.;i++){
    vec2 q=u*(55.+75.*i), g=floor(q); vec3 h=h32(g+i*91.);
    float d=length(q-g-.2-.6*h.xy), s=pow(h.z,75.-25.*i-40.*b);
    c+=dim*s*exp(-d*d*min(180.,pow(FOC*RES.y/(110.+150.*i),2.)*1.3))*mix(vec3(1.,.75,.55),vec3(.65,.8,1.2),h.x)*(1.6-.8*i)*(.7+.3*sin(TIME*(3.+h.y*6.)+h.x*40.));
  }
  // moon
  const float R=.105;
  float d=acos(clamp(m,-1.,1.))/R;
  if(d<1.){
    vec3 x=normalize(cross(L,vec3(0,1,0))), y=cross(x,L);
    vec3 n=vec3(dot(rd,x)/R,dot(rd,y)/R,0); n.z=sqrt(max(1.-dot(n,n),0.));
    float ma=fbm(n*1.7+4.2), h=1.;
    float al=mix(.95,.4,smoothstep(.42,.58,ma))*(.75+.5*fbm(n*9.));
    for(float i=0.;i<4.;i++){                                        // craters, four sizes
      vec3 q=n*(2.5+i*i*2.7)+i*3.1, g=floor(q); 
      vec3 o=q-g-.5+.5*(h32(g.xy+g.z*17.)-.5);
      float l=length(o)/(.18+.2*h21(g.xz+g.y*7.));
      al*=1.+(.35*exp(-pow(abs(l-1.),2.)*30.)-.22*smoothstep(1.,.6,l))*(1.-.15*i);
    }
    float l=sat(dot(n,normalize(vec3(-.35,.3,.9))));
    c=mix(c,MC*1.9*al*(.15+.95*l),smoothstep(1.,.985,d));
  }
  c+=MC*(.16*exp(-max(d-1.,0.)*1.3)+.05*exp(-max(d-1.,0.)*.28))*smoothstep(.985,1.,d);
  return c;
}
// the last picture knows how far the ray is free: from s on walk along it through the old distances,
// no point may move further between two steps than the window that is searched for the nearest thing
float clear(vec3 d,float s){
  float z=s, v=.02/(length(CAM-U[8].xyz)*FOC+1e-4);
  if(U[13].z<.5) for(int i=ZERO;i<14;i++){
    vec3 w=CAM+d*z-U[8].xyz; float l=length(w), m=FAR;
    w=vec3(dot(w,U[9].xyz),dot(w,U[10].xyz),dot(w,U[11].xyz));
    vec2 a=vec2(RES.y/RES.x,1), q=w.xy/w.z*U[8].w*a*.5+.5;
    if(w.z<=0.||q!=clamp(q,.01,.99)) break;
    for(int k=0;k<4;k++){ vec4 g=textureGather(tCur,q+(vec2(k&1,k>>1)-.5)*.018*a,3); g.xy=min(g.xy,g.zw); m=min(m,min(g.x,g.y)); }
    if(m<l*1.1+.5) break;
    s=z; m=m*.88-.5; if(z*v>1.) return max(m,z);
    z=min(z/(1.-z*v),max(m,z*1.1));
  }
  return s;
}
void main(){
  vec3 ro=CAM, rd=camRay(), col=vec3(0), thr=vec3(1);
  L=vec3(sin(PB)*cos(PA),sin(PA),cos(PB)*cos(PA));
  float T0=-1., J=dith();
  for(int b=ZERO;b<2;b++){
    float t=0., h=0., lim=700.; vec2 tr=vec2(9,0); int hit=0;
    if(ro.y>235.) t=rd.y<0.?(ro.y-235.)/-rd.y:lim;
    float tp=0., gp=-1., cl=0., t0=b>0?0.:-1.; bool jump=false, re=false;
    for(int i=0;i<(b>0?40:78);i++){
      if(t0<0.&&t>2.5){ t0=t; jump=re=true; t=clear(rd,t); }
      vec3 p=ro+rd*t;
      if(t>=lim||(p.y>235.&&rd.y>0.)) break;
      if(p.y<0.){ t-=p.y/rd.y; hit=2; break; }
      if(!re&&t-tp<1.3&&i%4>0) h+=dot(GN,rd.xz)*(t-tp);                       // short steps between trees: follow the slope
      else h=max(hgt(p.xz,p.y-(p.y<68.?4.:0.),b>0?2.:lodAt(t)),-3.);
      if(b>0&&h<62.) h+=3.*woods(p.xz,h)*noise(p.xz*1.1);               // mirrored woods: only their outline
      float g=p.y-h, d=g*clamp(.9/max(dot(GN,rd.xz)-rd.y,.01),.75,b>0?1.6:p.y>60.?.75:1.);
      if(jump&&g<.0008*t+.05){ t=t0; jump=false; continue; }
      jump=re=false;
      if(g<.0008*t){ if(gp>0.) t=mix(tp,t,gp/(gp-g+1e-4)); hit=1; break; }
      if(b==0&&h<62.&&t<210.){
        float st=max(length(p.xz-VIL.xz)-.8,g-7.7);                    // the steeple stands above the canopy
        if(g>4.&&st>.1) d=min((g-3.5)*.85+.3,st+.05);
        else { tr=trees(p,h,t+J*14.); d=min(d,tr.x); if(tr.x<.0026*t+.006){ hit=3; break; } }
      }
      if(b>0) d=max(d*1.2,.012*t);
      cl=d>.4?0.:cl+1.; tp=t; gp=g; t+=max(max(d,t*.006*(1.+.35*max(cl-12.,0.)+.1*max(float(i)-40.,0.))),(.55-lake(p.xz))*30.);
    }
    float ex=1.;
    if(hit==0&&t<lim&&gp<(b>0?.1*t:h<64.?25.:.002*t)&&gp>=0.){ hit=1; ex=b>0?1.:.35; }  // out of steps in the canopy
    if(T0<0.) T0=hit>0?t:FAR;
    vec3 p=ro+rd*t, c=vec3(0), refl=vec3(0);
    if(hit==0) c=sky(ro,rd);
    else {
      vec3 n=vec3(0,1,0), alb=vec3(.8,.86,.95), em=vec3(0); float e=.0016*t+.004, ao=1., sn=1.;
      if(hit==1){
        h=hgt(p.xz,-99.,b>0?2.:lodAt(t)+2.5);
        n=normalize(vec3(-GN.x,1.,-GN.y));
        float cu=h-HB, wo=woods(p.xz,h);
        ao=sat(.6+cu*.045)*(1.-.6*wo);
        float r=noise(p*.7)*.5+noise(p*vec3(1.7,2.6,1.7))*.5;
        sn=smoothstep(.38,.5,n.y+.35*(r-.5)-cu*.003+.14*smoothstep(90.,210.,h));
        alb=mix(mix(vec3(.045,.05,.06),vec3(.13,.125,.13),r)*(.5+noise(p*vec3(.5,1.1,.5))),alb,sn);
        alb*=ex;
        if(t>210.||ex<1.||b>0) alb=mix(alb,vec3(.05,.07,.08),b>0?smoothstep(.35,.6,noise(p.xz*1.7))*(1.-smoothstep(45.,80.,h))*smoothstep(1.05,1.25,lake(p.xz)):wo*.8);
        if(length(p.xz-VIL.xz)<26.) em=vec3(1.,.55,.2)*glow(p.xz);
      }
      if(hit==3){
        vec3 v=vec3(0); ON=true;
        for(int i=ZERO;i<4;i++){ vec3 k=.5773*(2.*vec3((((i+3)>>1)&1),((i>>1)&1),(i&1))-1.); v+=k*trees(p+k*e*1.5,h,t+J*14.).x; }
        ON=false;
        n=normalize(v+1e-6);
        bool vil=length(p.xz-VIL.xz)<26.;
        ao=vil?1.1:.35+.65*sat((p.y-h)/2.4);
        float hl=fract(HL*7.);
        if(tr.y>1.5){                                                 // lit windows
          vec2 q=vec2(dot(p.xz,vec2(n.z,-n.x)),p.y-h);
          alb=vec3(.2,.13,.09); sn=0.;
          bool ch=length(p.xz-VIL.xz)<2.5;
          em=(ch?vec3(1.,.62,.27):WARM)*step(abs(n.y),.3)*(ch?.8*exp(-(p.y-h)*.55)+.07+9.*step(abs(q.y-3.8),.3)*step(abs(abs(q.x-dot(VIL.xz,vec2(n.z,-n.x)))-.18),.09):.15*glow(p.xz)+step(.3,hl)*mix(1.,
            14.*step(abs(fract(q.x*2.8)-.5),.2)*step(abs(fract(q.y*2.8+.1)-.5),.24)*step(.35,h21(floor(q*2.8)+floor(hl*99.))),1.-smoothstep(30.,70.,t)));
        } else {
          sn=max(tr.y>.9?1.:tr.y>.4?.18+.45*smoothstep(.3,.7,noise(p*vec3(3.,10.,3.))):0.,smoothstep(.35,.75,n.y)*.8);
          if(tr.y==.5) n=normalize(n+vec3(0,.6,0));
          if(t<16.){                                                  // up close: grainy snow, needles poke through
            float f=1.-t/16., k=noise(p*vec3(60.,14.,60.));
            n=normalize(n+(vec3(noise(p*17.),k,noise(p*17.+50.))-.5)*1.3*f); sn*=1.-f*(1.-smoothstep(.22,.42,noise(p*9.)*.6+k*.4));
          }
          alb=mix(vec3(.018,.04,.03),alb,sn);
        }
      }
      if(hit==2){
        // black ice: cracks, trapped bubbles, drifts of snow
        float dr=smoothstep(.56,.7,fbm(p.xz*.09)+.2*(noise(p.xz*1.3)-.5)+.7*smoothstep(-1.3,-.1,hgt(p.xz,-99.,0.)+1.2*noise(p.xz*.5)-.6));
        float f=.12+.88*pow(1.-sat(-rd.y),4.), k=1.;
        for(float i=1.;i<4.;i++){ vec2 q=p.xz*.16*i*i+i*7.; q+=2.*noise(q*.7)+.22*noise(q*5.); k=min(k,abs(noise(q)-.5)*(16.+i*8.)+.08*i); }
        k=smoothstep(.25,.0,k);
        alb=mix(vec3(.01,.03,.045)+k*.22,vec3(.8,.86,.95),dr);
        refl=vec3(.8,.95,1.)*f*(1.-dr)*(1.-.5*k);
        sn=dr;
      }
      if(hit<3) n=normalize(n+vec3(noise(p.xz*vec2(2.6,7.))-.5,0,noise(p.xz*vec2(3.,8.)+9.)-.5)*.3*sn*exp(-t*.03));   // wind ripples
      // moon shadow, not needed on clear ice
      float sh=1., s=.3+J*.4+.01*t, nl=dot(n,L);
      vec2 gr=GN; bool shade=nl>0.&&(hit!=2||sn+alb.x>.06);
      if(shade)
      for(int i=ZERO;i<12;i++){                                        // the big peaks, however far
        vec2 v=PK[i].xy-p.xz; float r=dot(v,L.xz)/dot(L.xz,L.xz); 
        float w=length(v-L.xz*r); r-=w*.4+4.; if(r<20.) continue;
        sh=min(sh,.5+5.*(p.y+L.y*r-PK[i].z*exp(-.0085*length(v-L.xz*r))+64.)/r);
      }
      if(shade&&sh>0.)
      for(int i=ZERO;i<(b>0?3:L.y<.3?18:7);i++){
        vec3 q=p+n*.05+L*s; if(q.y>235.) break;
        float g=q.y-(i<3&&hit!=2&&b<1?h+dot(gr,q.xz-p.xz):hgt(q.xz,q.y-s*.1-3.,1.5));
        if(g<3.4&&t<60.&&i<4){ float k=trees(q,q.y-g,99.).x; sh=min(sh,.5+k*7./s); g=max(min(g,k+.3),.3); }
        else sh=min(sh,.5+5.*g/s);
        if(sh<0.) break;
        s+=clamp(g*.8,.25+s*(i<4?.2:.6),60.);
      }
      sh=sat(sh); sh=sh*sh*(3.-2.*sh); if(b>0) sh=.3+.7*sh;
      vec3 V=-rd, H=normalize(L+V);
      vec3 amb=vec3(.035,.075,.17)*(.55+.45*n.y)+vec3(.05,.09,.16)*sat(dot(n,normalize(vec3(-L.x,.4,-L.z))))+vec3(.0,.05,.03)*GL*sat(n.y);
      vec3 li=MC*2.3*sat(nl)*sh+vec3(.05,.13,.3)*sh*sn*pow(sat(.5+.5*nl),2.)*.4;   // second term: light bleeding through snow
      c=alb*(li+amb*ao+em)+(tr.y>1.5&&hit==3?em:vec3(0));
      c+=MC*sh*(hit==3||b>0?.25:sn)*pow(sat(1.+dot(n,rd)),4.)*pow(sat(dot(rd,L)),6.)*1.5;           // rim
      // glints of single crystals
      if(sn>.5&&t<90.&&hit!=2){
        float z=exp2(floor(log2(t*.0022+.005))); vec3 r=h32(floor(p.xz/z))*2.-1.;
        c+=MC*sh*pow(sat(dot(normalize(r+n*1.2),H)),700.)*7.*(1.-t/90.);
      }
    }
    // haze, and fog that fills the valley with moon shafts in it
    float mo=dot(rd,L)*.5+.5, ph=.25+2.*pow(sat(mo),8.), ry=max(rd.y,0.);
    vec3 fc=vec3(.02,.05,.105)+vec3(.8,.9,1.)*.05*ph;
    float f=1.-exp(-(hit>0?t*.0007:.6*exp(-ry*9.)));
    c=mix(c,fc,f); refl*=1.-f;
    if(b==0){
      // snow banner blown off the main summit
      vec3 w=normalize(vec3(-CF.z,0,CF.x)); float tt=dot(vec3(8,222,340)-ro,vec3(-w.z,0,w.x))/min(dot(rd,vec3(-w.z,0,w.x)),-1e-3);
      if(CF.z>0.) { vec3 q=ro+rd*abs(tt)-vec3(8,222,340);
        if(abs(tt)<t+9.){
          float x=dot(q,w)+2., y=q.y-.12*x-5.*noise(vec2(x*.07-TIME*.9,3.))+2.;
          if(x>0.){
            float k=noise(vec2(x*.16-TIME*3.,y*.3))*.5+noise(vec2(x*.4-TIME*6.,y*.8+9.))*.5;
            k=smoothstep(.2,.8,k)*exp(-y*y/(6.+x*x*.05+x))*exp(-x*.028)*smoothstep(0.,5.,x);
            c+=vec3(.8,.9,1.)*k*(.12+1.2*pow(sat(mo),14.));
          }
        }
      }
      float T=min(t,450.), T1=0.;
      if(ro.y>34.) T1=rd.y<0.?min((ro.y-34.)/-rd.y,T):T;
      if(rd.y>0.&&ro.y<34.) T=min(T,(34.-ro.y)/max(rd.y,1e-4));
      float dt=(T-T1)/4., A=1., v=-1.; vec3 F=vec3(0);
      if(dt>0.) for(int i=ZERO;i<4;i++){
        vec3 q=ro+rd*(T1+(float(i)+J)*dt), w=q*vec3(.045,.12,.045)+vec3(TIME*.12,0,TIME*.05);
        float y=max(q.y,0.), de=noise(w)*.65+noise(w*2.7)*.35;
        de=.035*exp(-y*.13)*smoothstep(.3,.75,de);
        if(de<2e-4) continue;
        vec3 u=q+L*(25.+70.*fract(J*7.+float(i)*.618));
        if(v<0.||i==2) v=smoothstep(-6.,12.,u.y-hgt(u.xz,u.y-12.,0.));   // moonlight for two steps at once
        float k=exp(-de*dt);
        vec3 lc=vec3(.018,.05,.115)+vec3(.75,.88,1.)*.22*ph*v+vec3(0,.02,.012)*GL+WARM*.2*exp(-length(q-VIL)*.14);
        F+=A*(1.-k)*lc; A*=k;
      }
      col+=F; thr*=A;
    }
    col+=thr*c; thr*=refl;
    if(hit!=2||thr.x<.01) break;
    ro=p+vec3(0,.02,0); rd=reflect(rd,vec3(0,1,0));
    rd=normalize(rd+vec3(noise(p.xz*.9)-.5,0,noise(p.xz*.9+40.)-.5)*.02);
  }
  O=vec4(max(col,0.),T0);
}

//@particles
void particle(float id,out vec3 p,out float s,out vec3 c){
  vec3 r=h31(id);
  if(SHOTI>4.5&&id<1600.){                    // windows and lamps of the village
    float k=floor(id*.5), e=mod(id,2.)*2.-1.; vec2 x; vec4 w; s=0.; c=vec3(1.,.5+.15*r.x,.17);
    if(k<784.){
      if(!house(floor(VIL.xz/1.9)+vec2(mod(k,28.),floor(k/28.))-14.,x,w)||fract(w.w*7.)<.3) return;
      x+=rot(turn(w))*(r.z>.5?vec2(e*.46,.7*r.x-.35):vec2(.5*r.x-.25,e*.6)); s=.07; c*=20.;
    } else {
      k-=783.; if(k>9.) return;
      x=vec2(1.3*sin(k*.408)+mod(k,2.)*1.2-.6,k*2.4)+VIL.xz; s=e>0.?.08:.5; c*=e>0.?25.:.35;
    }
    p=vec3(x.x,max(hgt(x,-99.,0.),0.)+(s==.07?.2+.3*r.y:.5),x.y);
    if(s<.1){ float z=max(length(p-CAM)*.0021,s); c*=mix(vec3(1),vec3(.24,.19,.13),sat(z*12.-.84)); s=z; }   // a spark from afar
    if(length(GR)>.5) s=0.;
    return;
  }
  // ice dust drifting past the camera
  p=r*18.+vec3(sin(TIME*.5+id),-TIME*(.5+r.x*.4),cos(TIME*.4+id*1.7))*vec3(.4,1,.4);
  p=CAM+mod(p-CAM,18.)-9.;
  s=.003+.006*r.z*r.z; c=vec3(.6,.7,.8)*(.4+.8*pow(.5+.5*sin(TIME*5.+id*3.),4.));
}
