class_name U
## Küçük yardımcı fonksiyonlar. Sahneye bağlı değildir; sunucuda da çalışır.

const TAU_ := TAU

static func rnd(a: float, b: float) -> float:
	return a + randf() * (b - a)

static func ri(a: int, b: int) -> int:
	return randi_range(a, b)

static func pick(a: Array):
	return a[randi() % a.size()]

static func hyp(dx: float, dy: float) -> float:
	return sqrt(dx * dx + dy * dy)

static func dist(a: Dictionary, b: Dictionary) -> float:
	return hyp(a.x - b.x, a.y - b.y)

static func sstep(a: float, b: float, x: float) -> float:
	var t: float = clampf((x - a) / (b - a), 0.0, 1.0)
	return t * t * (3.0 - 2.0 * t)

static func ang_diff(a: float, b: float) -> float:
	return absf(fposmod(a - b + PI, TAU) - PI)

## Dünya gürültüsü (tarayıcı sürümüyle aynı formül).
static func nz(x: float, y: float) -> float:
	return (sin(x * .0021 + sin(y * .0017) * 2.0) + sin(y * .0031 + sin(x * .0013) * 1.7) + sin((x + y) * .0047)) / 3.0

## 12345 -> "12.345"
static func fmt(n) -> String:
	var v: int = int(floor(float(n)))
	var neg := v < 0
	var s := str(absi(v))
	var out := ""
	while s.length() > 3:
		out = "." + s.substr(s.length() - 3) + out
		s = s.substr(0, s.length() - 3)
	return ("-" if neg else "") + s + out

static func xp_need(l: int) -> int:
	# 40. seviyeden sonra her seviye %8 daha uzun sürer
	return int(floor(40.0 * pow(l, 1.6) * (1.0 + maxf(0.0, l - 40) * .08)))
