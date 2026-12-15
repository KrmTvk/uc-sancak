shader_type spatial;
render_mode unshaded, depth_draw_never, cull_disabled, shadows_disabled;
// Yerdeki halka, disk ve yay efektleri. UV merkezden ölçülür.
uniform vec4 col : source_color = vec4(0.75, 0.48, 1.0, 1.0);
uniform float alpha = 1.0;
uniform float inner = 0.82;   // halka iç yarıçapı (0..1); 0 = dolu disk
uniform float arc = 7.0;      // yay açıklığı (radyan); 7 = tam daire
uniform float soft = 0.08;
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float a = abs(atan(p.y, p.x));
	float m = smoothstep(1.0, 1.0 - soft, r) * smoothstep(inner - soft, inner, r);
	if (inner <= 0.001) m = smoothstep(1.0, 1.0 - soft, r) * (0.55 + 0.45 * r);
	m *= step(a, arc * 0.5);
	ALBEDO = col.rgb;
	ALPHA = m * alpha * col.a;
}
