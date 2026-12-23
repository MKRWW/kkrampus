// default particles: snow in a box that wraps around the camera
void particle(float id,out vec3 p,out float s,out vec3 c){
  vec3 r=h31(id);
  p=r*24.+vec3(sin(TIME*.7+id),-TIME*(.8+r.x*.6),cos(TIME*.6+id*1.7))*vec3(.4,1,.4);
  p=CAM+mod(p-CAM,24.)-12.;
  s=.012+.012*r.z; c=vec3(.5,.6,.8);
}
