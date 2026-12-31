class_name OnEngel
extends Node2D
## Önünde durduğunda örten engel görseli (sütun, sunak, kaya, çadır). Düğümün y'si engelin
## tabanındadır; y-sıralı bir ebeveynde tabanın arkasındakiler görselin altında kalır.
## Biri görselin arkasında büyük ölçüde gizlenirse görsel saydamlaşır ki kaybolmasın.

const GOVDE := Vector2(20.0, 44.0)
const GRUPLAR: Array[StringName] = [&"oyuncu", &"dusmanlar", &"dostlar"]

@export var saydamlik := 0.5
## Görselin kapladığı yerel alan. Boşsa çocuk Polygon2D'den ölçülür.
@export var alan := Rect2()


func _ready() -> void:
	if alan.has_area():
		return
	for c in get_children():
		if c is Polygon2D and not (c as Polygon2D).polygon.is_empty():
			alan = Rect2((c as Polygon2D).polygon[0], Vector2.ZERO)
			for p in (c as Polygon2D).polygon:
				alan = alan.expand(p)


func _process(delta: float) -> void:
	modulate.a = move_toward(modulate.a, saydamlik if gizlenen_var_mi() else 1.0, delta * 4.0)


func gizlenen_var_mi() -> bool:
	for g in GRUPLAR:
		for n in get_tree().get_nodes_in_group(g):
			if not n is Node2D:
				continue
			var ayak: Vector2 = (n as Node2D).global_position - global_position
			if ayak.y >= 0.0:
				continue
			var govde := Rect2(ayak - Vector2(GOVDE.x * 0.5, GOVDE.y), GOVDE)
			if govde.intersection(alan).get_area() > govde.get_area() * 0.5:
				return true
	return false
