shader_type canvas_item;
// 2D zemin: köşe verisinden (data) her karo için geçiş maskesi hesaplar ve
// LPC karo atlasından (atlas) uygun geçiş karosunu seçer. Katmanlar alttan üste:
// toprak, kavruk toprak, çimen (yaz/güz), meydan taşı, su, lav, zindan.

uniform sampler2D atlas : filter_nearest, repeat_disable;
uniform sampler2D data : filter_nearest, repeat_disable;
uniform float t = 0.0;

varying vec2 wp;

const int NF = 6;

void vertex() {
	wp = VERTEX;
}

int hsh(ivec2 c) {
	int h = c.x * 374761 + c.y * 668265;
	h = (h ^ (h >> 13)) * 1274126;
	return abs(h ^ (h >> 16));
}

vec4 tex_at(int row, int col, ivec2 px) {
	return texelFetch(atlas, ivec2(col * 32 + px.x, row * 32 + px.y), 0);
}

int mask_of(int b00, int b10, int b01, int b11, int bit) {
	return ((b00 & bit) != 0 ? 1 : 0) | ((b10 & bit) != 0 ? 2 : 0) | ((b01 & bit) != 0 ? 4 : 0) | ((b11 & bit) != 0 ? 8 : 0);
}

vec4 layer(int row, int m, int h, ivec2 px) {
	if (m == 0) {
		return vec4(0.0);
	}
	int col = m == 15 ? 16 + (h % NF) : m;
	return tex_at(row, col, px);
}

vec3 over(vec3 base, vec4 s) {
	return mix(base, s.rgb, s.a);
}

vec3 ash(vec3 c, float k) {
	float g = dot(c, vec3(0.299, 0.587, 0.114));
	return mix(c, vec3(g * 0.92, g * 0.86, g * 0.98), k);
}

vec3 ember(vec3 c, float k) {
	float g = dot(c, vec3(0.299, 0.587, 0.114));
	return mix(c, vec3(g * 0.78, g * 0.52, g * 0.46), k);
}

// Ayaz Ufku: karlı, buzlu soğuk tonlar
vec3 frost(vec3 c) {
	float g = dot(c, vec3(0.299, 0.587, 0.114));
	return vec3(g * 0.85 + 0.34, g * 0.92 + 0.38, g * 0.98 + 0.46);
}

void fragment() {
	vec2 p = wp;
	ivec2 dsz = textureSize(data, 0) - ivec2(1);
	ivec2 c = ivec2(floor(p / 32.0));
	ivec2 px = ivec2(floor(p - vec2(c) * 32.0));
	px = clamp(px, ivec2(0), ivec2(31));
	vec2 f = vec2(px) / 32.0;
	vec4 d00 = texelFetch(data, clamp(c, ivec2(0), dsz), 0);
	vec4 d10 = texelFetch(data, clamp(c + ivec2(1, 0), ivec2(0), dsz), 0);
	vec4 d01 = texelFetch(data, clamp(c + ivec2(0, 1), ivec2(0), dsz), 0);
	vec4 d11 = texelFetch(data, clamp(c + ivec2(1, 1), ivec2(0), dsz), 0);
	int b00 = int(d00.r * 255.0 + 0.5);
	int b10 = int(d10.r * 255.0 + 0.5);
	int b01 = int(d01.r * 255.0 + 0.5);
	int b11 = int(d11.r * 255.0 + 0.5);
	float tier = mix(mix(d00.g, d10.g, f.x), mix(d01.g, d11.g, f.x), f.y) * 3.0;
	float ice = 1.0 - mix(mix(d00.a, d10.a, f.x), mix(d01.a, d11.a, f.x), f.y);
	int h = hsh(c);
	// boşluk (harita dışı)
	int vm = mask_of(b00, b10, b01, b11, 64);
	// taban toprak
	vec3 col = tex_at(0, 16 + (h % NF), px).rgb;
	float k2 = smoothstep(1.4, 2.2, tier);
	float k3 = smoothstep(2.3, 2.9, tier);
	col = ash(col, k2 * 0.8);
	col = ember(col, k3) * mix(1.0, 0.82, k3);
	col = mix(col, frost(col), ice);
	// kavruk toprak
	col = over(col, layer(1, mask_of(b00, b10, b01, b11, 2), h, px));
	// çimen: yaz ve güz karoları bölgeye göre karışır
	int gm = mask_of(b00, b10, b01, b11, 1);
	if (gm != 0) {
		vec4 gs = layer(2, gm, h, px);
		vec4 ga = layer(3, gm, h, px);
		float k1 = smoothstep(0.55, 1.2, tier);
		vec4 g = mix(gs, ga, k1);
		g.rgb = ash(g.rgb, k2 * 0.85);
		g.rgb = ember(g.rgb, k3) * mix(1.0, 0.75, k3);
		g.rgb = mix(g.rgb, frost(g.rgb), ice);
		col = over(col, g);
	}
	// meydan taşı
	col = over(col, layer(4, mask_of(b00, b10, b01, b11, 4), h % 3, px));
	// su (iki kare arası geçiş + parıltı)
	int wm = mask_of(b00, b10, b01, b11, 8);
	if (wm != 0) {
		float ph = 0.5 + 0.5 * sin(t * 1.7 + p.x * 0.01 + p.y * 0.013);
		vec4 wa = layer(5, wm, h, px);
		vec4 wb = layer(6, wm, h + 1, px);
		vec4 w = mix(wa, wb, ph);
		col = over(col, w);
	}
	// lav (nabız gibi parlar)
	int lm = mask_of(b00, b10, b01, b11, 16);
	if (lm != 0) {
		vec4 l = layer(7, lm, h, px);
		float pulse = 0.85 + 0.25 * sin(t * 2.2 + p.x * 0.02 + p.y * 0.015);
		l.rgb *= pulse;
		col = over(col, l);
	}
	// zindan zemini
	int dm = mask_of(b00, b10, b01, b11, 32);
	if (dm != 0) {
		col = over(col, layer(8, dm, h % 3, px));
	}
	if (vm == 15) {
		col = vec3(0.04, 0.035, 0.06);
	} else if (vm != 0) {
		col = mix(col, vec3(0.04, 0.035, 0.06), 0.55);
	}
	COLOR = vec4(col, 1.0);
}
