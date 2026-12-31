extends Control
## Çizim gezisi (SCRUM-32, deneme): eşya simgeleri ve on iki yıl hayvanı, oyundaki boyuyla (1:1).

const ESYALAR := {"kut": "Kut", "akca": "Akça", "akca_kesesi": "Akça Kesesi", "sifali_ot": "Şifalı Ot", "oguz_kargisi": "Oğuz Kargısı", "mergen_yayi": "Mergen Yayı", "kam_davulu": "Kam Davulu", "altin_kazik": "Altın Kazık", "ardic": "Ardıç", "balik_gozu": "Balık Gözü", "baykus_pencesi": "Baykuş Pençesi", "bengisu_matarasi": "Bengisu Matarası", "bereket_boncugu": "Bereket Boncuğu", "cingirak": "Çıngırak", "ejder_pulu": "Ejder Pulu", "goz_boncugu": "Göz Boncuğu", "ipek_kaftan": "İpek Kaftan", "ipek_mendil": "İpek Mendil", "kece_cizme": "Keçe Çizme", "koc_boynuzu": "Koç Boynuzu", "kugu_tuyu": "Kuğu Tüyü", "kurek_kemigi": "Kürek Kemiği", "kurt_cenesi": "Kurt Çenesi", "kurt_disi": "Kurt Dişi", "kurt_postu_eldiveni": "Kurt Postu Eldiveni", "sut_kasesi": "Süt Kâsesi", "yada_tasi": "Yada Taşı", "yildirim_carpmis_agac": "Yıldırım Çarpmış Ağaç", "yildiz_haritasi": "Yıldız Haritası", "erlik_tilsimi": "Erlik'in Tılsımı", "kafatasi_kadeh": "Kafatası Kadeh", "kara_gunes_parcasi": "Kara Güneş Parçası"}
const YILLAR := {"01_sican": "Sıçgan", "02_ud": "Ud", "03_bars": "Bars", "04_tavisgan": "Tavışgan", "05_luu": "Luu", "06_yilan": "Yılan", "07_yund": "Yunt", "08_koy": "Koy", "09_bicin": "Biçin", "10_takagu": "Takagu", "11_it": "İt", "12_tonguz": "Tonguz"}


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var zemin := ColorRect.new()
	zemin.color = Color(0.09, 0.09, 0.14)
	zemin.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(zemin)
	var orta := CenterContainer.new()
	orta.set_anchors_preset(Control.PRESET_FULL_RECT)
	orta.offset_bottom = -16
	add_child(orta)
	var dikey := VBoxContainer.new()
	dikey.add_theme_constant_override("separation", 3)
	orta.add_child(dikey)
	dikey.add_child(_izgara(ESYALAR, "res://assets/esyalar/", 11, 56))
	dikey.add_child(_izgara(YILLAR, "res://assets/esyalar/yil_hayvanlari/", 6, 90))


func _izgara(liste: Dictionary, klasor: String, sutun: int, en: int) -> GridContainer:
	var g := GridContainer.new()
	g.columns = sutun
	g.add_theme_constant_override("h_separation", 1)
	g.add_theme_constant_override("v_separation", 1)
	for ad in liste:
		var kutu := VBoxContainer.new()
		kutu.custom_minimum_size = Vector2(en, 0)
		kutu.add_theme_constant_override("separation", 0)
		var r := TextureRect.new()
		r.texture = load(klasor + ad + ".png")
		r.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
		kutu.add_child(r)
		var y := Label.new()
		y.text = liste[ad]
		y.add_theme_font_size_override("font_size", 7)
		y.add_theme_constant_override("line_spacing", -2)
		y.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		y.autowrap_mode = TextServer.AUTOWRAP_WORD
		y.custom_minimum_size = Vector2(en, 20 if klasor.ends_with("esyalar/") else 10)
		kutu.add_child(y)
		g.add_child(kutu)
	return g
