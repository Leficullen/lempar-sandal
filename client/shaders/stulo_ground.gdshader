shader_type spatial;
// The floor of Stulo Pacil: wooden planks, taped lines and the faint grid of
// shade the glass roof throws.
render_mode specular_disabled;

uniform vec2 half_size = vec2(13.0, 9.0);
uniform float line_x = -7.0;
uniform float ring = 1.4;
uniform float sun_strength = 0.3;
uniform vec3 wood_dark : source_color = vec3(0.66, 0.47, 0.31);
uniform vec3 wood_light : source_color = vec3(0.80, 0.61, 0.42);
uniform vec3 gravel : source_color = vec3(0.45, 0.43, 0.40);
uniform vec3 tape : source_color = vec3(0.97, 0.95, 0.90);

varying vec3 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float segment(vec2 p, vec2 a, vec2 b) {
	vec2 ab = b - a;
	return length(p - a - ab * clamp(dot(p - a, ab) / dot(ab, ab), 0.0, 1.0));
}

vec3 planks(vec2 p) {
	float row = floor(p.y / 0.34);
	float along = p.x / 2.6 + hash(vec2(row, 3.0));
	float tone = hash(vec2(floor(along), row));
	vec3 wood = mix(wood_dark, wood_light, 0.3 + tone * 0.6);
	float seam = max(smoothstep(0.155, 0.168, abs(fract(p.y / 0.34) - 0.5) * 0.34),
		smoothstep(1.285, 1.297, abs(fract(along) - 0.5) * 2.6));
	// A little grain.
	wood *= 1.0 - 0.04 * step(0.62, hash(vec2(floor(p.x * 1.7 + tone * 9.0), floor(p.y * 26.0))));
	return wood * (1.0 - seam * 0.24);
}

void fragment() {
	vec2 p = world.xz;
	vec3 color = planks(p);
	// Shade of the roof beams, slanting with the sun.
	vec2 q = vec2(p.x + p.y * 0.45, p.y - p.x * 0.12);
	float beam = max(1.0 - smoothstep(0.07, 0.11, abs(fract(q.x / 2.7) - 0.5) * 2.7),
		1.0 - smoothstep(0.07, 0.11, abs(fract(q.y / 3.4) - 0.5) * 3.4));
	color *= 1.0 - beam * 0.075;
	// Gravel beds past the floor, behind and beside it.
	float bed = max(abs(p.x) - half_size.x - 3.2, max(-p.y - half_size.y - 1.75, p.y - half_size.y - 2.2));
	vec2 cell = floor(p * 7.0);
	vec3 stones = gravel * (0.8 + 0.4 * hash(cell));
	color = mix(color, stones, step(0.0, bed));
	// White kerb between them.
	color = mix(color, vec3(0.93, 0.91, 0.86), 1.0 - smoothstep(0.09, 0.11, abs(bed)));

	float d = min(segment(p, vec2(-half_size.x, -half_size.y), vec2(half_size.x, -half_size.y)),
		segment(p, vec2(-half_size.x, half_size.y), vec2(half_size.x, half_size.y)));
	d = min(d, segment(p, vec2(-half_size.x, -half_size.y), vec2(-half_size.x, half_size.y)));
	d = min(d, segment(p, vec2(half_size.x, -half_size.y), vec2(half_size.x, half_size.y)));
	float throwing = segment(p, vec2(line_x, -half_size.y * 0.7), vec2(line_x, half_size.y * 0.7)) - 0.04;
	float circle = abs(length(p) - ring);
	float line = 1.0 - smoothstep(0.045, 0.055, min(min(d, throwing), circle));
	ALBEDO = mix(color, tape, line);
}

void light() {
	float band = smoothstep(0.35, 0.65, ATTENUATION);
	DIFFUSE_LIGHT += band * sun_strength * LIGHT_COLOR / PI;
}
