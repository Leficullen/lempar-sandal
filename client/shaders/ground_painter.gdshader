shader_type canvas_item;
// Paints the ground's pattern into a picture: see ground_pattern.gdshaderinc.
render_mode unshaded, blend_disabled;

#define PAINTER
#include "res://shaders/ground_pattern.gdshaderinc"

uniform vec4 painted_area;

void fragment() {
	COLOR = vec4(ground_at(painted_area.xy + UV * painted_area.zw), 1.0);
}
