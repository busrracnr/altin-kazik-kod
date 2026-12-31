class_name KaraAlbis
extends EnemyBase
## Kara Albıs (Elit): esmer ve ağırbaşlı. Ağır darbesi kâbus bırakır: ekran kararır.
## Canı yarıya inince çakala (yırtıcı) dönüşür: hızlanır, ısırır.
## Ölünce elit ödülü tetikler. Zayıflık: demir (+%50).

const DOKU := preload("res://assets/sprites/kat1/kara_albis.png")
const DOKU_CAKAL := preload("res://assets/sprites/kat1/kara_tilki.png")
const KARELER := preload("res://assets/sprites/kat1/animasyon/kara_albis.tres")
const KARELER_CAKAL := preload("res://assets/sprites/kat1/animasyon/kara_tilki.tres")

const YENI_KARELER := preload("res://assets/sprites/kat1/yeni/kara_albis_yeni.tres")
const YENI_CAKAL := preload("res://assets/sprites/kat1/yeni/kara_albis_cakal.tres")

## Deneme (SCRUM-32): PixelLab ile çizilen Kara Albıs ve çakal. false: eski görseller.
static var yeni_cizim := true

@export var agir_darbe_hasari := 3.0
@export var agir_darbe_menzili := 34.0
@export var agir_darbe_hazirlik := 0.7
@export var kabus_suresi := 2.5

var cakal := false
var _hazirlik_kalan := 0.0


func _init() -> void:
	gorunen_ad = "Kara Albıs"
	tur = Tur.CANAVAR
	doku = DOKU
	hareket_kareleri = KARELER
	gorsel_yukseklik = 46.0
	if yeni_cizim:
		hareket_kareleri = YENI_KARELER
		gorsel_yukseklik = _bire_bir(YENI_KARELER)
		olum_suresi = 0.7  # yere yığılma görünsün
	azami_can = 30
	base_damage = 1.5
	kut_miktari = 8
	hiz = 48.0
	saldiri_bekleme = 1.6
	elit = true
	carpisma_yaricapi = 9.0
	geri_itilme_gucu = 70.0


## Oyunda 1:1 çizilsin: görünen boy = kaynak boyu.
func _bire_bir(kareler: SpriteFrames) -> float:
	return float(kareler.get_meta("boy_piksel")) / visual_scale_multiplier


func _ai(delta: float) -> void:
	var kam := hedef_oyuncu()
	if kam == null:
		velocity = Vector2.ZERO
		return
	if not cakal and can_orani() <= 0.5:
		_cakala_donus()
	var d := global_position.distance_to(kam.global_position)
	if cakal:
		velocity = global_position.direction_to(kam.global_position) * hiz if d > temas_mesafesi else Vector2.ZERO
		temas_saldirisi(kam, base_damage)
		return
	if _hazirlik_kalan > 0.0:
		velocity = Vector2.ZERO
		_hazirlik_kalan -= delta
		queue_redraw()
		if _hazirlik_kalan <= 0.0:
			# Ağır darbe anı: kaldırılan kanatlar iner (hızlı attack).
			animasyon_birak()
			animasyon_oyna("attack", -1.0, 1.6)
			if global_position.distance_to(kam.global_position) <= agir_darbe_menzili:
				hasar_ver(kam, agir_darbe_hasari)
				if kam.has_method("kabus_gor"):
					kam.kabus_gor(kabus_suresi)
			_saldiri_kalan = saldiri_bekleme
		return
	velocity = global_position.direction_to(kam.global_position) * hiz if d > 22.0 else Vector2.ZERO
	if d <= agir_darbe_menzili and _saldiri_kalan <= 0.0:
		_hazirlik_kalan = agir_darbe_hazirlik
		# Uyarı: kama dönüp yavaşça kalkar ve darbeye kadar o karede bekler.
		if animator != null:
			animator.yone_bak(kam.global_position - global_position)
		animasyon_tut("special", 0.5)


func _cakala_donus() -> void:
	cakal = true
	_hazirlik_kalan = 0.0
	hiz = 100.0
	saldiri_bekleme = 0.7
	animasyon_birak()
	if yeni_cizim:
		formu_degistir(YENI_CAKAL, _bire_bir(YENI_CAKAL))
	else:
		formu_degistir(KARELER_CAKAL, 30.0, Color(0.55, 0.35, 0.35))
	queue_redraw()


func _draw() -> void:
	if _hazirlik_kalan > 0.0 and not cakal:
		var oran := 1.0 - _hazirlik_kalan / agir_darbe_hazirlik
		draw_circle(Vector2.ZERO, agir_darbe_menzili, Color(0.5, 0.0, 0.1, 0.18 + 0.25 * oran))
		draw_arc(Vector2.ZERO, agir_darbe_menzili, 0.0, TAU, 32, Color(0.8, 0.1, 0.15, 0.8), 1.5)
