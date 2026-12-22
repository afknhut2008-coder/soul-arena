shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, shadows_disabled, cull_disabled;
uniform float altitude;
uniform vec3 left_foot;
uniform vec3 right_foot;
varying vec2 floor_point;
void vertex(){
	floor_point=VERTEX.xz;
}
float shoe(vec3 ankle){
	vec2 d=(floor_point-ankle.xz-vec2(0.,.065))*vec2(5.7,3.5);
	float f=max(0.,1.-dot(d,d));
	return f*f*(1.-smoothstep(.12,.48,ankle.y+altitude));
}
void fragment(){
	vec2 d=(floor_point-vec2(.075,-.10))*vec2(.96,.81);
	float f=max(0.,1.-dot(d,d));
	float shoe_contact=max(shoe(left_foot),shoe(right_foot));
	ALBEDO=vec3(.002,.004,.016);
	ALPHA=min(.95,.72*f*f/(1.+1.6*max(altitude,0.))+.90*shoe_contact);
}
