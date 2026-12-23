// stands in for a scene that does not exist yet
float map(vec3 p){ return min(p.y+1.,length(mod(p+2.,4.)-2.)-.7-.2*KICK); }
void main(){
  vec3 r=camRay(); float t=0.;
  for(int i=0;i<90;i++){ float d=map(CAM+r*t); t+=d; if(d<.001*t||t>60.) break; }
  vec3 p=CAM+r*t; vec2 e=vec2(.002,0);
  vec3 n=normalize(vec3(map(p+e.xyy),map(p+e.yxy),map(p+e.yyx))-map(p));
  vec3 c=mix(vec3(.9,.1,.05)*(.1+max(dot(n,normalize(vec3(1,2,-1))),0.)),vec3(.02,.04,.1),sat(t/60.));
  O=vec4(c,t);
}
