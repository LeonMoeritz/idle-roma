// The lamps of the traffic lights (scripts/signals.gd). Close to the camera they are gone together with the pole that carries them.
shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled;
global uniform vec3 g_near;
varying vec3 tint;
void vertex() { tint = COLOR.rgb; }
void fragment() {
	if (-VERTEX.z < g_near.y) discard;
	ALBEDO = tint;
}
