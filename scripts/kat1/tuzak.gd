class_name Tuzak
extends Area2D
## Dikenli çukur. Kam üstüne basınca hasar alır. Kara Tilki kamı buraya sürükler
## ("tehlikeler" grubu). Düşmanlara zarar vermez.

const DOKU := preload("res://assets/kat1/yeni/tuzak.png")

@export var hasar := 2
@export var aralik := 1.0
@export var yaricap := 11.0

var _kalan := 0.0


func _ready() -> void:
	add_to_group("tehlikeler")
	collision_layer = 0
	collision_mask = 1
	var sekil := CollisionShape2D.new()
	var daire := CircleShape2D.new()
	daire.radius = yaricap
	sekil.shape = daire
	add_child(sekil)


func _physics_process(delta: float) -> void:
	_kalan = maxf(_kalan - delta, 0.0)
	if _kalan > 0.0:
		return
	for g in get_overlapping_bodies():
		if g.is_in_group("oyuncu") and g.has_method("hasar_al"):
			g.hasar_al(hasar, global_position)
			_kalan = aralik
			return


func _draw() -> void:
	draw_texture(DOKU, -DOKU.get_size() * 0.5)
