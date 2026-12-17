shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled;

// Purely additive unshaded material (glints, light cones, dust).
uniform sampler2D albedo_tex : source_color, filter_nearest, repeat_enable;
uniform vec4 tint : source_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform float strength = 1.0;

void fragment() {
	vec4 t = texture(albedo_tex, UV);
	ALBEDO = t.rgb * tint.rgb * t.a * tint.a * strength;
	ALPHA = 1.0;
}
