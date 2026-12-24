shader_type spatial;
render_mode unshaded, cull_disabled, depth_prepass_alpha, shadows_disabled;
// Bends a standing drawing: the trunk stays put and the crown moves the most.

uniform sampler2D drawing : source_color, filter_linear_mipmap, repeat_disable;
uniform float bend = 0.0;  // how far the top leans, as a share of the width
uniform float opacity = 1.0;
uniform float roots = 0.9;  // where the trunk meets the ground, from the top

void fragment() {
	float height = max(0.0, 1.0 - UV.y / roots);
	vec4 color = texture(drawing, vec2(UV.x - bend * height * height, UV.y));
	ALBEDO = color.rgb;
	ALPHA = color.a * opacity;
}
