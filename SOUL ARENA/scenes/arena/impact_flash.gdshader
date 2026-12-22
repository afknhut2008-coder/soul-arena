shader_type canvas_item;

uniform sampler2D screen_tex : hint_screen_texture, filter_linear;
uniform float amount = 0.0;
uniform float ko_mode = 0.0;
uniform float time_sec = 0.0;
uniform vec4 tint : source_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform float shock = 0.0;
uniform float shock_strength = 0.0;
uniform vec2 shock_center = vec2(0.5, 0.5);

float hash(vec2 p) {
	return fract(sin(dot(floor(p), vec2(41.317, 97.131))) * 43758.5453);
}

void fragment() {
	if (amount <= 0.001 && shock_strength <= 0.001) {
		COLOR = vec4(0.0);
	} else {
		vec2 uv = SCREEN_UV;
		vec2 p = UV - 0.5;
		float r = length(p);
		float a = atan(p.y, p.x);

		// 1. Space-warping radial Shockwave Distortion ring (UTH Container / UEL Gavel / Break / Ultimate)
		float ring_glow = 0.0;
		float ca_amt = amount * (ko_mode > 0.5 ? 0.009 : 0.014) * smoothstep(0.08, 0.55, r);
		if (shock_strength > 0.001) {
			vec2 sp = uv - shock_center;
			// Aspect-aware distance (~16:9)
			vec2 sp_corr = vec2(sp.x * 1.777, sp.y);
			float sr = length(sp_corr);
			float radius = mix(0.04, 0.72, shock);
			float band = exp(-pow((sr - radius) / 0.055, 2.0));
			vec2 dir = sr > 0.001 ? (sp / sr) : vec2(0.0);
			uv -= dir * band * 0.032 * shock_strength;
			ring_glow = band * shock_strength;
			ca_amt += band * 0.009 * shock_strength;
		}

		// 2. Sample screen texture with anime RGB Chromatic Aberration!
		vec2 ca_dir = r > 0.001 ? (p / r) * ca_amt : vec2(ca_amt, 0.0);
		vec3 scene_col;
		scene_col.r = texture(screen_tex, clamp(uv + ca_dir, vec2(0.001), vec2(0.999))).r;
		scene_col.g = texture(screen_tex, clamp(uv, vec2(0.001), vec2(0.999))).g;
		scene_col.b = texture(screen_tex, clamp(uv - ca_dir, vec2(0.001), vec2(0.999))).b;

		// Add luminous shockwave refraction highlight
		vec3 out_col = scene_col + mix(tint.rgb, vec3(1.0), 0.52) * ring_glow * 0.58;

		// 3. Sakuga Impact Frames / Dramatic KO Speedlines overlay
		if (amount > 0.001) {
			float ray = max(0.0, sin(a * 64.0 + floor(time_sec * 30.0) * 1.7));
			ray = pow(ray, 5.0) * smoothstep(0.18, 0.58, r);
			float grain = hash(vec2(a * 48.0, floor(time_sec * 24.0)));
			float streaks = ray * (0.35 + 0.65 * grain);
			if (ko_mode > 0.5) {
				// Dramatic KO dark anime speed-lines & impact vignette
				float vig = smoothstep(0.24, 0.76, r);
				vec3 ko_tint = mix(out_col * 0.52, tint.rgb * 1.35 + vec3(0.55), streaks);
				out_col = mix(out_col, ko_tint, clamp((vig * 0.65 + streaks * 0.78) * amount, 0.0, 0.90));
			} else {
				// Crisp 2-3 frame anime Sakuga Impact Frame (high-contrast B&W + radial speedlines)
				float lum = dot(scene_col, vec3(0.299, 0.587, 0.114));
				float bw = step(0.42, lum + 0.16 * sin(a * 19.0 + time_sec * 60.0));
				float center_burst = 1.0 - smoothstep(0.08, 0.44, r);
				vec3 mono = mix(vec3(0.02, 0.03, 0.07), vec3(0.98, 0.99, 1.0), max(bw * 0.85, center_burst));
				vec3 imp = mix(mono, tint.rgb + vec3(0.45), streaks * 0.68);
				float blend = clamp((0.55 * center_burst + 0.45 * smoothstep(0.22, 0.68, r) + streaks * 0.75) * amount, 0.0, 0.86);
				out_col = mix(out_col, imp, blend);
			}
		}

		COLOR = vec4(out_col, 1.0);
	}
}
