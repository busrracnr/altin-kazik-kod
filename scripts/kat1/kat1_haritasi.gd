class_name Kat1Haritasi
extends RefCounted
## Kat 1'in dallı haritası ve odaların içeriği (yalnızca veri; işleyen: OdaYoneticisi).
##
## Oda alanları:
##   yer        : mini haritadaki (sütun, satır). Sütun aynı zamanda düşman seviyesidir.
##   yollar     : [sağ kemer, sol kemer, yan patika] → gidilen oda ("" = yol yok)
##   tip, ad    : tür ve giriş mesajında okunan yer adı
##   dalgalar   : sırayla gelen düşman grupları; duzenler: her dalganın DOGUM_DUZENLERI adı
##   agaclar    : [cins, konum] engelleri · tuzaklar, tarafsizlar, nesne: konumlar
##   dere       : Dere.SEKILLER adı (içinde yürümek yavaşlatır, taş geçitleri yavaşlatmaz)
##   kesif      : niş köşelere gizlenmiş Kut öbekleri
## Konumlar arka plan görselinin pikselidir (OdaYoneticisi.olcek ile dünyaya çevrilir).
##
##   sütun  0      1        2       3       4        5        6        7        8       9
##          │    Koru ── Sunak ── Geçit ── İn ──── Ocak ── Nehir ── Kıyra ─┐
##   Eşik ──┤      └──── Çukur ─┤  Kovuk  Sazlık ─ Sunak ── Taşlar ─ Yuva ── İzler ── KIYAND
##          └  Taşlık ────────── Pınar ── Kor ──── Sırt ── Kurgan ─ Köz ──┘
##
## Yan patikalar: Taşlık → Pınar ve Ocak → Kıyra kısayoldur (bir oda atlar); Geçit → Kovuk
## çıkmaz sapaktır, geri dönülür; Nehir → Taşlar ve Kurgan → Taşlar iki kolu bağlar. Her yol 8–10 oda
## + boss'tur, geri dönüp sapakları gezen oyuncu daha çok oda görür.

const TIP := OdaYoneticisi.Tip
const VARLIK := TarafsizVarlik.Tur

const BASLANGIC := "esik"
const SUTUN_SAYISI := 10
const SATIR_SAYISI := 3

## Gizli Kut'ların durabileceği nişler: sol sahanlık ve sağ ön köşe.
const NIS_SOL := Vector2(82, 181)
const NIS_ON := Vector2(424, 283)

const ODALAR := {
	"esik": {"yer": Vector2i(0, 1), "yollar": ["koru", "taslik", ""], "tip": TIP.SAVAS, "ad": "Kayın Eşiği",
		"dalgalar": [{"kormos": 4}, {"kara_tilki": 1, "kormos": 3}],
		"duzenler": ["dagik", "hat"],
		"agaclar": [["kayin", Vector2(372, 218)], ["kayin", Vector2(112, 204)]],
		"tuzaklar": [Vector2(250, 258), Vector2(215, 158)],
		"kesif": [NIS_SOL],
		"tarafsizlar": [{"tur": VARLIK.OREK, "konum": Vector2(200, 260)}]},

	# --- 1. sütun
	"koru": {"yer": Vector2i(1, 0), "yollar": ["sunak", "cukur", ""], "tip": TIP.SAVAS, "ad": "Fısıltılı Koru",
		"dalgalar": [{"kizil_albis": 1, "kormos": 3}, {"sari_albis": 1, "kara_tilki": 1}, {"kormos": 6}],
		"duzenler": ["dagik", "kanatlar", "kusatma"],
		"agaclar": [["kayin", Vector2(218, 214)], ["sogut", Vector2(400, 222)], ["kayin", Vector2(238, 236)], ["kayin", Vector2(368, 236)]],
		"tuzaklar": [Vector2(360, 260)],
		"tarafsizlar": [{"tur": VARLIK.YAYUCI, "konum": Vector2(210, 140)}]},
	"taslik": {"yer": Vector2i(1, 2), "yollar": ["cukur", "", "pinar"], "tip": TIP.SAVAS, "ad": "Issız Taşlık",
		"dalgalar": [{"sari_albis": 1, "kormos": 3}, {"kizil_albis": 1, "kara_tilki": 1, "kormos": 2}],
		"duzenler": ["kapilar", "kanatlar"],
		"agaclar": [["kayin", Vector2(352, 236)], ["cam", Vector2(238, 222)]],
		"tuzaklar": [Vector2(215, 246)],
		"kesif": [NIS_ON],
		"tarafsizlar": [{"tur": VARLIK.OREK, "konum": Vector2(262, 262)}]},

	# --- 2. sütun
	"sunak": {"yer": Vector2i(2, 0), "yollar": ["gecit", "", ""], "tip": TIP.SUNAK, "nesne": Vector2(290, 216),
		"agaclar": [["sogut", Vector2(396, 224)]], "kesif": [NIS_SOL]},
	"cukur": {"yer": Vector2i(2, 1), "yollar": ["gecit", "pinar", ""], "tip": TIP.SAVAS, "ad": "Dikenli Çukur",
		"dalgalar": [{"kizil_albis": 1, "kormos": 2}, {"kara_tilki": 2, "kormos": 2}],
		"duzenler": ["dagik", "nisler"],
		"agaclar": [["cam", Vector2(400, 224)], ["cam", Vector2(222, 226)]],
		"tuzaklar": [Vector2(230, 260), Vector2(380, 260), Vector2(350, 208)]},

	# --- 3. sütun
	"gecit": {"yer": Vector2i(3, 0), "yollar": ["in", "sazlik", "kovuk"], "tip": TIP.SAVAS, "ad": "Tilki Geçidi",
		"dalgalar": [{"kara_tilki": 2, "kormos": 2}, {"kizil_albis": 1, "kormos": 4}, {"kara_tilki": 2, "sari_albis": 1}],
		"duzenler": ["kanatlar", "kapilar", "dagik"],
		"agaclar": [["cam", Vector2(232, 240)], ["kayin", Vector2(352, 234)]],
		"tuzaklar": [Vector2(270, 262), Vector2(396, 262), Vector2(200, 206)]},
	"kovuk": {"yer": Vector2i(3, 1), "yollar": ["", "", ""], "tip": TIP.KIYRA, "ad": "Kayın Kovuğu", "nesne": Vector2(290, 152),
		"agaclar": [["kayin", Vector2(222, 220)], ["kayin", Vector2(358, 220)], ["kayin", Vector2(238, 244)], ["kayin", Vector2(342, 244)]],
		"kesif": [NIS_SOL, NIS_ON]},
	"pinar": {"yer": Vector2i(3, 2), "yollar": ["sazlik", "kor", ""], "tip": TIP.SAVAS, "ad": "Sarı Pınar",
		"dalgalar": [{"sari_albis": 1, "kormos": 3}, {"sari_albis": 1, "kizil_albis": 1}, {"kormos": 7}],
		"duzenler": ["dagik", "kanatlar", "kusatma"],
		"agaclar": [["sogut", Vector2(226, 226)], ["kayin", Vector2(410, 214)]],
		"dere": "dogu",
		"tarafsizlar": [{"tur": VARLIK.YAYUCI, "konum": Vector2(380, 140)}]},

	# --- 4. sütun
	"in": {"yer": Vector2i(4, 0), "yollar": ["ocak", "sunak2", ""], "tip": TIP.ELIT, "ad": "Karanlık Çakal İni",
		"dalgalar": [{"kormos": 5}, {"kara_albis": 1, "kormos": 2}],
		"duzenler": ["kusatma", "kapilar"],
		"agaclar": [["cam", Vector2(400, 216)], ["cam", Vector2(204, 210)]],
		"kesif": [NIS_ON]},
	"sazlik": {"yer": Vector2i(4, 1), "yollar": ["sunak2", "sirt", ""], "tip": TIP.SAVAS, "ad": "Sazlık",
		"dalgalar": [{"kormos": 5}, {"sari_albis": 1, "kara_tilki": 1, "kormos": 2}],
		"duzenler": ["kusatma", "nisler"],
		"agaclar": [["sogut", Vector2(214, 222)], ["sogut", Vector2(366, 222)]],
		"dere": "guney",
		"kesif": [NIS_SOL]},
	"kor": {"yer": Vector2i(4, 2), "yollar": ["sirt", "", ""], "tip": TIP.OCAK, "ad": "Kor Ocağı", "nesne": Vector2(190, 214),
		"agaclar": [["cam", Vector2(372, 236)]], "kesif": [NIS_ON]},

	# --- 5. sütun
	"ocak": {"yer": Vector2i(5, 0), "yollar": ["nehir", "", "kiyra"], "tip": TIP.OCAK, "nesne": Vector2(190, 214),
		"agaclar": [["kayin", Vector2(380, 236)]]},
	"sunak2": {"yer": Vector2i(5, 1), "yollar": ["nehir", "kurgan", ""], "tip": TIP.SUNAK, "nesne": Vector2(290, 216),
		"agaclar": [["cam", Vector2(204, 212)]], "kesif": [NIS_ON]},
	"sirt": {"yer": Vector2i(5, 2), "yollar": ["kurgan", "", ""], "tip": TIP.ELIT, "ad": "Kara Sırt",
		"dalgalar": [{"kara_tilki": 1, "kormos": 4}, {"kara_albis": 1, "kizil_albis": 1}],
		"duzenler": ["kanatlar", "kapilar"],
		"agaclar": [["cam", Vector2(226, 224)], ["cam", Vector2(354, 224)]],
		"tuzaklar": [Vector2(262, 262)]},

	# --- 6. sütun
	"nehir": {"yer": Vector2i(6, 0), "yollar": ["kiyra", "yuva", "taslar"], "tip": TIP.SAVAS, "ad": "Nehir Kıyısı",
		"dalgalar": [{"sari_albis": 1, "kormos": 3}, {"kizil_albis": 2, "kormos": 2}, {"kara_tilki": 1, "sari_albis": 1, "kormos": 3}],
		"duzenler": ["hat", "kanatlar", "kusatma"],
		"agaclar": [["sogut", Vector2(210, 214)], ["sogut", Vector2(378, 214)]],
		"dere": "nehir",
		"tarafsizlar": [{"tur": VARLIK.AK_GEYIK, "konum": Vector2(210, 150)}]},
	"taslar": {"yer": Vector2i(6, 1), "yollar": ["yuva", "", ""], "tip": TIP.KIYRA, "ad": "Sessiz Taşlar", "nesne": Vector2(290, 152),
		"agaclar": [["sogut", Vector2(210, 226)], ["kayin", Vector2(372, 226)]], "kesif": [NIS_SOL]},
	"kurgan": {"yer": Vector2i(6, 2), "yollar": ["koz", "yuva", "taslar"], "tip": TIP.SAVAS, "ad": "Taş Kurganlar",
		"dalgalar": [{"kara_tilki": 1, "kormos": 4}, {"kizil_albis": 1, "sari_albis": 1, "kormos": 2}, {"kara_tilki": 2, "kormos": 3}],
		"duzenler": ["nisler", "kapilar", "kusatma"],
		"agaclar": [["kayin", Vector2(238, 216)], ["cam", Vector2(382, 232)]],
		"tuzaklar": [Vector2(232, 260), Vector2(350, 258)],
		"kesif": [NIS_SOL]},

	# --- 7. sütun
	"kiyra": {"yer": Vector2i(7, 0), "yollar": ["izler", "", ""], "tip": TIP.KIYRA, "nesne": Vector2(290, 152),
		"agaclar": [["kayin", Vector2(214, 222)], ["kayin", Vector2(366, 222)]]},
	"yuva": {"yer": Vector2i(7, 1), "yollar": ["izler", "", ""], "tip": TIP.SAVAS, "ad": "Tilki Yuvası",
		"dalgalar": [{"kara_tilki": 3}, {"kara_tilki": 1, "sari_albis": 1, "kormos": 3}],
		"duzenler": ["nisler", "kusatma"],
		"agaclar": [["kayin", Vector2(222, 218)], ["kayin", Vector2(246, 240)], ["cam", Vector2(372, 226)]],
		"tuzaklar": [Vector2(200, 238), Vector2(330, 236)],
		"kesif": [NIS_ON]},
	"koz": {"yer": Vector2i(7, 2), "yollar": ["izler", "", ""], "tip": TIP.OCAK, "ad": "Son Köz", "nesne": Vector2(190, 214),
		"agaclar": [["sogut", Vector2(382, 230)]], "kesif": [NIS_SOL]},

	# --- 8. sütun: kollar burada birleşir
	"izler": {"yer": Vector2i(8, 1), "yollar": ["kiyand", "", ""], "tip": TIP.SAVAS, "ad": "Boynuz İzleri",
		"dalgalar": [{"kormos": 5, "kara_tilki": 1}, {"kizil_albis": 1, "sari_albis": 1, "kormos": 2}, {"kara_tilki": 2, "kizil_albis": 1, "kormos": 3}],
		"duzenler": ["kapilar", "kanatlar", "kusatma"],
		"agaclar": [["kayin", Vector2(226, 220)], ["cam", Vector2(368, 240)]],
		"tuzaklar": [Vector2(250, 260), Vector2(420, 232)],
		"kesif": [NIS_SOL]},

	# Kutsal ağaç arenanın ortasındaki taş sunağın üstündedir (Engeller/Sunak ile aynı yer);
	# dört yanında Kıyand'ın hücumunu okuyacak açık koridorlar kalır.
	"kiyand": {"yer": Vector2i(9, 1), "yollar": ["", "", ""], "tip": TIP.BOSS,
		"agac": Vector2(290, 185), "geyik": Vector2(262, 224), "boss": Vector2(400, 238)},
}

## Koy Yılı'nda bu oda İpek Kervanı, Luu Yılı'nda Luu Tüccarı olur (yer ve yollar aynı kalır).
const KERVAN_YERI := "cukur"
const KERVAN_ODASI := {"tip": TIP.KERVAN, "nesne": Vector2(215, 235)}
const LUU_YERI := "sunak2"
const LUU_ODASI := {"tip": TIP.LUU, "nesne": Vector2(215, 235)}


## Her savaş ve elit odasının sonuna eklenen dalgalar (sütuna göre sırayla): testçiler Kat 1'i
## 5 dakikada bitirdiği için odalar uzatıldı.
const EK_DALGALAR := [{"kormos": 4, "kara_tilki": 1}, {"kizil_albis": 1, "kormos": 4}, {"sari_albis": 1, "kara_tilki": 2}, {"kizil_albis": 1, "sari_albis": 1, "kormos": 3}]


## İçerikleri kendi arasında karışan odalar: zorluk yavaş artsın diye yalnız komşu sütunlar.
## Kovuk (çıkmaz patika), ilk oda, son iki oda yerinde kalır.
const GRUPLAR := [["koru", "taslik", "sunak", "cukur"], ["gecit", "pinar", "in", "sazlik", "kor"], ["ocak", "sunak2", "sirt", "nehir", "taslar", "kurgan"], ["kiyra", "yuva", "koz"]]


## Yıla göre uyarlanmış, değiştirilebilir harita. tohum: HaritaKaristir (0: karışmaz).
static func kur(koy_yili: bool, luu_yili: bool, tohum := 0) -> Dictionary:
	var h := ODALAR.duplicate(true)
	HaritaKaristir.karistir(h, tohum, GRUPLAR)
	for id in h:
		if h[id].has("dalgalar"):
			var sutun: int = h[id]["yer"].x
			h[id]["dalgalar"].append(EK_DALGALAR[sutun % EK_DALGALAR.size()].duplicate())
	for d in [[koy_yili, KERVAN_YERI, KERVAN_ODASI], [luu_yili, LUU_YERI, LUU_ODASI]]:
		if d[0]:
			var yeni: Dictionary = (d[2] as Dictionary).duplicate(true)
			yeni["yer"] = h[d[1]]["yer"]
			yeni["yollar"] = h[d[1]]["yollar"]
			h[d[1]] = yeni
	return h


## Hep sağ kemerden gidilen yol (testler ve ölçüm için).
static func ana_yol() -> Array[String]:
	var yol: Array[String] = []
	var id := BASLANGIC
	while id != "":
		yol.append(id)
		id = ODALAR[id]["yollar"][0]
	return yol
