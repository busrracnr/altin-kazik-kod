class_name KatHud
extends CanvasLayer
## Kat içi arayüz (scenes/arayuz/kat_hud.tscn). Oyun mantığı içermez; kat sahnesi besler.
##
##   sol üst   : can çubuğu; Kut, Akça, düşman ve dost sayısı simgeyle; altında EsyaCubugu
##   üst orta  : GokSeridi, mesaj, gök kartı
##   sağ üst   : HaritaGostergesi (yanında Duraklat düğmesi), altında "Saraydan haber" kartı
##   alt       : boss canı, DavulGostergesi

const KENAR := 10.0
const ALTIN := Color(1.0, 0.86, 0.42)
const KUT_DOKU := preload("res://assets/kat1/yeni/kut.png")
## Sağ üst köşe duraklatma düğmesinindir (duraklat.gd); harita onun soluna geçer.
const DURAKLAT_YERI := 34.0

var harita := HaritaGostergesi.new()
var davul := DavulGostergesi.new()
var serit := GokSeridi.new()
var gok_karti := BilgiKarti.new()
var saray_karti := BilgiKarti.new()
var esyalar := EsyaCubugu.new()
var _can_cubugu: SoulsCubugu
var _can_yazi: Label
var _kut_yazi: Label
var _akca_yazi: Label
var _dusman_yazi: Label
var _dost_yazi: Label
var _boss_cubugu: SoulsCubugu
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
	_can_cubugu = SoulsCubugu.new(Vector2(112, 8))
	_can_cubugu.name = "CanCubugu"
	_can_cubugu.position = Vector2(KENAR + 6.0, 9)
	add_child(_can_cubugu)
	_can_yazi = _yazi("CanYazisi", 8)
	_can_yazi.position = Vector2(4, -1)
	_can_yazi.modulate.a = 0.9
	_can_cubugu.add_child(_can_yazi)

	var satir := HBoxContainer.new()
	satir.name = "Kaynaklar"
	satir.mouse_filter = Control.MOUSE_FILTER_IGNORE
	satir.position = Vector2(KENAR, 23)
	satir.add_theme_constant_override("separation", 3)
	add_child(satir)
	var kut := TextureRect.new()
	kut.texture = KUT_DOKU
	kut.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	kut.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	kut.mouse_filter = Control.MOUSE_FILTER_IGNORE
	satir.add_child(kut)
	_kut_yazi = _yazi("KutYazisi", 10)
	_kut_yazi.add_theme_color_override("font_color", Color(0.6, 0.92, 1.0))
	satir.add_child(_kut_yazi)
	_akca_yazi = _simgeli(satir, "AkcaYazisi", PikselSimge.AKCA, ALTIN)
	_dusman_yazi = _simgeli(satir, "DusmanYazisi", PikselSimge.KAFATASI, Color(1.0, 0.66, 0.58))
	_dost_yazi = _simgeli(satir, "DostYazisi", PikselSimge.PATI, Color(0.66, 1.0, 0.68))


## Satıra "simge + sayı" ekler; sayı sıfırken ikisi birden gizlenir (_simge_goster).
func _simgeli(satir: HBoxContainer, ad: String, harita_: Array, renk: Color) -> Label:
	var bosluk := Control.new()
	bosluk.custom_minimum_size = Vector2(5, 0)
	satir.add_child(bosluk)
	satir.add_child(PikselSimge.new(harita_, renk))
	var l := _yazi(ad, 10)
	l.add_theme_color_override("font_color", renk)
	satir.add_child(l)
	_simge_goster(l, false)
	return l


func _simge_goster(l: Label, acik: bool) -> void:
	for k in 3:
		(l.get_parent().get_child(l.get_index() - k) as Control).visible = acik


func _esyalari_kur() -> void:
	esyalar.name = "EsyaCubugu"
	esyalar.position = Vector2(KENAR, 43)
	add_child(esyalar)


func _ust_ortayi_kur() -> void:
	serit.name = "GokSeridi"
	add_child(serit)
	_ustte_ortala(serit, serit.custom_minimum_size, 4)

	# Mesajın arkasında iki yana sönen koyu bir şerit: düz yazı gibi durmasın.
	_mesaj = _yazi("MesajYazisi", 12)
	_ustte_ortala(_mesaj, Vector2(236, 20), 56)
	_mesaj.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_mesaj.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_mesaj.add_theme_color_override("font_color", ALTIN)
	_mesaj.add_theme_stylebox_override("normal", _mesaj_seridi())
	_mesaj.visible = false
	add_child(_mesaj)

	gok_karti.name = "GokKarti"
	gok_karti.custom_minimum_size = Vector2(190, 0)
	_ustte_ortala(gok_karti, Vector2(190, 32), 84)
	add_child(gok_karti)


func _mesaj_seridi() -> StyleBoxTexture:
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.3, 0.7, 1.0])
	g.colors = PackedColorArray([Color(0.03, 0.02, 0.04, 0.0), Color(0.03, 0.02, 0.04, 0.8), Color(0.03, 0.02, 0.04, 0.8), Color(0.03, 0.02, 0.04, 0.0)])
	var d := GradientTexture2D.new()
	d.gradient = g
	d.width = 128
	d.height = 4
	var s := StyleBoxTexture.new()
	s.texture = d
	s.content_margin_top = 1.0
	s.content_margin_bottom = 1.0
	return s


func _sag_ustu_kur() -> void:
	harita.name = "KatHaritasi"
	add_child(harita)
	_saga_yasla(harita, harita.custom_minimum_size, 6, DURAKLAT_YERI)
	saray_karti.name = "SarayKarti"
	saray_karti.custom_minimum_size = Vector2(160, 0)
	_saga_yasla(saray_karti, Vector2(160, 40), 66)
	add_child(saray_karti)


func _alti_kur() -> void:
	davul.name = "DavulGostergesi"
	add_child(davul)
	var b := davul.custom_minimum_size
	_alta_ortala(davul, b, 4.0)

	# Boss çubuğu altta, davulun üstünde: geniş, adı üzerinde.
	_boss_cubugu = SoulsCubugu.new(Vector2(220, 7), Color(0.7, 0.1, 0.1))
	_boss_cubugu.name = "BossCubugu"
	_boss_cubugu.max_value = 100.0
	_alta_ortala(_boss_cubugu, Vector2(220, 7), b.y + 9.0)
	add_child(_boss_cubugu)
	_boss_yazi = _yazi("BossYazisi", 12)
	_boss_yazi.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_alta_ortala(_boss_yazi, Vector2(220, 15), b.y + 20.0)
	add_child(_boss_yazi)
	boss_goster(false)


func _alta_ortala(c: Control, boyut: Vector2, alttan: float) -> void:
	c.anchor_left = 0.5
	c.anchor_right = 0.5
	c.anchor_top = 1.0
	c.anchor_bottom = 1.0
	c.offset_left = -boyut.x * 0.5
	c.offset_right = boyut.x * 0.5
	c.offset_top = -boyut.y - alttan
	c.offset_bottom = -alttan


func _ustte_ortala(c: Control, boyut: Vector2, y: float) -> void:
	c.anchor_left = 0.5
	c.anchor_right = 0.5
	c.offset_left = -boyut.x * 0.5
	c.offset_right = boyut.x * 0.5
	c.offset_top = y
	c.offset_bottom = y + boyut.y
	c.grow_horizontal = Control.GROW_DIRECTION_BOTH


func _saga_yasla(c: Control, boyut: Vector2, y: float, sagdan := 0.0) -> void:
	c.anchor_left = 1.0
	c.anchor_right = 1.0
	c.offset_left = -boyut.x - KENAR - sagdan
	c.offset_right = -KENAR - sagdan
	c.offset_top = y
	c.offset_bottom = y + boyut.y
	c.grow_horizontal = Control.GROW_DIRECTION_BEGIN


func _yazi(ad: String, boyut: int) -> Label:
	var l := Label.new()
	l.name = ad
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_font_size_override("font_size", boyut)
	l.add_theme_color_override("font_color", Color(1.0, 0.97, 0.88))
	l.add_theme_color_override("font_outline_color", Color(0.02, 0.03, 0.07, 0.95))
	l.add_theme_constant_override("outline_size", 3)
	return l


# ---------------------------------------------------------------- güncelleme

## akca < 0: gösterge gizli (Luu Yılı değil).
func durum_ayarla(can: int, azami: int, kut: int, akca: int) -> void:
	_can_cubugu.max_value = maxi(azami, 1)
	# Souls'taki gibi: azami can arttıkça çubuk uzar.
	_can_cubugu.size.x = clampf(110.0 + (azami - 20) * 3.0, 70.0, 170.0)
	_can_yazi.position.x = _can_cubugu.size.x + 12.0
	_can_cubugu.value = can
	_can_yazi.text = "%d / %d" % [can, azami]
	_kut_yazi.text = str(kut)
	_simge_goster(_akca_yazi, akca >= 0)
	_akca_yazi.text = str(akca)


func sayac_ayarla(dusman: int, dost: int) -> void:
	_simge_goster(_dusman_yazi, dusman > 0)
	_dusman_yazi.text = str(dusman)
	_simge_goster(_dost_yazi, dost > 0)
	_dost_yazi.text = str(dost)


func boss_goster(acik: bool) -> void:
	if acik and not _boss_cubugu.visible:
		_boss_cubugu.sifirla()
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
	# Kısa bir vurguyla belirir.
	_mesaj.pivot_offset = _mesaj.size * 0.5
	_mesaj.scale = Vector2(1.12, 1.12)
	create_tween().tween_property(_mesaj, "scale", Vector2.ONE, 0.15)
	if sure > 0.0:
		_mesaj_tween = create_tween()
		_mesaj_tween.tween_interval(sure)
		_mesaj_tween.tween_property(_mesaj, "modulate:a", 0.0, 0.5)
