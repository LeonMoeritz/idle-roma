shader_type canvas_item;
// The tutorial's veil: everything dark except one rounded hole with a pulsing golden rim.
uniform vec2 size = vec2(100.0);
uniform vec4 hole = vec4(0.0);    // middle and half size, in pixels; nothing if the size is zero
uniform float dim = 0.55;
uniform float beat = 0.0;         // 0 to 1

void fragment() {
	vec2 half_size = max(hole.zw, vec2(0.0));
	float r = min(18.0, min(half_size.x, half_size.y));
	vec2 q = abs(UV * size - hole.xy) - half_size + r;
	float d = length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r;
	if (half_size.x < 1.0) d = 1000.0;
	float rim = 1.0 - smoothstep(1.0, 2.5, abs(d - 2.0));
	float wave = (1.0 - smoothstep(0.0, 3.0, abs(d - 3.0 - beat * 14.0))) * (1.0 - beat) * 0.8;
	float glow = max(rim, wave) * step(0.5, half_size.x);
	float dark = dim * smoothstep(-1.0, 1.0, d);
	COLOR = vec4(mix(vec3(0.17, 0.07, 0.12), vec3(1.0, 0.78, 0.16), glow), max(dark, glow));
}
