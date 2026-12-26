// The look of the whole game. UV.x > 0 sways, < 0 ripples. UV.y > 0 glows, 0 to -1 is a window that lights up at
// night (closer to 0 = more often), -1 is glass that never lights up, below -1 glows at night only. UV2.x = part of a model that gets its own colour; for windows and the like see panes.gdshaderinc.
global uniform float g_time;
global uniform float g_night;
global uniform float g_win;
global uniform sampler2D g_lamps : filter_linear, repeat_disable;
#ifdef BACKDROP
// Phones and many laptops have room for 16 textures, and Godot puts its own (shadows, sky, globals) into the last ones without a word. The sheet has
// the four pictures of the city on top, so what only its unused functions ask for must not take a place. tools/check_textures.py counts them
#define g_edge g_lamps
#define g_blend g_lamps
#define g_still g_lamps
#define g_ground g_lamps
#define g_floor g_lamps
#define g_relief g_lamps
#endif
global uniform vec4 g_box;
global uniform vec3 g_up;
global uniform vec3 g_down;
global uniform vec3 g_haze;
global uniform vec2 g_fog;
#ifndef BACKDROP
global uniform sampler2D g_edge : filter_linear, repeat_disable;   // distance to the border of the centre: 128 = on it, one step = 1.5 metres
#endif
global uniform float g_border;                    // 0 = no border (the globe)
global uniform float g_lite;                      // 1 = a slow device (scripts/quality.gd): shadows with simpler edges
global uniform vec4 g_river;                      // its middle is at x = .x + .y * sin((z + .w) * .z), see riverX in tools/web
global uniform float g_river_half;                // half as wide as it is
global uniform vec3 g_river_deep;                 // its two colours in linear light
global uniform vec3 g_river_light;
const float CLOUD = 0.7;             // no cloud takes more of the sun, see cloud_shade()
global uniform mat4 g_clouds_a;                   // the shadows of the clouds, see cloud_shade()
global uniform mat4 g_clouds_b;
global uniform vec2 g_slant;                      // how far a shadow runs along the ground for each metre of height
global uniform float g_wet;                       // the ground in the rain (scripts/weather.gd)
global uniform vec3 g_season;                    // how much of winter (snow), autumn and spring there is
global uniform vec4 g_leaves;                    // the trees of this city: how many turn in autumn, how many bloom in spring, how withered they are in winter, 1 = its pink ones are cherries (green in summer, red in autumn)
global uniform sampler2DArray g_detail : filter_linear_mipmap, repeat_enable;   // what surfaces are made of, tools/detail.py: colour times twice this
global uniform vec3 g_old;                       // the old part of a mountain town, where the streets are cobbled: x, z, how far around
global uniform vec4 g_ways;                      // and what the streets, the pavements and the yards of this city are made of (Main.WAYS); w: a brown with more green in it than this is rock or iron, not wood
#ifndef BACKDROP
global uniform sampler2D g_blend : filter_linear, repeat_disable;     // what lies around each spot of the ground: its colour, alpha = how much of it is something else (scripts/blend.gd)
#endif
global uniform vec4 g_blend_box;                 // from where in the city, and 1 / its size; 0 = none
uniform vec4 flood = vec4(0.0, 0.0, 0.0, 1.0);   // floodlight colour, and how high it reaches
uniform float shade = 1.0;                        // 0 = shadows of others do not fall on it
uniform float drives = 0.0;                       // 1 = a vehicle: its glass has the same bit of sky all over. The glint of sky_glass() stays where it is in the city and would run over the panes
uniform float shine = 0.0;                        // a band of gold runs over it: the famous guest
uniform vec4 squash = vec4(1.0, 1.0, 0.0, 0.0);   // a building that wobbles (Main.wobble): how wide, how high, and around which point of the model. Its light and its shadow stay those of the building at rest
#include "res://shaders/ground.gdshaderinc"
#include "res://shaders/rise.gdshaderinc"
varying vec3 at;
varying float over_ground;                             // how high over the ground
varying float glow;
varying flat vec3 lamp_;      // three numbers in one, as there may only be so many varyings
#define lamp_on lamp_.x       // is this window lit?
#define lamp_hue lamp_.y      // which light: 0..0.8 from orange to warm white, above that a television
#define made lamp_.z          // what the face is made of, see made_of()
varying float leafy;          // it sways: a tree or a bush. 1 + a number between 0 and 1 of its own, the same for its whole crown (tools/crowns.gd)
varying float wet;            // water: the sun glints on the ripples; between 0 and 0.5 it is a calm pond, which does not glint
varying vec3 paint;           // the colour of the model in linear light

// The simpler OpenGL mode (web builds) draws everything once more for a light with shadows and adds the two pictures up.
// Here the shader does that itself, in one go and with the same sums, so it looks the same. The shadows come from two
// pictures taken from the sun (scripts/sunlight.gd).
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
#define OPENGL
global uniform vec3 g_near;            // what stands closer to the camera than .x is gone, up to .y it fades, up to .z one does not see it from within (scripts/camera_rig.gd)
global uniform float g_rain;           // how hard it rains
global uniform vec3 g_sun;           // where the sun is
global uniform vec3 g_sun_color;
global uniform mat4 g_sun_map;       // from the city to the picture: x, y, and z = how deep
global uniform sampler2D g_hollow : filter_linear, repeat_disable;   // how much of the sky a spot sees, and how high it lies (scripts/hollows.gd)
global uniform vec4 g_hollow_box;    // from where in the city, and 1 / its size; 0 = none yet
global uniform vec4 g_shadow;        // pixels along one side (0 = no shadows), metres to step off a slanting wall, depth to spare, how far away shadows end
#ifndef DEPTH                        // a picture cannot be looked up while it is being taken
#ifndef BACKDROP
global uniform sampler2D g_still : filter_nearest, repeat_disable;    // depth of what stands still in red and green
#endif
global uniform sampler2D g_moving : filter_linear, repeat_disable;    // and of what moves; alpha = there is something
#endif
#ifdef DEPTH
uniform float crown_from = 0.0;      // trees: how high above their foot the crown begins (scripts/sunlight.gd)
varying flat float crown_at;         // that in the city, in half metres
varying vec2 stem;                   // how far from the middle of the trunk
#endif
varying flat vec3 haze;              // colour of the haze, ready for the screen
#if !defined(DEPTH) && (!defined(PLATE) || defined(LITE)) && !defined(BACKDROP) && !defined(FX) && !defined(PERSON)      // the resting picture has to be worked out with the same sums as the moving city, or its light jumps
#define READY                        // most faces have the same light all over: their colours are worked out once per face, see tools/weld_models.gd
varying flat uvec4 ready;            // how it looks in the shadow, and what the sun adds under a thick cloud, a thin one, none
varying vec2 soft;                   // haze and clouds per corner, for slow devices
#ifdef LITE
varying vec3 l_paint;                // the colour of the model, ready for the screen
varying flat vec3 l_dim;             // the same two sums as in "ready", but for the clouds at this corner and in plain numbers
varying flat vec3 l_sun;
varying flat float l_plain;          // 1 = l_dim and l_sun have the colour in them already
varying flat float l_pane;           // glass that mirrors the sky
varying flat vec3 l_off;             // off the wall a little, or it would throw a shadow on itself
varying vec3 l_map;                  // where to look for shadows, in pixels, and how deep it lies there, less 2
#endif
varying flat uint side;              // which way the face looks. The two highest bits: 1 = ready has its colours, 2 = the light that falls on it (the colour differs from place to place), 0 = nothing
#endif
#endif

#if defined(LITE) && defined(READY)   // where the processor draws, every "if" costs both ways: scripts/quality.gd builds the shaders without what a slow device does not need
#define ONLY_READY
#endif
#if !defined(ONLY_READY) && !defined(DEPTH) && !defined(BACKDROP) && !defined(GLIDE) && !defined(FX) && !defined(WATER)
#define STUFF
#endif
#ifdef LITE
#define SIMPLE true
#else
#define SIMPLE (g_lite > 0.5)
#endif

vec3 waves(vec3 x) { vec3 s = abs(fract(x * 0.15915494 - 0.25) * 2.0 - 1.0); return s * s * (3.0 - 2.0 * s) * 2.0 - 1.0; }
#if !defined(DEPTH) && !defined(PLATE) && !defined(LITE)
#include "res://shaders/leds.gdshaderinc"
#endif
#if !defined(DEPTH) && !defined(BACKDROP) && !defined(TINTED) && !defined(TREE) && !defined(GLIDE) && !defined(FX) && !defined(WATER) && !defined(CASCADE)
#define PANES
#include "res://shaders/panes.gdshaderinc"
#endif

#ifdef PLATE
const uint BELOW = 256u;             // the layer of the camera in scripts/blend.gd
const uint TOPS = 512u;              // and in scripts/hollows.gd
uniform float reach = 500.0;         // how far away the deepest spot of the picture is
#ifdef ONLY_READY
#define stirs soft.y                 // no varying of its own: there are few, and the clouds are for the sheet to work out
#else
varying float stirs;                 // sways or ripples: that is not still
#endif
#endif
#ifdef BACKDROP
uniform sampler2D dim_pic : filter_nearest, repeat_disable;    // how the city looks in the shadow
uniform sampler2D sun_was : filter_nearest, repeat_disable;    // and what it added before its last step
uniform float fade = 1.0;
uniform sampler2D sun_pic : filter_nearest, repeat_disable;    // what the sun adds to that
uniform sampler2D deep_pic : filter_nearest, repeat_disable;   // how far away: red and green; blue = a television flickers here
uniform float reach = 500.0;
uniform vec3 power = vec3(1.0);      // how strong the sun is, compared with the light in the shadow
varying vec3 ray;                    // from the camera through this pixel, one metre deep
#endif

#ifdef SHINE
uniform float solid = 1.0;        // scripts/watch.gd
#endif
#ifdef PERSON
uniform vec3 skin[6];
uniform vec3 hair[10];
uniform vec3 shirt[22];
uniform vec3 pants[12];
uniform vec3 hats[8];
uniform vec3 packs[6];
#endif

// From screen colours to light, needed by crag() on every renderer
vec3 to_light(vec3 v) { return v * (v * (v * 0.305306011 + 0.682171111) + 0.012522878); }
#ifdef OPENGL
vec3 encode(vec3 v) { return pow(max(v, vec3(0.0)), vec3(1.0 / 2.2)); }
// Godot's own two ways between screen colours and light, to_light() above and this one (drivers/gles3/shaders/tonemap_inc.glsl)
vec3 to_screen(vec3 v) { return max(vec3(1.055) * pow(max(v, vec3(0.0)), vec3(0.416666667)) - vec3(0.055), vec3(0.0)); }

// Godot sends every colour through both. This finds the one that comes out as exactly v: for numbers kept in a picture.
vec3 exactly(vec3 v) {
	vec3 want = pow((v + 0.055) / 1.055, vec3(2.4)), x = v + 0.02;
	for (int i = 0; i < 5; i++) x -= (to_light(x) - want) / (x * (x * 0.915918033 + 1.364342222) + 0.012522878);
	return x;
}

#endif

// Light from the sky and back from the ground. The sky is never the same all around: without that, two walls of a house have the
// very same colour as soon as the sun does not shine on them, and their edge is gone.
const vec2 BRIGHT = vec2(-0.3, 0.95);
vec3 sky_light(vec3 wn) { return mix(g_down, g_up, 0.5 * wn.y + 0.5) * (1.0 + 0.28 * dot(wn.xz, BRIGHT)) / PI; }

#ifdef READY
// What shines by itself: some of it always, some only at night
float glow_now(float g, float night) { return g > 0.0 ? g * mix(1.0, g < 0.195 ? 0.3 : g < 0.3 ? 3.0 : 1.5, night) : g < -1.0005 ? (-g - 1.0) * night : 0.0; }
uint pack(vec3 v) { uvec3 q = uvec3(clamp(v, vec3(0.0), vec3(1.0)) * 1023.0 + 0.5); return q.r | (q.g << 10u) | (q.b << 20u); }
vec3 unpack(uint q) { return vec3(float(q & 1023u), float((q >> 10u) & 1023u), float((q >> 20u) & 1023u)) / 1023.0; }
#endif
#if !defined(DEPTH) && !defined(BACKDROP) && !defined(FX) && !defined(PERSON)
#define FOOT
// A wall is darker where it stands on the ground: the two belong together. tools/floor.py does the same to the ground
float foot(vec3 wn) { return wn.y < 0.5 ? mix(0.72, 1.0, smoothstep(0.0, 0.8, abs(over_ground - 0.05))) : 1.0; }
#endif

// Is this grass? Flat ground of any green, and the slopes too, but not the firs: those are a deeper green. s = the colour of the model, up = how level it is
// The mountains of Bad Gastein have steeper meadows, and deeper greens the higher they lie; their firs are models of their own (TREE)
bool turf(vec3 s, float up) {
#ifndef TREE
	if (g_rise.w > 0.0) return up > 0.42 && s.g > s.r * 1.15 && s.g < s.r * 1.9 && s.g > s.b * 1.5;
#endif
	return up > 0.6 && s.g > s.r * 1.15 && s.g < s.r * 1.64 && s.g > s.b * 1.5;
}

// The streets of Bad Gastein: 1 = the carriageway, 2 = the pavement, known by their colours (GASTEIN_THEME in tools/web/js/gastein.js).
// These are the values the finished models hold: each step of the export rounds down a little.
float cobbled(vec3 s0) {
	return max(step(distance(s0, vec3(0.5627, 0.5451, 0.5059)), 0.003), 2.0 * step(distance(s0, vec3(0.8353, 0.8118, 0.7412)), 0.003));
}

float dice(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
#ifdef STUFF
// The tiles of tools/detail.py, and how many metres each of them covers
const int COBBLES = 1, SETTS = 2, SLABS = 3, ROCK = 4, PLASTER = 5, WOOD = 6, SAND = 7, ASPHALT = 8, SNOW = 9, CRAG = 10;
const float WIDE[11] = {1.0, 4.8, 4.8, 4.8, 11.0, 6.0, 2.4, 5.0, 4.8, 7.0, 17.0};

// What is a face made of? The models only have a colour, a kind (panes.gdshaderinc) and a place, and that is enough to tell. Worked out once per face, at the
// corner that belongs to it alone. s = colour of the model, wn = which way it looks. The result: number of the tile + 16 * from where it is laid on (0 above, 1 and 2 from the side)
float made_of(vec3 s, int kind, float sways, vec3 wn) {
	if (g_border == 0.0 || wet > 0.0 || glow != 0.0) return 0.0;
	float up = abs(wn.y), light = dot(s, vec3(0.3, 0.6, 0.1)), high = max(s.r, max(s.g, s.b)), grey = high - min(s.r, min(s.g, s.b));
	bool green = s.g > s.r * 1.05 && s.g > s.b * 1.1, alps = g_rise.w > 0.0;
	int k = PLASTER;
#ifdef TREE
	if (green || s.r < s.b * 1.45) return 0.0;             // crowns and blossoms keep their plain faces
	k = WOOD;
#else
	if (sways > 0.0) return 0.0;                            // bushes, flags, blades of grass
	else if (kind == 21 || kind == 22) {                    // the ground, by its height (PORTING.md: heights)
		float stones = cobbled(s);
		if (distance(s, vec3(0.5608, 0.5412, 0.5137)) < 0.008) k = SETTS;      // Berlin: the small dark stones along kerbs and walls (foot in tools/town_ground.py)
		else if (stones > 0.5) k = int(stones < 1.5 ? g_ways.x : g_ways.y);
		else if (green) return 0.0;
		else if (alps && kind == 21 && up < 0.97 && over_ground < -0.05) k = CRAG;      // the banks of the river: they are no street
		else if (over_ground < -0.05 || alps && s.r > s.b * 1.27) k = SAND;      // also the gravel round the houses of Bad Gastein and the trodden paths to its huts
		else k = int(over_ground > 0.105 && light < 0.58 ? g_ways.x : over_ground < 0.075 ? g_ways.z : g_ways.y);
	}
	else if (kind == 12) k = WOOD;
	else if (kind > 0 && kind < 6 || kind > 8 && kind < 14 || kind > 15 && kind < 20) return 0.0;        // glass, railings, flowers: they are drawn already
	else if (kind == 0) {
		if (alps && up > 0.1 && green && s.g < s.r * 1.15 && s.g > s.b * 1.2 && over_ground > 0.5) k = CRAG;      // where meadow goes over into rock (tools/alps.py)
		else if (green) return 0.0;                             // meadows, firs, hedges
		if (s.b > s.r && light > 0.87 && up > 0.2) k = SNOW;
		else if (up > 0.97 && over_ground < -0.03) k = SAND;
		else if (grey < 0.16 && light > 0.36 && light < 0.76 && up > 0.03 && up < 0.97 && (alps || over_ground < 1.5)) k = alps ? CRAG : ROCK;
		else if (s.r > s.b * 1.45 && light < (alps && up > 0.97 ? 0.62 : 0.52) && s.g > s.r * 0.585 && s.g < s.r * g_ways.w && (s.b < s.g * 0.69 || light < 0.34)) k = WOOD;      // what is painted red or is cloth shows no grain, nor do red plaster and burnt clay
	}
#endif
	if (g_season.x > 0.5 && up > 0.35 && (over_ground > 0.35 || k == SAND || k == ROCK || k == CRAG)) k = SNOW;
	return float(k + 16 * (up > 0.6 ? 0 : abs(wn.z) > abs(wn.x) * 1.02 ? 1 : 2));
}
bool natural(vec3 s, float up) { return turf(s, up) || s.b >= s.r && dot(s, vec3(0.3, 0.6, 0.1)) > 0.36 || max(s.r, max(s.g, s.b)) - min(s.r, min(s.g, s.b)) < 0.1 && up < 0.97 && s.g < 0.76; }      // meadow, snow, rock
// Does this face belong to the ground, where one material goes over into the next (mingled())? Kerbs, lids and markings lie on top and stay as they are
bool ground_face(vec3 s, int kind, vec3 wn) { return g_border > 0.0 && wet == 0.0 && glow == 0.0 && (kind == 21 || kind == 0 && abs(wn.y) > 0.3 && over_ground > -0.6 && (over_ground < 0.04 || g_rise.w > 0.0 && over_ground < 1.2 && natural(s, abs(wn.y)))); }
// How much lighter or darker it is right here, per colour (1 = as it is); a = a joint
vec4 detail() {
	int k = int(made + 0.5) % 64;
	if (k == 0) return vec4(1.0, 1.0, 1.0, 0.0);
	vec2 p = k < 16 ? at.xz : k < 32 ? vec2(at.x, -at.y) : vec2(at.z, -at.y);
	k = k % 16;
	if (k == ASPHALT && g_old.z > 0.0 && length(p - g_old.xy) + 2.4 * dice(floor(vec2(p.x + p.y, p.x - p.y) * 1.3)) < g_old.z) k = COBBLES;      // stone by stone the one ends in the other
	if (k == CRAG) p *= vec2(0.7, 1.5);      // gneiss lies in long, flat beds
	vec4 t = texture(g_detail, vec3(p / WIDE[k], float(k == CRAG ? ROCK - 1 : k - 1)));
	if (k == CRAG) return vec4(mix(vec3(1.0), t.rgb * 2.0, 0.6), 0.0);      // soft: with strong edges the mountain looked built of stones
	return vec4(t.rgb * 2.0, (1.0 - t.a) * 1.11);
}
#endif

// A tuft: a fan of blades. x = is there one here, y = how far up the blade, 0 to 1. p in metres, one in a field of `size` metres, in `many` of them.
// The camera always looks north-west (camera_rig.gd: az), so they stand upright on the screen
vec2 tuft(vec2 p, float size, float many, float px) {
	vec2 q = p / size; q.x += 0.5 * mod(floor(q.y), 2.0);
	vec2 k = floor(q); float h = dice(k + 1.7);
	if (h > many) return vec2(0.0);
	float g = fract(h * 13.7), long_ = 0.3 + 0.2 * g;
	vec2 o = (q - k - vec2(0.38 + 0.24 * g, 0.62 + 0.12 * fract(h * 31.0))) * size; o = vec2(o.x - o.y, -o.x - o.y) * 0.7071;
	float l = length(o) / long_, a = atan(o.x, o.y) + 0.5 * o.x / long_, blade = abs(fract(a * 2.6 + 0.5 * step(0.5, g)) - 0.5) * 2.0;
	return vec2(step(abs(a), 0.95) * (1.0 - smoothstep(1.0 - l - px * 2.0, 1.0 - l + px * 2.0, blade * 0.9 - 0.02)) * step(l, 1.0), l);
}
// Grass as rich as the paving beside it: facets like those of the water in a few greens, clover, tufts of blades and here and there flowers.
// p = where on the ground in metres; m = the broad patch it lies in, -1 to 1. What gets smaller than a pixel fades into its mean.
vec3 grass(vec3 c, vec2 p, float m) {
	float px = max(length(vec2(length(dFdx(p)), length(dFdy(p)))), 0.0001);
	vec2 q = (p + 0.35 * sin(p.yx * vec2(1.1, 0.8))) / 1.5, s = vec2(q.x - 0.5 * q.y, q.y), k = floor(s), f = s - k;
	float near = clamp(0.6 / px - 0.6, 0.0, 1.0), fine = clamp(0.13 / px - 0.7, 0.0, 1.0), h = dice(k + 0.37 * step(1.0, f.x + f.y));
	c *= mix(vec3(1.0), mix(vec3(0.80, 0.87, 0.86), vec3(1.18, 1.11, 1.0), h), near);
	if (fine <= 0.0) return c;
	// clover: darker, rounder spots in the lush patches
	q = p / 0.9; k = floor(q); h = dice(k + 5.1);
	vec2 o = q - k - 0.5 - 0.28 * (vec2(h, fract(h * 7.3)) - 0.5);
	float r = length(o) * (1.0 + 0.07 * sin(atan(o.y, o.x) * 3.0 + h * 40.0));
	c *= 1.0 - 0.17 * fine * step(0.62 + 0.3 * m, h) * (1.0 - smoothstep(0.27, 0.27 + px, r));
	q = tuft(p, 0.62, 0.62, px);
	c = mix(c, c * mix(vec3(0.62, 0.74, 0.66), fract(k.x * 0.37 + k.y * 0.61) < 0.5 ? vec3(1.42, 1.28, 1.05) : vec3(1.15, 1.17, 0.96), smoothstep(0.05, 0.75, q.y)), q.x * fine);
	// flowers stand together, and not in every season
	q = p / 0.34; k = floor(q); h = dice(k + 9.3);
	float many = 0.07 + 0.2 * smoothstep(0.1, 0.8, sin(p.x * 0.41 + 1.3 * sin(p.y * 0.33)) * sin(p.y * 0.47 + 0.9));
	if (h < many * (1.0 - g_season.x) * (1.0 - 0.8 * g_season.y) * (1.0 + 0.8 * g_season.z)) {
		o = (q - k - 0.3 - 0.4 * vec2(fract(h * 91.0), fract(h * 57.0))) * 0.34; h = dice(floor(p / 2.6) + 3.0); r = length(o);
		vec3 bloom = h < 0.45 ? vec3(0.92, 0.9, 0.82) : h < 0.8 ? vec3(0.95, 0.66, 0.06) : vec3(0.78, 0.32, 0.55);
		c = mix(c, c * 0.72, fine * (1.0 - smoothstep(0.075, 0.075 + px, length(o - 0.022))));      // their own little shade
		c = mix(c, r < 0.022 && h < 0.45 ? vec3(0.9, 0.6, 0.05) : bloom, fine * (1.0 - smoothstep(0.055, 0.055 + px, r)));
	}
	return c;
}

// Meadows are never one green: on flat grass, broad patches a little lighter or darker, a little yellower or lusher.
float patch_(vec2 p) { vec2 q = p / 9.0; return sin(q.x + 0.6 * sin(q.y * 0.7)) * sin(q.y * 0.83 + 0.5 * sin(q.x * 0.9 + 1.0)); }
vec3 mown(vec3 c, float m) { return c * mix(vec3(1.0), m > 0.0 ? vec3(1.12, 1.08, 0.84) : vec3(0.88, 0.93, 0.92), abs(m)); }

#ifdef PANES
// Stones beside grass (tools/verge.py): spot.x = metres from there, spot.y = which green. The grass grows in between them, first in the joints, then over
// them, and there is no line where one ends and the other begins. s0 becomes green where grass is, so that the seasons treat it as such.
const vec3 GREENS[6] = {vec3(0.498, 0.733, 0.314), vec3(0.525, 0.761, 0.341), vec3(0.498, 0.710, 0.282), vec3(0.486, 0.694, 0.322), vec3(0.525, 0.710, 0.282), vec3(0.804, 0.714, 0.463)};
vec3 fringe(vec3 c, inout vec3 s0, float gap) {
	vec2 p = at.xz; float px = max(length(vec2(length(dFdx(p)), length(dFdy(p)))), 0.0001), d = spot.x, m = patch_(p);
	int hue = clamp(int(-spot.y * 50.0 + 0.5), 0, 5);
	float n = 0.5 + 0.5 * sin(p.x * 3.1 + 1.9 * sin(p.y * 2.3)) * sin(p.y * 3.7 + 1.6 * sin(p.x * 1.9 + 0.7)), fine = clamp(0.13 / px - 0.7, 0.0, 1.0);
	vec2 q = vec2(p.x - p.y, p.x + p.y) * 0.7071 / vec2(0.07, 0.2);
	float creep = 0.13 + 0.36 * n + fine * 0.15 * (dice(floor(q)) - 0.5);                    // ragged like the tips of blades
	float grown = 1.0 - smoothstep(-0.05 - 0.5 * px, 0.05 + 0.5 * px, d - creep);
	grown = max(grown, 0.85 * gap * (1.0 - smoothstep(creep + 0.05, creep + 0.42, d)));      // in the joints it gets further
	float bush = 0.0; vec2 t = vec2(0.0);
	if (fine > 0.0 && hue < 5) { t = tuft(p + 0.17, 0.5, 0.75 * (1.0 - smoothstep(creep - 0.05, creep + 0.3, d)), px); bush = t.x * fine; }
	s0 = grown + bush > 0.5 ? GREENS[hue] : s0;
	vec3 g = pow((GREENS[hue] + 0.055) / 1.055, vec3(2.4));
	c *= mix(vec3(1.0), hue < 5 ? vec3(0.80, 0.93, 0.68) : vec3(1.0, 0.95, 0.85), (0.35 + 0.5 * n) * (1.0 - smoothstep(creep, 0.95, d)));      // moss, or sand
	c *= 1.0 - (hue < 5 ? 0.32 : 0.14) * fine * (1.0 - smoothstep(0.0, 0.11, d - creep));      // the blades stand higher than the stone: a little shade at their foot
	vec3 lush = hue < 5 ? grass(mown(g, m), p, m) : g;
	c = mix(c, lush, grown);
	return mix(c, g * mix(vec3(0.6, 0.72, 0.62), vec3(1.25, 1.2, 0.98), smoothstep(0.05, 0.75, t.y)), bush);
}
#endif

#ifdef CASCADE
varying vec3 flow;            // how many metres the water has come (in foam: 0 where it lands, 1 where it ends), where between its edges (-1 to 1), how wide it is in metres
varying flat vec2 own;        // a number of its own, 1 = foam, 0.5 = it goes on from still water: whole and of the same colour where it begins; less than 0.45 = and it has no gaps
float drift(vec2 p) {         // soft noise, 0 to 1
	vec2 k = floor(p), f = p - k; f *= f * (3.0 - 2.0 * f);
	return mix(mix(dice(k), dice(k + vec2(1.0, 0.0)), f.x), mix(dice(k + vec2(0.0, 1.0)), dice(k + 1.0), f.x), f.y);
}
// Strands that run down, white where they break up, green where they are thick; in between and at the ragged edges the rock looks through. a = 0: nothing here
vec4 cascade() {
	float seed = own.x * 91.0, x = flow.y * flow.z * 0.5, d = flow.x, t = mod(g_time, 512.0), rim = (1.0 - abs(flow.y)) * flow.z * 0.5;
	if (own.y > 0.75) {       // foam: it spreads, tears into flakes and is gone
		vec2 p = vec2(x * 2.1 + seed, d * 4.2 - t * 0.55);
		float n = 0.62 * drift(p + 0.5 * sin(p.yx * 1.3)) + 0.38 * drift(p * 2.3 + 7.0), left_ = n - 0.12 - 0.62 * d - 0.3 * (1.0 - smoothstep(0.0, 0.7, rim));
		return vec4(mix(mix(g_river_light, vec3(0.86, 0.95, 0.96), 0.45), vec3(0.86, 0.95, 0.96), smoothstep(0.04, 0.13, left_)), step(0.0, left_));
	}
	float bend = 0.35 * sin(d * 0.9 + seed) , broad = drift(vec2((x + bend * 0.3) * 1.9 + seed, d * 0.42 - t * 1.5)), fine = drift(vec2(x * 5.2 + seed, d * 0.95 - t * 3.1)), still = drift(vec2(x * 1.7 + seed + 3.0, d * 0.33));
	float water = min(rim * 1.9 - 0.42 * drift(vec2(d * 1.6 - t * 2.6, seed + sign(x))), still - 0.26 * smoothstep(1.5, 4.0, d) + 0.16 * (fine - 0.5));      // how much of it there is
	bool goes_on = own.y > 0.25;
	if (goes_on && own.y < 0.45) water = rim * 1.9 - 0.3 * drift(vec2(d * 1.6 - t * 2.6, seed + sign(x)));      // a closed sheet, uneven only at its edges
	water += goes_on ? 1.2 * smoothstep(1.7, 0.3, d) : -0.55 * smoothstep(1.3, 0.1, d);
	float foam = 0.52 * broad + 0.48 * fine + 0.12 * smoothstep(0.5, 5.0, d) - 0.35 * smoothstep(0.35, 0.0, water);
	if (goes_on) foam -= 0.6 * smoothstep(2.1, 0.7, d);
	vec3 c = mix(mix(g_river_deep, g_river_light, 0.7), mix(g_river_light, vec3(0.86, 0.95, 0.96), 0.45), smoothstep(0.26, 0.42, foam));      // the colours of the river
	c = mix(c, vec3(0.84, 0.94, 0.97), smoothstep(0.46, 0.6, foam));
	return vec4(c, step(0.0, water));
}
#endif

vec3 meadow(vec3 c, inout vec3 s0, vec3 wn, float gap) {
#ifdef PANES
	if (pane.z > 21.5 && pane.z < 22.5) return fringe(c, s0, gap);
#endif
	if (turf(s0, wn.y)) {
		float m = patch_(at.xz);
		c = mown(c, m);
#if !defined(TREE) && !defined(PERSON) && !defined(GLIDE) && !defined(TINTED)
		if (leafy < 0.5) c = grass(c, at.xz, m);
#endif
	}
	return c;
}

#ifndef PERSON
// Autumn leaves, blossoms and snow. s0 = the colour of the model, c = the same in linear light, wn = which way it faces.
vec3 in_season(vec3 c, vec3 s0, vec3 wn) {
	if (g_season.x + g_season.y + g_season.z + g_leaves.z + g_leaves.w > 0.0 && wet < 0.2 && glow <= 0.0) {
		vec3 s = s0;
		float green = step(s.r * 1.05, s.g) * step(s.b * 1.25, s.g) * step(s.r * -1.0 + s.g * 0.48, 0.0), h = leafy - 1.0, crown = step(0.5, leafy);
		if (g_leaves.w * crown > 0.0 && s.r > s.g + 0.1 && s.b > s.g && h > 0.3) {      // a cherry tree; three in ten are of a kind that blooms all year
			c = mix(vec3(0.19, 0.42, 0.06) * (0.55 + s.g * 0.7), c, g_season.z);
			green = 1.0;
		}
		float leaf = green * crown, turns = leaf * step(fract(h * 7.3), g_leaves.x);   // crowns of the round trees and bushes; firs stay green
		c = mix(c, mix(h < 0.4 ? vec3(0.80, 0.27, 0.03) : h < 0.75 ? vec3(0.86, 0.45, 0.04) : vec3(0.62, 0.12, 0.04), c, 0.18), turns * g_season.y);
		c = mix(c, vec3(0.34, 0.20, 0.07) * (0.7 + 0.6 * s.g), turns * g_leaves.z);
		c = mix(c, c * vec3(1.75, 0.95, 0.75), green * (1.0 - crown) * g_season.y * 0.6 * g_leaves.x);
		c = mix(c, h < 0.42 * g_leaves.y ? vec3(0.90, 0.45, 0.58) : c * vec3(1.25, 1.25, 0.9), leaf * g_season.z * (1.0 - g_leaves.w));
		c = mix(c, c * vec3(1.12, 1.14, 0.8), green * (1.0 - crown) * g_season.z);
		// snow lies on whatever faces the sky; the wheels keep the streets half clear
		float road = step(over_ground, 0.3) * max(step(s.r, s.b - 0.02) * step(s.r, 0.66), 1.0 - step(0.5, abs(cobbled(s) - 1.0))), drift = 0.5 + 0.25 * sin(at.x * 0.9 + sin(at.z * 0.7) * 1.6) + 0.25 * sin(at.z * 1.1 + at.x * 0.35);
		float cover = smoothstep(0.2, 0.5, wn.y) * mix(0.93, 0.22 + 0.34 * drift, road) * smoothstep(drift * 0.7, drift * 0.7 + 0.3, g_season.x);
		c = mix(c, vec3(0.80, 0.87, 0.97), max(cover, green * 0.35 * g_season.x));
	}
	if (g_wet > 0.0 && wn.y > 0.5 && wet < 0.2) c = mix(c, c * vec3(0.82, 0.85, 0.89), g_wet * (over_ground < 0.4 ? 1.0 : 0.5));      // wet stone is darker
	return c;
}
#endif

#ifdef STUFF
// The crags of a mountain and the banks of its river (CRAG). Rock in beds of slightly different tones, and grass on whatever is level enough to hold soil:
// it ends in small facets, not along the edges of the big triangles. s0 becomes green where grass is, so that the seasons treat it as such.
float crumb(vec2 p) { vec2 s = vec2(p.x - 0.5 * p.y, p.y), k = floor(s), f = s - k; return dice(k + 0.37 * step(1.0, f.x + f.y)); }
vec3 crag(vec3 c, inout vec3 s0, vec3 wn, float light) {
	int laid = int(made + 0.5) % 64 / 16;
	vec2 p = laid == 0 ? at.xz : laid == 1 ? vec2(at.x, -at.y) : vec2(at.z, -at.y);
	float px = max(length(vec2(length(dFdx(p)), length(dFdy(p)))), 0.0001), m = patch_(at.xz), bank = 1.0 - smoothstep(-0.4, 0.0, over_ground);
#ifdef PANES
	bank *= step(20.5, pane.z);                                                      // the ground, not the boulders on it
#endif
	vec2 q = p + 0.3 * sin(p.yx * vec2(1.3, 0.9));
	float bed = sin(at.y * 2.3 + 1.2 * sin(at.x * 0.17) + 1.1 * sin(at.z * 0.13)), damp = smoothstep(-2.9, -3.6, over_ground);
	float soil = smoothstep(0.0, 0.1, s0.g - max(s0.r, s0.b));                       // 0 = a face of rock, towards 1 = between rock and meadow
	c = mix(c, dot(c, vec3(0.3, 0.6, 0.1)) * vec3(1.03, 1.0, 0.93), min(1.0, 2.0 * soil));
	c *= (1.0 + 0.055 * bed) * mix(vec3(0.95, 0.99, 1.04), vec3(1.05, 1.01, 0.94), 0.5 + 0.5 * m);
	c *= mix(1.0, mix(1.3, 0.92, damp), bank);                                       // dry stones by the river are light, wet ones dark
	// Never on plain grey: dormers, rails and chimneys have the colours of rock as well
	float share = max(soil * 1.15 * smoothstep(0.1, 0.45, wn.y), bank * smoothstep(-2.7, -0.7, over_ground) * smoothstep(0.3, 0.62, wn.y));
	if (share < 0.02) return c;
	share += 0.14 * m;
	float n = 0.12 + 0.76 * (0.6 * crumb(q / 1.5) + 0.4 * mix(0.5, crumb(q / 0.42 + 3.0), clamp(0.3 / px - 0.7, 0.0, 1.0))), soft_ = 0.03 + 0.35 * clamp(px / 1.5 - 0.15, 0.0, 1.0);
	float t = smoothstep(-soft_, soft_, share - n);
	c *= 1.0 - 0.18 * smoothstep(-0.16, -0.02, share - n);                           // soil and shade at its foot
	if (t <= 0.0) return c;
	vec3 lawn = mix(vec3(0.494, 0.729, 0.31), vec3(0.36, 0.58, 0.29), smoothstep(5.0, 26.0, over_ground));      // the greens of LAWN in tools/relief.py, and those higher up
	if (t > 0.5) s0 = lawn;
	return mix(c, grass(mown(to_light(lawn) * light, m), at.xz, m), t);
}
#endif

#if defined(STUFF) && defined(PANES) && defined(OPENGL)
// Near a line between two materials small facets of the one lie among those of the other, more of them the nearer it gets, half and half on the line itself.
// Both sides come to the same facets there: the darker one takes a facet where its number is below the share, the lighter one where it is above.
// The facets lie on the face itself, not on its picture from above: on a steep one (the banks of a river) that would be stripes from top to bottom.
// There what lies above hangs over the edge a little, less and less further down.
const vec2 FROM_SUN = vec2(-0.55, -0.83);          // where the light comes from, as in the tiles
float facet(vec2 p, float near) {
	vec2 q = (p + 0.12 * sin(p.yx * vec2(3.1, 2.7))) / 0.34, s = vec2(q.x - 0.5 * q.y, q.y), k = floor(s), f = s - k;
	return mix(0.5, mix(0.25, 0.75, dice(k + 0.37 * step(1.0, f.x + f.y))), near);
}
// c = how it looks so far, s0 = the colour of the model, light = how much light the picture of tools/floor.py leaves
const float CRISP = 0.07;      // how soft the line between two materials is (0.18 looked blurred all over the city), and how far it wanders in and out
const float JAGGED = 0.5;
vec3 mingled(vec3 c, inout vec3 s0, float light, float up) {
	vec2 u = (at.xz - g_blend_box.xy) * g_blend_box.zw;
	if (abs(u.x - 0.5) > 0.498 || abs(u.y - 0.5) > 0.498) return c;      // beyond the picture its last row would go on for ever: purple and black streaks in the meadows
	vec4 m = textureLod(g_blend, u, 0.0);
	m.a *= mix(smoothstep(-1.5, 0.0, over_ground), 1.0, smoothstep(0.5, 0.8, up));
	if (m.a < 0.03 || g_blend_box.z == 0.0) return c;
	vec3 o = clamp(s0 + (m.rgb - s0) / max(m.a, 0.25), vec3(0.0), vec3(1.0));      // the other one: what is left of the mean without this one
	int laid = int(made + 0.5) % 64 / 16;
	vec2 p = laid == 0 ? at.xz : laid == 1 ? vec2(at.x, -at.y) : vec2(at.z, -at.y);
	float px = max(length(vec2(length(dFdx(p)), length(dFdy(p)))), 0.0001), near = clamp(0.3 / px - 0.7, 0.0, 1.0);
	bool dark = dot(s0 - o, vec3(1.0)) < 0.0;
	float apart = min(1.0, 2.5 * length(s0 - o)), edge = smoothstep(0.22, 0.5, m.a) * apart;      // along the line the lighter one is a little darker, the darker one a little lighter: it has an edge
	if (near <= 0.0) {                    // too far away for facets: what follows comes to the same
		float t = smoothstep(-CRISP, CRISP, m.a - 0.5);
		if (t > 0.5) s0 = o;
		return mix(c, to_light(o) * light, t) * mix(1.0, dark != (t > 0.5) ? 1.04 : 0.9, edge);
	}
	float n = mix(0.5, facet(p, near), JAGGED);
	float t = smoothstep(-CRISP, CRISP, m.a - (dark ? n : 1.0 - n));
	// The lighter of the two lies on top: a bright rim towards the sun, a little shade behind it
	float n2 = mix(0.5, facet(p + FROM_SUN * 0.07, near), JAGGED), t2 = smoothstep(-CRISP, CRISP, m.a - (dark ? n2 : 1.0 - n2)), step_ = dark ? t2 - t : t - t2;
	step_ *= near * apart;
	if (t > 0.5) s0 = o;
	return mix(c, to_light(o) * light * (0.94 + 0.12 * n), t) * mix(1.0, dark != (t > 0.5) ? 1.04 : 0.9, edge) * (1.0 - 0.4 * max(step_, 0.0) + 0.2 * max(-step_, 0.0));
}
#endif

#ifndef PERSON
// All that lies on a face: its material, grass, the season. s0 = the colour of the model, wn = which way it looks
vec3 dressed(vec3 c, vec3 s0, vec3 wn) {
#ifdef STUFF
	vec4 d = detail();
	bool snow = int(made + 0.5) % 16 == SNOW;
	d.rgb *= d.rgb;                      // it was made for the screen, and this is linear light
	float light = c.g / max(paint.g, 0.001);
	if (!snow) c *= d.rgb;
	c = meadow(c, s0, wn, d.a);
	bool grown = false;
	if (int(made + 0.5) % 16 == CRAG) { vec3 s1 = s0; c = crag(c, s0, wn, light); grown = s1 != s0; }
#if defined(PANES) && defined(OPENGL)
	if (made > 63.5 && !grown) c = mingled(c, s0, light, wn.y);
#endif
	c = in_season(c, s0, wn);
	return snow ? c * d.rgb : c;
#else
	return in_season(meadow(c, s0, wn, 0.0), s0, wn);
#endif
}
#endif

// Each lit window has its own warm light; one in twelve flickers blue with a television.
vec3 room() {
#ifdef PLATE
	if (lamp_hue > 0.92) return vec3(0.32, 0.45, 0.85);   // the sheet lets it flicker
#endif
	if (lamp_hue > 0.92) return vec3(0.32, 0.45, 0.85) * (0.75 + 0.25 * sin(g_time * 7.0 + lamp_hue * 90.0) * sin(g_time * 2.3));
	return mix(vec3(1.0, 0.5, 0.13), vec3(1.0, 0.72, 0.38), lamp_hue / 0.92);
}

// Behind the border the rest of the city dissolves into the haze: the first streets still look like the town, after 145 metres all is gone.
float haze_at(float far) {
	float away = (textureLod(g_edge, at.xz / 800.0 + 0.5, 0.0).r * 255.0 - 128.0) * 1.5;
	float mist = g_border * (0.06 * smoothstep(8.0, 40.0, away) + 0.94 * smoothstep(16.0, 145.0, away));
	return 1.0 - (1.0 - mist) * (1.0 - smoothstep(g_fog.x, g_fog.y, far));
}

// Every cloud (_fly() in scripts/main.gd) throws a soft round shadow, where the sun sends it. It is there however near the camera is.
float cloud_shade() {
	vec2 p = at.xz - g_slant * at.y;                 // where the ray of the sun through here meets the ground
	float gone = 0.0;
	for (int i = 0; i < 2; i++) {
		mat4 c = i == 0 ? g_clouds_a : g_clouds_b;   // of four clouds each: x, z, how high, 1 / radius squared
		vec4 x = c[0] - p.x, z = c[1] - p.y, k = max(vec4(0.0), 1.0 - (x * x + z * z) * c[3]) * step(vec4(at.y), c[2]);
		gone += dot(k * k * (3.0 - 2.0 * k), vec4(1.0));
	}
	return 1.0 - (1.0 - CLOUD) * min(gone, 1.0);
}

// Ponds and fountains are made of small flat faces that tip to and fro: the model does not have them, only the pixels
// that show water work them out. The river has real ones, see river_corner(). p counts in faces. xy = how steep the face is, z = a number of its own.
vec3 water_face(vec2 p, float t) {
	p += 0.11 * sin(p.yx * vec2(1.9, 1.3));          // not all of the same size
	vec2 s = vec2(p.x - 0.5 * p.y, p.y), k = floor(s), f = s - k;
	float upper = step(1.0, f.x + f.y);
	vec3 x = fract((k.x + vec3(1.0, 0.0, upper)) * 0.1031), y = fract((k.y + vec3(0.0, 1.0, upper)) * 0.1131), m = x * (y + 33.33) + y * (x + 21.17);
	vec3 h = fract((x + m) * (y + m) * 7.31), up = sin(h * TAU + t * (1.1 + 0.8 * h));   // the three corners rise and sink
	vec2 g = upper > 0.5 ? up.zz - up.yx : up.xy - up.zz;
	return vec3(g.x, g.y - 0.5 * g.x, h.z);
}
#ifdef CASCADE
// Water that runs along between two banks: facets in the colours of the river that move with it, and a few light streaks
vec3 current_() {
	float t = mod(g_time, 512.0), x = flow.y * flow.z * 0.5, d = flow.x, seed = own.x * 91.0;
	x += 0.12 * sin(d * 0.8 + seed);
	vec3 w = water_face(vec2(x, d - t * 0.8) / 0.8 + seed, t * 0.8);
	float tip = dot(w.xy, vec2(-0.42, 0.55)) * 0.9, rim = (1.0 - abs(flow.y)) * flow.z * 0.5;
	vec3 c = mix(g_river_deep, g_river_light, 0.8 + 0.2 * sin(d * 0.5 + x * 0.6 - t * 0.3) + 0.2 * smoothstep(0.9, 0.1, rim)) * 1.22;
	c = tip > 0.0 ? mix(c, vec3(0.55, 0.84, 0.95), min(tip, 1.4) * 0.3) : c * (1.0 + 0.26 * max(tip, -1.3));
	float line = drift(vec2(x * 4.5 + 0.5 * sin(d * 0.7 - t * 0.5) + seed, d * 0.55 - t * 0.5));
	return mix(c, vec3(0.80, 0.94, 0.95), 0.7 * smoothstep(0.74, 0.8, line));
}
// All water of ribbon(): what falls, and what runs towards it
vec4 running() {
	if (own.y > 0.1 && own.y < 0.25) return vec4(current_(), 1.0);
	vec4 c = cascade();
	if (own.y > 0.1 && own.y < 0.45) c.rgb = mix(current_(), c.rgb, smoothstep(0.5, 2.0, flow.x));
	return c;
}
#endif

float river_x(float z) { return g_river.x + g_river.y * sin((z + g_river.w) * g_river.z); }   // its middle, see riverX in tools/web

#ifdef WATER
uniform vec2 grid;      // faces from wall to wall, and how long one is
uniform float level;    // how high the water stands
uniform vec4 falls[4];  // from z to z it comes down by so many metres (River.rise() in scripts/river.gd)
float fall(float z) { float y = 0.0; for (int k = 0; k < 4; k++) y += falls[k].z * (1.0 - smoothstep(falls[k].x, falls[k].y, z)); return y; }
const int SPANS = 8;
uniform vec4 spans[SPANS];   // the bridges: the middle of each, and the way across the river (a unit vector)
const float FOAM = 0.32;   // metres of it along the walls
const float SPEED = 0.6;   // of the current, metres per second
const float DECK = 3.4;    // half the width of a bridge, and a pier of 0.85 metres stands on each side of its middle arch (tools/waterside.py)
varying vec3 wake;         // the nearest pier: how far beside it, how far down the river from the middle of the bridge (99 = none near), a number of its own
float pier() { return 0.1923 * (2.0 * g_river_half - 1.7) + 0.425; }       // from the middle of the bridge to the middle of a pier
// how far beside the middle of the river, square to the current there
float abeam(vec2 q, float way) { float tilt = river_x(q.y + 0.5) - river_x(q.y - 0.5); return (q.x - river_x(q.y)) * sign(way) / sqrt(1.0 + tilt * tilt); }
float surge(float own_) { return 0.5 + 0.32 * sin(g_time * 1.9 + own_) + 0.18 * sin(g_time * 3.1 + own_ * 1.7); }      // the current pushes against it, now more, now less
// How much foam there is: it piles up in front of a pier, runs off on both sides in a V that opens, and tumbles in the lee behind it
float foam() {
	float x = abs(wake.x), up_ = -wake.y - DECK, down_ = wake.y - DECK, much = 0.0, push = surge(wake.z);
	if (wake.y < 20.0) {
		float edge = up_ < 0.6 ? x - 0.44 * clamp(1.0 - up_ / 0.62, 0.0, 1.0) : length(vec2(x, up_ - 0.6));
		much = up_ > -0.5 ? smoothstep(0.38 + 0.34 * push, 0.08, edge) * 1.15 : 0.0;
		float run_ = 1.3 - up_, arm = x - 0.2 - 0.42 * run_;                                                 // off the bow
		much = max(much, step(0.0, run_) * smoothstep(0.26, 0.04, abs(arm)) * smoothstep(3.4, 0.6, run_) * 0.8);
		if (down_ > 0.0) {
			float sway = 0.16 * sin(wake.y * 1.5 - g_time * 2.2 + wake.z) * smoothstep(0.4, 3.0, down_);     // the lee swings to and fro
			much = max(much, smoothstep(0.2 + 0.06 * down_, 0.05, abs(x - 0.45 - 0.2 * down_)) * smoothstep(8.0, 1.0, down_) * 0.85);
			much = max(much, smoothstep(0.62 + 0.05 * down_, 0.1, abs(wake.x + sway)) * smoothstep(5.5, 0.3, down_) * 0.9);
		}
	}
	float bank = g_river_half - abs(at.x - river_x(at.z));
	float strand = sin(at.x * 2.1 + 1.4 * sin(at.z * 0.35 - g_time * 0.2));
	much = max(much, 0.6 * smoothstep(0.42, 0.0, bank) + falls[0].z * (0.07 + 0.07 * strand));      // torn off along the banks, and all over a mountain stream
	vec3 f = water_face(vec2(at.x, at.z - g_time * SPEED * 1.35) / 0.3, g_time * 0.6);      // it is made of small triangles that run with the current
	float seen = smoothstep(0.55, 0.2, length(fwidth(at.xz)) / 0.3);
	return clamp(mix(much * much * 0.8, smoothstep(0.0, 0.16, much - 0.12 - 0.8 * f.z), seen), 0.0, 1.0) * 0.85;
}
uniform vec4 bed = vec4(0.5, 2.5, 0.9, 0.0);      // how deep it is at the bank, how deep in the middle, how murky, and how much of the bed is overgrown (scripts/river.gd)
float down_to(float x) { return mix(bed.y, bed.x, smoothstep(0.08, 1.0, abs(x) / g_river_half)); }
const vec3 SAND = vec3(0.46, 0.38, 0.24);
// What the eye finds below the surface, as a colour in place of `paint`. There is no bed: how deep it lies is known, so the bent ray is followed down to it.
// Nothing see-through is drawn, no pixel twice and no second picture of the town. The longer the way through the water, the less is left of what lies there.
vec3 into(vec3 wn, vec3 eye, out float clear) {
	clear = 0.0;
	vec3 look = normalize(at - eye), way = refract(look, normalize(vec3(wn.x * 0.3, 1.0, wn.z * 0.3)), 0.75);
	float x = at.x - river_x(at.z), slant = way.x - g_river.y * g_river.z * cos((at.z + g_river.w) * g_river.z) * way.z, fall_ = max(-way.y, 0.2);
	float t = down_to(x) / fall_;
	t = down_to(x + slant * t) / fall_;
	t = 0.5 * (t + down_to(x + slant * t) / fall_);
	float wall = max(0.0, (sign(slant) * g_river_half - x) / (abs(slant) < 0.02 ? 0.02 * sign(slant) : slant));
	bool stone = wall < t;
	t = min(t, wall);
	vec3 left = exp(-t * bed.z * vec3(1.15, 0.72, 0.70));
	if (left.g < 0.03) return paint;
	clear = left.g;
	vec3 p = at + way * t, c;
	float deep = p.y - at.y, near = smoothstep(0.9, 0.3, length(fwidth(at.xz)) / 0.8);
	if (stone) {
		float row = floor(deep / 0.3);
		c = mix(vec3(0.27, 0.27, 0.24), vec3(0.16, 0.24, 0.13), smoothstep(-0.1, -0.9, deep)) * (1.0 + near * (0.7 * fract(row * 0.61 + floor(p.z / 0.8 + row * 0.5) * 0.37) - 0.3));
	} else {
		// sand in soft banks, patches of weeds, and stones that lie about, each with a lit and a dark side
		vec2 u = waves(vec3(p.z * 0.62 + 1.3 * sin(p.x * 0.7), p.x * 1.1 + p.z * 0.37, 0.0)).xy, k = floor(p.xz / 0.9), h = fract(vec2(k.x * 0.1031 + k.y * 0.327, k.x * 0.713 + k.y * 0.1137) * 7.31);
		h = fract(h * (h.yx + 3.7) * 5.3);
		vec2 d = p.xz - (k + 0.3 + 0.4 * h) * 0.9;
		d = vec2(d.x * h.x + d.y * (1.0 - h.x), d.y * h.x - d.x * (1.0 - h.x));
		float big = 0.09 + 0.2 * h.x * h.y * 2.0, off = max(abs(d.x) + 0.45 * abs(d.y), abs(d.y) * 0.95 + 0.3 * abs(d.x)) / big, lies = near * step(h.y, 0.34 + 0.34 * u.y) * smoothstep(-1.9, -1.0, deep);
		c = SAND * (1.0 + 0.14 * u.x);
		c = mix(c, vec3(0.05, 0.16, 0.05) * (1.0 + 0.3 * u.y), smoothstep(0.25, 0.5, u.x * 0.6 + u.y * 0.4 + bed.w) * 0.85);
		c *= 1.0 - 0.45 * lies * smoothstep(1.6, 1.0, length(d - vec2(0.05, 0.04)) / big);
		c = mix(c, vec3(0.23, 0.19, 0.14) * (d.x + 0.6 * d.y < 0.0 ? 1.3 : 0.8) * (0.7 + 0.6 * h.x), lies * smoothstep(1.02, 0.94, off));
	}
	// the sun drawn on it by the waves, as a net that wanders
	vec2 q = waves(vec3(p.x * 2.3 + 0.9 * sin(p.z * 1.7 + g_time * 0.8), p.z * 2.1 + 0.9 * sin(p.x * 1.9 - g_time * 0.7), 0.0)).xy;
	c *= 1.0 + near * (1.0 - g_night) * 1.3 * smoothstep(0.3, 0.0, abs(q.x + q.y)) * exp(deep * 0.7);
	float bright = 0.4 + 0.6 * dot(paint, vec3(0.3, 0.5, 0.2)) / dot(mix(g_river_deep, g_river_light, 0.45), vec3(0.3, 0.5, 0.2));      // the shade and the facets of the surface stay
	return mix(paint, c * clamp(bright, 0.25, 1.7), left);
}

#ifdef OPENGL
/* What is seen of the bed takes the colour of the bed and only the brightness of the light on the water: channel by channel the sun made sand pink. */
vec3 through(vec3 seen, vec3 wn, vec3 eye, out float clear) {
	const vec3 weigh = vec3(0.3, 0.55, 0.15);
	vec3 own = max(encode(paint), vec3(0.04)), under = encode(into(wn, eye, clear));
	return mix(seen * under / own, under * dot(seen, weigh) / dot(own, weigh), smoothstep(0.03, 0.25, clear));
}
#endif
uniform vec4 mouth;     // of a stream in the east: from z to z, how far it reaches past the bank, how many more columns of faces fill it (0 = none)
float bay(float z) { return mouth.z * smoothstep(mouth.x - 2.0, mouth.x + 0.5, z) * (1.0 - smoothstep(mouth.y - 0.5, mouth.y + 2.0, z)); }   // the banks lie over what is too much of it

// Where corner i (counted from wall to wall) of row j is right now. The rows move along with the current, and each corner
// rises and sinks in its own time; on top of that, waves run down the river.
vec3 river_corner(float i, float j) {
	float way = g_time * SPEED / grid.y, own = j - floor(way);     // the number that this row keeps while it moves
	vec2 h = fract(vec2(i, mod(own, 512.0)) * vec2(0.1031, 0.1137)); h += dot(h, h.yx + 33.33); h = fract((h.xx + h.yy) * h.yx * vec2(1.0, 1.7));
	float half_ = g_river_half, inner = grid.x - 2.0, side_ = 0.0;
	if (i < 0.5) side_ = -half_;
	else if (i > grid.x - 0.5) side_ = half_;
	else {
		bool rim = i < 1.5 || i > grid.x - 1.5;
		side_ = mix(FOAM - half_, half_ - FOAM, (i - 1.0) / inner);
		side_ += rim ? -sign(side_) * 0.1 * h.x : (h.x - 0.5) * 0.62 * (2.0 * (half_ - FOAM) / inner);
	}
	float z = (j + fract(way) + (h.y - 0.5) * (i < 0.5 || i > grid.x - 0.5 ? 0.0 : 0.6)) * grid.y;
	if (mouth.w > 0.5 && i > grid.x - 0.5) {
		float out_ = bay(z), open_ = min(1.0, out_);
		side_ = half_ + out_ * (i - grid.x + 1.0 + (h.x - 0.5) * 0.55) / (mouth.w + 1.0);
		z += (h.y - 0.5) * 0.6 * open_ * grid.y;
	}
	float up = 0.075 * sin(h.x * 91.0 + g_time * (1.2 + h.y)) + 0.07 * sin(z * 1.15 - g_time * 2.3 + side_ * 0.45) + 0.03 * sin(side_ * 1.7 + z * 0.35 + g_time * 1.3);
	return vec3(river_x(z) + side_, level + fall(z) + up, z);
}
#endif

// The bit of sky in glass: blue by day, warm at dusk and dawn
vec3 sky_now() { return mix(vec3(0.42, 0.6, 0.82), vec3(1.0, 0.6, 0.36), clamp(g_night * 5.0, 0.0, 1.0)); }

#ifdef BACKDROP
void vertex() {
	vec4 p = INV_PROJECTION_MATRIX * vec4(VERTEX.xy * 2.0, 0.0, 1.0);
	ray = mat3(INV_VIEW_MATRIX) * (p.xyz / -p.z);
	haze = vec3(0.0);
	POSITION = vec4(VERTEX.xy * 2.0, 0.0, 1.0);
}
#else
void vertex() {
#ifdef CASCADE
	flow = vec3(UV, COLOR.r * 12.75);      // see ribbon() in tools/web/js/gastein.js
	own = COLOR.gb;
	UV = vec2(0.0);
#endif
#ifdef WATER
	// VERTEX says which of the two triangles of which field this is a corner of (scripts/river.gd). All three corners work out the
	// same for their face, so it has one colour and one light.
	float corner = mod(VERTEX.y, 3.0), second = VERTEX.y > 2.5 ? 1.0 : 0.0, i = VERTEX.x, j = VERTEX.z, turned_ = mod(i + j - floor(g_time * SPEED / grid.y), 2.0);
	vec3 p00 = river_corner(i, j), p10 = river_corner(i + 1.0, j), p01 = river_corner(i, j + 1.0), p11 = river_corner(i + 1.0, j + 1.0), A, B, C;
	if (turned_ < 0.5) { A = p00; B = second > 0.5 ? p11 : p01; C = second > 0.5 ? p10 : p11; }
	else { A = second > 0.5 ? p10 : p00; B = p01; C = second > 0.5 ? p11 : p10; }
	vec3 mid = (A + B + C) / 3.0;
	wake = vec3(0.0, 99.0, 0.0);
	float dark_ = 1.0;
	for (int k = 0; k < SPANS && spans[k].z + spans[k].w != 0.0; k++) {
		vec2 across = spans[k].zw, along = vec2(-across.y, across.x);
		float d = dot(mid.xz - spans[k].xy, along);
		dark_ *= 1.0 - 0.6 * smoothstep(4.6, 2.9, abs(d));      // the dark under the bridges
		if (d < -DECK - 5.0 || d > DECK + 9.0) continue;
		float bent_ = smoothstep(DECK - 1.5, DECK + 1.0, d), side_ = mix(dot(mid.xz - spans[k].xy, across), abeam(mid.xz, across.x), bent_) < 0.0 ? -1.0 : 1.0;      // behind the bridge the wake goes with the river round its bends
		vec2 foot_ = spans[k].xy + across * side_ * pier(), nose = foot_ - along * (DECK + 0.75);
		float own_ = float(k) * 2.3 + side_, high = 0.05 + 0.2 * surge(own_);
		A.y += high * exp(-1.6 * dot(A.xz - nose, A.xz - nose)); B.y += high * exp(-1.6 * dot(B.xz - nose, B.xz - nose)); C.y += high * exp(-1.6 * dot(C.xz - nose, C.xz - nose));      // it swells up in front of a pier
		vec2 here_ = (corner < 0.5 ? A : corner < 1.5 ? B : C).xz;
		wake = vec3(mix(dot(here_ - foot_, across), abeam(here_, across.x) - side_ * pier(), bent_), dot(here_ - spans[k].xy, along), own_);
	}
	VERTEX = corner < 0.5 ? A : corner < 1.5 ? B : C;
	NORMAL = normalize(cross(B - A, C - A));
	if (NORMAL.y < 0.0) NORMAL = -NORMAL;
	float tip = dot(NORMAL.xz, vec2(-0.55, 0.83)) * 2.7 * (1.0 - 0.45 * smoothstep(45.0, 150.0, distance(CAMERA_POSITION_WORLD, mid))), bank = g_river_half - abs(mid.x - river_x(mid.z));
	vec3 tone = mix(g_river_deep, g_river_light, 0.4 + 0.3 * sin(mid.z * 0.13 + mid.x * 0.35 - g_time * 0.12) + 0.4 * smoothstep(2.2, 0.4, bank));
	tone *= mix(0.80, 1.10, smoothstep(0.75 * g_river_half, 0.3, bank));      // deep in the middle, shallow along the banks
	if (SIMPLE) tone = mix(tone, SAND * vec3(0.75, 0.95, 1.0), 0.8 * exp(-1.6 * bed.z * down_to(g_river_half - bank)));      // the short form of into(), once for all of a face
	tone = tip > 0.0 ? mix(tone, vec3(0.55, 0.84, 0.95), min(tip, 1.4) * 0.34) : tone * (1.0 + 0.32 * max(tip, -1.3));   // turned to the sky, or away from it
	tone = mix(tone, vec3(0.86, 0.97, 1.0), smoothstep(1.15, 1.45, tip) * 0.6);                                     // the brightest ones glint
	float wall = i < 0.5 || i > grid.x - 1.5 ? 1.0 : 0.0;
	if (mouth.w > 0.5 && i > grid.x - 1.5) wall *= 1.0 - min(1.0, bay(mid.z));                                       // none across the mouth
	tone = mix(tone, vec3(0.80, 0.94, 0.95), wall * (0.5 + 0.25 * sin(mid.z * 1.3 - g_time * 1.4)));               // foam along the walls
	if (g_floor_box.z > 0.0) tone *= textureLod(g_floor, (mid.xz - g_floor_box.xy) * g_floor_box.zw, 0.0).r * 1.25;      // the shade of the walls
	tone *= dark_;
	NORMAL = normalize(NORMAL * vec3(1.6, 1.0, 1.6));
	UV = vec2(-0.0001, 0.18);
	COLOR = vec4(0.2, 0.6, 0.65, 0.0);
#endif
#if defined(PLATE) && !defined(ONLY_READY)
	stirs = UV.x == 0.0 ? 0.0 : 1.0;
#endif
	vec3 tint = vec3(1.0);
#ifdef GLIDE
	// People and cars: MODEL_MATRIX is a message from scripts/glide.gd, "from here to there in so many milliseconds".
	float own = fract(MODEL_MATRIX[3].z), sec = floor(MODEL_MATRIX[3].z) * 0.001, way = clamp((g_time - MODEL_MATRIX[2].z) / max(sec, 0.001), 0.0, 1.0);
	float yaw = mix(MODEL_MATRIX[2].x, MODEL_MATRIX[2].y, way), size = mix(MODEL_MATRIX[3].x, MODEL_MATRIX[3].y, way);
#ifdef TINTED
	vec2 tilt = floor(MODEL_MATRIX[3].xy * 0.1 + 0.5);        // on a ramp: how steep, see tilted() in glide.gd
	size = mix(MODEL_MATRIX[3].x - tilt.x * 10.0, MODEL_MATRIX[3].y - tilt.y * 10.0, way);
	float climbs = mix(tilt.x, tilt.y, way) * 0.002;
#endif
	float pace = length(MODEL_MATRIX[1].xz - MODEL_MATRIX[0].xz) / max(sec, 0.001);   // metres per second
	pace *= 1.0 - smoothstep(0.05, 0.35, g_time - MODEL_MATRIX[2].z - sec);     // whoever has arrived and hears nothing new stands still
#ifdef PERSON
	int does_ = int(INSTANCE_CUSTOM.x + 0.5);        // see below: from 2 on a pose, from 5 on the movement into it or out of it
	if (does_ > 1) pace = 0.0;
	if (does_ > 4) way = way * way * (3.0 - 2.0 * way);
#endif
	vec3 here = mix(MODEL_MATRIX[0].xyz, MODEL_MATRIX[1].xyz, way);
	mat3 turn = mat3(vec3(cos(yaw), 0.0, -sin(yaw)), vec3(0.0, 1.0, 0.0), vec3(sin(yaw), 0.0, cos(yaw)));
#ifdef PERSON
	float gait = g_time * (10.6 + 4.4 * own) + own * 40.0, walks = smoothstep(0.2, 1.1, pace), swing = sin(gait) * walks;     // small steps for who hardly moves
#endif
#endif
#ifdef FX
	// Confetti, drops and flames: MODEL_MATRIX says how each one was thrown (scripts/fx.gd), the rest is worked out here.
	vec3 here = MODEL_MATRIX[0].xyz, v = MODEL_MATRIX[1].xyz, size = vec3(0.0);
	mat3 turned = mat3(1.0);
	int kind = int(INSTANCE_CUSTOM.a + 0.5);
	if (kind == 0) {
		float g = MODEL_MATRIX[2].x, drag = MODEL_MATRIX[2].y, age = g_time - MODEL_MATRIX[2].z, life = abs(MODEL_MATRIX[3].x), r = MODEL_MATRIX[3].z, f = age / life;
		if (f >= 0.0 && f < 1.0) {
			size = vec3(MODEL_MATRIX[3].y * (MODEL_MATRIX[3].x < 0.0 ? (0.5 + f * 2.0) * (1.0 - f) * 1.8 : min(1.0, (1.0 - f) * 3.0)));
			float high = max(0.0, here.y - 0.15), land = 1e6, falls = 1e6;      // when it lands, and when it falls no faster
			if (g > 0.0) land = (v.y + sqrt(v.y * v.y + 2.0 * g * high)) / g;
			if (g > 0.0 && drag > 0.0) {
				falls = max(0.0, (v.y + 2.2) / g);
				if (land > falls) land = falls + (high + v.y * falls - 0.5 * g * falls * falls) / 2.2;
			}
			float a = min(age, falls), b = min(age, land), slide = b + 0.07 * (1.0 - exp(-(age - b) / 0.07));
			if (drag > 0.0) slide = (1.0 - exp(-drag * slide)) / drag;
			here = vec3(here.x + v.x * slide, max(0.15, here.y + v.y * a - 0.5 * g * a * a - 2.2 * (age - a)), here.z + v.z * slide);
			vec3 e = vec3(r + age * 6.0, r * 2.0 + age * 5.0, age * 4.0), c = cos(e), s = sin(e);
			turned = mat3(vec3(c.y, 0.0, -s.y), vec3(0.0, 1.0, 0.0), vec3(s.y, 0.0, c.y)) * mat3(vec3(1.0, 0.0, 0.0), vec3(0.0, c.x, s.x), vec3(0.0, -s.x, c.x)) * mat3(vec3(c.z, s.z, 0.0), vec3(-s.z, c.z, 0.0), vec3(0.0, 0.0, 1.0));
		}
	} else if (kind == 1) {
		// a drop: slim along its way, longer the faster it is; where it meets the water it runs out as a flat ring
		float sec = MODEL_MATRIX[2].x, u = fract(g_time / sec + MODEL_MATRIX[2].y) * sec, s = (0.055 + 0.025 * fract(MODEL_MATRIX[2].y * 7.3)) * (MODEL_MATRIX[2].z < 0.0 ? 0.6 : 1.0);
		float floor_ = 0.3 + MODEL_MATRIX[2].z, land = (v.y + sqrt(max(0.0, v.y * v.y + 18.0 * (here.y - floor_)))) / 9.0, a = min(u, land), on = (u - land) / max(0.05, sec - land);
		vec3 way_ = normalize(vec3(v.x, v.y - 9.0 * a, v.z) + vec3(1e-4, 0.0, 0.0)), side = normalize(cross(way_, vec3(0.0, 0.0, 1.0)));
		here = vec3(here.x + v.x * a, max(floor_, here.y + v.y * a - 4.5 * a * a), here.z + v.z * a);
		if (on < 0.0) { size = vec3(s, s * (1.5 + 0.35 * abs(v.y - 9.0 * a)), s); turned = mat3(side, way_, cross(side, way_)); }
		else size = vec3(s * (1.5 + 3.0 * on), s * 0.35 * (1.0 - on), s * (1.5 + 3.0 * on)) * step(on, 0.98);
	} else {
		float i = v.x, big = v.y, u = fract(g_time * 1.5 + i * 0.25 + abs(here.x)), s = 0.21 * (1.0 - u) * (0.8 + sin(g_time * 20.0 + i) * 0.2) * big;
		size = vec3(s, s * 1.4, s);
		here += vec3(sin(g_time * 8.0 + i * 2.0) * 0.08, u * 0.9 * big, 0.0);
	}
#endif
#if defined(TINTED) && !defined(DEPTH)
	// Cars (tools/car_parts.gd marks their parts, scripts/traffic.gd says what they do). INSTANCE_CUSTOM.a = 0: only the paint.
	// Else 1 + indicators (0 none, 1 left, 2 right, 3 all) * 2 * 15 * 15 + braking * 15 * 15 + how far the front wheels are turned at first * 15 + and in the end
	if (UV2.y > 0.5) {
		int does = int(INSTANCE_CUSTOM.a + 0.5) - 1;
		if (does < 0) { if (UV2.y < 2.5) VERTEX = vec3(0.0); }
		else if (UV2.y > 20.0) {
			float to = float(does % 15 - 7), from = float((does / 15) % 15 - 7);
#ifdef GLIDE
			to = mix(from, to, way);
#endif
			float r = to * 0.09, c = cos(r), s = sin(r);
			vec2 hub = vec2(-2.0 - UV2.x, UV2.y - 40.0), p = VERTEX.xz - hub;
			VERTEX.xz = hub + vec2(p.x * c + p.y * s, p.y * c - p.x * s);
		} else if (UV2.y > 2.5) { if ((does / 225) % 2 == 1) UV.y = 1.1; }
		else {
			float beat = g_time * 1.5;
#ifdef GLIDE
			beat += own;
#endif
			if (((does / 450) & (UV2.y < 1.5 ? 1 : 2)) != 0 && fract(beat) < 0.5) UV.y = 1.3;
		}
	}
#endif
#ifndef DEPTH   // shadows need none of this, and those of trees hold still
	glow = UV.y;
	wet = UV.x < 0.0 ? (UV.x > -0.025 ? 0.4 : 1.0) : 0.0;
	leafy = 0.0;
	if (UV.x > 0.0 && UV.x < 0.05) {   // grass sways more
		leafy = 1.0 + fract(sin(dot(MODEL_MATRIX[3].xz, vec2(12.9898, 78.233))) * 437.5453);
		if (UV.x < 0.0045) leafy = UV.x < 0.003 ? 1.44 + 0.3 * (leafy - 1.0) : 1.43 + 0.56 * (leafy - 1.0);      // the woods on the mountains (tools/alps.py) have no pink blossoms; larches and birches turn golden, maples red as well
#ifndef TREE
		if (UV2.x > 0.0) leafy = 1.0 + UV2.x;     // the trees of the town are one model; what stands on its own goes by its place
#endif
	}
	// Up to two thirds of the shops are lit and a quarter to a half of the windows. Each has its own number (UV.y); a third of them change their mind now and then.
	lamp_ = vec3(0.0);      // INSTANCE_ID: the same house stands in many places
	if (UV.y < 0.0 && UV.y > -1.0) {
		float id = floor(-UV.y * 4096.0 + 0.5) + float(INSTANCE_ID % 512) * 13.0, a = fract(id * 0.61803), b = fract(id * 0.75488), when = floor(g_time / (22.0 + 50.0 * b) + a * 9.0);
		lamp_on = step(fract(a * 7.31 + b * 3.17 + (b < 0.34 ? fract(when * 0.38197) : 0.0)), g_win * mix(0.68, 0.24, -UV.y));
		lamp_hue = fract(a * 3.71 + b * 5.13);
	}
	vec3 rest = VERTEX;            // where a leaf is without wind: its shadow holds still, so that is where to look it up
#ifndef WATER
	if (UV.x > 0.0) {
		float w = sin(g_time * 2.4 + VERTEX.x * 0.9 + VERTEX.y * 1.1 + VERTEX.z * 0.7) * UV.x;
		VERTEX.x += w; VERTEX.z += w * 0.6;
	} else if (UV.x < 0.0) {
		if (VERTEX.y < -0.7 && UV.y < 0.2 && g_river_half > 0.0 && abs(VERTEX.x - river_x(VERTEX.z)) < g_river_half + 0.15) VERTEX = vec3(0.0);   // the river as it is in the model: scripts/river.gd has a better one
		else VERTEX.y += (sin(g_time * 2.0 + VERTEX.x * 1.7 + VERTEX.z * 1.1) + sin(g_time * 1.3 - VERTEX.x * 0.8 + VERTEX.z * 2.1)) * -UV.x * 0.5;
	}
#endif
#ifdef TINTED
	if (UV2.x > 0.5) tint = INSTANCE_CUSTOM.rgb;
#endif
#ifdef PANES
	pane.z = floor(UV2.y / 32.0 + 0.5);
	spot = vec2(UV2.x, UV2.y - 32.0 * pane.z);
	pane.xy = abs(spot);
#endif
#ifdef FX
	if (kind == 2) { float u = fract(g_time * 1.5 + v.x * 0.25 + abs(MODEL_MATRIX[0].x)); tint = u < 0.4 ? vec3(1.0000, 0.6445, 0.0452) : u < 0.7 ? vec3(1.0000, 0.2918, 0.0144) : vec3(0.8879, 0.0823, 0.0242); }
#endif
#ifdef TREE
	// no two trees alike: the green leaves of each take a shade of their own, yellower or bluer, lighter or darker
	float h = fract(sin(dot(MODEL_MATRIX[3].xz, vec2(12.9898, 78.233))) * 43758.5453);
	if (COLOR.g > COLOR.r * 1.15 && COLOR.g > COLOR.b) {
		tint = mix(vec3(0.82, 1.0, 0.8), vec3(1.16, 1.05, 0.72), h) * (0.86 + 0.28 * fract(h * 7.31));
		tint *= 0.8 + 0.25 * smoothstep(0.6, 3.0, VERTEX.y);   // the crown is darker underneath, where the leaves shade each other
	} else if (COLOR.r > 0.85 && COLOR.b > COLOR.g && COLOR.g > 0.5) {   // blossoms: deeper pink or paler
		tint = mix(vec3(1.0, 0.86, 0.93), vec3(1.0, 1.07, 1.04), h);
	}
#endif
#endif
#ifdef PERSON
	// custom = 1 while they wait, 2 sits, 3 takes a photo, 4 poses for one, 5 sits down, 6 gets up, 7 lifts the camera, 8 lowers it, 9 reaches out, 10 and 11 the same in a chair, and back, 12 plays the guitar, 13 claps, 14 listens, 15 bends down with a coin; skin + 6 hair + 60 shirt, pants + 12 hat + 96 pack, what they wear (1 long hair, 2 hat, 4 pack, 8 flag, 16 no shirt: a VIP in robes, 32 camera, 64 shopping bag, 128 ice cream, 256 cup, 512 an umbrella in the other hand)
	int part = int(UV2.x + 0.5), a = int(INSTANCE_CUSTOM.y + 0.5), b = int(INSTANCE_CUSTOM.z + 0.5), wear = int(INSTANCE_CUSTOM.w + 0.5);
	bool show = true;
	float sit = does_ == 2 || does_ == 10 || does_ == 11 ? 1.0 : does_ == 5 ? way : does_ == 6 ? 1.0 - way : 0.0, aim = does_ == 3 ? 1.0 : does_ == 7 ? way : does_ == 8 ? 1.0 - way : 0.0;
	if (part < 2) {
		float r = swing * (part == 0 ? 0.75 : -0.75), c = cos(r), s = sin(r);
		VERTEX.yz = vec2(VERTEX.y * c - VERTEX.z * s, VERTEX.y * s + VERTEX.z * c);
		VERTEX.yz = vec2(VERTEX.y * (1.0 - 0.15 * sit), VERTEX.z - VERTEX.y * 0.8 * sit);      // the knees bend, and the feet stay where they are while the rest sinks onto the seat
		tint = pants[b % 12];
	} else if (part == 2) { tint = shirt[a / 60]; show = (wear & 16) == 0; }
	else if (part == 3) tint = skin[a % 6];
	else if (part < 6) { tint = hair[(a / 6) % 10]; show = ((wear & 1) == 1) == (part == 5); }
	else if (part == 6) { tint = hats[(b / 12) % 8]; show = (wear & 2) > 0; }
	else if (part == 7) { tint = packs[b / 96]; show = (wear & 4) > 0; }
	else show = (wear & (part == 8 ? 8 : part == 9 ? 32 : 64 + 128 + 256)) > 0;
	if (UV2.y > 0.5) tint = skin[a % 6];                                          // hands
	if ((part == 4 || part == 5) && (wear & 2) > 0) VERTEX.y = min(VERTEX.y, 0.34);      // under a hat the hair lies flat
	bool sits = does_ == 2;
	if (part == 2 && abs(VERTEX.z) < 0.1 && ((wear & 896) > 0 || does_ > 2 && does_ != 4)) {      // arms that hold something, from the shoulder
		float sip = sits ? smoothstep(0.75, 0.85, fract(g_time * 0.11 + own * 7.0)) * (1.0 - smoothstep(0.93, 1.0, fract(g_time * 0.11 + own * 7.0))) : 1.0;
		float r = 0.0, y = VERTEX.y - 0.4;
		if (does_ == 5 || does_ == 6) r = 0.6 * sin(way * 3.14159);         // they feel for the seat behind them
		else if (does_ == 12) { r = VERTEX.x < 0.0 ? -0.85 + 0.22 * sin(g_time * 11.0 + own * 9.0) : -1.25 - 0.12 * step(0.5, fract(g_time * 0.45 + own)); VERTEX.x -= VERTEX.x < 0.0 ? y * 0.35 : y * 0.1; }      // one hand on the strings, the other one on the neck
		else if (does_ == 15) r = VERTEX.x > 0.0 ? -0.9 * sin(way * 3.14159) : 0.0;
		else if (does_ == 13) { r = -1.4; VERTEX.x *= 1.0 + y * (0.55 + 0.45 * sin(g_time * 15.0 + own * 40.0)); }
		else if (aim > 0.0) { r = -1.75 * aim; VERTEX.x *= 1.0 + y * 0.9 * aim; }
		else if (VERTEX.x < 0.0) r = (wear & 512) > 0 ? -1.45 : 0.0;
		else r = does_ == 9 ? -1.9 * way : does_ == 10 ? -1.25 * way : does_ == 11 ? -1.25 * (1.0 - way) : (wear & 384) > 0 ? mix(-1.25, -1.9, sip) : 0.0;
		VERTEX.yz = vec2(0.4 + y * cos(r) - VERTEX.z * sin(r), y * sin(r) + VERTEX.z * cos(r));
	}
	if (part == 9) VERTEX = vec3(VERTEX.x, mix(VERTEX.y, min(VERTEX.y, 0.35) + 0.45, aim), VERTEX.z + 0.2 * aim);
	if (part == 10 && (wear & 384) > 0) {        // an ice cream or a cup in the right hand, made of the shopping bag
		vec3 v = VERTEX - vec3(0.4, -0.3, 0.02);
		bool top = abs(v.x) < 0.03;              // its handles
		float up_ = top ? step(0.25, v.y) : step(0.1, v.y), sip = sits ? smoothstep(0.75, 0.85, fract(g_time * 0.11 + own * 7.0)) * (1.0 - smoothstep(0.93, 1.0, fract(g_time * 0.11 + own * 7.0))) : 1.0;
		vec2 c = vec2(sign(v.x), top ? sign(abs(v.z) - 0.07) : sign(v.z));
		vec3 hand = mix(vec3(0.27, 0.28, 0.42), vec3(0.25, 0.52, 0.4), sip);
		if ((wear & 128) > 0) {
			VERTEX = hand + (top ? vec3(c.x * mix(0.105, 0.06, up_), mix(0.18, 0.36, up_), c.y * mix(0.105, 0.06, up_)) : vec3(c.x * mix(0.02, 0.085, up_), up_ * 0.19, c.y * mix(0.02, 0.085, up_)));
			if (top) tint = own < 0.33 ? vec3(3.6, 1.2, 5.5) : own < 0.66 ? vec3(3.7, 6.4, 9.0) : vec3(1.0, 5.6, 7.5);
		} else {
			VERTEX = hand + vec3(c.x * 0.055, up_ * 0.12, c.y * 0.055);
			tint = vec3(1.3, 1.9, 3.8);
			if (top) VERTEX = vec3(0.0);
		}
	}
	// Who waits does something else every few seconds: 0 looks around, 1 checks the phone, 2 taps a foot, 3 shifts their weight, 4 rocks on their toes, 5 waves
	float sways = 0.0, rises = 0.0;
	if (does_ > 0 && pace < 0.3 && (does_ < 3 || does_ == 4 || does_ == 16)) {
		float slot = g_time * 0.2 + own * 17.0, f = fract(slot);
		int act = int(fract(sin(floor(slot) * 12.9 + own * 78.2) * 437.585) * 6.0);
		if (sits) act = act < 3 ? 0 : 6;         // looks round now and then
		if (does_ == 16 && act != 0 && act != 3) act = 7;      // a hand goes to what lies in front of them, the head follows it
		if (act == 1 && (wear & 512) > 0) act = 0;
		float much = smoothstep(0.0, 0.12, f) * (1.0 - smoothstep(0.85, 1.0, f));
		if (does_ == 4) { act = own < 0.6 ? 5 : 6; much = 1.0; }
		if (part > 2 && part < 7) {
			float yaw = act == 0 ? sin(f * 6.283) * 1.0 * much : act == 1 ? -0.25 * much : act == 7 ? 0.3 * sin(f * 12.566) * much : 0.0, nod = act == 1 || act == 7 ? 0.35 * much : 0.0;
			VERTEX.yz = vec2(VERTEX.y * cos(nod) - VERTEX.z * sin(nod), VERTEX.y * sin(nod) + VERTEX.z * cos(nod));
			VERTEX.xz = vec2(VERTEX.x * cos(yaw) + VERTEX.z * sin(yaw), VERTEX.z * cos(yaw) - VERTEX.x * sin(yaw));
		} else if (part == 2 && abs(VERTEX.z) < 0.1) {      // an arm, from the shoulder
			float r = act == 1 && VERTEX.x < 0.0 ? -1.35 * much : act == 5 && VERTEX.x > 0.0 ? (-2.75 + 0.3 * sin(g_time * 7.0)) * much : act == 4 ? 0.45 * much : act == 7 ? (VERTEX.x > 0.0 ? -1.05 - 0.4 * sin(f * 25.13) : -0.7 + 0.3 * sin(f * 12.566)) * much : 0.0;
			float y = VERTEX.y - 0.4;
			if (act == 5 && VERTEX.x > 0.0) VERTEX.x -= y * 1.5 * much;      // past the hair
			VERTEX.yz = vec2(0.4 + y * cos(r) - VERTEX.z * sin(r), y * sin(r) + VERTEX.z * cos(r));
		} else if (part == 1 && act == 2) {
			float r = -0.3 * abs(sin(g_time * 6.0)) * much;
			VERTEX.yz = vec2(VERTEX.y * cos(r) - VERTEX.z * sin(r), VERTEX.y * sin(r) + VERTEX.z * cos(r));
		}
		if (act == 7) sways = 0.05 * sin(f * 12.566) * much;
		if (act == 3) sways = sin(f * 6.283) * 0.09 * much;
		else if (act == 4) rises = (0.5 - 0.5 * cos(f * 25.13)) * 0.05 * much;
	}
	if (does_ == 12 || does_ == 14) sways = sin(g_time * 2.8 + (does_ == 14 ? own * 1.5 : 0.0)) * 0.06;     // in time with the music
	if (part > 2 && part < 7) VERTEX += vec3(0.0, 0.47, 0.01);
	if (part > 1 && (does_ == 5 || does_ == 6 || does_ == 15)) {      // down and up they lean forward
		float r = (does_ == 15 ? 1.1 : 0.55) * sin(way * 3.14159);
		VERTEX.yz = vec2(VERTEX.y * cos(r) - VERTEX.z * sin(r), VERTEX.y * sin(r) + VERTEX.z * cos(r));
	}
	if (!show) VERTEX = vec3(0.0);
#endif
#ifdef PET
	// Dogs and pigeons (scripts/scenes.gd). UV2.x = 0 the coat, 1 and 2 two pairs of legs, 3 tail, 4 the face with its own colours, 5 wings, 6 the head of a dog, 7 and 8 the cover of an umbrella and its stick; custom = colour, and 1 for a bird, 2 a dog that sits, 3 sits down, 4 gets up, from 8 on an umbrella: 8 + 16 * how far it is open at first + and in the end, in fifteenths
	int part = int(UV2.x + 0.5);
	int does_ = int(INSTANCE_CUSTOM.w + 0.5);
	float opens = does_ < 8 ? 0.0 : mix(float((does_ - 8) / 16), float((does_ - 8) % 16), way) / 15.0;
	bool wild = does_ == 5 || does_ == 6;               // an animal of the mountains (scripts/wildlife.gd): 5 it grazes, 6 its head is up
	bool bird = does_ == 1, flies = bird && pace > 2.0 && way > 0.0 && way < 1.0;
	tint = part == 4 || part == 8 || bird && (part == 1 || part == 2) ? vec3(1.0) : INSTANCE_CUSTOM.rgb;
	float runs = flies || way == 0.0 || way == 1.0 ? 0.0 : step(0.2, pace), top = bird ? 0.09 : wild ? 0.62 : 0.2;
	if (part == 1 || part == 2) {
		VERTEX.z += max(0.0, top - VERTEX.y) * sin(g_time * (bird ? 22.0 : wild ? 6.0 : 14.0) + own * 40.0 + (part == 2 ? 3.14159 : 0.0)) * (wild ? 0.42 : 0.8) * runs;
		if (flies) VERTEX = vec3(0.0, top, 0.0);
	} else if (part == 3) VERTEX.x += max(0.0, -0.2 - VERTEX.z) * sin(g_time * 11.0 + own * 40.0) * 0.8;
	else if (part == 5) VERTEX = flies ? VERTEX + vec3(0.0, abs(VERTEX.x) * sin(g_time * 26.0 + own * 40.0) * 1.2, 0.0) : vec3(0.0, top, 0.0);
	if (bird && !flies && part != 1 && part != 2) {      // looks for crumbs
		float r = 0.75 * smoothstep(0.55, 0.6, fract(g_time * 0.45 + own * 9.0)) * abs(sin(g_time * 8.0 + own * 40.0)), y = VERTEX.y - top;
		VERTEX.yz = vec2(top + y * cos(r) - VERTEX.z * sin(r), y * sin(r) + VERTEX.z * cos(r));
	}
	if (does_ == 5 && part == 6) {                      // down to the grass, and now and then up to look around
		float u = fract(g_time * 0.045 + own * 9.0), r = 1.95 * smoothstep(0.0, 0.07, u) * (1.0 - smoothstep(0.72, 0.8, u)), y = VERTEX.y - 0.78, z = VERTEX.z - 0.42;
		r += 0.05 * sin(g_time * 5.0 + own * 40.0) * step(1.5, r);
		VERTEX.yz = vec2(0.78 + y * cos(r) - z * sin(r), 0.42 + y * sin(r) + z * cos(r));
	}
	float sit = does_ == 2 ? 1.0 : does_ == 3 ? way : does_ == 4 ? 1.0 - way : 0.0;
	if (sit > 0.0 && part != 1 && part != 2) {           // it goes down on its hind legs; the head stays level
		bool head = part == 4 || part == 6;
		float r = -0.75 * sit, y = (head ? 0.42 : VERTEX.y) - 0.3, z = (head ? 0.2 : VERTEX.z) + 0.2;
		vec2 v = vec2(0.3 - 0.17 * sit + y * cos(r) - z * sin(r), y * sin(r) + z * cos(r) - 0.2);
		VERTEX.yz = head ? VERTEX.yz - vec2(0.42, 0.2) + v : v;
	} else if (sit > 0.0 && VERTEX.z < 0.0) VERTEX.yz = vec2(VERTEX.y * (1.0 - 0.6 * sit), VERTEX.z + 0.12 * sit * (1.0 - VERTEX.y / 0.22));
	else if (sit > 0.0) VERTEX.y *= 1.0 + 0.5 * sit;     // the front legs are straight, up to the chest
	if (does_ > 7) {      // over the head of somebody, whose message it shares: it goes up and down with their steps
		float wide = smoothstep(0.3, 1.0, opens), y = VERTEX.y;
		if (part == 7) { VERTEX.xz *= mix(0.12, 1.0, wide); VERTEX.y = mix(1.56 - (1.56 - y) * 2.6, y, wide); }
		VERTEX = (VERTEX - vec3(0.0, 0.3, 0.0)) * min(1.0, opens * 4.0) + vec3(0.0, 0.3, 0.0) + vec3(-0.2, -0.1 + 0.09 * own, 0.2);
		VERTEX.xz += vec2(0.1, -0.13) * max(0.0, VERTEX.y - 0.3);      // held over the head, not beside it
		here.y += (0.42 + abs(cos(g_time * (10.6 + 4.4 * own) + own * 40.0)) * 0.07 * smoothstep(0.2, 1.1, pace)) * size;
		pace = 0.0;
	}
	if (flies) here.y += (1.6 + 0.3 * length(MODEL_MATRIX[1].xz - MODEL_MATRIX[0].xz)) * 4.0 * way * (1.0 - way);
#endif
#ifdef FX
	here.y += rise(here.xz);
	at = here + turned * (VERTEX * size);
#elif defined(GLIDE)
#ifdef WHEELS   // both axles on the road, as Relief.ride() does it for vehicles that are nodes
	vec2 axle = turn[2].xz * 0.75;
	float fore = rise(here.xz + axle), aft = rise(here.xz - axle);
	here.y += (fore + aft) * 0.5;
	vec3 along = normalize(vec3(axle.x * 2.0, fore - aft, axle.y * 2.0));
	turn = mat3(turn[0], cross(along, turn[0]), along);
#else
	here.y += rise(here.xz);
#endif
#ifdef TINTED
	if (climbs != 0.0) { vec3 up_ = normalize(turn[2] + vec3(0.0, climbs, 0.0)); turn = mat3(turn[0], cross(up_, turn[0]), up_); }      // the ramp of a road on pillars
#endif
#ifdef PERSON
	float lean = swing * 0.05 + sways, up = 0.42 + rises + mix(sin(g_time * 2.0 + own * 40.0) * 0.012, abs(cos(gait)) * 0.07, walks);
	mat3 turned = turn * mat3(vec3(cos(lean), sin(lean), 0.0), vec3(-sin(lean), cos(lean), 0.0), vec3(0.0, 0.0, 1.0));
	at = here + vec3(0.0, up * size, 0.0) + turned * VERTEX * size;
#else
	mat3 turned = turn;
	at = here + vec3(0.0, abs(sin(g_time * 9.0 + own * 40.0)) * 0.018 * step(0.5, pace), 0.0) + turned * VERTEX * size;
#endif
#elif defined(DEPTH)
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	VERTEX = vec3(squash.z, 0.0, squash.w) + (VERTEX - vec3(squash.z, 0.0, squash.w)) * squash.xyx;
#else
	at = (MODEL_MATRIX * vec4(UV.x > 0.0 ? rest : VERTEX, 1.0)).xyz;
	VERTEX = vec3(squash.z, 0.0, squash.w) + (VERTEX - vec3(squash.z, 0.0, squash.w)) * squash.xyx;
#endif
	// up the hills with it: people stand straight, cars lean with the road
	over_ground = at.y - rise(at.xz);
#if defined(GLIDE) || defined(FX)
	vec3 hill = ground_at(here.xz);
#ifdef TINTED
	hill.r += dot(hill.gb, at.xz - here.xz);
#endif
	at.y += hill.r;
#elif !defined(WATER)
#if defined(TINTED) || defined(UPRIGHT)
	vec3 hill = ground_at(over_ground < 0.35 ? at.xz : MODEL_MATRIX[3].xz);      // houses stand upright, only their feet follow the ground
#else
	vec3 hill = ground_at(at.xz);
#endif
	at.y += hill.r;
#if defined(OPENGL) && defined(DEPTH)
	crown_at = crown_from > 0.0 ? floor((MODEL_MATRIX[3].y + crown_from * length(MODEL_MATRIX[1].xyz) + ground_at(MODEL_MATRIX[3].xz).r) * 2.0 + 0.5) : 0.0;
	stem = at.xz - MODEL_MATRIX[3].xz;
#endif
	mat3 stands = mat3(MODEL_MATRIX);        // straight up, whichever way the model is turned: the sails of a mill, the wings of a bird
	VERTEX += hill.r * vec3(stands[0].y, stands[1].y, stands[2].y) / max(vec3(dot(stands[0], stands[0]), dot(stands[1], stands[1]), dot(stands[2], stands[2])), vec3(1e-6));
#endif
#ifndef DEPTH
	paint = mix(COLOR.rgb / 12.92, pow((COLOR.rgb + 0.055) / 1.055, vec3(2.4)), step(0.04045, COLOR.rgb)) * tint;
#ifdef WATER
	paint = tone;
#endif
#ifndef PLATE
	if (drives > 0.5 && UV.y < 0.0 && UV.y > -1.0005 && lamp_on < 0.5) {      // from here on it is a face like any other, whose light is worked out once and not for every pixel
		paint = mix(paint, sky_now(), (1.0 - g_night) * 0.21);
		UV.y = 0.0;
		glow = 0.0;
	}
#endif
#endif
#ifdef STUFF
#ifdef PANES
	vec3 looks = normalize(mat3(MODEL_MATRIX) * NORMAL);
	made = made_of(COLOR.rgb, int(pane.z), UV.x, looks) + ((int(pane.z) == 21 || UV.x <= 0.0) && ground_face(COLOR.rgb, int(pane.z), looks) ? 64.0 : 0.0);      // the lowest boughs of a fir are no ground
#else
	made = made_of(COLOR.rgb, 0, UV.x, normalize(mat3(MODEL_MATRIX) * NORMAL));
#endif
#endif
#if defined(OPENGL) && !defined(DEPTH)
	haze = encode(g_haze);
#endif
#ifdef READY
	// The same sums as in fragment(), for a face that has the same light all over
	soft = SIMPLE ? vec2(haze_at(-(VIEW_MATRIX * vec4(at, 1.0)).z), cloud_shade()) : vec2(0.0);
	ready = uvec4(0u);
	side = 0u;
#ifdef ONLY_READY
	if (true) {      // water and leaves in the wind keep the light they have at rest
#else
#ifdef CASCADE
	if (false) {
#else
	if (COLOR.a < 0.6 && g_night == 0.0 && shine == 0.0 && g_border > 0.0) {
#endif
#endif
#ifdef GLIDE
		vec3 wn = turned * NORMAL;
#else
		mat3 m = mat3(MODEL_MATRIX);
		vec3 wn = normalize(mat3(cross(m[1], m[2]), cross(m[2], m[0]), cross(m[0], m[1])) * NORMAL);
#endif
		if (dot(wn, CAMERA_POSITION_WORLD - at) < 0.0) wn = -wn;
#if !defined(GLIDE) && !defined(FX) && !defined(WATER)
		if (over_ground < 0.35 && wn.y > 0.95) wn = normalize(vec3(-1.8 * hill.g, 1.0, -1.8 * hill.b));      // a little steeper than it is, so that the hills can be seen
#endif
		bool green = COLOR.g > COLOR.r * 1.15 && COLOR.g > COLOR.b, plain = COLOR.a < 0.25 && !turf(COLOR.rgb, wn.y) && cobbled(COLOR.rgb) < 0.5;
#ifdef TREE
		plain = plain && !green;   // lighter towards the top
#endif
#ifdef PANES
		plain = plain && int(made + 0.5) % 16 != 10 && pane.z < 0.5 && !(over_ground < (g_rise.w > 0.0 ? 1.2 : 0.04) && wn.y > 0.3);   // what is painted differs from pixel to pixel: the ground, too (tools/floor.py)
#endif
#ifdef NIGHT
		plain = false;
#endif
#ifndef ONLY_READY
		plain = plain && (UV.y >= 0.0 || UV.y < -1.001);                                             // glass mirrors the sky
#endif
		plain = plain && !(g_season.x > 0.0 && wn.y > 0.2 && (g_season.x < 1.0 || over_ground < 0.35));   // snow lies unevenly
		vec3 f = sky_light(wn) + glow_now(UV.y, g_night), dim = encode(f), c = plain ? in_season(paint, COLOR.rgb, wn) : vec3(0.0);
		vec3 a = vec3(0.0), b = a, d = a, seen = plain ? encode(c) * dim : 0.5 * dim;
		float facing = dot(wn, g_sun);
		if (facing > 0.0) {
			vec3 sun = facing * 0.25 * g_sun_color;
			a = encode(f + sun * CLOUD) - dim;
			b = encode(f + sun * (0.5 + 0.5 * CLOUD)) - dim;
			d = encode(f + sun) - dim;
			if (plain) { a = to_screen(c * a); b = to_screen(c * b); d = to_screen(c * d); }
		}
		vec3 most = max(seen, d);
#ifndef ONLY_READY
		if (max(most.r, max(most.g, most.b)) <= 1.0)
#endif
		{
			ready = uvec4(pack(seen), pack(a), pack(b), pack(d));
			side = pack(wn * 0.5 + 0.5) | (plain ? 1u << 30u : 2u << 30u);
#ifdef ONLY_READY
#ifdef PLATE
			float t = 2.0;      // no cloud
#else
			float t = (soft.y - CLOUD) / (1.0 - CLOUD) * 2.0;
#endif
			l_dim = plain ? seen : 2.0 * seen;
			l_sun = a + t * (b - a) + 0.5 * t * (t - 1.0) * (a - 2.0 * b + d);
			if (!plain) l_sun = to_screen(l_sun);
			l_paint = encode(paint);
			l_plain = plain ? 1.0 : 0.0;
			l_pane = UV.y < 0.0 && UV.y > -1.0005 ? (1.0 - g_night) * (1.0 - lamp_on) : 0.0;
			l_map = (g_sun_map * vec4(at, 1.0)).xyz * vec3(g_shadow.x, g_shadow.x, 1.0) - vec3(0.0, 0.0, g_shadow.z + 2.0);
			l_off = mat3(g_sun_map) * wn * sqrt(1.0 - facing * facing) * g_shadow.y * vec3(g_shadow.x, g_shadow.x, 1.0);
#endif
		}
	}
#if defined(PLATE) && defined(ONLY_READY)
	stirs = UV.x == 0.0 ? 0.0 : 1.0;
#endif
#endif
#if defined(GLIDE) || defined(FX)
	VERTEX = (VIEW_MATRIX * vec4(at, 1.0)).xyz;
#endif
#ifdef OUTLINE
	// as wide as a few centimetres, but never thinner than this part of half the height of the picture
	VERTEX.xy += normalize((mat3(VIEW_MATRIX) * (turned * NORMAL)).xy + vec2(1e-5)) * step(0.001, size) * max(0.06, 0.0045 * (PROJECTION_MATRIX[3][3] == 1.0 ? 1.0 : -VERTEX.z) / abs(PROJECTION_MATRIX[1][1]));
#endif
#ifdef SHINE
	VERTEX *= 0.9995;       // a hair nearer than the same body in the city, at the same place on the screen
#endif
}

#endif

// Glitter on water: a few small, soft diamonds that flash up and fade (1 = on), seeded per cell of a turned grid.
float glitter(vec2 xz, float t) {
	vec2 q = mat2(vec2(0.7071, 0.7071), vec2(-0.7071, 0.7071)) * xz * 1.6, cell = floor(q), f = fract(q) - 0.5;
	float h = fract(sin(dot(cell, vec2(12.9898, 78.233))) * 43758.5453), life = fract(t * (0.16 + 0.16 * h) + h * 17.0);
	float size = step(0.86, h) * smoothstep(0.0, 0.12, life) * (1.0 - smoothstep(0.12, 0.45, life)) * 0.22;
	return 1.0 - step(size, abs(f.x) + abs(f.y));
}

// By day glass mirrors a little sky, with a diagonal glint running over the panes; at dusk and dawn the sky is warm.
vec3 sky_glass(vec3 c, float dark) {
	float glint = step(0.62, fract((at.x + at.z) * 0.55 + at.y * 0.8));
	return mix(c, sky_now(), (1.0 - g_night) * dark * (0.14 + 0.18 * glint));
}

#if defined(OPENGL) && !defined(DEPTH)
float depth_in(vec4 q) { return q.a < 0.5 ? 2.0 : q.r + q.g / 255.0; }

// How much of the sun gets here past everything else: 0 = in the shadow. wn = which way the surface faces.
// A pixel of the shadow picture is up to 1.42 pixels away from here, so on a slanting wall it is that much times the tangent nearer to the sun: a step
// off the wall of 1.42 times the sine makes up for it at every angle.
float sun_shadow(vec3 wn, float far) {
	if (g_shadow.x == 0.0 || shade == 0.0 || far > g_shadow.w) return 1.0;
	vec3 q = (g_sun_map * vec4(at + wn * length(cross(wn, g_sun)) * g_shadow.y, 1.0)).xyz;
	if (q.x < 0.0 || q.y < 0.0 || q.x > 1.0 || q.y > 1.0) return 1.0;
	float z = q.z - g_shadow.z;
	if (SIMPLE) {   // one look instead of four
		ivec2 k = ivec2(q.xy * g_shadow.x);
		float d = depth_in(texelFetch(g_still, k, 0));
#ifndef PLATE
		d = min(d, depth_in(texelFetch(g_moving, k, 0)));
#endif
		return 1.0 - shade * (1.0 - step(z, d)) * (1.0 - smoothstep(g_shadow.w * 0.8, g_shadow.w, far));
	}
	vec2 t = q.xy * g_shadow.x - 0.5, f = fract(t);
	ivec2 i = ivec2(floor(t)), top = ivec2(int(g_shadow.x) - 1);
	ivec2 a = clamp(i, ivec2(0), top), b = clamp(i + 1, ivec2(0), top);
	vec4 s = step(vec4(z), vec4(depth_in(texelFetch(g_still, a, 0)), depth_in(texelFetch(g_still, ivec2(b.x, a.y), 0)), depth_in(texelFetch(g_still, ivec2(a.x, b.y), 0)), depth_in(texelFetch(g_still, b, 0))));
#ifndef PLATE
	if (textureLod(g_moving, q.xy, 0.0).a > 0.0)
		s = min(s, step(vec4(z), vec4(depth_in(texelFetch(g_moving, a, 0)), depth_in(texelFetch(g_moving, ivec2(b.x, a.y), 0)), depth_in(texelFetch(g_moving, ivec2(a.x, b.y), 0)), depth_in(texelFetch(g_moving, b, 0)))));
#endif
	float open = mix(mix(s.x, s.y, f.x), mix(s.z, s.w, f.x), f.y);
	return mix(mix(1.0, open, shade), 1.0, smoothstep(g_shadow.w * 0.8, g_shadow.w, far));
}
#endif

#if defined(OPENGL) && !defined(DEPTH) && !defined(PLATE) && !defined(LITE)
#define FINISH
#include "res://shaders/finish.gdshaderinc"
#endif

#if defined(OPENGL) && !defined(DEPTH) && !defined(GLIDE) && !defined(FX) && !defined(WATER) && !defined(BACKDROP)
#define HOLLOW
// Shade in corners: looked up a step in front of a wall, where the ground says how much sky gets there. It is gone some metres above that.
float hollow(vec3 wn) {
	vec2 q = (at.xz + wn.xz * 0.8 * step(abs(wn.y), 0.3) - g_hollow_box.xy) * g_hollow_box.zw;
	vec4 t = texture(g_hollow, q);
	float over = at.y - t.g * 64.0;
	vec2 inside = step(abs(q - 0.5), vec2(0.5)) * step(0.00001, g_hollow_box.z);
	float open_ = over > 0.0 ? mix(t.r, 1.0, smoothstep(0.3, 6.0, over)) : mix(t.r, min(t.r, 0.68), smoothstep(0.6, 1.8, -over));      // lower than that: something is over_ground it
	return mix(1.0, open_, inside.x * inside.y);
}
#endif

#ifdef PLATE
// One shader for three pictures: which one is taken, the layer of the camera says.
vec3 plate(uint layers, float far, vec3 dim, vec3 sun, float strip) {      // strip = how much of a strip of lamps is here, see leds.gdshaderinc
	if (layers == 8u) return exactly(min(dim, vec3(1.0)));
	if (layers == 16u) return exactly(min(sun, vec3(1.0)));
	float deep = clamp(far / reach, 0.0, 0.9999) * 255.0;
	return exactly(vec3(floor(deep) / 255.0, fract(deep), lamp_on > 0.5 && glow > -1.0 && glow < 0.0 && lamp_hue > 0.92 ? (1.0 + floor(fract(lamp_hue * 90.0 / TAU) * 126.0)) / 255.0 : strip > 0.01 && g_night > 0.0 ? (128.0 + floor(strip * 127.0)) / 255.0 : 0.0));
}
#endif

#ifdef BACKDROP
void fragment() {
	vec3 dim = textureLod(dim_pic, SCREEN_UV, 0.0).rgb, sun = textureLod(sun_pic, SCREEN_UV, 0.0).rgb, deep = textureLod(deep_pic, SCREEN_UV, 0.0).rgb;
	if (deep.r + deep.g > 1.995) discard;      // nothing there but the sky (scripts/firmament.gd)
	if (fade < 1.0) sun = mix(textureLod(sun_was, SCREEN_UV, 0.0).rgb, sun, fade);      // the sun has moved on a little
	float far = (floor(deep.r * 255.0 + 0.5) + deep.g) / 255.0 * reach;   // the picture has 10 bits per colour, which do not hit every 255th
	at = CAMERA_POSITION_WORLD + ray * far;
	vec4 clip = PROJECTION_MATRIX * vec4(0.0, 0.0, -far, 1.0);
	DEPTH = clip.z / clip.w * 0.5 + 0.5;
	if (deep.b > 0.5) {
#ifndef LITE
		dim += leds(at) * (deep.b * 255.0 - 128.0) / 127.0;
#endif
	} else if (deep.b > 0.0) dim *= pow(0.75 + 0.25 * sin(g_time * 7.0 + (deep.b * 255.0 - 1.0) / 126.0 * TAU) * sin(g_time * 2.3), 0.4545);
	if (sun.r + sun.g + sun.b > 0.0) {
		float open = cloud_shade();
		if (g_shadow.x > 0.0 && far < g_shadow.w) {
			vec3 q = (g_sun_map * vec4(at, 1.0)).xyz;
			if (textureLod(g_moving, q.xy, 0.0).a > 0.0 && q.x > 0.0 && q.y > 0.0 && q.x < 1.0 && q.y < 1.0) {
				float z = q.z - g_shadow.z;
				vec2 t = q.xy * g_shadow.x - 0.5, f = fract(t);
				ivec2 a = ivec2(floor(t));
				float free;
				if (SIMPLE) free = step(z, depth_in(texelFetch(g_moving, ivec2(q.xy * g_shadow.x), 0)));
				else {
					vec4 s = step(vec4(z), vec4(depth_in(texelFetch(g_moving, a, 0)), depth_in(texelFetch(g_moving, a + ivec2(1, 0), 0)), depth_in(texelFetch(g_moving, a + ivec2(0, 1), 0)), depth_in(texelFetch(g_moving, a + ivec2(1), 0))));
					free = mix(mix(s.x, s.y, f.x), mix(s.z, s.w, f.x), f.y);
				}
				open *= mix(free, 1.0, smoothstep(g_shadow.w * 0.8, g_shadow.w, far));
			}
		}
#ifdef LITE
		sun *= open;
#else
		// less sun does not simply mean less of the same: the same sums as below, for a part of it
		vec3 part = (pow(1.0 + open * power, vec3(0.4545)) - 1.0) / (pow(1.0 + power, vec3(0.4545)) - 1.0);
		sun = max(pow(part, vec3(0.416666667)) * (sun + 0.055) - 0.055, vec3(0.0)) * step(0.001, sun);
#endif
	}
#ifdef FINISH
	ALBEDO = finish(dim + sun, vec3(0.0), SCREEN_UV, CAMERA_POSITION_WORLD, CAMERA_DIRECTION_WORLD);
#else
	ALBEDO = min(dim + sun, vec3(1.0));
#endif
}
#elif defined(OUTLINE)
uniform float solid = 1.0;      // scripts/watch.gd
void fragment() {
	ALBEDO = vec3(1.0, 0.76, 0.15);
	ALPHA = solid;
}
#elif defined(DEPTH)
void fragment() {
	float deep = clamp(-VERTEX.z / (2.0 / abs(PROJECTION_MATRIX[2][2]) + 0.1), 0.0, 0.9999) * 255.0;   // the same as g_sun_map tells, which may still be that of the picture before
	float tree = 0.0;      // for scripts/hollows.gd, two numbers in one: 1 to 15 = where the crown begins in half metres, over and over; what is left = how far to the trunk, up to a metre
#ifdef OPENGL
	if (crown_from > 0.0) tree = (1.0 + mod(crown_at, 15.0) + 0.1 + min(length(stem) / 1.3, 0.78)) / 16.0;
#endif
	ALBEDO = exactly(vec3(floor(deep) / 255.0, fract(deep), tree));
}
#else
#ifdef VEIL
uniform float veil = 1.0;       // 0 = only how far away things are, so that afterwards the nearest alone is seen
#endif
#ifdef PLATE
uniform float land = 0.0;       // 1 = the ground around the city: a hillside is not a tower and stays
uniform float close_ = 0.0;     // 1 = stands right in front of the camera and dissolves (scripts/camera_rig.gd)
#else
const float land = 0.0, close_ = 1.0;
#endif
void fragment() {
#if defined(NEARBY) || defined(PLATE) || defined(VEIL)
	// A tower between the camera and the street dissolves softly instead of being cut open, and nobody looks into it from within.
	// Up to g_near.y it is left out of the city and drawn over it as a veil (shaders/veil.gdshader)
#ifdef VEIL
	float till = g_near.y + 0.2;      // a little over the solid part: no row of open pixels where the two meet
#else
	float till = g_near.y;
#endif
	if (g_near.y > 0.0 && close_ > 0.5 && land < 0.5 && over_ground > 0.15 && PROJECTION_MATRIX[3][3] == 0.0 && -VERTEX.z < g_near.z && (-VERTEX.z < till || !FRONT_FACING)) {
#ifdef VEIL
		if (!FRONT_FACING || -VERTEX.z < g_near.x) discard;
	} else discard;
	ALPHA = smoothstep(g_near.x, g_near.y, -VERTEX.z) * veil;
#else
		discard;
	}
#endif
#endif
#ifdef ONLY_READY
	// where the processor draws, and with "low": nothing but simple sums, and no "if"
#ifdef PLATE
	if (stirs > 0.0 || CAMERA_VISIBLE_LAYERS == BELOW) discard;      // nothing here asks for the picture of scripts/blend.gd
#endif
#ifdef CASCADE
	vec4 fall_ = running();
	if (fall_.a < 0.5) discard;
	vec3 c = encode(fall_.rgb), dim = l_dim;
#else
	vec3 c = mix(l_paint, vec3(1.0), l_plain), dim = l_dim * foot(unpack(side) * 2.0 - 1.0);
#endif
#ifdef HOLLOW
	float shady = hollow(unpack(side) * 2.0 - 1.0);
	dim *= shady;
#endif
	float glass = 1.0, lit = 1.0;
#ifdef PANES
	if (pane.z > 0.5) {
		vec2 px_ = fwidth(spot);
		c = encode(painted(paint, unpack(side) * 2.0 - 1.0, CAMERA_POSITION_WORLD, max(max(px_.x, px_.y), 0.0001), glow * 4096.0, glass, lit));
	}
#endif
	vec3 seen = c * dim;
#if defined(SEASON) || defined(NIGHT) || defined(HOLLOW)
	vec3 wn = unpack(side) * 2.0 - 1.0;
#endif
#if defined(SEASON) && !defined(CASCADE)
	if (l_plain < 0.5 && (leafy > 0.5 || g_leaves.y > 0.9)) { c = encode(in_season(pow(c, vec3(2.2)), COLOR.rgb, wn)); seen = c * dim; }
#endif
#ifdef NIGHT
	vec3 lamp = texture(g_lamps, (at.xz - g_box.xy) * g_box.zw).rgb * (1.0 - smoothstep(2.6, 8.5, over_ground)) * (0.8 + 0.2 * wn.y) * (1.0 + 0.2 * dot(wn.xz, BRIGHT));
#ifdef HOLLOW
	lamp *= shady;
#endif
	vec3 wash = flood.rgb * (0.22 + 0.9 * exp(-max(0.0, over_ground) / flood.w)) * (0.8 + 0.28 * dot(wn, vec3(-0.6, 0.0, 0.8)) - 0.4 * max(0.0, wn.y));
	vec3 all = dim * dim * (0.62 + dim * (0.55 - 0.17 * dim)) + (lamp + max(vec3(0.0), wash)) * g_night, root = sqrt(all);   // roots are much faster than pow(), and never more than a shade off
	seen = c * (0.9339 * root + 0.1057 * sqrt(root) - 0.0392 * all);
	if (lamp_on > 0.5 && glow < 0.0 && glow > -1.0005) seen += encode(room() * lit);
#endif
	seen = mix(seen, vec3(0.69, 0.81, 0.92) * (seen * 0.6 + 0.4), l_pane * glass * (0.14 + 0.18 * step(0.62, fract((at.x + at.z) * 0.55 + at.y * 0.8))));
	// the same as depth_in(), without a condition: nothing there (alpha 0) counts as 2
	vec3 q = l_map + l_off;
	ivec2 i = ivec2(q.xy);
	float deep = dot(texelFetch(g_still, i, 0), vec4(1.0, 1.0 / 255.0, 0.0, -2.0));
#ifndef PLATE
	deep = min(deep, dot(texelFetch(g_moving, i, 0), vec4(1.0, 1.0 / 255.0, 0.0, -2.0)));
#endif
	vec2 inside = step(abs(q.xy - 0.5 * g_shadow.x), vec2(0.5 * g_shadow.x - 1.0));
	vec3 sun = c * l_sun * (1.0 - shade * inside.x * inside.y * (1.0 - step(q.z, deep)));
#ifdef PLATE
	if (CAMERA_VISIBLE_LAYERS == TOPS) ALBEDO = exactly(to_screen(paint));      // for scripts/hollows.gd: everything in its own colour
	else ALBEDO = plate(CAMERA_VISIBLE_LAYERS, -VERTEX.z, mix(min(seen, vec3(1.0)), haze, soft.x), sun * (1.0 - soft.x), 0.0);
#else
	seen += sun;
	ALBEDO = mix(min(seen, vec3(1.0)), haze, soft.x);
#endif
#elif defined(READY)
	float glass = 1.0, lit = 1.0;
#ifdef PANES
	vec2 px_ = fwidth(spot);
	float px = max(max(px_.x, px_.y), 0.0001);
#endif
	if (side >> 30u != 0u) {
		bool plain = side >> 30u == 1u;
		vec3 wn = unpack(side) * 2.0 - 1.0, c = paint, seen = unpack(ready.x), a = unpack(ready.y), d = unpack(ready.w);
		seen *= foot(wn);
		float mist = SIMPLE ? soft.x : haze_at(-VERTEX.z);
		if (!plain) {
#ifdef PANES
			if (pane.z > 0.5) c = painted(c, wn, CAMERA_POSITION_WORLD, px, glow * 4096.0, glass, lit);
#endif
			c = dressed(c, COLOR.rgb, wn);
			if (glow < 0.0 && glow > -1.0005) c = sky_glass(c, (1.0 - lamp_on) * glass);
			seen *= 2.0 * encode(c);
		}
#ifdef STUFF
		vec3 grain = plain ? detail().rgb : vec3(1.0);      // the colours of a plain face are ready for the screen
		seen *= grain;
#endif
#ifdef HOLLOW
		seen *= hollow(wn);
#endif
		if (!plain && lamp_on > 0.5) seen += encode(room() * lit);
		if (mist > 0.0) seen = to_screen(mix(to_light(seen), haze, mist));
		if (ready.w != 0u && mist < 1.0) {
			float open = sun_shadow(wn, -VERTEX.z);
			if (open > 0.0) {
				float t = ((SIMPLE ? soft.y : cloud_shade()) - CLOUD) / (1.0 - CLOUD) * 2.0, low = plain ? 0.055 : 0.0001;   // a curve through the three
				vec3 b = unpack(ready.z), more = a + t * (b - a) + 0.5 * t * (t - 1.0) * (a - 2.0 * b + d);
				if (open < 1.0) more = max((more + low) * pow(vec3(open), log((a + low) / (d + low)) / log(CLOUD)) - low, vec3(0.0));   // the soft edge of a shadow
				if (!plain) more = to_screen(c * more);
#ifdef STUFF
				else more = max((more + 0.055) * grain - 0.055, vec3(0.0));
#endif
				if (mist > 0.0) more = max((more + 0.055) * pow(1.0 - mist, 0.416666667) - 0.055, vec3(0.0));
				seen += more;
			}
		}
#if defined(PANES) && !defined(PLATE) && !defined(LITE)
		if (lit > 2.01) seen += leds(at) * (lit - 2.0);
#endif
#ifdef FINISH
#ifdef WATER
		float clear_ = 0.0;
		if (!SIMPLE) seen = through(seen, wn, CAMERA_POSITION_WORLD, clear_);
		float froth = foam();
		seen = mix(seen, min(seen / max(encode(paint), vec3(0.04)), vec3(1.3)) * vec3(0.90, 0.97, 0.98), froth);
		seen = mirrored(seen, normalize(wn * vec3(0.3, 1.0, 0.3)), g_grade.w * (1.0 - mist) * (1.0 - froth) * (1.0 - 0.45 * clear_), CAMERA_POSITION_WORLD, 0.0);
#endif
		ALBEDO = finish(seen, wn, SCREEN_UV, CAMERA_POSITION_WORLD, CAMERA_DIRECTION_WORLD);
#else
		ALBEDO = min(seen, vec3(1.0));
#endif
	}
#endif
#ifndef ONLY_READY
#ifdef READY
	else {
#endif
#ifndef READY
	float glass = 1.0, lit = 1.0;
#ifdef PANES
	vec2 px_ = fwidth(spot);
	float px = max(max(px_.x, px_.y), 0.0001);
#endif
#endif
	vec3 n = normalize(cross(dFdx(VERTEX), dFdy(VERTEX)));
	if (dot(n, VIEW) < 0.0) n = -n;
#ifndef OPENGL
	NORMAL = n;
#endif
	vec3 wn = (INV_VIEW_MATRIX * vec4(n, 0.0)).xyz;
#ifdef FOOT
	if (over_ground < 0.35 && wn.y > 0.95) wn = normalize(vec3(1.8 * wn.x, wn.y, 1.8 * wn.z));      // hills a little steeper than they are, as above
#endif
	float level_ = wn.y;      // water that runs down a slope is no mirror
	vec3 c = paint;
	float gleam = 0.0;   // this face of the water throws the light right back
#ifndef PERSON
#ifdef WATER
	if (false) {
#else
	if (wet > 0.2 && wet < 0.5) {   // a calm pond: broad, faint ripples in its own colour and a breath of sky
		vec3 w = water_face(at.xz / 1.15, g_time * 0.45);
		float seen = 1.0 - smoothstep(0.12, 0.5, length(dFdx(VERTEX)) / 1.15), tip = dot(w.xy, vec2(-0.42, 0.55)) * seen;
		c = mix(c * (1.0 + 0.07 * tip), vec3(0.42, 0.58, 0.62), 0.1 + 0.05 * max(0.0, tip));
		wn = vec3(0.0, 1.0, 0.0);
		n = (VIEW_MATRIX * vec4(wn, 0.0)).xyz;
#ifndef OPENGL
		NORMAL = n;
#endif
	} else if (wet > 0.5 && g_border > 0.0) {   // ponds and fountains
#endif
		vec3 w = water_face(at.xz / 0.75, g_time);
		float seen = 1.0 - smoothstep(0.12, 0.5, length(dFdx(VERTEX)) / 0.75), tip = dot(w.xy, vec2(-0.42, 0.55)) * seen;   // from afar the faces would only flicker
		c = mix(c, g_river_light * 1.25, 0.55);      // the water of one town: ponds, moats and basins take after its river
		c = tip > 0.0 ? mix(c, vec3(0.62, 0.86, 0.95), tip * 0.3) : c * (1.0 + 0.36 * tip);
		gleam = smoothstep(0.95, 1.15, tip) * step(0.45, w.z);
		wn = normalize(vec3(-0.12 * w.x * seen, 1.0, -0.12 * w.y * seen));
		n = (VIEW_MATRIX * vec4(wn, 0.0)).xyz;
#ifndef OPENGL
		NORMAL = n;
#endif
	} else {
#ifdef PANES
		if (pane.z > 0.5) c = painted(c, wn, CAMERA_POSITION_WORLD, px, glow * 4096.0, glass, lit);
#endif
#ifdef CASCADE
		vec4 fall_ = running();
		if (fall_.a < 0.5) discard;
		c = fall_.rgb;
		wn = normalize(wn + vec3(0.0, 0.9, 0.0));      // water is lit from within: its facets show only softly
#else
		c = dressed(c, COLOR.rgb, wn);
#endif
	}
#else
	vec3 s0 = COLOR.rgb; c = meadow(c, s0, wn, 0.0);
#endif
	vec3 f = sky_light(wn);
#ifdef HOLLOW
	float shady = hollow(wn);
#endif
	vec3 add = vec3(0.0);
	if (glow > 0.0) f += glow * mix(1.0, glow < 0.195 ? 0.3 : glow < 0.3 ? 3.0 : 1.5, g_night);
	else if (glow > -1.0) {
		add = room() * lamp_on * lit;
		if (glow < 0.0) c = sky_glass(c, (1.0 - lamp_on) * glass);
	}
	else if (glow > -1.0005) c = sky_glass(c, 1.0);   // glass that never lights up; that of vehicles is done in vertex()
	else f += (-glow - 1.0) * g_night;
	if (shine > 0.0) {
		float k = shine * (0.3 + 0.7 * pow(0.5 + 0.5 * sin(g_time * 3.0 - at.y * 2.6 + at.x * 0.9), 4.0));
		c = mix(c, vec3(1.0, 0.55, 0.06), k);
		add += vec3(0.22, 0.05, 0.0) * k;
	}
	if (g_night > 0.0) {
		vec3 lamp = texture(g_lamps, (at.xz - g_box.xy) * g_box.zw).rgb * (1.0 - smoothstep(2.6, 8.5, over_ground));
		vec3 wash = flood.rgb * (0.22 + 0.9 * exp(-max(0.0, over_ground) / flood.w)) * (0.8 + 0.28 * dot(wn, vec3(-0.6, 0.0, 0.8)) - 0.4 * max(0.0, wn.y));
		f += (lamp * (0.8 + 0.2 * wn.y) * (1.0 + 0.2 * dot(wn.xz, BRIGHT)) + max(vec3(0.0), wash)) * g_night;
		if (wet > 0.5) add += lamp * (0.7 * gleam + glitter(at.xz + 31.0, g_time * 1.3) * 0.4) * g_night;   // street lights twinkle on the water
	}
	float mist = haze_at(-VERTEX.z);
#ifdef OPENGL
	// shade in the corners takes from the sky, not from the sun: the same sums as in "ready", or the city would change its look as soon as the camera rests
	vec3 bare = encode(f), dim = bare;
#ifdef HOLLOW
	dim *= shady;
#endif
#ifdef FOOT
	dim *= foot(wn);
#endif
	vec3 seen = encode(c) * dim;
	if (add.r + add.g + add.b > 0.0) seen += encode(add);
	if (mist > 0.0) seen = to_screen(mix(to_light(seen), haze, mist));
	float facing = dot(wn, g_sun);
#ifdef PLATE
	if (CAMERA_VISIBLE_LAYERS == TOPS) ALBEDO = exactly(to_screen(paint));      // for scripts/hollows.gd: everything in its own colour
	else {
	if (stirs > 0.0) discard;
#if defined(STUFF) && defined(PANES)
	if (CAMERA_VISIBLE_LAYERS == BELOW) {      // for scripts/blend.gd: the plain colours of the ground. Where the lawn creeps in between the stones it is lawn already
		bool hem = pane.z > 21.5 && pane.z < 22.5;
		bool kerb = made < 63.5 && !hem;
		if (kerb && !(pane.z < 0.5 && wn.y > 0.7 && over_ground > 0.05 && over_ground < 0.45)) discard;
		ALBEDO = kerb ? vec3(1.0, 0.0, 1.0) : exactly(hem && spot.x < 0.4 ? GREENS[clamp(int(-spot.y * 50.0 + 0.5), 0, 5)] : COLOR.rgb);
	} else {
#else
	if (CAMERA_VISIBLE_LAYERS == BELOW) discard;      // cars, trees: not the ground
	{
#endif
	float share = facing > 0.0 && mist < 1.0 ? sun_shadow(wn, -VERTEX.z) : 0.0;
	ALBEDO = plate(CAMERA_VISIBLE_LAYERS, -VERTEX.z, seen, share > 0.0 ? to_screen(c * (encode(f + facing * share * g_sun_color * 0.25) - bare) * (1.0 - mist)) : vec3(0.0),
#ifdef PANES
		lit - 2.0
#else
		0.0
#endif
	);
	}
	}
#else
	if (facing > 0.0 && mist < 1.0) {
		float open = sun_shadow(wn, -VERTEX.z);
		if (open > 0.0) {
			vec3 sun = open * cloud_shade() * g_sun_color, more = c * (encode(f + facing * sun * 0.25) - bare);   // the sun arrives about four times stronger here (measured)
			// glitter on water, thickest where it mirrors the sun
			if (wet > 0.5) more += (0.3 * gleam + glitter(at.xz, g_time) * 0.4) * PI * pow(max(0.0, dot(n, normalize((VIEW_MATRIX * vec4(g_sun, 0.0)).xyz + VIEW))), 6.0) * sun;
			if (g_border == 0.0) seen = to_screen(to_light(seen) + more);   // the globe has no shadows, and Godot adds light without shadows up differently
			else seen = min(seen, vec3(1.0)) + to_screen(more * (1.0 - mist));
		}
	}
#if defined(PANES) && !defined(PLATE) && !defined(LITE)
	if (lit > 2.01) seen += leds(at) * (lit - 2.0);
#endif
#ifdef FINISH
#ifdef WATER
	float clear_ = 0.0;
	if (!SIMPLE) seen = through(seen, wn, CAMERA_POSITION_WORLD, clear_);
	float froth = foam();
	seen = mix(seen, min(seen / max(encode(paint), vec3(0.04)), vec3(1.3)) * vec3(0.90, 0.97, 0.98), froth);
	seen = mirrored(seen, normalize(wn * vec3(0.3, 1.0, 0.3)), g_grade.w * (1.0 - mist) * (1.0 - froth) * (1.0 - 0.45 * clear_), CAMERA_POSITION_WORLD, 0.0);
#elif !defined(CASCADE)
	if (wet > 0.2 && g_border > 0.0) seen = mirrored(seen, wn, g_grade.w * smoothstep(0.80, 0.97, level_), CAMERA_POSITION_WORLD, 0.0);
#endif
	ALBEDO = finish(seen, wn, SCREEN_UV, CAMERA_POSITION_WORLD, CAMERA_DIRECTION_WORLD);
#else
	ALBEDO = min(seen, vec3(1.0));
#endif
#endif
#else
#ifdef HOLLOW
	f *= pow(shady, 2.2);
#endif
	ALBEDO = c;
	EMISSION = c * f + add;
	FOG = vec4(g_haze, mist);
#endif
#ifndef OPENGL
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
#endif
#ifdef READY
	}
#endif
#endif
#ifdef SHINE
	ALBEDO = min(ALBEDO * 1.3 + 0.07, vec3(1.0));
	ALPHA = solid;
#endif
}

#ifndef OPENGL
void light() {
	DIFFUSE_LIGHT += max(0.0, dot(NORMAL, LIGHT)) * mix(1.0, ATTENUATION, shade) * LIGHT_COLOR / PI * cloud_shade();
	if (wet > 0.5) {   // glitter: a few small, soft diamonds that flash up and fade, thickest where the water mirrors the sun
		float band = pow(max(0.0, dot(NORMAL, normalize(LIGHT + VIEW))), 6.0) * mix(1.0, ATTENUATION, shade) * cloud_shade();
		SPECULAR_LIGHT += glitter(at.xz, g_time) * 0.8 * band * LIGHT_COLOR;
	}
}
#endif
#endif
