shader_type canvas_item;
render_mode unshaded, blend_disabled;
// What lies around each spot of the ground (scripts/blend.gd): rgb = the mean colour within `reach`, alpha = how much of that is another material than here
uniform sampler2D ground : filter_nearest, repeat_disable;   // the plain colours from above; alpha 0 = nothing but a kerb, a marking, a house
uniform float reach = 4.0;                                   // pixels
const int N = 40;
bool step_(vec3 c) { return c.r > 0.95 && c.g < 0.05 && c.b > 0.95; }      // kerbs, markings, lids: BELOW in lowpoly.gdshaderinc paints them like this
vec4 there(ivec2 p) { vec4 c = texelFetch(ground, clamp(p, ivec2(0), textureSize(ground, 0) - 1), 0); return step_(c.rgb) ? vec4(0.0, 0.0, 0.0, -1.0) : c; }
void fragment() {
	ivec2 size = textureSize(ground, 0), at = ivec2(UV * vec2(size));
	vec4 own = there(at);
	own.a = max(own.a, 0.0);
	vec3 sum = own.rgb * own.a;
	float all = own.a, other = 0.0, kerb = 0.0;
	bool same = true;                  // nearly everywhere there is but one material
	for (int i = 0; i < 9 && same; i++) {
		vec4 c = there(at + ivec2(round(vec2(cos(float(i) * 0.785), sin(float(i) * 0.785)) * (i % 2 == 0 ? 1.0 : 0.6) * reach)));
		same = c.a > 0.5 && own.a > 0.5 && length(c.rgb - own.rgb) < 0.045;
	}
	for (int i = 0; i < N && !same; i++) {      // a sunflower: even all over the disc
		float r = sqrt((float(i) + 0.7) / float(N)), a = float(i) * 2.39996;
		vec4 c = there(at + ivec2(round(vec2(cos(a), sin(a)) * r * reach)));
		if (c.a < 0.0) kerb += 1.0 / float(N);
		float w = max(c.a, 0.0) * (1.0 - 0.75 * r * r);
		sum += c.rgb * w;
		all += w;
		other += w * smoothstep(0.045, 0.1, length(c.rgb - own.rgb));      // the facets of one material differ by less
	}
	vec4 m = all > 0.0 ? vec4(sum / all, own.a > 0.5 ? other / all : 0.5) : vec4(0.0);
	// A kerb between the two is a real step: nothing creeps across, but at its foot and along its edge the stone is darker, in facets as well
	if (own.a > 0.5) m.rgb = mix(m.rgb, own.rgb * (1.0 - 0.2 * m.a), smoothstep(0.0, 0.08, kerb));
	COLOR = m;
}
