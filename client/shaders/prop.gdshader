shader_type spatial;
// Two-tone cartoon shading for vertex-coloured props. Vertex alpha sways.
render_mode cull_disabled, specular_disabled;

uniform float softness = 0.12;
uniform float fill = 0.12;
uniform float sun_strength = 0.34;  // see toon.gdshader
uniform float sway_amount = 0.14;

void vertex() {
	vec3 world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float phase = TIME * 1.7 + world.x * 0.7 + world.z * 0.5;
	VERTEX.x += sin(phase) * COLOR.a * sway_amount;
	VERTEX.z += cos(phase * 0.8) * COLOR.a * sway_amount * 0.6;
}

void fragment() {
	ALBEDO = COLOR.rgb;  // the Compatibility renderer takes it as it is
#ifdef MANTAP
	// Low sun from behind catches the edges.
	vec3 to_sun = normalize((VIEW_MATRIX * vec4(-0.55, 0.55, -0.63, 0.0)).xyz);
	float edge = 1.0 - clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0);
	EMISSION = vec3(1.0, 0.62, 0.30) * smoothstep(0.60, 0.90, edge)
		* smoothstep(0.0, 0.5, dot(normalize(NORMAL), to_sun)) * 0.20;
#endif
}

void light() {
	float band = smoothstep(-softness, softness, dot(NORMAL, LIGHT)) * smoothstep(0.35, 0.65, ATTENUATION);
	DIFFUSE_LIGHT += mix(fill, 1.0, band) * sun_strength * LIGHT_COLOR / PI;
}
