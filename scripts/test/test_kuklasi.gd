extends Dusman
## Test sahnesi için hareketsiz hedef. Görseli yer tutucu; türü ve canı Inspector'dan değiştirilebilir.

const RENKLER := {
	Dusman.Tur.CANAVAR: Color(0.75, 0.3, 0.25),
	Dusman.Tur.UCAN: Color(0.3, 0.6, 0.85),
	Dusman.Tur.RUH: Color(0.6, 0.4, 0.85),
}


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(-6, -8, 12, 16), RENKLER[tur])
	# Can çubuğu
	draw_rect(Rect2(-8, -13, 16, 2), Color(0.15, 0.1, 0.1))
	draw_rect(Rect2(-8, -13, 16 * can_orani(), 2), Color(0.85, 0.2, 0.2))
