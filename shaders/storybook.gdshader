shader_type canvas_item;
render_mode unshaded;
// The storybook look, a trial (4 Dec 2026): laid over the whole world, under
// the HUD. It reads what has been drawn and adds three things, with no new
// pictures: a wobbly ink line wherever two colours meet, soft shading that
// gathers near those edges the way paint pools, and paper grain that stays
// put on the ground as the view moves.

uniform sampler2D screen : hint_screen_texture, filter_linear, repeat_disable;
// Where the top left of the screen is in the world, and how much world the
// screen shows, so the grain belongs to the ground and not to the glass.
uniform vec2 world_origin = vec2(0.0);
uniform vec2 world_span = vec2(1280.0, 720.0);
// Screen pixels for each of the game's own 1280 by 720 units.
uniform float unit = 1.0;
// How bright the day is (1 at noon), so lines are still found at night.
uniform float daylight = 1.0;
uniform float ink : hint_range(0.0, 1.0) = 0.78;
uniform float shade : hint_range(0.0, 1.0) = 0.55;
uniform float grain : hint_range(0.0, 1.0) = 0.8;
uniform vec3 ink_color : source_color = vec3(0.29, 0.22, 0.24);
uniform vec3 paper_color : source_color = vec3(0.96, 0.92, 0.82);

float hash(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

void fragment() {
	vec2 world = world_origin + SCREEN_UV * world_span;
	vec2 px = SCREEN_PIXEL_SIZE * unit;
	// A hand is never quite steady: the picture is read a touch off true.
	vec2 wobble = (vec2(noise(world * 0.045), noise(world * 0.045 + 31.7)) - 0.5) * 2.2 * px;
	vec2 uv = SCREEN_UV + wobble;
	vec3 c = texture(screen, uv).rgb;
	float bright = mix(1.0, 1.0 / max(daylight, 0.3), 0.35);

	// Ink: a line where the colour changes sharply across this spot.
	float w = 1.3;
	vec3 l = texture(screen, uv + vec2(-w, 0.0) * px).rgb;
	vec3 r = texture(screen, uv + vec2(w, 0.0) * px).rgb;
	vec3 u = texture(screen, uv + vec2(0.0, -w) * px).rgb;
	vec3 d = texture(screen, uv + vec2(0.0, w) * px).rgb;
	float edge = (length(l - r) + length(u - d)) * bright;
	float line = smoothstep(0.13, 0.36, edge);

	// Soft shading: a wider look round, darkening gently towards any edge.
	float far = 8.0;
	vec3 a = texture(screen, uv + vec2(-far, -far) * 0.7 * px).rgb;
	vec3 b = texture(screen, uv + vec2(far, far) * 0.7 * px).rgb;
	vec3 e = texture(screen, uv + vec2(far, -far) * 0.7 * px).rgb;
	vec3 f = texture(screen, uv + vec2(-far, far) * 0.7 * px).rgb;
	float near_edge = (length(a - c) + length(b - c) + length(e - c) + length(f - c)) * 0.5 * bright;
	float pooled = smoothstep(0.08, 0.7, near_edge);
	// Small things (a flower, an eye, a firefly) have the same ground all
	// round them. They keep their own colour: a full line would swallow them.
	float small = 1.0 - smoothstep(0.04, 0.16, (length(a - b) + length(e - f)) * bright);
	line *= mix(1.0, 0.22, small);
	pooled *= mix(1.0, 0.3, small);
	// Things that shine in the dark are light, not paint, and get no line.
	float night = 1.0 - smoothstep(0.62, 0.9, daylight);
	float lum = max(dot(c, vec3(0.3, 0.6, 0.1)), max(max(dot(l, vec3(0.3, 0.6, 0.1)), dot(r, vec3(0.3, 0.6, 0.1))), max(dot(u, vec3(0.3, 0.6, 0.1)), dot(d, vec3(0.3, 0.6, 0.1)))));
	line *= 1.0 - night * smoothstep(0.7, 0.9, lum);
	// And the wash is never even: slow light and dark patches.
	float wash = noise(world * 0.012) * 0.6 + noise(world * 0.031 + 9.0) * 0.4;
	c *= 1.0 - shade * (pooled * 0.22 + (wash - 0.5) * 0.12);

	// Paper: fine tooth, a few long fibres, and a warm cast.
	float tooth = noise(world * 1.1) * 0.55 + noise(world * 2.7 + 5.0) * 0.45;
	float fibre = noise(vec2(world.x * 0.09 + noise(world * 0.02) * 4.0, world.y * 1.6));
	c *= 1.0 + grain * ((tooth - 0.5) * 0.16 + (fibre - 0.5) * 0.07);
	c = mix(c, c * paper_color, 0.7);
	c = mix(c, paper_color * max(daylight, 0.3), 0.05);

	c = mix(c, c * ink_color, line * ink);
	COLOR = vec4(c, 1.0);
}
