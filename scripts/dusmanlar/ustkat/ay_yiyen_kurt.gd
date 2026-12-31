class_name AyYiyenKurt
extends UstDusman
## Ay Yiyen Kurt (Canavar, Kat 2): önce ışığa saldırır. Yanan kandile koşar, söndürür; kam yolunu
## keserse ya da ışık kalmazsa kama döner. Uzaktan atılarak ısırır.

const KARELER := preload("res://assets/sprites/kat2/ay_yiyen_kurt.tres")
const ISIRMA := 40.0

@export var atilma_menzili := 105.0
@export var atilma_hizi := 330.0

var _kandil: Kandil
var _atilma := 0.0
var _atilma_yonu := Vector2.ZERO
var _atildi := false


func _init() -> void:
	_gorunum(KARELER, "Ay Yiyen Kurt")
	kurt_soyu = true
	azami_can = 12
	base_damage = 1.5
	kut_miktari = 2
	hiz = 74.0
	saldiri_bekleme = 1.8
	kosu_tozu = 0.5


func _yapay(kam: Node2D, delta: float) -> void:
	yol_hedefi = null
	if _atilma > 0.0:
		_atilma -= delta
		velocity = _atilma_yonu * atilma_hizi
		if not _atildi and uzaklik(kam) < temas_mesafesi + 6.0:
			_atildi = true
			hasar_ver(kam, base_damage * 1.6)
		return
	if (_kandil == null or not _kandil.yanik) and yonetici != null:
		_kandil = yonetici.en_yakin_isik(global_position)
	if _kandil != null and _kandil.yanik and uzaklik(kam) > 85.0:
		yol_hedefi = _kandil
		yaklas(_kandil, ISIRMA)
		if uzaklik(_kandil) <= ISIRMA:
			hazirla("isik", 1.3, 26.0, 0.0, _kandil.global_position, "special")
		return
	yaklas(kam, temas_mesafesi)
	var d := uzaklik(kam)
	if _saldiri_kalan <= 0.0 and d < atilma_menzili and d > temas_mesafesi and gorur_mu(kam):
		hazirla("atil", 0.45, 24.0, 0.0)
		_atilma_yonu = global_position.direction_to(kam.global_position)
	else:
		temas_saldirisi(kam, base_damage)


func _indi(ad: String, _merkez: Vector2) -> void:
	if ad == "atil":
		_atilma = 0.38
		_atildi = false
	elif _kandil != null and _kandil.yanik:
		_kandil.sondur()
		soz.emit("Ay Yiyen Kurt bir ışığı yuttu!")
		_kandil = null
