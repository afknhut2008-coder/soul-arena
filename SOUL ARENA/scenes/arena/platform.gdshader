shader_type spatial;

uniform vec4 glow_tint : source_color;
uniform vec4 crack = vec4(0.0);
uniform vec4 crack_color : source_color = vec4(0.5, 0.85, 1.0, 1.0);
uniform int stage_theme = 0;
uniform float deadline = 0.0;
uniform float beat = 0.0;
varying vec3 world;

void vertex() {
	world = (MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
}

float line(float d, float width) {
	float aa = clamp(fwidth(d)*0.6,0.002,0.055);
	return 1.0-smoothstep(width-aa,width+aa,abs(d));
}

float hash(vec2 p) {
	return fract(52.982*fract(dot(p,vec2(0.06711,0.00584))));
}

uniform float mood=0.;
uniform vec4 wash:source_color;
void fragment() {
	vec2 p = world.xz;
	float r = length(p);
	float angle = atan(p.y,p.x)/TAU+0.5;
	float wedge = abs(fract(angle*12.0)-0.5);
	float seam = min(abs(r-2.52),min(abs(r-4.8),abs(r-6.3)));
	float edge = line(seam,0.018) + line(r*wedge,0.026)*smoothstep(0.88,1.2,r);
	float steel = 0.88+0.15*hash(vec2(floor(angle*12.0),floor(r*0.4)));
	float grain = hash(floor(p*190.0));
	vec3 base;
	float court_paint = 0.0;
	if (stage_theme == 4) {
		// Nhà Thi Đấu Đa Năng HCMUT: realistic varnished maple hardwood planks + crisp white sports court lines & royal-blue center ring!
		float strip_idx = floor(p.y * 5.6);
		float strip_f = fract(p.y * 5.6);
		float stagger = hash(vec2(strip_idx, 17.0)) * 3.1;
		float board_idx = floor(p.x * 0.65 + stagger);
		float board_f = fract(p.x * 0.65 + stagger);
		float plank_tone = 0.88 + 0.20 * hash(vec2(strip_idx, board_idx));
		float wood_fiber = 0.96 + 0.06 * sin(p.x * 26.0 + hash(vec2(strip_idx, board_idx)) * 12.0 + sin(p.y * 42.0) * 0.8);
		float seam_y = 1.0 - smoothstep(0.0, 0.055, min(strip_f, 1.0 - strip_f));
		float seam_x = 1.0 - smoothstep(0.0, 0.016, min(board_f, 1.0 - board_f));
		float wood_seam = max(seam_y * 0.55, seam_x * 0.45);
		vec3 maple = vec3(0.56, 0.34, 0.165) * plank_tone * wood_fiber;
		maple = mix(maple, vec3(0.24, 0.13, 0.06), wood_seam * 0.65);
		// Royal Bách Khoa Blue court apron (outer sideline r > 6.55) + center court circle tint
		float outer_apron = smoothstep(6.50, 6.58, r);
		float center_ring_fill = smoothstep(1.98, 1.92, r) * smoothstep(1.30, 1.36, r);
		vec3 bk_blue = vec3(0.055, 0.175, 0.42) * (0.94 + 0.08 * grain);
		base = mix(maple, bk_blue, max(outer_apron, center_ring_fill * 0.88));
		// Crisp white painted sports court markings: center circle, mid-court line, inner jump circle, 3-point battle arcs, outer boundary!
		float w_center = line(r - 2.02, 0.036) + line(r - 1.32, 0.022);
		float w_mid = line(p.x, 0.032) * (1.0 - outer_apron);
		float w_bound = line(r - 6.54, 0.048);
		float w_arc = line(r - 4.75, 0.028) * smoothstep(0.35, 0.45, abs(p.x) / max(0.01, r));
		court_paint = min(1.0, w_center + w_mid + w_bound + w_arc);
		base = mix(base, vec3(0.92, 0.95, 0.98), court_paint * 0.92);
		edge = 0.0;
	} else if (stage_theme == 3) {
		// Quảng Trường BK.B6: sunlit warm granite & limestone campus plaza tiles!
		float block_ring = floor(r * 1.25);
		float block_seg = floor(angle * (16.0 + block_ring * 6.0));
		float tile_var = 0.91 + 0.14 * hash(vec2(block_ring, block_seg));
		float grout = line(fract(r * 1.25) - 0.5, 0.014) + line(fract(angle * (16.0 + block_ring * 6.0)) - 0.5, 0.012) * smoothstep(0.7, 1.3, r);
		vec3 stone = mix(vec3(0.36, 0.35, 0.33), vec3(0.45, 0.42, 0.38), smoothstep(0.6, 5.2, r));
		float bk_trim = line(r - 2.48, 0.065) + line(r - 5.72, 0.055);
		base = mix(stone * tile_var * (0.95 + 0.06 * grain), vec3(0.11, 0.25, 0.52), min(1.0, bk_trim) * 0.72);
		edge = grout * 0.42;
	} else if (stage_theme == 1) {
		// Hoàng hôn Hồ Đá: warm sunlit sandstone / basalt plaza with golden-hour stone blocks
		float block_ring = floor(r * 1.15);
		float block_seg = floor(angle * (12.0 + block_ring * 6.0));
		float tile_var = 0.88 + 0.22 * hash(vec2(block_ring, block_seg));
		float grout = line(fract(r * 1.15) - 0.5, 0.016) + line(fract(angle * (12.0 + block_ring * 6.0)) - 0.5, 0.014) * smoothstep(0.8, 1.4, r);
		base = mix(vec3(0.145,0.092,0.068),vec3(0.215,0.132,0.088),smoothstep(0.55,4.2,r));
		base *= tile_var * (0.94 + 0.08 * grain);
		edge = max(edge * 0.65, grout * 0.55);
	} else if (stage_theme == 2) {
		// Hội trường Cyber: glossy obsidian esports LED stage
		base = mix(vec3(0.015,0.024,0.068),vec3(0.032,0.055,0.125),smoothstep(0.55,3.4,r));
		base *= steel * (0.95 + 0.06 * grain);
	} else {
		// Đêm Đô thị Sài Gòn: sleek rain-slick rooftop glass/slate with subtle neon city reflection
		float puddle = smoothstep(0.32, 0.78, sin(p.x * 0.85) * cos(p.y * 0.75) * 0.5 + 0.5);
		base = mix(vec3(0.032,0.055,0.102),vec3(0.064,0.094,0.168),smoothstep(0.55,3.2,r));
		base += mix(vec3(0.018,0.048,0.088), vec3(0.065,0.028,0.075), fract(angle * 3.0)) * puddle * 0.55;
		base *= steel * (0.93 + 0.094 * grain);
	}
	float compass = line(r-1.28,0.008)+line(r-1.36,0.004);
	float notch = line(r-1.32,0.043)*step(0.68,fract(angle*96.0));
	float perimeter = line(r-2.3,0.003)+line(r-5.69,0.011);
	float dash = line(r-2.36,0.029)*step(0.58,fract(angle*120.0));
	float pad = line(r-4.58,0.047)*step(0.73,fract(angle*12.0));
	float fillet = line(seam-0.044,0.009);
	float chevron = line(r-1.93-wedge*1.6,0.015)*(1.0-smoothstep(0.065,0.070,wedge));
	float detail = (stage_theme >= 3) ? 0.0 : min(1.0,compass+notch+dash+perimeter+fillet+chevron+pad);
	if (stage_theme == 2) {
		vec2 g = abs(fract(p*0.9)-0.5);
		float hex_pulse = 0.65 + 0.35 * sin(r * 2.2 - beat * 4.5);
		detail = max(detail, (1.0-smoothstep(0.015,0.052,min(g.x,g.y)))*0.85*hex_pulse);
	}
	vec3 grout_col = (stage_theme == 3) ? vec3(0.18,0.18,0.19) : (stage_theme == 1 ? vec3(0.055,0.032,0.024) : vec3(0.008,0.019,0.031));
	ALBEDO = mix(base, grout_col, min(edge,1.0));
	if (OUTPUT_IS_SRGB) ALBEDO=pow(ALBEDO,vec3(.54));
	ROUGHNESS = stage_theme==4 ? (0.22 + 0.06 * grain - court_paint * 0.04) : (stage_theme==3 ? 0.62+0.10*grain : (stage_theme==1 ? 0.54+0.12*grain : (stage_theme==2 ? 0.14+0.06*grain : 0.21+0.10*grain)));
	METALLIC = stage_theme>=3 ? 0.04 : (stage_theme==1 ? 0.05 : (stage_theme==2 ? 0.52 : 0.34));
	SPECULAR = stage_theme==4 ? 0.68 : (stage_theme==3 ? 0.32 : (stage_theme==1 ? 0.34 : 0.56));
	vec3 stage_base_glow = stage_theme == 1 ? mix(glow_tint.rgb, vec3(1.0, 0.72, 0.32), 0.58) : glow_tint.rgb;
	vec3 line_tint = mix(stage_base_glow, vec3(1.0, 0.26, 0.14), deadline*0.65);
	float beat_boost = stage_theme == 0 ? (1.0 + 0.38 * beat) : (stage_theme == 2 ? (1.18 + 0.25 * beat) : 0.86);
	vec3 em = (stage_theme >= 3) ? (vec3(1.0, 0.98, 0.94) * court_paint * 0.06) : (line_tint*(detail*0.245+0.04*exp(-abs(r-2.18)*8.0))*beat_boost);
	if (crack.z > 0.005) {
		vec2 cp=p-crack.xy;
		float cr=length(cp);
		float ang=atan(cp.y,cp.x);
		float rad=max(0.4,crack.w);
		float zig=sin(ang*7.+cr*4.5)*.14+sin(ang*13.-cr*6.2)*.07;
		float spoke=1.-smoothstep(.04,.16,abs(sin(ang*3.5+zig*4.)));
		float ring_c=1.-smoothstep(.05,.18,abs(cr-rad*.48+zig*.4));
		float fall=(1.-smoothstep(0.,rad,cr))*crack.z;
		float fissure=max(spoke*smoothstep(.08,.35,cr),ring_c*.65)*fall;
		ALBEDO=mix(ALBEDO,vec3(0.01,0.015,0.03),min(0.85,fissure));
		em += crack_color.rgb*(fissure*1.55+fall*0.25/(1.+cr*cr*2.8));
	}
	EMISSION = em;
	if(mood>0.){
		float lum=dot(ALBEDO,vec3(.23,.64,.13));
		ALBEDO=mix(ALBEDO,ALBEDO*.19+wash.rgb*(lum*.50+.011),mood);
	}
}
