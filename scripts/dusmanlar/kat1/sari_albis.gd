class_name SariAlbis
extends EnemyBase
## Sarı Albıs (Canavar): güzel bir kadın görünümünde uzak durur ve kamı büyüler
## (kontroller ters döner). Arada tilki ya da keçiye dönüşür:
##   Kadın: büyü yapar, dibine girilince kısa bir geri adım atar, sonra yerinde vurur · Tilki: hızlı ısırır · Keçi: toynak hücumu.
## Zayıflık: demir (+%50).

const DOKU_KADIN := preload("res://assets/sprites/kat1/sari_albis.png")
const DOKU_TILKI := preload("res://assets/sprites/kat1/kara_tilki.png")
const KARELER_KADIN := preload("res://assets/sprites/kat1/animasyon/sari_albis.tres")
const KARELER_TILKI := preload("res://assets/sprites/kat1/animasyon/kara_tilki.tres")

const YENI_KADIN := preload("res://assets/sprites/kat1/yeni/sari_albis_yeni.tres")
const YENI_TILKI := preload("res://assets/sprites/kat1/yeni/sari_albis_tilki.tres")
const YENI_KECI := preload("res://assets/sprites/kat1/yeni/sari_albis_keci.tres")

## Deneme (SCRUM-32): PixelLab ile çizilen Sarı Albıs, sarı tilki ve keçi. false: eski görseller.
static var yeni_cizim := true

enum Form { KADIN, TILKI, KECI }

@export var form_suresi := 6.0
@export var buyu_menzili := 80.0
@export var buyu_hazirlik := 0.9
@export var buyu_bekleme := 4.0
@export var ters_kontrol_suresi := 3.0
## Kadın formu: kam bundan yakınsa geri adım atar, bundan uzaksa yaklaşır.
@export var geri_adim_mesafesi := 36.0
@export var yaklasma_mesafesi := 56.0
@export var geri_adim_suresi := 0.4
@export var geri_adim_araligi := 2.5
## Geri adımın hızı (hiz'ın katı).
@export var geri_adim_hizi := 0.6

## Keçi formunun hücumu (taban).
@export var keci_hasari := 1.6

var form := Form.KADIN
var _form_kalan := 0.0
var _buyu_kalan := 0.0
var _buyu_bekleme_kalan := 1.5
var _hucum_kalan := 0.0
var _hucum_hazirlik := 0.0
var _hucum_yonu := Vector2.ZERO
var _geri_adim_kalan := 0.0
var _geri_adim_bekleme := 0.0


func _init() -> void:
	gorunen_ad = "Sarı Albıs"
	tur = Tur.CANAVAR
	doku = DOKU_KADIN
	hareket_kareleri = KARELER_KADIN
	gorsel_yukseklik = 40.0
	if yeni_cizim:
		hareket_kareleri = YENI_KADIN
		gorsel_yukseklik = _bire_bir(YENI_KADIN)
		olum_suresi = 0.7  # yere yığılma görünsün
	azami_can = 12
	base_damage = 1.0
	kut_miktari = 3
	hiz = 46.0
	carpisma_yaricapi = 7.0


## Oyunda 1:1 çizilsin: görünen boy = kaynak boyu.
func _bire_bir(kareler: SpriteFrames) -> float:
	return float(kareler.get_meta("boy_piksel")) / visual_scale_multiplier


func _ready() -> void:
	super._ready()
	_form_kalan = form_suresi


func _ai(delta: float) -> void:
	var kam := hedef_oyuncu()
	if kam == null:
		velocity = Vector2.ZERO
		return
	_form_kalan -= delta
	if _form_kalan <= 0.0 and _buyu_kalan <= 0.0:
		_form_degistir()
	var d := global_position.distance_to(kam.global_position)
	match form:
		Form.KADIN:
			_kadin(kam, d, delta)
		Form.TILKI:
			velocity = global_position.direction_to(kam.global_position) * 105.0 if d > temas_mesafesi else Vector2.ZERO
			temas_saldirisi(kam, base_damage)
		Form.KECI:
			_keci(kam, delta)
	queue_redraw()


func _kadin(kam: Node2D, d: float, delta: float) -> void:
	_buyu_bekleme_kalan -= delta
	_geri_adim_kalan -= delta
	_geri_adim_bekleme -= delta
	if _buyu_kalan > 0.0:
		velocity = Vector2.ZERO
		_buyu_kalan -= delta
		if _buyu_kalan <= 0.0:
			animasyon_birak()
			animasyon_oyna("attack")
			if global_position.distance_to(kam.global_position) <= buyu_menzili + 12.0 and kam.has_method("kontrolleri_ters_cevir"):
				kam.kontrolleri_ters_cevir(ters_kontrol_suresi)
			_buyu_bekleme_kalan = buyu_bekleme
		return
	if d < geri_adim_mesafesi and _geri_adim_bekleme <= 0.0:
		_geri_adim_kalan = geri_adim_suresi
		_geri_adim_bekleme = geri_adim_araligi
	if _geri_adim_kalan > 0.0:
		velocity = kam.global_position.direction_to(global_position) * hiz * geri_adim_hizi
	elif d < geri_adim_mesafesi:
		# Kaçmaz: üstüne yürür ve vurur.
		velocity = global_position.direction_to(kam.global_position) * hiz if d > temas_mesafesi else Vector2.ZERO
		temas_saldirisi(kam, base_damage)
	elif d > yaklasma_mesafesi:
		velocity = global_position.direction_to(kam.global_position) * hiz
	else:
		velocity = global_position.direction_to(kam.global_position).orthogonal() * hiz * 0.6
	if _buyu_bekleme_kalan <= 0.0 and d <= buyu_menzili:
		_buyu_kalan = buyu_hazirlik
		# Büyü hazırlığı: kama dönüp el kaldırır (special → attack kareleri, yavaş), tutar.
		if animator != null:
			animator.yone_bak(kam.global_position - global_position)
		animasyon_tut("special", 0.5)


func _keci(kam: Node2D, delta: float) -> void:
	if _hucum_kalan > 0.0:
		_hucum_kalan -= delta
		velocity = _hucum_yonu * 240.0
		temas_saldirisi(kam, keci_hasari, temas_mesafesi + 4.0, true)
		return
	if _hucum_hazirlik > 0.0:
		velocity = Vector2.ZERO
		_hucum_hazirlik -= delta
		if _hucum_hazirlik <= 0.0:
			_hucum_kalan = 0.4
			_hucum_yonu = global_position.direction_to(kam.global_position)
			animasyon_birak()
			animasyon_oyna("attack", 0.4)
		return
	velocity = global_position.direction_to(kam.global_position) * hiz
	if global_position.distance_to(kam.global_position) < 90.0 and _saldiri_kalan <= 0.0:
		_hucum_hazirlik = 0.5
		_saldiri_kalan = 1.6
		if animator != null:
			animator.yone_bak(kam.global_position - global_position)
		animasyon_tut("special")


func _form_degistir() -> void:
	var secenekler := [Form.KADIN, Form.TILKI, Form.KECI]
	secenekler.erase(form)
	form = secenekler.pick_random()
	_form_kalan = form_suresi
	_buyu_kalan = 0.0
	_hucum_kalan = 0.0
	_hucum_hazirlik = 0.0
	animasyon_birak()
	if yeni_cizim:
		var kareler: SpriteFrames = [YENI_KADIN, YENI_TILKI, YENI_KECI][form]
		formu_degistir(kareler, _bire_bir(kareler))
		_duman()
		return
	match form:
		Form.KADIN:
			formu_degistir(KARELER_KADIN, 40.0)
		Form.TILKI:
			formu_degistir(KARELER_TILKI, 24.0, Color(1.0, 0.82, 0.35))
		Form.KECI:
			# Keçi için ayrı sayfa yok: kahve tonlu dört ayaklı (tilki kareleri) + boynuz çizimi.
			formu_degistir(KARELER_TILKI, 30.0, Color(0.85, 0.65, 0.4))
	# Boynuzlar (_draw) gövdenin üstünde çizilsin.
	if gorsel != null:
		gorsel.show_behind_parent = form == Form.KECI
	_duman()


func _duman() -> void:
	var p := CPUParticles2D.new()
	p.one_shot = true
	p.emitting = true
	p.amount = 14
	p.lifetime = 0.5
	p.explosiveness = 1.0
	p.direction = Vector2.UP
	p.spread = 180.0
	p.initial_velocity_min = 20.0
	p.initial_velocity_max = 45.0
	p.gravity = Vector2.ZERO
	p.color = Color(1.0, 0.9, 0.5, 0.8)
	p.position = Vector2(0, -14)
	add_child(p)
	get_tree().create_timer(0.8).timeout.connect(p.queue_free)


func _draw() -> void:
	if form == Form.KADIN and _buyu_kalan > 0.0:
		var oran := 1.0 - _buyu_kalan / buyu_hazirlik
		draw_arc(Vector2(0, -12), buyu_menzili * oran, 0.0, TAU, 40, Color(1.0, 0.85, 0.2, 0.6), 1.5)
	elif form == Form.KECI and yeni_cizim:
		# Boynuzlar çizimin içinde; yalnız hücum uyarısı başın üstünde.
		if _hucum_hazirlik > 0.0:
			var x := 18.0 if animator != null and animator.yon == "sag" else (-18.0 if animator != null and animator.yon == "sol" else 0.0)
			draw_circle(Vector2(x * 1.3, -gorunen_boy() + 8.0), 3.0, Color(1, 0.3, 0.2, 0.9))
	elif form == Form.KECI:
		# Boynuzlar başın üstünde: yan bakışta baş önde, ön/arka bakışta ortada.
		var bas := Vector2(0, -24)
		if animator != null and (animator.yon == "sag" or animator.yon == "sol"):
			bas = Vector2(11.0 if animator.yon == "sag" else -11.0, -20)
		var renk := Color(0.95, 0.9, 0.75)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE * gorunen_boy() / gorsel_yukseklik)
		draw_line(bas + Vector2(-2, 0), bas + Vector2(-6, -8), renk, 2.0)
		draw_line(bas + Vector2(2, 0), bas + Vector2(6, -8), renk, 2.0)
		if _hucum_hazirlik > 0.0:
			draw_circle(bas + Vector2(0, 4), 3.0, Color(1, 0.3, 0.2, 0.8))
