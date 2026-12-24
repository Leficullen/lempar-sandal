shader_type spatial;
// Two-tone cartoon shading for the character models.
render_mode cull_disabled, specular_disabled;

uniform sampler2D albedo_tex : source_color, hint_default_white, filter_linear_mipmap;
uniform vec4 tint : source_color = vec4(1.0);
uniform float alpha_cut = 0.0;
// Painted on top of the tinted colour: the eyes, brows and mouth of a face.
uniform sampler2D overlay : source_color, hint_default_transparent, filter_linear_mipmap, repeat_disable;
uniform float cast_shadows = 1.0;  // how strongly other things shade this
uniform float fill = 0.0;  // share of the sun that reaches the shaded side
uniform float softness = 0.12;  // width of the light-to-shade edge
// The Compatibility renderer adds the sun as a separate sRGB pass on top of the
// ambient light, so full strength washes colours out.
uniform float sun_strength = 0.34;

void fragment() {
	vec4 color = texture(albedo_tex, UV) * tint;
	if (color.a < alpha_cut) {
		discard;
	}
	vec4 paint = texture(overlay, UV);
	ALBEDO = mix(color.rgb, paint.rgb, paint.a);
}

void light() {
	float band = smoothstep(-softness, softness, dot(NORMAL, LIGHT)) * mix(1.0, smoothstep(0.35, 0.65, ATTENUATION), cast_shadows);
	DIFFUSE_LIGHT += mix(fill, 1.0, band) * sun_strength * LIGHT_COLOR / PI;
}
