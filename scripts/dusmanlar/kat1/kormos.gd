class_name Kormos
extends EnemyBase
## Körmös (Ruh): Erlik'in örsünden doğan küçük kötü ruh. Sürüler halinde saldırır.
## Zayıflık: ateş ve gümüş (+%50). Tek başına zayıf; kalabalıkta tehlikeli.

const DOKU := preload("res://assets/sprites/kat1/kormos.png")
const KARELER := preload("res://assets/sprites/kat1/animasyon/kormos.tres")
const YENI_KARELER := preload("res://assets/sprites/kat1/yeni/kormos_yeni.tres")

## Deneme (SCRUM-32): PixelLab ile çizilen dört yönlü Körmös. false: eski görsel.
static var yeni_cizim := true

## Sürü üyeleri arasında korunacak mesafe.
@export var ayrilma_mesafesi := 16.0
## Kamın çevresinde dönerken tutulan yarıçap; sırası gelen dalar.
@export var donme_yaricapi := 38.0

var _faz := 0.0
var _dalis_kalan := 0.0


func _init() -> void:
	gorunen_ad = "Körmös"
	tur = Tur.RUH
	doku = DOKU
	hareket_kareleri = KARELER  # tek yön (ön yüz); sağ/sol flip_h ile
	gorsel_yukseklik = 22.0
	if yeni_cizim:
		hareket_kareleri = YENI_KARELER
		# Oyunda 1:1 çizilsin: görünen boy = kaynak boyu.
		gorsel_yukseklik = float(YENI_KARELER.get_meta("boy_piksel")) / visual_scale_multiplier
		olum_suresi = 0.4  # dumana dönüşme görünsün
	azami_can = 4
	base_damage = 0.9
	kut_miktari = 1
	hiz = 68.0
	saldiri_bekleme = 1.1
	carpisma_yaricapi = 5.0
	geri_itilme_gucu = 200.0
	zayifliklar = {Malzeme.ATES: 1.5, Malzeme.GUMUS: 1.5}


func _ready() -> void:
	super._ready()
	ayrilma_mesafesi *= visual_scale_multiplier
	_faz = randf() * TAU
	_dalis_kalan = randf_range(0.6, 2.0)


func _ai(delta: float) -> void:
	var hedef := hedef_oyuncu()
	if hedef == null:
		velocity = Vector2.ZERO
		return
	_faz += delta * 1.6
	_dalis_kalan -= delta
	var hedef_nokta: Vector2
	if _dalis_kalan <= 0.0:
		# Sırası gelen dalar, vurur, sonra halkaya döner.
		hedef_nokta = hedef.global_position
		if temas_saldirisi(hedef, base_damage):
			_dalis_kalan = randf_range(1.2, 2.4)
	else:
		hedef_nokta = hedef.global_position + Vector2.RIGHT.rotated(_faz) * donme_yaricapi
	var yon := global_position.direction_to(hedef_nokta)
	velocity = (yon + _ayrilma() * 1.2).normalized() * hiz


## Sürüdeki diğer Körmöslerden uzaklaşma vektörü (üst üste binmesinler).
func _ayrilma() -> Vector2:
	var itme := Vector2.ZERO
	for k in get_tree().get_nodes_in_group("dusmanlar"):
		if k != self and k is Kormos:
			var fark: Vector2 = global_position - (k as Node2D).global_position
			var m := fark.length()
			if m > 0.01 and m < ayrilma_mesafesi:
				itme += fark / m * (1.0 - m / ayrilma_mesafesi)
	return itme
