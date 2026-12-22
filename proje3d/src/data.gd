class_name D
extends RefCounted
## Üç Sancak 3D: oyun verisi (sınıflar, beceriler, canavarlar, eşyalar, görevler)

const VERSION := "3D 0.1"

const RACES := [
	{"id": "bozok", "name": "Bozok", "town": "Ak Yurt", "col": "#ff9a3d", "desc": "Bozkırın atlı halkı. Dayanıklı ve onurlu.", "lord": "Ağa Bora", "dat": "Ağa Bora'ya"},
	{"id": "goblin", "name": "Goblin", "town": "Kızıl Oyuk", "col": "#6fd36a", "desc": "Kızıl kayaların kurnaz halkı. Çevik ve inatçı.", "lord": "Gob Beyi Hırlak", "dat": "Gob Beyi Hırlak'a"},
]

## Sınıflar: temel değerler ve seviye başına artış
const CLASSES := [
	{"id": "savasci", "name": "Savaşçı", "model": "Knight", "hp": 150, "mp": 50, "atk": 14, "def": 9, "range": 2.4, "aspd": 1.05, "ranged": false,
		"hp_lv": 24, "mp_lv": 5, "atk_lv": 2.6, "def_lv": 1.7, "anims": ["1H_Melee_Attack_Chop", "1H_Melee_Attack_Slice_Diagonal", "1H_Melee_Attack_Slice_Horizontal"], "hit_t": .42,
		"desc": "Kılıç ve kalkanla önde döğüşür; darbeye en dayanıklı sınıf.", "art": "akinci"},
	{"id": "okcu", "name": "Okçu", "model": "Rogue", "hp": 110, "mp": 70, "atk": 13, "def": 5, "range": 13.0, "aspd": .95, "ranged": true,
		"hp_lv": 17, "mp_lv": 7, "atk_lv": 2.8, "def_lv": 1.0, "anims": ["2H_Ranged_Shoot"], "hit_t": .32,
		"desc": "Uzaktan arbaletle vurur; hızlı ve çevik.", "art": "yayci"},
	{"id": "buyucu", "name": "Büyücü", "model": "Mage", "hp": 100, "mp": 115, "atk": 15, "def": 4, "range": 12.0, "aspd": .85, "ranged": true,
		"hp_lv": 15, "mp_lv": 11, "atk_lv": 3.0, "def_lv": .8, "anims": ["Spellcast_Shoot"], "hit_t": .38,
		"desc": "Ateş, buz ve şimşekle alan hasarı verir; mana ister.", "art": "simya"},
]

## Beceriler: her sınıfa 4. "lv" açılma seviyesi; beceri puanıyla 5'e kadar güçlenir
const SKILLS := {
	"savasci": [
		{"id": "firtina", "name": "Kılıç Fırtınası", "lv": 1, "cd": 8.0, "mp": 14, "anim": "2H_Melee_Attack_Spin", "kind": "aoe_self", "r": 3.4, "mult": 1.6, "desc": "Dönerek çevrendeki tüm düşmanlara vurur."},
		{"id": "kalkan", "name": "Kalkan Darbesi", "lv": 2, "cd": 10.0, "mp": 10, "anim": "1H_Melee_Attack_Chop", "kind": "single", "mult": 1.3, "stun": 1.8, "desc": "Hedefe kalkanla vurur ve sersemletir."},
		{"id": "hucum", "name": "Hücum", "lv": 4, "cd": 11.0, "mp": 12, "anim": "Dodge_Forward", "kind": "dash", "mult": 1.5, "range": 10.0, "desc": "Hedefe atılır, çarptığı anda vurur."},
		{"id": "nara", "name": "Savaş Narası", "lv": 6, "cd": 24.0, "mp": 16, "anim": "Cheer", "kind": "buff", "val": .3, "dur": 8.0, "desc": "8 saniye saldırı gücün artar."},
	],
	"okcu": [
		{"id": "coklu", "name": "Çoklu Atış", "lv": 1, "cd": 7.0, "mp": 12, "anim": "2H_Ranged_Shoot", "kind": "cone", "n": 5, "mult": .85, "desc": "Önündeki yelpazeye 5 ok birden atar."},
		{"id": "keskin", "name": "Keskin Atış", "lv": 2, "cd": 9.0, "mp": 14, "anim": "2H_Ranged_Shoot", "kind": "single", "mult": 2.6, "desc": "Tek hedefe çok güçlü bir ok."},
		{"id": "sicra", "name": "Geri Sıçra", "lv": 4, "cd": 10.0, "mp": 8, "anim": "Dodge_Backward", "kind": "leap_back", "r": 4.0, "slow": .5, "dur": 3.0, "desc": "Geri sıçrar, yakındakileri yavaşlatır."},
		{"id": "yagmur", "name": "Ok Yağmuru", "lv": 6, "cd": 18.0, "mp": 20, "anim": "Spellcast_Raise", "kind": "rain", "r": 4.2, "mult": .65, "ticks": 5, "desc": "Hedefin çevresine 5 dalga ok yağdırır."},
	],
	"buyucu": [
		{"id": "ates", "name": "Ateş Topu", "lv": 1, "cd": 5.0, "mp": 14, "anim": "Spellcast_Shoot", "kind": "proj_aoe", "r": 2.6, "mult": 1.9, "desc": "Çarptığı yerde patlayan ateş topu."},
		{"id": "buz", "name": "Buz Halkası", "lv": 2, "cd": 10.0, "mp": 16, "anim": "Spellcast_Long", "kind": "aoe_self", "r": 4.2, "mult": 1.0, "slow": .5, "dur": 3.0, "desc": "Çevreni dondurur: hasar ve yavaşlatma."},
		{"id": "simsek", "name": "Şimşek", "lv": 4, "cd": 8.0, "mp": 15, "anim": "Spellcast_Shoot", "kind": "chain", "n": 3, "mult": 1.5, "desc": "Hedeften hedefe sıçrayan şimşek (3 hedef)."},
		{"id": "sifa", "name": "Şifa Kalkanı", "lv": 6, "cd": 20.0, "mp": 20, "anim": "Spellcast_Raise", "kind": "heal", "val": .35, "desc": "Canının %35'ini doldurur, kısa süre hasarı azaltır."},
	],
}
const SKILL_MAX := 5

## Canavarlar (temel değerler, seviyeyle büyür)
const MOBS := {
	"kurt": {"name": "Boz Kurt", "model": "Wolf", "sc": .46, "hp": 60, "atk": 7, "def": 2, "spd": 4.4, "range": 1.7, "acd": 1.5, "xp": 20, "gold": [3, 8], "aggro": 9.0, "r": .7, "drop": "post"},
	"cakal": {"name": "Çakal", "model": "Fox", "sc": .46, "hp": 42, "atk": 6, "def": 1, "spd": 5.0, "range": 1.5, "acd": 1.2, "xp": 14, "gold": [2, 6], "aggro": 7.5, "r": .6, "drop": "kuyruk"},
	"akboru": {"name": "Ak Börü", "model": "Wolf", "sc": .9, "hp": 620, "atk": 21, "def": 7, "spd": 4.8, "range": 2.8, "acd": 1.7, "xp": 300, "gold": [90, 150], "aggro": 13.0, "r": 1.3, "boss": true, "tint": Color(1.8, 1.8, 1.9)},
	"geyik": {"name": "Geyik", "model": "Stag", "sc": .55, "hp": 35, "atk": 0, "def": 1, "spd": 5.5, "range": 0.0, "acd": 9.0, "xp": 6, "gold": [1, 3], "aggro": 0.0, "r": .8, "passive": true},
}

## Ganimet malzemeleri (görev için)
const MATS := {"post": {"n": "Kurt Postu", "c": "#c8b597"}, "kuyruk": {"n": "Çakal Kuyruğu", "c": "#d08a4a"}}

## Köylü sohbetleri (ırka göre)
const CHAT := [
	["Güney yolu Tarafsız düzlüğe iner. Kurtlar geceleri çite kadar sokuluyor, gözünü dört aç.", "Kapı sana açık. Can iksirin yoksa Aktar Selvi'ye uğramadan çıkma.", "Üç koyunum gitti bu ay. Boz Kurtlar değil sade, başlarında ak bir kurt var diyorlar.", "Ateşin başında oturan çabuk dinlenir. Köyde canın hızla dolar, unutma.", "Vurup beklersen kurt seni ısırır. Vur, yuvarlan, yine vur. Kaçış bunun için var."],
	["Kuzeyde Bozoklar oturur. Biz onlara karışmayız, onlar bize karışırsa taş yerler.", "Taş duvarı ben ördüm. Yani çoğunu. Yani baktım.", "Kazanda çakal çorbası var. Kuyruğunu getiren iki kepçe alır.", "Asam bir kere parladı, kaşlarım gitti. Ustam ilerleme var dedi.", "Uzaktan vur, yaklaşınca kaç. Goblin böyle yaşlanır."],
]

const SLOTS := [{"k": "silah", "n": "Silah"}, {"k": "zirh", "n": "Zırh"}, {"k": "kask", "n": "Kask"}, {"k": "cizme", "n": "Çizme"}, {"k": "kolye", "n": "Kolye"}]
const RAR := [
	{"n": "Sıradan", "c": "#c2c2c2", "m": 1.0},
	{"n": "İyi", "c": "#62e06a", "m": 1.25},
	{"n": "Nadir", "c": "#55b0ff", "m": 1.55},
	{"n": "Destansı", "c": "#c07bff", "m": 1.9},
	{"n": "Efsane", "c": "#ffa53a", "m": 2.4},
]
const WNAMES := {"savasci": ["Kılıç", "Pala", "Akıncı Kılıcı"], "okcu": ["Arbalet", "Avcı Arbaleti", "Kartal Arbaleti"], "buyucu": ["Asa", "Kâhin Asası", "Ateş Asası"]}
const ANAMES := {"zirh": ["Deri Zırh", "Pullu Zırh", "Kaftan"], "kask": ["Börk", "Tolga", "Miğfer"], "cizme": ["Çarık", "Çizme", "Akıncı Çizmesi"], "kolye": ["Nazar Boncuğu", "Kurt Dişi Kolye", "Ay Kolye"]}

const BAG := 30
const POT_PRICE := 12
const START_POT := 5

## Görev zinciri (köyün beyi verir)
const QUESTS := [
	{"t": "Köyün dışındaki Boz Kurtlardan 5 tanesini avla", "k": "kill", "m": "kurt", "n": 5, "g": 60, "xp": 120, "item": 1, "say": "Kurtlar sürülerimize diş geçiriyor. Köyün dışında beşini avla, gör bakalım elin ne kadar çabuk."},
	{"t": "Çakallardan 6 Çakal Kuyruğu getir", "k": "mat", "m": "kuyruk", "n": 6, "g": 90, "xp": 200, "item": 1, "say": "Çakallar ambarı yağmalıyor. Kuyruklarını getir ki herkes görsün."},
	{"t": "Kurt İni'nde 8 kurt avla (Lv.3 ve üstü)", "k": "kill", "m": "kurt", "n": 8, "minlv": 3, "g": 140, "xp": 380, "item": 2, "say": "Asıl sürü inde. Oradaki iri kurtlardan sekizini avla."},
	{"t": "Ak Börü'yü yen", "k": "kill", "m": "akboru", "n": 1, "g": 300, "xp": 700, "item": 3, "say": "Sürünün başı Ak Börü. Onu yenersen bu ovalar yine bizim olur."},
	{"t": "Köyün beyine dön", "k": "talk", "n": 1, "g": 0, "xp": 0, "item": 0, "say": "Ak Börü düştü! Adın ovalarda dolaşıyor. Bu deneme yolculuğunun sonu; dünya büyüyecek."},
]

## Seviye için gereken tecrübe
static func xp_need(lv: int) -> int:
	return int(round(90.0 * pow(float(lv), 1.55))) + 30

static func cls(i: int) -> Dictionary:
	return CLASSES[clampi(i, 0, CLASSES.size() - 1)]

static func skills_of(ci: int) -> Array:
	return SKILLS[cls(ci).id]

## Becerinin seviyeye göre gücü
static func sk_mult(sk: Dictionary, lv: int) -> float:
	return float(sk.get("mult", 1.0)) * (1.0 + .22 * (lv - 1))

static func sk_cd(sk: Dictionary, lv: int) -> float:
	return maxf(1.5, float(sk.cd) * (1.0 - .06 * (lv - 1)))

static func rar_col(r: int) -> Color:
	return Color(RAR[clampi(r, 0, RAR.size() - 1)].c)

static func slot_name(k: String) -> String:
	for s in SLOTS:
		if s.k == k:
			return s.n
	return k
