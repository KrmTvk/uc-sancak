shader_type spatial;
// Arazi: bölge renkleri, yollar, göl kıyıları, lav ve köy meydanı.
// Dünya koordinatı mantık birimiyle (piksel) hesaplanır: 1 metre = 26 birim.
uniform vec3 lakes[7];
uniform vec3 lavas[32];
uniform float town_r = 300.0;
uniform float night = 0.0;
uniform sampler2D cobble : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D detail : filter_linear_mipmap, repeat_enable;
varying vec2 wp;
varying float hh;

float nz(vec2 q) {
	return (sin(q.x * 0.0021 + sin(q.y * 0.0017) * 2.0) + sin(q.y * 0.0031 + sin(q.x * 0.0013) * 1.7) + sin((q.x + q.y) * 0.0047)) / 3.0;
}
float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float road_off(float t) { return sin(t * 0.004) * 70.0 + sin(t * 0.011) * 22.0; }

void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz * 26.0;
	wp = w.xz;
	hh = w.y;
}

void fragment() {
	vec2 C = vec2(2600.0);
	vec2 d = wp - C;
	float r = length(d) + nz(wp) * 110.0;
	vec3 c0 = vec3(92.0, 140.0, 62.0) / 255.0;
	vec3 c1 = vec3(164.0, 146.0, 86.0) / 255.0;
	vec3 c2 = vec3(78.0, 70.0, 94.0) / 255.0;
	vec3 c3 = vec3(78.0, 58.0, 62.0) / 255.0;
	vec3 col = mix(mix(mix(c0, c1, smoothstep(760.0, 940.0, r)), c2, smoothstep(1260.0, 1440.0, r)), c3, smoothstep(1860.0, 2040.0, r));
	float v = 1.0 + nz(vec2(wp.x * 4.3 + 99.0, wp.y * 3.9)) * 0.09 + (hash(floor(wp / 6.0)) - 0.5) * 0.07;
	col *= v;
	float dn = texture(detail, wp / 140.0).r;
	float dn2 = texture(detail, wp / 37.0 + vec2(0.37, 0.11)).r;
	col *= 0.86 + dn * 0.2 + dn2 * 0.12;
	// dağ eteği
	col = mix(col, vec3(0.42, 0.38, 0.36), smoothstep(160.0, 340.0, hh));
	// yollar
	float rd = 1e9;
	for (int i = 0; i < 4; i++) {
		float a = float(i) * 1.5707963;
		float cs = cos(a), sn = sin(a);
		float t = d.x * cs + d.y * sn;
		float p = -d.x * sn + d.y * cs;
		if (t > town_r - 40.0) rd = min(rd, abs(p - road_off(t)));
	}
	col = mix(col, vec3(80.0, 62.0, 40.0) / 255.0, smoothstep(34.0, 30.0, rd) * 0.45);
	vec3 cob = texture(cobble, wp / 52.0).rgb;
	col = mix(col, mix(vec3(176.0, 146.0, 98.0) / 255.0, cob * vec3(1.05, 0.98, 0.9), 0.55), smoothstep(26.0, 22.0, rd) * 0.92);
	float tr0 = length(d);
	// göl kıyısı (yalnızca iç bölgelerde)
	if (tr0 < 1750.0) for (int i = 0; i < 7; i++) {
		float ld = length(wp - lakes[i].xy);
		col = mix(col, vec3(0.78, 0.72, 0.54), smoothstep(lakes[i].z + 26.0, lakes[i].z + 14.0, ld));
		col = mix(col, vec3(0.16, 0.36, 0.4), smoothstep(lakes[i].z - 4.0, lakes[i].z - 16.0, ld));
	}
	// lav (yalnızca Kor Vadisi'nde)
	vec3 em = vec3(0.0);
	if (tr0 > 1650.0) for (int i = 0; i < 32; i++) {
		vec2 q = wp - lavas[i].xy;
		float ld = length(q);
		float R = lavas[i].z;
		if (ld < R * 1.7) {
			float f = ld / (R * 1.6);
			float pulse = 0.8 + 0.2 * sin(TIME * 2.0 + float(i));
			vec3 lc = mix(vec3(1.0, 0.83, 0.42), vec3(1.0, 0.42, 0.12), smoothstep(0.0, 0.4, f));
			lc = mix(lc, vec3(0.54, 0.14, 0.06), smoothstep(0.4, 0.62, f));
			float m = smoothstep(1.0, 0.62, f);
			col = mix(col, lc, m);
			em += lc * smoothstep(0.62, 0.3, f) * 1.4 * pulse;
		}
	}
	// kor vadisi çatlakları
	float t3 = smoothstep(1860.0, 2040.0, r);
	if (t3 > 0.0) {
		float n1 = nz(wp * 9.0 + vec2(31.0, 77.0));
		float cr = smoothstep(0.03, 0.0, abs(n1 - 0.12)) * t3;
		em += vec3(1.0, 0.43, 0.16) * cr * (0.6 + 0.4 * sin(TIME * 1.5));
		col = mix(col, vec3(1.0, 0.43, 0.16), cr * 0.5);
	}
	// köy meydanı
	float tr = length(d);
	vec3 plaza = cob * 1.05 * mix(1.0, 0.9, smoothstep(0.0, town_r, tr));
	col = mix(col, plaza, smoothstep(town_r + 24.0, town_r + 4.0, tr));
	ALBEDO = col;
	ROUGHNESS = 0.95;
	EMISSION = em;
}
