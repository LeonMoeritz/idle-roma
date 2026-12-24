shader_type canvas_item;
render_mode unshaded, blend_disabled;
// How much of the sky a spot sees, worked out from a picture of the city from above (scripts/hollows.gd).
// red = how bright it is (ready for the screen), green = how high the spot lies, 0 to `top`
uniform sampler2D above : filter_nearest, repeat_disable;   // how deep below the camera: red and green, alpha = there is something
uniform float top = 64.0;
uniform float far = 84.0;
uniform float metre = 6.0;      // pixels
const int WAYS = 14;
float high(vec2 p) {
	vec4 q = texelFetch(above, clamp(ivec2(p), ivec2(0), textureSize(above, 0) - 1), 0);
	return q.a < 0.5 ? 0.0 : top - (q.r + q.g / 255.0) * far;
}
void fragment() {
	vec2 at = floor(UV * vec2(textureSize(above, 0))) + 0.5;
	float own = high(at), open_ = 0.0, gap = 0.0, turn = fract(sin(dot(mod(at, 4.0), vec2(12.99, 78.23))) * 437.5);      // every spot looks another way, so there are no stripes
	for (int i = 0; i < WAYS; i++) {
		float a = (float(i) + turn) * TAU / float(WAYS), steep = 0.0, near = 0.0;
		vec2 to = vec2(cos(a), sin(a)) * metre;
		for (int k = 0; k < 7; k++) {
			float r = 0.3 * pow(1.65, float(k));          // 0.3 to 6 metres away
			float up = high(at + to * r) - own;
			steep = max(steep, (min(up, 9.0) - 0.15) / r * (1.0 - 0.08 * float(k)));
			if (k < 3) near = max(near, step(2.0, up));
		}
		gap += near;
		open_ += 1.0 / (1.0 + steep * steep);        // cosine squared of how high the horizon is there: the share of light from above that is left
	}
	open_ /= float(WAYS);
	if (gap > float(WAYS) * 0.6) open_ = max(open_, 0.4);     // something high on nearly every side within a metre: no pit, but a look through a lattice like that of the Eiffel Tower
	COLOR = vec4(pow(open_, 0.4545), clamp(own / top, 0.0, 1.0), 0.0, 1.0);
}
