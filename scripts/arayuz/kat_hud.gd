class_name KatHud
extends CanvasLayer
## Kat içi arayüz (scenes/arayuz/kat_hud.tscn). Oyun mantığı içermez; kat sahnesi besler.
##
##   sol üst   : can barı, Kut, (Luu Yılı) Akça, düşman / dost sayısı; yanında EsyaCubugu
##   üst orta  : GokSeridi, boss canı, mesaj, gök kartı
##   sağ üst   : HaritaGostergesi, altında "Saraydan haber" kartı
##   alt       : Oba'ya Dön · DavulGostergesi · tuş ipuçları

signal obaya_don_istendi

const KENAR := 10.0
const ALTIN := Color(1.0, 0.86, 0.42)

var harita := HaritaGostergesi.new()
var davul := DavulGostergesi.new()
var serit := GokSeridi.new()
var gok_karti := BilgiKarti.new()
var saray_karti := BilgiKarti.new()
var esyalar := EsyaCubugu.new()
var _can_cubugu: ProgressBar
var _can_yazi: Label
var _kut_yazi: Label
var _akca_yazi: Label
var _sayac_yazi: Label
var _boss_cubugu: ProgressBar
var _boss_yazi: Label
var _mesaj: Label
var _mesaj_tween: Tween


func _ready() -> void:
	_sol_ustu_kur()
	_esyalari_kur()
	_ust_ortayi_kur()
	_sag_ustu_kur()
	_alti_kur()


# ---------------------------------------------------------------- kurulum

func _sol_ustu_kur() -> void:
	_can_cubugu = _cubuk("CanCubugu", Vector2(112, 11), Color(0.78, 0.16, 0.14), Color(0.16, 0.06, 0.07, 0.92))
	_can_cubugu.position = Vector2(KENAR, 8)
	add_child(_can_cubugu)
	_can_yazi = _yazi("CanYazisi", 9)
	_can_yazi.set_anchors_preset(Control.PRESET_FULL_RECT)
	_can_yazi.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_can_yazi.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_can_cubugu.add_child(_can_yazi)

	var satir := HBoxContainer.new()
	satir.name = "Kaynaklar"
	satir.mouse_filter = Control.MOUSE_FILTER_IGNORE
	satir.position = Vector2(KENAR, 23)
	satir.add_theme_constant_override("separation", 12)
	add_child(satir)
	_kut_yazi = _yazi("KutYazisi", 10)
	_kut_yazi.add_theme_color_override("font_color", Color(0.6, 0.92, 1.0))
	satir.add_child(_kut_yazi)
	_akca_yazi = _yazi("AkcaYazisi", 10)
	_akca_yazi.add_theme_color_override("font_color", ALTIN)
	_akca_yazi.visible = false
	satir.add_child(_akca_yazi)

	_sayac_yazi = _yazi("SayacYazisi", 8)
	_sayac_yazi.position = Vector2(KENAR, 38)
	_sayac_yazi.modulate.a = 0.85
	add_child(_sayac_yazi)


func _esyalari_kur() -> void:
	esyalar.name = "EsyaCubugu"
	esyalar.position = Vector2(KENAR + 120.0, 5)
	add_child(esyalar)


func _ust_ortayi_kur() -> void:
	serit.name = "GokSeridi"
	add_child(serit)
	_ustte_ortala(serit, serit.custom_minimum_size, 4)

	_boss_yazi = _yazi("BossYazisi", 9)
	_ustte_ortala(_boss_yazi, Vector2(220, 12), 32)
	_boss_yazi.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(_boss_yazi)
	_boss_cubugu = _cubuk("BossCubugu", Vector2(220, 6), Color(0.75, 0.15, 0.12), Color(0.1, 0.05, 0.05, 0.9))
	_ustte_ortala(_boss_cubugu, Vector2(220, 6), 47)
	add_child(_boss_cubugu)
	boss_goster(false)

	_mesaj = _yazi("MesajYazisi", 12)
	_ustte_ortala(_mesaj, Vector2(300, 18), 57)
	_mesaj.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_mesaj.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_mesaj.add_theme_color_override("font_color", ALTIN)
	_mesaj.visible = false
	add_child(_mesaj)

	gok_karti.name = "GokKarti"
	gok_karti.custom_minimum_size = Vector2(190, 0)
	_ustte_ortala(gok_karti, Vector2(190, 32), 82)
	add_child(gok_karti)


func _sag_ustu_kur() -> void:
	harita.name = "KatHaritasi"
	add_child(harita)
	_saga_yasla(harita, harita.custom_minimum_size, 6)
	saray_karti.name = "SarayKarti"
	saray_karti.custom_minimum_size = Vector2(160, 0)
	_saga_yasla(saray_karti, Vector2(160, 40), 66)
	add_child(saray_karti)


func _alti_kur() -> void:
	davul.name = "DavulGostergesi"
	add_child(davul)
	var b := davul.custom_minimum_size
	davul.anchor_left = 0.5
	davul.anchor_right = 0.5
	davul.anchor_top = 1.0
	davul.anchor_bottom = 1.0
	davul.offset_left = -b.x * 0.5
	davul.offset_right = b.x * 0.5
	davul.offset_top = -b.y - 4.0
	davul.offset_bottom = -4.0

	var ipucu := _yazi("IpucuYazisi", 8)
	ipucu.text = "Vur: Boşluk / Sol tık  ·  Etkileşim: E\nYürü: WASD / Oklar  ·  I: Eşyalar  ·  Esc: Oba'ya dön"
	ipucu.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	ipucu.modulate.a = 0.75
	ipucu.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	ipucu.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	ipucu.grow_vertical = Control.GROW_DIRECTION_BEGIN
	ipucu.offset_right = -KENAR
	ipucu.offset_bottom = -KENAR
	add_child(ipucu)
	var oba := _oba_butonu_olustur()
	add_child(oba)
	if Dokunmatik.acik:
		# Telefonda alt köşeler parmaklarındır: klavye ipucu gizli, düğme sayaçların altında.
		ipucu.visible = false
		oba.anchor_top = 0.0
		oba.anchor_bottom = 0.0
		oba.offset_top = 54.0
		oba.offset_bottom = 80.0


func _ustte_ortala(c: Control, boyut: Vector2, y: float) -> void:
	c.anchor_left = 0.5
	c.anchor_right = 0.5
	c.offset_left = -boyut.x * 0.5
	c.offset_right = boyut.x * 0.5
	c.offset_top = y
	c.offset_bottom = y + boyut.y
	c.grow_horizontal = Control.GROW_DIRECTION_BOTH


func _saga_yasla(c: Control, boyut: Vector2, y: float) -> void:
	c.anchor_left = 1.0
	c.anchor_right = 1.0
	c.offset_left = -boyut.x - KENAR
	c.offset_right = -KENAR
	c.offset_top = y
	c.offset_bottom = y + boyut.y
	c.grow_horizontal = Control.GROW_DIRECTION_BEGIN


func _cubuk(ad: String, boyut: Vector2, dolu: Color, bos: Color) -> ProgressBar:
	var p := ProgressBar.new()
	p.name = ad
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.show_percentage = false
	p.step = 0.01
	p.custom_minimum_size = boyut
	p.size = boyut
	var arka := StyleBoxFlat.new()
	arka.bg_color = bos
	arka.border_color = Color(0.78, 0.62, 0.3)
	arka.set_border_width_all(1)
	arka.set_expand_margin_all(1)
	var on := StyleBoxFlat.new()
	on.bg_color = dolu
	p.add_theme_stylebox_override("background", arka)
	p.add_theme_stylebox_override("fill", on)
	return p


func _yazi(ad: String, boyut: int) -> Label:
	var l := Label.new()
	l.name = ad
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_font_size_override("font_size", boyut)
	l.add_theme_color_override("font_color", Color(1.0, 0.97, 0.88))
	l.add_theme_color_override("font_outline_color", Color(0.02, 0.03, 0.07, 0.95))
	l.add_theme_constant_override("outline_size", 3)
	return l


## Oba'daki "Geri" ile aynı dilimli buton görünümü.
func _oba_butonu_olustur() -> TextureButton:
	var btn := TextureButton.new()
	btn.name = "BtnObayaDon"
	btn.focus_mode = Control.FOCUS_NONE  # Boşluk (vuruş) butona basmasın
	for cift in [["buton_normal.png", "texture_normal"], ["buton_hover.png", "texture_hover"]]:
		var doku := load("res://" + cift[0]) as Texture2D
		if doku != null:
			var atlas := AtlasTexture.new()
			atlas.atlas = doku
			atlas.region = Rect2(0, 208, 256, 33)
			btn.set(cift[1], atlas)
	btn.ignore_texture_size = true
	btn.stretch_mode = TextureButton.STRETCH_SCALE
	btn.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	btn.custom_minimum_size = Vector2(110.0, 26.0)
	btn.anchor_top = 1.0
	btn.anchor_bottom = 1.0
	btn.offset_left = KENAR
	btn.offset_right = KENAR + 110.0
	btn.offset_top = -KENAR - 26.0
	btn.offset_bottom = -KENAR
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var l := _yazi("Label", 11)
	l.text = "Oba'ya Dön"
	l.set_anchors_preset(Control.PRESET_FULL_RECT)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	btn.add_child(l)
	btn.pressed.connect(obaya_don_istendi.emit)
	return btn


# ---------------------------------------------------------------- güncelleme

## akca < 0: gösterge gizli (Luu Yılı değil).
func durum_ayarla(can: int, azami: int, kut: int, akca: int) -> void:
	_can_cubugu.max_value = maxi(azami, 1)
	_can_cubugu.value = can
	_can_yazi.text = "%d / %d" % [can, azami]
	_kut_yazi.text = "Kut  %d" % kut
	_akca_yazi.visible = akca >= 0
	_akca_yazi.text = "Akça  %d" % akca


func sayac_ayarla(dusman: int, dost: int) -> void:
	var p: Array[String] = []
	if dusman > 0:
		p.append("Düşman: %d" % dusman)
	if dost > 0:
		p.append("Dost: %d" % dost)
	_sayac_yazi.text = "    ".join(p)


func boss_goster(acik: bool) -> void:
	_boss_cubugu.visible = acik
	_boss_yazi.visible = acik


func boss_acik_mi() -> bool:
	return _boss_cubugu.visible


func boss_ayarla(oran: float, metin: String) -> void:
	_boss_cubugu.value = oran * 100.0
	_boss_yazi.text = metin


## sure <= 0: mesaj kalıcı.
func mesaj_goster(metin: String, sure: float) -> void:
	_mesaj.text = metin
	_mesaj.visible = metin != ""
	_mesaj.modulate.a = 1.0
	if _mesaj_tween != null:
		_mesaj_tween.kill()
	if sure > 0.0:
		_mesaj_tween = create_tween()
		_mesaj_tween.tween_interval(sure)
		_mesaj_tween.tween_property(_mesaj, "modulate:a", 0.0, 0.5)
