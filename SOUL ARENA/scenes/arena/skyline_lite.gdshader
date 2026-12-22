shader_type spatial;
render_mode unshaded, fog_disabled;
uniform float mood;
uniform vec4 wash : source_color;
uniform bool gallery;
uniform int stage_theme = 0;
uniform float deadline = 0.0;
varying vec2 panes;
varying vec3 facade;
varying vec3 window_tint;
varying float tower_id;

void vertex(){
	vec3 pos=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	tower_id=fract(dot(MODEL_MATRIX[3].xz,vec2(.263,.729)));
	float haze=smoothstep(19.,51.,length(MODEL_MATRIX[3].xz));
	float side=abs(NORMAL.x);
	float span=mix(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[2].xyz),side);
	float x=mix(VERTEX.x,VERTEX.z,side);
	panes=vec2((x+.5)*ceil(span*3.7),(.5-VERTEX.y)*length(MODEL_MATRIX[1].xyz)*2.3);
	if (stage_theme == 1) {
		facade=mix(vec3(.24,.14,.18),vec3(.62,.34,.26),haze*.85+.12*tower_id);
		facade+=vec3(.10,.05,.03)*side+vec3(.16,.08,.04)*smoothstep(-3.,5.,pos.y);
		window_tint=vec3(1.,.78,.36)*(.62-.28*haze);
	} else if (stage_theme == 2) {
		facade=mix(vec3(.04,.07,.16),vec3(.11,.18,.34),haze*.75+.15*tower_id);
		facade+=vec3(.02,.08,.14)*side;
		window_tint=mix(vec3(.16,.88,1.),vec3(.78,.32,1.),step(.55,tower_id))*(.82-.28*haze);
	} else {
		facade=mix(vec3(.077,.104,.22),vec3(.32,.284,.465),haze*.82+.14*tower_id);
		facade+=vec3(.036,.048,.071)*side+vec3(.064,.037,.065)*smoothstep(-3.,5.,pos.y);
		window_tint=mix(vec3(.27,.59,.91),vec3(1.,.64,.34),step(.69,tower_id))*(.65-.34*haze);
	}
	if (span<.2) {
		facade+=vec3(1.,.075,.06)*step(.49,VERTEX.y);
		window_tint=vec3(0.);
	}
}
void fragment(){
	vec2 edge=abs(fract(panes)-.5);
	float id=fract(52.982*fract(dot(floor(panes),vec2(.06711,.00584))+tower_id));
	float lit=smoothstep(.46,.99,id)*(1.-smoothstep(.22,.41,max(edge.x,edge.y)));
	vec3 city=facade+window_tint*lit*(gallery?.5:1.);
	if (deadline > 0.001) {
		city=mix(city,city*vec3(1.18,.68,.62)+vec3(.14,.02,.02),deadline*.52);
	}
	ALBEDO=city*mix(vec3(1.),vec3(.42)+wash.rgb*.06,mood);
}
