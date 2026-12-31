class_name CanKuresi
extends Area2D
## Çalıdan düşen can küresi: kam değince miktar kadar can. Can doluysa alınmaz, yerde bekler.
## Kut değildir: oda değişince kama verilmez, silinir (çalısı o odada yeniden biter).

signal toplandi

const DOKU := preload("res://assets/kat1/yeni/can.png")

@export var miktar := 2
@export var cekim_menzili := 40.0
@export var cekim_hizi := 150.0
## Çalı kesilir kesilmez emilmesin.
@export var toplanma_gecikmesi := 0.35

var _sure := 0.0
var _toplandi := false


func _physics_process(delta: float) -> void:
	_sure += delta
	queue_redraw()
	if _sure < toplanma_gecikmesi or not _can_eksik_mi():
		return
	for o in get_tree().get_nodes_in_group("oyuncu"):
		if o is Node2D and not ("olu" in o and o.olu) and global_position.distance_to(o.global_position) <= cekim_menzili:
			global_position = global_position.move_toward(o.global_position, cekim_hizi * delta)
	for govde in get_overlapping_bodies():
		if govde.is_in_group("oyuncu") and not ("olu" in govde and govde.olu):
			_topla()
			return


func _veri() -> Node:
	return get_node_or_null("/root/OyunVerisi")


func _can_eksik_mi() -> bool:
	var v := _veri()
	return v != null and v.can > 0 and v.can < v.azami_can


func _topla() -> void:
	if _toplandi:
		return
	_toplandi = true
	_veri().heal_kam(miktar, &"cali")  # HUD, yanma (burning) ve "+2 Can" yazısı sinyalle güncellenir
	toplandi.emit()
	queue_free()


## Küçük bir kalp; hafifçe süzülür.
func _draw() -> void:
	var y := -5.0 + roundf(sin(_sure * 4.0) * 1.5)
	draw_circle(Vector2(0, y), 9.0 + sin(_sure * 6.0), Color(1.0, 0.35, 0.35, 0.22))
	draw_texture(DOKU, Vector2(0, y) - DOKU.get_size() * 0.5)
