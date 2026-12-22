shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

uniform vec4 tint : source_color = vec4(0.32, 0.88, 1.0, 0.16);
uniform float clock = 0.0;

void fragment() {
	// Smooth volumetric spotlight cone: soft Fresnel edges + vertical falloff
	float edge = pow(abs(dot(normalize(NORMAL), normalize(VIEW))), 1.65);
	float v_fade = smoothstep(0.0, 0.22, UV.y) * (1.0 - smoothstep(0.55, 1.0, UV.y));
	float shimmer = 0.86 + 0.14 * sin(clock * 2.4 + UV.x * 6.283);
	ALBEDO = tint.rgb * 1.45;
	ALPHA = edge * v_fade * tint.a * shimmer;
}
