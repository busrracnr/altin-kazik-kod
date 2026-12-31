class_name EtkilesimIsareti
extends Node2D
## Etkileşim noktasının üstünde yanıp sönen E tuşu. Uzaktan küçük ve soluktur; kam menzile girince
## büyür, parlar ve altında adı yazar. sorgu verilirse yalnızca o true iken görünür.

const YAKIN := 60.0

var yazi := ""
var sorgu := Callable()
## Kamın uzaklığı buna göre ölçülür (sahibine göre yerel).
var merkez := Vector2.ZERO
var menzil := YAKIN
var _t := 0.0
var _yakinlik := 0.0


static func ekle(sahip: Node, konum: Vector2, metin := "", ne_zaman := Callable()) -> EtkilesimIsareti:
	var e := EtkilesimIsareti.new()
	e.name = "EtkilesimIsareti"
	e.position = konum
	e.merkez = -konum
	e.yazi = metin
	e.sorgu = ne_zaman
	e.z_index = 20
	sahip.add_child(e)
	return e


func _process(delta: float) -> void:
	_t += delta
	visible = not sorgu.is_valid() or bool(sorgu.call())
	if not visible:
		return
	var kam := get_tree().get_first_node_in_group("oyuncu") as Node2D
	var yakin := kam != null and kam.global_position.distance_to(to_global(merkez)) < menzil
	_yakinlik = move_toward(_yakinlik, 1.0 if yakin else 0.0, delta * 6.0)
	queue_redraw()


func _draw() -> void:
	var nabiz := 0.5 + 0.5 * sin(_t * 6.0)
	var y := roundf(sin(_t * 3.0) * 2.0)
	var s := 7.0 + 2.0 * _yakinlik
	# Dışa açılan halka: göz ucuyla bile fark edilsin.
	var h := fmod(_t, 1.2) / 1.2
	draw_arc(Vector2(0, y), s + 2.0 + h * 12.0, 0.0, TAU, 24, Color(1.0, 0.86, 0.42, (1.0 - h) * (0.35 + 0.45 * _yakinlik)), 1.5)
	var altin := Color(1.0, 0.82, 0.36).lerp(Color(1.0, 0.97, 0.8), nabiz)
	draw_rect(Rect2(-s - 1, y - s - 1, s * 2 + 2, s * 2 + 4), Color(0.05, 0.03, 0.05))
	draw_rect(Rect2(-s, y - s, s * 2, s * 2 + 2), Color(0.55, 0.36, 0.14))
	draw_rect(Rect2(-s, y - s, s * 2, s * 2), altin)
	draw_rect(Rect2(-s + 1, y - s + 1, s * 2 - 2, s * 2 - 2), Color(0.2, 0.13, 0.1))
	# E harfi piksel piksel: yazı tipinden bağımsız, hep net.
	for r in [Rect2(-3, -4, 2, 9), Rect2(-3, -4, 6, 2), Rect2(-3, -1, 5, 2), Rect2(-3, 3, 6, 2)]:
		draw_rect(Rect2(r.position + Vector2(0, y), r.size), altin)
	if yazi != "" and _yakinlik > 0.0:
		var f := ThemeDB.get_project_theme().default_font if ThemeDB.get_project_theme() != null and ThemeDB.get_project_theme().default_font != null else ThemeDB.fallback_font
		var p := Vector2(-80, s + 14)
		draw_string_outline(f, p, yazi, HORIZONTAL_ALIGNMENT_CENTER, 160, 10, 4, Color(0.04, 0.03, 0.05, _yakinlik))
		draw_string(f, p, yazi, HORIZONTAL_ALIGNMENT_CENTER, 160, 10, Color(1.0, 0.9, 0.6, _yakinlik))
