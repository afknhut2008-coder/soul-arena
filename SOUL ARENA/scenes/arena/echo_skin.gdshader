shader_type spatial;
render_mode unshaded, cull_back, blend_add, depth_draw_never, shadows_disabled;
uniform float opacity;
uniform vec4 tint : source_color;
uniform float age;
uniform bool wire;
void vertex(){
	float glitch=step(.89,fract(sin(floor(VERTEX.y*23.)+floor(age*19.))*172.13));
	VERTEX.x+=glitch*.046;
}
void fragment(){
	float rim=1.-abs(dot(normalize(NORMAL),VIEW));
	float scan=step(.84,fract(FRAGCOORD.y*.21+age*6.));
	vec2 grid=abs(fract((FRAGCOORD.xy+vec2(FRAGCOORD.y*.54,age*52.))*.079)-.5);
	float lattice=step(.43,max(grid.x,grid.y));
	ALBEDO=tint.rgb+vec3(.32,.39,.25)*(rim+scan*.28);
	ALPHA=opacity*(.27+rim*rim+scan*.16)*(wire?.18+lattice:.78);
}
