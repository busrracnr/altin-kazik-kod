class_name CanBari
extends Node2D
## Başın üstündeki can barı. Yaratık kırmızı, tarafsız varlık gri, kamın dostu yeşil.
## Sahibinin can_orani(), olu ve (varsa) dost / saldirgan alanlarını okur.

const YARATIK := Color(0.86, 0.16, 0.14)
const TARAFSIZ := Color(0.68, 0.7, 0.72)
const DOST := Color(0.36, 0.78, 0.4)
const CERCEVE := Color(0.05, 0.03, 0.05, 0.95)
const BOS := Color(0.2, 0.16, 0.18, 0.95)

var en := 24
var tarafsiz := false
var _oran := 1.0
## Az önce giden can: kısa süre sarı kalır, sonra erir.
var _iz := 1.0
var _bekle := 0.0
var _renk := YARATIK


## tepe: sahibin başının yerel y'si.
static func ekle(sahip: Node2D, tepe: float, genislik: int, tarafsiz_mi := false) -> CanBari:
	var b := CanBari.new()
	b.name = "CanBari"
	b.en = genislik
	b.tarafsiz = tarafsiz_mi
	b.position = Vector2(0, roundf(tepe) - 7.0)
	b.z_index = 5
	sahip.add_child(b)
	return b


func renk() -> Color:
	var s := get_parent()
	if "dost" in s and s.dost:
		return DOST
	return TARAFSIZ if tarafsiz and not ("saldirgan" in s and s.saldirgan) else YARATIK


func _process(delta: float) -> void:
	var s := get_parent()
	visible = not s.olu
	# Görünmez yaklaşan düşmanı (Kızıl Albıs) barı ele vermesin.
	if "gorsel" in s and s.gorsel != null:
		var a: float = s.gorsel.modulate.a
		modulate.a = 0.0 if a < 0.5 else a
	var o: float = s.can_orani()
	var r := renk()
	if _iz > _oran:
		_bekle -= delta
		if _bekle <= 0.0:
			_iz = maxf(_iz - delta * 1.2, _oran)
		queue_redraw()
	if not is_equal_approx(o, _oran) or r != _renk:
		if o < _oran:
			_bekle = 0.35
		_iz = maxf(_iz, o)
		_oran = o
		_renk = r
		queue_redraw()


func _draw() -> void:
	var sol := -floorf(en * 0.5)
	draw_rect(Rect2(sol - 1, -1, en + 2, 5), CERCEVE)
	draw_rect(Rect2(sol, 0, en, 3), BOS)
	var dolu := ceilf(en * _oran)
	draw_rect(Rect2(sol, 0, ceilf(en * _iz), 3), Color(0.95, 0.78, 0.3))
	draw_rect(Rect2(sol, 0, dolu, 3), _renk)
	draw_rect(Rect2(sol, 0, dolu, 1), _renk.lightened(0.35))
