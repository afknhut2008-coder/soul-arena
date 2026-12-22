shader_type spatial;
render_mode unshaded, cull_front, shadows_disabled;

uniform vec3 ink : source_color;
uniform float thickness;

void vertex() {
	// Inverted hull. Cap the thickness for portraits, bias down in depth to
	// avoid stripes where thin hair cards and piping overlap.
	vec4 p = MODELVIEW_MATRIX*vec4(VERTEX,1.);
	vec3 n = normalize(MODELVIEW_NORMAL_MATRIX*NORMAL);
	float grow = clamp(-p.z*1.22,.89,3.15);
	p.xy += n.xy * thickness * grow;
	p.z -= thickness * 1.24;
	POSITION = PROJECTION_MATRIX*p;
}
void fragment() {
	ALBEDO = ink;
}
