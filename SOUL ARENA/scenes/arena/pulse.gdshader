shader_type spatial;
render_mode blend_add, unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

uniform float age;
uniform vec3 impact;
uniform vec3 origin;
varying float power;
varying float variety;

mat2 spin(float a) {
	return mat2(vec2(cos(a),sin(a)),vec2(-sin(a),cos(a)));
}

void vertex() {
	float t = age;
	float burst = 1.0 - pow(max(0.0,1.0-t),4.0);
	int mode = int(round(UV2.x));
	float seed = UV2.y;
	variety = float(mode);
	power = 1.0 - smoothstep(0.39,1.0,t);
	if (mode == 1) {
		// The calligraphic seal closes around the victim.
		VERTEX -= impact;
		VERTEX.xz = spin(t*seed) * VERTEX.xz * (0.48+0.59*burst);
		VERTEX.y += t*0.20;
		VERTEX += impact;
	} else if (mode == 2) {
		VERTEX.xz *= 0.23+burst*0.84;
		VERTEX.xz = spin(t*seed) * VERTEX.xz;
	} else if (mode == 3 || mode == 8) {
		// Each moving spark carries a separate path in its tangent.
		float flight = t*(1.0+seed*0.45);
		VERTEX += TANGENT * flight * (1.2+seed*2.9);
		VERTEX.y -= (mode==3 ? 2.7 : 0.45)*flight*flight;
		power *= 1.0-smoothstep(0.32,1.0,flight);
	} else if (mode == 4) {
		VERTEX = impact + (VERTEX-impact)*(0.46+burst*0.75);
		power = 1.0-smoothstep(0.03,0.55,t);
	} else if (mode == 5) {
		VERTEX -= impact;
		VERTEX.xy = spin(t*seed) * VERTEX.xy * (0.8+0.2*burst);
		VERTEX += impact;
	} else if (mode == 6) {
		VERTEX -= impact;
		VERTEX.xz = spin(seed*t) * VERTEX.xz;
		VERTEX += impact;
		power *= 0.78+0.22*sin(64.0*t+seed);
	} else if (mode == 7) {
		power *= 0.86+0.14*cos(56.0*t+seed);
	} else if (mode == 9) {
		VERTEX -= origin;
		VERTEX.xz = spin((burst-0.5)*seed) * VERTEX.xz;
		VERTEX += origin;
	} else if (mode == 10) {
		power = 0.5+0.45*t;
	} else if (mode == 12) {
		VERTEX -= (impact-origin)*.72*smoothstep(.03,.88,t)*clamp(dot(VERTEX-origin,normalize(impact-origin))/max(.1,length(impact-origin)),.0,1.);
	} else if (mode == 13 || mode == 14) {
		VERTEX -= impact;
		VERTEX.xz = spin(t*seed) * VERTEX.xz * (.59+.41*smoothstep(.0,.1,t));
		VERTEX += impact;
		power = (1.-smoothstep(.81,1.,t))*(.66+.29*cos(t*(mode==13?12.:23.64)));
	} else if (mode == 15) {
		VERTEX += (impact-origin)*(.29*t-.12);
		power *= .68+.32*sin(t*41.+seed);
	} else if (mode == 21 || mode == 22) {
		VERTEX=impact+(VERTEX-impact)*(.86+.16*burst);
		VERTEX.y+=t*seed*.24;
	} else if (mode == 16) {
		VERTEX = origin+(VERTEX-origin)*(.42+.61*burst);
	} else if (mode == 17) {
		vec2 hub=vec2(0.,1.27);
		float delay=smoothstep(seed*.21,.84,t);
		VERTEX.xz=hub+(VERTEX.xz-hub)*(.12+1.11*sqrt(delay));
		power*=smoothstep(seed*.21,seed*.21+.09,t);
	} else if (mode == 18) {
		vec3 rel=VERTEX-impact;
		float q=fract(t*1.3+seed);
		rel.xy=spin(q*2.8)*rel.xy;
		VERTEX=impact+rel*(1.-q);
		power*=sin(q*PI);
	} else if (mode == 19 || mode == 20) {
		float travel=mode==19?burst:1.-burst;
		VERTEX+=TANGENT*travel*(.49+.67*fract(seed));
		VERTEX.x+=.07*step(.77,fract(seed*7.46+floor(t*19.)*.47));
		power*=.75+.25*sin(seed+21.*t);
	} else if (mode >= 23) {
		float phase = clamp((t-seed)*1.81,0.,1.);
		float front = 1.-pow(1.-phase,3.);
		VERTEX = impact + (VERTEX-impact)*(.24+.89*front);
		power = (1.-smoothstep(.23,1.,phase))*smoothstep(-.03,.08,t-seed);
		if (mode==24) VERTEX.y += .32*phase;
	} else if (mode == 11) {
		VERTEX = origin + (VERTEX-origin)*(1.0-t);
		power = sin(t*PI);
	}
}

void fragment() {
	float r = abs(UV.y);
	float halo = pow(1.0-clamp(r,0.0,1.0),3.0);
	float core = 1.0 - smoothstep(0.014,0.14+min(fwidth(UV.y)*0.32,0.26),r);
	float intensity = COLOR.a * power;
	float sweep = 1.0;
	if (variety == 9.0) {
		sweep = smoothstep(0.0,0.42,UV.x) * (1.0-smoothstep(0.87,1.0,UV.x));
	}
	if (variety == 7.0) {
		sweep = 0.55+0.64*pow(max(0.0,cos(12.0*UV.x-age*18.0)),8.0);
	}
	ALBEDO = COLOR.rgb * (0.85*halo+1.3*core) + vec3(0.74,0.83,1.0) * (0.47*core*core);
	if (variety == 22.0 || variety == 21.0) {
		float brush=1.-smoothstep(.08,.64,r);
		ALBEDO=COLOR.rgb*(.75*brush+1.1*halo)+vec3(.57,.25,.039)*core;
	}
	if (variety>=23.) {
		float crest=1.-smoothstep(.07,.24,r);
		float veil=(1.-r)*(1.-r);
		float filament=1.-smoothstep(.025,.108,abs(r-.62));
		float bias=UV.x-age*.93;
		if(variety==24.) {
			crest*=.68+.32*sin(UV.y*18.+bias*8.);
			sweep*=smoothstep(-.54,.06,bias);
		} else if(variety==26.) {
			veil*=step(.26,fract(bias*9.+floor(UV.y*6.)*.38));
			filament*=step(.5,fract(bias*11.));
		} else if(variety==25.) {
			veil+=.34*step(0.,UV.y)*(1.-r);
			sweep*=smoothstep(.0,.42,UV.x);
		}
		ALBEDO=COLOR.rgb*(1.09*veil+.64*crest+.36*filament)+vec3(.78,.87,1.)*core*.63;
	}
	ALPHA = clamp(intensity*sweep,0.0,1.0);
}
