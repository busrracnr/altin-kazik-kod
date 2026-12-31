extends Node2D
## Çizim gezisi (SCRUM-32, deneme): Kat 2, Kat 3 (iki durak) ve yeraltı odası. Kam odada merdivenlerden
## üst katlara çıkar, istinat duvarlarından ve harita kenarından geçemez.

const K2 := "res://assets/sprites/kat2/"
const K3 := "res://assets/sprites/kat3/"
const YA := "res://assets/sprites/yeralti/"
## Haritalar üç yükseklidir. kenar: bütün katları ve merdivenleri saran yürünen alan.
## engel: içeride yürünmeyen yerler (istinat duvarı, sunak, taht). merdiven: basamaklar.
const ODALAR := {
	"kat2": {
		"resim": "res://assets/kat2/harita.png", "dogum": Vector2(688, 700),
		"kenar": [50, 580, 103, 580, 103, 398, 95, 385, 95, 335, 560, 335, 560, 370, 628, 370, 628, 222, 600, 200, 545, 196, 545, 155, 840, 155, 840, 196, 775, 200, 748, 222, 748, 370, 815, 370, 815, 335, 1280, 335, 1280, 385, 1273, 398, 1273, 580, 1325, 580, 1325, 620, 1230, 665, 1190, 700, 1020, 690, 840, 705, 822, 760, 555, 760, 545, 705, 400, 690, 340, 680, 180, 700, 100, 665, 50, 625],
		"engel": [[205, 397, 1170, 397, 1170, 580, 1105, 580, 1090, 535, 290, 535, 275, 580, 205, 580], [648, 145, 728, 145, 728, 180, 688, 194, 648, 180]],
		"merdiven": [[103, 405, 205, 405, 205, 570, 103, 570], [628, 225, 748, 225, 748, 362, 628, 362], [1170, 405, 1273, 405, 1273, 570, 1170, 570]],
		"varlik": [["Kara Neme", K2 + "kara_neme", 260, 620], ["Ay Yiyen Kurt", K2 + "ay_yiyen_kurt", 900, 630], ["Aldaçı", K2 + "aldaci", 500, 620], ["Kuğu Kız", K2 + "kugu_kiz", 960, 362], ["Celbegen", K2 + "celbegen", 450, 366]],
	},
	"kat3": {
		"resim": "res://assets/kat3/harita.png", "dogum": Vector2(688, 670), "atlar": Vector2(688, 600),
		"kenar": [100, 440, 495, 440, 495, 458, 540, 484, 612, 492, 612, 328, 115, 322, 280, 242, 440, 242, 515, 165, 530, 155, 620, 112, 755, 112, 850, 155, 862, 165, 935, 242, 1095, 242, 1260, 322, 763, 328, 763, 492, 835, 484, 882, 458, 882, 440, 1275, 440, 1278, 475, 1010, 610, 920, 655, 690, 735, 440, 660, 345, 605, 100, 475],
		"engel": [[507, 282, 582, 200, 795, 200, 870, 282, 800, 260, 578, 260], [655, 100, 720, 100, 720, 150, 688, 166, 655, 150], [570, 580, 805, 580, 805, 602, 570, 602]],
		"merdiven": [[612, 335, 763, 335, 763, 492, 612, 492], [440, 240, 515, 165, 580, 200, 505, 280], [862, 165, 935, 240, 870, 280, 797, 200]],
		"varlik": [["Yıldız Kurdu", K3 + "yildiz_kurdu", 340, 292], ["Katay Han'ın Köpeği", K3 + "katay_kopegi", 970, 540], ["Kan Yağmuru", K3 + "kan_yagmuru", 400, 540], ["Karaş Han", K3 + "karas_han", 1000, 290]],
	},
	"kardesler": {
		"ayni": "kat3",
		"varlik": [["Büyük Ağız", K3 + "yedi_kardes_1_buyuk_agiz", 260, 295], ["Uzun Kol", K3 + "yedi_kardes_2_uzun_kol", 420, 295], ["Büyücü", K3 + "yedi_kardes_3_buyucu", 280, 480], ["Duyucu", K3 + "yedi_kardes_4_duyucu", 960, 295], ["Koşucu", K3 + "yedi_kardes_5_kosucu", 1110, 295], ["Yiğit", K3 + "yedi_kardes_6_yigit", 1000, 520], ["Büyük Göz", K3 + "yedi_kardes_7_buyuk_goz", 440, 570]],
	},
	"yeralti": {
		"resim": "res://assets/yeralti/harita.png", "dogum": Vector2(688, 710), "bitiren": "Kara Sokor",
		"kenar": [150, 760, 125, 690, 165, 680, 168, 655, 180, 470, 170, 455, 140, 440, 200, 395, 330, 385, 520, 385, 520, 414, 618, 414, 618, 258, 590, 250, 335, 248, 400, 225, 560, 212, 820, 212, 960, 225, 1045, 248, 785, 250, 757, 258, 757, 414, 855, 414, 855, 385, 1050, 385, 1160, 395, 1235, 440, 1205, 455, 1196, 470, 1210, 655, 1212, 680, 1262, 700, 1265, 760],
		"engel": [[297, 456, 1085, 456, 1085, 470, 1096, 655, 1096, 678, 1040, 678, 1035, 612, 335, 612, 335, 678, 283, 678, 283, 655, 297, 470], [648, 200, 728, 200, 728, 238, 648, 238]],
		"merdiven": [[180, 475, 297, 475, 283, 650, 168, 650], [618, 270, 757, 270, 757, 408, 618, 408], [1085, 475, 1196, 475, 1210, 650, 1096, 650]],
		"varlik": [["Kara Sokor", YA + "kara_sokor", 470, 700], ["Erlik", YA + "erlik", 688, 436]],
	},
}

## Sahne açılmadan önce gezi bunu seçer.
static var secili := "kat2"
## Kam bu odaya Kara Kuş'un sırtında gelir (yer altından yükseliş).
static var kusla_gelis := false

var kam: KamOyuncu
var _kamera: Camera2D
var _kus: KaraKus
var _duyuru: Label
var _dunya: Node2D


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var bilgi: Dictionary = ODALAR[secili]
	var oda_adi: String = bilgi.get("ayni", secili)
	var oda: Dictionary = ODALAR[oda_adi]
	var doku: Texture2D = load(oda["resim"])
	var zemin := Sprite2D.new()
	zemin.texture = doku
	zemin.centered = false
	add_child(zemin)
	_dunya = Node2D.new()
	_dunya.y_sort_enabled = true
	add_child(_dunya)
	var duvar := StaticBody2D.new()
	add_child(duvar)
	_cokgen_ekle(duvar, _noktalar(oda["kenar"]), CollisionPolygon2D.BUILD_SEGMENTS)
	for e in oda["engel"]:
		_cokgen_ekle(duvar, _noktalar(e), CollisionPolygon2D.BUILD_SOLIDS)
	if oda.has("atlar"):
		_resim_ekle("res://assets/kat3/iki_at.png", oda["atlar"])
	for v in bilgi["varlik"]:
		var varlik := GeziVarligi.new()
		varlik.ad = v[0]
		varlik.guresci = v[0] == "Kuğu Kız"
		varlik.kareler = load(v[1] + ".tres")
		varlik.position = Vector2(v[2], v[3])
		_dunya.add_child(varlik)
		if v[0] == bilgi.get("bitiren", ""):
			varlik.dirilir = false
			varlik.dustu.connect(_kat_bitti)
	var veri := get_node_or_null("/root/OyunVerisi")
	var erkek := veri != null and String(veri.secili_karakter).begins_with("Erkek")
	kam = (load("res://scenes/erkekkarakter.tscn" if erkek else "res://scenes/kadınkarakter.tscn") as PackedScene).instantiate()
	kam.savas_acik = true
	kam.position = oda["dogum"]
	_dunya.add_child(kam)
	var merdiven := Merdiven.new()
	merdiven.kam = kam
	for m in oda["merdiven"]:
		merdiven.basamaklar.append(_noktalar(m))
	add_child(merdiven)
	_kamera = Camera2D.new()
	_kamera.limit_left = 0
	_kamera.limit_top = 0
	_kamera.limit_right = doku.get_width()
	_kamera.limit_bottom = doku.get_height()
	_kamera.position_smoothing_enabled = true
	_kamera.position_smoothing_speed = 6.0
	_kamera.position = kam.position
	add_child(_kamera)
	_duyuruyu_kur()
	if bilgi.has("bitiren"):
		_duyuru.text = "Yer altından çıkmak için %s'u yen" % bilgi["bitiren"]
	if kusla_gelis:
		kusla_gelis = false
		_kus = KaraKus.new()
		_dunya.add_child(_kus)
		_duyuru.text = "Kat 3: Altın Kazık"
		_kus.birak(kam, oda["dogum"])
		await get_tree().create_timer(4.0).timeout
		_duyuru.text = ""


func _duyuruyu_kur() -> void:
	var katman := CanvasLayer.new()
	add_child(katman)
	_duyuru = Label.new()
	_duyuru.add_theme_font_size_override("font_size", 12)
	_duyuru.add_theme_color_override("font_color", Color(1.0, 0.86, 0.42))
	_duyuru.add_theme_color_override("font_outline_color", Color.BLACK)
	_duyuru.add_theme_constant_override("outline_size", 5)
	_duyuru.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	katman.add_child(_duyuru)
	_duyuru.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	_duyuru.offset_top = 14


## Yer altı tamamlandı: Kara Kuş kamın yanına iner, binince yukarı uçurur.
func _kat_bitti() -> void:
	_duyuru.text = "Yer altı tamamlandı! Kara Kuş geliyor"
	await get_tree().create_timer(1.4).timeout
	var oda: Dictionary = ODALAR[secili]
	var engeller: Array[PackedVector2Array] = []
	for e in oda["engel"]:
		engeller.append(_noktalar(e))
	_kus = KaraKus.new()
	_dunya.add_child(_kus)
	kam.etkilesim_menzili = KaraKus.BINME_MENZILI
	_kus.indi.connect(func() -> void: _duyuru.text = "Kara Kuş seni yukarı taşıyacak: yanına git, E'ye bas")
	_kus.kalkti.connect(func() -> void: get_tree().change_scene_to_file("res://scenes/deneme/kus_yukselisi.tscn"))
	_kus.gel(KaraKus.inis_yeri(kam.global_position + Vector2(110.0, 0.0), _noktalar(oda["kenar"]), engeller))


func _process(_delta: float) -> void:
	_kamera.position = kam.position


func _noktalar(d: Array) -> PackedVector2Array:
	var s := PackedVector2Array()
	for i in range(0, d.size(), 2):
		s.append(Vector2(d[i], d[i + 1]))
	return s


func _cokgen_ekle(govde: StaticBody2D, nokta: PackedVector2Array, kip: int) -> void:
	var c := CollisionPolygon2D.new()
	c.build_mode = kip as CollisionPolygon2D.BuildMode
	c.polygon = nokta
	govde.add_child(c)


func _resim_ekle(yol: String, ayak: Vector2) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = load(yol)
	s.offset.y = -s.texture.get_height() * 0.5
	s.position = ayak
	_dunya.add_child(s)
	return s
