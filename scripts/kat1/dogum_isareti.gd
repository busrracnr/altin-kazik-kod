class_name DogumIsareti
extends Node2D
## Sıradaki dalganın doğacağı yer: düşman çıkmadan önce zeminde yayılan mor halka.

var sure := 0.9
var _t := 0.0


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()
	if _t >= sure:
		queue_free()


func _draw() -> void:
	var p := clampf(_t / sure, 0.0, 1.0)
	draw_set_transform(Vector2.ZERO, _t * 0.0, Vector2(1.0, 0.55))
	draw_circle(Vector2.ZERO, 13.0 * p, Color(0.3, 0.1, 0.4, 0.45))
	draw_arc(Vector2.ZERO, 13.0, 0.0, TAU, 24, Color(0.75, 0.45, 1.0, 0.35 + 0.5 * p), 1.5)
