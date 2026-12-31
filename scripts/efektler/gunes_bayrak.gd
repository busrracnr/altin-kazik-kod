class_name GunesBayrak
extends Node2D
## Güneş Bayrak yıldızı: savaş başlarken dikilen bayrak. Halkanın içindeki kam %30 fazla vurur.

var _zaman := 0.0


func _ready() -> void:
	var s := Sprite2D.new()
	s.texture = GokHaritasi.simge("gunes_bayrak")
	s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	s.offset = Vector2(0, -22)
	add_child(s)


func _process(delta: float) -> void:
	_zaman += delta
	queue_redraw()


func _draw() -> void:
	draw_line(Vector2.ZERO, Vector2(0, -46), Color(0.3, 0.19, 0.1), 3.0)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.65))
	var r := SavasEtkileri.BAYRAK_YARICAPI
	draw_circle(Vector2.ZERO, r, Color(1.0, 0.75, 0.25, 0.07))
	draw_arc(Vector2.ZERO, r, 0.0, TAU, 40, Color(1.0, 0.8, 0.35, 0.45 + 0.15 * sin(_zaman * 3.0)), 1.5)
