class_name SarayMuhafizi
extends Node2D
## Koy Yılı evliliğinin "hediyesi": kamın arkasından yürür, savaşmaz.

const KARELER := preload("res://assets/sprites/kat1/yeni/saray_muhafizi.tres")

var kam: Node2D
var animator: DusmanAnimatoru


func _ready() -> void:
	animator = DusmanAnimatoru.new()
	animator.name = "Animator"
	add_child(animator)
	animator.kur(KARELER, float(KARELER.get_meta("boy_piksel")))
	animator.referans_hiz = 90.0


func _process(delta: float) -> void:
	if kam == null or not is_instance_valid(kam):
		return
	var once := global_position
	var uzaklik := global_position.distance_to(kam.global_position)
	if uzaklik > 260.0:
		global_position = kam.global_position + Vector2(-26, 4)  # oda değişti
	elif uzaklik > 34.0:
		global_position = global_position.move_toward(kam.global_position, 120.0 * delta)
		animator.guncelle((global_position - once) / maxf(delta, 0.001), delta)
		return
	animator.guncelle(Vector2.ZERO, delta)
