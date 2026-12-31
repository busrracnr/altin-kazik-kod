class_name GokHaritasiEkrani
extends CanvasLayer
## Uluğ Kayın'daki Gök Haritası: üç kol yıldız ve aralarındaki takımyıldızlar. Yıldıza dokununca
## sağdaki kart ne işe yaradığını ve bedelini yazar; "Yak" düğmesi Kut harcar.

signal yakildi(id: String)

const DUGUM := 44.0
const KART_ENI := 176.0
## Yıldızların gökteki yeri (0–1). Kollar aşağıdan yukarı uzanır.
const YERLER := {
	"gunes_sicakligi": Vector2(0.14, 0.88), "altin_cadir": Vector2(0.10, 0.62), "sahin_pencesi": Vector2(0.15, 0.36), "gunes_bayrak": Vector2(0.10, 0.10),
	"ay_isigi": Vector2(0.45, 0.88), "dolunay": Vector2(0.41, 0.62), "ay_golgesi": Vector2(0.46, 0.36), "ay_koca": Vector2(0.42, 0.10),
	"yildiz_bilgisi": Vector2(0.74, 0.88), "atesli_ok": Vector2(0.70, 0.62), "tavsancil_gozu": Vector2(0.75, 0.36), "uc_ok": Vector2(0.71, 0.10),
	"merkut": Vector2(0.275, 0.24), "ulker": Vector2(0.58, 0.24), "uc_maral": Vector2(0.92, 0.24),
}

var secili := "gunes_sicakligi"
var _gok: Control
var _dugumler := {}
var _kut: Label
var _simge: TextureRect
var _ad: Label
var _soz: Label
var _bedel: Label
var _yak: Button
var _zaman := 0.0
var _parlama := {}
var _tozlar: Array[Vector3] = []


func _ready() -> void:
	add_to_group("girdi_kilidi")
	layer = 25
	visible = false
	var zemin := ColorRect.new()
	zemin.color = Color(0.03, 0.04, 0.10, 0.96)
	zemin.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(zemin)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for i in 90:
		_tozlar.append(Vector3(rng.randf(), rng.randf(), rng.randf()))

	_gok = Control.new()
	_gok.set_anchors_preset(Control.PRESET_FULL_RECT)
	_gok.offset_left = 14
	_gok.offset_top = 40
	_gok.offset_right = -(KART_ENI + 22)
	_gok.offset_bottom = -10
	_gok.draw.connect(_gogu_ciz)
	_gok.resized.connect(_yerlestir)
	add_child(_gok)
	for id in GokHaritasi.YILDIZLAR:
		var b := TextureButton.new()
		b.name = id
		b.focus_mode = Control.FOCUS_NONE
		b.texture_normal = GokHaritasi.simge(id)
		b.ignore_texture_size = true
		b.stretch_mode = TextureButton.STRETCH_SCALE
		b.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		b.size = Vector2.ONE * DUGUM
		b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		b.pressed.connect(sec.bind(id))
		_gok.add_child(b)
		_dugumler[id] = b

	var baslik := _yazi(15, Color(1.0, 0.9, 0.6))
	baslik.text = "Gök Haritası"
	baslik.position = Vector2(16, 10)
	add_child(baslik)
	_kut = _yazi(13, Color(0.6, 0.95, 1.0))
	_kut.position = Vector2(140, 12)
	add_child(_kut)
	_kart_kur()


func _kart_kur() -> void:
	var kutu := PanelContainer.new()
	kutu.add_theme_stylebox_override("panel", SecimPaneli.panel_stili(Color(0.08, 0.08, 0.16, 0.97)))
	kutu.set_anchors_preset(Control.PRESET_RIGHT_WIDE)
	kutu.offset_left = -(KART_ENI + 12)
	kutu.offset_right = -12
	kutu.offset_top = 48
	kutu.offset_bottom = -12
	add_child(kutu)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	kutu.add_child(v)
	_simge = TextureRect.new()
	_simge.custom_minimum_size = Vector2(48, 48)
	_simge.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	_simge.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	v.add_child(_simge)
	_ad = _yazi(13, Color(1.0, 0.86, 0.42))
	_soz = _yazi(11, Color(0.94, 0.92, 0.86))
	_soz.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_bedel = _yazi(10, Color(0.8, 0.85, 0.95))
	for l in [_ad, _soz, _bedel]:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size.x = KART_ENI - 28
		v.add_child(l)
	_yak = _dugme("Yak", 34)
	_yak.name = "BtnYak"
	_yak.pressed.connect(yak)
	v.add_child(_yak)
	var kapat_dugmesi := _dugme("Kapat", 26)
	kapat_dugmesi.name = "BtnKapat"
	kapat_dugmesi.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	kapat_dugmesi.offset_left = -92
	kapat_dugmesi.offset_right = -12
	kapat_dugmesi.offset_top = 12
	kapat_dugmesi.offset_bottom = 38
	kapat_dugmesi.pressed.connect(kapat)
	add_child(kapat_dugmesi)


func _dugme(metin: String, boy: float) -> Button:
	var b := Button.new()
	b.text = metin
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(70, boy)
	b.add_theme_font_size_override("font_size", 12)
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	for s in [["normal", Color(0.30, 0.19, 0.08)], ["hover", Color(0.42, 0.28, 0.12)], ["pressed", Color(0.2, 0.13, 0.06)], ["disabled", Color(0.13, 0.13, 0.18)]]:
		var stil := SecimPaneli.panel_stili(s[1], Color(0.78, 0.62, 0.3) if s[0] != "disabled" else Color(0.35, 0.35, 0.42))
		stil.set_content_margin_all(4)
		b.add_theme_stylebox_override(s[0], stil)
	return b


func _yazi(boyut: int, renk: Color) -> Label:
	var l := Label.new()
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_font_size_override("font_size", boyut)
	l.add_theme_color_override("font_color", renk)
	l.add_theme_color_override("font_outline_color", Color(0.02, 0.02, 0.05))
	l.add_theme_constant_override("outline_size", 3)
	return l


func _veri() -> Node:
	return get_node_or_null("/root/OyunVerisi")


func ac() -> void:
	visible = true
	_yerlestir()
	_yenile()


func kapat() -> void:
	visible = false


func sec(id: String) -> void:
	secili = id
	_yenile()


func yak() -> void:
	if not GokHaritasi.yak(_veri(), secili):
		return
	_parlama[secili] = 1.0
	yakildi.emit(secili)
	_yenile()


func _yer(id: String) -> Vector2:
	var ic := _gok.size - Vector2.ONE * (DUGUM + 6.0)
	return (YERLER[id] * ic + Vector2.ONE * (DUGUM + 6.0) * 0.5).round()


func _yerlestir() -> void:
	for id in _dugumler:
		_dugumler[id].position = _yer(id) - Vector2.ONE * DUGUM * 0.5


func _yenile() -> void:
	var veri := _veri()
	_kut.text = "Kut  %d" % (veri.kut if veri != null else 0)
	for id in _dugumler:
		_dugumler[id].self_modulate = Color.WHITE if GokHaritasi.var_mi(veri, id) \
				else Color(0.62, 0.62, 0.72) if GokHaritasi.yolu_acik_mi(veri, id) else Color(0.25, 0.26, 0.36)
	var bilgi: Array = GokHaritasi.YILDIZLAR[secili]
	_simge.texture = GokHaritasi.simge(secili)
	_ad.text = bilgi[0]
	_soz.text = bilgi[1]
	var engel := GokHaritasi.engel(veri, secili)
	_bedel.text = engel
	_bedel.visible = engel != ""
	_yak.disabled = engel != ""
	_yak.text = "Yakıldı" if GokHaritasi.var_mi(veri, secili) else "Yak  ·  %d Kut" % GokHaritasi.bedel(secili)
	_gok.queue_redraw()


func _process(delta: float) -> void:
	if not visible:
		return
	_zaman += delta
	for id in _parlama.keys():
		_parlama[id] -= delta
		if _parlama[id] <= 0.0:
			_parlama.erase(id)
	_gok.queue_redraw()


func _gogu_ciz() -> void:
	var veri := _veri()
	for t in _tozlar:
		_gok.draw_rect(Rect2((Vector2(t.x, t.y) * _gok.size).round(), Vector2.ONE), Color(0.8, 0.88, 1.0, 0.25 + 0.35 * absf(sin(_zaman * (0.4 + t.z) + t.z * 9.0))))
	for k in GokHaritasi.KOLLAR:
		var kol: Array = GokHaritasi.KOLLAR[k]["yildizlar"]
		for i in range(1, kol.size()):
			_bag(kol[i - 1], kol[i], GokHaritasi.KOLLAR[k]["renk"], GokHaritasi.var_mi(veri, kol[i]))
	for t in GokHaritasi.TAKIMYILDIZLAR:
		for k in GokHaritasi.TAKIMYILDIZLAR[t]:
			# Üç Maral'ın Gün koluna bağı bütün göğü keser; kartında yazar.
			if not (t == "uc_maral" and k == "gun"):
				_bag(GokHaritasi.KOLLAR[k]["yildizlar"][1], t, Color(0.8, 0.7, 1.0), GokHaritasi.var_mi(veri, t))
	for id in _dugumler:
		var y := _yer(id)
		var kol := GokHaritasi.kolu(id)
		var renk: Color = GokHaritasi.KOLLAR[kol]["renk"] if kol != "" else Color(0.8, 0.7, 1.0)
		var r := DUGUM * 0.5 + 3.0
		_gok.draw_circle(y, r, Color(0.05, 0.06, 0.14))
		if GokHaritasi.var_mi(veri, id):
			_gok.draw_circle(y, r + 3.0, Color(renk, 0.16 + 0.06 * sin(_zaman * 2.5)))
			_gok.draw_arc(y, r, 0.0, TAU, 32, renk, 2.0)
		elif GokHaritasi.engel(veri, id) == "":
			_gok.draw_arc(y, r, 0.0, TAU, 32, Color(renk, 0.45 + 0.4 * absf(sin(_zaman * 3.0))), 2.0)
		else:
			_gok.draw_arc(y, r, 0.0, TAU, 32, Color(0.4, 0.42, 0.55, 0.6), 1.0)
		if id == secili:
			_gok.draw_arc(y, r + 4.0, 0.0, TAU, 32, Color(1, 1, 1, 0.9), 1.5)
		if _parlama.has(id):
			_gok.draw_arc(y, r + 40.0 * (1.0 - _parlama[id]), 0.0, TAU, 32, Color(renk, _parlama[id]), 3.0)


func _bag(a: String, b: String, renk: Color, yaniyor: bool) -> void:
	_gok.draw_line(_yer(a), _yer(b), Color(renk, 0.85) if yaniyor else Color(0.45, 0.48, 0.65, 0.35), 2.0 if yaniyor else 1.0)


func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		kapat()


func acik_mi() -> bool:
	return visible
