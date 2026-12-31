class_name KovalayanDusman
extends Dusman
## Kat 1'in ilk düşmanı: menzile giren en yakın oyuncuyu kovalar, değince
## temas_hasari kadar vurur. Görseli yer tutucu (asset seçilince Sprite2D ile değişecek).

@export var hiz := 45.0
## Oyuncu bu mesafeye girince kovalamaya başlar.
@export var takip_menzili := 260.0
## Bu mesafede oyuncuya "değmiş" sayılır ve hasar verir.
@export var temas_mesafesi := 16.0
@export var saldiri_bekleme := 0.8

const RENKLER := {
	Dusman.Tur.CANAVAR: Color(0.75, 0.3, 0.25),
	Dusman.Tur.UCAN: Color(0.3, 0.6, 0.85),
	Dusman.Tur.RUH: Color(0.6, 0.4, 0.85),
}

var _saldiri_kalan := 0.0


func _davran(delta: float) -> void:
	_saldiri_kalan = maxf(_saldiri_kalan - delta, 0.0)
	var hedef := _en_yakin_oyuncu()
	if hedef == null:
		velocity = Vector2.ZERO
		return
	var mesafe := global_position.distance_to(hedef.global_position)
	if mesafe <= temas_mesafesi:
		velocity = Vector2.ZERO
		if _saldiri_kalan <= 0.0 and temas_hasari > 0 and hedef.has_method("hasar_al"):
			_saldiri_kalan = saldiri_bekleme
			hedef.hasar_al(temas_hasari, global_position)
	else:
		velocity = global_position.direction_to(hedef.global_position) * hiz


func _en_yakin_oyuncu() -> Node2D:
	var en_yakin: Node2D = null
	var en_kisa := takip_menzili
	for o in get_tree().get_nodes_in_group("oyuncu"):
		if o is Node2D and not ("olu" in o and o.olu):
			var d := global_position.distance_to(o.global_position)
			if d <= en_kisa:
				en_kisa = d
				en_yakin = o
	return en_yakin


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(-6, -8, 12, 16), RENKLER.get(tur, Color.WHITE))
	draw_rect(Rect2(-8, -13, 16, 2), Color(0.15, 0.1, 0.1))
	draw_rect(Rect2(-8, -13, 16 * can_orani(), 2), Color(0.85, 0.2, 0.2))
