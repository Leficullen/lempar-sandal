shader_type spatial;
// The whole ground in one quad. The part with the field on it is a picture
// (art/ground_paint.gd); the grass beyond, and all of it until the picture is
// there, is worked out here.
render_mode specular_disabled;

#include "res://shaders/ground_pattern.gdshaderinc"

uniform float sun_strength = 0.34;
uniform sampler2D painted : source_color, hint_default_white, filter_linear_mipmap_anisotropic, repeat_disable;
uniform vec4 painted_area = vec4(0.0);  // its corner and size, in metres; no size for no picture

varying vec3 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = world.xz;
	vec2 at = (p - painted_area.xy) / max(painted_area.zw, vec2(0.001));
	vec2 dx = dFdx(at);
	vec2 dy = dFdy(at);
	if (painted_area.z > 0.0 && at == clamp(at, 0.0, 1.0)) {
		ALBEDO = textureGrad(painted, at, dx, dy).rgb;
	} else {
		ALBEDO = ground_at(p);
	}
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
