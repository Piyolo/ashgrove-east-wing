shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled;

// Unshaded alpha/additive decal material (decals, glints, light cones, dust).
uniform sampler2D albedo_tex : source_color, filter_nearest, repeat_enable;
uniform vec4 tint : source_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform float alpha = 1.0;
uniform float additive = 0.0;

void fragment() {
	vec4 t = texture(albedo_tex, UV);
	if (additive > 0.5) {
		// additive-ish blend handled with blend_add in the pass below via ALBEDO emission
		ALBEDO = t.rgb * tint.rgb * alpha;
		ALPHA = t.a * alpha;
	} else {
		ALBEDO = t.rgb * tint.rgb;
		ALPHA = t.a * alpha * tint.a;
	}
}
