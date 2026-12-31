class_name GokKurdu
extends EnemyBase
## Yedi Kurt Koşusu'nun kurdu: gök kısrağına koşar, kısrak yoksa kama döner.
## Eski görselde Kara Tilki kareleri buz mavisine boyanır; yenisinin kendi çizimi var.

const KARELER := preload("res://assets/sprites/kat1/animasyon/kara_tilki.tres")

const YENI_KARELER := preload("res://assets/sprites/kat1/yeni/gok_kurdu_yeni.tres")

## Deneme (SCRUM-32): PixelLab ile çizilen yıldızlı Gök Kurdu. false: eski görsel.
static var yeni_cizim := true

@export var isirma_hasari := 3

var kisrak: TarafsizVarlik


func _init() -> void:
	gorunen_ad = "Gök Kurdu"
	tur = Tur.CANAVAR
	hareket_kareleri = KARELER
	gorsel_yukseklik = 28.0
	if yeni_cizim:
		hareket_kareleri = YENI_KARELER
		# Oyunda 1:1 çizilsin: görünen boy = kaynak boyu.
		gorsel_yukseklik = float(YENI_KARELER.get_meta("boy_piksel")) / visual_scale_multiplier
		olum_suresi = 0.7  # yere yığılma görünsün
	azami_can = 10
	base_damage = 1.0
	kut_miktari = 2
	hiz = 62.0
	saldiri_bekleme = 1.1


func _ready() -> void:
	super._ready()
	if gorsel != null and hareket_kareleri == KARELER:
		gorsel.modulate = Color(0.6, 0.8, 1.35)


func _ai(delta: float) -> void:
	if kisrak == null or not is_instance_valid(kisrak) or kisrak.olu:
		super._ai(delta)
		return
	if global_position.distance_to(kisrak.global_position) > temas_mesafesi + 6.0:
		velocity = global_position.direction_to(kisrak.global_position) * hiz
		return
	velocity = Vector2.ZERO
	if _saldiri_kalan <= 0.0:
		_saldiri_kalan = saldiri_bekleme
		_saldiri_animasyonu(kisrak)
		kisrak.yaralan(isirma_hasari)
