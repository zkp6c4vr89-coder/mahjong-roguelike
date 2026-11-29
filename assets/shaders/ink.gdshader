shader_type canvas_item;
// Ink dropped in water: domain-warped fractal noise (fBm) swirling between three colours. Written for this project.
// It samples on a coarse grid (1/4 resolution) so it reads soft and slightly pixelated, and stays cheap.
uniform vec4 col_a : source_color = vec4(0.09, 0.22, 0.18, 1.0);   // base
uniform vec4 col_b : source_color = vec4(0.04, 0.08, 0.07, 1.0);   // swirl
uniform vec4 col_c : source_color = vec4(0.12, 0.30, 0.24, 1.0);   // accent
uniform vec4 pulse_col : source_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform float pulse : hint_range(0.0, 1.0) = 0.0;
uniform float t = 0.0;      // time from the script, so a speed change never makes the swirl jump

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}
float fbm(vec2 p) {
	float v = 0.0;
	float a = 0.5;
	for (int i = 0; i < 4; i++) {
		v += a * vnoise(p);
		p = p * 2.03 + vec2(1.7, 9.2);
		a *= 0.5;
	}
	return v;
}

void fragment() {
	vec2 grid = vec2(320.0, 180.0);
	vec2 cell = (floor(UV * grid) + 0.5) / grid;
	vec2 uv = cell * vec2(1.78, 1.0) * 2.2;
	vec2 q = vec2(fbm(uv + vec2(0.0, t * 0.10)), fbm(uv + vec2(5.2, 1.3) - t * 0.08));
	vec2 r = vec2(fbm(uv + 3.0 * q + vec2(1.7, 9.2) + t * 0.15), fbm(uv + 3.0 * q + vec2(8.3, 2.8) - t * 0.126));
	float f = fbm(uv + 3.5 * r);
	vec3 c = mix(col_a.rgb, col_b.rgb, clamp(f * f * 3.2, 0.0, 1.0));
	c = mix(c, col_c.rgb, clamp(length(q) * 0.9, 0.0, 1.0) * 0.55);
	c = mix(c, pulse_col.rgb * 0.8, pulse * clamp(f * 1.6, 0.25, 1.0) * 0.55);
	COLOR = vec4(c, 1.0);
}
