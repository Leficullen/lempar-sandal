shader_type spatial;
// Thin dark outline: the mesh drawn again, slightly inflated, back faces only.
render_mode unshaded, cull_front, shadows_disabled;

uniform sampler2D albedo_tex : source_color, hint_default_white;
uniform float alpha_cut = 0.0;
uniform float width = 0.004;

void vertex() {
	VERTEX += NORMAL * width;
}

void fragment() {
	if (texture(albedo_tex, UV).a < alpha_cut) {
		discard;
	}
	ALBEDO = vec3(0.09, 0.045, 0.035);
}
