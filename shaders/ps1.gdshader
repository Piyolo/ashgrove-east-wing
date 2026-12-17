shader_type spatial;
render_mode cull_back, diffuse_lambert, specular_disabled;

// PS1-style surface: point-filtered albedo + clip-space vertex snapping.
uniform sampler2D albedo_tex : source_color, filter_nearest, repeat_enable;
uniform vec3 tint : source_color = vec3(1.0);
uniform vec3 emission_color : source_color = vec3(0.0);
uniform float emission_energy = 0.0;
uniform float snap_wobble = 1.0;
uniform float uv_scale = 1.0;
uniform float alpha_cut = 0.0;

void vertex() {
	vec4 clip = PROJECTION_MATRIX * MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	if (clip.w > 0.0001) {
		vec2 grid = vec2(240.0, 135.0) * snap_wobble;
		vec2 p = clip.xy / clip.w;
		p = floor(p * grid + 0.5) / grid;
		clip.xy = p * clip.w;
	}
	POSITION = clip;
}

void fragment() {
	vec4 t = texture(albedo_tex, UV * uv_scale);
	if (alpha_cut > 0.0 && t.a < alpha_cut) {
		discard;
	}
	ALBEDO = t.rgb * tint;
	EMISSION = emission_color * emission_energy * (0.35 + 0.65 * t.rgb);
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
}
