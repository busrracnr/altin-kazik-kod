class_name SecimPaneli
extends CanvasLayer
## Sunak / Ocak / Kıyra / Elit ödülü / Kervan / Kat sonu seçim ekranı. Kodla kurulur.
## kart_duzeni true ise seçenekler yan yana kart olur. Bütün seçenekler aynı görünür: seçimin
## Ak–Kara terazisine etkisi hiçbir renk, simge ya da sayıyla belli edilmez.
## resim verilirse (son sahneleri) ekranı kaplar, yazı kutusu altta durur.
## goster(baslik, aciklama, secenekler) → kullanıcı seçince secildi(secenek) sinyali.

signal secildi(secenek: Dictionary)

const RESIM_BELIRME := 1.6
## Resim bir süre tek başına izlenir, yazı kutusu sonra gelir.
const RESIM_IZLEME := 2.4

var _resim: TextureRect
var _orta: CenterContainer
var _kutu: PanelContainer
var _baslik: Label
var _aciklama: Label
var _liste: BoxContainer
var _secenekler: Array[Dictionary] = []


func _ready() -> void:
	add_to_group("girdi_kilidi")  # açıkken kam yürümez
	layer = 20
	visible = false
	var karartma := ColorRect.new()
	karartma.color = Color(0, 0, 0, 0.55)
	karartma.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(karartma)
	_resim = TextureRect.new()
	_resim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_resim.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_resim.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_resim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_resim)

	var orta := CenterContainer.new()
	orta.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(orta)
	_orta = orta

	_kutu = PanelContainer.new()
	_kutu.custom_minimum_size = Vector2(300, 0)
	_kutu.add_theme_stylebox_override("panel", panel_stili())
	orta.add_child(_kutu)

	var dikey := VBoxContainer.new()
	dikey.add_theme_constant_override("separation", 6)
	_kutu.add_child(dikey)

	_baslik = _yazi(14, Color(1.0, 0.86, 0.42))
	_baslik.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	dikey.add_child(_baslik)
	_aciklama = _yazi(9, Color(0.92, 0.88, 0.8))
	_aciklama.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_aciklama.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	dikey.add_child(_aciklama)
	_liste = BoxContainer.new()
	_liste.add_theme_constant_override("separation", 4)
	dikey.add_child(_liste)


static func panel_stili(zemin := Color(0.09, 0.07, 0.06, 0.95), kenar := Color(0.78, 0.62, 0.3)) -> StyleBoxFlat:
	var stil := StyleBoxFlat.new()
	stil.bg_color = zemin
	stil.border_color = kenar
	stil.set_border_width_all(2)
	stil.set_corner_radius_all(3)
	stil.content_margin_left = 12
	stil.content_margin_right = 12
	stil.content_margin_top = 10
	stil.content_margin_bottom = 10
	return stil


func goster(baslik: String, aciklama: String, secenekler: Array[Dictionary], kart_duzeni := false, resim: Texture2D = null) -> void:
	_secenekler = secenekler
	_resim.texture = resim
	_orta.anchor_top = 0.0 if resim == null else 0.7
	_kutu.visible = true
	_kutu.modulate.a = 1.0
	_kutu.custom_minimum_size.x = 300.0 if resim == null else 520.0
	if resim != null:
		_resim.modulate = Color.BLACK
		_kutu.visible = false
		_kutu.modulate.a = 0.0
		var t := create_tween()
		t.tween_property(_resim, "modulate", Color.WHITE, RESIM_BELIRME)
		t.tween_interval(RESIM_IZLEME)
		t.tween_callback(_kutu.show)
		t.tween_property(_kutu, "modulate:a", 1.0, 0.5)
	_baslik.text = baslik
	_aciklama.text = aciklama
	_aciklama.visible = aciklama != ""
	_liste.vertical = not kart_duzeni
	_liste.add_theme_constant_override("separation", 8 if kart_duzeni else 4)
	for c in _liste.get_children():
		_liste.remove_child(c)
		c.queue_free()
	for i in secenekler.size():
		var s := secenekler[i]
		var b := Button.new()
		b.name = "Secenek%d" % i
		b.focus_mode = Control.FOCUS_NONE  # Boşluk (vuruş) butona basmasın
		var alt := str(s.get("aciklama", ""))
		b.text = str(s.get("metin", "")) + ("" if alt == "" else "  —  " + alt)
		b.disabled = not bool(s.get("aktif", true))
		b.add_theme_font_size_override("font_size", 9)
		b.custom_minimum_size = Vector2(0, 22)
		if kart_duzeni:
			_karta_cevir(b, s)
		b.pressed.connect(_sec.bind(i))
		_liste.add_child(b)
	_kutu.reset_size()
	visible = true


func _karta_cevir(b: Button, s: Dictionary) -> void:
	b.text = ""
	b.custom_minimum_size = Vector2(150 if _secenekler.size() <= 3 else 134, 104)
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var zemin := Color(0.15, 0.13, 0.14)
	var kenar := Color(0.78, 0.62, 0.3)
	var renk := Color(0.95, 0.9, 0.8)
	b.add_theme_stylebox_override("normal", panel_stili(zemin, kenar))
	b.add_theme_stylebox_override("hover", panel_stili(zemin.lightened(0.12), Color(1.0, 0.86, 0.42)))
	b.add_theme_stylebox_override("pressed", panel_stili(zemin.darkened(0.15), kenar))
	var v := VBoxContainer.new()
	v.set_anchors_preset(Control.PRESET_FULL_RECT)
	v.offset_left = 8
	v.offset_right = -8
	v.offset_top = 8
	v.offset_bottom = -8
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 5)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(v)
	# Yalnız eşyaların simgesi çıkar; lütufların görünüşü Ak–Kara'yı ele vermesin.
	var ad := str(s.get("metin", ""))
	var simge := EsyaBilgisi.simge(ad) if EsyaBilgisi.LISTE.has(ad) else GokHaritasi.simge("tavsancil_gozu") if s.get("kimlik", "") == "yenile" else null
	if simge != null:
		var r := TextureRect.new()
		r.texture = simge
		r.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
		r.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		r.mouse_filter = Control.MOUSE_FILTER_IGNORE
		v.add_child(r)
		b.custom_minimum_size.y = 136
	for satir in [[str(s.get("metin", "")), 11], [str(s.get("aciklama", "")), 8]]:
		if satir[0] == "":
			continue
		var l := _yazi(satir[1], renk)
		l.text = satir[0]
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		v.add_child(l)


func acik_mi() -> bool:
	return visible


## Testler ve klavye için: i. seçeneği seç.
func sec(i: int) -> void:
	_sec(i)


func _sec(i: int) -> void:
	if not visible or i < 0 or i >= _secenekler.size():
		return
	if not bool(_secenekler[i].get("aktif", true)):
		return
	visible = false
	secildi.emit(_secenekler[i])


func _yazi(boyut: int, renk: Color) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", boyut)
	l.add_theme_color_override("font_color", renk)
	l.add_theme_color_override("font_outline_color", Color(0.02, 0.02, 0.04))
	l.add_theme_constant_override("outline_size", 3)
	return l
