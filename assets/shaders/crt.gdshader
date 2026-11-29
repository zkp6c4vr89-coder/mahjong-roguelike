shader_type canvas_item;
// The CRT finish over everything: scanlines (2 px dark bands every 4 px), slight barrel curve, vignette,
// colour fringing at the edges, a soft bloom on bright text, a roll line every 6 s and a +-2% flicker.
uniform sampler2D screen_tex : hint_screen_texture, filter_linear, repeat_disable;
uniform vec2 res = vec2(1280.0, 720.0);
uniform float scan_strength = 0.15;
uniform float curve = 0.02;
uniform float vignette = 0.40;
uniform float fringe = 1.0;
uniform float animate = 1.0;      // 0 turns off the roll line and the flicker (Reduced motion)

void fragment() {
	vec2 uv = SCREEN_UV;
	vec2 cc = uv - 0.5;
	float r2 = dot(cc, cc);
	vec2 duv = 0.5 + cc * (1.0 + curve * r2 * 4.0);
	float edge = length(cc) * 2.0;
	vec2 dir = normalize(cc + vec2(0.0001)) * fringe / res * edge;
	vec3 col;
	col.r = texture(screen_tex, duv + dir).r;
	col.g = texture(screen_tex, duv).g;
	col.b = texture(screen_tex, duv - dir).b;
	// soft bloom: a cheap 4-tap average, only the bright part is added back
	vec2 px = 3.0 / res;
	vec3 bl = (texture(screen_tex, duv + vec2(px.x, 0.0)).rgb + texture(screen_tex, duv - vec2(px.x, 0.0)).rgb
		+ texture(screen_tex, duv + vec2(0.0, px.y)).rgb + texture(screen_tex, duv - vec2(0.0, px.y)).rgb) * 0.25;
	col += max(bl - vec3(0.72), vec3(0.0)) * 0.6;
	// scanlines on the 720-line virtual screen
	float y = uv.y * res.y;
	float band = 1.0 - step(2.0, mod(floor(y), 4.0));
	col *= 1.0 - scan_strength * band;
	// vignette to 40% at the corners
	col *= 1.0 - vignette * smoothstep(0.35, 0.8, length(cc) * 1.25);
	if (animate > 0.5) {
		float roll = 1.0 - fract(TIME / 6.0);
		col += vec3(0.03) * smoothstep(0.05, 0.0, abs(uv.y - roll));
		col *= 1.0 + 0.02 * sin(TIME * 31.0) * sin(TIME * 7.3);
	}
	COLOR = vec4(col, 1.0);
}
