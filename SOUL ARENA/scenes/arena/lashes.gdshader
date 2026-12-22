shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;

uniform vec3 up_axis;
uniform vec3 front_axis;
uniform float blink;
uniform float focus;
uniform float flash;
uniform float flare;
uniform vec4 edge : source_color;
uniform float compression;

void vertex(){
	float close = mix(focus*compression,1.0,blink);
	VERTEX += up_axis*UV.x*close + front_axis*(UV.y*close+.0026*sin(close*PI));
}
void fragment(){
	float rim = pow(1.-clamp(abs(dot(NORMAL,VIEW)),0.,1.),2.);
	ALBEDO = COLOR.rgb*(1.+.4*rim)+flash*vec3(.27,.13,.09)+flare*edge.rgb*.033;
}
