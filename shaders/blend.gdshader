shader_type canvas_item;
render_mode unshaded, blend_disabled;
// What lies around each spot of the ground (scripts/blend.gd): rgb = the mean colour within `reach`, alpha = how much of that is another material than here
uniform sampler2D ground : filter_nearest, repeat_disable;   // the plain colours from above; alpha 0 = nothing but a kerb, a marking, a house
uniform float reach = 4.0;                                   // pixels
const int N = 40;
bool step_(vec3 c) { return c.r > 0.95 && c.g < 0.05 && c.b > 0.95; }      // kerbs, markings, lids: BELOW in lowpoly.gdshaderinc paints them like this
vec4 there(ivec2 p) { vec4 c = texelFetch(ground, clamp(p, ivec2(0), textureSize(ground, 0) - 1), 0); return step_(c.rgb) ? vec4(0.0, 0.0, 0.0, -1.0) : c; }
// Is that another material, 0 to 1? The faces of one and the same differ in brightness (facets() in tools/town_ground.py: up to a sixth) and hardly in hue.
// Taking those for two materials put ragged spots in the middle of a pavement
float differs(vec3 a, vec3 b) {
	float la = dot(a, vec3(0.3, 0.6, 0.1)) + 0.01, lb = dot(b, vec3(0.3, 0.6, 0.1)) + 0.01;
	return clamp(max((abs(la - lb) / max(la, lb) - 0.2) / 0.1, (length(a / la - b / lb) - 0.14) / 0.1), 0.0, 1.0);
}
void fragment() {
	ivec2 size = textureSize(ground, 0), at = ivec2(UV * vec2(size));
	vec4 own = there(at);
	own.a = max(own.a, 0.0);
	vec3 sum = own.rgb * own.a;
	float all = own.a, other = 0.0, kerb = 0.0;
	bool same = true;                  // nearly everywhere there is but one material
	for (int i = 0; i < 9 && same; i++) {
		vec4 c = there(at + ivec2(round(vec2(cos(float(i) * 0.785), sin(float(i) * 0.785)) * (i % 2 == 0 ? 1.0 : 0.6) * reach)));
		same = c.a > 0.5 && own.a > 0.5 && differs(c.rgb, own.rgb) == 0.0;
	}
	for (int i = 0; i < N && !same; i++) {      // a sunflower: even all over the disc
		float r = sqrt((float(i) + 0.7) / float(N)), a = float(i) * 2.39996;
		vec4 c = there(at + ivec2(round(vec2(cos(a), sin(a)) * r * reach)));
		if (c.a < 0.0) kerb += 1.0 / float(N);
		float w = max(c.a, 0.0) * (1.0 - 0.75 * r * r);
		sum += c.rgb * w;
		all += w;
		other += w * differs(c.rgb, own.rgb);
	}
	vec4 m = all > 0.0 ? vec4(sum / all, own.a > 0.5 ? other / all : 0.5) : vec4(0.0);
	m.a *= 1.0 - smoothstep(0.0, 0.05, kerb);      // a kerb between the two is a real step: nothing creeps across
	COLOR = m;
}
