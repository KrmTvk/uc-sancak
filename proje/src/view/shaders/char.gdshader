shader_type canvas_item;
// Karakter çizimi: sancak rengi (pembe anahtar renkler), vuruş parlaması,
// renk tonu, doygunluk ve nadir zırh için dış çizgi.

uniform vec4 key_col : source_color = vec4(1.0, 0.5, 0.2, 1.0);
uniform float flash = 0.0;
uniform vec4 tint : source_color = vec4(1.0);
uniform float bright = 1.0;
uniform float sat = 1.0;
uniform vec4 glow_col : source_color = vec4(0.0);
uniform float alpha = 1.0;

// fragment() içinde COLOR zaten doku rengini içerir; düğüm rengini (modulate) ayrıca taşırız.
varying vec4 vcol;

void vertex() {
	vcol = COLOR;
}

vec4 keyed(vec4 c) {
	if (c.a > 0.0 && c.g < 0.03 && abs(c.r - c.b) < 0.03 && c.r > 0.25) {
		float l = clamp((c.r - 0.31) / 0.63, 0.0, 1.0);
		c.rgb = key_col.rgb * mix(0.42, 1.2, l);
	}
	return c;
}

void fragment() {
	vec4 c = keyed(texture(TEXTURE, UV));
	float g = dot(c.rgb, vec3(0.299, 0.587, 0.114));
	c.rgb = mix(vec3(g), c.rgb, sat) * tint.rgb * bright;
	if (glow_col.a > 0.0 && c.a < 0.5) {
		vec2 px = TEXTURE_PIXEL_SIZE;
		float n = texture(TEXTURE, UV + vec2(px.x, 0.0)).a + texture(TEXTURE, UV - vec2(px.x, 0.0)).a
			+ texture(TEXTURE, UV + vec2(0.0, px.y)).a + texture(TEXTURE, UV - vec2(0.0, px.y)).a;
		if (n > 0.0) {
			c = vec4(glow_col.rgb, glow_col.a);
		}
	}
	c.rgb = mix(c.rgb, vec3(1.0), flash);
	c.a *= alpha;
	COLOR = c * vcol;
}
