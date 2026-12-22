shader_type spatial;
render_mode unshaded, fog_disabled;
uniform vec4 glow_tint:source_color;
uniform vec4 strike_color:source_color;
uniform vec3 strike;
uniform vec4 crack = vec4(0.0);
uniform vec4 crack_color : source_color = vec4(0.5, 0.85, 1.0, 1.0);
uniform int stage_theme = 0;
uniform float deadline = 0.0;
uniform float beat = 0.0;
uniform float mood;
uniform vec4 wash:source_color;
varying vec2 p;

void vertex(){
	p=(MODEL_MATRIX*vec4(VERTEX,1.)).xz;
}
float trace(float d,float w,float aa){
	return 1.-smoothstep(w-aa,w+aa,abs(d));
}
void fragment(){
	float r=length(p);
	float aa=clamp(fwidth(r)*.55,.003,.052);
	vec2 s=abs(p);
	float joint=min(min(s.x,s.y),min(abs(.866025*s.x-.5*s.y),abs(.5*s.x-.866025*s.y)));
	float rail=min(abs(r-2.52),min(abs(r-4.8),abs(r-6.3)));
	float joint_mask=trace(joint,.022,aa)*smoothstep(.95,1.2,r);
	float grain=fract(52.982*fract(dot(floor(p*165.),vec2(.06711,.00584))));
	vec3 base;
	if (stage_theme == 4) {
		// Nhà Thi Đấu Đa Năng HCMUT (Mobile/Web): varnished maple hardwood planks + royal-blue center & apron + white court lines!
		float strip_idx = floor(p.y * 5.6);
		float strip_f = fract(p.y * 5.6);
		float stagger = fract(52.982 * fract(strip_idx * 0.137)) * 3.1;
		float board_idx = floor(p.x * 0.65 + stagger);
		float board_f = fract(p.x * 0.65 + stagger);
		float plank_tone = 0.90 + 0.18 * fract(52.982 * fract(dot(vec2(strip_idx, board_idx), vec2(0.06711, 0.00584))));
		float wood_seam = max((1.0 - smoothstep(0.0, 0.055, min(strip_f, 1.0 - strip_f))) * 0.5, (1.0 - smoothstep(0.0, 0.018, min(board_f, 1.0 - board_f))) * 0.4);
		vec3 maple = vec3(0.76, 0.53, 0.31) * plank_tone * (0.96 + 0.05 * sin(p.x * 24.0 + strip_idx));
		maple = mix(maple, vec3(0.38, 0.23, 0.11), wood_seam * 0.6);
		float outer_apron = smoothstep(6.50, 6.58, r);
		float center_ring_fill = smoothstep(1.98, 1.92, r) * smoothstep(1.30, 1.36, r);
		vec3 bk_blue = vec3(0.12, 0.32, 0.64) * (0.95 + 0.06 * grain);
		base = mix(maple, bk_blue, max(outer_apron, center_ring_fill * 0.85));
		float w_lines = min(1.0, trace(r - 2.02, 0.036, aa) + trace(r - 1.32, 0.022, aa) + trace(p.x, 0.032, aa) * (1.0 - outer_apron) + trace(r - 6.54, 0.048, aa) + trace(r - 4.75, 0.028, aa) * smoothstep(0.35, 0.45, abs(p.x) / max(0.01, r)));
		base = mix(base, vec3(0.96, 0.98, 1.0), w_lines * 0.92);
	} else if (stage_theme == 3) {
		// Quảng Trường BK.B6 (Mobile/Web): sunlit granite campus plaza tiles!
		float ring_tile = trace(fract(r * 1.25) - 0.5, 0.016, aa);
		vec3 stone = mix(vec3(0.56, 0.55, 0.52), vec3(0.64, 0.61, 0.57), smoothstep(0.8, 5.0, r));
		float bk_trim = min(1.0, trace(r - 2.48, 0.065, aa) + trace(r - 5.72, 0.055, aa));
		base = mix(stone * (0.95 + 0.06 * grain - 0.18 * max(joint_mask * 0.6, ring_tile * 0.5)), vec3(0.18, 0.38, 0.72), bk_trim * 0.72);
	} else if (stage_theme == 1) {
		// Hoàng hôn Hồ Đá: warm sandstone & golden-hour sunset stone plaza
		float ring_tile=trace(fract(r*1.15)-.5,.018,aa);
		base=mix(vec3(.34,.24,.19),vec3(.45,.31,.23),smoothstep(.9,4.3,r));
		base*=.93+.09*grain-.32*max(joint_mask*.7,max(trace(rail,.026,aa),ring_tile*.5));
	} else if (stage_theme == 2) {
		// Hội trường Cyber: deep reflective obsidian & combo-synced luminous holo grid
		vec2 grid=abs(fract(p*.9)-.5);
		float gl=1.-smoothstep(.02,.06,min(grid.x,grid.y));
		base=mix(vec3(.06,.08,.17),vec3(.10,.14,.27),smoothstep(.9,4.6,r));
		base+=mix(vec3(.08,.34,.56),glow_tint.rgb*.55,.55)*gl*(.44+.26*smoothstep(6.,1.,r))*(.92+.18*beat);
		base*=.96+.04*grain-.35*trace(rail,.022,aa);
	} else {
		// Đêm Đô thị Sài Gòn: rain-slick rooftop neon reflection
		float puddle=smoothstep(.32,.78,sin(p.x*.85)*cos(p.y*.75)*.5+.5);
		base=mix(vec3(.165,.22,.31),vec3(.245,.315,.44),smoothstep(.9,4.3,r));
		base+=vec3(.04,.09,.16)*puddle;
		base*=.955+.062*grain-.48*max(joint_mask,trace(rail,.024,aa));
	}
	vec2 v=normalize(CAMERA_POSITION_WORLD.xz-p+vec2(.00001));
	float shimmer=clamp(dot(v,vec2(-.515,.857)),0.,1.);
	shimmer*=shimmer; shimmer*=shimmer;
	vec3 shim_col=stage_theme==4?vec3(.24,.21,.16):(stage_theme==3?vec3(.14,.14,.13):(stage_theme==1?vec3(.28,.16,.07):(stage_theme==2?vec3(.08,.18,.28):vec3(.095,.115,.165))));
	base+=shim_col*shimmer*(.72+.28*grain);
	if (stage_theme < 3) {
		float d=min(abs(r-2.18),abs(r-5.7));
		float marks=trace(r-1.32,.018,aa)+trace(rail-.06,.01,aa);
		marks+=trace(r-2.33,.027,aa)*step(.6,fract(joint*8.));
		vec3 stage_glow=stage_theme==1?mix(glow_tint.rgb,vec3(1.,.74,.34),.56):glow_tint.rgb;
		vec3 line_tint=mix(stage_glow,vec3(1.,.28,.16),deadline*.65);
		float beat_mul=stage_theme==0?(1.+.26*beat):(stage_theme==2?(1.15+.18*beat):.88);
		base+=line_tint*(.31*marks+.5*trace(d,.019,aa)+.16/(1.+d*d*98.))*beat_mul;
	}
	if (crack.z > 0.005) {
		vec2 cp=p-crack.xy;
		float cr=length(cp);
		float ang=atan(cp.y,cp.x);
		float rad=max(.4,crack.w);
		float zig=sin(ang*7.+cr*4.5)*.14+sin(ang*13.-cr*6.2)*.07;
		float spoke=1.-smoothstep(.04,.16,abs(sin(ang*3.5+zig*4.)));
		float ring_c=1.-smoothstep(.05,.18,abs(cr-rad*.48+zig*.4));
		float fall=(1.-smoothstep(0.,rad,cr))*crack.z;
		float fissure=max(spoke*smoothstep(.08,.35,cr),ring_c*.65)*fall;
		base=mix(base,vec3(.02,.03,.06),min(.8,fissure*.9));
		base+=crack_color.rgb*(fissure*1.45+fall*.22/(1.+cr*cr*2.8));
	}
	if(strike.z>0.001) {
		vec2 offset=p-strike.xy;
		float along=dot(offset,v);
		float across=dot(offset,vec2(-v.y,v.x));
		float reflection=1./(1.+across*across*6.+along*along*.58);
		base+=strike_color.rgb*strike.z*(.68/(1.+dot(offset,offset)*2.)+reflection*(.42+.41*grain));
	}
	ALBEDO=base*mix(vec3(1.),vec3(.44)+wash.rgb*.08,mood);
}
