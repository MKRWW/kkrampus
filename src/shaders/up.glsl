void main(){
  vec2 t=1./vec2(textureSize(tSrc,0)), u=gl_FragCoord.xy*.5*t;
  vec3 c=vec3(0);
  for(int i=0;i<9;i++){ vec2 o=vec2(i%3,i/3)-1.; c+=texture(tSrc,u+o*t).rgb*(2.-abs(o.x))*(2.-abs(o.y)); }
  O=vec4(c/16.,1);
}
