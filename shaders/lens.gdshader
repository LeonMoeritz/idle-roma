shader_type canvas_item;
render_mode unshaded, blend_disabled;
// The lens the city is seen through (scripts/lens.gd): in front of and behind the middle it gets softer, as in a photo of a model.
uniform sampler2D seen : hint_screen_texture, filter_linear_mipmap, repeat_disable;
global uniform float g_night;                          // by day nothing but the brightest shines
uniform vec4 focus = vec4(0.52, 0.2, 0.36, 2.0);     // where it is sharp (0 = top), how far to both sides, how long it takes to get soft, how soft (steps of half the size)
uniform float shine = 0.0;                            // light that spills over from what is bright
uniform float bend = 0.0;                             // how much the picture bulges; its corners stay where they are

void fragment() {
	vec2 uv = SCREEN_UV, px = SCREEN_PIXEL_SIZE;
	if (bend > 0.0) {
		vec2 d = uv - 0.5;
		uv = 0.5 + d * (1.0 - bend * (1.0 - 2.0 * dot(d, d)));
	}
	float off = uv.y - focus.x, soft = smoothstep(0.0, focus.z, abs(off) - focus.y) * focus.w * (off > 0.0 ? 0.85 : 1.0);
	vec3 c = textureLod(seen, uv, soft).rgb;
	if (soft > 0.05) {      // four more round it: the smaller pictures alone would show their squares
		vec2 r = px * (exp2(soft) - 0.6);
		c = c * 0.28 + 0.18 * (textureLod(seen, uv + r * vec2(0.92, 0.38), soft).rgb + textureLod(seen, uv + r * vec2(-0.38, 0.92), soft).rgb
			+ textureLod(seen, uv + r * vec2(-0.92, -0.38), soft).rgb + textureLod(seen, uv + r * vec2(0.38, -0.92), soft).rgb);
	}
	if (shine > 0.0) {
		vec3 far = 0.6 * textureLod(seen, uv, 4.0).rgb + 0.4 * textureLod(seen, uv, 5.5).rgb;
		vec3 more = max(far - mix(0.74, 0.42, g_night), vec3(0.0)) * vec3(1.1, 1.0, 0.85);
		c += (1.0 - c) * more * shine;
	}
	COLOR = vec4(c, 1.0);
}
