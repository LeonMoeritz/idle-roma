shader_type spatial;
render_mode cull_back, unshaded, fog_disabled, shadows_disabled;
// A cloud far behind the city (scripts/firmament.gd). INSTANCE_CUSTOM = how high it stands (sine), how much of it there is, -, -
global uniform vec3 g_haze;
uniform vec3 lit = vec3(1.0);        // the side towards the sun, on screen
uniform vec3 shade = vec3(0.7, 0.75, 0.85);
uniform vec3 orb = vec3(0.0, 1.0, 0.0);
varying flat vec3 tone;

vec3 encode(vec3 v) { return pow(max(v, vec3(0.0)), vec3(1.0 / 2.2)); }
void vertex() {
	VERTEX *= INSTANCE_CUSTOM.y;
	vec3 n = normalize(mat3(MODEL_MATRIX) * NORMAL);
	float sun = clamp(0.5 + 0.42 * dot(n, orb) + 0.22 * n.y, 0.0, 1.0);
	tone = mix(encode(g_haze), mix(shade, lit, sun), 0.32 + 0.6 * smoothstep(0.0, 0.3, INSTANCE_CUSTOM.x));
}
void fragment() { ALBEDO = tone; }
