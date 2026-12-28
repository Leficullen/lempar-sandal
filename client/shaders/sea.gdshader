shader_type spatial;
// The sea behind the beach, in one quad: flat bands of colour that deepen away
// from the shore, foam that runs in and out, and the wet sand it leaves.
render_mode specular_disabled, fog_disabled;

uniform float shore = -12.0;  // the z the water is at
uniform float sway = 1.0;  // how far its edge wanders from there
uniform vec3 wet_sand : source_color = vec3(0.66, 0.53, 0.35);
uniform vec3 shallow : source_color = vec3(0.36, 0.72, 0.72);
uniform vec3 middle : source_color = vec3(0.18, 0.58, 0.68);
uniform vec3 deep : source_color = vec3(0.11, 0.43, 0.60);
uniform vec3 foam : source_color = vec3(0.95, 0.96, 0.92);
uniform float sun_strength = 0.34;

varying vec3 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

// A band `half` metres to either side of zero, its edges a pixel wide at least.
float stripe(float away, float half) {
	float soft = max(fwidth(away), 0.01);
	return 1.0 - smoothstep(half - soft, half + soft, abs(away));
}

void fragment() {
	float x = world.x;
	// The water's edge wanders, and runs up the sand and back.
	float tide = sin(TIME * 0.9) * 0.28 + sin(TIME * 0.9 + x * 0.21) * 0.12;
	float edge = shore + (sin(x * 0.34) * 0.3 + sin(x * 0.93 + 1.7) * 0.12 + tide) * sway;
	float out_to_sea = edge - world.z;  // metres past the water's edge
	if (out_to_sea < -1.1) {
		discard;
	}
	vec3 color = mix(shallow, middle, smoothstep(2.0, 2.3, out_to_sea + sin(x * 0.5 + TIME * 0.6) * 0.35));
	color = mix(color, deep, smoothstep(5.6, 6.0, out_to_sea + sin(x * 0.27 - TIME * 0.4) * 0.6));
	// Swells rolling in, broken into dashes.
	for (int i = 0; i < 2; i++) {
		float along = fract(TIME * 0.07 + float(i) * 0.5);
		float at = mix(4.6, 0.4, along);
		float broken = step(-0.25, sin(x * 1.1 + float(i) * 2.6) + sin(x * 0.37 - float(i)) * 0.6);
		float line = stripe(out_to_sea - at + sin(x * 0.8 + float(i) * 4.0) * 0.22, 0.07 + 0.05 * along);
		color = mix(color, foam, line * broken * 0.75 * smoothstep(0.0, 0.25, along));
	}
	color = mix(color, foam, stripe(out_to_sea - 0.12, 0.17));
	color = mix(wet_sand, color, smoothstep(-0.03, 0.03, out_to_sea));
	ALBEDO = color;
#ifdef MANTAP
	// Glints, thickest on the path under the sun (golden_hour.gd).
	if (out_to_sea > 0.4) {
		vec2 cell = vec2(x * 2.6, world.z * 6.5 + sin(x * 0.7 + TIME * 0.7) * 0.8);
		float pick = fract(sin(dot(floor(cell), vec2(127.1, 311.7))) * 43758.5453);
		float twinkle = 0.5 + 0.5 * sin(TIME * (1.0 + pick * 3.0) + pick * 40.0);
		float path = exp(-pow((x + 7.0) / 5.0, 2.0));
		EMISSION = vec3(1.0, 0.80, 0.50) * step(0.80 - 0.25 * path, pick) * twinkle
			* (1.0 - smoothstep(0.22, 0.46, length((fract(cell) - 0.5) * vec2(0.9, 1.7)))) * (0.35 + 0.65 * path);
	}
#endif
}

void light() {
	float band = smoothstep(0.35, 0.65, ATTENUATION);
	DIFFUSE_LIGHT += band * sun_strength * LIGHT_COLOR / PI;
}
