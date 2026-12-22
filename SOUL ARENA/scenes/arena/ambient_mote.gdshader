shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

uniform int stage_theme = 0;
uniform float clock = 0.0;
uniform vec4 tint : source_color = vec4(0.65, 0.86, 1.0, 0.72);
varying float inst_id;

void vertex() {
	inst_id = float(INSTANCE_ID);
	// Billboard quad facing camera while keeping per-instance scale
	vec3 sx = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz));
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(
		INV_VIEW_MATRIX[0] * sx.x,
		INV_VIEW_MATRIX[1] * sx.y,
		INV_VIEW_MATRIX[2] * sx.z,
		MODEL_MATRIX[3]
	);
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float a = 0.0;
	vec3 col = tint.rgb;
	float twinkle = 0.65 + 0.35 * sin(clock * 3.8 + inst_id * 1.9);

	if (stage_theme == 0) {
		// Saigon Neon Night: mix of slanted neon rain streaks & soft city bokeh orbs
		if (mod(inst_id, 3.0) < 2.0) {
			// Crisp slanted rain streak (14 deg tilt)
			vec2 rp = vec2(p.x * 0.97 + p.y * 0.24, -p.x * 0.24 + p.y * 0.97);
			float streak = exp(-abs(rp.x) * 14.0) * (1.0 - smoothstep(0.15, 0.98, abs(rp.y)));
			a = streak * 0.62;
			col = mix(vec3(0.45, 0.82, 1.0), vec3(0.88, 0.65, 1.0), fract(inst_id * 0.37));
		} else {
			// Soft dreamy circular bokeh orb
			float orb = 1.0 - smoothstep(0.18, 0.92, r);
			a = orb * orb * 0.72 * twinkle;
			col = mix(tint.rgb, vec3(1.0, 0.86, 0.65), fract(inst_id * 0.61));
		}
	} else if (stage_theme == 1) {
		// Ho Da Sunset: fluttering golden-coral autumn petals + Makoto Shinkai sunset bokeh
		if (mod(inst_id, 2.0) < 1.0) {
			float ang = clock * 1.6 + inst_id * 2.3;
			float ca = cos(ang);
			float sa = sin(ang);
			vec2 lp = vec2(p.x * ca - p.y * sa, p.x * sa + p.y * ca);
			// Graceful tapered petal silhouette
			float petal = 1.0 - smoothstep(0.18, 0.72, length(vec2(lp.x * 1.75, lp.y * 0.95)));
			a = petal * 0.85;
			col = mix(vec3(1.0, 0.66, 0.28), vec3(1.0, 0.44, 0.38), fract(inst_id * 0.43));
		} else {
			// Warm golden-hour bokeh lens orb with soft bright rim
			float core = 1.0 - smoothstep(0.0, 0.88, r);
			float rim = exp(-abs(r - 0.62) * 10.0) * 0.45;
			a = (core * 0.55 + rim) * 0.78 * twinkle;
			col = mix(vec3(1.0, 0.84, 0.46), vec3(1.0, 0.62, 0.42), fract(inst_id * 0.29));
		}
	} else {
		// Cyber E-Sports: sharp glowing diamond data-sparks + radiant bokeh core
		float dia = 1.0 - smoothstep(0.08, 0.78, abs(p.x) + abs(p.y));
		float halo = exp(-r * r * 5.2) * 0.72;
		a = clamp(dia * 0.85 + halo, 0.0, 1.0) * twinkle;
		col = mix(tint.rgb, vec3(0.85, 0.98, 1.0), dia * 0.65);
	}

	ALBEDO = col * 1.35;
	ALPHA = clamp(a * tint.a, 0.0, 1.0);
}
