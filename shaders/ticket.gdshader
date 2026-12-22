shader_type spatial;
render_mode unshaded, depth_test_disabled, cull_disabled, shadows_disabled, fog_disabled;
// A small pie chart over the head of whoever is buying a ticket. custom = how far it is, how solid
varying vec2 how;

void vertex() { how = INSTANCE_CUSTOM.xy; }

void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	float r = length(p), e = fwidth(r) + 0.001;
	float a = atan(p.x, -p.y) / TAU;
	a = a < 0.0 ? a + 1.0 : a;
	vec3 c = mix(vec3(0.15, 0.09, 0.13), vec3(1.0, 0.56, 0.02), step(a, how.x));
	c = mix(c, vec3(1.0, 0.97, 0.9), smoothstep(0.76 - e, 0.76, r));
	ALBEDO = c;
	ALPHA = how.y * (1.0 - smoothstep(1.0 - 2.0 * e, 1.0, r));
}
