shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_test_disabled, depth_draw_never, skip_vertex_transform, shadows_disabled, fog_disabled;
uniform vec3 hand;
uniform vec3 contact;
uniform float phase;
uniform vec4 tint : source_color;
uniform int school;
uniform float power;
varying vec2 q;
varying float reach;

void vertex(){
	vec3 tip=(VIEW_MATRIX*vec4(contact,1.)).xyz;
	vec3 start=(VIEW_MATRIX*vec4(hand,1.)).xyz;
	vec2 ray=(tip.xy-start.xy*tip.z/min(-.03,start.z));
	reach=max(.001,length(ray));
	vec2 x=reach<.01?vec2(1.,0.):ray/reach;
	vec2 y=vec2(-x.y,x.x)*sign(x.x+.00001);
	q=vec2(mix(-reach-.12,.93,UV.x),(.5-UV.y)*1.94);
	VERTEX=tip+vec3(x*q.x+y*q.y,0.);
}
void fragment(){
	// Curved anime crescent slash sweep + pressure wave along the projected strike axis.
	float u=clamp(1.+q.x/max(.1,reach),0.,1.);
	float release=1.-smoothstep(.16,1.,phase);
	float curve=sin(u*3.14159)*(.16+.12*power)*(school%2==0?1.:-1.);
	float width=mix(.036,.24,u)*power;
	float gate=smoothstep(.015,.16,u)*(1.-smoothstep(-.04,.025,q.x));
	float cone=gate*(1.-smoothstep(.0,width,abs(q.y-curve)));
	float crescent=gate*(1.-smoothstep(.0,width*.42,abs(q.y-curve*1.55)))*smoothstep(.25,.92,u);
	float halo=1.-smoothstep(.0,.62*power,length(q));
	vec2 ring_pos=vec2((q.x+reach*(1.-smoothstep(.0,.48,phase))*.57)*2.9,q.y);
	float ring=1.-smoothstep(.003,.042,abs(length(ring_pos)-(.13+.30*phase)*power));
	vec3 hue=school==0?vec3(.025,.53,1.):tint.rgb;
	ALBEDO=mix(hue,vec3(1.,.93,.76),min(1.,cone*cone*.76+crescent*.92+ring*.46));
	ALPHA=release*min(.90,.54*cone+.62*crescent+.66*ring+.48*halo*halo);
}
