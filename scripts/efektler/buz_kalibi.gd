class_name BuzKalibi
extends Sprite2D
## Donan düşmanın üstündeki buz (Ülker). Süre bitince ya da düşman ölünce çatlayıp söner.

const DOKU := preload("res://assets/gok/buz_kalibi.png")

var _kalan := 0.0


static func ekle(d: EnemyBase, sure: float) -> void:
	var b := d.get_node_or_null("BuzKalibi") as BuzKalibi
	if b == null:
		b = BuzKalibi.new()
		b.name = "BuzKalibi"
		b.texture = DOKU
		b.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		b.offset = Vector2(0, -DOKU.get_height() * 0.5 + 6.0)
		b.modulate = Color(1, 1, 1, 0.8)
		b.z_index = 2
		d.add_child(b)
	b._kalan = sure


func _process(delta: float) -> void:
	_kalan -= delta
	var d := get_parent() as EnemyBase
	if _kalan <= 0.0 or d == null or d.olu:
		set_process(false)
		name = "BuzKirigi"  # aynı anda yeniden donarsa yenisi kurulsun
		var tw := create_tween()
		tw.tween_property(self, "scale", Vector2(1.25, 0.8), 0.18)
		tw.parallel().tween_property(self, "modulate:a", 0.0, 0.18)
		tw.tween_callback(queue_free)
