class_name KanLekesi
extends Node2D
## Kan Yağmuru Ruhu'nun yağdırdığı kan: önce iri damlalar iner, sonra leke yerde solar. Yalnız görüntü.

const OMUR := 3.0

var _t := 0.0
var _damlalar: Array[Vector3] = []


func _ready() -> void:
	for i in 16:
		var p := Vector2.RIGHT.rotated(randf() * TAU) * randf_range(2.0, 32.0)
		_damlalar.append(Vector3(p.x, p.y * 0.6, randf_range(1.0, 5.0)))


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()
	if _t >= OMUR:
		queue_free()


func _draw() -> void:
	var a := clampf((OMUR - _t) / 1.2, 0.0, 1.0)
	for d in _damlalar:
		var p := Vector2(d.x, d.y).round()
		if _t < 0.25:
			draw_rect(Rect2(p + Vector2(0, -70.0 * (0.25 - _t) * 4.0), Vector2(2, 8)), Color(0.85, 0.1, 0.14))
		else:
			var b := Vector2(d.z * 2.2, d.z).round()
			draw_rect(Rect2(p - b * 0.5, b), Color(0.5, 0.03, 0.08, 0.85 * a))
			draw_rect(Rect2(p - b * 0.5 + Vector2(1, 0), Vector2(maxf(b.x * 0.4, 1.0), 1)), Color(0.82, 0.14, 0.2, 0.85 * a))
