shader_type canvas_item;
// The ground of the pixel scene, a trial (4 Dec 2026). The island's ground
// is one rectangle; this colours it from a picture holding each cell's kind
// of land, in the bought packs' colours and in chunky pixels: wavy edges
// where two kinds of land meet, a dark bank where land meets water, and a
// little speckle so the fills are not dead flat. Roads, bridges and paving
// keep their own colours and straight edges.

uniform sampler2D kinds : filter_nearest, repeat_disable;
uniform vec2 cells = vec2(346.0, 160.0);
uniform vec3 colours[13];
// Kinds that keep straight edges: the code-drawn ways (1.0 for those).
uniform float straight[13];
uniform float wet[13];
// World units to one chunky pixel, and to one cell.
uniform float pixel = 2.0;
uniform float cell = 64.0;
// How much of the rain is here, 0 to 1: land looks wet, darker and richer.
uniform float rain = 0.0;

varying vec2 world;

void vertex() {
	world = VERTEX;
}

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

int kind_at(vec2 chunky) {
	vec2 at = floor(chunky * pixel / cell);
	if (at.x < 0.0 || at.y < 0.0 || at.x >= cells.x || at.y >= cells.y) {
		return 0;
	}
	return int(texture(kinds, (at + 0.5) / cells).r * 255.0 + 0.5);
}

void fragment() {
	vec2 p = floor(world / pixel);
	// Edges wander by a few chunky pixels, in whole pixels.
	vec2 wander = floor((vec2(noise(p / 7.0), noise(p / 7.0 + 40.0)) - 0.5) * 9.0 + (vec2(noise(p / 2.5 + 9.0), noise(p / 2.5 + 70.0)) - 0.5) * 3.0);
	int plain = kind_at(p);
	int kind = kind_at(p + wander);
	if (straight[plain] > 0.5 || straight[kind] > 0.5) {
		kind = plain;
		wander = vec2(0.0);
	}
	vec3 c = colours[kind];
	if (kind == 5) {
		// A road's tiles have rounded corners that leave a few pixels of this
		// colour showing, so a road cell takes the colour of the ground beside
		// its nearest edge (5, 6 and 10 are road, bridge and stepping stones).
		vec2 from_middle = fract(p * pixel / cell) - 0.5;
		vec2 across = abs(from_middle.x) > abs(from_middle.y) ? vec2(sign(from_middle.x), 0.0) : vec2(0.0, sign(from_middle.y));
		int beside = kind_at(p + across * cell / pixel);
		if (beside != 5 && beside != 6 && beside != 10) {
			c = colours[beside];
		}
	}
	if (straight[kind] < 0.5) {
		// Speckle: a few pixels a shade lighter or darker.
		float speck = hash(p);
		if (wet[kind] > 0.5) {
			// Short bright dashes on water, and a darker edge under a bank.
			float row = hash(vec2(floor(p.x / 5.0), p.y));
			c *= row > 0.965 ? 1.12 : 1.0;
			int above = kind_at(p + wander + vec2(0.0, -4.0));
			if (wet[above] < 0.5 && straight[above] < 0.5) {
				c *= 0.8;
			}
		} else {
			c *= speck > 0.93 ? 1.06 : (speck < 0.07 ? 0.94 : 1.0);
			// The bank: land just above water is dark earth.
			int below = kind_at(p + wander + vec2(0.0, 3.0));
			if (wet[below] > 0.5) {
				c = vec3(0.27, 0.2, 0.15);
			}
		}
	}
	if (wet[kind] < 0.5 && rain > 0.0) {
		float grey = dot(c, vec3(0.2126, 0.7152, 0.0722));
		c = mix(vec3(grey), c, 1.0 + 0.2 * rain) * (1.0 - 0.1 * rain);
	}
	COLOR = vec4(c, 1.0);
}
