shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_mix;

// Godot 4 Compatibility (WebGL2) Anime Erosion VFX Shader
// Supports MeshInstance3D slash arcs, impact stars, and particle ribbons.

uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
uniform sampler2D mask_tex : source_color, repeat_disable, filter_linear_mipmap;
uniform vec4 core_color : source_color = vec4(1.0, 0.98, 0.94, 1.0);
uniform vec4 edge_color : source_color = vec4(0.10, 0.78, 1.0, 1.0);
uniform float erosion_progress : hint_range(0.0, 1.0) = 0.0;
uniform vec2 uv_scroll_speed = vec2(0.45, -0.25);
uniform float emission_strength : hint_range(0.0, 16.0) = 3.0;
uniform float edge_width : hint_range(0.01, 0.5) = 0.18;
uniform float edge_softness : hint_range(0.005, 0.25) = 0.045;
uniform bool ink_frame = false;

void fragment() {
	vec2 scrolled_uv = UV + uv_scroll_speed * TIME;
	float noise_val = texture(noise_tex, scrolled_uv).r;
	vec4 mask_sample = texture(mask_tex, UV);

	// Preserve crisp white core while modulating outer trails with seamless fire-cloud noise
	float mask_luma = max(mask_sample.r, max(mask_sample.g, mask_sample.b));
	float erode_pattern = mix(noise_val, mask_luma, 0.35) * mask_sample.a;

	// Remap erosion_progress: 0.0 = fully intact, 1.0 = completely dissolved
	float cutoff = mix(-edge_softness, 1.0 + edge_width, erosion_progress);
	float alpha_erode = smoothstep(cutoff, cutoff + edge_softness, erode_pattern);
	float final_alpha = clamp(alpha_erode * mask_sample.a * COLOR.a, 0.0, 1.0);

	// Core vs glowing edge blend (inner hot spine stays core_color, eroded edge turns edge_color)
	float core_band = smoothstep(cutoff + edge_softness, cutoff + edge_softness + edge_width, erode_pattern);
	float core_weight = core_band * smoothstep(0.62, 1.0, mask_luma * mask_sample.a) * (.36+.56*noise_val);
	vec3 base_rgb = mix(edge_color.rgb, core_color.rgb, core_weight);

	// Hot ember rim boost along the active erosion edge
	float burn_rim = (1.0 - core_band) * alpha_erode * step(0.001, erosion_progress);
	vec3 final_rgb = (base_rgb + edge_color.rgb * burn_rim * 0.45) * COLOR.rgb;

	// WebGL2 Compatibility unshaded outputs ALBEDO directly as radiance
	float energy = emission_strength * max(final_rgb.r,max(final_rgb.g,final_rgb.b));
	ALBEDO = final_rgb * min(emission_strength,1.12);
	EMISSION = final_rgb * smoothstep(1.15,1.7,energy) * .58;
	if (ink_frame) {
		float contour = smoothstep(.045,.12,mask_sample.a)*(1.-smoothstep(.14,.24,mask_sample.a));
		ALBEDO = mix(ALBEDO,vec3(.023,.009,.066),contour);
		EMISSION *= 1.-contour;
		final_alpha = max(final_alpha,contour*.96);
	}
	ALPHA = final_alpha;
}
