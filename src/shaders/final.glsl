// upscale, bloom, grade, text
#define OUTR U[16].xy
vec3 aces(vec3 x){
  x=mat3(.59719,.076,.0284,.35458,.90834,.13383,.04823,.01566,.83777)*x;
  x=(x*(x+.0245786)-.000090537)/(x*(.983729*x+.432951)+.238081);
  return mat3(1.60475,-.10208,-.00327,-.53108,1.10813,-.07276,-.07367,-.00605,1.07602)*x;
}
float txt(vec2 q,float lod){                 // q.y in rows from the first row down
  if(q.y<0.||q.y>U[14].y||abs(q.x)>8.) return 0.;
  return textureLod(tText,vec2(.5+q.x/16.,1.-(U[14].x+q.y)/16.),lod).r;
}
float bump(vec2 q){ float g=0.; for(float i=1.;i<6.;i++) g+=txt(q,i); return g; }
void main(){
  vec2 f=gl_FragCoord.xy-U[16].zw, uv=f/OUTR;
  O=vec4(0,0,0,1);
  if(uv!=clamp(uv,0.,1.)) return;
  vec2 c=uv-.5, p=c*vec2(2.*OUTR.x/OUTR.y,2);
  float fl=U[13].y, ca=.004+.02*fl;
  vec3 col=vec3(texture(tPost,uv+c*ca*dot(c,c)*2.).r,texture(tPost,uv).g,texture(tPost,uv-c*ca*dot(c,c)*2.).b);
  vec2 t=1./RES;                             // light sharpening
  vec3 bl=(texture(tPost,uv+t).rgb+texture(tPost,uv-t).rgb+texture(tPost,uv+vec2(t.x,-t.y)).rgb+texture(tPost,uv+vec2(-t.x,t.y)).rgb)*.25;
  col=max(col+(col-bl)*.25,min(col,bl)*.9);
  col=mix(col,texture(tBloom,uv).rgb/6.,.12)+texture(tBloom,uv).rgb*.02;
  col*=1.-.77*dot(c,c);
  // text
  if(U[14].y>0.){
    float pr=U[14].z, a=smoothstep(0.,.15,pr)*smoothstep(1.,.85,pr), st=U[15].w, px=2./(U[15].z*OUTR.y);
    vec2 q=(p-U[15].xy)/U[15].z; q.y=U[14].y*.5-q.y;
    if(st==1.){ float b=floor(p.y*24.); q.x+=(h21(vec2(b,floor(TIME*20.)))-.5)*(.04+2.*(1.-a))*step(.6,h21(vec2(b,floor(TIME*15.)))); a=smoothstep(0.,.03,pr)*smoothstep(1.,.9,pr); }
    if(st==0.) q.x*=1.03-.05*pr;
    float g=0., m=txt(q,log2(256.*px)-.5), e=.012;
    for(float i=4.;i<8.;i++) g+=txt(q,i);
    g*=smoothstep(0.,.4,q.y)*smoothstep(0.,.4,U[14].y-q.y);
    vec3 tc=vec3(1.1,.95,.68);
    if(st>0.){
      m=smoothstep(.5-px*60.,.5+px*60.,(txt(q+vec2(.002,.001),1.)+txt(q-vec2(.002,.001),1.))*.5);
      // the big title is carved: light it from its own blurred outline, and let the scene stand in front of it
      vec2 n=vec2(bump(q+vec2(e,0))-bump(q-vec2(e,0)),bump(q-vec2(0,e))-bump(q+vec2(0,e)));
      float l=dot(n,vec2(-.35,.5)), w=fbm(q*7.), s=fbm(q*vec2(14,5)+3.);
      vec2 y=uv*RES-.5-vec2(U[5].w,U[6].w), z=fract(y);
      vec4 d=step(st==1.?14.:900.,textureGather(tCur,(floor(y)+1.)/RES,3));
      d.xy=mix(d.wx,d.zy,z.x);
      a*=mix(d.x,d.y,z.y);
      if(st==1.) tc=mix(vec3(.035,.012,.01),vec3(2.6,.5,.05),pow(smoothstep(.5,.0,abs(w-.45)*4.5),1.5)+.25*q.y)*(.8+.8*KICK)+pow(max(l,0.),2.)*vec3(1.6,.5,.12);
      else {
        a*=smoothstep(-.25,.25,a*1.5-.25-w*.6);
        tc=vec3(.02,.07,.15)+vec3(.05,.17,.3)*(s*1.6+sat(.8-q.y))+vec3(.1,.9,.55)*sat(-l)*(.2+PAD)*.5+pow(sat(l*.8),3.)*vec3(.7,1.,1.4)+pow(sat(1.-abs(w-.5)*22.),2.)*vec3(.1,.2,.3);
        float cap=txt(q-vec2(0,.05+.07*s),2.);   // snow settles on every upper edge
        tc=mix(vec3(1.05,1.15,1.35)*(.7+.3*sat(q.y)),tc,smoothstep(.35,.65,cap));
      }
    }
    col=mix(col*(1.-.4*a*sat(g*.4)),tc,m*a)+(st==1.?vec3(1.,.16,.03):st>1.?vec3(.05,.12,.2):tc*.3)*g*.12*a*(1.-m);
  }
  col=col*(1.+7.*fl)+fl*fl*vec3(1.8,1.7,1.5);
  col=aces(col*1.15);
  col=pow(clamp(col,0.,1.),vec3(1./2.2));
  col+=(h21(f+fract(TIME)*917.)-.5)*.028;
  O.rgb=col*U[13].x;
}
