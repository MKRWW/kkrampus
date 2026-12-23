out gl_PerVertex{ vec4 gl_Position; };
layout(location=0) out vec4 vCol;
layout(location=1) out vec4 vUV;              // xy = quad, z = distance, w = bokeh amount
void main(){
  int k=gl_VertexID%6;
  vec2 q=vec2(k==1||k==2||k==4?1:-1, k==2||k==4||k==5?1:-1);
  vec3 p; float s; vec3 c;
  particle(float(gl_VertexID/6),p,s,c);
  p-=CAM;
  vec3 v=vec3(dot(p,CR),dot(p,CU),dot(p,CF));
  gl_Position=vec4(0,0,-9,1);
  vCol=vec4(0); vUV=vec4(0);
  if(v.z<.02||s<=0.) return;
  float r=s*FOC/v.z, m=1.2/RES.y;
  float coc=min(APER*FOC*abs(v.z-FDIST)/(v.z*max(FDIST,.01)),.08);
  float R=max(r,m)+coc;
  vCol.rgb=c*r*r/(R*R);
  vUV=vec4(q,length(p),coc/R);
  gl_Position=vec4((v.xy*FOC/v.z+q*R)/vec2(RES.x/RES.y,1),0,1);
}
