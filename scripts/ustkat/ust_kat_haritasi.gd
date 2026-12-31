class_name UstKatHaritasi
extends RefCounted
## Kat 2, yer altı ve Kat 3'ün odaları (yalnızca veri; işleyen: UstOdaYoneticisi).
##
## Oda alanları Kat1Haritasi ile aynıdır: yer, yollar [sağ, sol, patika], tip, ad, dalgalar, duzenler,
## nesne, kesif. Ek olarak renk (haritanın o odadaki ışığı) ve atlar (Kat 3: korunacak atların canı).
## Haritalar üç yükseklidir; kenar, engel ve merdivenler GeziOdasi.ODALAR'daki çizimle aynıdır.
## Konumlar harita pikselidir ve bire bir dünyadır (olcek 1).

const TIP := OdaYoneticisi.Tip
const GeziOdasi := preload("res://scripts/deneme/gezi_odasi.gd")

const KAT2 := 2
const KAT3 := 3
const YERALTI := 20
## Terazi bu kadar Kara ise Celbegen'den sonra yol aşağı iner.
const ASAGI_YOL_ESIGI := -40

const KATLAR := {
	KAT2: {
		"harita": "kat2", "ad": "Ay Ata'nın Katı", "boss": "Celbegen", "seviye": 10,
		"giris": Vector2(688, 690),
		"kapilar": [Vector2(1000, 350), Vector2(376, 350), Vector2(1235, 622), Vector2(118, 622)],
		"donus": {0: Vector2(960, 372), 1: Vector2(416, 372), 2: Vector2(1190, 640)},
		"kandiller": [[Vector2(65, 545), Vector2(74, 598)], [Vector2(242, 545), Vector2(238, 596)], [Vector2(1133, 545), Vector2(1137, 596)], [Vector2(1310, 545), Vector2(1300, 598)], [Vector2(591, 350), Vector2(585, 384)], [Vector2(785, 350), Vector2(791, 384)]],
		"duzenler": {
			"dagik": [Vector2(420, 650), Vector2(960, 650), Vector2(560, 590), Vector2(820, 590), Vector2(300, 610), Vector2(1080, 610), Vector2(688, 560)],
			"ust": [Vector2(480, 365), Vector2(900, 365), Vector2(300, 365), Vector2(1080, 365), Vector2(688, 376)],
			"kanatlar": [Vector2(180, 620), Vector2(1190, 620), Vector2(250, 650), Vector2(1120, 650), Vector2(330, 600), Vector2(1040, 600)],
			"sunak": [Vector2(590, 178), Vector2(786, 178), Vector2(688, 300), Vector2(570, 172), Vector2(806, 172)],
		},
		"odalar": {
			"esik": {"yer": Vector2i(0, 1), "yollar": ["kum", "golge", ""], "tip": TIP.SAVAS, "ad": "Ay Eşiği",
				"dalgalar": [{"kara_neme": 3}, {"ay_yiyen_kurt": 1, "kara_neme": 2}, {"kara_neme": 4}], "duzenler": ["dagik", "ust", "kanatlar"]},
			"kum": {"yer": Vector2i(1, 0), "yollar": ["sunak", "kurtlar", ""], "tip": TIP.SAVAS, "ad": "Gümüş Kumlar", "renk": Color(0.92, 0.96, 1.0),
				"dalgalar": [{"aldaci": 2}, {"kara_neme": 3, "aldaci": 1}, {"ay_yiyen_kurt": 2, "kara_neme": 1}], "duzenler": ["ust", "dagik", "kanatlar"], "kesif": [Vector2(1262, 368)]},
			"golge": {"yer": Vector2i(1, 2), "yollar": ["kurtlar", "ocak", ""], "tip": TIP.SAVAS, "ad": "Gölge Surları", "renk": Color(0.78, 0.76, 0.95),
				"dalgalar": [{"ay_yiyen_kurt": 2}, {"kara_neme": 4}, {"ay_yiyen_kurt": 1, "aldaci": 1, "kara_neme": 2}], "duzenler": ["kanatlar", "ust", "dagik"], "kesif": [Vector2(112, 368)]},
			"sunak": {"yer": Vector2i(2, 0), "yollar": ["kuyu", "", ""], "tip": TIP.SUNAK, "ad": "Ay Sunağı", "nesne": Vector2(688, 212)},
			"kurtlar": {"yer": Vector2i(2, 1), "yollar": ["kuyu", "kugu", ""], "tip": TIP.SAVAS, "ad": "Işık Yutanlar", "renk": Color(0.85, 0.85, 1.0),
				"dalgalar": [{"ay_yiyen_kurt": 2, "kara_neme": 1}, {"ay_yiyen_kurt": 3}, {"aldaci": 2, "kara_neme": 3}], "duzenler": ["kanatlar", "ust", "dagik"]},
			"ocak": {"yer": Vector2i(2, 2), "yollar": ["kugu", "", ""], "tip": TIP.OCAK, "ad": "Kum Ocağı", "nesne": Vector2(560, 620), "kesif": [Vector2(1262, 368)]},
			"kuyu": {"yer": Vector2i(3, 0), "yollar": ["kiyra", "tutulma", ""], "tip": TIP.SAVAS, "ad": "Kuru Ay Kuyusu", "renk": Color(0.9, 0.85, 1.0),
				"dalgalar": [{"aldaci": 2, "kara_neme": 2}, {"ay_yiyen_kurt": 2, "aldaci": 1}, {"kara_neme": 5}], "duzenler": ["dagik", "sunak", "ust"]},
			"kugu": {"yer": Vector2i(3, 2), "yollar": ["tutulma", "sunak2", ""], "tip": TIP.ELIT, "ad": "Kuğu Gölü'nün Yankısı", "renk": Color(1.0, 0.98, 1.0),
				"dalgalar": [{"kara_neme": 4}, {"kugu_kiz": 1}], "duzenler": ["dagik", "sunak"]},
			"kiyra": {"yer": Vector2i(4, 0), "yollar": ["son", "", ""], "tip": TIP.KIYRA, "ad": "Ak Kayın", "nesne": Vector2(830, 620), "kesif": [Vector2(112, 368)]},
			"tutulma": {"yer": Vector2i(4, 1), "yollar": ["son", "", ""], "tip": TIP.ELIT, "ad": "Ay Kızı", "renk": Color(0.95, 0.78, 0.82),
				"dalgalar": [{"ay_yiyen_kurt": 2, "aldaci": 2}, {"kugu_kiz": 1, "kara_neme": 2}], "duzenler": ["kanatlar", "ust"]},
			"sunak2": {"yer": Vector2i(4, 2), "yollar": ["son", "", ""], "tip": TIP.SUNAK, "ad": "Batı Sunağı", "nesne": Vector2(688, 212)},
			"son": {"yer": Vector2i(5, 1), "yollar": ["ocak2", "", ""], "tip": TIP.SAVAS, "ad": "Devin Ayak İzleri", "renk": Color(0.75, 0.75, 0.92),
				"dalgalar": [{"ay_yiyen_kurt": 2, "kara_neme": 2}, {"aldaci": 2, "ay_yiyen_kurt": 1, "kara_neme": 2}, {"ay_yiyen_kurt": 3, "aldaci": 1}], "duzenler": ["ust", "kanatlar", "dagik"]},
			"ocak2": {"yer": Vector2i(6, 1), "yollar": ["celbegen", "", ""], "tip": TIP.OCAK, "ad": "Son Kor", "nesne": Vector2(560, 620)},
			"celbegen": {"yer": Vector2i(7, 1), "yollar": ["", "", ""], "tip": TIP.BOSS, "boss": Vector2(688, 545)},
		},
	},
	YERALTI: {
		"harita": "yeralti", "ad": "Erlik'in Yurdu", "boss": "Kara Sokor", "seviye": 15,
		"giris": Vector2(688, 715),
		"kapilar": [Vector2(955, 398), Vector2(421, 398), Vector2(1190, 700), Vector2(190, 700)],
		"donus": {0: Vector2(915, 425), 1: Vector2(461, 425), 2: Vector2(1140, 725)},
		"duzenler": {
			"dagik": [Vector2(420, 690), Vector2(960, 690), Vector2(560, 650), Vector2(820, 650), Vector2(330, 720), Vector2(1050, 720)],
			"ust": [Vector2(480, 430), Vector2(900, 430), Vector2(300, 420), Vector2(1080, 420), Vector2(688, 436)],
			"taht": [Vector2(570, 230), Vector2(806, 230), Vector2(480, 232), Vector2(896, 232), Vector2(688, 330)],
		},
		"odalar": {
			"dusus": {"yer": Vector2i(0, 1), "yollar": ["kok", "kemik", ""], "tip": TIP.SAVAS, "ad": "Kemik Orman",
				"dalgalar": [{"kormos": 5}, {"kara_neme": 3, "kormos": 2}, {"aldaci": 2, "kormos": 3}], "duzenler": ["dagik", "ust", "dagik"]},
			"kok": {"yer": Vector2i(1, 0), "yollar": ["sunak", "zincir", ""], "tip": TIP.SAVAS, "ad": "Ulu Kök", "renk": Color(1.0, 0.85, 0.85),
				"dalgalar": [{"kormos": 4, "aldaci": 1}, {"kara_neme": 4}, {"aldaci": 2, "kara_neme": 2}], "duzenler": ["ust", "dagik", "taht"], "kesif": [Vector2(180, 430)]},
			"kemik": {"yer": Vector2i(1, 2), "yollar": ["zincir", "sunak", ""], "tip": TIP.SAVAS, "ad": "Kemik Tarlası", "renk": Color(0.85, 0.8, 0.95),
				"dalgalar": [{"kormos": 6}, {"aldaci": 2, "kormos": 2}, {"kara_neme": 4, "aldaci": 1}], "duzenler": ["dagik", "taht", "ust"], "kesif": [Vector2(1195, 430)]},
			"sunak": {"yer": Vector2i(2, 0), "yollar": ["albis", "", ""], "tip": TIP.SUNAK, "ad": "Kara Taht", "nesne": Vector2(688, 256)},
			"zincir": {"yer": Vector2i(2, 1), "yollar": ["albis", "", ""], "tip": TIP.SAVAS, "ad": "Zincirli Ruhlar", "renk": Color(1.0, 0.75, 0.75),
				"dalgalar": [{"aldaci": 2, "kormos": 3}, {"kara_neme": 3, "aldaci": 2}, {"kormos": 7}], "duzenler": ["ust", "dagik", "dagik"]},
			"albis": {"yer": Vector2i(3, 1), "yollar": ["kor", "", ""], "tip": TIP.ELIT, "ad": "Kara Albıs'ın İni", "renk": Color(0.8, 0.75, 0.85),
				"dalgalar": [{"kormos": 5, "kara_neme": 1}, {"kara_albis": 1, "kara_neme": 2}], "duzenler": ["dagik", "ust"]},
			"kor": {"yer": Vector2i(4, 1), "yollar": ["sokor", "", ""], "tip": TIP.SAVAS, "ad": "Kor Yarıkları", "renk": Color(1.0, 0.9, 0.8),
				"dalgalar": [{"kara_neme": 4}, {"aldaci": 3, "kormos": 2}, {"kara_neme": 3, "aldaci": 2, "kormos": 2}], "duzenler": ["taht", "ust", "dagik"]},
			"sokor": {"yer": Vector2i(5, 1), "yollar": ["", "", ""], "tip": TIP.BOSS, "boss": Vector2(688, 640)},
		},
	},
	KAT3: {
		"harita": "kat3", "ad": "Altın Kazık", "boss": "Yedi Kardeş", "seviye": 19,
		"giris": Vector2(688, 660),
		"kapilar": [Vector2(1010, 452), Vector2(366, 452), Vector2(1185, 462), Vector2(190, 462)],
		"donus": {0: Vector2(970, 490), 1: Vector2(406, 490), 2: Vector2(1130, 480)},
		"duzenler": {
			"dagik": [Vector2(440, 580), Vector2(940, 580), Vector2(520, 630), Vector2(860, 630), Vector2(330, 540), Vector2(1050, 540)],
			"ust": [Vector2(340, 292), Vector2(1030, 292), Vector2(450, 300), Vector2(920, 300), Vector2(688, 310)],
			"kanatlar": [Vector2(220, 490), Vector2(1150, 490), Vector2(290, 530), Vector2(1080, 530), Vector2(260, 300), Vector2(1110, 300)],
			"kazik": [Vector2(610, 180), Vector2(766, 180), Vector2(560, 175), Vector2(816, 175), Vector2(688, 310)],
		},
		"odalar": {
			"kapi": {"yer": Vector2i(0, 1), "yollar": ["yildiz", "bulut", ""], "tip": TIP.SAVAS, "ad": "Göğün Kapısı", "atlar": 26,
				"dalgalar": [{"yildiz_kurdu": 3}, {"kan_yagmuru": 2, "yildiz_kurdu": 1}, {"yildiz_kurdu": 4}], "duzenler": ["kanatlar", "ust", "kanatlar"]},
			"yildiz": {"yer": Vector2i(1, 0), "yollar": ["sunak", "kopek", ""], "tip": TIP.SAVAS, "ad": "Yıldız Yolu", "renk": Color(0.9, 0.92, 1.0),
				"dalgalar": [{"katay_kopegi": 1, "kan_yagmuru": 1}, {"kan_yagmuru": 3}, {"katay_kopegi": 2}], "duzenler": ["dagik", "ust", "dagik"], "kesif": [Vector2(1200, 308)]},
			"bulut": {"yer": Vector2i(1, 2), "yollar": ["kopek", "ocak", ""], "tip": TIP.SAVAS, "ad": "Kızıl Bulut", "renk": Color(1.0, 0.86, 0.86),
				"dalgalar": [{"kan_yagmuru": 3}, {"katay_kopegi": 1, "kan_yagmuru": 2}, {"kan_yagmuru": 2, "katay_kopegi": 1}], "duzenler": ["ust", "dagik", "kazik"], "kesif": [Vector2(176, 308)]},
			"sunak": {"yer": Vector2i(2, 0), "yollar": ["kan", "karas", ""], "tip": TIP.SUNAK, "ad": "Kazığın Dibi", "nesne": Vector2(688, 184)},
			"kopek": {"yer": Vector2i(2, 1), "yollar": ["kan", "karas", ""], "tip": TIP.SAVAS, "ad": "Katay Han'ın Avlusu", "renk": Color(1.0, 0.95, 0.85),
				"dalgalar": [{"katay_kopegi": 2}, {"katay_kopegi": 1, "kan_yagmuru": 2}, {"katay_kopegi": 3}], "duzenler": ["dagik", "kanatlar", "ust"]},
			"ocak": {"yer": Vector2i(2, 2), "yollar": ["karas", "", ""], "tip": TIP.OCAK, "ad": "Gök Ocağı", "nesne": Vector2(470, 560)},
			"kan": {"yer": Vector2i(3, 0), "yollar": ["kiyra", "atlar", ""], "tip": TIP.SAVAS, "ad": "Kan Yağmuru", "renk": Color(1.0, 0.76, 0.78),
				"dalgalar": [{"kan_yagmuru": 3}, {"yildiz_kurdu": 2, "kan_yagmuru": 2}, {"katay_kopegi": 1, "kan_yagmuru": 3}], "duzenler": ["ust", "kanatlar", "dagik"], "atlar": 26},
			"karas": {"yer": Vector2i(3, 2), "yollar": ["atlar", "", ""], "tip": TIP.ELIT, "ad": "Karaş Han'ın Gölgesi", "renk": Color(0.78, 0.76, 0.9),
				"dalgalar": [{"katay_kopegi": 1, "kan_yagmuru": 2}, {"karas_han": 1}], "duzenler": ["dagik", "kazik"]},
			"kiyra": {"yer": Vector2i(4, 0), "yollar": ["ocak2", "", ""], "tip": TIP.KIYRA, "ad": "Göğün Kayını", "nesne": Vector2(470, 560)},
			"atlar": {"yer": Vector2i(4, 1), "yollar": ["ocak2", "", ""], "tip": TIP.SAVAS, "ad": "Ak Boz ile Kök Boz", "atlar": 30,
				"dalgalar": [{"yildiz_kurdu": 4}, {"yildiz_kurdu": 3, "katay_kopegi": 1}, {"yildiz_kurdu": 5}], "duzenler": ["kanatlar", "dagik", "kanatlar"]},
			"ocak2": {"yer": Vector2i(5, 1), "yollar": ["kardesler", "", ""], "tip": TIP.OCAK, "ad": "Son Ocak", "nesne": Vector2(470, 560)},
			"kardesler": {"yer": Vector2i(6, 1), "yollar": ["", "", ""], "tip": TIP.BOSS, "atlar": 40},
		},
	},
}


## İçerikleri kendi arasında karışan odalar (HaritaKaristir). Atlı odalar yerinde kalır.
const GRUPLAR := {
	KAT2: [["kum", "golge", "sunak", "kurtlar", "ocak"], ["kuyu", "kugu", "kiyra", "tutulma", "sunak2"]],
	YERALTI: [["kok", "kemik", "sunak", "zincir"]],
	KAT3: [["yildiz", "bulut", "sunak", "kopek", "ocak"], ["karas", "kiyra"]],
}


static func harita_verisi(kat: int) -> Dictionary:
	return GeziOdasi.ODALAR[KATLAR[kat]["harita"]]


static func noktalar(d: Array) -> PackedVector2Array:
	var s := PackedVector2Array()
	for i in range(0, d.size(), 2):
		s.append(Vector2(d[i], d[i + 1]))
	return s


static func baslangic(kat: int) -> String:
	return KATLAR[kat]["odalar"].keys()[0]


static func sutun_sayisi(kat: int) -> int:
	var n := 0
	for o in KATLAR[kat]["odalar"].values():
		n = maxi(n, o["yer"].x + 1)
	return n
