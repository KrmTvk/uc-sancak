shader_type spatial;
// Mühür taşı: kara taş, mor parlayan çatlaklar.
uniform float pulse = 0.0;
uniform float hit = 0.0;
void fragment() {
	vec3 base = vec3(0.15, 0.12, 0.19);
	float u = UV.x * 6.2831 * 3.0;
	float crack = abs(sin(u + sin(UV.y * 17.0) * 1.3)) ;
	float crack2 = abs(sin(UV.y * 31.0 + sin(UV.x * 40.0) * 2.0));
	float c = smoothstep(0.12, 0.0, crack) + smoothstep(0.05, 0.0, crack2) * 0.6;
	float glow = (0.7 + 0.3 * sin(TIME * 3.0)) + pulse * 2.0;
	ALBEDO = base;
	ROUGHNESS = 0.7;
	EMISSION = vec3(0.75, 0.35, 1.0) * c * glow * 1.6 + vec3(hit);
}
