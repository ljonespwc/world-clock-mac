/** Meridian satin enamel. Local sRGB colour/emission; linear east/north/outward normals and roughness. */
export const globeMaps = [
  ["earth-day.webp", "dayMap"],
  ["earth-night.webp", "nightMap"],
  ["earth-normal.png", "normalMap"],
  ["earth-roughness.png", "roughnessMap"],
] as const;

export function globeFragment(gradients: boolean) {
  return (
    (gradients
      ? "#extension GL_OES_standard_derivatives : enable\n#extension GL_EXT_shader_texture_lod : enable\n#define WRAPPED_GRADIENTS\n"
      : "") +
    `
precision highp float;
uniform vec2 size;
uniform float radius;
uniform vec2 rotation;
uniform vec3 sun;
uniform sampler2D dayMap, nightMap, normalMap, roughnessMap;

vec3 sampleMap(sampler2D map, vec2 uv) {
#ifdef WRAPPED_GRADIENTS
  vec2 dx=dFdx(uv), dy=dFdy(uv);
  // atan jumps by one turn at the dateline. Use the short longitude delta
  // so mip selection does not turn that discontinuity into a blurred stripe.
  dx.x-=floor(dx.x+.5); dy.x-=floor(dy.x+.5);
  return texture2DGradEXT(map,uv,dx,dy).rgb;
#else
  return texture2D(map,uv).rgb;
#endif
}

// WebGL 1 RGB textures return encoded colour values. Decode only colour maps;
// data maps bypass conversion. Encode the final lit surface for the canvas.
vec3 linearColor(vec3 c) {
  return mix(c / 12.92, pow((c + .055) / 1.055, vec3(2.4)), step(vec3(.04045), c));
}
vec3 displayColor(vec3 c) {
  c = max(c, vec3(0.));
  return mix(c * 12.92, 1.055 * pow(c, vec3(1. / 2.4)) - .055, step(vec3(.0031308), c));
}
vec3 toWorld(vec3 n) {
  float cy=cos(rotation.x), sy=sin(rotation.x), cp=cos(rotation.y), sp=sin(rotation.y);
  vec3 t=vec3(n.x, cp*n.y+sp*n.z, -sp*n.y+cp*n.z);
  return vec3(cy*t.x-sy*t.z, t.y, sy*t.x+cy*t.z);
}
void main() {
  vec2 p=(gl_FragCoord.xy-size*.5)/radius;
  float r=length(p);
  vec3 bg=vec3(5.,7.,9.)/255.;
  // Preserve the existing web atmosphere in display space on both sides.
  if(r>1.) {
    float glow=exp(-(r-1.)*55.)*.20;
    gl_FragColor=vec4(bg+vec3(.20,.55,.70)*glow,1.);
    return;
  }
  vec3 n=vec3(p,sqrt(max(0.,1.-dot(p,p))));
  vec3 w=normalize(toWorld(n));
  float longitude=atan(w.x,w.z);
  vec2 uv=vec2(longitude/6.2831853+.5,.5-asin(clamp(w.y,-1.,1.))/3.14159265);
  vec3 earth=linearColor(sampleMap(dayMap,uv));
  vec3 lights=linearColor(sampleMap(nightMap,uv));
  vec3 east=vec3(cos(longitude),0.,-sin(longitude));
  vec3 north=cross(w,east);
  vec3 tangent=sampleMap(normalMap,uv)*2.-1.;
  // V increases southward, but the normal map's green channel points north.
  vec3 relief=normalize(east*tangent.x+north*tangent.y+w*tangent.z);
  float roughness=clamp(sampleMap(roughnessMap,uv).r,.32,.65);
  vec3 view=normalize(toWorld(vec3(0.,0.,1.)));
  vec3 halfway=normalize(sun+view+vec3(0.,.000001,0.));
  // Relief changes shading only. Geographic sunlight owns the terminator.
  float light=dot(w,sun);
  float daylight=smoothstep(-.12,.12,light);
  float diffuse=max(dot(relief,sun),0.);
  float exponent=max(2./pow(roughness,4.)-2.,2.);
  float fresnel=.035+.965*pow(1.-max(dot(view,halfway),0.),5.);
  float specular=pow(max(dot(relief,halfway),0.),exponent)*(exponent+2.)/8.*fresnel*diffuse;
  float coat=pow(max(dot(w,halfway),0.),48.)*.10*max(light,0.);
  vec3 day=earth*(.045+1.05*diffuse)+vec3(1.,.96,.88)*(specular*.45+coat);
  vec3 night=earth*.012+lights*1.7;
  vec3 color=displayColor(mix(night,day,daylight));
  float rim=pow(1.-n.z,3.5);
  color+=vec3(.25,.55,.70)*rim*(.22+.35*daylight);
  gl_FragColor=vec4(color,1.);
}`
  );
}
