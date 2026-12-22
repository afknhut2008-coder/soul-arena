shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;

uniform vec4 edge : source_color;
uniform float flash;
uniform float flare;

void fragment(){
	vec3 n=normalize(NORMAL);
	float r=pow(max(0.,COLOR.r),.455);
	vec2 uv=pow(max(COLOR.gb,vec2(0.)),vec2(.455))*2.-1.;
	float grazing=1.-clamp(abs(dot(n,VIEW)),0.,1.);
	float roll=dot(n,vec3(-.59,.32,.75));
	float wash=1.-smoothstep(-.64,-.05,-uv.y+roll-.34);
	float bar=1.-smoothstep(.026,.09,abs(uv.y-uv.x*.38+1.7*roll-1.68));
	float rim=smoothstep(.88,.99,r);
	vec3 reflection=mix(vec3(.21,.41,.62),vec3(.92,.99,1.),bar+rim*.26);
	ALBEDO=reflection+edge.rgb*flare+flash;
	ALPHA=clamp(.021+.066*wash+bar*.094+rim*.19+grazing*grazing*.16,.0,.35);
}
