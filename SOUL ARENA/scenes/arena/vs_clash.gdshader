shader_type canvas_item;

uniform vec4 left_col : source_color = vec4(0.27, 0.71, 1.0, 1.0);
uniform vec4 right_col : source_color = vec4(1.0, 0.72, 0.42, 1.0);
uniform float time_sec = 0.0;
uniform float fade = 1.0;
uniform float impact = 0.0;
uniform float slide_norm = 0.0;

float hash(vec2 p) {
	return fract(sin(dot(floor(p), vec2(127.1, 311.7))) * 43758.5453);
}

void fragment() {
	vec2 uv = UV;
	float band = step(0.14, uv.y) * step(uv.y, 0.86);
	if (band < 0.5) {
		COLOR = vec4(0.02, 0.04, 0.09, 0.84 * fade);
	} else {
		// Slanted center divider x(y)
		float skew = (0.5 - uv.y) * 0.14;
		float seam_x = 0.5 + skew;
		float side = step(seam_x, uv.x);
		float local_x = side < 0.5 ? (uv.x + slide_norm) : (uv.x - slide_norm);
		vec3 base_c = mix(left_col.rgb, right_col.rgb, side);

		// Deep comic gradient from outer edge toward glowing clash seam
		float dist_seam = abs(uv.x - seam_x);
		float radial = exp(-dist_seam * 4.2);
		vec3 col = base_c * (0.19 + 0.34 * radial);

		// High-speed fine horizontal anime speedlines rushing inward
		float dir = side < 0.5 ? 1.0 : -1.0;
		float row = floor(uv.y * 190.0);
		float rnd = hash(vec2(row, side * 13.0));
		float wave = fract(local_x * (1.8 + rnd * 2.6) - time_sec * 3.8 * dir + rnd * 7.0);
		float streak = smoothstep(0.72, 0.97, wave) * (0.30 + 0.70 * rnd);
		col += mix(base_c, vec3(1.0), 0.58) * streak * (0.24 + 0.34 * radial);

		// Subtle manga halftone dots near outer corners
		vec2 cell = fract(vec2(uv.x * 58.0, uv.y * 32.0)) - 0.5;
		float dot_m = 1.0 - smoothstep(0.14, 0.24, length(cell));
		col += base_c * dot_m * 0.12 * smoothstep(0.18, 0.48, dist_seam);

		// Electric plasma lightning crackling along diagonal seam
		float bolt = sin(uv.y * 36.0 - time_sec * 24.0) * 0.008 + sin(uv.y * 79.0 + time_sec * 37.0) * 0.004;
		float bolt_d = abs(uv.x - (seam_x + bolt));
		float seam_glow = exp(-dist_seam * 52.0) * (0.75 + 0.65 * impact) + exp(-bolt_d * 180.0) * (0.85 + 0.5 * impact);
		col += mix(vec3(1.0, 0.95, 0.78), vec3(1.0), 0.45) * seam_glow;

		// Top & bottom glowing trim inside the band
		float edge_d = min(uv.y - 0.14, 0.86 - uv.y);
		float rim = exp(-edge_d * 140.0);
		col += mix(base_c, vec3(1.0), 0.42) * rim * 1.1;

		COLOR = vec4(col, 0.95 * fade);
	}
}
