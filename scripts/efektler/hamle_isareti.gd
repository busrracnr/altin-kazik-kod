class_name HamleIsareti
extends Node2D
## Düşman vurmadan önce yerde dolan kırmızı yelpaze ve başının üstündeki ünlem: kam nereden
## çekileceğini görür.

const ACI := 1.1  # yelpazenin yarı açısı

var menzil := 30.0
var tepe := 40.0
var oran := 0.0


func _draw() -> void:
	var n := PackedVector2Array([Vector2.ZERO])
	for i in 13:
		var a := lerpf(-ACI, ACI, i / 12.0) + _aci
		n.append(Vector2(cos(a), sin(a) * 0.75) * menzil)
	draw_colored_polygon(n, Color(0.9, 0.12, 0.08, 0.16))
	var ic := PackedVector2Array()
	for p in n:
		ic.append(p * maxf(oran, 0.05))
	draw_colored_polygon(ic, Color(1.0, 0.2, 0.1, 0.32))
	n.append(Vector2.ZERO)
	draw_polyline(n, Color(1.0, 0.35, 0.2, 0.8), 1.0)
	# Ünlem
	var y := -tepe - 20.0
	draw_rect(Rect2(-3, y - 1, 6, 9), Color(0.1, 0.02, 0.02))
	draw_rect(Rect2(-3, y + 9, 6, 5), Color(0.1, 0.02, 0.02))
	var r := Color(1.0, 0.85, 0.3).lerp(Color(1.0, 0.25, 0.15), oran)
	draw_rect(Rect2(-2, y, 4, 7), r)
	draw_rect(Rect2(-2, y + 10, 4, 3), r)


var _aci := 0.0


func ayarla(yon: Vector2, yeni_menzil: float, yeni_oran: float) -> void:
	_aci = yon.angle()
	menzil = yeni_menzil
	oran = clampf(yeni_oran, 0.0, 1.0)
	queue_redraw()
