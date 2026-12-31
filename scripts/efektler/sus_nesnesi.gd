class_name SusNesnesi
extends AnimatedSprite2D
## Çevre süsü (assets/susler/*.tres): çarpışması yoktur, oynanışı etkilemez.
## Rastgele bir kareden başlar ki yan yana süsler aynı anda kıpırdamasın.

## Parlaklık nefesi (0: kapalı). Rengi sahnedeki modulate değerinin çevresinde oynatır.
@export_range(0.0, 0.4) var nefes := 0.1
## Yerinde süzülme genliği (px).
@export var suzulme := Vector2.ZERO
@export var suzulme_hizi := 0.6

var _yer := Vector2.ZERO
var _renk := Color.WHITE
var _zaman := 0.0


func _ready() -> void:
	_yer = position
	_renk = modulate
	_zaman = randf() * TAU
	if sprite_frames != null and sprite_frames.has_animation("oyna"):
		play("oyna")
		frame = randi() % sprite_frames.get_frame_count("oyna")


func _process(delta: float) -> void:
	_zaman += delta
	if nefes > 0.0:
		var n := 1.0 + nefes * sin(_zaman * 1.7)
		modulate = Color(_renk.r * n, _renk.g * n, _renk.b * n, _renk.a)
	if suzulme != Vector2.ZERO:
		var a := _zaman * suzulme_hizi
		position = _yer + Vector2(sin(a), sin(a * 1.7)) * suzulme
