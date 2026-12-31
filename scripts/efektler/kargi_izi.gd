class_name KargiIzi
extends Node2D
## Kargının uzandığı yönde kısa bir ışık izi: vuruşun nereye gittiği görülür. Bitiriş vuruşunda
## daha uzun ve altın rengidir.

const SURE := 0.13

var _boy := 40.0
var _agir := false
var _kalan := SURE


static func cikar(dunya: Node, konum: Vector2, yon: Vector2, boy: float, agir: bool) -> KargiIzi:
	var k := KargiIzi.new()
	k.position = konum
	k.rotation = yon.angle()
	k._boy = boy
	k._agir = agir
	k.z_index = 3
	dunya.add_child(k)
	return k


func _process(delta: float) -> void:
	_kalan -= delta
	if _kalan <= 0.0:
		queue_free()
	queue_redraw()


func _draw() -> void:
	var o := clampf(_kalan / SURE, 0.0, 1.0)
	var bas := lerpf(_boy * 0.55, 8.0, o)
	var en := (7.0 if _agir else 4.0) * o
	var renk := Color(1.0, 0.8, 0.35, 0.85 * o) if _agir else Color(0.95, 0.97, 1.0, 0.7 * o)
	draw_colored_polygon(PackedVector2Array([Vector2(bas, 0), Vector2(_boy * 0.8, -en - 0.5), Vector2(_boy + 6.0, 0), Vector2(_boy * 0.8, en + 0.5)]), renk)
	if _agir:
		draw_arc(Vector2.ZERO, _boy * 0.95, -0.8, 0.8, 14, Color(1.0, 0.9, 0.6, 0.8 * o), 2.0)
