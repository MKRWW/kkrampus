// depth of field and camera motion blur in one gather loop
float coc(float d){ return min(APER*FOC*abs(d-FDIST)/(d*max(FDIST,.01)),.035); }
void main(){
  vec2 uv=gl_FragCoord.xy/RES;
  vec4 c=texture(tCur,uv);
  vec2 p=uv*2.-1.; p.x*=RES.x/RES.y;
  vec3 w=normalize(p.x*CR+p.y*CU+FOC*CF)*c.a+CAM-U[8].xyz;
  vec3 v=vec3(dot(w,U[9].xyz),dot(w,U[10].xyz),dot(w,U[11].xyz));
  vec2 vel=v.z>0.?(p-v.xy/v.z*U[8].w)*.6:vec2(0);
  vel*=min(1.,.12/max(length(vel),1e-5));
  float R=APER>0.?.035:0., cc=coc(c.a), j=dith();
  vec3 s=c.rgb; float n=1.;
  if(R>0.||length(vel)>1.5/RES.y)
  for(int i=0;i<48;i++){
    float f=(float(i)+j)/48., r=sqrt(f)*R, a=float(i)*2.39996+j*6.28;
    vec2 o=vec2(cos(a),sin(a))*r;
    vec4 t=textureLod(tCur,uv+(o+vel*(fract(f*7.+j)-.5))*vec2(RES.y/RES.x,1)*.5,0.);
    float k=coc(t.a); if(t.a>c.a) k=min(k,cc*2.);
    k=smoothstep(r-.0015,r+.0015,k+.0008);
    s+=t.rgb*k; n+=k;
  }
  O=vec4(s/n,1);
}
