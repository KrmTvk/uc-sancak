class_name DB
## Oyunun bütün sabit verileri. Sunucu ve istemci aynı tabloyu kullanır.

const W := 7800.0
## Dünya ölçeği (7.4: harita 1,5 kat büyüdü; bölge mesafeleri buna göre)
const WS := 1.5
const CX := W / 2.0
const CY := W / 2.0
const TOWN_R := 720.0
const BAG := 24
const HORSE := 2500
const MAX_LV := 60

const BANNERS := [
	{"name": "Kor Sancağı", "col": "#ff7a3d", "dark": "#8a3210", "bonus": "+%10 saldırı", "atk": 1.1, "def": 1.0, "spd": 1.0},
	{"name": "Ayaz Sancağı", "col": "#46c8e8", "dark": "#145a6e", "bonus": "+%12 can", "atk": 1.0, "def": 1.12, "spd": 1.0},
	{"name": "Yel Sancağı", "col": "#b892ff", "dark": "#4d2f8a", "bonus": "+%10 hız", "atk": 1.0, "def": 1.0, "spd": 1.1},
]

## Irklar: her ırkın ayrı köyü var; ongun taşları için birbirleriyle savaşırlar.
const RACES := [
	{"id": "bozok", "name": "Bozok", "town": "Ak Yurt", "col": "#f0c850", "desc": "Kurt soylu bozkır boyu", "pl": "Bozoklar",
		"lore": "Atalarını bir boz dişi kurdun yolu dağ geçitlerinden çıkarmış. Bozoklar obalarını Ak Yurt'ta kurdu; at, yay ve töre onlar için kutsaldır. Mühür taşları çatladığından beri bozkıra gölge düştü; Bozok alpleri ongun taşlarını korumak için yeniden sancak açtı.",
		"sk": "b"},
	{"id": "goblin", "name": "Goblin", "town": "Kızıl Oyuk", "col": "#6fd36a", "desc": "Kurnaz bataklık halkı", "pl": "Goblinler",
		"lore": "Bataklığın sisinde doğdular; küçük ama inatçı, kurnaz ve hiç durmayan bir halk. Kızıl Oyuk'u kızıl kayaların oyuğunda sazdan ve taştan kendi elleriyle ördüler. Bozoklar onlara bataklık cini der, onlar da bozkırlılara kibirli uzun bacaklılar. Ongun taşları kimin elindeyse bataklığın bereketi de onundur.",
		"sk": "g"},
]
## 8.0 Dünya düzeni: Bozok başkenti Ak Yurt kuzeyde, Goblin başkenti Kızıl Oyuk güneyde; iki ırk birbirinden
## uzak. Ortada Kanlı Geçit cephesi: tam merkezde Tarafsız Han, batısında Savaş Meydanı, doğusunda cephe ongunları.
const AX := W / 2.0
const AY := 1300.0
const OX := W / 2.0
const OY := W - 1300.0
const OBA_R := 420.0
const HAN_R := 320.0
## Dünya sürümü: değişince eski kayıtlardaki oyuncu kendi köyünde başlar
const WORLD_V := 2
## Ongun başına XP ve altın artışı
const ONGUN_B := .04

const CLASSES := [
	{"id": "akinci", "name": "Savaşçı", "poss": "Savaşçısı", "desc": "Yakın dövüş", "hp": 150, "hpL": 22, "mp": 50, "mpL": 4, "atk": 18, "atkL": 3.2, "range": 78, "cd": .42, "speed": 165,
		"sk": [{"n": "Hücum", "mp": 10, "cd": 4.0, "lv": 1}, {"n": "Kasırga", "mp": 22, "cd": 7.0, "lv": 3}, {"n": "Demir Deri", "mp": 30, "cd": 18.0, "lv": 6}]},
	{"id": "yayci", "name": "Okçu", "poss": "Okçusu", "desc": "Uzak menzil", "hp": 105, "hpL": 16, "mp": 60, "mpL": 5, "atk": 16, "atkL": 2.9, "range": 340, "cd": .5, "speed": 172,
		"sk": [{"n": "Üçlü Ok", "mp": 10, "cd": 3.0, "lv": 1}, {"n": "Ok Yağmuru", "mp": 24, "cd": 8.0, "lv": 3}, {"n": "Rüzgâr Adımı", "mp": 28, "cd": 16.0, "lv": 6}]},
	{"id": "simya", "name": "Büyücü", "poss": "Büyücüsü", "desc": "Asa ve büyü", "hp": 95, "hpL": 15, "mp": 90, "mpL": 8, "atk": 17, "atkL": 3.1, "range": 260, "cd": .6, "speed": 160,
		"sk": [{"n": "Ateş Topu", "mp": 12, "cd": 3.5, "lv": 1}, {"n": "Buz Çemberi", "mp": 24, "cd": 9.0, "lv": 3}, {"n": "Şifa Işığı", "mp": 30, "cd": 15.0, "lv": 6}]},
]

const SKD := {
	"akinci": ["İleri atılır, yolundakilere vurur", "Kılıçla döner, etrafı savurur", "Hasarı yarıya indirir, can yeniler"],
	"yayci": ["Üç delici ok fırlatır", "Seçilen alana ok yağdırır", "Hız, saldırı hızı ve kritik verir"],
	"simya": ["Patlayan ateş topu atar", "Etrafı dondurup yavaşlatır", "Zamanla can yenileyen ışık"],
}

const MOBS := {
	"kurt": {"name": "Boz Kurt", "hp": 42, "atk": 5, "spd": 140, "xp": 12, "gold": [2, 6], "r": 16, "range": 34, "acd": 1.1, "body": "#8d8f99"},
	"domuz": {"name": "Çakal", "hp": 65, "atk": 7, "spd": 120, "xp": 16, "gold": [3, 8], "r": 19, "range": 36, "acd": 1.3, "body": "#6b4a35"},
	"haydut": {"name": "Dağ Haydudu", "hp": 90, "atk": 11, "spd": 135, "xp": 24, "gold": [6, 14], "r": 17, "range": 38, "acd": 1.2, "body": "#9b2f2f"},
	"golem": {"name": "İskelet Savaşçı", "hp": 160, "atk": 15, "spd": 85, "xp": 34, "gold": [8, 16], "r": 22, "range": 44, "acd": 1.7, "body": "#7d7a86"},
	"golge": {"name": "Gölge İskelet", "hp": 120, "atk": 18, "spd": 155, "xp": 40, "gold": [10, 20], "r": 17, "range": 36, "acd": 1.0, "body": "#2b2140"},
	"ayi": {"name": "Kemik Dev", "hp": 260, "atk": 24, "spd": 110, "xp": 60, "gold": [14, 30], "r": 26, "range": 46, "acd": 1.6, "body": "#3a2a22"},
	"kertenkele": {"name": "Kül Uşağı", "hp": 230, "atk": 22, "spd": 162, "xp": 70, "gold": [18, 34], "r": 18, "range": 34, "acd": .9, "body": "#b8401f"},
	"kordev": {"name": "Kor Muhafızı", "hp": 520, "atk": 34, "spd": 80, "xp": 110, "gold": [26, 50], "r": 30, "range": 54, "acd": 1.9, "body": "#3a2c2e"},
	"cadi": {"name": "Kül Cadısı", "hp": 260, "atk": 26, "spd": 120, "xp": 90, "gold": [22, 40], "r": 16, "range": 36, "acd": 1.6, "body": "#4a3550", "ranged": true},
	"asker": {"name": "Asker", "hp": 150, "atk": 14, "spd": 165, "xp": 50, "gold": [20, 40], "r": 17, "range": 40, "acd": 1.0, "body": "#555555"},
	"akboru": {"name": "Ak Börü", "hp": 900, "atk": 12, "spd": 165, "xp": 150, "gold": [120, 200], "r": 34, "range": 52, "acd": 1.2, "body": "#e9edf2"},
	"karabas": {"name": "Karabaş", "hp": 1800, "atk": 18, "spd": 140, "xp": 280, "gold": [250, 400], "r": 26, "range": 56, "acd": 1.3, "body": "#2a2228"},
	"golgekam": {"name": "Gölge Kam", "hp": 2600, "atk": 24, "spd": 130, "xp": 400, "gold": [400, 650], "r": 26, "range": 46, "acd": 1.2, "body": "#1e1530"},
	"kuleb": {"name": "Kule Efendisi", "hp": 2600, "atk": 22, "spd": 115, "xp": 450, "gold": [500, 800], "r": 34, "range": 62, "acd": 1.3, "body": "#3a2c4a"},
	"ejder": {"name": "Kül Ejderi", "hp": 3000, "atk": 30, "spd": 120, "xp": 500, "gold": [600, 900], "r": 58, "range": 90, "acd": 1.4, "body": "#4a2c2c"},
	"karakurt": {"name": "Kara Kurt", "hp": 200, "atk": 26, "spd": 168, "xp": 95, "gold": [24, 44], "r": 17, "range": 36, "acd": .9, "body": "#2a3448"},
	"ayazdev": {"name": "Ayaz Devi", "hp": 420, "atk": 34, "spd": 95, "xp": 130, "gold": [30, 56], "r": 28, "range": 50, "acd": 1.7, "body": "#9fc8e8"},
	"ayazkam": {"name": "Ayaz Kamı", "hp": 280, "atk": 30, "spd": 120, "xp": 115, "gold": [28, 50], "r": 16, "range": 36, "acd": 1.6, "body": "#5a7aa0", "ranged": true},
	"buzgolem": {"name": "Buz Muhafızı", "hp": 520, "atk": 36, "spd": 80, "xp": 140, "gold": [32, 60], "r": 24, "range": 46, "acd": 1.8, "body": "#bfe6ff"},
	"yelbegen": {"name": "Yelbegen", "hp": 4200, "atk": 40, "spd": 125, "xp": 800, "gold": [900, 1400], "r": 40, "range": 70, "acd": 1.4, "body": "#7da0c8"},
	"tepegoz": {"name": "Tepegöz", "hp": 5200, "atk": 46, "spd": 115, "xp": 1000, "gold": [1200, 1800], "r": 44, "range": 80, "acd": 1.5, "body": "#8a4a3a"},
	# 8.1: bozkır ve Kor Vadisi örümcekleri, Kanlı Geçit'in Savaş Orkları
	"orumcek": {"name": "Bozkır Örümceği", "hp": 78, "atk": 10, "spd": 150, "xp": 22, "gold": [5, 12], "r": 18, "range": 34, "acd": 1.0, "body": "#c9a23a"},
	"kordul": {"name": "Kor Dulu", "hp": 240, "atk": 25, "spd": 158, "xp": 82, "gold": [20, 38], "r": 20, "range": 36, "acd": .9, "body": "#b8301f"},
	"ork": {"name": "Savaş Orku", "hp": 300, "atk": 24, "spd": 140, "xp": 78, "gold": [22, 42], "r": 20, "range": 48, "acd": 1.4, "body": "#4a6a2a"},
}

const TIER_MOBS := [["kurt", "domuz"], ["haydut", "golem", "kurt", "orumcek"], ["golge", "ayi", "golem"], ["kertenkele", "kordev", "cadi", "kordul"], ["karakurt", "ayazdev", "ayazkam", "buzgolem"]]
const TIER_LV := [[1, 4], [5, 11], [12, 22], [22, 34], [34, 56]]
const TIER_NAMES := ["Yeşil Ovalar", "Kurak Bozkır", "Kül Toprakları", "Kor Vadisi", "Ayaz Ufku"]
const TIER_COL := ["#a8e88a", "#ecd488", "#cdb0ff", "#ff8a4a", "#9fd8ff"]
const BOSS_T := ["akboru", "karabas", "golgekam", "ejder", "yelbegen"]
const BOSS_LV := [6, 13, 23, 36, 50]
## Dünya boss'u türü: oyuncunun seviyesine göre (her 9 seviyede bir sonraki)
const WB_T := ["akboru", "karabas", "golgekam", "ejder", "yelbegen", "tepegoz"]
## Yeni boss'lar eski boss'ların saldırı düzenini kullanır
const BOSS_AI := {"yelbegen": "karabas", "tepegoz": "ejder"}

# ---------- eşyalar ----------
const RAR := [
	{"n": "Normal", "c": "#d6d2dc", "m": 1.0, "b": 0, "v": 1},
	{"n": "Nadir", "c": "#4fa3ff", "m": 2.2, "b": 1, "v": 4},
	{"n": "Destansı", "c": "#c07bff", "m": 4.5, "b": 2, "v": 14},
	{"n": "Efsanevi", "c": "#ff9a3d", "m": 10.0, "b": 3, "v": 60},
]
const SLOTS := [{"k": "sil", "n": "Silah"}, {"k": "zir", "n": "Zırh"}, {"k": "kas", "n": "Kask"}, {"k": "tak", "n": "Kolye"},
	{"k": "eld", "n": "Eldiven"}, {"k": "ciz", "n": "Çizme"}, {"k": "yuz", "n": "Yüzük"}, {"k": "kup", "n": "Küpe"}]
## Takım parçası olabilen yuvalar
const SET_SLOTS := ["sil", "zir", "kas", "tak"]
const BON := {
	"atk": ["saldırı", 3, 10], "hp": ["can", 4, 12], "crit": ["kritik", 2, 7], "aspd": ["saldırı hızı", 3, 10],
	"spd": ["hareket hızı", 3, 8], "ls": ["can çalma", 1, 4], "mp": ["mana", 5, 15], "xp": ["XP", 5, 15], "gold": ["altın", 10, 30],
}
const INAME := {
	"sil": [["Kılıç", "Pala", "Yatağan"], ["Yay", "Kısa Yay", "Bozkır Yayı"], ["Asa", "Kristal Asa", "Simya Kemeri"]],
	"zir": ["Deri Zırh", "Pullu Zırh", "Zincir Zırh", "Kaftan"],
	"kas": ["Börk", "Miğfer", "Tolga", "Başlık"],
	"tak": ["Muska", "Yüzük", "Kolye", "Tılsım"],
	"eld": ["Deri Eldiven", "Zincir Eldiven", "Okçu Eldiveni", "Kaplan Pençesi"],
	"ciz": ["Çarık", "Deri Çizme", "Süvari Çizmesi", "Kurt Postu Çizme"],
	"yuz": ["Demir Halka", "Mühür Yüzük", "Taşlı Yüzük", "Ay Yüzüğü"],
	"kup": ["Halka Küpe", "Altın Küpe", "Ay Küpe", "Damla Küpe"],
}
const IPRE := [[""], ["Sağlam", "Keskin", "Parlak"], ["Kadim", "Ayaz", "Kor"], ["Ejder", "Yıldız", "Mühür"]]

## Silahlar ırka ve sınıfa göre: [görünüm, ad]. Sıra nadirliğe göre yükselir.
## Anahtar: sınıf * 2 + ırk (0 Bozok, 1 Goblin)
const WPN := [
	[["kilic", "Demir Kılıç"], ["pala", "Bozkır Palası"], ["yatagan", "Ay Yatağanı"], ["uzunkilic", "Alp Kılıcı"], ["altinkilic", "Hakan Kılıcı"], ["aykilic", "Gök Kılıç"]],
	[["gurz", "Paslı Gürz"], ["balta", "Gob Baltası"], ["topuz", "Dikenli Topuz"], ["karakilic", "Kara Satır"], ["uzunkilic", "Bataklık Kılıcı"], ["atesilic", "Ateş Kılıcı"]],
	[["agacyay", "Ağaç Yay"], ["bozkiryay", "Bozkır Yayı"], ["tunclyay", "Tunç Yay"], ["kizilyay", "Kızıl Yay"], ["gumusyay", "Ak Yay"], ["altinyay", "Kağan Yayı"]],
	[["bakiryay", "Gob Yayı"], ["agacyay", "Sazlık Yayı"], ["karayay", "Kara Yay"], ["kizilyay", "Kan Yayı"], ["gumusyay", "Sis Yayı"], ["altinyay", "Altın Gob Yayı"]],
	[["asa", "Kayın Asa"], ["budakasa", "Budaklı Asa"], ["halkaasa", "Halkalı Asa"], ["elmasasa", "Elmas Asa"], ["buzkristal", "Ayaz Kristali"], ["guneskristal", "Gün Kristali"]],
	[["karaasa", "Kara Asa"], ["yilanasa", "Yılan Asa"], ["halkaasa", "Bataklık Asası"], ["zehirkristal", "Zehir Kristali"], ["morkristal", "Mor Kristal"], ["ateskristal", "Ateş Kristali"]],
]
## Takımlar: aynı takımdan eşya giydikçe ek güç gelir (2, 3 ve 4 parça).
## Destansı ve Efsanevi eşyalar takım parçası olarak düşebilir; Arena mağazasında da satılır.
const SETS := {
	"kurt": {"n": "Bozkurt Takımı", "w": "Bozkurt", "race": 0, "c": "#f0c850", "b": [[2, {"hpP": 8}], [3, {"atkP": 10}], [4, {"crit": 5}]]},
	"gok": {"n": "Gök Takımı", "w": "Gök", "race": 0, "c": "#7dd3ff", "b": [[2, {"mp": 12}], [3, {"skp": 12}], [4, {"aspd": 10}]]},
	"batak": {"n": "Bataklık Takımı", "w": "Bataklık", "race": 1, "c": "#6fd36a", "b": [[2, {"hpP": 8}], [3, {"atkP": 10}], [4, {"ls": 3}]]},
	"golge": {"n": "Gölge Takımı", "w": "Gölge", "race": 1, "c": "#b48cff", "b": [[2, {"spd": 6}], [3, {"aspd": 10}], [4, {"crit": 5}]]},
}
const BON_N := {"defP": "zırh", "luck": "nadir eşya bulma", "enh": "basma şansı", "hpP": "can", "atkP": "saldırı", "crit": "kritik", "mp": "mana", "skp": "beceri gücü", "aspd": "saldırı hızı", "ls": "can çalma", "spd": "hareket hızı", "gold": "altın", "xp": "XP"}

## Unvanlar: [ad, nasıl alınır, ölçüt, eşik, bonus]. Takılı unvanın bonusu işler ve adının üstünde görünür.
const UNVAN := [
	["Avcı", "100 canavar yen", "kills", 100, {"atkP": 2}],
	["Kasap", "1.000 canavar yen", "kills", 1000, {"atkP": 5}],
	["Taş Kıran", "20 mühür taşı kır", "stones", 20, {"gold": 5}],
	["Boss Avcısı", "5 boss yen", "bosses", 5, {"crit": 2}],
	["Dünya Kurtarıcı", "3 dünya boss'u yen", "wbk", 3, {"hpP": 5}],
	["Ongun Fatihi", "10 ongun taşı al", "ogc", 10, {"xp": 5}],
	["Tüccar", "Pazarda 20 eşya sat", "msold", 20, {"gold": 8}],
	["Pet Dostu", "6 pet edin", "npets", 6, {"spd": 4}],
	["Usta Basıcı", "Bir eşyayı +9 yap", "maxp", 9, {"atkP": 4}],
	["Arena Yiğidi", "Arenada ilk 10'a gir", "arena10", 1, {"hpP": 4}],
	["Arena Şampiyonu", "Arenada 1. sıraya çık", "arena1", 1, {"atkP": 6, "hpP": 6}],
	["Ejderavcı", "Ana hikâyeyi bitir", "mq", 1, {"atkP": 5, "hpP": 5}],
]

## Arena: yapay zekâ rakiplerle sıralama. Günde 5 hak; yukarıdaki 5 rakipten birine meydan okunur.
const ARENA_N := 30
const ARENA_TICKETS := 5
const ARENA_TIME := 90.0
static var ARENA_HP := 5.0
static var ARENA_ATK := 2.0
const ARENA_NAMES := ["Turgut", "Aybars", "Kınık", "Sungur", "Tomris", "Ayaz", "Çağrı", "Gökçe", "Bilge", "Erdem", "Tolunay", "Ilgaz",
	"Kaya", "Oğuz", "Yağmur", "Alpaslan", "Bengü", "Börte", "Kutlu", "Atilla", "Sarp", "Umay", "Kürşat", "Yaşar", "Türkan", "Doruk",
	"Gubiş", "Zırzır", "Hırlık", "Çıtçıt", "Kıtır", "Fısfıs", "Gırgır", "Zıpır", "Pıtpıt", "Hıhı"]
## Arena mağazası (arena puanıyla): [ad, puan, tür]
const ARENA_SHOP := [["Koruma Muskası", 60, "musk"], ["Destansı takım parçası", 150, "set2"], ["Efsanevi takım parçası", 500, "set3"], ["10 Pet Yemi", 40, "yem"]]

## Yapay zekâ oyuncular: köyde dolaşır, avlanır, dünya boss'una koşar, sohbet eder.
const BOT_N := 14
const BOT_NAMES := ["Kayra", "Börteçine", "Alpagu", "Tuğrul", "Akbike", "Ertuğ", "Gökalp", "Selcan", "Bamsı", "Kanturalı", "Banuçiçek", "Yiğitalp",
	"Oğulcan", "Kızılalp", "Aksungur", "Çolpan", "Burla", "Dirse", "Kazan", "Beyrek",
	"Gobzor", "Hırtlak", "Zırtapoz", "Cıvık", "Kıpırtı", "Fırfır", "Şapşik", "Gıdık", "Tırtıl", "Zıbık", "Mırmır", "Pıtırcık"]
const BOT_CLANS := [["Gökbörü", "Ak Kurtlar", "Bozkır Alpleri"], ["Yeşil Diş", "Batak Kardeşliği", "Gece Gulyabanileri"]]
const BOT_TALK := {
	"g": ["Selam millet!", "Kurt Sırtı ongununa gelen var mı?", "Efsanevi yay düşürdüm, çok mutluyum :)", "Pazarda iyi kalkan var, bakın.",
		"Demircide +7'de iki eşya yaktım, muskasız basmayın.", "Oto av açıp çay demliyorum.", "Mühür taşı nerede çıktı, gören?",
		"Arenada ilk 10'a girdim!", "Pet yemi nereden alınıyor?", "Aktar'da yem var, 40 altın.", "Gece canavarlar çok azıyor dikkat.",
		"Kül Toprakları'nda XP çok iyi.", "Takım parçası arıyorum, Gök takımı.", "Kim boss'a gidiyor?", "Kulede 3. kat zor be."],
	"r": ["Ongunları geri alalım!", "Kanlı Geçit'te düşman askerleri var.", "Irkımız için toplanalım.", "Düşman ongunu aldı, gidelim!", "Köyde buluşalım."],
	"k": ["Klan baskını akşam!", "Klandaşlar selam.", "Biri kuleye gelsin.", "Bugün arenada 5 hakkımı da kullandım.", "Klana yeni gelen hoş geldin!"],
	"boss": ["Dünya boss'u geliyor, toplanın!", "Boss'a koşuyorum!", "Taç işaretine gidin!", "Boss düştü mü?"],
}
## Oyuncunun yazdığına yapay zekâ cevapları: [anahtar sözcükler, cevaplar]
const BOT_REPLY := [
	[["selam", "merhaba", "sa", "slm", "hey"], ["Aleyküm selam!", "Selam kardeş!", "Hoş geldin :)", "Selam, iyi avlar!"]],
	[["boss"], ["Ben de geliyorum!", "Haritada taç işaretine bak.", "Boss'ta görüşürüz!"]],
	[["pazar", "sat", "al"], ["Pazarcıya bak, Oyuncu Pazarı sekmesi.", "Ne satıyorsun?", "Fiyatı söyle."]],
	[["klan", "lonca"], ["Bizim klana gel, Menü > Klan.", "Klanımız güçlü, katıl!"]],
	[["yardım", "nasıl", "?"], ["Oto Av'ı aç, gerisi kolay.", "Görev kutusuna dokun, kendisi yapar.", "Bilmiyorum ama Aktar'a sor."]],
	[["arena"], ["Arenada üst sıralar çok güçlü.", "Arena puanıyla takım parçası al."]],
]

## Günlük giriş takvimi: art arda gelinen her gün ödül büyür; 7. günden sonra başa döner.
## g altın (seviyeyle artar), hp/mp iksir, yem, musk Koruma Muskası, sh mühür parçası,
## it eşya nadirliği, pet pet nadirliği
const LOGIN_R := [{"g": 300}, {"hp": 5, "mp": 5}, {"g": 700, "yem": 5}, {"musk": 1}, {"g": 1500, "sh": 2}, {"it": 1, "g": 1000}, {"pet": 1, "g": 3000, "sh": 3}]
## Çevrimdışı kazanç en fazla bu kadar saat birikir.
const OFF_MAX_H := 8.0
## Dünya boss'u: ilk doğuş ve sonraki aralık (saniye), uyarı süresi, kalma süresi
const WB_FIRST := 240.0
const WB_EVERY := 900.0
const WB_WARN := 60.0
const WB_LIFE := 420.0
const WB_MIN_LV := 4

## Köylülerin sözleri: yanlarına gelince ya da ara ara kendi kendilerine söylerler.
const TALK := {
	"demirci": ["Kılıcını bas, gücü katlansın!", "Nadir eşya yanabilir, muskanı unutma.", "Örs soğumadan gel, yiğit!", "+7'den sonrası yürek ister."],
	"aktar": ["Kırmızı iksir can, mavi iksir mana!", "Petin acıktıysa yem bende.", "Taze otlar, taze iksirler!", "Yola iksirsiz çıkma."],
	"pazar": ["Pet arayan var mı? Efsanevisi de var!", "Tezgâhını kur, malını sat!", "Ucuza alır, pahalıya satarım.", "Bugün mallar pek güzel."],
	"aga": ["Ongunları geri alacağız!", "Yanıma asker al, yolun açık olsun.", "Düşman kapıda, gözünü dört aç.", "Irkımızın onuru senin elinde."],
	"arena": ["Arenada sıranı yükselt, şan kazan!", "Bugünkü haklarını kullandın mı?", "Şampiyonun unvanı herkesin dilinde.", "Arena puanıyla takım parçası al."],
	"kule": ["Kulede her kat daha zorlu.", "Mühür Kulesi'ne hazır mısın?", "Kapı yalnız yiğitlere açılır."],
	"amb": ["Bugün hava pek güzel.", "Duydun mu? Taşlar yine kıpırdıyor.", "Ormanda kurt sesleri var.", "Gece dışarı çıkma, canavarlar azar.",
		"Pazarda yeni petler varmış!", "Ongun taşları bizim olmalı.", "Kül Ejderi uyanmış diyorlar…", "Oto av açıp dinlenen avcılar var, hey gidi!"],
}

## Petler: her ırkın 10 hayvanı. [atlas, ad, bonus anahtarı, taban değer, ölçek]
## Bonuslar yüzde: spd hız, atkP saldırı, crit kritik, aspd saldırı hızı, gold altın,
## xp XP, hpP can, ls can çalma, mp mana, skp beceri gücü.
const PETS := [
	[["at", "At", "spd", 4, .72], ["kaplan", "Kaplan", "atkP", 4, .66], ["bozkurt", "Bozkurt", "crit", 2, .62], ["pars", "Pars", "aspd", 4, .6],
		["tilki", "Tilki", "gold", 8, .48], ["kartal", "Kartal", "xp", 5, 1.0], ["ayi", "Ayı", "hpP", 5, .74], ["cakal", "Çakal", "ls", 1, .55],
		["sahin", "Şahin", "mp", 6, .9], ["karpars", "Kar Parsı", "skp", 4, .6]],
	[["engerek", "Engerek", "atkP", 4, 1.0], ["kobra", "Kobra", "crit", 2, 1.1], ["mercan", "Mercan Yılanı", "aspd", 4, 1.0], ["karayilan", "Kara Yılan", "ls", 1, 1.05],
		["piton", "Piton", "hpP", 5, 1.35], ["akrep", "Akrep", "spd", 4, .9], ["karaakrep", "Kara Akrep", "skp", 4, .95], ["bokbocegi", "Bok Böceği", "gold", 8, .7],
		["yarasa", "Yarasa", "xp", 5, 1.0], ["balcik", "Balçık", "mp", 6, 1.0]],
]
const PET_BON := {"spd": "hareket hızı", "atkP": "saldırı", "crit": "kritik", "aspd": "saldırı hızı", "gold": "altın", "xp": "XP", "hpP": "can", "ls": "can çalma", "mp": "mana", "skp": "beceri gücü"}
## Pet nadirliği: Normal, Nadir, Efsanevi (renkler eşya nadirliğiyle aynı)
const PET_R := [{"n": "Normal", "c": "#d6d2dc", "m": 1.0, "price": 2500}, {"n": "Nadir", "c": "#4fa3ff", "m": 2.2, "price": 12000},
	{"n": "Efsanevi", "c": "#ff9a3d", "m": 5.0, "price": 80000}]
## Bu kadar yem yiyen pet yerdeki ganimeti kendisi toplar.
const FEED_AUTO := 10
const MAX_PETS := 6
## Oto toplama süzgeci: [anahtar, etiket]
const PICK_F := [["gold", "Altın"], ["pot", "İksir"], ["0", "Normal eşya"], ["1", "Nadir eşya"], ["2", "Destansı eşya"], ["3", "Efsanevi eşya"], ["mat", "Malzeme ve pet"]]

## Eşya basma: +1..+9; her basamakta güç artar. Nadir ve üstü başarısızlıkta yanar.
const PLUS_M := [1.0, 1.1, 1.21, 1.33, 1.47, 1.63, 1.82, 2.05, 2.32, 2.65]
const ENH_RATE := [95, 90, 82, 72, 62, 50, 40, 30, 22]
const MAX_PLUS := 9
const ILBL := {"atkF": "saldırı", "hpF": "can", "def": "savunma"}

# ---------- malzemeler ----------
const MATS := {
	"efsun": ["Efsun Taşı", "#7dffb0", 300], "kitap": ["Beceri Kitabı", "#f2c94c", 500], "musk": ["Koruma Muskası", "#ffe08a", 900], "yem": ["Pet Yemi", "#e8c890", 40],
	"harita": ["Hazine Haritası", "#f2c94c", 600], "kudret": ["Kudret İksiri", "#ff8a6b", 400], "kalkan": ["Kalkan İksiri", "#8ab8ff", 400],
	"kr_k": ["Kızıl Kristal", "#ff6b6b", 120], "kr_m": ["Mavi Kristal", "#58a6ff", 120], "kr_y": ["Yeşil Kristal", "#7dffb0", 120], "kr_p": ["Mor Kristal", "#c07bff", 120],
	"demir": ["Demir Cevheri", "#9aa3ad", 20], "gumus": ["Gümüş Cevheri", "#d0d6de", 50], "altin": ["Altın Cevheri", "#f2c94c", 120],
	"f_sazan": ["Sazan", "#c9b48a", 15], "f_alabalik": ["Alabalık", "#e08a8a", 35], "f_yayin": ["Yayın Balığı", "#8a9a7a", 80], "f_altin": ["Altın Sazan", "#ffd34d", 350],
	# 8.1 canavar malzemeleri: avda düşer, Görev Panosu'na getirilir ya da pazarda satılır
	"m_kurt": ["Kurt Postu", "#c8b597", 8], "m_cakal": ["Çakal Kuyruğu", "#c08a58", 10], "m_haydut": ["Haydut Mührü", "#d07a5a", 16],
	"m_ipek": ["Örümcek İpeği", "#f0ece0", 18], "m_kemik": ["Eski Kemik", "#e6dfcf", 20], "m_golge": ["Gölge Tozu", "#a58ae0", 26],
	"m_dev": ["Dev Kemiği", "#dccfb0", 34], "m_ork": ["Ork Dişi", "#e8e0b0", 45], "m_kul": ["Kül Pulu", "#ff8a5a", 40],
	"m_zehir": ["Zehir Kesesi", "#9ae05a", 46], "m_cadi": ["Cadı Otu", "#8fd07a", 48], "m_boynuz": ["Kor Boynuzu", "#ffa04d", 55],
	"m_karapost": ["Kara Post", "#7a8ab0", 52], "m_kamtuy": ["Kam Tüyü", "#9ac4ff", 58], "m_buzdis": ["Buz Devi Dişi", "#d8efff", 64], "m_buz": ["Buz Kristali", "#bfe6ff", 70],
}
## Hangi canavar hangi malzemeyi düşürür
const MOB_MAT := {"kurt": "m_kurt", "domuz": "m_cakal", "haydut": "m_haydut", "orumcek": "m_ipek", "golem": "m_kemik", "golge": "m_golge",
	"ayi": "m_dev", "ork": "m_ork", "kertenkele": "m_kul", "kordul": "m_zehir", "cadi": "m_cadi", "kordev": "m_boynuz",
	"karakurt": "m_karapost", "ayazkam": "m_kamtuy", "ayazdev": "m_buzdis", "buzgolem": "m_buz"}
## Malzeme düşme şansı (panoda o malzeme isteniyorsa daha sık)
const MAT_DROP := .28
const MAT_DROP_Q := .55
## 8.1 Depo: köylerde ve Tarafsız Han'da eşya saklama (karaktere özel)
const DEPO_N := 40
## 8.1 Görev Panosu: aynı anda 3 iş (2 getir, 1 devriye); teslim edilen iş yenisiyle değişir
const PANO_N := 3
const CRY := {"kr_k": ["atkP", 6, "saldırı"], "kr_m": ["hpP", 8, "can"], "kr_y": ["crit", 2, "kritik"], "kr_p": ["skp", 6, "beceri gücü"]}
const SELLM := ["demir", "gumus", "altin", "f_sazan", "f_alabalik", "f_yayin", "f_altin",
	"m_kurt", "m_cakal", "m_haydut", "m_ipek", "m_kemik", "m_golge", "m_dev", "m_ork", "m_kul", "m_zehir", "m_cadi", "m_boynuz", "m_karapost", "m_kamtuy", "m_buzdis", "m_buz"]

# ---------- pazar ve demirci ----------
const MULT := [[.9, "Ucuz", .12], [1.3, "Normal", .05], [1.8, "Pahalı", .018]]
## 7.5 tezgâh fiyatı: köy ortalamasına göre [çarpan, ad]. Satış şansı fiyat/ortalama oranına bağlı.
const PRICE_K := [[.85, "Ucuz"], [1.0, "Ortalama"], [1.25, "Pahalı"]]
## Köy tezgâhları: köy başına yapay oyuncu tezgâhı, açık tezgâhta satış hızı, fiyat geçmişi uzunluğu
const STALL_N := 4
const STALL_BOOST := 2.5
const PX_HIST := 80
const STALL_TITLES := ["Ucuz silahlar", "Yeni gelen mallar", "Pazarlık yok!", "Sağlam zırhlar", "Avcının dükkânı", "Her şey yarı fiyat",
	"Bozkırdan mallar", "Seviye atlatan eşya", "Parlak kolyeler", "Kalkan ve miğfer", "Az kullanılmış", "Kaçırma bunu!"]
const RATE := [100, 95, 90, 80, 70, 60, 50, 40, 32, 25, 20, 15]

# ---------- görevler ----------
const DPOOL := [["kill", 30, "30 canavar yen"], ["stone", 3, "3 mühür taşı kır"], ["fish", 3, "3 balık tut"], ["mine", 3, "3 cevher kaz"],
	["dungeon", 1, "Mühür Kulesi'nde bir kat geç"], ["war", 1, "Bir sancak savaşına katıl"], ["chest", 1, "Bir hazine sandığı aç"], ["efsun", 1, "Bir eşyayı efsunla"]]

const MQ := [
	{"t": "Köyün dışında canavar avla", "k": "killany", "n": 5},
	{"t": "İlk mühür taşını kır", "k": "stone", "n": 1},
	{"t": "Demircide silahını +2 yap", "k": "wlvl", "n": 2},
	{"t": "Yeşil Ovalar'da Ak Börü'yü (Lv.6) uyandır ve yen", "k": "boss", "b": "akboru"},
	{"t": "Seviye 10 ol", "k": "lv", "n": 10},
	{"t": "Kurak Bozkır'da Karabaş'ı (Lv.13) uyandır ve yen", "k": "boss", "b": "karabas"},
	{"t": "Pazarda bir eşya sat", "k": "msell", "n": 1},
	{"t": "Seviye 19 ol", "k": "lv", "n": 19},
	{"t": "Kül Toprakları'nda Gölge Kam'ı (Lv.23) uyandır ve yen", "k": "boss", "b": "golgekam"},
	{"t": "Kor Vadisi'ne ayak bas", "k": "zone", "n": 3},
	{"t": "Seviye 32 ol", "k": "lv", "n": 32},
	{"t": "Kül Ejderi'ni (Lv.36) uyandır ve yen", "k": "boss", "b": "ejder"},
	{"t": "Seviye 40 ol", "k": "lv", "n": 40},
	{"t": "Haritanın doğu ve batı uçlarındaki Ayaz Ufku'na ayak bas", "k": "zone", "n": 4},
	{"t": "Seviye 46 ol", "k": "lv", "n": 46},
	{"t": "Ayaz Ufku'nda Yelbegen'i (Lv.50) uyandır ve yen", "k": "boss", "b": "yelbegen"},
	{"t": "Seviye 54 ol", "k": "lv", "n": 54},
	{"t": "Dünya boss'u Tepegöz'ü yen (Lv.45+ doğar)", "k": "boss", "b": "tepegoz"},
]
## 7.7 Hikâye: ana görevin belli adımları başlarken anlatıcı konuşur. [görev sırası, [[konuşan, söz], ...]]
## Konuşan "n" = köyün beyi (Ak Yurt: Ağa Bora, Kızıl Oyuk: Gob Beyi Hırlak), "p" = oyuncu. {ad} oyuncunun adıdır.
## 18 = destanın sonu (bütün ana görevler bitince).
const STORY := [
	[
		[0, [["n", "Hoş geldin {ad}. Ben Ağa Bora. Ak Yurt'un kapısı sana açık ama bozkır artık eski bozkır değil."],
			["n", "Mühür taşları çatladı. Çatlaklardan sızan gölge hayvanları azdırıyor; çakallar sürü sürü köyün dibine iniyor."],
			["p", "Ne yapmamı istersin, Ağa?"],
			["n", "Önce bileğini göster. Köyün dışında birkaç canavar avla, sonra konuşuruz."]]],
		[3, [["n", "Kötü haber {ad}: Yeşil Ovalar'ın bekçisi Ak Börü'yü gölge sardı. Atalarımıza yol gösteren kurdun soyundan o."],
			["n", "Onu yenmek içimi acıtır ama gölgede bırakmak daha kötü. Mühür taşlarını kır, onu uyandır ve gölgeden kurtar."],
			["p", "Ak Börü'yü yeneceğim. Ruhu bozkıra dönsün."]]],
		[5, [["n", "Ak Börü düşerken gözlerindeki gölge bozkırın derinlerine, Kurak Bozkır'a doğru kaçtı."],
			["n", "Oradaki haydutların başı Karabaş, çatlak bir mühür taşını kendi çadırına taşımış. Gücü ondan geliyor."],
			["p", "Taş da Karabaş da ortadan kalkacak."]]],
		[8, [["n", "Karabaş'ın üstünden bir mektup çıktı. Kül Toprakları'nın eski diliyle yazılmış."],
			["n", "Biri ona emir veriyormuş: Gölge Kam. Ne Bozok ne Goblin; üçüncü bir sancak açmak istiyor."],
			["p", "Üçüncü sancak mı? Kimin adına?"],
			["n", "Küllerin altında uyuyan ejderin adına. Git, Kam'ı bul."]]],
		[11, [["n", "Kam düştü ama son nefesinde güldü: 'Ejder çoktan uyandı.'"],
			["n", "Kor Vadisi'nin lavları kabarıyor. Kül Ejderi uyanırsa ne Ak Yurt kalır ne Kızıl Oyuk."],
			["n", "Goblinlerle aramız iyi değil, biliyorum. Ama bu ateşte onlar da bizim gibi yanar."],
			["p", "Ejderi ben durduracağım."]]],
		[15, [["n", "Ejder öldü, kara sancak yere düştü. Ama gölgenin kalanı dünyanın uç köşelerine, Ayaz Ufku'na kaçtı."],
			["n", "Orada Yelbegen yaşar; yedi başlı, buz yürekli bir dev. Gölge onun başlarına yerleşmiş."],
			["p", "Buz da gölge de kırılır."]]],
		[17, [["n", "Yelbegen'in son başı düşünce gölge tek bir yere toplandı: Tepegöz."],
			["n", "Tek gözünde bütün çatlak mühürlerin gücü var. Ortaya çıktığında bütün alpler oraya koşacak."],
			["n", "Sancağını yüksek tut {ad}. Bu sefer yalnız değilsin."]]],
		[18, [["n", "Tepegöz yere serildi; gözündeki gölge bozkır rüzgârına karışıp dağıldı."],
			["n", "Mühürler yeniden kapanıyor. Üçüncü sancak artık yok; yalnız Bozok ile Goblin kaldı."],
			["n", "Ongun taşları için kavga sürer, o bizim töremiz. Ama bugün bütün obalar senin adını anıyor, {ad}."]]],
	],
	[
		[0, [["n", "Hah! Yeni bir yüz. Ben Gob Beyi Hırlak, Kızıl Oyuk'un en akıllısı. Sen de {ad} olmalısın."],
			["n", "Mühür taşları çatladı, bataklığın sisi karardı. Kurbağalar bile kaçıyor, düşün artık."],
			["p", "Bana iş mi var, Bey?"],
			["n", "İş var, altın var, bir de gölge var. Önce köyün dışındaki yaratıkları biraz incelt bakalım."]]],
		[3, [["n", "Bozokların kutsal kurdu Ak Börü kudurmuş! Uzun bacaklılar ağlıyor, hah!"],
			["n", "Gülmüyorum aslında. Kurt gölgeyi taşıyor; gölge bataklığa da gelir. Taşları kır, o kurdu sustur."],
			["p", "Kurdu ben hallederim."]]],
		[5, [["n", "Kurdun gölgesi Kurak Bozkır'a kaçmış. Orada Karabaş diye bir haydut var; çatlak taşın birini çalmış."],
			["n", "Taşı geri al, Karabaş'ı da bir daha taş çalamayacak hâle getir."],
			["p", "İkisi de olur."]]],
		[8, [["n", "Karabaş'ın cebinden küllü bir mektup çıktı. Okudum, çünkü ben okuyabilirim."],
			["n", "Gölge Kam diye biri üçüncü bir sancak açıyormuş. Ne Bozok ne Goblin: küllerin altındaki ejderin sancağı!"],
			["p", "O sancak açılmayacak."]]],
		[11, [["n", "Kam ölmeden önce 'ejder uyandı' demiş. Kor Vadisi kaynıyor, sisimiz bile ısındı."],
			["n", "Bozoklarla kol kola girecek değiliz. Ama ejder ikimizi de yakar; bu sefer aynı yöne vuruyoruz."],
			["p", "Ejderi ben durdururum."]]],
		[15, [["n", "Ejder düştü! Kara sancak paramparça. Ama gölge kuyruğunu kıstırıp Ayaz Ufku'na kaçtı."],
			["n", "Orada Yelbegen var, yedi başlı buz devi. Gölge kafalarından birine saklanmış; hangisi bilmiyorum, hepsini kes."],
			["p", "Yedisini de keserim."]]],
		[17, [["n", "Yedi baş da gitti, gölge tek göze toplandı: Tepegöz!"],
			["n", "Ortaya çıktığında Bozok, Goblin, kim varsa oraya koşacak. Sen en önde ol, {ad}."]]],
		[18, [["n", "Tepegöz'ün gözü söndü, gölge sisle beraber dağıldı. Bataklık yine yemyeşil!"],
			["n", "Mühürler kapanıyor. Üçüncü sancak yok artık; Bozoklarla ongun kavgamız kaldı, o da eğlencemiz."],
			["n", "Bugün Kızıl Oyuk'ta herkes senin şarkını söylüyor, {ad}. Yanlış söylüyorlar ama olsun."]]],
	],
]
const STORY_T := {0: "Çatlak Mühürler", 3: "Ak Börü", 5: "Karabaş'ın Taşı", 8: "Üçüncü Sancak", 11: "Kül Ejderi", 15: "Yedi Baş", 17: "Tepegöz", 18: "Destanın Sonu"}

## 7.7 Pet seferi: boştaki pet sefere çıkar, süre dolunca ganimetle döner (oyun kapalıyken de işler)
const SEFER := [{"n": "Kısa sefer", "t": 1800, "g": 1.0, "yem": 1, "mat": 1, "sh": .15, "map": 0.0},
	{"n": "Uzun sefer", "t": 7200, "g": 3.4, "yem": 3, "mat": 2, "sh": .45, "map": .1},
	{"n": "Büyük sefer", "t": 28800, "g": 11.0, "yem": 8, "mat": 4, "sh": 1.2, "map": .35}]

## 7.7 Hava: bölge sırasına göre [ad, olasılık] (döngü 7 dakika; köylerde Yeşil Ovalar'ınki)
const WEATHER := [[["Yağmur", "rain", .35]], [["Toz fırtınası", "dust", .3]], [["Kül yağıyor", "ash", 1.0]], [["Kıvılcımlar", "ember", 1.0]], [["Kar", "snow", .7], ["Tipi", "blizzard", .3]]]

const MQR := [{"g": 100}, {"g": 150, "sh": 1}, {"g": 200}, {"g": 400, "it": 2}, {"g": 500}, {"g": 900, "it": 2, "sh": 2}, {"g": 800}, {"g": 1500},
	{"g": 2500, "it": 3, "sh": 3}, {"g": 2000}, {"g": 3000, "sh": 2}, {"g": 5000, "it": 3, "sh": 5, "title": "Ejderavcı"},
	{"g": 6000}, {"g": 8000, "sh": 3}, {"g": 10000, "it": 3}, {"g": 15000, "it": 3, "sh": 5}, {"g": 18000}, {"g": 30000, "it": 3, "sh": 10}]

## Başarımlar: [kimlik, ad, açıklama, ölçüt, eşik, ödül]
const ACH := [
	["ilk", "İlk Kan", "Bir canavar yen", "kills", 1, {"g": 50}],
	["avci", "Avcı", "100 canavar yen", "kills", 100, {"g": 500}],
	["kasap", "Kasap", "1.000 canavar yen", "kills", 1000, {"g": 3000, "sh": 3}],
	["gece", "Gece Kuşu", "Gece 100 canavar yen", "nk", 100, {"g": 1000}],
	["tas", "Taş Kıran", "Bir mühür taşı kır", "stones", 1, {"g": 100}],
	["tas50", "Mühür Bekçisi", "50 mühür taşı kır", "stones", 50, {"g": 2000, "sh": 3}],
	["boss", "Boss Avcısı", "Bir boss yen", "bosses", 1, {"g": 500}],
	["boss4", "Dört Efendi", "Dört farklı boss yen", "bk", 4, {"g": 3000, "sh": 5}],
	["lv10", "Usta Çırak", "Seviye 10 ol", "lv", 10, {"g": 300}],
	["lv25", "Bozkır Kurdu", "Seviye 25 ol", "lv", 25, {"g": 2000}],
	["lv40", "Efsane", "Seviye 40 ol", "lv", 40, {"g": 10000, "sh": 10}],
	["lv60", "Ayaz Ufku Efendisi", "Seviye 60 ol", "lv", 60, {"g": 50000, "sh": 20}],
	["up9", "Artı Dokuz", "Bir yuvayı +9 yap", "up", 9, {"g": 2000}],
	["up12", "Kusursuz", "Bir yuvayı +12 yap", "up", 12, {"g": 10000, "sh": 5}],
	["leg", "Efsanevi", "Efsanevi bir eşya tak", "leg", 1, {"g": 1000}],
	["set", "Tam Takım", "Dört yuvaya Destansı ya da üstü eşya tak", "set", 1, {"g": 3000}],
	["raid", "Sancak Muhafızı", "10 rakip sancak askeri yen", "raids", 10, {"g": 800}],
	["tuccar", "Tüccar", "Pazarda 10 eşya sat", "msold", 10, {"g": 1500}],
	["at", "Kurt Binicisi", "Bir binek kurt satın al", "horse", 1, {"g": 200}],
	["balik", "Balıkçı", "10 balık tut", "fishN", 10, {"g": 600}],
	["maden", "Madenci", "10 kez cevher kaz", "mineN", 10, {"g": 600}],
	["kule", "Kule Fatihi", "Mühür Kulesi'ni fethet", "dgWin", 1, {"g": 3000, "sh": 3}],
	["savas", "Sancak Kahramanı", "Bir sancak savaşı kazan", "warWin", 1, {"g": 1500}],
	["destan", "Destan", "Ana hikâyeyi bitir", "mq", 12, {"g": 5000, "sh": 5}],
]

const ATS := [["guc", "Güç", "+%1,5 saldırı"], ["day", "Dayanıklılık", "+%2,5 can"], ["cev", "Çeviklik", "+%0,3 kritik, +%0,5 saldırı hızı"], ["zek", "Zekâ", "+%2 mana, +%2 beceri gücü"]]

const MERC := [
	{"k": "kalkan", "n": "Kalkancı", "d": "Yakın dövüşür, öne atılır", "cls": 0, "range": 70, "cd": 1.0},
	{"k": "okcu", "n": "Okçu", "d": "Uzaktan ok atar", "cls": 1, "range": 300, "cd": 1.3},
	{"k": "sifaci", "n": "Şifacı", "d": "Canını yeniler, büyüyle vurur", "cls": 2, "range": 240, "cd": 1.8},
]

const TIPS := {
	"stone": "Mor ışıklı mühür taşı! Kırınca XP, altın ve eşya verir. Hasar alınca nabız atar: yerdeki mor halka parlayınca kenara çekil.",
	"item": "Eşya düştü! Sağ üstteki çanta düğmesiyle çantanı aç, eşyaya dokunup taktığınla karşılaştır.",
	"stat": "Seviye atladın: 3 durum puanı ve 1 beceri puanı kazandın. Menüden Durum ve Beceri sekmelerinde harca.",
	"lowhp": "Canın azaldı! Can düğmesiyle kırmızı iksir iç ya da köye dön; köyde can hızla dolar.",
	"night": "Gece oldu: canavarlar daha güçlü ama %50 fazla XP ve altın veriyor.",
	"ongun": "Ongun taşı! Düşman ırkın taşı. Bekçilerini yen, taşın dibinde dur; taş senin ırkına geçer. Irkının her ongunu %4 XP ve altın verir.",
	"boss": "Boss uyandı! Kırmızı şerit hücum, mor halka patlama demek: uyarıyı görünce yer değiştir.",
	"start_touch": "Sol yarıda parmağını sürükleyerek yürü, sağ yarıda iki parmakla yakınlaştır. Saldır en yakın düşmana vurur; art arda basınca 3'lü kombo yaparsın.",
	"start_key": "WASD ya da ok tuşlarıyla yürü, tekerlekle yakınlaştır. Boşluk ya da sol tık en yakın düşmana saldırır; art arda basınca 3'lü kombo yaparsın.",
}

const NAMES := ["Alpay", "Boran", "Tolga", "Kaya", "Sungur", "Toygar", "Aybike", "Bilge", "Doğan", "Ilgın", "Tuna", "Yağmur"]

const QN := {"stone": "Mühür taşı kır", "up": "Demircide eşya basmayı dene", "raid": "Rakip sancak askeri yen", "boss": "Bir bölge boss'unu yen",
	"night": "Gece canavar avla", "item": "Nadir ya da üstü eşya bul", "msell": "Pazarda eşya sat"}

const MT := [["durum", "Durum"], ["beceri", "Beceri"], ["gunluk", "Günlük"], ["basarim", "Başarım"], ["harita", "Harita"], ["klan", "Klan"], ["ayar", "Ayar"]]
const CLAN_COST := 5000

const VERSION := "8.1"

## Karakter unvanları: [ırk][sınıf][cinsiyet] = [ad, anlamı]. Bozok adları eski Türkçe
## ve Türk inanç geleneğinden; Goblin adları Türk halk inançlarındaki yaratıklardan.
const TITLES := [
	[[["Alpagut", "Eski Türkçede cesur savaşçı, kahraman"], ["Alp Hatun", "Alp: yiğit savaşçı · Hatun: soylu kadın"]],
		[["Mergen", "Türk dillerinde usta okçu, keskin nişancı"], ["Yaylı Kız", "Yaylı: yay ve okla silahlanmış kişi"]],
		[["Kam", "Eski Türkçede şaman"], ["Udagan", "Kadın şaman"]]],
	[[["Karakoncolos", "Kışın ormandan çıkan yaban adam"], ["Albastı", "Alkarısı: korkulan dişi varlık"]],
		[["Arçura", "Ormanda insanlara oyun eden varlık"], ["Çarşamba Karısı", "Çarşamba gecesi ortaya çıkan varlık"]],
		[["Gulyabani", "Gece yolcuları yolundan eden yaratık"], ["Cadı", "Büyü yapan kadın"]]],
]

static func title(race: int, cls: int, gen: int) -> String:
	return TITLES[clampi(race, 0, 1)][clampi(cls, 0, 2)][clampi(gen, 0, 1)][0]

## Karakter atlası adı: sınıf_ırkcinsiyet (ör. akinci_bm, simya_gf)
static func sheet(cls: int, race: int, gen: int) -> String:
	return CLASSES[cls].id + "_" + RACES[race].sk + ("f" if gen == 1 else "m")

static func def_wpn(cls: int, race: int, k := 0) -> String:
	var L: Array = WPN[cls * 2 + race]
	return L[clampi(k, 0, L.size() - 1)][0]

# ---------- 7.0 ----------
## Kanallar (dünya modu): karakter ve eşyalar ortak; her kanalın canavar gücü, ödülü ve ölüm cezası ayrı.
## mob: canavar can ve saldırı çarpanı · rw: XP, altın ve ganimet çarpanı · pen: ölüm cezası çarpanı · raid: akın aralığı çarpanı
const KANAL := [
	{"n": "Barış", "c": "#7dffb0", "mob": .85, "rw": 1.0, "pen": 0.0, "raid": 1.5,
		"d": ["Canavarlar biraz daha yumuşak", "Ölünce hiçbir şey kaybetmezsin", "Düşman akınları seyrek gelir"]},
	{"n": "Macera", "c": "#ffd34d", "mob": 1.0, "rw": 1.15, "pen": 1.0, "raid": 1.0,
		"d": ["Canavarlardan %15 fazla XP, altın ve eşya", "Ölünce biraz XP gider", "Akın ve dünya boss'u olağan sıklıkta"]},
	{"n": "Kıyamet", "c": "#ff6b8a", "mob": 1.5, "rw": 1.6, "pen": 2.5, "raid": .5,
		"d": ["Canavarlar %50 daha sert ve dayanıklı", "En yüksek ödül: %60 fazla XP, altın ve eşya", "Düşman ırkın akınları iki kat sık", "Ölüm cezası ağır: XP'nin yanında altının %3'ü gider"]},
]

## Etkinlik saatleri: belli aralıklarla bütün dünyada geçerli kısa süreli bonuslar
const EVTS := [
	{"k": "xp", "n": "Bereket Saati", "d": "Canavarlar iki kat XP veriyor", "c": "#7dffb0"},
	{"k": "gold", "n": "Altın Yağmuru", "d": "Canavarlar iki kat altın düşürüyor", "c": "#f2c94c"},
	{"k": "drop", "n": "Şans Rüzgârı", "d": "Eşya düşme şansı iki kat, nadir eşya daha sık", "c": "#c07bff"},
]
const EVT_FIRST := 150.0
const EVT_EVERY := 540.0
const EVT_LIFE := 180.0

## Seviye yolu: her sınıfın belli seviyelerde açılan kalıcı bonusları
const LVROAD := [
	[[5, {"hpP": 5}], [10, {"atkP": 4}], [15, {"defP": 10}], [20, {"crit": 2}], [25, {"hpP": 6}], [30, {"aspd": 6}], [35, {"ls": 2}], [40, {"atkP": 8}],
		[45, {"defP": 12}], [50, {"hpP": 8}], [55, {"crit": 3}], [60, {"atkP": 10, "hpP": 10}]],
	[[5, {"atkP": 4}], [10, {"crit": 2}], [15, {"aspd": 6}], [20, {"spd": 4}], [25, {"atkP": 6}], [30, {"crit": 3}], [35, {"skp": 8}], [40, {"atkP": 8}],
		[45, {"aspd": 8}], [50, {"crit": 3}], [55, {"skp": 10}], [60, {"atkP": 12, "crit": 2}]],
	[[5, {"mp": 8}], [10, {"skp": 6}], [15, {"hpP": 5}], [20, {"crit": 2}], [25, {"skp": 8}], [30, {"mp": 10}], [35, {"hpP": 6}], [40, {"skp": 10}],
		[45, {"defP": 10}], [50, {"skp": 10}], [55, {"hpP": 8}], [60, {"skp": 14, "mp": 10}]],
]

## Sınıf tanıtımı
const CINFO := [
	{"rol": "Yakın dövüş · ön saf", "zor": "Kolay", "guc": "Canı ve zırhı yüksek, kalabalığa dalar", "dik": "Uzaktan vuranlara koşmak zorunda",
		"nas": ["Hücum ile kalabalığın içine atıl, Kasırga ile etrafını temizle.", "Canın azalınca Demir Deri'yi aç: hasar yarıya iner.", "Saldırıya art arda basınca 3'lü kombo yaparsın."]},
	{"rol": "Uzak menzil · nişancı", "zor": "Orta", "guc": "Menzili en uzun, güvenle uzaktan vurur", "dik": "Düşman dibine girince zayıflar",
		"nas": ["Mesafeni koru: Oto Av'da Mesafe Koru açıkken kendiliğinden geri çekilir.", "Ok Yağmuru kalabalığı yavaşlatır, Üçlü Ok zehirler.", "Sıkışınca Rüzgâr Adımı ile hızlanıp uzaklaş."]},
	{"rol": "Alan hasarı · destek", "zor": "Orta", "guc": "Kalabalığı yakar, kendini iyileştirir", "dik": "Canı az, manasını iyi kullanmalı",
		"nas": ["Ateş Topu yakar, Buz Çemberi dondurur: önce dondur sonra yak.", "Şifa Işığı can yeniler; mavi iksiri eksik etme.", "Zekâ puanı hem manayı hem beceri gücünü artırır."]},
]

## Becerilerin elementi: [sınıf][beceri]
const SK_EL := [["shock", "fire", ""], ["poison", "ice", ""], ["fire", "ice", ""]]
const ELEM := {
	"fire": {"n": "Ateş", "c": "#ff8a3d", "e": "Yanma", "d": "Her yığın saniyede vuruşun %6'sı kadar yakar (4 sn, en çok 5 yığın). Canı %30'un altındaki düşmanda yanma %25 sert."},
	"ice": {"n": "Buz", "c": "#7dd3ff", "e": "Don", "d": "Vurduğunu yavaşlatır. Her 3. buz vuruşu 1,2 sn dondurur (boss 0,5 sn); donan canavar saldıramaz ve %20 fazla hasar alır."},
	"shock": {"n": "Yıldırım", "c": "#ffe066", "e": "Şok", "d": "5 sn boyunca %15 fazla hasar alır. Vuruşun %30'u yakındaki 2 canavara sıçrar."},
	"poison": {"n": "Zehir", "c": "#8ee06a", "e": "Zehirlenme", "d": "Her yığın saniyede vuruşun %5'i kadar işler (5 sn, en çok 6 yığın). Her yığın canavarın saldırısını %3 düşürür."},
}

## Koleksiyon kitabı
## Yıldız: nadirlik (Normal 1 … Efsanevi 4), +5 ve üstü +1, +9 +1 → en çok 6 yıldız.
const BOOK_SV := [0, 1, 3, 6, 10, 16, 24]   # yıldıza göre toplam puan
const BOOK_SET := 10                         # takımın 4 parçası da kitapta: ek puan
const BOOK_MK := [1, 25, 100, 400, 1500]     # canavar yıldızları için kesim sayısı
const BOOK_MP := 2                           # canavar yıldızı başına puan
## Basamaklar: [puan, kalıcı bonus, altın ödülü, ek ödül]
const BOOK_T := [
	[10, {"gold": 3}, 2000, ""], [25, {"hpP": 2}, 4000, "yem"], [45, {"luck": 3}, 6000, ""], [70, {"atkP": 2}, 8000, "musk"],
	[100, {"defP": 4}, 10000, ""], [135, {"gold": 4}, 13000, "yem"], [175, {"enh": 2}, 16000, ""], [220, {"hpP": 3}, 20000, "musk"],
	[270, {"luck": 3}, 24000, ""], [330, {"atkP": 2}, 28000, "yem"], [400, {"xp": 4}, 33000, ""], [480, {"defP": 5}, 38000, "musk"],
	[570, {"gold": 5}, 44000, ""], [670, {"enh": 3}, 50000, "yem"], [780, {"hpP": 3}, 57000, ""], [900, {"atkP": 3}, 65000, "musk"],
	[1030, {"luck": 4}, 74000, ""], [1170, {"xp": 5}, 84000, "yem"], [1320, {"defP": 6}, 95000, ""], [1500, {"atkP": 4, "hpP": 4}, 120000, "musk"],
]

## Oto av alanı (birim) ve ayar varsayılanları
const AV_R := [[700, "Dar"], [1400, "Orta"], [2600, "Geniş"]]
const AV_DEF := {"r": 1, "boss": true, "stone": true, "wb": true, "strong": true, "kite": true, "hp": 40, "mp": 20, "sk": [true, true, true], "so": [0, 1, 2], "q": true}

## Menü: kategorili düğme ızgarası [bölüm, [[ad, eylem, renk]]]
## Menü: Karakter, Beceri, Görevler ve Pet alt çubukta; Ayarlar haritanın köşesindeki dişlide (7.6)
const HUB := [
	["Karakter", [["Hikâye", "mt:hikaye", "#ffb35c"], ["Sınıf", "mt:sinif", "#c07bff"], ["Unvanlar", "mt:basarim", "#f2c94c"], ["Koleksiyon", "mt:kitap", "#7dd3ff"], ["Binek", "mt:binek", "#c9a27a"]]],
	["Gelişim", [["Üretim", "mt:uretim", "#f2c94c"], ["Giriş Ödülü", "mt:giris", "#ff6b8a"], ["Etkinlik", "mt:etkinlik", "#f2c94c"]]],
	["Savaş", [["Oto Av", "mt:otoav", "#5dff8a"], ["Kanal", "mt:kanal", "#ff9a3d"], ["Harita", "mt:harita", "#a8e88a"]]],
	["Sosyal", [["Klan", "mt:klan", "#b892ff"]]],
]
const SET_TABS := [["ses", "Ses"], ["goruntu", "Görüntü"], ["ekran", "Ekran"], ["kontrol", "Kontroller"], ["genel", "Genel"]]

# ---------- 7.1 ----------
## Seçilebilir ikinci beceriler: [sınıf][yuva]. Aynı yuvadaki ana beceriyle aynı geliştirme seviyesini kullanır.
const SK_ALT := [
	[{"id": "akinci0b", "n": "Yer Sarsıntısı", "mp": 14, "cd": 5.0, "lv": 15, "ic": "i_quake", "el": "ice", "d": "Kılıcı yere vurur: önündekileri sarsar ve yavaşlatır"},
		{"id": "akinci1b", "n": "Alev Kılıcı", "mp": 26, "cd": 12.0, "lv": 20, "ic": "i_flameblade", "el": "fire", "d": "8 sn saldırıların yakar ve %25 sert vurur"},
		{"id": "akinci2b", "n": "Savaş Narası", "mp": 30, "cd": 20.0, "lv": 25, "ic": "i_shout", "el": "", "d": "10 sn saldırı +%20, can çalma +%4"}],
	[{"id": "yayci0b", "n": "Delici Ok", "mp": 12, "cd": 3.5, "lv": 15, "ic": "i_pierce", "el": "shock", "d": "Hattaki bütün düşmanları delip geçen ağır ok"},
		{"id": "yayci1b", "n": "Ateş Yağmuru", "mp": 26, "cd": 9.0, "lv": 20, "ic": "i_firerain", "el": "fire", "d": "Seçilen alana yanan oklar yağdırır"},
		{"id": "yayci2b", "n": "Buz Kapanı", "mp": 24, "cd": 14.0, "lv": 25, "ic": "i_trap", "el": "ice", "d": "Ayağının dibine buz kapanı kurar; girenler donar"}],
	[{"id": "simya0b", "n": "Yıldırım Çarpması", "mp": 14, "cd": 4.0, "lv": 15, "ic": "i_bolt", "el": "shock", "d": "Hedefe gökten yıldırım indirir, yakındakilere sıçrar"},
		{"id": "simya1b", "n": "Zehir Bulutu", "mp": 26, "cd": 10.0, "lv": 20, "ic": "i_poison", "el": "poison", "d": "Bulunduğu yerde zehirli bulut bırakır"},
		{"id": "simya2b", "n": "Mana Kalkanı", "mp": 20, "cd": 22.0, "lv": 25, "ic": "i_manashield", "el": "", "d": "10 sn aldığın hasarın yarısını mana karşılar"}],
]

## Üretim tarifleri: [kimlik, ad, açıklama, {malzeme: adet}, altın, çıktı]
## Çıktı: {"hp": n} iksir, {"mat": [k, n]} malzeme, {"it": r} seçilen yuvaya o nadirlikte eşya
const RECIPES := [
	["hp", "5 Kırmızı İksir", "Sazanlardan can iksiri", {"f_sazan": 3}, 60, {"hp": 5}],
	["mp", "5 Mavi İksir", "Alabalıktan mana iksiri", {"f_alabalik": 2}, 60, {"mp": 5}],
	["yem", "10 Pet Yemi", "Balık artıklarından yem", {"f_sazan": 2, "f_alabalik": 1}, 40, {"mat": ["yem", 10]}],
	["kudret", "Kudret İksiri", "10 dk saldırı +%15", {"f_yayin": 1, "altin": 1}, 300, {"mat": ["kudret", 1]}],
	["kalkan", "Kalkan İksiri", "10 dk zırh +%25", {"demir": 3, "gumus": 1}, 300, {"mat": ["kalkan", 1]}],
	["efsun", "Efsun Taşı", "Eşyanın ek özelliklerini yeniler", {"demir": 4, "gumus": 2}, 400, {"mat": ["efsun", 1]}],
	["harita", "Hazine Haritası", "Define avına çıkarır", {"gumus": 2, "f_altin": 1}, 500, {"mat": ["harita", 1]}],
	["musk", "Koruma Muskası", "Basmada eşyayı bir kez yanmaktan korur", {"altin": 3, "efsun": 1}, 3000, {"mat": ["musk", 1]}],
	["usta", "Usta İşi Eşya", "Seçtiğin yuvaya Destansı eşya (seviyende)", {"gumus": 4, "altin": 2, "efsun": 1}, 5000, {"it": 2}],
	["efs", "Efsanevi Eşya", "Seçtiğin yuvaya Efsanevi eşya (seviyende)", {"altin": 8, "efsun": 3, "f_altin": 2}, 40000, {"it": 3}],
]
const ELX_T := 600.0

## Binek: seviye başına hız ve can; [seviye, altın, yem]
const MOUNT_MAX := 10
const MOUNT_SPD := .04
const MOUNT_HP := 1.5
static func mount_cost(lv: int) -> Array:
	return [1500 * lv * lv, 5 * lv]

## İlk adımlar: [ad, açıklama, ölçüt, ödül altın]
const TUT := [
	["İlk eşya", "Çantadan bir eşya giy (Çanta > eşyaya dokun > Giy)", "eq", 300],
	["Demirci", "Demircide bir eşyayı +1 yap", "enh", 500],
	["Oto Av", "Oto Av'ı aç (sağ alttaki OTO düğmesi)", "auto", 400],
	["Petini besle", "Alt çubukta Pet'e dokun, petine yem ver", "feed", 500],
	["Koleksiyon", "Bir eşyayı koleksiyon kitabına ekle", "book", 800],
	["Beceri", "Alt çubukta Beceri'ye dokun, bir beceri geliştir", "skill", 800],
	["Yolculuk", "Menü > Harita'dan bir yere Git ile yürü", "goto", 600],
	["Üretim", "Menü > Üretim'den bir şey üret", "craft", 1000],
]

## Define: kazınca çıkanlar (kademeye göre)
const DEF_GOLD := 600

## 7.8 Kamp rengi oyuncunun seviyesine göre: gri kolay, yeşil rahat, sarı denk, turuncu zor, kırmızı çok zor
static func camp_col(lv: int, plv: int) -> Color:
	var d := lv - plv
	if d <= -6:
		return Color("#9a94a6")
	if d <= -3:
		return Color("#7dffb0")
	if d <= 2:
		return Color("#ffe07a")
	if d <= 5:
		return Color("#ff9a3d")
	return Color("#ff4a4a")

## 7.9.2 Kamp adları: her kampın kendi adı var = bölgenin yer adı + canavarın yuva adı ("Söğütlü Kurt İni").
## Dünya kurulurken bir kez verilir, dünyada aynı ad iki kez geçmez. Seviye dokununca kartta yazar.
const CAMP_BASE := {
	"kurt": ["Kurt İni", "Kurt Yatağı", "Kurt Oyuğu", "Kurt Kayası", "Kurt Korusu", "Kurt Sırtı"],
	"domuz": ["Çakal Yatağı", "Çakal Çalılığı", "Çakal Deresi", "Çakal İni", "Çakal Tümseği"],
	"haydut": ["Haydut Çadırları", "Haydut Pususu", "Haydut Geçidi", "Haydut Obası", "Haydut Sığınağı"],
	"golem": ["Kemik Tepesi", "İskelet Höyüğü", "Kemik Yığını", "Kurgan", "Savaşçı Mezarı"],
	"golge": ["Gölge Mezarlığı", "Gölge Türbesi", "Gölge Çukuru", "Gölge Höyüğü", "Gölge Kuyusu"],
	"ayi": ["Dev Çukuru", "Dev Mezarı", "Dev Kemikliği", "Dev Yatağı", "Dev Kayası"],
	"kertenkele": ["Kül Ocağı", "Kül Yığını", "Kül Çukuru", "Kül Tepesi", "Uşak Kampı"],
	"kordev": ["Kor Kalesi", "Kor Burcu", "Kor Kapısı", "Muhafız Kulesi", "Kor Karakolu"],
	"cadi": ["Cadı Kazanı", "Cadı Kulübesi", "Cadı Ocağı", "Cadı Çemberi", "Cadı Bahçesi"],
	"karakurt": ["Kara Kurt Yatağı", "Kara Kurt İni", "Kara Kurt Sırtı", "Kara Kurt Oyuğu", "Kara Kurt Kayası"],
	"ayazdev": ["Buz Devleri Yurdu", "Devler Buzulu", "Devler Sırtı", "Dev Mağarası", "Devler Kapısı"],
	"ayazkam": ["Kam Ateşi", "Kam Çadırı", "Kam Taşları", "Kam Çemberi", "Kam Otağı"],
	"buzgolem": ["Buz Kapısı", "Buz Burcu", "Buz Kalesi", "Buz Mağarası", "Buz Sütunları"],
	"orumcek": ["Örümcek Yuvası", "Ağlı Çukur", "Örümcek Mağarası", "Ağ Tepesi", "İpek Oyuğu"],
	"kordul": ["Dul Yuvası", "Kızıl Ağ", "Zehir Çukuru", "Dul Mağarası", "Kor Ağı"],
	"ork": ["Ork Ordugâhı", "Ork Çadırları", "Ork Karakolu", "Ork Siperi", "Savaş Yurdu"],
}
## Bölgeye göre yer adları (Yeşil Ovalar, Kurak Bozkır, Kül Toprakları, Kor Vadisi, Ayaz Ufku)
const CAMP_PRE := [
	["Söğütlü", "Çamlı", "Kavaklı", "Pınarlı", "Yoncalı", "Meşeli", "Akdere", "Gökçayır", "Elmalı", "Ardıçlı", "Çiçekli", "Kuzulu", "Dereboyu", "Sazlı", "Fındıklı", "Ilıca"],
	["Tozlu", "Kıraç", "Sarıtaş", "Çorak", "Kızılkum", "Dikenli", "Çakıllı", "Bozdağ", "Susuz", "Kayalı", "Taşlı", "Yalçın", "Kartal", "Kuruçay", "Rüzgârlı", "Akbayır", "Sarp", "Yamaç"],
	["Küllü", "Kararmış", "Sisli", "Ölü", "Kurumuş", "Yıkık", "İsli", "Solgun", "Sessiz", "Çürük", "Uğursuz", "Kuzgunlu", "Unutulmuş", "Kasvetli", "Paslı", "Yalnız", "Karanlık"],
	["Kızgın", "Alevli", "Közlü", "Yanar", "Kızıl", "Kükürtlü", "Dumanlı", "Kavurucu", "Erimiş", "Ateşli", "Yalazlı", "Kömürlü", "Lavlı", "Kavruk", "Kızıltaş", "Yakıcı"],
	["Karlı", "Buzlu", "Ayazlı", "Donmuş", "Tipili", "Kırağılı", "Soğuk", "Akkar", "Yelli", "Ulu", "Beyaz", "Sessiz", "Dondurucu", "Sarp", "Fırtınalı", "Kurşuni"],
]

## Kampın adı (yoksa canavarın adı + Kampı)
static func camp_name(sl: Dictionary) -> String:
	if sl.has("nm"):
		return String(sl.nm)
	return String(MOBS[sl.type].name) + " Kampı"

## Köyün rengi (Tarafsız Han'ın ırkı yok: -1)
static func town_col(tw: Dictionary) -> Color:
	var r: int = int(tw.get("race", -1))
	return Color(RACES[r].col) if r >= 0 and r < RACES.size() else Color("#e8d39a")
