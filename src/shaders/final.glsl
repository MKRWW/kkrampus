// upscale, bloom, grade, text
#define OUTR U[16].xy
vec3 aces(vec3 x){
  x=mat3(.59719,.076,.0284,.35458,.90834,.13383,.04823,.01566,.83777)*x;
  x=(x*(x+.0245786)-.000090537)/(x*(.983729*x+.432951)+.238081);
  return mat3(1.60475,-.10208,-.00327,-.53108,1.10813,-.07276,-.07367,-.00605,1.07602)*x;
}
float txt(vec2 q,float lod){                 // q.y in rows from the first row down
  float r=floor(q.y);
  if(r<0.||r>=U[14].y||abs(q.x)>8.) return 0.;
  return textureLod(tText,vec2(.5+q.x/16.,1.-(U[14].x+q.y)/16.),lod).r;
}
void main(){
  vec2 f=gl_FragCoord.xy-U[16].zw, uv=f/OUTR;
  O=vec4(0,0,0,1);
  if(uv!=clamp(uv,0.,1.)) return;
  vec2 c=uv-.5, p=c*vec2(2.*OUTR.x/OUTR.y,2);
  float ca=.004+.006*U[13].y;
  vec3 col=vec3(texture(tPost,uv+c*ca*dot(c,c)*2.).r,texture(tPost,uv).g,texture(tPost,uv-c*ca*dot(c,c)*2.).b);
  vec2 t=1./RES;                             // light sharpening
  vec3 bl=(texture(tPost,uv+t).rgb+texture(tPost,uv-t).rgb+texture(tPost,uv+vec2(t.x,-t.y)).rgb+texture(tPost,uv+vec2(-t.x,t.y)).rgb)*.25;
  col=max(col+(col-bl)*.25,min(col,bl)*.8);
  col=mix(col,texture(tBloom,uv).rgb/6.,.12)+texture(tBloom,uv).rgb*.02;
  col*=1.-.55*dot(c,c)*1.4;
  col+=U[13].y*vec3(1.,.97,.9)*1.5;
  // text
  if(U[14].y>0.){
    float pr=U[14].z, a=smoothstep(0.,.15,pr)*smoothstep(1.,.85,pr), st=U[15].w;
    vec2 q=(p-U[15].xy)/U[15].z; q.y=U[14].y*.5-q.y;
    if(st==1.){ float b=floor(p.y*24.); q.x+=(h21(vec2(b,floor(TIME*20.)))-.5)*(.05+2.*(1.-a))*step(.6,h21(vec2(b,floor(TIME*15.)))); a=smoothstep(0.,.03,pr)*smoothstep(1.,.95,pr); }
    if(st==2.) a*=smoothstep(-.25,.25,a*1.5-.25-fbm(p*6.)*.6);
    if(st==0.) q.x*=1.03-.05*pr;
    float g=0.; for(float i=3.;i<7.;i++) g+=txt(q,i);
    float m=txt(q,log2(128./(U[15].z*OUTR.y*.5))-.5);
    vec3 tc=st==0.?vec3(1.,.86,.62):st==1.?vec3(2.5,.25,.08):vec3(.75,.9,1.1);
    col=mix(col*(1.-.45*a*sat(g*.5)),tc*(1.1+.5*fbm(p*9.)*st),m*a)+tc*g*.05*a;
  }
  col=aces(col*1.15);
  col=pow(clamp(col,0.,1.),vec3(1./2.2));
  col+=(h21(f+fract(TIME)*917.)-.5)*.028;
  O.rgb=col*U[13].x;
}
