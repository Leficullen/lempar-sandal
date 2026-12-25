shader_type spatial;
// toon.gdshader for a merged crowd: each child's colours come with the
// vertices, so that children who differ only in colour can share a draw.
render_mode cull_disabled, specular_disabled;

uniform sampler2D albedo_tex : source_color, hint_default_white, filter_linear_mipmap;
uniform float alpha_cut = 0.0;
uniform sampler2D overlay : source_color, hint_default_transparent, filter_linear_mipmap, repeat_disable;
uniform float cast_shadows = 1.0;
uniform float fill = 0.0;
uniform float softness = 0.12;
uniform float sun_strength = 0.34;

void fragment() {
	vec4 color = texture(albedo_tex, UV) * vec4(COLOR.rgb, 1.0);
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
