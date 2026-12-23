// ice: crystal cave under a glacier. Crystals are ray traced analytically (exact facets, real refraction),
// the cave around them is a cheap distance field, something walks behind the frozen wall.
// PA = x position of the thing behind the wall, PB = how close it is to the ice
//@shared
const vec3 HOLE=vec3(1.2,12,-4.5);            // opening in the ceiling
float shaft(vec3 p){                          // light falling through the opening
  float h=max(HOLE.y-p.y,0.);
  vec2 q=(p.xz-HOLE.xz+vec2(.25,-.1)*h)/(1.5+.13*h);
  float l=length(q); if(l>1.15) return 0.;
  float a=noise(vec3(q*2.6,TIME*.12)), b=noise(vec3(q*8.+9.,TIME*.2));
  return smoothstep(1.15,.35,l)*(.03+5.*a*a*a*a+2.*a*a*a*b);
}
//@end
#define ZERO min(int(TIME),0)
const vec3 TURQ=vec3(.10,.62,.78), DEEP=vec3(.03,.06,.21);
const vec4 K[9]=vec4[9](                      // crystal clusters: base, size (negative: hangs from the ceiling)
  vec4(-1.9,-.3,-3.6,8.2),vec4(-6.6,-.2,-3.,4.6),vec4(6.3,-.2,-3.2,5.6),
  vec4(-4.6,-.1,2.6,2.6),vec4(2.3,-.03,3.4,.7),vec4(3.6,-.1,-7.4,2.),
  vec4(-4.4,9.4,-3.,-3.8),vec4(5.4,8.6,-4.4,-3.2),vec4(-1.7,-.03,3.9,.5));

float gH=0.;                                     // relief of the last cave() call: 0 hollow, 1 ridge
// empty space is positive
float cave(vec3 p){
  vec3 q=p-vec3(0,2.8,1); q/=vec3(9.5,7.2,14);
  float d=(1.-length(q))*7.2, h=max(p.y-2.,0.);
  float c=1.6+.06*h*h*.5-length(p.xz-HOLE.xz);
  d=smax(d,c,1.6);
  d=smin(d,p.z+9.6,2.);
  if(d>2.3) return d-1.75;                    // far from the walls: skip the relief
  // frozen waterfalls: vertical tubes on the lower walls, scallops above
  float w=noise(p*.35)*2.5, up=smoothstep(3.5,7.,p.y);
  vec3 s=p*.62+sin(p.yzx*.5+1.)*.9;
  float a=dot(1.-abs(sin(s)),vec3(.4)), b=dot(1.-abs(sin(s.zxy*2.3+2.)),vec3(.12));
  vec2 f=vec2(p.x-p.z*.8,p.x*.7+p.z)+w;
  float g=abs(sin(f.x*1.5))*.3+abs(sin(f.y*2.9+w))*.13;
  gH=mix(1.-g*2.3,(a+b)*1.1,up);
  return d-mix(.55-g*1.2,a+b,up)*1.1-noise(p*3.)*.04;
}

// silhouette behind the wall, seen from the front, eyes at (.3,0)
float beast(vec2 p){
  p.y-=.05*sin(TIME*2.1);
  float x=abs(p.x);
  vec2 q=vec2(x,p.y);
  float d=length(q*vec2(1.2,.85)+vec2(0,.05))-.62;                 // skull
  d=smin(d,length(q*vec2(1.5,.7)-vec2(0,-.75))-.4,.35);            // muzzle, beard
  d=smin(d,sdCaps(vec3(q,0),vec3(.5,.1,0),vec3(1.25,-.2,0),.1),.15); // ears
  // horns: out, up and back in, thinner towards the tip
  vec2 c=q-vec2(.35,1.75); float an=atan(c.x,-c.y), r=length(c*vec2(.95,.75));
  d=smin(d,abs(r-1.05)*.9-.3*sat(1.06-an/2.75)+step(2.9,an),.1);
  d=smin(d,length((q-vec2(0,-3.4))*vec2(.5,.72))-1.55,.6);         // shoulders
  return d-.10*noise(p*9.)-.08*noise(p*4.);
}
float SB;                                     // beats since the scene started
float jag(float x){ float i=floor(x); return mix(h11(i),h11(i+1.),x-i)-.5; }
// fissures around the impact, x = brightness, yz = refraction offset of the shards
vec3 crack(vec2 p){
  float g=0., R=(1.-exp(-6.*max(SB-29.,0.)))*2.+(1.-exp(-7.*max(SB-30.,0.)))*3.5+(1.-exp(-7.*max(SB-31.,0.)))*14.;
  vec2 o=vec2(0);
  if(R<=0.) return vec3(0);
  float r=length(p), a=atan(p.y,p.x)/6.2832+.5;
  for(int i=0;i<2;i++){
    float n=i==0?7.:16., k=min(r,1.)/max(r*.7,1.), u=a*n+(jag(r*1.1+float(i)*50.)*.9+jag(r*4.+99.)*.14)*k*n*.12+.3*float(i), f=fract(u);
    float c=mod(floor(u+.5),n), L=R*(.35+.65*h11(c*3.1+float(i)*31.)), S=mod(floor(u),n);
    float e=min(f,1.-f)*6.2832*r/n, w=(.005+.024*sat((L-r)*.3))*(.4+1.2*noise(p*2.7));
    float m=smoothstep(L,L-.4,r)*(i==0?1.:smoothstep(.9,1.5,r)*.6);
    g+=m*(smoothstep(w,0.,e)*1.3+.35*exp(-f*6.2832*r/n*5.)*noise(p*5.));   // the fissure and its plane going into the depth
    float q=r*1.3+h11(S*7.+float(i))*1.7+f*(h11(S*5.)-.5)*.9;                // chords between the rays
    g+=smoothstep(.03,0.,abs(fract(q)-.5)/1.3)*step(.45,h11(floor(q)+S*13.))*smoothstep(R*.5,R*.5-.4,r)*.55;
    o+=(h32(vec2(S+floor(q-.5)*20.,i)).xy-.5)*smoothstep(R*.8,R*.8-1.,r)*.32;
  }
  return vec3(g,o);
}
// what shines through the back wall
vec3 behind(vec3 p,vec3 d,vec3 n){
  vec3 k=crack(p.xy-vec2(.95,3.1));
  vec2 q=p.xy+d.xy/max(-d.z,.25)*mix(2.6,.9,PB)+(vec2(noise(p*1.3),noise(p*1.3+40.))-.5)*.6+n.xy*.35+k.yz;
  vec2 b=(q-vec2(PA,4.8))/mix(1.25,1.5,PB);
  float bl=mix(.45,.2,PB), s=beast(b);
  float l=exp(-dot(q-vec2(.3,4.4),q-vec2(.3,4.4))*.065)*(.65+.7*noise(vec3(q*.7,TIME*.2)));
  vec3 c=vec3(.10,.55,.72)*l*(2.1+PAD*.5)*mix(.035,1.,smoothstep(-bl*.5,bl,s));
  float e=smoothstep(25.6,27.2,SB); b.x=abs(b.x)-.3; b.y-=.05*sin(TIME*2.1)+b.x*.35;
  float m=length(b*vec2(1.,1.5));
  c+=e*(1.+.4*KICK)*(vec3(9,.7,.15)*exp(-m*m*70.)+vec3(1.2,.03,.01)*exp(-m*3.2));
  return c+k.x*(vec3(.55,.9,1.)*1.5+e*vec3(1.6,.1,.03)*exp(-m*1.1));
}
float caus(vec2 p){
  vec2 q=p; float c=0.;
  for(int i=0;i<4;i++){ float t=TIME*.35*(1.-.3*float(i)); q=p+vec2(cos(t-q.x)+sin(t+q.y),sin(t-q.y)+cos(t+q.x)); c+=1./length(vec2(p.x/(sin(q.x+t)*180.),p.y/(cos(q.y+t)*180.))+1e-4); }
  return pow(sat(c*.0018),1.6);
}
vec3 env(vec3 p,vec3 d){
  vec3 l=normalize(HOLE-p); float a=max(dot(d,l),0.), n=noise(d*5.+p*.2);
  return mix(DEEP*.3,TURQ*1.1,sat(d.y*.6+.4)*smoothstep(.35,.75,n))+vec3(.4,.8,1.)*(.3+n)*(pow(a,24.)*2.+pow(a,300.)*10.+
    pow(max(dot(normalize(d.xz+1e-4),normalize(vec2(-.8,-3.8)-p.xz)),0.),90.)*2.5*sat(1.2-abs(d.y)));
}
// interior of the glacier: layers of fissures and bubbles under the surface. h = relief
vec3 wall(vec3 p,vec3 n,vec3 d,float ao,float h){
  vec3 l=HOLE-p; float dl=length(l); l/=dl;
  vec3 r=refract(d,n,.76), q=p, c=vec3(0), T=vec3(1);
  // daylight that leaks through the glacier: hollows are thin, ridges are thick
  float hol=1.-sat(h), leak=(exp(-dl*.3)*3.2+.035+PAD*.03)*(.12+1.6*hol*hol)*(.5+noise(p*.45+3.));
  leak+=max(p.y-8.8,0.)*.8;
  for(int i=0;i<4;i++){
    q+=r*(.10+.16*float(i));
    float a=noise(q*1.1+5.), b=1.-abs(2.*noise(q*vec3(1.6,.9,1.6)+a*2.)-1.), k=noise(q*11.);
    float f=pow(b,22.)*k*.8+smoothstep(.85,.95,k)*.4;
    c+=T*f*vec3(.35,.75,.9)*leak;
    T*=vec3(.42,.72,.80);
  }
  c+=mix(DEEP,TURQ,sat(leak*1.2))*leak*1.1;
  // direct light near the opening, bounce from the bright spot on the floor
  vec3 g=vec3(.3,.2,-4)-p; float gl=length(g), gl2=2.5/(1.+gl*gl*.05); g/=gl;
  c+=vec3(.55,.85,1.)*max(dot(n,l),0.)*exp(-max(dl-3.,0.)*.55)*.8;
  c+=vec3(.07,.24,.33)*(max(dot(n,g),0.)*(1.8+.5*noise(p*3.)))/(1.+gl*gl*.09);
  float fz=noise(p*9.)*noise(p*31.);
  c*=.75+1.*fz;
  c+=vec3(.12,.36,.46)*smoothstep(.55,1.1,h)*(.15+fz)*(.3+gl2);
  c*=.12+.88*ao*ao;
  if(p.z<-6.) c=c*.5+behind(p,r,n)*smoothstep(6.5,3.5,abs(p.x-.2))*smoothstep(-6.8,-8.5,p.z)*(.35+.65*ao);
  float fr=.04+.96*pow(sat(1.+dot(d,n)),5.);
  n=normalize(n+(vec3(noise(p*7.),noise(p*7.+31.),noise(p*7.+67.))-.5)*.16);
  vec3 rf=reflect(d,n);
  return c+env(p,rf)*fr*(.2+.8*ao)+TURQ*pow(max(dot(rf,g),0.),24.)*.8/(1.+gl*gl*.05)*ao;
}
float cells(vec2 p){                          // distance to the border between voronoi cells, roughly
  vec2 g=floor(p), f=p-g; float a=9., b=9.;
  for(int i=0;i<9;i++){
    vec2 o=vec2(i%3-1,i/3-1); float d=length(o+textureLod(tNoise,(g+o+.5)/256.,0.).xw*.9-f);
    if(d<a){ b=a; a=d; } else b=min(b,d);
  }
  return b-a;
}
void main(){
  SB=SCT*2.5;
  vec3 o=CAM, d=camRay(), T=vec3(1), C=vec3(0);
  float z=FAR; int in_=-1;
  for(int b=ZERO;b<6;b++){
    float t=50., e=1.; int id=-1; vec3 n=vec3(0,1,0), ax=n;
    if(d.y<0.&&o.y>0.){ t=min(t,-o.y/d.y); id=-2; }
    // crystals: slabs of a hexagonal prism plus six tilted planes for the tip
    for(int k=in_<0?0:in_;k<(in_<0?81:in_+1);k++){
      vec4 c=K[k/9]; int j=k%9; float s=abs(c.w), sg=sign(c.w);
      vec3 ro=o-c.xyz;
      if(j==0&&in_<0){
        vec3 m=ro-vec3(0,c.w*.45,0); float B=dot(m,d), D=B*B-dot(m,m)+s*s*.42;
        if(D<0.||sqrt(D)-B<0.||-B-sqrt(D)>t){ k+=8; continue; }
      }
      vec3 h=h31(float(k)*3.7+2.);
      float an=float(j)*2.4+h.x, tl=j==0?.12:.25+.75*h.y, H=s*(j==0?1.:.3+.55*h.z), R=s*(j==0?.12:.035+.06*h.x);
      vec3 a=normalize(vec3(cos(an)*tl,1,sin(an)*tl)), u=normalize(cross(a,vec3(.1,.2,1))), v=cross(a,u);
      a.y*=sg; u.y*=sg; v.y*=sg;
      vec3 cr=cross(d,a*vec3(1,sg,1)); if(in_<0&&abs(dot(ro,cr))>R*1.35*length(cr)) continue;
      vec3 lo=vec3(dot(ro,u),dot(ro,a),dot(ro,v)), ld=vec3(dot(d,u),dot(d,a),dot(d,v)), nn=vec3(0), nf=nn;
      float tn=-99., t2=-99., dn=0., d2=0., tf=99., f2=99., df=0., g2=0.;
      for(int i=0;i<9;i++){
        float w=float(i)*1.0472, rr=R*(.8+.4*fract(h.y*float(i%3*7+3)));
        vec3 q=vec3(cos(w),0,sin(w));
        if(i>2) q=normalize(vec3(q.x,.55+.5*fract(h.z*float(i*5)),q.z));
        float den=dot(q,ld), x=dot(q,lo); if(abs(den)<1e-5) den=1e-5;
        float p0=-99.,p1=99.;
        if(i<3){ float m=1./den; p0=-x*m-rr*abs(m); p1=-x*m+rr*abs(m); }
        else { float m=(H*q.y-x)/den; if(den<0.) p0=m; else p1=m; }
        if(p0>tn){ t2=tn; d2=dn; tn=p0; dn=den; nn=-sign(den)*q; } else if(p0>t2){ t2=p0; d2=den; }
        if(p1<tf){ f2=tf; g2=df; tf=p1; df=den; nf=sign(den)*q; } else if(p1<f2){ f2=p1; g2=den; }
      }
      if(tn<tf){
        if(in_<0){
          if(tn>0.&&tn<t){ t=tn; id=k; n=nn.x*u+nn.y*a+nn.z*v; ax=a; e=min((tn-t2)*abs(d2),(tf-tn)*abs(df))/s; }
        } else if(tf<t){ t=max(tf,0.); id=k; n=nf.x*u+nf.y*a+nf.z*v; ax=a; e=(f2-tf)*abs(g2)/s; }
      }
    }
    if(in_<0){
      float s=0., q=0.;
      for(int i=0;i<(b==0?64:32);i++){ q=cave(o+d*s); if(q<(b==0?.001:.006)*s+.003||s>t) break; s+=q*.75; }
      s+=q*.75;
      if(s<t){ t=s; id=-1; }
    }
    vec3 p=o+d*t;
    if(b==0) z=t;
    if(in_<0){
      // cold haze and the light shafts
      int N=b==0?14:4; float st=min(t,26.)/float(N), j=dith(); vec3 f=vec3(0);
      for(int i=0;i<N;i++){
        vec3 q=o+d*st*(float(i)+j);
        f+=vec3(.36,.8,1.)*shaft(q)*(SHOTI<1.?.3:.14)*(.3+.08*q.y)+vec3(.007,.018,.055)*.15*(.5+noise(q*.5+vec3(0,0,TIME*.1)));
      }
      C+=T*f*st; T*=exp(-t*vec3(.035,.022,.018));
    }
    if(id==-1){                               // wall or sky
      if(in_>=0){ C+=T*env(p,d); break; }        // numerical leak, should not happen
      if(p.y>11.5){ C+=T*vec3(.7,1.7,2.4)*(.25+2.2*pow(fbm(d.xz*5.+TIME*.03),2.)); break; }
      vec3 w=vec3(0); float a=0., gh=gH;
      for(int i=ZERO;i<4;i++){ vec3 q=.5773*(2.*vec3((i+3>>1)&1,i>>1&1,i&1)-1.); w+=q*cave(p+q*(.03+.004*t)); }
      w=normalize(w+1e-6);
      for(int i=ZERO+1;i<4;i++){ float q=.35*float(i); a+=sat(cave(p+w*q)/q); }
      C+=T*wall(p,w,d,a/3.,gh); break;
    }
    if(id==-2){                               // black ice
      vec2 g=p.xz; float r0=length(g-K[0].xz), sh=shaft(p);
      float fz=fbm(g*.8)-.4*exp(-dot(g-vec2(1.8,3.1),g-vec2(1.8,3.1))*.25), cs=caus(g*1.3)*exp(-r0*r0*.05), fr=smoothstep(.56,.74,fz+.35*exp(-r0*.6)+.25*smoothstep(5.,8.,length(g-vec2(0,-1)))-.05);
      vec3 r=refract(d,vec3(0,1,0),.76), c=vec3(0), A=vec3(1);
      for(int i=0;i<(z>9.||b>0?2:4);i++){
        // fissures are sheets that go down into the ice, bubbles are stacked discs
        vec2 h=r.xz/-r.y, q=g+h*(i==0?0.:.22*(float(i)-dith()));
        float w=noise(q*.9+3.), k=cells(q*.55+.06*noise(q*3.)), x=i==0?smoothstep(.02*w+.002,0.,k)*2.*w*w*(.5+noise(q*9.)):.5*smoothstep(.12*w,.0,k)*noise(q*5.);
        q=(g+h*(.03+.09*float(i)))*3.; vec2 bc=floor(q), bf=q-bc-.5; vec3 bh=h32(bc);
        float br=.44*bh.x*bh.x*smoothstep(.42,.62,noise(bc*.37))*(.5+.5*h11(bh.y*99.+float(i))), bl=length(bf-(bh.yz-.5)*(.9-2.*br))+.05*noise(q*5.);
        x+=step(.05,br)*(smoothstep(br,br-.05,bl)*(.12+.2*noise(q*9.))+smoothstep(.035,.0,abs(bl-br))*.5);
        c+=A*x*vec3(.5,.9,1.); A*=vec3(.5,.72,.8);
      }
      c*=.45+sh*1.1+.5*exp(-r0*.3);
      c+=vec3(.35,.7,.9)*cs*.55;
      vec3 sn=vec3(.45,.75,.95)*(.04+sh*1.5+.2*exp(-r0*.4)+cs*1.4)*(.6+.6*noise(g*38.));
      C+=T*mix(c,sn,fr*.85);
      if(in_>=0) break;
      n=normalize(vec3(noise(g*2.1)-.5,60.-fr*30.,noise(g*2.1+50.)-.5));
      if(fr>.05) n=normalize(n+(h32(gl_FragCoord.xy+mod(TIME*60.,64.)*7.)-.5)*vec3(.16,0,.16)*fr);
      T*=(.05+.95*pow(sat(1.+d.y),5.))*(1.-.75*fr)*1.25;
      d=reflect(d,n); d.y=abs(d.y); o=p+vec3(0,.002,0);
      if(max(T.x,max(T.y,T.z))<.03) break;
      continue;
    }
    // facets: waves, growth lines and hoar frost on the edges
    float sc=abs(K[id/9].w); vec3 q=p*7./sc;
    float y=dot(p,ax);
    n=normalize(n+(vec3(noise(q*1.5),noise(q*1.5+31.),noise(q*1.5+67.))-.5)*.07+ax*(noise(vec2(y*60./sc,float(id)))-.5)*.05);
    float ed=smoothstep(.007,.0,e), gl=pow(max(dot(reflect(d,n),normalize(vec3(sin(TIME*.6+float(id)*2.),.5*cos(TIME*.37+float(id)),cos(TIME*.43+float(id)*3.)))),0.),24.);
    vec3 l=normalize(HOLE-p);
    if(in_<0){
      float fr=.06+.94*pow(sat(1.+dot(d,n)),5.);
      vec3 rf=reflect(d,n);
      C+=T*env(p,rf)*fr;
      float bs=smoothstep(.3,.0,p.y/sc)*step(0.,K[id/9].w)*noise(q*4.);
      float lit=.12+shaft(p)*.8+exp(-length(HOLE-p)*.16)*.9;
      C+=T*vec3(.42,.84,1.)*lit*(ed*(.2+1.1*noise(q*9.))+bs*.7+.02*noise(q*9.));
      float sp=noise(q*3.+7.)*(.4+noise(vec2(y*90./sc,float(id)))); C+=T*vec3(.3,.8,1.)*gl*(.12+1.2*BELL)*(sp*sp*1.1+ed*2.5);
      T*=(1.-fr)*(1.-.5*ed)*(1.-bs*.8);
      vec3 rd=refract(d,n,.763); if(dot(rd,rd)>0.) d=rd;
      o=p-n*.001; in_=id;
    } else {
      // inside: absorption, milky veils, healed fractures
      float lit=.1+shaft(p-d*t*.5)*.9+exp(-length(HOLE-p)*.16)*1.1+PAD*.05, tt=t/sc;
      vec3 v=vec3(0);
      for(int i=0;i<3;i++){
        vec3 h=normalize(h31(float(id*3+i))-.5); float den=dot(h,d), x=(dot(h,K[id/9].xyz-o)+(ax.y>0.?1.:-1.)*sc*(.12+.2*float(i)))/(abs(den)<1e-4?1e-4:den);
        if(x>0.&&x<t){ vec3 w=(o+d*x)*7./sc; float a=noise(w*.8), m=smoothstep(.45,.75,a)*noise(w*5.); v+=(m*.8+smoothstep(.8,.9,noise(w*11.))*a)*mix(vec3(.5,.85,1.),.5+.5*cos(vec3(0,2,4)+a*14.+den*6.),.25); }
      }
      vec3 w=(o+d*t*.5)*7./sc;
      v+=TURQ*tt*(1.1+6.*pow(noise(w*.7),3.));
      C+=T*v*lit*.5; T*=exp(-tt*vec3(6.,1.9,1.1));
      C+=T*ed*lit*vec3(.35,.8,1.)*(.15+.6*noise(q*7.));
      vec3 rd=refract(d,-n,1.31);
      if(dot(rd,rd)>0.){ d=rd; o=p+n*.001; in_=-1; }
      else { d=reflect(d,-n); o=p-n*.001; }
    }
    if(b==5) C+=T*env(p,d);
    if(max(T.x,max(T.y,T.z))<.03) break;
  }
  O=vec4(max(C,0.),z);
}
//@particles
// ice dust, visible where the light falls
void particle(float id,out vec3 p,out float s,out vec3 c){
  vec3 r=h31(id);
  p=r*12.+vec3(sin(TIME*.21+id),-TIME*(.05+r.x*.1),cos(TIME*.17+id*1.7))*vec3(.5,1,.5);
  p=CAM+mod(p-CAM,12.)-6.;
  float k=pow(.5+.5*sin(TIME*(1.+3.*r.y)+id*7.),8.);
  s=(.004+.006*r.z*r.z)*step(.02,p.y);
  c=vec3(.6,.85,1.)*(.12+shaft(p)*2.5)*(.35+4.*k);
}
