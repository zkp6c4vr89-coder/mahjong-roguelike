shader_type canvas_item;
// Fake 3D: the card tilts toward the cursor (up to ~15 degrees on each axis) with a little perspective, and a soft
// sheen band slides across it as the tilt changes. Written for this project (no third-party shader).
uniform vec2 tilt = vec2(0.0);          // -1..1 on each axis, set from the cursor position over the card
uniform vec2 card_size = vec2(132.0, 184.0);
uniform float sheen_amount = 0.0;       // 0 = none, 1 = full (the shimmer finishes use this)
varying vec2 uvn;

void vertex() {
	vec2 p = VERTEX / card_size - 0.5;
	uvn = p + 0.5;
	float px = p.x * (1.0 + tilt.x * p.y * 0.28);
	float py = p.y * (1.0 + tilt.y * p.x * 0.28);
	VERTEX = (vec2(px, py) + 0.5) * card_size;
	VERTEX += vec2(tilt.y * p.y * -6.0, tilt.x * p.x * 6.0);
}

void fragment() {
	float band = abs(fract(uvn.x * 0.9 + uvn.y * 0.5 - tilt.y * 0.6 - tilt.x * 0.4) - 0.5);
	float g = smoothstep(0.22, 0.0, band);
	COLOR.rgb += g * sheen_amount * 0.35 * COLOR.a + abs(tilt.x + tilt.y) * 0.03 * COLOR.a;
}
