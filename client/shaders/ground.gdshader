shader_type spatial;
// The whole ground in one quad: packed earth or paving blocks, grass around it
// and chalk lines.
render_mode specular_disabled;

uniform vec2 half_size = vec2(13.0, 9.0);
uniform float line_x = -7.0;
uniform float ring = 1.4;
uniform float sun_strength = 0.34;
uniform bool paved = false;  // blocks of the two earth colours, for the school

uniform vec3 earth_dark : source_color = vec3(0.62, 0.44, 0.29);
uniform vec3 earth_light : source_color = vec3(0.74, 0.57, 0.39);
uniform vec3 grass_dark : source_color = vec3(0.27, 0.39, 0.16);
uniform vec3 grass_light : source_color = vec3(0.45, 0.57, 0.23);
uniform vec3 chalk : source_color = vec3(0.95, 0.92, 0.84);

varying vec3 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

float fbm(vec2 p) {
	return noise(p) * 0.55 + noise(p * 2.3) * 0.3 + noise(p * 5.1) * 0.15;
}

// Flat cartoon patches rather than a blur.
float patchy(float value, float at) {
	return smoothstep(at - 0.015, at + 0.015, value);
}

float segment(vec2 p, vec2 a, vec2 b) {
	vec2 ab = b - a;
	return length(p - a - ab * clamp(dot(p - a, ab) / dot(ab, ab), 0.0, 1.0));
}

// Paving blocks laid in offset rows, every other square of them reddish.
vec3 paving(vec2 p) {
	vec2 tile = vec2(0.62, 0.31);
	float row = floor(p.y / tile.y);
	vec2 at = vec2(p.x / tile.x + mod(row, 2.0) * 0.5, p.y / tile.y);
	vec2 from_middle = abs(fract(at) - 0.5) * tile;
	float gap = max(smoothstep(tile.x * 0.5 - 0.022, tile.x * 0.5 - 0.008, from_middle.x),
		smoothstep(tile.y * 0.5 - 0.022, tile.y * 0.5 - 0.008, from_middle.y));
	vec3 block = mix(earth_dark, earth_light, hash(floor(at)) * 0.55 + 0.2);
	vec2 square = floor(p / 4.96);
	if (mod(square.x + square.y, 2.0) > 0.5) {
		block *= vec3(1.045, 0.955, 0.92);
	}
	block = mix(block, earth_light * 1.05, patchy(fbm(p * 0.33), 0.62) * 0.3);
	return block * (1.0 - gap * 0.22);
}

// Swept, worn and gritty.
vec3 packed_earth(vec2 p) {
	vec3 earth = mix(earth_dark, earth_light, 0.45);
	earth = mix(earth, earth_light, patchy(fbm(p * 0.33), 0.6) * 0.45);
	earth = mix(earth, earth_dark, patchy(fbm(p * 0.41 + 17.0), 0.66) * 0.4);
	// Sweep marks: long thin streaks.
	earth *= 1.0 - 0.045 * patchy(noise(vec2(p.x * 0.7 + noise(p * 0.3) * 3.0, p.y * 5.0)), 0.68);
	// Ground worn pale where children stand: around the stack and the throwing line.
	float worn = max(1.0 - smoothstep(1.0, 3.4, length(p) + (fbm(p * 1.3) - 0.5) * 2.0),
		1.0 - smoothstep(0.3, 1.8, abs(p.x - line_x + 0.9) + (fbm(p * 1.1) - 0.5) * 1.6
			+ max(abs(p.y) - half_size.y * 0.7, 0.0)));
	earth = mix(earth, earth_light * 1.08, worn * 0.7);
	// Grit and small stones.
	vec2 cell = floor(p * 6.0);
	float pebble = step(0.93, hash(cell)) * (1.0 - smoothstep(0.12, 0.2, length(fract(p * 6.0) - 0.5)));
	return mix(earth, hash(cell + 3.0) > 0.5 ? earth_light * 1.15 : earth_dark * 0.75, pebble);
}

void fragment() {
	vec2 p = world.xz;
	vec3 earth;
	if (paved) {
		earth = paving(p);
	} else {
		earth = packed_earth(p);
	}

	float outside = max(abs(p.x) - half_size.x - 1.1, abs(p.y) - half_size.y - 1.1) + (fbm(p * 0.9) - 0.5) * 1.5;
	vec3 grass = mix(grass_dark, grass_light, patchy(fbm(p * 0.5 + 5.0), 0.5));
	grass = mix(grass, grass_light * 1.12, patchy(noise(p * 3.5), 0.78));
	vec3 color = mix(earth, grass, smoothstep(-0.04, 0.04, outside));

	// Chalk drawn by hand: a little wobbly, a little patchy.
	vec2 q = p + (vec2(noise(p * 2.2), noise(p * 2.2 + 40.0)) - 0.5) * 0.09;
	float d = min(segment(q, vec2(-half_size.x, -half_size.y), vec2(half_size.x, -half_size.y)),
		segment(q, vec2(-half_size.x, half_size.y), vec2(half_size.x, half_size.y)));
	d = min(d, segment(q, vec2(-half_size.x, -half_size.y), vec2(-half_size.x, half_size.y)));
	d = min(d, segment(q, vec2(half_size.x, -half_size.y), vec2(half_size.x, half_size.y)));
	float throwing = segment(q, vec2(line_x, -half_size.y * 0.7), vec2(line_x, half_size.y * 0.7)) - 0.04;
	float circle = abs(length(q) - ring);
	float line = 1.0 - smoothstep(0.035, 0.06, min(min(d, throwing), circle));
	line *= 0.55 + 0.45 * patchy(noise(p * 14.0), 0.32);
	ALBEDO = mix(color, chalk, line);
#ifdef MANTAP
	// Warm light between slow clouds.
	vec2 slant = mat2(vec2(0.82, 0.57), vec2(-0.57, 0.82)) * p;
	slant += (vec2(noise(p * 0.35), noise(p * 0.35 + 9.0)) - 0.5) * 3.0;
	float sunny = smoothstep(0.34, 0.62, fbm(slant * 0.10 + vec2(TIME * 0.02, 3.0)));
	ALBEDO *= mix(vec3(0.95, 0.94, 0.96), vec3(1.07, 1.045, 1.0), sunny);
#endif
}

void light() {
	float band = smoothstep(0.35, 0.65, ATTENUATION);
	DIFFUSE_LIGHT += band * sun_strength * LIGHT_COLOR / PI;
}
