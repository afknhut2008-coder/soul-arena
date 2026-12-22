shader_type spatial;
render_mode unshaded, cull_disabled;

uniform sampler2D print_map : source_color, filter_linear_mipmap_anisotropic, hint_default_white;
uniform vec4 edge : source_color;
uniform bool rush=false;
uniform float aura = 0.0;
uniform float pulse = 0.;
uniform float flash = 0.0;
uniform float flare = 0.0;
uniform int fabric = 0;
uniform int skin_mode = 0;
uniform vec4 skin_tint : source_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform vec3 crown;
uniform vec3 up_axis;
uniform vec3 strike_rgb=vec3(0.);
uniform vec3 strike_pos;
uniform sampler2D tone_ramp : filter_linear, repeat_disable;
varying vec3 relative_hit;
varying float hair_height;

void vertex() {
	// Measure along the animated head, independent of camera and scene scale.
	relative_hit=mat3(VIEW_MATRIX)*(strike_pos-(MODEL_MATRIX*vec4(VERTEX,1.)).xyz);
	hair_height = dot(VERTEX - crown, up_axis);
}

void fragment() {
	vec3 n = normalize(NORMAL);
	vec3 key = normalize(vec3(-.81,.59,.46));
	float lit = dot(n,key);
	float view = 1.0-clamp(abs(dot(n,VIEW)),0.,1.);
	float fresnel = view*view*view;
	float rim = fresnel*smoothstep(-.34,.58,n.x+.63*n.y);
	// Two anti-aliased boundaries create three discrete tones in linear light.
	float aa = clamp(fwidth(lit)*.64,.053,.145);
	float mid = smoothstep(-.32-aa,-.32+aa,lit);
	float sun = smoothstep(.29-aa,.29+aa,lit);
	vec3 cloth = mix(vec3(.24,.25,.42),vec3(.63,.65,.81),mid);
	cloth = mix(cloth,vec3(1.06,1.02,1.02),sun);
	// A soft indigo fill under the chin, and a cool rooftop key on the shoulders.
	float sky=clamp(n.y*.45+n.z*.13+.48,0.,1.);
	cloth*=mix(vec3(.73,.75,.96),vec3(1.04,1.025,1.075),sky);
	vec3 base = COLOR.rgb;
	if (fabric == 1) {
		vec3 print_color = texture(print_map,UV,-.32).rgb;
		if (OUTPUT_IS_SRGB) print_color = pow(print_color,vec3(2.2));
		if (skin_mode == 1) {
			// Athletic / Sporty jersey variant
			float lum = dot(print_color, vec3(.299, .587, .114));
			print_color = mix(vec3(lum * .35) + skin_tint.rgb * (.45 + .55 * lum), print_color, .32);
		} else if (skin_mode == 2) {
			// Graduation Obsidian & Gold ceremonial regalia
			float lum = dot(print_color, vec3(.299, .587, .114));
			print_color = mix(vec3(.06, .065, .09), vec3(1.0, .82, .34), smoothstep(.62, .92, lum));
		} else if (skin_mode == 3) {
			// Guest school uniform tint (UTH / UEL)
			float lum = dot(print_color, vec3(.299, .587, .114));
			print_color = mix(skin_tint.rgb * (.28 + .78 * lum), vec3(1.0, .96, .88), smoothstep(.78, .96, lum));
		}
		base *= print_color;
	} else if (fabric == 0 && skin_mode == 2) {
		base = mix(base * .22, vec3(.96, .78, .30), .18);
	} else if (fabric == 3 && skin_mode == 3) {
		float hlum = dot(base, vec3(.299, .587, .114));
		base = mix(base, skin_tint.rgb * (.42 + .65 * hlum), .58);
	}
	vec3 paint = base * cloth;
	if (fabric == 0 || fabric == 1) {
		paint *= mix(vec3(1.),texture(tone_ramp,vec2(.5+.48*lit,.5)).rgb,.36);
		paint += vec3(.004,.005,.012)*mid;
		float hem=smoothstep(.22,.86,n.y);
		paint+=vec3(.011,.019,.038)*hem;
		paint+=vec3(.024,.027,.053)*rim*(.42+sky);
		paint*=.93+.10*mid+.11*max(0.,lit);
		// Cloth sheen at grazing angles, with a filtered knit visible in close-ups.
		paint+=vec3(.016,.021,.04)*view*(.32+sky);
		if(fabric==1){
			vec2 yarn=UV*vec2(485.,305.);
			float coverage=1.-smoothstep(.19,.48,max(fwidth(yarn.x),fwidth(yarn.y)));
			paint*=1.+.047*coverage*sin(yarn.x*6.283)*cos(yarn.y*6.283);
		}
	} else if (fabric == 2) {
		vec3 tone = mix(vec3(.52,.275,.336),vec3(.92,.696,.634),mid);
		vec3 warm = texture(tone_ramp,vec2(.5+.48*lit,.5)).rgb;
		paint = base*mix(mix(tone,vec3(1.09,1.04,.99),sun),warm,.36);
		paint += vec3(.087,.028,.018)*(1.-sky)+vec3(.062,.019,.014)*rim;
	} else if (fabric == 3) {
		// A narrow, broken arc around the crown, with shorter accents at its edge.
		float u = UV.x;
		float strand = sin(17.*u+UV.y*2.)*.54+sin(41.*u-1.7*UV.y)*.24;
		float offset = hair_height-.230-.004*strand+.023*abs(n.x)+.008*n.x;
		float width = .013+.005*strand;
		float filter_width = min(.012,.002+.47*fwidth(offset));
		float band = 1.-smoothstep(width-filter_width,width+filter_width,abs(offset));
		float split = 1.-smoothstep(.0,.005+filter_width,abs(offset-.027));
		float gloss = (band+split*.39)*smoothstep(.025,.71,n.z)*(.38+.32*strand);
		float lock=1.-smoothstep(.0,.048,abs(offset-.015*strand));
		float fibres=sin(83.*u+UV.y*3.)*sin(35.*u-UV.y);
		fibres*=1.-smoothstep(.012,.052,fwidth(u));
		paint = base*mix(mix(vec3(.28,.21,.37),vec3(.77,.67,.81),mid),vec3(1.20,1.08,1.17),sun);
		float sweep=smoothstep(-.155,.245,hair_height);
		paint*=(.66+.43*sweep)*(.975+.115*strand+.069*fibres);
		paint+=mix(vec3(.036,.041,.087),base*.12,.28)*lock*(.6+.38*fibres);
		paint+=vec3(.061,.094,.14)*fresnel*smoothstep(.19,.67,n.y);
		paint+=vec3(.025,.027,.059)*sweep*sky*(.68+.32*strand);
		paint += vec3(.012,.013,.025)*sun;
		vec3 silk=mix(vec3(.148,.17,.247),edge.rgb,.19);
		paint+=silk*gloss*(1.17+.36*fibres);
		paint+=vec3(.18,.245,.46)*fresnel*smoothstep(-.32,.77,n.y+.43*n.x);
		paint += vec3(.116,.054,.041)*fresnel*max(0.,-n.x);
	} else if (fabric == 4) {
		float glint = dot(n,normalize(key+VIEW));
		paint = base * (.32+.48*mid+.31*sun);
		float reflection=1.-smoothstep(.035,.123,abs(n.y+.08));
		paint+=vec3(.32,.40,.54)*smoothstep(.92,.97,glint);
		paint+=vec3(.048,.102,.155)*reflection*(.42+view);
		paint += edge.rgb*fresnel*.24;
	} else if (fabric == 5) {
		// Keep the metal knuckles readable beside the luminous inserts.
		float energy=1.30+.67*flare+.49*pulse;
		paint=base*energy/(1.+base*energy*.47);
		paint*=.71+.29*sun;
	} else if (fabric == 6) {
		paint = base;
	}
	vec3 moon = mix(edge.rgb,vec3(.65,.78,1.),.51);
	float rim_cut=smoothstep(.45,.78,rim);
	paint+=moon*(rim*.155+.18*rim_cut);
	if (fabric==1 || fabric==0 || fabric==3) {
		paint+=vec3(.14,.35,.55)*view*view*smoothstep(-.15,.72,n.y+.71*n.x);
	}
	// Preserve the dark, painted silhouette without another shell pass.
	paint*=1.-smoothstep(.77,.99,view)*(.48-.38*sky);
	float falloff = smoothstep(-.38,.72,n.x*.57-n.y);
	paint += edge.rgb*flare*(.012+.67*rim+.12*falloff*view);
	if(rush) {
		paint += edge.rgb * (0.06 + rim * 1.35);
	} else if(aura > 0.01) {
		float aura_rim = pow(view, 2.6);
		paint += mix(edge.rgb, vec3(1.0, 0.86, 0.36), 0.38) * aura * (0.025 + aura_rim * 1.05);
	}
	float d2=dot(relative_hit,relative_hit);
	float incidence=max(0.,dot(n,relative_hit)*inversesqrt(.01+d2));
	paint+=strike_rgb*(.12+.76*incidence+.22*fresnel)/(1.+d2*.94)*(fabric==4 || fabric==5?.32:1.);
	paint=mix(paint,vec3(1.44,1.55,1.68),flash*(.32+.48*fresnel));
	EMISSION = vec3(.16,.18,.22)*flash;
	ALBEDO = OUTPUT_IS_SRGB ? pow(max(paint,vec3(.0)),vec3(.45455)) : paint;
}
