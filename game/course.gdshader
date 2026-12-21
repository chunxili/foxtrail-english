shader_type spatial;
render_mode world_vertex_coords, cull_back;
uniform vec4 tint:source_color;
uniform vec4 course; // signed curvature, slope, junction origin, camera-relative offset
uniform float layer;
uniform float stream;

void vertex() {
 float z = VERTEX.z;
 float ahead = min(25.,max(0.,-z));
 float j = course.z-z;
 float gap = smoothstep(0.,7.,j)*(1.-smoothstep(16.,29.,j));
 float side = sign(VERTEX.x);
 float bend = course.x * ahead * ahead;
 if (layer>0.5) {
  VERTEX.x+=side*gap*2.5;
  VERTEX.y-=stream*1.5;
 }
 VERTEX.x+=bend-course.w;
 VERTEX.y+=course.y*ahead*ahead*0.24;
}
void fragment() {
 ALBEDO=tint.rgb;
 ROUGHNESS=0.91;
}
