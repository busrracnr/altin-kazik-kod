class_name KaraTilki
extends EnemyBase
## Kara Tilki (Canavar): hızlıdır; kamı tuzaklara ve çukurlara doğru kaçarak sürükler,
## fırsat bulunca atılıp ısırır. Zayıflık: demir (+%50).
##
##   YAKLAS : kama sokulur
##   KAC    : tuzak varsa onu kamla arasına alır ve arkasında bekler; yoksa boşluğu en
##            geniş yöne kaçar. Yaklaş / kaç eşikleri ayrıdır, sınırda gidip gelmez.
##   ATIL   : kısa, düz sıçrama; duvara değince biter
##   COKUK  : It (Köpek) Yılı kuralı, aşağıda
##
## It (Köpek) Yılı kuralı: canı %20'nin altına inince saldırmayı bırakıp yere çöker.
## Kam yaklaşıp eğilirse (E) run sonuna kadar dost olarak yanında savaşır.
## Çöken tilki dalgayı bekletmez (OdaYoneticisi.kalan_dusman saymaz).

const DOKU := preload("res://assets/sprites/kat1/kara_tilki.png")
const KARELER := preload("res://assets/sprites/kat1/animasyon/kara_tilki.tres")
const YENI_KARELER := preload("res://assets/sprites/kat1/yeni/kara_tilki_yeni.tres")
const YARALI_ORANI := 0.2

## Deneme (SCRUM-32): PixelLab ile çizilen Kara Tilki. false: eski görsel.
static var yeni_cizim := true

enum Hal { YAKLAS, KAC, ATIL, COKUK }

## Kam bundan yakınsa kaçmaya başlar; birakma_mesafesi'nden uzaksa kaçmayı bırakır.
@export var kacis_mesafesi := 90.0
@export var birakma_mesafesi := 135.0
@export var atilma_mesafesi := 48.0
@export var atilma_hizi := 230.0
@export var atilma_suresi := 0.32
@export var atilma_bekleme := 2.2
## Kaçış yönü bu aralıkla yeniden seçilir; arada yön yumuşak döner.
@export var karar_araligi := 0.15
@export var donus_hizi := 9.0
## Tuzağın arkasında durduğu uzaklık ve tuzağı fark etme menzili.
@export var tuzak_payi := 32.0
@export var tuzak_menzili := 260.0

var hal := Hal.YAKLAS
var yarali: bool:
	get:
		return hal == Hal.COKUK
var _atilma_kalan := 0.0
var _atilma_bekleme_kalan := 1.0
var _atilma_yonu := Vector2.ZERO
var _karar_kalan := 0.0
var _kosu := Vector2.ZERO
var _hedef_kosu := Vector2.ZERO
var _pusuda := false
var _sikisik := false
var _istem: Label


func _init() -> void:
	gorunen_ad = "Kara Tilki"
	tur = Tur.CANAVAR
	doku = DOKU
	hareket_kareleri = KARELER
	gorsel_yukseklik = 26.0
	if yeni_cizim:
		hareket_kareleri = YENI_KARELER
		# Oyunda 1:1 çizilsin: görünen boy = kaynak boyu.
		gorsel_yukseklik = float(YENI_KARELER.get_meta("boy_piksel")) / visual_scale_multiplier
		olum_suresi = 0.45  # dumana dönüşme görünsün
	azami_can = 10
	base_damage = 1.5
	kut_miktari = 2
	hiz = 92.0
	kosu_tozu = 0.6
	saldiri_bekleme = 0.5
	carpisma_yaricapi = 7.0


func _ready() -> void:
	super._ready()
	if animator != null:
		animator.eksen_histerezisi = 1.7  # çapraz koşuda yan / arka kare arasında gidip gelmesin


func _ai(delta: float) -> void:
	if hal != Hal.COKUK and it_yili_mi() and can_orani() < YARALI_ORANI:
		_yaraliya_gec()
	if hal == Hal.COKUK:
		velocity = Vector2.ZERO
		if animator != null and animator.kilit != "crouch":
			animasyon_tut("crouch")  # sersemleme bitince animasyon bırakılıyor; yeniden çök
		return
	var kam := hedef_oyuncu()
	if kam == null:
		velocity = Vector2.ZERO
		return
	_atilma_bekleme_kalan -= delta
	if hal == Hal.ATIL:
		_atil(kam, delta)
		return
	var d := global_position.distance_to(kam.global_position)
	if _atilma_bekleme_kalan <= 0.0 and d > 1.0 and d < atilma_mesafesi * (1.5 if _sikisik else 1.0):
		_atilmaya_basla(kam)
		return
	if hal == Hal.YAKLAS and d < kacis_mesafesi:
		hal = Hal.KAC
		_karar_kalan = 0.0
	elif hal == Hal.KAC and d > birakma_mesafesi:
		hal = Hal.YAKLAS
		_pusuda = false
	if hal == Hal.YAKLAS:
		_sikisik = false
		_kosuya_don(global_position.direction_to(kam.global_position), delta)
		velocity = _kosu * hiz * 0.55
	else:
		_kac(kam, delta)


# ---------------------------------------------------------------- atılma

func _atilmaya_basla(kam: Node2D) -> void:
	hal = Hal.ATIL
	_atilma_kalan = atilma_suresi
	_atilma_bekleme_kalan = atilma_bekleme
	_atilma_yonu = global_position.direction_to(kam.global_position)
	# Atılma: yüzü kama, saldırı kareleri atılma boyunca.
	if animator != null:
		animator.yone_bak(_atilma_yonu)
	animasyon_oyna("attack", atilma_suresi)


func _atil(kam: Node2D, delta: float) -> void:
	_atilma_kalan -= delta
	velocity = _atilma_yonu * atilma_hizi
	temas_saldirisi(kam, base_damage, temas_mesafesi + 4.0)
	if _atilma_kalan <= 0.0 or (alan != null and alan.bosluk(global_position + _atilma_yonu * 6.0) < carpisma_yaricapi):
		hal = Hal.KAC
		_kosu = _atilma_yonu
		_karar_kalan = 0.0
		_pusuda = false


# ---------------------------------------------------------------- kaçış

func _kac(kam: Node2D, delta: float) -> void:
	_karar_kalan -= delta
	var pusu := _pusu_noktasi(kam)
	if pusu != Vector2.INF:
		_sikisik = false
		var m := global_position.distance_to(pusu)
		# Pusuda dur, kama bak; yer ancak belirgin kayınca yeniden koş.
		_pusuda = m < (22.0 if _pusuda else 7.0)
		if _pusuda:
			velocity = Vector2.ZERO
			return
		_kosuya_don(global_position.direction_to(pusu), delta)
		velocity = _kosu * hiz
		return
	_pusuda = false
	if _karar_kalan <= 0.0:
		_karar_kalan = karar_araligi
		_hedef_kosu = _kacis_yonu(kam)
	_kosuya_don(_hedef_kosu, delta)
	velocity = _kosu * hiz


## Tuzağın kama göre arkası. Uygun tuzak yoksa Vector2.INF.
func _pusu_noktasi(kam: Node2D) -> Vector2:
	var en_iyi := Vector2.INF
	var en_kisa := tuzak_menzili
	var kama := global_position.direction_to(kam.global_position)
	for t in get_tree().get_nodes_in_group("tehlikeler"):
		if not t is Node2D:
			continue
		var tp: Vector2 = (t as Node2D).global_position
		if kam.global_position.distance_to(tp) < 24.0:
			continue  # kam zaten tuzakta: arkası belirsiz
		var p := tp + kam.global_position.direction_to(tp) * tuzak_payi
		var m := global_position.distance_to(p)
		if m >= en_kisa or (alan != null and alan.bosluk(p) < carpisma_yaricapi):
			continue
		# Kamın içinden geçerek gidilecek tuzak kaçış değildir.
		if m > 24.0 and global_position.direction_to(p).dot(kama) > 0.5:
			continue
		en_kisa = m
		en_iyi = p
	return en_iyi


## 16 yönü puanlar: kamdan uzaklaşma + öndeki boşluk + o anki yönü koruma.
func _kacis_yonu(kam: Node2D) -> Vector2:
	var kac := kam.global_position.direction_to(global_position)
	if kac == Vector2.ZERO:
		kac = Vector2.LEFT if _yuz_sag else Vector2.RIGHT  # tam üst üste
	if alan == null:
		return kac
	var en_iyi := kac
	var en_puan := -INF
	_sikisik = true
	for i in 16:
		var y := kac.rotated(i * TAU / 16.0)
		if not alan.acik_mi(global_position, y, 40.0, carpisma_yaricapi):
			continue
		var puan := y.dot(kac) + clampf(alan.bosluk(global_position + y * 40.0) / 50.0, 0.0, 1.0) * 0.7 + y.dot(_kosu) * 0.7
		if y.dot(kac) > 0.3:
			_sikisik = false
		if puan > en_puan:
			en_puan = puan
			en_iyi = y
	return en_iyi


func _kosuya_don(yon: Vector2, delta: float) -> void:
	if yon == Vector2.ZERO:
		return
	if _kosu == Vector2.ZERO:
		_kosu = yon
	else:
		_kosu = Vector2.from_angle(rotate_toward(_kosu.angle(), yon.angle(), donus_hizi * delta))


# ---------------------------------------------------------------- It Yılı

func _yaraliya_gec() -> void:
	hal = Hal.COKUK
	add_to_group("etkilesimli")
	animasyon_tut("crouch")
	if gorsel != null and hareket_kareleri != YENI_KARELER:
		gorsel.rotation = 0.35  # yere çökmüş görünüm (çarpışma şekli dönmez)
	_istem = Label.new()
	_istem.text = "E: Eğil"
	_istem.add_theme_font_size_override("font_size", 8)
	_istem.add_theme_color_override("font_outline_color", Color.BLACK)
	_istem.add_theme_constant_override("outline_size", 3)
	# Yeni çizimde tilki yere yatar (boyu ~26 px): yazı hemen üstünde dursun.
	var boy := 26.0 if hareket_kareleri == YENI_KARELER else gorunen_boy()
	_istem.position = Vector2(-14, -boy - 14.0)
	add_child(_istem)


func etkilesime_acik_mi() -> bool:
	return hal == Hal.COKUK and not dost and not olu


## Kam eğildi: tilki dost olur.
func etkiles(_kam: Node) -> void:
	if not etkilesime_acik_mi():
		return
	remove_from_group("etkilesimli")
	if _istem != null:
		_istem.queue_free()
		_istem = null
	if gorsel != null:
		gorsel.rotation = 0.0
	hal = Hal.YAKLAS
	animasyon_birak()
	dost_ol()
