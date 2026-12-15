shader_type spatial;
render_mode cull_front, unshaded;

uniform vec4 outline_color : source_color = vec4(0.122, 0.227, 0.373, 1.0); // #1F3A5F 深藏青
uniform float outline_width : hint_range(0.001, 0.08) = 0.024;

void vertex() {
	VERTEX += normalize(NORMAL) * outline_width;
}

void fragment() {
	ALBEDO = outline_color.rgb;
}
