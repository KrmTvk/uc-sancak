shader_type spatial;
// Tilki/kurt: dokuyu istenirse griye çevirip renklendirir.
uniform sampler2D tex : source_color, filter_linear_mipmap;
uniform float sat = 1.0;
uniform vec4 tint : source_color = vec4(1.0);
uniform float flash = 0.0;
void fragment() {
	vec3 c = texture(tex, UV).rgb;
	float l = dot(c, vec3(0.299, 0.587, 0.114));
	ALBEDO = mix(vec3(l), c, sat) * tint.rgb;
	ROUGHNESS = 0.9;
	EMISSION = vec3(flash);
}
