class_name SoulsCubugu
extends Control
## Souls tarzı can çubuğu: ince, koyu çerçeveli, azami canla uzayan. Can düşünce giden parça önce
## sarı kalır, kısa süre sonra erir; ne kadar can kaybedildiği bir bakışta görülür.

const BEKLEME := 0.55
const ERIME := 0.6  # sn'de çubuğun payı

var max_value := 1.0:
	set(d):
		max_value = maxf(d, 0.01)
		queue_redraw()
var value := 1.0:
	set(d):
		if d < value:
			_bekle = BEKLEME
		elif d > value:
			_parla = 1.0
		value = d
		if not _basladi:
			_iz = oran()
			_basladi = true
		queue_redraw()
var renk := Color(0.74, 0.12, 0.1)
var _iz := 1.0
var _bekle := 0.0
var _parla := 0.0
var _basladi := false


func _init(boyut := Vector2(120, 8), renk_ := Color(0.74, 0.12, 0.1)) -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	renk = renk_
	custom_minimum_size = boyut
	size = boyut


func oran() -> float:
	return clampf(value / max_value, 0.0, 1.0)


## Yeni boss: iz eski çubuktan kalmasın.
func sifirla() -> void:
	_basladi = false


func _process(delta: float) -> void:
	var o := oran()
	_parla = maxf(_parla - delta * 2.0, 0.0)
	_bekle = maxf(_bekle - delta, 0.0)
	if _iz < o:
		_iz = o
	elif _iz > o and _bekle <= 0.0:
		_iz = maxf(_iz - ERIME * delta, o)
	queue_redraw()


func _draw() -> void:
	var b := size.round()
	draw_rect(Rect2(Vector2(-2, -2), b + Vector2(4, 4)), Color(0.03, 0.02, 0.03, 0.95))
	draw_rect(Rect2(Vector2(-1, -1), b + Vector2(2, 2)), Color(0.62, 0.52, 0.34))
	draw_rect(Rect2(Vector2.ZERO, b), Color(0.09, 0.05, 0.06))
	draw_rect(Rect2(0, 0, roundf(b.x * _iz), b.y), Color(0.93, 0.74, 0.25))
	var dolu := roundf(b.x * oran())
	var r := renk.lerp(Color(1.0, 0.7, 0.6), _parla * 0.7)
	draw_rect(Rect2(0, 0, dolu, b.y), r)
	draw_rect(Rect2(0, 0, dolu, 1), r.lightened(0.4))
	draw_rect(Rect2(0, b.y - 2, dolu, 2), r.darkened(0.45))
	# Uçlardaki küçük baklavalar
	for x: float in [-3.0, b.x + 3.0]:
		var m := Vector2(x, b.y * 0.5)
		var u := b.y * 0.5 + 3.0
		draw_colored_polygon(PackedVector2Array([m + Vector2(0, -u), m + Vector2(u * 0.7, 0), m + Vector2(0, u), m + Vector2(-u * 0.7, 0)]), Color(0.03, 0.02, 0.03))
		u -= 1.5
		draw_colored_polygon(PackedVector2Array([m + Vector2(0, -u), m + Vector2(u * 0.7, 0), m + Vector2(0, u), m + Vector2(-u * 0.7, 0)]), Color(0.85, 0.7, 0.38))
