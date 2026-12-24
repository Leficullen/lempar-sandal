shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, shadows_disabled, cull_disabled;

// The ring under your child. While the dodge recharges, only the part already
// recovered is yellow; it fills clockwise from the far side.

uniform float fill = 1.0;
uniform vec4 ready : source_color = vec4(1.0, 0.824, 0.247, 1.0);
uniform vec4 waiting : source_color = vec4(0.16, 0.1, 0.07, 0.55);

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float d = length(p);
	float edge = fwidth(d);
	// Thicker while recharging, so that it can be read at a glance.
	float inner = fill < 1.0 ? 0.68 : 0.8;
	float ring = smoothstep(inner - edge, inner, d) * (1.0 - smoothstep(1.0 - edge, 1.0, d));
	float turn = fract(atan(p.x, -p.y) / TAU);
	vec4 color = turn <= fill ? ready : waiting;
	ALBEDO = color.rgb;
	ALPHA = color.a * ring;
}
