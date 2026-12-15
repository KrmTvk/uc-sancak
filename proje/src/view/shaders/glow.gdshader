shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled;
// Parlayan efekt yüzeyleri.
uniform vec4 col : source_color = vec4(1.0, 0.6, 0.2, 1.0);
uniform float alpha = 1.0;
void fragment() {
	ALBEDO = col.rgb * alpha;
	ALPHA = alpha;
}
