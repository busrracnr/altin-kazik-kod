class_name AtesIzi
extends Node2D
## Köz Kesesi: atılan kamın arkasında kalan küçük ateş. Üstüne basan düşman tutuşur.

const OMUR := 2.0
const YARICAP := 16.0

var _hasar := 1
var _kalan := OMUR
var _kontrol := 0.0


static func birak(dunya: Node, yer: Vector2, hasar: int) -> void:
	var a := AtesIzi.new()
	a.position = yer
	a._hasar = hasar
	a.add_to_group("oda_icerigi")
	dunya.add_child(a)
	SayfaEfekti.dongu(a, SayfaEfekti.YANMA, Vector2.ZERO, 20.0, SayfaEfekti.Hiza.AYAK, true, 0)


func _process(delta: float) -> void:
	_kalan -= delta
	modulate.a = clampf(_kalan / 0.4, 0.0, 1.0)
	if _kalan <= 0.0:
		queue_free()
		return
	_kontrol -= delta
	if _kontrol > 0.0:
		return
	_kontrol = 0.15
	for d in get_tree().get_nodes_in_group("dusmanlar"):
		if d is Dusman and not d.olu and d.global_position.distance_to(global_position) <= YARICAP:
			d.yak(2, _hasar)
