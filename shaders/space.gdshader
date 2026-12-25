shader_type spatial;
render_mode unshaded, depth_draw_never, cull_disabled;
// Behind the globe: the dark with its stars, and the thin air that glows around the Earth where the sun is. One quad through the middle of the ball.

uniform float edge = 10.0;        // the ball reaches so far on this quad
uniform vec3 sun = vec3(0.0, 0.0, 1.0);      // as the camera sees it
uniform float clock = 0.0;
uniform vec2 turn = vec2(0.0);    // the sky goes round with the globe
varying vec2 at;

void vertex() { at = VERTEX.xy; }

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
vec3 stars(vec2 p, float size) {
	vec2 cell = floor(p / size), q = fract(p / size) - 0.5;
	float h = hash(cell), m = max(0.0, h - 0.86) / 0.14;
	vec2 o = vec2(hash(cell + 7.0), hash(cell + 13.0)) * 0.7 - 0.35;
	float d = length(q - o) * size, r = 0.02 + 0.05 * m * m, blink = 0.75 + 0.25 * sin(clock * (0.6 + 2.0 * hash(cell + 3.0)) + h * 80.0);
	return step(0.86, h) * smoothstep(r, r * 0.35, d) * blink * mix(vec3(0.62, 0.78, 1.0), vec3(1.0, 0.86, 0.66), hash(cell + 21.0)) * (0.35 + m);
}

void fragment() {
	float d = length(at) / edge;
	if (d < 0.985) discard;
	vec2 w = at / max(length(at), 0.001), p = at + turn;
	float lit = smoothstep(-0.55, 0.75, dot(w, sun.xy) + 0.35 * sun.z), out_ = max(d - 1.0, 0.0);
	vec3 c = mix(vec3(0.012, 0.028, 0.085), vec3(0.03, 0.075, 0.2), exp(-out_ * 1.3));
	float milky = exp(-pow((p.y * 0.8 - p.x * 0.55 + 3.0) / 6.5, 2.0));
	c += vec3(0.05, 0.05, 0.115) * milky * 0.55 + stars(p, 0.9) + stars(p * 1.7 + 31.0, 1.0) * (0.5 + 0.6 * milky);
	vec3 air = mix(vec3(0.05, 0.16, 0.5), vec3(0.34, 0.68, 1.0), lit);
	c = mix(c, air, clamp((exp(-out_ * 26.0) * 0.85 + exp(-out_ * 7.0) * 0.34) * mix(0.22, 1.0, lit), 0.0, 1.0));
	ALBEDO = c;
}
