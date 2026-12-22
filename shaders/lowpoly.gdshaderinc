// The look of the whole game. UV.x > 0 sways, < 0 ripples. UV.y > 0 glows, 0 to -1 is a window that lights up at
// night (closer to 0 = more often), below -1 glows at night only. UV2.x = part of a model that gets its own colour.
global uniform float g_time;
global uniform float g_night;
global uniform float g_win;
global uniform sampler2D g_lamps : filter_linear, repeat_disable;
global uniform vec4 g_box;
global uniform vec3 g_up;
global uniform vec3 g_down;
global uniform vec3 g_haze;
global uniform vec2 g_fog;
global uniform sampler2D g_edge : filter_linear, repeat_disable;   // distance to the border of the centre: 128 = on it, one step = 1.5 metres
global uniform float g_border;                    // 0 = no border (the globe)
global uniform vec3 g_season;                    // how much of winter (snow), autumn and spring there is
uniform vec4 flood = vec4(0.0, 0.0, 0.0, 1.0);   // floodlight colour, and how high it reaches
uniform float shade = 1.0;                        // 0 = shadows of others do not fall on it
uniform float shine = 0.0;                        // a band of gold runs over it: the famous guest
varying vec3 at;
varying float glow;
varying vec3 tint;
varying flat float lamp_on;   // is this window lit?
varying float leafy;          // it sways: a tree or a bush
varying float wet;            // water: the sun glints on the ripples

#ifdef PERSON
uniform vec3 skin[6];
uniform vec3 hair[10];
uniform vec3 shirt[16];
uniform vec3 pants[12];
uniform vec3 hats[8];
uniform vec3 packs[6];
#endif

void vertex() {
	glow = UV.y;
	tint = vec3(1.0);
	wet = UV.x < 0.0 ? 1.0 : 0.0;
	leafy = UV.x > 0.0 && UV.x < 0.05 ? 1.0 : 0.0;   // grass sways more
	// Few windows are lit. Each has its own number (UV.y); a third of them change their mind now and then.
	lamp_on = 0.0;
	if (UV.y < 0.0 && UV.y > -1.0) {
		float id = floor(-UV.y * 4096.0 + 0.5)
#ifdef TINTED
			+ float(INSTANCE_ID % 512) * 13.0   // the same house stands in many places
#endif
			, a = fract(id * 0.61803), b = fract(id * 0.75488), when = floor(g_time / (22.0 + 50.0 * b) + a * 9.0);
		lamp_on = step(fract(a * 7.31 + b * 3.17 + (b < 0.34 ? fract(when * 0.38197) : 0.0)), g_win * 0.26);
	}
	if (UV.x > 0.0) {
		float w = sin(g_time * 2.4 + VERTEX.x * 0.9 + VERTEX.y * 1.1 + VERTEX.z * 0.7) * UV.x;
		VERTEX.x += w; VERTEX.z += w * 0.6;
	} else if (UV.x < 0.0) {
		VERTEX.y += (sin(g_time * 2.0 + VERTEX.x * 1.7 + VERTEX.z * 1.1) + sin(g_time * 1.3 - VERTEX.x * 0.8 + VERTEX.z * 2.1)) * -UV.x * 0.5;
	}
#ifdef TINTED
	if (UV2.x > 0.5) tint = INSTANCE_CUSTOM.rgb;
#endif
#ifdef PERSON
	// custom = swing of the legs, skin + 6 hair + 60 shirt, pants + 12 hat + 96 pack, what they wear (1 long hair, 2 hat, 4 pack, 8 flag, 16 no shirt: a VIP in robes)
	int part = int(UV2.x + 0.5), a = int(INSTANCE_CUSTOM.y + 0.5), b = int(INSTANCE_CUSTOM.z + 0.5), wear = int(INSTANCE_CUSTOM.w + 0.5);
	bool show = true;
	if (part < 2) {
		float r = INSTANCE_CUSTOM.x * (part == 0 ? 0.75 : -0.75), c = cos(r), s = sin(r);
		VERTEX.yz = vec2(VERTEX.y * c - VERTEX.z * s, VERTEX.y * s + VERTEX.z * c);
		tint = pants[b % 12];
	} else if (part == 2) { tint = shirt[a / 60]; show = (wear & 16) == 0; }
	else if (part == 3) tint = skin[a % 6];
	else if (part < 6) { tint = hair[(a / 6) % 10]; show = ((wear & 1) == 1) == (part == 5); }
	else if (part == 6) { tint = hats[(b / 12) % 8]; show = (wear & 2) > 0; }
	else if (part == 7) { tint = packs[b / 96]; show = (wear & 4) > 0; }
	else show = (wear & 8) > 0;
	if (part > 2 && part < 7) VERTEX += vec3(0.0, 0.47, 0.01);
	if (!show) VERTEX = vec3(0.0);
#endif
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

// The simpler OpenGL mode (web builds) shows its result as it is, without turning linear light into screen colours.
// There the shader does that itself: light = colour x (what lights it), and (what lights it) gets encoded.
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
#define OPENGL
#endif
varying vec3 lit;   // how much light falls on it apart from the sun, per channel

vec3 encode(vec3 v) { return pow(max(v, vec3(0.0)), vec3(1.0 / 2.2)); }

void fragment() {
	vec3 n = normalize(cross(dFdx(VERTEX), dFdy(VERTEX)));
	if (dot(n, VIEW) < 0.0) n = -n;
	NORMAL = n;
	vec3 wn = (INV_VIEW_MATRIX * vec4(n, 0.0)).xyz;
	vec3 c = mix(COLOR.rgb / 12.92, pow((COLOR.rgb + 0.055) / 1.055, vec3(2.4)), step(0.04045, COLOR.rgb)) * tint;
#ifndef PERSON
	if (g_season.x + g_season.y + g_season.z > 0.0 && wet < 0.5 && glow <= 0.0) {
		vec3 s = COLOR.rgb;
		float green = step(s.r * 1.05, s.g) * step(s.b * 1.25, s.g) * step(s.r * -1.0 + s.g * 0.48, 0.0), h = fract(sin(dot(floor(at.xz * 0.32), vec2(12.9898, 78.233))) * 43758.5453);
		float leaf = green * leafy;   // crowns of the round trees and bushes; firs stay green
		c = mix(c, mix(h < 0.4 ? vec3(0.80, 0.27, 0.03) : h < 0.75 ? vec3(0.86, 0.45, 0.04) : vec3(0.62, 0.12, 0.04), c, 0.18), leaf * g_season.y);
		c = mix(c, c * vec3(1.75, 0.95, 0.75), green * (1.0 - leafy) * g_season.y * 0.6);
		c = mix(c, h < 0.42 ? vec3(0.90, 0.45, 0.58) : c * vec3(1.25, 1.25, 0.9), leaf * g_season.z);
		c = mix(c, c * vec3(1.12, 1.14, 0.8), green * (1.0 - leafy) * g_season.z);
		// snow lies on whatever faces the sky; the wheels keep the streets half clear
		float road = step(at.y, 0.3) * step(s.r, s.b - 0.02) * step(s.r, 0.66), drift = 0.5 + 0.25 * sin(at.x * 0.9 + sin(at.z * 0.7) * 1.6) + 0.25 * sin(at.z * 1.1 + at.x * 0.35);
		float cover = smoothstep(0.2, 0.5, wn.y) * mix(0.93, 0.22 + 0.34 * drift, road) * smoothstep(drift * 0.7, drift * 0.7 + 0.3, g_season.x);
		c = mix(c, vec3(0.80, 0.87, 0.97), max(cover, green * 0.35 * g_season.x));
	}
#endif
	vec3 f = mix(g_down, g_up, 0.5 * wn.y + 0.5) / PI;
	vec3 add = vec3(0.0);
	if (glow > 0.0) f += glow * mix(1.0, glow < 0.195 ? 0.3 : glow < 0.3 ? 3.0 : 1.5, g_night);
	else if (glow > -1.0) add = vec3(1.0, 0.56, 0.17) * lamp_on;
	else f += (-glow - 1.0) * g_night;
	if (shine > 0.0) {
		float k = shine * (0.3 + 0.7 * pow(0.5 + 0.5 * sin(g_time * 3.0 - at.y * 2.6 + at.x * 0.9), 4.0));
		c = mix(c, vec3(1.0, 0.55, 0.06), k);
		add += vec3(0.22, 0.05, 0.0) * k;
	}
	if (g_night > 0.0) {
		vec3 lamp = texture(g_lamps, (at.xz - g_box.xy) * g_box.zw).rgb * (1.0 - smoothstep(2.6, 8.5, at.y));
		vec3 wash = flood.rgb * (0.22 + 0.9 * exp(-max(0.0, at.y) / flood.w)) * (0.8 + 0.28 * dot(wn, vec3(-0.6, 0.0, 0.8)) - 0.4 * max(0.0, wn.y));
		f += (lamp * (0.8 + 0.2 * wn.y) + max(vec3(0.0), wash)) * g_night;
	}
	// Behind the border the rest of the city dissolves into the haze: paler at once, gone after 140 metres.
	float away = (texture(g_edge, at.xz / 800.0 + 0.5).r * 255.0 - 128.0) * 1.5;
	float mist = g_border * (0.10 * smoothstep(0.0, 14.0, away) + 0.90 * smoothstep(6.0, 140.0, away));
	mist = 1.0 - (1.0 - mist) * (1.0 - smoothstep(g_fog.x, g_fog.y, -VERTEX.z));
	lit = f;
#ifdef OPENGL
	ALBEDO = encode(c);
	EMISSION = encode(c) * encode(f) + encode(add);
	FOG = vec4(encode(g_haze), mist);
#else
	ALBEDO = c;
	EMISSION = c * f + add;
	FOG = vec4(g_haze, mist);
#endif
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
}

void light() {
	vec3 sun = max(0.0, dot(NORMAL, LIGHT)) * mix(1.0, ATTENUATION, shade) * LIGHT_COLOR / PI;
#ifdef OPENGL
	DIFFUSE_LIGHT += encode(lit + sun * 0.25) - encode(lit);   // the sun arrives about four times stronger here (measured)
#else
	DIFFUSE_LIGHT += sun;
#endif
	if (wet > 0.5) {   // glitter: a few small, soft diamonds that flash up and fade, thickest where the water mirrors the sun
		float band = pow(max(0.0, dot(NORMAL, normalize(LIGHT + VIEW))), 6.0) * mix(1.0, ATTENUATION, shade);
		vec2 q = mat2(vec2(0.7071, 0.7071), vec2(-0.7071, 0.7071)) * at.xz * 1.6, cell = floor(q), f = fract(q) - 0.5;
		float h = fract(sin(dot(cell, vec2(12.9898, 78.233))) * 43758.5453), life = fract(g_time * (0.16 + 0.16 * h) + h * 17.0);
		float size = step(0.86, h) * smoothstep(0.0, 0.12, life) * (1.0 - smoothstep(0.12, 0.45, life)) * 0.22;
		float spark = 1.0 - step(size, abs(f.x) + abs(f.y));
		SPECULAR_LIGHT += (spark * 0.8) * band * LIGHT_COLOR;
	}
}
