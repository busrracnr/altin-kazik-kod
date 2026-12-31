class_name KizilAlbis
extends EnemyBase
## Kızıl Albıs (Canavar): görünmez yaklaşır, kamı yakalayıp sıkar.
## Demirden kısa süre çekinir: kam demir Kargıyı burnunun dibinde savurursa ya da vurursa
## kamı bırakıp bir adım geriler, hemen yeniden saldırır (tereddüt aralığı var, zincirlenmez). Zayıflık: demir (+%100).
## Bars Yılı'nda geri çekilmez.

const DOKU := preload("res://assets/sprites/kat1/kizil_albis.png")
const KARELER := preload("res://assets/sprites/kat1/animasyon/kizil_albis.tres")
const YENI_KARELER := preload("res://assets/sprites/kat1/yeni/kizil_albis_yeni.tres")

## Deneme (SCRUM-32): PixelLab ile çizilen Kızıl Albıs. false: eski görsel.
static var yeni_cizim := true

enum Durum { SINSI, YAKALAMA, GERI_CEKIL }

@export var gorunmez_alfa := 0.1
@export var belirme_mesafesi := 42.0
@export var yakalama_suresi := 1.6
@export var sikma_hasari := 0.8
@export var sikma_araligi := 0.5
@export var geri_cekilme_suresi := 0.45
## Geri adımın hızı (hiz'ın katı).
@export var geri_cekilme_hizi := 0.9
@export var demir_gorme_mesafesi := 40.0
## İki tereddüt arası en az süre: bu arada demir onu durdurmaz.
@export var tereddut_araligi := 3.0
## Bıraktıktan sonra yeniden yakalayana kadar; kam zincirleme sıkılmasın.
@export var yakalama_bekleme := 1.6

var durum := Durum.SINSI
var _durum_kalan := 0.0
var _sikma_kalan := 0.0
var _tereddut_kalan := 0.0
var _yakalama_kalan := 0.0
var _yakalanan: Node2D


func _init() -> void:
	gorunen_ad = "Kızıl Albıs"
	tur = Tur.CANAVAR
	doku = DOKU
	hareket_kareleri = KARELER
	gorsel_yukseklik = 44.0
	if yeni_cizim:
		hareket_kareleri = YENI_KARELER
		# Oyunda 1:1 çizilsin: görünen boy = kaynak boyu.
		gorsel_yukseklik = float(YENI_KARELER.get_meta("boy_piksel")) / visual_scale_multiplier
		olum_suresi = 0.7  # yere yığılma görünsün
	azami_can = 14
	base_damage = 0.0
	kut_miktari = 3
	hiz = 52.0
	carpisma_yaricapi = 7.0
	zayifliklar = {Malzeme.DEMIR: 2.0}


func _ready() -> void:
	super._ready()
	_alfa_ayarla(gorunmez_alfa)


func _ai(delta: float) -> void:
	var kam := hedef_oyuncu()
	if kam == null:
		velocity = Vector2.ZERO
		return
	_durum_kalan -= delta
	_tereddut_kalan -= delta
	_yakalama_kalan -= delta
	var d := global_position.distance_to(kam.global_position)
	match durum:
		Durum.SINSI:
			velocity = global_position.direction_to(kam.global_position) * hiz if d > temas_mesafesi - 2.0 else Vector2.ZERO
			# Yaklaştıkça belirir.
			_alfa_ayarla(lerpf(1.0, gorunmez_alfa, clampf((d - 16.0) / belirme_mesafesi, 0.0, 1.0)))
			if _demiri_goruyor_mu(kam, d):
				_geri_cekil()
			elif d <= temas_mesafesi and _yakalama_kalan <= 0.0 and not (kam is KamOyuncu and kam.kaciniyor_mu()):
				_yakala(kam)
		Durum.YAKALAMA:
			velocity = Vector2.ZERO
			global_position = global_position.move_toward(kam.global_position + Vector2(10.0 * visual_scale_multiplier, 0), 60.0 * delta)
			_sikma_kalan -= delta
			if _sikma_kalan <= 0.0:
				_sikma_kalan = sikma_araligi
				hasar_ver(kam, sikma_hasari)
			if _durum_kalan <= 0.0:
				_birak()
				_geri_cekil()
		Durum.GERI_CEKIL:
			velocity = kam.global_position.direction_to(global_position) * hiz * geri_cekilme_hizi
			_alfa_ayarla(move_toward(_gorsel_alfa(), gorunmez_alfa, delta))
			if _durum_kalan <= 0.0:
				durum = Durum.SINSI


func _demiri_goruyor_mu(kam: Node2D, d: float) -> bool:
	if bars_yili_mi() or _tereddut_kalan > 0.0 or d > demir_gorme_mesafesi:
		return false
	var demir: bool = "silah_malzemesi" in kam and kam.silah_malzemesi == Malzeme.DEMIR
	return demir and kam.has_method("kargi_savruluyor_mu") and kam.kargi_savruluyor_mu()


func _yakala(kam: Node2D) -> void:
	durum = Durum.YAKALAMA
	_durum_kalan = yakalama_suresi
	_sikma_kalan = 0.2
	_yakalanan = kam
	_alfa_ayarla(1.0)
	# Yakalama: kama dönüp kollarını uzatır ve sıkarken o karede kalır.
	if animator != null:
		animator.yone_bak(kam.global_position - global_position)
	animasyon_tut("attack")
	if kam.has_method("yakalan"):
		kam.yakalan(yakalama_suresi)


func _birak() -> void:
	if _yakalanan != null and is_instance_valid(_yakalanan) and _yakalanan.has_method("serbest_birak"):
		_yakalanan.serbest_birak()
	if _yakalanan != null:
		_yakalama_kalan = yakalama_bekleme
	_yakalanan = null
	animasyon_birak()


func _geri_cekil() -> void:
	if bars_yili_mi() or _tereddut_kalan > 0.0:
		durum = Durum.SINSI
		return
	durum = Durum.GERI_CEKIL
	_tereddut_kalan = tereddut_araligi
	_durum_kalan = geri_cekilme_suresi
	_alfa_ayarla(0.7)


## Vurulunca bırakır; son tereddütünden beri yeterince geçtiyse bir adım geriler.
func _hasar_alindiginda(miktar: int, kaynak_konumu: Vector2) -> void:
	super._hasar_alindiginda(miktar, kaynak_konumu)
	if durum == Durum.YAKALAMA:
		_birak()
		animasyon_oyna("hurt", 0.18)
		_geri_cekil()
	elif durum == Durum.SINSI:
		_geri_cekil()


func _oldugunde() -> void:
	_birak()
	super._oldugunde()


## Yıldırım ışığı: kısa süre görünür ve sersem kalır.
func aciga_cik(sure: float) -> void:
	if olu:
		return
	if durum == Durum.YAKALAMA:
		_birak()
	durum = Durum.SINSI
	_alfa_ayarla(1.0)
	sersemlet(sure)


func _alfa_ayarla(a: float) -> void:
	if gorsel != null:
		gorsel.modulate.a = a


func _gorsel_alfa() -> float:
	return gorsel.modulate.a if gorsel != null else 1.0
