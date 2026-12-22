shader_type sky;
uniform float mood;
uniform vec4 wash : source_color;
uniform int stage_theme = 0;
uniform float deadline = 0.0;
void sky() {
	float h=max(EYEDIR.y,0.);
	vec3 sky_color;
	if (stage_theme == 1) {
		// Hoàng hôn Hồ Đá: golden-orange sunset over warm lake dusk
		sky_color=mix(vec3(.96,.48,.22),vec3(.56,.26,.38),smoothstep(0.,.28,h));
		sky_color=mix(sky_color,vec3(.13,.12,.27),smoothstep(.24,.68,h));
		vec3 sun=EYEDIR-normalize(vec3(.45,.13,-1.));
		float s2=dot(sun,sun);
		sky_color+=vec3(.78,.42,.15)/(.55+26.*s2);
		sky_color+=vec3(1.,.93,.72)*(1.-smoothstep(.0016,.0022,s2));
	} else if (stage_theme == 2) {
		// Hội trường Cyber: holographic dome with subtle neon grid lines
		sky_color=mix(vec3(.07,.16,.31),vec3(.04,.06,.16),smoothstep(0.,.38,h));
		sky_color=mix(sky_color,vec3(.015,.025,.08),smoothstep(.32,.8,h));
		float scan=step(.93,fract(EYEDIR.y*28.))*smoothstep(.02,.35,h)*(1.-smoothstep(.45,.82,h));
		float rib=step(.96,fract(atan(EYEDIR.x,EYEDIR.z)/6.28318*16.))*smoothstep(.04,.28,h);
		sky_color+=vec3(.14,.62,.95)*(scan*.24+rib*.18);
	} else {
		sky_color=mix(vec3(.68,.40,.49),vec3(.25,.24,.44),smoothstep(0.,.24,h));
		sky_color=mix(sky_color,vec3(.055,.083,.226),smoothstep(.19,.58,h));
		vec3 offset=EYEDIR-normalize(vec3(.601,.236,-1.));
		float d2=dot(offset,offset);
		sky_color+=vec3(.21,.26,.39)/(.92+72.*d2);
		sky_color+=vec3(.81,.91,1.)*(1.-smoothstep(.00086,.00096,d2));
		vec2 star=EYEDIR.xy*vec2(315.,337.);
		float key=fract(dot(floor(star),vec2(.56323,.7719)));
		sky_color+=vec3(.44,.68,.9)*step(.996,key)*step(.2,h)*(1.-smoothstep(.02,.32,length(fract(star)-.5)));
	}
	if (deadline > 0.001) {
		vec3 urgent=mix(vec3(.88,.18,.16),vec3(.22,.04,.12),smoothstep(0.,.45,h));
		sky_color=mix(sky_color,max(sky_color*.55,urgent),deadline*.58);
	}
	COLOR=sky_color*mix(vec3(1.),vec3(.42)+wash.rgb*.06,mood);
}
