// temporal anti-aliasing: reproject with the previous camera, clip to the neighbourhood
vec3 T(vec3 c){ return c/(1.+max(c.r,max(c.g,c.b))); }
vec3 iT(vec3 c){ return c/max(1.-max(c.r,max(c.g,c.b)),1e-3); }
void main(){
  ivec2 q=ivec2(gl_FragCoord.xy);
  vec4 c=texelFetch(tScene,q,0);
  c.rgb=max(c.rgb,0.);
  if(any(isnan(c))||any(isinf(c))) c=vec4(0,0,0,FAR);
  vec3 m=vec3(0),s=vec3(0); float dm=c.a;
  for(int i=0;i<9;i++){
    vec4 n=texelFetch(tScene,clamp(q+ivec2(i%3-1,i/3-1),ivec2(0),ivec2(RES)-1),0);
    n.rgb=T(max(n.rgb,0.)); if(any(isnan(n.rgb))) n.rgb=vec3(0);
    m+=n.rgb; s+=n.rgb*n.rgb; dm=min(dm,n.a);
  }
  m/=9.; s=sqrt(max(s/9.-m*m,0.));
  vec2 p=(2.*gl_FragCoord.xy-RES)/RES.y;
  vec3 w=normalize(p.x*CR+p.y*CU+FOC*CF)*dm+CAM-U[8].xyz;
  vec3 v=vec3(dot(w,U[9].xyz),dot(w,U[10].xyz),dot(w,U[11].xyz));
  vec2 uv=v.xy/v.z*U[8].w*vec2(RES.y/RES.x,1)*.5+.5;
  vec3 col=U[13].z>.5?m:T(c.rgb);            // nothing to accumulate yet: a soft first frame beats a noisy one
  if(U[13].z<.5&&v.z>0.&&uv==clamp(uv,0.,1.)){
    vec3 h=clamp(T(max(texture(tHist,uv).rgb,0.)),m-1.4*s,m+1.4*s);
    col=mix(h,col,max(.12,1./(1.+SHOTT*60.)));
  }
  O=vec4(iT(col),c.a);
}
