// prepended to every fragment shader after common.glsl by the build
layout(location=0) out vec4 O;                // rgb = linear HDR colour, a = distance along the ray
// primary ray through this pixel, includes the sub-pixel jitter for the temporal filter
vec3 camRay(){
  vec2 p=(2.*(gl_FragCoord.xy+vec2(U[5].w,U[6].w))-RES)/RES.y;
  return normalize(p.x*CR+p.y*CU+FOC*CF);
}
float dith(){ return fract(52.9829189*fract(dot(gl_FragCoord.xy+5.588238*mod(U[13].w,64.),vec2(.06711056,.00583715)))); }
