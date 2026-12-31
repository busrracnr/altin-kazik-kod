class_name KarasHan
extends UstDusman
## Karaş Han (Elit, Kat 3): Erlik'in karanlık oğlu. Odayı karartır, karanlıkta kamın arkasına geçip
## biçer. Işıkta yavaş ve ağırdır.

const KARELER := preload("res://assets/sprites/kat3/karas_han.tres")
const KARARTMA := 7.0

var _karart_bekle := 3.0


func _init() -> void:
	_gorunum(KARELER, "Karaş Han")
	elit = true
	azami_can = 52
	base_damage = 1.8
	kut_miktari = 12
	hiz = 54.0
	saldiri_bekleme = 1.5
	geri_itilme_gucu = 50.0


func _yapay(kam: Node2D, delta: float) -> void:
	_karart_bekle -= delta
	if _karart_bekle <= 0.0 and yonetici != null:
		_karart_bekle = KARARTMA + 7.0
		hazirla("karart", 0.8, 40.0, 0.0, null, "special")
		return
	yaklas(kam, 30.0)
	if _saldiri_kalan > 0.0:
		return
	var karanlik := yonetici != null and yonetici.karanlik_mi()
	if karanlik and uzaklik(kam) > 70.0:
		_arkasina_gec(kam)
		hazirla("bic", 0.6, 60.0, 4.2)
	elif uzaklik(kam) < 48.0:
		hazirla("bic", 0.65, 60.0, 3.6)


func _arkasina_gec(kam: Node2D) -> void:
	for i in 8:
		var yer := kam.global_position + Vector2(38, 0).rotated(randf() * TAU) * Vector2(1.0, 0.7)
		if alan == null or alan.bosluk(yer) > 14.0:
			global_position = yer
			modulate.a = 0.0
			create_tween().tween_property(self, "modulate:a", 1.0, 0.25)
			return


func _indi(ad: String, _merkez: Vector2) -> void:
	if ad == "karart":
		yonetici.karart(KARARTMA)
		_saldiri_kalan = 0.8
		soz.emit("Karaş Han ışığı örttü! Sesine kulak ver.")
