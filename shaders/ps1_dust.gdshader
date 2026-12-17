shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled;

// Camera-facing drifting dust motes (one quad per mote, base position in VERTEX,
// corner offset in UV, slow drift seed in UV2.x). Mirrors the WebGL build's
// THREE.Points dust cloud.
uniform sampler2D albedo_tex : source_color, filter_nearest, repeat_disable;
uniform float size = 0.03;
uniform float alpha = 0.26;
uniform vec3 tint : source_color = vec3(0.75, 0.83, 0.78);

void vertex() {
	float s = UV2.x;
	vec3 center = VERTEX + vec3(
		sin(TIME * 0.17 + s) * 0.35,
		sin(TIME * 0.23 + s * 1.7) * 0.22,
		cos(TIME * 0.19 + s * 0.7) * 0.30);
	vec4 vc = VIEW_MATRIX * vec4(center, 1.0);
	vc.xy += vec2(UV.x - 0.5, 0.5 - UV.y) * size;
	POSITION = PROJECTION_MATRIX * vc;
}

void fragment() {
	vec4 t = texture(albedo_tex, UV);
	ALBEDO = t.rgb * tint;
	ALPHA = t.a * alpha;
}
