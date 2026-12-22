shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;
uniform vec4 edge : source_color;
uniform float flash;
uniform float flare;

void fragment() {
	vec2 grid = vec2(UV.x*49.0-TIME*2.6, UV.y*8.);
	vec2 pixel = fract(grid);
	float id = mod(dot(floor(grid),vec2(37.,13.)),17.);
	float bits = step(9.,id)*step(.15,pixel.x)*step(.12,pixel.y);
	float d = abs(UV.y-.5);
	float line = smoothstep(.38,.46,d);
	float pass = .5+.5*cos(13.*UV.x-TIME*3.);
	ALBEDO = mix(edge.rgb,vec3(.54,.11,1.),.59)*(.75+pass+.4*flare)+.45*line+flash;
	ALPHA = (.11+.22*bits+.69*line)*smoothstep(0.,.08,UV.x)*(1.-smoothstep(.76,1.,UV.x));
}
