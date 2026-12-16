shader_type canvas_item;
// xBR-lv2 (Hyllian) yumuşatma süzgeci, serbest ölçek.
// Dünya kendi piksel çözünürlüğünde bir alt görüntüye çizilir; bu süzgeç onu ekrana
// büyütürken piksel basamaklarını köşegen kenarlara çevirir, böylece çizim daha yumuşak görünür.

uniform float scale = 2.5;   // ekran pikseli / dünya pikseli
uniform float strength = 1.0;

const float XBR_Y_WEIGHT = 48.0;
const float XBR_EQ_THRESHOLD = 15.0;
const float XBR_LV2_COEFFICIENT = 2.0;

const vec4 Ao = vec4(1.0, -1.0, -1.0, 1.0);
const vec4 Bo = vec4(1.0, 1.0, -1.0, -1.0);
const vec4 Co = vec4(1.5, 0.5, -0.5, 0.5);
const vec4 Ax = vec4(1.0, -1.0, -1.0, 1.0);
const vec4 Bx = vec4(0.5, 2.0, -0.5, -2.0);
const vec4 Cx = vec4(1.0, 1.0, -0.5, 0.0);
const vec4 Ay = vec4(1.0, -1.0, -1.0, 1.0);
const vec4 By = vec4(2.0, 0.5, -2.0, -0.5);
const vec4 Cy = vec4(2.0, 0.0, -1.0, 0.5);
const vec4 Ci = vec4(0.25, 0.25, 0.25, 0.25);

const vec3 YW = vec3(0.2126, 0.7152, 0.0722) * 48.0;

vec4 df4(vec4 A, vec4 B) {
	return abs(A - B);
}

float c_df(vec3 c1, vec3 c2) {
	vec3 d = abs(c1 - c2);
	return d.r + d.g + d.b;
}

vec4 eqv(vec4 A, vec4 B) {
	return vec4(lessThan(df4(A, B), vec4(XBR_EQ_THRESHOLD)));
}

vec4 neqv(vec4 A, vec4 B) {
	return vec4(1.0) - eqv(A, B);
}

vec4 wdist(vec4 a, vec4 b, vec4 c, vec4 d, vec4 e, vec4 f, vec4 g, vec4 h) {
	return df4(a, b) + df4(a, c) + df4(d, e) + df4(d, f) + 4.0 * df4(g, h);
}

vec4 y4(vec3 a, vec3 b, vec3 c, vec3 d) {
	return vec4(dot(a, YW), dot(b, YW), dot(c, YW), dot(d, YW));
}


void fragment() {
	vec2 ts = 1.0 / TEXTURE_PIXEL_SIZE;
	vec2 pos = UV * ts;
	vec2 fp = fract(pos);
	vec2 tc = (floor(pos) + 0.5) / ts;
	float dx = TEXTURE_PIXEL_SIZE.x;
	float dy = TEXTURE_PIXEL_SIZE.y;

	//    A1 B1 C1
	// A0  A  B  C C4
	// D0  D  Ex_  F F4
	// G0  G  H  I I4
	//    G5 H5 I5
	vec3 A1 = texture(TEXTURE, tc + vec2(-dx, -2.0 * dy)).rgb;
	vec3 B1 = texture(TEXTURE, tc + vec2(0.0, -2.0 * dy)).rgb;
	vec3 C1 = texture(TEXTURE, tc + vec2(dx, -2.0 * dy)).rgb;
	vec3 A = texture(TEXTURE, tc + vec2(-dx, -dy)).rgb;
	vec3 B = texture(TEXTURE, tc + vec2(0.0, -dy)).rgb;
	vec3 C = texture(TEXTURE, tc + vec2(dx, -dy)).rgb;
	vec3 D = texture(TEXTURE, tc + vec2(-dx, 0.0)).rgb;
	vec3 Ex_ = texture(TEXTURE, tc).rgb;
	vec3 F = texture(TEXTURE, tc + vec2(dx, 0.0)).rgb;
	vec3 G = texture(TEXTURE, tc + vec2(-dx, dy)).rgb;
	vec3 H = texture(TEXTURE, tc + vec2(0.0, dy)).rgb;
	vec3 I = texture(TEXTURE, tc + vec2(dx, dy)).rgb;
	vec3 G5 = texture(TEXTURE, tc + vec2(-dx, 2.0 * dy)).rgb;
	vec3 H5 = texture(TEXTURE, tc + vec2(0.0, 2.0 * dy)).rgb;
	vec3 I5 = texture(TEXTURE, tc + vec2(dx, 2.0 * dy)).rgb;
	vec3 A0 = texture(TEXTURE, tc + vec2(-2.0 * dx, -dy)).rgb;
	vec3 D0 = texture(TEXTURE, tc + vec2(-2.0 * dx, 0.0)).rgb;
	vec3 G0 = texture(TEXTURE, tc + vec2(-2.0 * dx, dy)).rgb;
	vec3 C4 = texture(TEXTURE, tc + vec2(2.0 * dx, -dy)).rgb;
	vec3 F4 = texture(TEXTURE, tc + vec2(2.0 * dx, 0.0)).rgb;
	vec3 I4 = texture(TEXTURE, tc + vec2(2.0 * dx, dy)).rgb;

	vec4 b = y4(B, D, H, F);
	vec4 c = y4(C, A, G, I);
	vec4 e = y4(Ex_, Ex_, Ex_, Ex_);
	vec4 d = b.yzwx;
	vec4 f = b.wxyz;
	vec4 g = c.zwxy;
	vec4 h = b.zwxy;
	vec4 i = c.wxyz;

	vec4 i4 = y4(I4, C1, A0, G5);
	vec4 i5 = y4(I5, C4, A1, G0);
	vec4 h5 = y4(H5, F4, B1, D0);
	vec4 f4 = h5.yzwx;

	vec4 fx = Ao * fp.y + Bo * fp.x;
	vec4 fx_left = Ax * fp.y + Bx * fp.x;
	vec4 fx_up = Ay * fp.y + By * fp.x;

	float s = max(scale, 1.0);
	vec4 delta = vec4(1.0 / s);
	vec4 deltaL = vec4(0.5 / s, 1.0 / s, 0.5 / s, 1.0 / s);
	vec4 deltaU = deltaL.yxwz;

	vec4 ir_lv0 = neqv(e, f) * neqv(e, h);
	// köşe türü B
	vec4 ir_lv1 = ir_lv0 * clamp((neqv(f, b) * neqv(h, d)) + (eqv(e, i) * neqv(f, i4) * neqv(h, i5)) + eqv(e, g) + eqv(e, c), 0.0, 1.0);
	vec4 ir_lv2_left = neqv(e, g) * neqv(d, g);
	vec4 ir_lv2_up = neqv(e, c) * neqv(b, c);

	vec4 fx45i = smoothstep(Co + Ci - delta, Co + Ci + delta, fx);
	vec4 fx45 = smoothstep(Co - delta, Co + delta, fx);
	vec4 fx30 = smoothstep(Cx - deltaL, Cx + deltaL, fx_left);
	vec4 fx60 = smoothstep(Cy - deltaU, Cy + deltaU, fx_up);

	vec4 wd1 = wdist(e, c, g, i, h5, f4, h, f);
	vec4 wd2 = wdist(h, d, i5, f, i4, b, e, i);

	vec4 edri = vec4(lessThanEqual(wd1, wd2)) * ir_lv0;
	vec4 edr = vec4(lessThan(wd1, wd2)) * ir_lv1;
	vec4 edr_left = vec4(lessThanEqual(XBR_LV2_COEFFICIENT * df4(f, g), df4(h, c))) * ir_lv2_left * edr;
	vec4 edr_up = vec4(greaterThanEqual(df4(f, g), XBR_LV2_COEFFICIENT * df4(h, c))) * ir_lv2_up * edr;

	fx45 = edr * fx45;
	fx30 = edr_left * fx30;
	fx60 = edr_up * fx60;
	fx45i = edri * fx45i;

	vec4 px = vec4(lessThanEqual(df4(e, f), df4(e, h)));
	vec4 mx = max(max(fx30, fx60), max(fx45, fx45i)) * strength;

	vec3 res1 = Ex_;
	res1 = mix(res1, mix(H, F, px.x), mx.x);
	res1 = mix(res1, mix(B, D, px.z), mx.z);
	vec3 res2 = Ex_;
	res2 = mix(res2, mix(F, B, px.y), mx.y);
	res2 = mix(res2, mix(D, H, px.w), mx.w);
	vec3 res = mix(res1, res2, step(c_df(Ex_, res1), c_df(Ex_, res2)));
	COLOR = vec4(res, 1.0);
}
