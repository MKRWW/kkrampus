// the finale: a fir made of sparks on a frozen mountain lake
//@shared
// (a packed section must not begin with a preprocessor line)
vec3 hue(float x){ vec3 c=.5+.5*cos(6.2832*(x+vec3(0,.33,.67))); return c*c+.02; }
#define B (BEAT-384.)
#define H 22.
float E(float a,float b){ return smoothstep(a,b,B); }
// gold, magenta, cyan, green
vec3 party(float x){
  x=mod(x,4.);
  return x<1.?mix(vec3(1,.5,.08),vec3(1,.06,.35),x):x<2.?mix(vec3(1,.06,.35),vec3(.05,.55,1),x-1.):x<3.?mix(vec3(.05,.55,1),vec3(.05,.9,.35),x-2.):mix(vec3(.05,.9,.35),vec3(1,.5,.08),x-3.);
}
// colour script by height: gold, then red and green, then everything
vec3 tint(float h){
  vec3 g=mix(vec3(1,.5,.13),vec3(1,.8,.5),.5+.5*sin(h*9.-B*1.57));
  vec3 r=mix(vec3(1,.06,.03),vec3(.08,.8,.16),smoothstep(-.3,.3,sin(h*12.6-floor(B)*1.57)));
  return mix(mix(g,r,E(7.8,8.1)*.85),mix(party(h*3.+B*.25),g*1.2,E(28.,30.)*.8),E(16.,16.2));
}
// snow blown over the ice, 0..1
float drift(vec2 p){ vec2 q=p-vec2(9,-23); return smoothstep(.62,.7,noise(p*.11)*.72+noise(p*.5+9.)*.3+noise(p*2.1)*.12+noise(p*7.)*.05-.2*exp(-dot(q,q)*.004)); }
// firework number k: centre, start beat
vec4 burst(float k){
  vec3 r=h31(k*3.7+5.);
  return k<.5?vec4(0,11,0,16):vec4((mod(k,2.)*2.-1.)*(7.+17.*r.x),13.+13.*r.y,14.*r.z-4.,16.25+.25*k);
}
//@end

int mat=0; vec3 loc=vec3(0); float pid=0.;
float ground(vec2 p){
  float r=length(p), n=noise(p*.07), h=smoothstep(48.,74.,r+n*16.-8.)*(2.+4.*n), m=smoothstep(85.,250.,r);
  if(m>0.){
    float a=1., s=0.; p=p*.013+3.; 
    for(int i=0;i<4;i++){ float v=1.-abs(2.*noise(p)-1.); s+=a*v*v; a*=.42; p=mat2(1.6,1.2,-1.2,1.6)*p+7.; }
    h+=m*s*64.;
  }
  return h;
}
float map(vec3 p){
  float r=length(p.xz), d=1e3;
  mat=0;
  if(r<9.){
    if(p.y>3.) return p.y-2.4;
    d=9.5-r;
    for(int i=0;i<2;i++){                    // two rings of presents
      float f=float(i), n=9.+6.*f, a=atan(p.z,p.x+1e-5)/6.2832*n+f*.5, k=floor(a);
      vec3 w=h32(vec2(k<0.?k+n:k,f*7.+3.)), s=vec3(.42+.42*w.x,.35+.7*w.y,.42+.42*w.z)*(1.-.12*f);
      vec3 q=p; q.xz=rot((k+.5-f*.5)/n*6.2832)*q.xz; q.x-=3.3+2.2*f+w.y*.5; q.y-=s.y; q.xz=rot(w.z*9.)*q.xz;
      float b=sdBox(q,s-.05)-.05, e=max(b-.03,min(abs(q.x),abs(q.z))-.1);
      vec3 u=q; u.y-=s.y+.2; u.xz=rot(.8)*u.xz; u.x=abs(u.x)-.23; u.xy=rot(.5)*u.xy;
      e=min(e,max(length(vec2(length(u.xy*vec2(1,1.5))-.2,u.z*.5))-.035,abs(u.z)-.09));
      if(b<d){ d=b; mat=1; loc=q/s; pid=w.x*7.+w.y*5.+f; }
      if(e<d){ d=e; mat=2; pid=w.x*7.+w.y*5.+f; }
    }
    return d;
  }
  if(r<47.) return min(r-8.,47.5-r);
  float g=ground(p.xz), y=p.y-g; d=y*mix(.7,.36,smoothstep(80.,120.,r));
  if(r<135.&&y<16.){                          // the forest on the shore
    vec2 c=floor(p.xz/7.); vec3 w=h32(c+40.); vec2 q=p.xz-(c+.5+(w.xy-.5)*.4)*7.;
    float l=length((c+.5)*7.), t=6.+9.*w.z*w.z, k=length(q);
    if(l>60.&&w.x+w.y>.55){
      if(k-(t-y)*.31>.9) k=(k-(t-y)*.31)*.8;
      else {
      float a=atan(q.y,q.x+1e-5), v=y*(.75+.3*w.x)+w.x*9.+.22*sin(a*5.+w.y*9.)+.12*sin(a*11.+y), s=fract(v);
      k=max((k-(t-y)*(.1+.2*(1.-s*s))*(.85+.3*fract(floor(v)*.618))-(noise(p*3.)-.5)*.5-(noise(p*1.2+w.x*50.)-.5)*.9+.1)*.55,y-t); }
      if(k<d){ d=k; mat=3; }
    } 
    d=min(d,max(1.2,d*.5));
  }
  return d;
}
// the light of the tree, the fireworks or the snowflake as four point lights
void lamp(int i,out vec3 p,out vec3 c){
  float f=float(i)/3., x=B-16.5-.25*float(i), k=floor(x*4.);
  p=vec3(0,H*(.08+.98*f),0);
  float up=E(f*5.-.5,f*5.+1.4), fw=E(16.,16.1)*(1.-E(19.6,20.)), sf=E(19.4,20.)*(1.-E(24.4,25.4));
  c=tint(f)*(i==3?1.5:1.)*(up+.12)*(.75+.5*KICK);
  c=mix(c,vec3(.45,.75,1.3)*(.8+.3*KICK),sf);
  if(fw>0.){
    float n=clamp(k+1.,0.,11.); vec4 b=burst(i==3?0.:n);
    p=mix(p,b.xyz,fw); c=mix(c,(hue(b.w*2.3)+.15)*3.*exp(-max(B-b.w,0.)*1.6)*step(b.w,B),fw);
  }
  c*=1.+E(28.,30.)*.6+E(30.,31.5);
}
vec3 aurora(vec3 r){
  vec3 c=vec3(0); float j=dith();
  for(int i=0;i<13;i++){
    float f=(float(i)+j)/13.; vec2 p=r.xz/(r.y+.12)*(1.+f*.55);
    float n=noise(p*.8+vec2(TIME*.05,3.))*2.+noise(p*2.3-TIME*.07)*.5, v=1.-abs(fract(n)*2.-1.);
    float w=noise(vec2(p.x*13.,p.y*13.+TIME)); v=pow(v,8.)*(.15+1.7*w*w)*exp(-f*2.5)*smoothstep(0.,.12,f);
    c+=v*mix(vec3(.05,.9,.45),mix(vec3(.5,.1,.9),hue(p.x*.2+B*.06),E(16.,20.)*.6),f*.9+.1*KICK);
  }
  return c*(.18+.07*BASS)*smoothstep(.02,.3,r.y)*(1.+E(24.,30.));
}
void main(){
  vec3 o=CAM, r=camRay(), col=vec3(0), T=vec3(1), L,C; float dist=FAR;
  vec3 lp[4], lc[4];
  for(int i=0;i<4;i++) lamp(i,lp[i],lc[i]);
  float j=dith();
  for(int b=0;b<2;b++){
    // march, the lake itself is a plane
    float t=.02, tp=r.y<-1e-4?-o.y/r.y:1e4, d=1.; bool hit=false;
    float tm=min(tp,420.);
    if(length((o+r*tp).xz)>47.5) tm=420.;
    for(int i=0;i<110;i++){
      vec3 q=o+r*t; d=map(q); float R0=length(q.xz);
      if(abs(d)<.0012*t+.001){ hit=true; break; }
      t+=d; if(t>tm||r.y>0.&&q.y>115.||b>0&&i>55) break;
      hit=i==109&&R0>60.&&d<.012*t;
    }
    bool ice=!hit&&tp<410.&&length((o+r*tp).xz)<48.5;
    if(ice){ t=tp; hit=true; }
    vec3 p=o+r*t, n=vec3(0,1,0), alb=vec3(.75,.82,.95), em=vec3(0); float gl=.0, sp=20., re=0., R=length(p.xz);
    vec3 sky=mix(vec3(.022,.05,.12),vec3(.004,.011,.04),sat(r.y*1.6));
    if(hit){
      int m=mat; vec3 l0=loc; float id=pid;
      if(!ice){
        n=vec3(0); float e=R>95.?1.3:.0015*t+.001;
        for(int i=min(int(TIME),0);i<4;i++){ vec3 k=.5773*(2.*vec3(((i+3)>>1)&1,(i>>1)&1,i&1)-1.); n+=k*map(p+k*e); }
        n=normalize(n+1e-6);
      }
      if(ice){
        float s=drift(p.xz), cr=0., gr=noise(p.xz*7.);
        for(int k=0;k<2;k++){                 // cracks at two depths
          float f=float(k); vec2 q=(p.xz+r.xz/max(-r.y,.12)*f*.35)*(.22+.25*f)+f*7.; q+=noise(q*3.)*.13;
          vec2 g=floor(q); float a=9., c2=9.;
          for(int i=0;i<9;i++){ vec2 u=g+vec2(i%3-1,i/3-1); u+=.15+.7*textureLod(tNoise,(u+.5)/256.,0.).xz-q; float z=dot(u,u); if(z<a){ c2=a; a=z; } else c2=min(c2,z); }
          cr+=(1.-smoothstep(0.,.008+.005*t*(.22+.25*f),sqrt(c2)-sqrt(a)))*(1.-.5*f)/(1.+t*.03);
        }
        vec2 q=p.xz*1.7; float h0=noise(q), hx=noise(q+vec2(.2,0)), hz=noise(q+vec2(0,.2));
        n=normalize(vec3((h0-hx),12.-9.*s,(h0-hz)));
        q=p.xz*vec2(1.6,2.3)+noise(p.xz*.5)*3.; h0=noise(q)+.5*gr;
        n=normalize(n+s*vec3(h0-noise(q+vec2(.3,0))-.5*noise(p.xz*7.+vec2(.4,0)),0,h0-noise(q+vec2(0,.3))-.5*noise(p.xz*7.+vec2(0,.4)))*.9*exp(-t*.02));
        alb=mix(vec3(.012,.035,.06)+cr*vec3(.25,.4,.5)+gr*.01,vec3(.7,.78,.92),s);
        re=(1.-s)*mix(.08,1.,pow(1.-sat(-r.y),4.)); gl=(1.-s)*.6; sp=90.; em+=tint(gr)*s*step(.985,h21(floor(p.xz*30.)))*.8*exp(-R*.05)*(.5+KICK)*exp(-t*.05);
        // rings running over the ice, one per beat
        for(int k=0;k<4;k++){
          float a=fract(B)+float(k), w=R-2.-a*13.; 
          em+=tint(a*.2)*exp(-a*.9)*(exp(-w*w*14.)*2.+exp(-abs(w-1.)*1.2)*step(w,1.)*.22)*(.25+cr*2.5+gr*.4)*step(float(k),B+1.);
        }
      } else if(m==0){
        float roc=(1.-smoothstep(.6,.75,n.y+.2*noise(p*.4)-.1))*smoothstep(80.,120.,R);
        vec3 q=p*(R>95.?.23:1.3);
        n=normalize(n+(R>95.?.9:.25)*(vec3(noise(q),noise(q+7.),noise(q+19.))+.6*vec3(noise(q*3.1),noise(q*3.1+7.),noise(q*3.1+19.))-.8));
        alb=mix(alb,vec3(.10,.10,.13),roc); gl=.05;
      } else if(m==3){
        alb=mix(vec3(.02,.05,.035),alb,smoothstep(.0,.5,n.y+.4*noise(p*2.)-.2));
      } else {
        float k=floor(fract(id*3.3)*4.), u=fract(id*1.7);
        vec3 a=k<1.?vec3(.55,.02,.02):k<2.?vec3(.02,.22,.07):k<3.?vec3(.65,.6,.5):vec3(.03,.06,.28), g=vec3(.8,.5,.13);
        vec2 q=abs(n.y)>.6?l0.xz:abs(n.x)>.6?l0.yz:l0.xy;
        float s=u<.35?step(.5,fract((q.x+q.y)*2.5)):u<.7?step(length(fract(q*2.5)-.5),.22):step(.93,noise(q*9.)+.1);
        alb=m==2?(k==0.||k==3.?g:k==2.?vec3(.6,.02,.03):vec3(.8,.75,.65)):mix(a,k==2.?vec3(.6,.03,.03):g*.8,s*.8);
        gl=m==2?.7:.35; sp=40.; re=.0;
        alb=mix(alb,vec3(.8,.86,.95),smoothstep(.55,.9,n.y)*smoothstep(.45,.65,noise(p*3.+id)));
      }
      // light of the tree
      float sh=1., ao=ice?sat(.35+.65*smoothstep(0.,.5,map(p+vec3(0,.5,0)))):sat(.4+.6*map(p+n*.6)/.6);
      vec3 lv=vec3(0,m==0&&!ice||m==3?14.:9.,0)-p; float ln=length(lv), st=.08+.02*t; lv/=ln;
      if(R<14.||!ice) for(int i=0;i<12;i++){ d=map(p+n*.03+lv*st); sh=min(sh,.5+6.*d/st); st+=clamp(d,.1,3.); if(sh<.0||st>min(ln,18.)) break; }
      sh=sat(sh); sh=sh*sh*(3.-2.*sh);
      vec3 dif=vec3(.02,.05,.10)*(.6+.4*n.y)+vec3(.0,.05,.03)*sat(n.y)+vec3(.2,.34,.6)*(1.+smoothstep(90.,130.,R)*1.5)*sat(dot(n,normalize(vec3(-.75,.3,.1)))), spe=vec3(0);
      dif+=tint(.1)*E(0.,2.)*(1.-E(16.,16.3)+E(24.5,25.5))*(.5+.4*KICK)*exp(-R*R*.008)*(.7-.3*n.y);
      for(int i=0;i<4;i++){
        L=lp[i]-p; C=lc[i]; d=dot(L,L); L/=sqrt(d);
        C*=75./(d+45.+R*2.);
        dif+=C*(.15+.85*sh)*sat(dot(n,L)*.85+.15);
        spe+=C*sh*pow(sat(dot(n,normalize(L-r))),sp)*sp*.05;
      }
      vec3 x=(alb*dif*ao+spe*gl)+em;
      float fo=1.-exp(-t*.0025-max(120.-p.y*2.,0.)*max(t-60.,0.)*3e-5);
      col+=T*mix(x,sky+vec3(.01,.02,.045),fo);
      if(b==0) dist=t;
    } else {
      vec3 g=r*85.; float s=h32(floor(g).xy+floor(g).z*vec2(37.3,17.7)).x; g=fract(g)-.5;
      sky+=step(.93,s)*exp(-dot(g,g)*50.)*vec3(.7,.8,1)*1.5*fract(s*913.)*(.6+.4*sin(TIME*6.+s*4e3));
      col+=T*(sky+aurora(r)); t=420.;
    }
    // air glowing around the lamps, integrated in closed form
    for(int i=0;i<4;i++){
      L=lp[i]-o; C=lc[i]; d=dot(L,r); float k=sqrt(max(dot(L,L)-d*d,0.)+1.5);
      vec3 q=o+r*sat(d/t)*t;
      col+=T*C*(atan((t-d)/k)+atan(d/k))/k*.05*(.6+.8*noise(q*.35+vec3(0,-TIME*.5,TIME*.3)));
    }
    if(b==0) for(int i=0;i<7;i++){            // mist creeping over the ice
      float a=min(t,60.)*(float(i)+j)/7.; vec3 q=o+r*a; float R=length(q.xz);
      float e=exp(-max(q.y,0.)*1.1)*sat(noise(q*vec3(.28,.6,.28)+vec3(TIME*.35,0,TIME*.2))*2.-.75)*min(t,60.)/7.;
      col+=e*(tint(.1)*.09*exp(-R*.07)*(.6+.6*KICK)*E(0.,2.)+vec3(.001,.003,.006));
    }
    if(re<.01) break;
    T*=re*vec3(.8,.92,1.); o=p+n*.01; r=reflect(r,normalize(n+vec3(j-.5,0,fract(j*7.)-.5)*.03)); r.y=abs(r.y)+1e-3;
  }
  // star: streaks through the lens
  vec3 s=vec3(0,H+.9,0)-CAM; float z=dot(s,CF);
  if(z>.5){
    vec2 q=(2.*gl_FragCoord.xy-RES)/RES.y-vec2(dot(s,CR),dot(s,CU))*FOC/z; q*=z/FOC*.1;
    float a=E(5.8,6.1)*(1.-E(16.,16.3))+E(25.,25.6), w=1.+2.*exp(-max(B-6.,0.)*1.5)*step(6.,B)+KICK*.4+E(29.5,32.)*14.;
    q=abs(q/w); float l=length(q);
    a*=.02/(l+.02)*exp(-l*2.)*(.012/(q.y+.012)+.012/(q.x+.012)+.4*.012/(abs(q.x-q.y)+.012));
    col+=a*vec3(1.,.8,.5)*(1.+w*.3);
  }
  if(B>16.) col*=1.+7.*exp((16.-B)*5.);
  col=mix(col*(1.+E(28.,31.)),mix(vec3(6,3.6,1.6),vec3(7),E(31.2,31.9)),E(30.6,31.9)*E(30.6,31.9));
  O=vec4(max(col,0.),dist);
}
//@particles
#define M 280000.
vec3 hs(float i,uint k){
  uvec3 v=uvec3(uint(i),k,k*7u+3u)*1664525u+1013904223u;
  v.x+=v.y*v.z; v.y+=v.z*v.x; v.z+=v.x*v.y; v^=v>>16u; v.x+=v.y*v.z; v.y+=v.z*v.x; v.z+=v.x*v.y;
  return vec3(v>>8u)/16777216.;
}
vec3 ball(vec2 r){ float z=r.x*2.-1., a=r.y*6.2832; return vec3(vec2(cos(a),sin(a))*sqrt(max(1.-z*z,0.)),z).xzy; }
float prof(float h){ return 8.*pow(max(1.-h,0.),1.1)+.12; }
void particle(float id,out vec3 p,out float s,out vec3 c){
  float mir=step(M,id); if(mir>.5) id=(id-M)*2.;
  vec3 r=hs(id,1u), q=hs(id,2u), g=hs(id,3u)-.5;
  float w0=.55, k=mod(id,200.), h=1.-sqrt(1.-r.x*.995), a,R,y, br=1., tw=.5+.5*sin(TIME*(5.+9.*q.x)+q.y*40.);
  float wr=E(7.8,8.1)*(1.-E(16.,16.2))*.92, pt=E(16.,16.2)*(1.-E(28.,30.)*.8);
  s=.022; c=tint(h);
  if(k>=190.){                                // loose sparks around the camera
    p=r*30.+vec3(sin(TIME*.7+q.x*9.),TIME*(.5+q.x)-E(16.,24.)*6.,cos(TIME*.6+q.y*9.));
    p=CAM+mod(p-CAM,30.)-15.; s=.01+.035*q.z*q.z; c=mix(vec3(1,.6,.25),tint(q.x),E(8.,9.))*(.3+tw)*1.6;
    if(mir>.5||p.y<.05) s=0.;
    return;
  }
  if(k<92.){                                  // garlands: three outer strands, two inner ones running backwards
    float n=floor(r.y*7.); bool o=n<5.; n=o?mod(n,3.):n;
    a=o?h*37.7+n*2.0944:-h*50.+n*PI; w0=o?.55:-.8;
    R=prof(h)*(o?1.:.55); y=h*H;
    float w=q.x*q.x*q.x;
    y-=w*(1.6-h); a+=g.x*.03; R+=(g.y+g.z)*.12*(1.+w*3.)-w*.5;
    br=(o?1.:.6)*(1.-.85*sqrt(w))*(.45+1.1*pow(.501+.5*sin(h*40.-TIME*7.9+n),4.));
    c=mix(mix(c,n==1.?vec3(1,.6,.2):vec3(1,.05,.02),wr),vec3(1,.8,.5),.05*(1.-w));
  } else if(k<168.){                          // boughs with needles
    float n=floor(h*26.), t=sqrt(r.z), m=16.-floor(n*.3); h=(n+.5)/26.; 
    a=(floor(r.y*m)+fract(n*.618))/m*6.2832; w0=.12; R=prof(h)*1.1;
    float l=(q.x-.5)*(1.15-t)*1.1; y=h*H-t*t*R*.28+.1*R*t+g.y*.08-abs(l)*.12; R*=t; R+=abs(l)*.8; a+=l/max(R,.3);
    br=.55*(.3+t)*(.5+tw); s=.02; c=mix(mix(c,vec3(.2,.6,.25),.3*(1.-E(16.,16.2))),mix(vec3(.02,.5,.12),vec3(.25,.7,.1),t),wr); 
  } else if(k<170.){                          // lamps
    float n=floor(h*26.), m=16.-floor(n*.3); h=(n+.5)/26.;
    a=(floor(r.y*m)+fract(n*.618))/m*6.2832; w0=.12; R=prof(h)*1.12; y=h*H-R*.2;
    float z=floor(h31(floor(r.y*m)+n*31.).x*4.);
    c=mix(z<2.?vec3(1,.45,.1):vec3(1,.75,.4),z<1.?vec3(1,.04,.02):z<2.?vec3(.05,1,.15):z<3.?vec3(1,.6,.1):vec3(.1,.25,1),E(7.8,8.1));
    s=.05+.1*q.y; br=.5*(.4+1.6*pow(.501+.5*cos((B+z*.5)*PI),2.)+KICK*.5+SNARE);
  } else if(k<182.){                          // the core
    h=fract(r.x+TIME*.11); a=h*60.*(r.y<.5?1.:-1.); w0=2.; R=(.25+.35*(1.-h))*(.2+q.x); y=h*(H+.6); br=.4*smoothstep(2.,9.,length(CAM-vec3(0,y,0)));
    c=mix(c,vec3(1,.85,.6),.4);
  } else {                                    // the star
    h=1.; a=floor(r.x*5.)*1.25664+.5*PI; float t=pow(r.y,1.4), w=(r.z-.5)*(1.-t)*1.1;
    vec2 u=vec2(cos(a),sin(a))*t*1.9+vec2(-sin(a),cos(a))*w;
    y=H+.9+u.y; a=q.y<.6?0.:1.5708; R=u.x; w0=.7;  br=.9+.5*LEAD; c=vec3(1,.7,.3); s=.024+.05*step(.97,q.x);
  }
  // sparks spiral in, one storey per eighth note
  float ta=k>=182.?6.:.4+floor(h*10.5)*.5+q.y*.35, w=max(ta-B,0.), x=sat(1.-w/2.8), e=x*x*x*(x*(x*6.-15.)+10.);
  float o=1.-e;
  // from the arms of a whirlwind
  float z0=q.z*q.z, as=floor(r.z*5.)*1.2566+z0*5.+g.x*g.x*g.x*4.+w*.45;
  a=as+mod(a-as,6.2832)*e+TIME*w0*mix(1.,e,step(B,12.)); R=mix(5.+36.*z0+w+g.y*3.,R,e); y=mix(.5+27.*q.z+g.z*5.,y,e);
  c=mix(c,mix(vec3(1,.22,.03),vec3(1,.6,.2),q.x),smoothstep(0.,.3,o)*(1.-e*.3));
  br=mix(br,.5+tw,smoothstep(0.,.5,o))*(1.+3.*exp(-max(B-ta,0.)*4.)*step(ta,B));
  // back into the star at the very end
  x=sat((B-29.2-(1.-h)*.9)/1.3); x*=x; a+=x*5.; R*=(1.-x)*(1.+x*1.5); y=mix(y,H+.9,x);
  p=vec3(cos(a)*R,y,sin(a)*R);
  float o1=k<168.?1.:.3;
  if(k<170.){                                 // broad bands of colour wind around it, the far side is dimmer
    c=mix(c,party(a*.6366+h*7.-B*.5),pt*o1);
    vec2 v=CAM.xz-p.xz; br*=mix(1.,.3+.9*smoothstep(-.5,.5,dot(p.xz,v)/(length(p.xz)*length(v)+.01)),smoothstep(9.,13.,length(CAM.xz))*e);
  }
  // fireworks
  if(B>16.&&B<20.3){
    float n=q.y<.42?0.:1.+floor(q.x*11.), m=n<.5?700.:150.; vec4 b=burst(n);
    float v=floor(r.z*m), u=max(B-b.w-g.x*g.x*1.6,0.); vec3 z=hs(v+n*999.,9u), f=ball(z.xy), t;
    float rk=sat((B-16.)/max(b.w-16.,.01));
    vec3 P=n<.5?p*exp(-u*7.):p*exp(-(B-16.)*9.)+b.xyz*(1.-pow(1.-sat(rk-q.z*q.z*.35),2.))+g*.5*(1.-q.z)*exp(-u*8.);
    if(n<.5){ P.y+=11.*(1.-exp(-u*7.)); v=16.+12.*z.z; if(v>24.) f=normalize(f*vec3(1,.12,1)); } else v=9.+7.*fract(n*.37)+z.z*1.5;
    P+=f*v*(1.-exp(-u*2.1)); P.y-=u*u*.55; P.y=abs(P.y);
    c=n<.5?mix(vec3(1,.75,.4),hue(z.z*3.),sat(u*1.5)):mix(hue(b.w*2.3),vec3(1,.9,.8),step(.75,z.z)*.7);
    br=B<b.w?.5*(1.-q.z):5.*exp(-u*.7)*(.35+tw)*(1.-3.*g.x*g.x)+2.*exp(-u*6.); s=.03;
    p=P;
  }
  // giant snowflake
  e=E(18.7,20.05)*(1.-smoothstep(0.,1.,sat((B-24.-h*.7)/1.)));
  if(e>0.){
    float t=r.x, l=0., n=floor(r.y*6.);
    if(q.x>.3){ t=(floor(q.y*8.)+1.)/9.; l=min(t*.55,(1.-t)*.75+.07)*r.z*(.6+.4*mod(floor(q.y*8.),2.)); if(q.x>.72){ float z=floor(r.z*4.+1.)/5.; l*=z/max(r.z,.01); t+=q.z*.09; } t+=l*.5; l*=.866; }
    else if(q.x<.06){ l=(r.x-.5)*.3; t=.26; }
    vec2 u=vec2(t,q.z*2.-1.>0.?l:-l)*11.5+g.xy*.12; u=rot(n*PI/3.+TIME*.25)*u;
    float ya=sin(TIME*.9)*.3; vec3 f=vec3(u.x*cos(ya),12.2+u.y,u.x*sin(ya)+g.z*.5);
    // spin into place
    x=1.-e; f.y-=12.2; f.xy=rot(x*3.)*f.xy*(1.+x*x*1.5); f.y=abs(f.y+12.2); p=mix(p,f,smoothstep(0.,.55,e));
    c=mix(c,mix(vec3(.5,.8,1.2),hue(t*1.2-B*.25),.55),e); br=mix(br,(.7+tw*.5)*(1.+2.*exp(-max(B-20.,0.)*2.)+KICK*.5),e)*(1.-2.6*e*(1.-e)); s=mix(s,.024,e);
  }
  c*=br*(3.+2.*KICK)*(1.-.2*E(7.8,8.)*(1.-E(15.9,16.)))*(1.+E(28.,30.)*.7);
  if(mir>.5){                                 // image in the ice, drawn where the ray meets the surface
    if(CAM.y<.05||p.y<.02) { s=0.; return; }
    p.xz+=g.xz*.012*p.y; p.y=-p.y;
    vec3 v=p-CAM; float t=CAM.y/(CAM.y-p.y), l=-v.y/max(length(v),.01);
    p=CAM+v*t; p.y=.03; s*=t; c*=1.5*(1.-drift(p.xz)*.9)*mix(.12,1.,pow(1.-sat(l),3.))*step(length(p.xz),48.);
  }
}
