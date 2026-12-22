shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
uniform float phase = 0.;
uniform float strength = 1.;
uniform vec3 tint : source_color;
uniform bool scrape;
uniform bool guard;
void vertex(){
	if (guard) {
		MODELVIEW_MATRIX = mat4(vec4(1.,0.,0.,0.),vec4(0.,1.,0.,0.),vec4(0.,0.,1.,0.),MODELVIEW_MATRIX[3]);
	}
}

void fragment() {
	vec2 p = UV*2.-1.;
	float t = phase*(2.-phase);
	float r = length(p);
	float angle = atan(p.y,p.x+.00001);
	float ring = 1.-smoothstep(.005,.035,abs(r-.10-.80*t));
	float ridges = .5+.25*sin(angle*13.+t)+.25*sin(angle*23.-t*3.);
	float mist = smoothstep(.0,.10,r)*(1.-smoothstep(.02,.24,abs(r-(.09+.54*t)*(.78+.32*ridges))));
	float grain = pow(max(0.,cos(angle*19.+sin(angle*5.))),12.);
	float rays = grain*(1.-smoothstep(.01,.16,abs(r-.18-.73*t)));
	float light = scrape ? .1*ring+1.66*rays : .75*ring+.45*rays;
	ALBEDO = mix(tint,vec3(.92,.94,1.),.52)*mist*ridges*.62 + mix(tint,vec3(1.),.43)*light;
	if (guard) {
		float flare = pow(max(0.,cos(angle*11.+sin(angle*3.))),44.);
		float fleck = flare*(1.-smoothstep(.02,.19,abs(r-(.1+.72*t)*(.75+.3*ridges))));
		float glint = (1.-smoothstep(.0,.14,r))*(1.-t);
		ALBEDO = mix(tint,vec3(1.,.94,.77),.66)*(2.8*fleck+glint*3.);
	}
	ALPHA = strength*(1.-smoothstep(.06,1.,phase));
}