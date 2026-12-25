shader_type spatial;
render_mode unshaded, depth_test_disabled, cull_disabled, shadows_disabled, fog_disabled;
// The light on a tourist while the player watches them (scripts/watch.gd), seen through houses.
// custom.x = how solid, custom.y = 1 for somebody inside a building or a bus: a ring instead of a dot
const float LEAST = 0.011;      // never smaller than this part of half the height of the picture
varying vec2 how;

void vertex() {
	how = INSTANCE_CUSTOM.xy;
	vec4 mid = VIEW_MATRIX * vec4(MODEL_MATRIX[3].xyz, 1.0);
	float big = max(length(MODEL_MATRIX[0].xyz), LEAST * (PROJECTION_MATRIX[3][3] == 1.0 ? 1.0 : -mid.z) / PROJECTION_MATRIX[1][1]);
	POSITION = PROJECTION_MATRIX * (mid + vec4(VERTEX.xy * 2.0 * big * 3.0, 0.0, 0.0));      // the glow reaches three times as far as the dot
}

void fragment() {
	vec2 p = (UV - 0.5) * 6.0;
	float r = length(p), e = fwidth(p.x) + 0.001;
	float inside = step(0.5, how.y);
	float dot_ = 1.0 - smoothstep(1.0 - e, 1.0, r);
	float rim = smoothstep(0.7 - e, 0.7, r);
	float hole = inside * (1.0 - smoothstep(0.45 - e, 0.45, r));
	float glow = 0.5 * pow(max(0.0, 1.0 - r / 3.0), 2.0) * (1.0 - 0.6 * inside);
	ALBEDO = mix(vec3(1.0, 0.72, 0.1), vec3(1.0, 0.98, 0.9), rim * dot_ * (1.0 - inside));
	ALPHA = how.x * max(dot_ * (1.0 - hole), glow);
}
