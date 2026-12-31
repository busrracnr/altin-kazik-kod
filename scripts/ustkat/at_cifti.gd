class_name AtCifti
extends Node2D
## Altın Kazık'a bağlı Ak Boz At ile Kök Boz At. Kurtlar ve Koşucu onlara saldırır; canları biterse
## bağları kopar ve kaçarlar.

signal dustu

const DOKU := preload("res://assets/kat3/iki_at.png")

var can := 0
var azami_can := 0
var _gorsel: Sprite2D


func _ready() -> void:
	_gorsel = Sprite2D.new()
	_gorsel.texture = DOKU
	_gorsel.offset.y = -DOKU.get_height() * 0.5
	add_child(_gorsel)


## Odaya girerken: canli > 0 ise bu odada korunurlar.
func hazirla(canli: int) -> void:
	azami_can = canli
	can = canli
	_gorsel.modulate = Color.WHITE
	_gorsel.position = Vector2.ZERO
	queue_redraw()


func ayakta_mi() -> bool:
	return can > 0


## Saldıranın yanaşacağı yer: atların durduğu taşın önü, yanları.
func en_yakin_yer(p: Vector2) -> Vector2:
	var en := Vector2.INF
	for f in [Vector2(-136, -8), Vector2(136, -8), Vector2(-80, 22), Vector2(0, 22), Vector2(80, 22), Vector2(-80, -40), Vector2(80, -40)]:
		if (global_position + f).distance_squared_to(p) < en.distance_squared_to(p):
			en = global_position + f
	return en


func hasar_al(miktar: int) -> void:
	if can <= 0:
		return
	can = maxi(can - miktar, 0)
	_gorsel.modulate = Color(2.2, 1.6, 1.6)
	var t := create_tween()
	t.tween_property(_gorsel, "modulate", Color.WHITE, 0.2)
	queue_redraw()
	if can > 0:
		return
	t.tween_property(_gorsel, "position", Vector2(0, -160), 1.1).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	t.parallel().tween_property(_gorsel, "modulate:a", 0.0, 1.1)
	dustu.emit()


func _draw() -> void:
	if azami_can <= 0 or can <= 0:
		return
	var y := -DOKU.get_height() - 8.0
	draw_rect(Rect2(-31, y - 1, 62, 6), Color(0.05, 0.05, 0.08, 0.9))
	draw_rect(Rect2(-30, y, 60.0 * can / azami_can, 4), Color(0.75, 0.75, 0.78))
	draw_string_outline(ThemeDB.fallback_font, Vector2(-40, y - 3), "Atlar", HORIZONTAL_ALIGNMENT_CENTER, 80, 8, 3, Color.BLACK)
	draw_string(ThemeDB.fallback_font, Vector2(-40, y - 3), "Atlar", HORIZONTAL_ALIGNMENT_CENTER, 80, 8, Color(1.0, 0.95, 0.8))
