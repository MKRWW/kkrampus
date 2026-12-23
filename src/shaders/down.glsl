void main(){
  vec2 t=1./vec2(textureSize(tSrc,0)), u=gl_FragCoord.xy*2.*t;
  vec3 c=vec3(0);
  for(int i=0;i<16;i++) c+=min(texture(tSrc,u+(vec2(i%4,i/4)-1.5)*t*1.4).rgb,60.);
  O=vec4(c/16.,1);
}
