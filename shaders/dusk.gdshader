shader_type spatial;
render_mode unshaded, depth_test_disabled, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
// Darkens the whole picture while the player watches the tourists (scripts/watch.gd): a square of 2 x 2 right in front of the camera
uniform float solid = 0.0;

void vertex() { POSITION = vec4(VERTEX.xy, 0.5, 1.0); }

void fragment() {
	ALBEDO = vec3(0.07, 0.06, 0.14);
	ALPHA = solid;
}
