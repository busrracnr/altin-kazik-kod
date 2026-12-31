class_name HasarYazisi
extends Node2D
## Vurulan düşmandan sıçrayan hasar sayısı. Bitiriş vuruşunda büyük ve altın rengidir.

const SURE := 0.6

var _metin := ""
var _agir := false
var _kalan := SURE
var _hiz := Vector2.ZERO
var _renk := Color.TRANSPARENT


static func cikar(dunya: Node, konum: Vector2, miktar: int, agir: bool, yon := 0.0, renk := Color.TRANSPARENT, ek := "") -> HasarYazisi:
	var h := HasarYazisi.new()
	h.position = konum
	h._metin = str(miktar) + ek
	h._renk = renk
	h._agir = agir
	h._hiz = Vector2(yon * 30.0 + randf_range(-10.0, 10.0), -78.0)
	h.z_index = 30
	dunya.add_child(h)
	return h


func _process(delta: float) -> void:
	_kalan -= delta
	_hiz.y += 170.0 * delta
	position += _hiz * delta
	if _kalan <= 0.0:
		queue_free()
	queue_redraw()


func _draw() -> void:
	var o := clampf(_kalan / 0.25, 0.0, 1.0)
	var boyut := 16 if _agir else 11
	var f := ThemeDB.get_project_theme().default_font if ThemeDB.get_project_theme() != null and ThemeDB.get_project_theme().default_font != null else ThemeDB.fallback_font
	var p := Vector2(-30, 0)
	draw_string_outline(f, p, _metin, HORIZONTAL_ALIGNMENT_CENTER, 60, boyut, 4, Color(0.06, 0.02, 0.03, o))
	var renk := _renk if _renk.a > 0.0 else (Color(1.0, 0.8, 0.3) if _agir else Color(1.0, 0.97, 0.9))
	draw_string(f, p, _metin, HORIZONTAL_ALIGNMENT_CENTER, 60, boyut, Color(renk, o))
