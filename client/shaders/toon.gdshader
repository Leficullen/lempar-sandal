shader_type spatial;
// Two-tone cartoon shading for the character models.
render_mode cull_disabled, specular_disabled;

uniform sampler2D albedo_tex : source_color, hint_default_white, filter_linear_mipmap;
uniform vec4 tint : source_color = vec4(1.0);
uniform float alpha_cut = 0.0;
uniform float softness = 0.12;  // width of the light-to-shade edge
// The Compatibility renderer adds the sun as a separate sRGB pass on top of the
// ambient light, so full strength washes colours out.
uniform float sun_strength = 0.34;

void fragment() {
	vec4 color = texture(albedo_tex, UV) * tint;
	if (color.a < alpha_cut) {
		discard;
	}
	ALBEDO = color.rgb;
}

void light() {
	float band = smoothstep(-softness, softness, dot(NORMAL, LIGHT)) * smoothstep(0.35, 0.65, ATTENUATION);
	DIFFUSE_LIGHT += band * sun_strength * LIGHT_COLOR / PI;
}
