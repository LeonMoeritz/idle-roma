shader_type spatial;
render_mode unshaded, depth_test_disabled, cull_disabled, shadows_disabled, fog_disabled;
// A bank note that drops on somebody who pays (scripts/people.gd): green, with a dollar sign in the middle. custom = how solid
varying float solid;

void vertex() { solid = INSTANCE_CUSTOM.x; }

float box(vec2 p, vec2 b, float r) {
	vec2 d = abs(p) - b + r;
	return length(max(d, 0.0)) + min(max(d.x, d.y), 0.0) - r;
}

// The S: two arcs, each open on one side, and the bar through it
float dollar(vec2 p) {
	vec2 a = p - vec2(0.0, 0.075), b = p + vec2(0.0, 0.075);
	float up = max(abs(length(a) - 0.075), min(a.x, -a.y - 0.01) + 0.0);
	float low = max(abs(length(b) - 0.075), min(-b.x, b.y - 0.01) + 0.0);
	return min(min(up, low) - 0.026, box(p, vec2(0.016, 0.2), 0.0));
}

void fragment() {
	vec2 p = (vec2(UV.x, 1.0 - UV.y) - 0.5) * vec2(1.0, 0.56);
	float e = fwidth(p.x) + 0.001;
	float edge = box(p, vec2(0.5, 0.28), 0.05);
	vec3 c = mix(vec3(0.79, 0.95, 0.78), vec3(0.21, 0.66, 0.4), smoothstep(-e, 0.0, abs(box(p, vec2(0.42, 0.2), 0.03)) * -1.0 + 0.012));
	c = mix(c, vec3(0.21, 0.66, 0.4), smoothstep(-0.055 - e, -0.055, edge));
	c = mix(c, vec3(0.12, 0.48, 0.28), smoothstep(-0.02 - e, -0.02, edge));
	c = mix(vec3(0.21, 0.66, 0.4), c, smoothstep(0.185, 0.185 + e, length(p * vec2(0.9, 0.86))));
	c = mix(vec3(0.97, 1.0, 0.92), c, smoothstep(0.0, e, dollar(p * 1.25)));
	ALBEDO = c;
	ALPHA = solid * (1.0 - smoothstep(-e, 0.0, edge));
}
