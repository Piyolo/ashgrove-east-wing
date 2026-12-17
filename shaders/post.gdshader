shader_type canvas_item;

// Full-screen CRT / PS1 composite pass over the 480x270 SubViewport texture.
uniform sampler2D src : filter_nearest, repeat_disable;
uniform vec2 low_res = vec2(480.0, 270.0);
uniform float u_time = 0.0;
uniform float u_fear = 0.0;
uniform float u_death = 0.0;
uniform float u_win = 0.0;
uniform float u_fade = 0.0;
uniform float u_exposure = 1.16;
uniform float u_free = 0.0;
uniform float u_ash = 0.0;
uniform float u_vision = 0.0;

float bayer2(vec2 a) {
	a = floor(a);
	return fract(a.x / 2.0 + a.y * a.y * 0.75);
}
float bayer4(vec2 a) {
	return bayer2(0.5 * a) * 0.25 + bayer2(a);
}
float hash21(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

vec3 sample_low(vec2 uv) {
	vec2 px = floor(uv * low_res) + 0.5;
	return texture(src, px / low_res).rgb;
}

void fragment() {
	vec2 uv = UV;
	vec2 px = floor(uv * low_res);
	vec2 c = uv - 0.5;

	// chromatic aberration: subtle always, heavy under fear / death
	float ca = 0.0012 + u_fear * 0.0032 + u_death * 0.014;
	vec3 col;
	col.r = sample_low(uv + c * ca).r;
	col.g = sample_low(uv).g;
	col.b = sample_low(uv - c * ca).b;

	// exposure + cold, slightly desaturated asylum grade
	col *= u_exposure;
	float lum = dot(col, vec3(0.299, 0.587, 0.114));
	col = mix(vec3(lum), col, 0.80 - u_fear * 0.22);
	col *= vec3(0.86, 1.0, 0.95);
	col += vec3(0.0, 0.015, 0.018) * (1.0 - smoothstep(0.0, 0.32, lum));
	// sickly green highlights on bright light, rust red tint under fear
	col = mix(col, col * vec3(1.0, 1.06, 0.94), smoothstep(0.55, 1.0, lum) * 0.6);
	col = mix(col, col * vec3(1.22, 0.8, 0.78), u_fear * 0.5);

	// 15-bit-ish posterize with 4x4 ordered dither in low-res screen space
	float levels = 30.0 - u_fear * 10.0;
	col = floor(col * levels + bayer4(px)) / levels;

	// scanlines on alternate low-res rows + faint rolling interference bar
	float scan = mix(0.9, 1.0, step(0.5, fract(px.y * 0.5)));
	float roll = 1.0 + 0.035 * smoothstep(0.96, 1.0, fract(uv.y + u_time * 0.06));
	col *= scan * roll;

	// film / VHS grain
	float n1 = hash21(px + vec2(floor(u_time * 24.0) * 17.0, 3.0));
	float n2 = hash21(floor(uv * low_res * 0.5) + vec2(floor(u_time * 13.0) * 5.0, 7.0));
	col += (n1 - 0.5) * (0.05 + u_fear * 0.035) + (n2 - 0.5) * 0.015;

	// vignette: heavy darkness at the edges, closing in with fear
	vec2 vc = c * vec2(1.02, 1.22);
	float vig = smoothstep(0.86 - u_fear * 0.14, 0.24 - u_fear * 0.06, length(vc));
	col *= mix(0.46, 1.0, vig);

	// death red wash
	col = mix(col, col * vec3(1.55, 0.22, 0.18) + vec3(0.2, 0.0, 0.0), u_death * 0.85);
	// win endings: pale fade (leave), warm gold (free), ember wash (ashes)
	col = mix(col, vec3(0.84, 0.92, 0.86), u_win);
	col = mix(col, col * vec3(1.16, 1.02, 0.78) + vec3(0.08, 0.06, 0.02), u_free * 0.7);
	col = mix(col, col * vec3(1.35, 0.62, 0.36) + vec3(0.12, 0.02, 0.0), u_ash * 0.72);
	// vision / tape: cold desaturated memory grade
	float v_lum = dot(col, vec3(0.299, 0.587, 0.114));
	col = mix(col, vec3(v_lum) * vec3(0.78, 0.88, 0.95) + vec3(0.02, 0.03, 0.04), u_vision * 0.8);
	col = mix(col, col * 0.72, u_vision * 0.5);
	// black fade
	col *= (1.0 - u_fade);

	COLOR = vec4(clamp(col, 0.0, 1.0), 1.0);
}
