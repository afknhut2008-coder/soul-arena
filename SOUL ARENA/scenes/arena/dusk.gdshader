shader_type sky;
render_mode use_half_res_pass;

float hash(vec2 p) {
	vec3 p3=fract(p.xyx*vec3(.1031,.103,.0973));
	p3+=dot(p3,p3.yzx+33.33);
	return fract((p3.x+p3.y)*p3.z);
}
float noise(vec2 p) {
	vec2 a=floor(p);
	vec2 f=fract(p);
	f=f*f*(3.0-2.0*f);
	return mix(mix(hash(a),hash(a+vec2(1,0)),f.x),mix(hash(a+vec2(0,1)),hash(a+1.),f.x),f.y);
}
uniform float mood=0.;
uniform vec4 wash:source_color;
uniform int stage_theme=0;
uniform float deadline=0.;
void sky() {
	vec3 dir=EYEDIR;
	float h=max(0.,dir.y);
	vec3 moon=normalize(vec3(.601,.236,-1.));
	float dist=length(dir-moon);
	#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	// Compatibility has no half-resolution sky buffer.
	{
	#else
	if (AT_HALF_RES_PASS) {
	#endif
		vec3 night=mix(vec3(.37,.154,.19),vec3(.092,.073,.175),smoothstep(.008,.188,h));
		night=mix(night,vec3(.023,.031,.104),smoothstep(.115,.325,h));
		night=mix(night,vec3(.002,.006,.032),smoothstep(.29,.83,h));
		vec2 q=dir.xz/(.13+h)*vec2(2.95,4.);
		#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
		float clouds=noise(q)+.425;
		#else
		float clouds=noise(q)+.48*noise(q*2.33+4.42);
		clouds+=.25*noise(q*5.54)+.12*noise(q*11.15);
		#endif
		float layer=smoothstep(.82,1.4,clouds)*smoothstep(.0,.13,h);
		vec3 mist=mix(vec3(.51,.199,.226),vec3(.059,.098,.221),smoothstep(.03,.30,h));
		night=mix(night,mist,.52*layer);
		night+=vec3(.047,.056,.135)*exp(-dist*5.9)+vec3(.21,.14,.127)*exp(-dist*23.);
		COLOR=night;
	}
	#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	vec3 sky_base = pow(max(COLOR,vec3(.0)),vec3(.46));
	{
	#else
	vec3 sky_base = HALF_RES_COLOR.rgb;
	if (!AT_HALF_RES_PASS) {
	#endif
		vec2 coords=SKY_COORDS*vec2(990.,495.);
		float stars=step(.996,hash(floor(coords)))*(1.-smoothstep(.0,.29,length(fract(coords)-.5)));
		vec3 disk=vec3(0.);
		if(dist<.031) disk=vec3(1.32,1.62,1.96)*(1.-smoothstep(.029,.0308,dist))*(.54+.30*noise(dir.xy*129.)+.16*noise(dir.xy*347.));
		COLOR=sky_base+disk+vec3(.45,.77,1.)*stars*smoothstep(.068,.31,h);
		if(stage_theme==1){
			vec3 sunset=mix(vec3(.96,.48,.22),vec3(.52,.24,.36),smoothstep(0.,.30,h));
			sunset=mix(sunset,vec3(.12,.11,.24),smoothstep(.26,.70,h));
			vec3 sun=dir-normalize(vec3(.45,.13,-1.));
			float s2=dot(sun,sun);
			sunset+=vec3(.78,.42,.15)/(.55+26.*s2)+vec3(1.,.93,.72)*(1.-smoothstep(.0016,.0022,s2));
			COLOR=sunset;
		}else if(stage_theme==2){
			vec3 dome=mix(vec3(.07,.16,.31),vec3(.02,.04,.12),smoothstep(0.,.55,h));
			float scan=step(.93,fract(dir.y*28.))*smoothstep(.02,.35,h)*(1.-smoothstep(.45,.82,h));
			float rib=step(.96,fract(atan(dir.x,dir.z)/6.28318*16.))*smoothstep(.04,.28,h);
			COLOR=dome+vec3(.14,.62,.95)*(scan*.24+rib*.18);
		}
		if(deadline>0.001){
			vec3 urgent=mix(vec3(.88,.18,.16),vec3(.22,.04,.12),smoothstep(0.,.45,h));
			COLOR=mix(COLOR,max(COLOR*.55,urgent),deadline*.58);
		}
	}
	if(mood>0.){
		float lum=dot(COLOR,vec3(.23,.64,.13));
		COLOR=mix(COLOR,COLOR*.42+wash.rgb*lum*.06,mood);
	}
}
