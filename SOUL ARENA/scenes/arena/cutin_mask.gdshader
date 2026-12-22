shader_type canvas_item;

uniform vec4 accent : source_color = vec4(0.32, 0.85, 1.0, 1.0);
uniform vec2 crop_v = vec2(0.0, 1.0);
uniform float clock = 0.0;
uniform float alpha_mul = 1.0;

void fragment() {
	// Remap texture UV.y into visible strip coordinates [0..1]
	float ny = (UV.y - crop_v.x) / max(0.001, crop_v.y - crop_v.x);
	// Persona-5 style slanted high-speed Cut-In blade mask inside the visible strip!
	float top_y = mix(0.11, 0.02, UV.x);
	float bot_y = mix(0.98, 0.78, UV.x);
	float in_top = smoothstep(top_y - 0.012, top_y + 0.012, ny);
	float in_bot = 1.0 - smoothstep(bot_y - 0.012, bot_y + 0.012, ny);
	float mask = in_top * in_bot;

	vec4 tex = texture(TEXTURE, UV);
	// Sweeping eye flash gleam
	float sweep = exp(-pow((UV.x - fract(clock * 2.1)) * 7.5, 2.0)) * 0.28;
	// Glowing white-tinted accent border right along the slanted top & bottom blade edges
	float border_top = exp(-abs(ny - top_y) * 52.0);
	float border_bot = exp(-abs(ny - bot_y) * 52.0);
	float border = clamp(border_top + border_bot, 0.0, 1.5);
	float dark_outline = (exp(-abs(ny - (top_y - 0.018)) * 75.0) + exp(-abs(ny - (bot_y + 0.018)) * 75.0)) * 0.75;

	vec3 col = tex.rgb * (1.06 + sweep);
	col = mix(col, vec3(0.02, 0.05, 0.12), dark_outline * (1.0 - mask));
	col += mix(accent.rgb, vec3(1.0), 0.50) * border * 1.15;
	float out_a = clamp(mask + border * 0.65 + dark_outline * 0.45, 0.0, 1.0) * alpha_mul;
	COLOR = vec4(col, out_a);
}
