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
}

void light() {
	float band = smoothstep(-softness, softness, dot(NORMAL, LIGHT)) * smoothstep(0.35, 0.65, ATTENUATION);
	DIFFUSE_LIGHT += mix(fill, 1.0, band) * sun_strength * LIGHT_COLOR / PI;
}
