class_name EsyaCubugu
extends Button
## Can çubuğunun yanında kamın topladığı eşyalar, lütuflar ve yetenekler. Yeni gelen parlar; dokununca
## (ya da I tuşuyla) oyun durur ve her birinin ne yaptığını yazan liste açılır.
## Nazar Boncuğu'nun köşesinde kalan darbe yazar; bu odada koruması harcandıysa soluktur.

const KUTU := 26.0
const SIMGE := 24.0
const YENI_SURESI := 1.6

var _esyalar: Array[Dictionary] = []
var _yeni: Dictionary = {}
var _sutun := 4
var _liste: CanvasLayer


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	focus_mode = Control.FOCUS_NONE
	flat = true
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	for s in ["normal", "hover", "pressed", "focus", "disabled"]:
		add_theme_stylebox_override(s, StyleBoxEmpty.new())
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	pressed.connect(ac)


func _process(delta: float) -> void:
	for ad in _yeni.keys():
		_yeni[ad] -= delta
		if _yeni[ad] <= 0.0:
			_yeni.erase(ad)
	var simdi := EsyaBilgisi.ustundekiler(get_node_or_null("/root/OyunVerisi"))
	if simdi != _esyalar:
		for o in simdi:
			if not _esyalar.any(func(e: Dictionary) -> bool: return e["ad"] == o["ad"] and e["adet"] >= o["adet"]):
				_yeni[o["ad"]] = YENI_SURESI
		_esyalar = simdi
	visible = not _esyalar.is_empty()
	# Sağında gök şeridi durur: oraya kadar kaç simge sığarsa.
	_sutun = maxi(int((get_viewport_rect().size.x * 0.5 - 80.0 - position.x) / KUTU), 3)
	@warning_ignore("integer_division")
	var satir := (_esyalar.size() + _sutun - 1) / _sutun
	size = Vector2(mini(_esyalar.size(), _sutun), satir) * KUTU
	queue_redraw()


func yer(i: int) -> Vector2:
	@warning_ignore("integer_division")
	return Vector2(i % _sutun, i / _sutun) * KUTU


func _draw() -> void:
	var veri := get_node_or_null("/root/OyunVerisi")
	var f := get_theme_default_font()
	for i in _esyalar.size():
		var ad: String = _esyalar[i]["ad"]
		var kose := yer(i)
		var parla := clampf(_yeni.get(ad, 0.0) / YENI_SURESI, 0.0, 1.0)
		var buyu := 1.0 + 0.7 * parla * absf(sin(parla * 9.0))
		draw_rect(Rect2(kose, Vector2.ONE * (KUTU - 2.0)), Color(0.06, 0.05, 0.08, 0.72).lerp(Color(0.85, 0.65, 0.25, 0.9), parla))
		draw_rect(Rect2(kose, Vector2.ONE * (KUTU - 2.0)), Color(0.78, 0.62, 0.3, 0.8), false, 1.0)
		var soluk: bool = ad == "Nazar Boncuğu" and veri != null and not veri.nazar_hazir
		var b := Vector2.ONE * SIMGE * buyu
		draw_texture_rect(EsyaBilgisi.simge(ad), Rect2(kose + Vector2.ONE * SIMGE * 0.5 - b * 0.5, b), false, Color(0.55, 0.55, 0.6, 0.8) if soluk else Color.WHITE)
		var rozet: String = _esyalar[i]["rozet"]
		if rozet != "":
			var p := kose + Vector2(0, KUTU - 3.0)
			draw_string_outline(f, p, rozet, HORIZONTAL_ALIGNMENT_RIGHT, KUTU - 3.0, 9, 4, Color.BLACK)
			draw_string(f, p, rozet, HORIZONTAL_ALIGNMENT_RIGHT, KUTU - 3.0, 9, Color(1.0, 0.95, 0.75))


func acik_mi() -> bool:
	return _liste != null


func ac() -> void:
	if acik_mi():
		kapat()
		return
	if _esyalar.is_empty() or get_tree().paused:
		return
	get_tree().paused = true
	_liste = CanvasLayer.new()
	_liste.layer = 30
	_liste.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_liste)
	var karartma := ColorRect.new()
	karartma.color = Color(0, 0, 0, 0.6)
	karartma.set_anchors_preset(Control.PRESET_FULL_RECT)
	karartma.gui_input.connect(func(o: InputEvent) -> void:
		if o is InputEventMouseButton and o.pressed:
			kapat())
	_liste.add_child(karartma)
	var orta := CenterContainer.new()
	orta.set_anchors_preset(Control.PRESET_FULL_RECT)
	orta.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_liste.add_child(orta)
	var kutu := PanelContainer.new()
	kutu.add_theme_stylebox_override("panel", SecimPaneli.panel_stili())
	orta.add_child(kutu)
	var dikey := VBoxContainer.new()
	dikey.add_theme_constant_override("separation", 6)
	kutu.add_child(dikey)
	dikey.add_child(_yazi("Üstündekiler", 14, Color(1.0, 0.86, 0.42), HORIZONTAL_ALIGNMENT_CENTER))
	var kaydir := ScrollContainer.new()
	kaydir.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	kaydir.custom_minimum_size = Vector2(500, minf(ceili(_esyalar.size() / 2.0) * 36.0, 230.0))
	dikey.add_child(kaydir)
	var izgara := GridContainer.new()
	izgara.columns = 2
	izgara.add_theme_constant_override("h_separation", 10)
	izgara.add_theme_constant_override("v_separation", 4)
	kaydir.add_child(izgara)
	for o in _esyalar:
		var satir := HBoxContainer.new()
		satir.custom_minimum_size = Vector2(240, 32)
		satir.add_theme_constant_override("separation", 6)
		var r := TextureRect.new()
		r.texture = EsyaBilgisi.simge(o["ad"])
		r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		r.custom_minimum_size = Vector2(32, 32)
		satir.add_child(r)
		var v := VBoxContainer.new()
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		v.alignment = BoxContainer.ALIGNMENT_CENTER
		v.add_theme_constant_override("separation", 0)
		var ek := "" if o["rozet"] == "" else "  (%s darbe kaldı)" % o["rozet"] if o["ad"] == "Nazar Boncuğu" else "  " + str(o["rozet"])
		v.add_child(_yazi(o["ad"] + ek, 10, Color(1.0, 0.95, 0.82)))
		var alt := _yazi(EsyaBilgisi.LISTE[o["ad"]][1], 8, Color(0.82, 0.8, 0.74))
		alt.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		v.add_child(alt)
		satir.add_child(v)
		izgara.add_child(satir)
	var b := Button.new()
	b.name = "Kapat"
	b.text = "Oyuna dön"
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", 10)
	b.custom_minimum_size = Vector2(0, 24)
	b.pressed.connect(kapat)
	dikey.add_child(b)


func kapat() -> void:
	if _liste == null:
		return
	_liste.queue_free()
	_liste = null
	get_tree().paused = false


func _exit_tree() -> void:
	if _liste != null:
		get_tree().paused = false


func _input(olay: InputEvent) -> void:
	if acik_mi() and olay.is_action_pressed("ui_cancel"):
		kapat()
		get_viewport().set_input_as_handled()
	elif olay is InputEventKey and olay.pressed and not olay.echo and olay.physical_keycode == KEY_I:
		ac()
		get_viewport().set_input_as_handled()


func _yazi(metin: String, boyut: int, renk: Color, hiza := HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var l := Label.new()
	l.text = metin
	l.horizontal_alignment = hiza
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_font_size_override("font_size", boyut)
	l.add_theme_color_override("font_color", renk)
	l.add_theme_color_override("font_outline_color", Color(0.02, 0.02, 0.04))
	l.add_theme_constant_override("outline_size", 3)
	return l
