shader_type spatial;
// Two-tone cartoon shading for the character models.
render_mode cull_disabled, specular_disabled;

// A mesh holds several parts of a child: skin, shirt, shorts and so on. The red
// of a point's colour says which part it belongs to (import/join_child.gd), and
// these hold what each part is made of.
const int PARTS = 5;
uniform vec4 tints[PARTS] : source_color;
uniform vec4 looks[PARTS];  // softness, fill, cast_shadows, alpha_cut; see below
uniform int pictures[PARTS];  // 0 for none, 1 to 3 for these, 4 for the overlay
uniform sampler2D picture_1 : source_color, hint_default_white, filter_linear_mipmap;
uniform sampler2D picture_2 : source_color, hint_default_white, filter_linear_mipmap;
uniform sampler2D picture_3 : source_color, hint_default_white, filter_linear_mipmap;
// Painted on top of the tinted colour: the eyes, brows and mouth of a face.
uniform sampler2D overlay : source_color, hint_default_transparent, filter_linear_mipmap, repeat_disable;
// softness: width of the light-to-shade edge
// fill: share of the sun that reaches the shaded side
// cast_shadows: how strongly other things shade this
// The Compatibility renderer adds the sun as a separate sRGB pass on top of the
// ambient light, so full strength washes colours out.
uniform float sun_strength = 0.34;

varying flat int part;

void vertex() {
	part = int(COLOR.r * 255.0 + 0.5);
	if (tints[part].a == 0.0) {
		VERTEX = vec3(0.0);  // skin under long clothes: all in one point, nothing to draw
	}
}

void fragment() {
	vec4 color = tints[part];
	int picture = pictures[part];
	vec2 dx = dFdx(UV);  // taken here, as not every part looks a picture up
	vec2 dy = dFdy(UV);
	if (picture == 1) {
		color *= textureGrad(picture_1, UV, dx, dy);
	} else if (picture == 2) {
		color *= textureGrad(picture_2, UV, dx, dy);
	} else if (picture == 3) {
		color *= textureGrad(picture_3, UV, dx, dy);
	} else if (picture == 4) {
		vec4 paint = textureGrad(overlay, UV, dx, dy);
		color.rgb = mix(color.rgb, paint.rgb, paint.a);
	}
	if (color.a < looks[part].a) {
		discard;
	}
	ALBEDO = color.rgb;
#ifdef MANTAP
	// Low sun from behind catches the edges.
	vec3 to_sun = normalize((VIEW_MATRIX * vec4(-0.55, 0.55, -0.63, 0.0)).xyz);
	float edge = 1.0 - clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0);
	EMISSION = vec3(1.0, 0.62, 0.30) * smoothstep(0.50, 0.62, edge)
		* smoothstep(0.0, 0.5, dot(normalize(NORMAL), to_sun)) * 0.55;
#endif
}

void light() {
	vec4 look = looks[part];
	float band = smoothstep(-look.x, look.x, dot(NORMAL, LIGHT)) * mix(1.0, smoothstep(0.35, 0.65, ATTENUATION), look.z);
	DIFFUSE_LIGHT += mix(look.y, 1.0, band) * sun_strength * LIGHT_COLOR / PI;
}
