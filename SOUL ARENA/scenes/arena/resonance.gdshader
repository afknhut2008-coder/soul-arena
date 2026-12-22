shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled, shadows_disabled;

uniform float progress = 0.0;
uniform vec4 tint : source_color;
uniform vec4 accent : source_color;
uniform bool veil;
uniform int style;

float hash(float x){
	return fract(sin(x*43.153+8.01)*1527.5);
}

void vertex(){
	POSITION = vec4(VERTEX.xy * 2.0, veil ? 1.0 : CLIP_SPACE_FAR + .000005, 1.0);
}

void fragment(){
	vec2 p = (UV - 0.5) * vec2(VIEWPORT_SIZE.x/VIEWPORT_SIZE.y,1.0);
	float t = progress;
	float rise = smoothstep(0.0,0.75,t);
	float flare = smoothstep(0.74,1.0,t);
	vec3 hue = mix(tint.rgb,accent.rgb,0.42+0.35*sin(3.5*p.x+2.2*t));
	vec3 paint = vec3(0.0);
	float opacity = 1.0;
	if (!veil) {
		// Backlight and concentric fragments behind the head.
		vec2 axis = p - vec2(-0.13,-0.11);
		float r = length(axis);
		float theta = atan(axis.y,axis.x);
		float radius = 0.60-0.19*rise;
		float phase = theta+0.61*t;
		float shape = radius;
		if (style==0) {
			shape += 0.039*step(0.2,cos(24.0*phase));
		} else if (style==1) {
			shape += 0.083*cos(5.0*phase);
		} else {
			float angle = style==2 ? 2.094395 : 1.047198;
			shape *= (style==2?0.77:0.93)/cos(mod(phase+angle*0.5,angle)-angle*0.5);
		}
		float arc = abs(r-shape);
		float dash = smoothstep(0.1,0.13,sin(5.0*theta-5.0*t));
		float sparks = pow(max(0.0,cos(38.0*theta+4.0*t)),64.0);
		float fine = (1.0-smoothstep(0.001,0.003,abs(arc-0.019)));
		float shaft = pow(max(0.0,cos(11.0*theta-2.0*t)),6.0);
		paint = vec3(0.011,0.012,0.045)+hue*(0.042+0.006/(0.012+abs(r-0.28))+0.008/(arc+0.012)+0.076*shaft);
		paint += (hue+0.08)*dash*(1.0-smoothstep(0.001,0.005,arc))*2.0;
		paint += fine*(accent.rgb+vec3(0.39))*0.8;
		paint += hue*sparks*3.0*(1.0-smoothstep(0.008,0.037,arc));
		// A second, slower plane of moving defocused embers.
		vec2 cell = (p + vec2(t*.056,t*.21))*5.2;
		float key = dot(floor(cell),vec2(39.,7.));
		float rr = length(fract(cell)-vec2(.28+.44*hash(key),.28+.44*hash(key+11.)));
		float bokeh = 1.-smoothstep(.028,.14,rr);
		paint += mix(hue,vec3(1.,.66,.42),hash(key+32.))*bokeh*.48*smoothstep(.44,.995,hash(key*2.));
		paint *= 1.0-smoothstep(0.35,1.15,r)*0.82;
	} else {
		// Thin tapered arcs across the foreground, leaving the eye line clear.
		float curve = (style==1?0.1:0.048);
		float wave = p.y-0.32+0.15*p.x+curve*sin(5.1*p.x-4.7*t);
		float upper = p.y+0.49-0.13*p.x+0.08*sin(3.3*p.x+3.6*t);
		float dist = min(abs(wave),abs(upper));
		float streak = 0.004 / (0.003+dist);
		float w = 0.003+0.007*pow(abs(sin(p.x*4.1+4.0*t)),2.0);
		float core = 1.0-smoothstep(w*0.43,w,dist);
		float hairline = 1.0-smoothstep(0.001,0.003,abs(wave-0.053-0.057*sin(4.0*t+p.x*3.9)));
		float x = 0.74-0.49*rise;
		vec2 d = p-vec2(x,0.32-0.15*x-curve*sin(5.1*x-4.7*t));
		float star = 0.007/(length(d)+0.002)+0.026/(length(d*vec2(1.0,21.0))+0.008)+0.016/(length(d*vec2(13.0,1.0))+0.008);
		float dust = 0.0;
		vec2 uv = (p+vec2(t*0.38,t*0.17))*8.0;
		float id = floor(uv.x)+floor(uv.y)*61.0+71.0*float(style);
		vec2 dot_pos = fract(uv)-vec2(0.17+0.64*hash(id),0.17+0.64*hash(id+4.0));
		if (hash(id+3.0)>0.71) {
			float l = length(dot_pos);
			float spark = min(length(dot_pos*vec2(1.0,8.0)),length(dot_pos*vec2(8.0,1.0)));
			dust = (max(0.0,1.0-16.0*l)+max(0.0,1.0-5.4*spark))*pow(abs(sin(id+t*3.0)),2.0);
		}
		paint = mix(hue*1.67,vec3(2.3),clamp(core+star*0.91+dust,0.0,1.0));
		opacity = clamp(streak*1.01+core+star*0.52+dust*(smoothstep(.24,.41,length(p)))+hairline*0.65+0.26*flare*flare,0.0,1.0);
	}
	ALBEDO = paint;
	ALPHA = opacity;
}
