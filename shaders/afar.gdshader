shader_type spatial;
render_mode unshaded, fog_disabled, shadows_disabled, depth_draw_never, depth_test_disabled, cull_disabled;
// Far away the picture goes soft, as the eye sees it that looks at what is near (scripts/afar.gd). Only while the camera lies flat.
uniform sampler2D seen : hint_screen_texture, filter_linear_mipmap, repeat_disable;
uniform highp sampler2D depths : hint_depth_texture, filter_nearest, repeat_disable;
uniform float from = 60.0;      // metres from the camera: up to here all is sharp
uniform float to = 160.0;
uniform float most = 1.7;       // how soft: steps of half the size
void vertex() { POSITION = vec4(VERTEX.xy, 0.0, 1.0); }
float away(vec2 uv, mat4 back) {
	vec4 p = back * vec4(uv * 2.0 - 1.0, textureLod(depths, uv, 0.0).r * 2.0 - 1.0, 1.0);
	return -p.z / p.w;
}
void fragment() {
	float soft = smoothstep(from, to, away(SCREEN_UV, INV_PROJECTION_MATRIX)) * most;
	if (soft < 0.06) discard;
	vec2 d = exp2(soft) * 0.75 / VIEWPORT_SIZE;
	float lod = max(soft - 0.6, 0.0);
	vec3 c = textureLod(seen, SCREEN_UV, lod).rgb * 2.0;
	float n = 2.0;
	for (int i = 0; i < 4; i++) {      // what stands near keeps its edge: it does not run into the haze behind it
		vec2 uv = SCREEN_UV + d * vec2(i < 2 ? 1.0 : -1.0, (i & 1) == 0 ? 0.6 : -0.6);
		float w = step(from, away(uv, INV_PROJECTION_MATRIX));
		c += textureLod(seen, uv, lod).rgb * w;
		n += w;
	}
	ALBEDO = c / n;
}
