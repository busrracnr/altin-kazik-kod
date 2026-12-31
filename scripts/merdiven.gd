class_name Merdiven
extends Node
## Yükseltili haritalarda basamaklar: kam bu çokgenlerin içindeyken tırmanır gibi yavaşlar.

const YAVASLAMA := 0.72

var basamaklar: Array[PackedVector2Array] = []
var kam: KamOyuncu
## Zeminin başka bir yavaşlatması (Büyük Ağız'ın seli).
var ek_carpan := 1.0


func _physics_process(_delta: float) -> void:
	if kam == null or not is_instance_valid(kam):
		return
	kam.zemin_carpani = (YAVASLAMA if uzerinde_mi(kam.global_position) else 1.0) * ek_carpan


func uzerinde_mi(nokta: Vector2) -> bool:
	for b in basamaklar:
		if Geometry2D.is_point_in_polygon(nokta, b):
			return true
	return false
