class_name Aldaci
extends UstDusman
## Aldaçı (Ruh, Kat 2 ve yer altı): can çalar. Vurduğu kamdan bir can küresi koparır ve onu kapmaya
## koşar; kam önce yetişirse canını geri alır. Yerde duran küreleri de yer.

const KARELER := preload("res://assets/sprites/kat2/aldaci.tres")
const KAPMA := 24.0


func _init() -> void:
	_gorunum(KARELER, "Aldaçı")
	tur = Tur.RUH
	azami_can = 9
	base_damage = 1.2
	kut_miktari = 2
	hiz = 64.0
	saldiri_bekleme = 2.0
	zayifliklar = {Malzeme.ATES: 1.5, Malzeme.GUMUS: 1.5}


func _yapay(kam: Node2D, _delta: float) -> void:
	var kure := _kure_ara()
	yol_hedefi = kure
	if kure != null:
		yaklas(kure, 4.0, 1.15)
		if uzaklik(kure) <= KAPMA and kure._sure > 1.6:  # kama yetişme payı
			can = mini(can + maxi(roundi(azami_can * 0.35), 1), azami_can)
			modulate = Color(1.4, 2.2, 1.5)
			create_tween().tween_property(self, "modulate", Color.WHITE, 0.4)
			animasyon_oyna("attack")
			kure.queue_free()
			soz.emit("Aldaçı can küresini kaptı!")
		return
	yaklas(kam, temas_mesafesi)
	if temas_saldirisi(kam, base_damage) and yonetici != null:
		yonetici.can_kuresi_birak(kam.global_position + Vector2(randf_range(-1, 1), randf_range(-0.6, 0.6)).normalized() * 62.0)


func _kure_ara() -> CanKuresi:
	var en: CanKuresi = null
	for k in get_tree().get_nodes_in_group("oda_icerigi"):
		if k is CanKuresi and not k.is_queued_for_deletion() and uzaklik(k) < 320.0 and (en == null or uzaklik(k) < uzaklik(en)):
			en = k
	return en
