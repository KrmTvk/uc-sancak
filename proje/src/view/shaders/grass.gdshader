shader_type spatial;
render_mode cull_disabled, shadows_disabled;
// Rüzgârda sallanan çimen öbekleri. Renk, örnek başına MultiMesh renginden gelir.
varying vec3 wpos;
void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float h = UV.y;
	float w = sin(TIME * 1.8 + wpos.x * 0.35 + wpos.z * 0.27) * 0.12 + sin(TIME * 3.1 + wpos.x * 1.3) * 0.03;
	VERTEX.x += w * h * h;
	VERTEX.z += w * 0.6 * h * h;
}
void fragment() {
	ALBEDO = COLOR.rgb;
	ROUGHNESS = 0.9;
	BACKLIGHT = vec3(0.25, 0.35, 0.15);
}
