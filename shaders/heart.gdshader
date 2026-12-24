shader_type spatial;
render_mode unshaded, depth_test_disabled, cull_disabled, shadows_disabled, fog_disabled;
// The heart over a tourist who goes home happy (scripts/people.gd), drawn like icons/heart.svg with a light rim. custom = how solid
varying float solid;

void vertex() { solid = INSTANCE_CUSTOM.x; }

// How far outside the heart; its tip is at 0, 0 and it is 1.1 high
float heart(vec2 p) {
	p.x = abs(p.x);
	if (p.x + p.y > 1.0) return length(p - vec2(0.25, 0.75)) - 0.35355;
	vec2 a = p - vec2(0.0, 1.0), b = p - 0.5 * max(p.x + p.y, 0.0);
	return sqrt(min(dot(a, a), dot(b, b))) * sign(p.x - p.y);
}

void fragment() {
	vec2 p = vec2(UV.x - 0.5, 0.5 - UV.y) * 1.5 + vec2(0.0, 0.55);
	float d = heart(p), e = fwidth(p.x) + 0.001;
	vec3 c = mix(vec3(0.933, 0.29, 0.373), vec3(0.788, 0.173, 0.282), smoothstep(0.08, 0.3, p.x - 0.35 * p.y + 0.2));
	c = mix(c, vec3(1.0, 0.702, 0.749), 1.0 - smoothstep(0.07, 0.07 + e, length(p - vec2(-0.27, 0.82))));
	c = mix(c, vec3(1.0, 0.97, 0.94), smoothstep(-e, 0.0, d));
	ALBEDO = c;
	ALPHA = solid * (1.0 - smoothstep(0.09 - e, 0.09, d));
}
