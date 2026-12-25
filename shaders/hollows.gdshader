shader_type canvas_item;
render_mode unshaded, blend_disabled;
// How much of the sky a spot sees, worked out from a picture of the city from above (scripts/hollows.gd).
// red = how bright it is (ready for the screen), green = how high the spot lies, 0 to `top`,
// blue = the same for mirrored light (finish.gdshaderinc), the root of 0 to 32 metres: with soft edges, and what is as thin as a lamp post is not there,
// alpha = 1 - what the picture tells in blue about trees (lowpoly.gdshaderinc): where the crown begins, and how far it is to the trunk. 1 = no tree
uniform sampler2D above : filter_nearest, repeat_disable;   // how deep below the camera: red and green, alpha = there is something
uniform float top = 64.0;
uniform float far = 84.0;
uniform float metre = 6.0;      // pixels
const int WAYS = 14;
vec2 seen(vec2 p) {      // how high, and what kind of tree
	vec4 q = texelFetch(above, clamp(ivec2(p), ivec2(0), textureSize(above, 0) - 1), 0);
	return q.a < 0.5 ? vec2(0.0) : vec2(top - (q.r + q.g / 255.0) * far, q.b);
}
void fragment() {
	vec2 at = floor(UV * vec2(textureSize(above, 0))) + 0.5;
	vec2 here = seen(at);
	float own = here.x, open_ = 0.0, gap = 0.0, around = 0.0, wide = 0.0, low = own, lowest = own, high_ = own, tree = here.y, turn = fract(sin(dot(mod(at, 4.0), vec2(12.99, 78.23))) * 437.5);      // every spot looks another way, so there are no stripes
	for (int i = 0; i < WAYS; i++) {
		float a = (float(i) + turn) * TAU / float(WAYS), steep = 0.0, near = 0.0;
		vec2 to = vec2(cos(a), sin(a)) * metre;
		for (int k = 0; k < 7; k++) {
			float r = 0.3 * pow(1.65, float(k));          // 0.3 to 6 metres away
			vec2 there = seen(at + to * r);
			float up = there.x - own;
			steep = max(steep, (min(up, 9.0) - 0.15) / r * (1.0 - 0.08 * float(k)));
			if (k < 3) near = max(near, step(2.0, up));
			if (k < 2) {
				around += up;
				low = min(low, there.x);
				high_ = max(high_, there.x);
			}
			if (k == 2) wide += there.x;
			if (k < 3) lowest = min(lowest, there.x);
			if (k < 3 && here.y == 0.0 && there.y > 0.0) tree = max(tree, (floor(there.y * 16.0) + 0.88) / 16.0);      // a little beyond its crown, too
		}
		gap += near;
		open_ += 1.0 / (1.0 + steep * steep);        // cosine squared of how high the horizon is there: the share of light from above that is left
	}
	open_ /= float(WAYS);
	if (gap > float(WAYS) * 0.6) open_ = max(open_, 0.4);     // something high on nearly every side within a metre: no pit, but a look through a lattice like that of the Eiffel Tower
	float part = (own + around / float(2 * WAYS) - low) / max(high_ - low, 0.01);      // how much of what is close by is high
	float post = smoothstep(0.2, 0.02, (wide / float(WAYS) - lowest) / max(high_ - lowest, 0.01)) * smoothstep(1.2, 2.0, high_ - lowest);      // steep, and nothing as high a step away
	float round_ = mix(low, high_, clamp(2.2 * part - 0.4, 0.0, 1.0) * (1.0 - post));
	COLOR = vec4(pow(open_, 0.4545), clamp(own / top, 0.0, 1.0), sqrt(clamp(round_, 0.0, 32.0) / 32.0), 1.0 - tree);
}
