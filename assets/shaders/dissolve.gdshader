shader_type canvas_item;
// Burns an object away: noise holes grow with `progress` (0 to 1) and a glowing edge eats along them.
// Run progress backwards to burn something in. Noise is in screen space so every draw call of one object agrees.
uniform float progress : hint_range(0.0, 1.0) = 0.0;
uniform vec4 edge_color : source_color = vec4(1.0, 0.5, 0.1, 1.0);
uniform float edge_width = 0.1;
uniform float seed = 0.0;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

void fragment() {
	vec2 q = FRAGCOORD.xy * 0.06 + vec2(seed * 13.0, seed * 7.0);
	float n = vnoise(q) * 0.6 + vnoise(q * 2.7) * 0.4;
	float p = progress * (1.0 + edge_width);
	if (n < p - edge_width) {
		COLOR.a = 0.0;
	} else if (n < p) {
		float k = (p - n) / edge_width;
		COLOR.rgb = mix(COLOR.rgb, edge_color.rgb * 1.4, clamp(k + 0.35, 0.0, 1.0));
	}
}
