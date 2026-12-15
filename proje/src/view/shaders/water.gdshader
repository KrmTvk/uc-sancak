shader_type spatial;
render_mode cull_disabled;
// Göl suyu: hafif dalgalı, yarı saydam.
uniform vec4 deep : source_color = vec4(0.12, 0.33, 0.4, 0.9);
uniform vec4 shallow : source_color = vec4(0.25, 0.55, 0.6, 0.75);
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float w = sin(wp.x * 1.3 + TIME * 1.4) * sin(wp.z * 1.1 - TIME * 1.1);
	vec3 c = mix(deep.rgb, shallow.rgb, smoothstep(0.55, 1.0, r));
	c += vec3(0.08) * smoothstep(0.6, 1.0, w);
	ALBEDO = c;
	ROUGHNESS = 0.08;
	SPECULAR = 0.8;
	ALPHA = mix(deep.a, shallow.a, r) * smoothstep(1.0, 0.96, r);
}
