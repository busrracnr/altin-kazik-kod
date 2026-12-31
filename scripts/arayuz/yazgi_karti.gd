class_name YazgiKarti
extends CanvasLayer
## Run başında çıkan Yazgı Kartı: yıl, takımyıldız, ay evresi ve yazgı sözü.
## Kapanınca (buton, E, Boşluk, Enter) kapandi sinyali bir kez gider; kat ilk odayı o zaman kurar.

signal kapandi

const MENU := preload("res://scripts/menu.gd")


func _ready() -> void:
	add_to_group("girdi_kilidi")  # açıkken kam yürümez
	layer = 21
	visible = false


func goster(veri: Node) -> void:
	var yil := clampi(int(veri.secilen_takvim_yili), 0, 11)
	var ay := clampi(int(veri.secilen_ay_evresi), 0, 3)
	var karartma := ColorRect.new()
	karartma.color = Color(0, 0, 0, 0.55)
	karartma.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(karartma)
	var orta := CenterContainer.new()
	orta.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(orta)
	var kutu := PanelContainer.new()
	kutu.name = "Kart"
	kutu.custom_minimum_size = Vector2(290, 0)
	kutu.add_theme_stylebox_override("panel", SecimPaneli.panel_stili())
	orta.add_child(kutu)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	kutu.add_child(v)

	v.add_child(_yazi("Kayra Han bu geceyi böyle yazdı", 13, Color(1.0, 0.86, 0.42)))
	var serit := GokSeridi.new()
	serit.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(serit)
	serit.yazgi_ayarla(yil, str(veri.aktif_takimyildiz), ay)
	v.add_child(_yazi("%s   ·   %s   ·   %s" % [MENU.TAKVIM_HAYVANLARI[yil]["ad"], veri.aktif_takimyildiz, MENU.AY_EVRELERI[ay]["ad"]], 10, Color(1.0, 0.97, 0.88)))
	v.add_child(_yazi(str(MENU.TAKVIM_HAYVANLARI[yil]["anlam"]), 8, Color(0.85, 0.82, 0.76)))
	var soz := str(veri.yazgi_sozu)
	if soz != "":
		v.add_child(_yazi(soz, 9, Color(0.72, 0.85, 1.0)))
	var b := Button.new()
	b.name = "BtnBasla"
	b.text = "Yolculuğa başla  (E)"
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(0, 22)
	b.add_theme_font_size_override("font_size", 10)
	b.pressed.connect(kapat)
	v.add_child(b)
	visible = true


func acik_mi() -> bool:
	return visible


func kapat() -> void:
	if not visible:
		return
	visible = false
	kapandi.emit()


func _input(event: InputEvent) -> void:
	if not visible or not (event is InputEventKey) or not event.pressed or event.echo:
		return
	if event.physical_keycode in [KEY_E, KEY_SPACE, KEY_ENTER, KEY_KP_ENTER]:
		get_viewport().set_input_as_handled()
		kapat()


func _yazi(metin: String, boyut: int, renk: Color) -> Label:
	var l := Label.new()
	l.text = metin
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_size_override("font_size", boyut)
	l.add_theme_color_override("font_color", renk)
	l.add_theme_color_override("font_outline_color", Color(0.02, 0.02, 0.04))
	l.add_theme_constant_override("outline_size", 3)
	return l
