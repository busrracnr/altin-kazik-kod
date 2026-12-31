class_name YildizKurdu
extends UstDusman
## Yıldız Kurdu (Canavar, Kat 3): kama aldırmaz, Altın Kazık'a bağlı iki ata koşar. Atlar düştüyse
## (ya da yoksa) kama döner ve öfkelenir.

const KARELER := preload("res://assets/sprites/kat3/yildiz_kurdu.tres")
const ISIRMA_ARALIGI := 1.3


func _init() -> void:
	_gorunum(KARELER, "Yıldız Kurdu")
	kurt_soyu = true
	azami_can = 9
	base_damage = 1.5
	kut_miktari = 2
	hiz = 72.0
	saldiri_bekleme = 1.1
	kosu_tozu = 0.4


func _yapay(kam: Node2D, _delta: float) -> void:
	var at: AtCifti = yonetici.atlar if yonetici != null else null
	if at == null or not at.ayakta_mi():
		yol_hedefi = null
		yaklas(kam, temas_mesafesi, 1.15)
		temas_saldirisi(kam, base_damage)
		return
	yol_hedefi = at
	var yer := at.en_yakin_yer(global_position)
	velocity = global_position.direction_to(yer) * hiz if global_position.distance_to(yer) > 26.0 else Vector2.ZERO
	if velocity == Vector2.ZERO and _saldiri_kalan <= 0.0:
		_saldiri_kalan = ISIRMA_ARALIGI
		_saldiri_animasyonu(at)
		at.hasar_al(1)
