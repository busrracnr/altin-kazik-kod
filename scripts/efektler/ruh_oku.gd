class_name RuhOku
extends Node2D
## Ongun Boynuzu: ölen düşmandan çıkıp en yakın düşmana süzülen ruh.

const HASAR := 3
const HIZ := 230.0

var _etkiler: SavasEtkileri
var _hedef: Dusman
var _iz: Array[Vector2] = []
var _omur := 1.6


static func gonder(etkiler: SavasEtkileri, yer: Vector2, haric: Dusman) -> void:
	var hedef: Dusman = null
	var en_yakin := SavasEtkileri.RUH_MENZILI
	for d in etkiler.get_tree().get_nodes_in_group("dusmanlar"):
		if d is Dusman and d != haric and not d.olu and d.global_position.distance_to(yer) < en_yakin:
			en_yakin = d.global_position.distance_to(yer)
			hedef = d
	if hedef == null:
		return
	var r := RuhOku.new()
	r._etkiler = etkiler
	r._hedef = hedef
	r.z_index = 30
	etkiler.kam.get_parent().add_child.call_deferred(r)
	r.set_deferred("global_position", yer)


func _process(delta: float) -> void:
	_omur -= delta
	if _omur <= 0.0 or not is_instance_valid(_hedef) or _hedef.olu or not is_instance_valid(_etkiler):
		queue_free()
		return
	_iz.push_front(global_position)
	if _iz.size() > 8:
		_iz.pop_back()
	var varis := _hedef.global_position + Vector2(0, -12)
	global_position = global_position.move_toward(varis, HIZ * delta)
	queue_redraw()
	if global_position.distance_to(varis) < 6.0:
		_etkiler.etki_hasari(_hedef, HASAR, global_position)
		queue_free()


func _draw() -> void:
	for i in _iz.size():
		draw_circle(_iz[i] - global_position, 4.0 - i * 0.4, Color(0.55, 0.9, 1.0, 0.5 - i * 0.055))
	draw_circle(Vector2.ZERO, 3.5, Color(0.9, 1.0, 1.0))
