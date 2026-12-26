shader_type spatial;
// outline.gdshader for a child's joined meshes: see toon.gdshader for the parts.
render_mode unshaded, cull_front, shadows_disabled;

const int PARTS = 5;
uniform float widths[PARTS];  // 0 for a part without an outline
uniform vec4 looks[PARTS];
uniform sampler2D picture_1 : source_color, hint_default_white;

varying flat int part;

void vertex() {
	part = int(COLOR.r * 255.0 + 0.5);
	if (widths[part] > 0.0) {
		VERTEX += NORMAL * widths[part];
	} else {
		VERTEX = vec3(0.0);  // all of it in one point: nothing to draw
	}
}

void fragment() {
	// Only a jacket is cut out, and it is the first picture.
	float cut = looks[part].a;
	float there = texture(picture_1, UV).a;
	if (cut > 0.0 && there < cut) {
		discard;
	}
	ALBEDO = vec3(0.09, 0.045, 0.035);
}
