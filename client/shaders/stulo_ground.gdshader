shader_type spatial;
// The floor of Stulo Pacil: wide wooden boards and taped lines. Nothing on it
// is finer than a pixel can hold, so it stays still as the camera moves.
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

// How much of a line `half` wide lies at distance `d`, a pixel being `px` of
// the floor: the line thins out smoothly instead of breaking into dashes.
float stripe(float d, float half_width, float px) {
	float wide = max(half_width, px * 0.5);
	return (1.0 - smoothstep(wide - px * 0.5, wide + px * 0.5, d)) * (half_width / wide);
}

vec3 planks(vec2 p, float px) {
	float row = floor(p.y / 0.55);
	float along = p.x / 3.4 + hash(vec2(row, 3.0));
	// Boards differ only a little, or the floor turns into a checkerboard.
	vec3 wood = mix(wood_dark, wood_light, 0.4 + hash(vec2(floor(along), row)) * 0.28);
	float seam = max(stripe((0.5 - abs(fract(p.y / 0.55) - 0.5)) * 0.55, 0.008, px),
		stripe((0.5 - abs(fract(along) - 0.5)) * 3.4, 0.008, px));
	return wood * (1.0 - seam * 0.2);
}

void fragment() {
	vec2 p = world.xz;
	float px = max(length(fwidth(p)) * 0.75, 0.002);
	vec3 color = planks(p, px);
	// Gravel beds past the floor, behind and beside it.
	float bed = max(abs(p.x) - half_size.x - 3.2, max(-p.y - half_size.y - 1.75, p.y - half_size.y - 2.2));
	vec3 stones = gravel * (0.92 + 0.16 * hash(floor(p * 4.0)));
	color = mix(color, stones, smoothstep(-px, px, bed));
	// White kerb between them.
	color = mix(color, vec3(0.93, 0.91, 0.86), stripe(abs(bed), 0.1, px));

	float d = min(segment(p, vec2(-half_size.x, -half_size.y), vec2(half_size.x, -half_size.y)),
		segment(p, vec2(-half_size.x, half_size.y), vec2(half_size.x, half_size.y)));
	d = min(d, segment(p, vec2(-half_size.x, -half_size.y), vec2(-half_size.x, half_size.y)));
	d = min(d, segment(p, vec2(half_size.x, -half_size.y), vec2(half_size.x, half_size.y)));
	float throwing = segment(p, vec2(line_x, -half_size.y * 0.7), vec2(line_x, half_size.y * 0.7)) - 0.04;
	float circle = abs(length(p) - ring);
	float line = 1.0 - smoothstep(0.05 - px, 0.05 + px, min(min(d, throwing), circle));
	ALBEDO = mix(color, tape, line);
}

void light() {
	float band = smoothstep(0.35, 0.65, ATTENUATION);
	DIFFUSE_LIGHT += band * sun_strength * LIGHT_COLOR / PI;
}
