class_name KanYagmuru
extends UstDusman
## Kan Yağmuru Ruhu (Uçan, Kat 3): duvarların üstünden süzülür, uzakta durur ve kamın bastığı yere
## kan yağdırır. Değen damla kanama bırakır.

const KARELER := preload("res://assets/sprites/kat3/kan_yagmuru.tres")
const MESAFE := 105.0


func _init() -> void:
	_gorunum(KARELER, "Kan Yağmuru Ruhu")
	tur = Tur.UCAN
	azami_can = 8
	base_damage = 1.0
	kut_miktari = 2
	hiz = 58.0
	saldiri_bekleme = 2.6
	engel_dolas = false
	collision_mask = 0
	zayifliklar = {Malzeme.BAKIR: 1.5}


func _ready() -> void:
	super._ready()
	_saldiri_kalan = randf_range(0.8, 2.2)


func _yapay(kam: Node2D, _delta: float) -> void:
	var d := uzaklik(kam)
	var yon := global_position.direction_to(kam.global_position)
	if alan != null and alan.kesin_bosluk(global_position) < 8.0:
		velocity = yon * hiz  # duvarın üstünde asılı kalmasın: kargı oraya yetişmez
	elif d > MESAFE + 18.0:
		velocity = yon * hiz
	elif d < MESAFE - 45.0:
		velocity = -yon * hiz * 0.55  # yetişilebilir
	else:
		velocity = Vector2.ZERO
	if d < MESAFE + 60.0 and _saldiri_kalan <= 0.0:
		hazirla("kan", 0.95, 36.0, 1.6, kam.global_position)


func _vurdu(_ad: String, kam: Node2D) -> void:
	if kam is KamOyuncu:
		kam.kana(4.5)


func _indi(_ad: String, merkez: Vector2) -> void:
	if yonetici != null:
		var leke := KanLekesi.new()
		leke.position = merkez
		yonetici.icerik_ekle(leke)
