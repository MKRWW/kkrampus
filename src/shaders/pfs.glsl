layout(location=0) in vec4 vCol;
layout(location=1) in vec4 vUV;
void main(){
  float d=length(vUV.xy);
  if(d>1.) discard;
  float soft=exp(-d*d*4.)-.018, disc=smoothstep(1.,.85,d)*(.7+.5*d*d);
  float z=texelFetch(tScene,ivec2(gl_FragCoord.xy),0).a;
  O=vec4(vCol.rgb*mix(soft,disc*.6,smoothstep(.4,.9,vUV.w))*sat((z-vUV.z)*4.+1.),0);
}
