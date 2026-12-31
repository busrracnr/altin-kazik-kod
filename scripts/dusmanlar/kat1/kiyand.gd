class_name Kiyand
extends EnemyBase
## Engel 1 bossu: Kıyand (Tek Boynuzlu Canavar). Lore: Oğuz'un gergedan avı.
##
## Durum makinesi (enum FSM):
##   YEM      (Faz 1) Ağaca bağlı Ak Geyik'e saldırır. Kam geyiği koruyabilir ya da
##            Kıyand'ı geyik yerken ARKADAN vurabilir (×1.5 fırsat hasarı).
##   YAKLAS   Kama doğru yürür, sonra hücuma hazırlanır.
##   HAZIRLIK Yönünü kama kilitler (uyarı çizgisi), kısa bekler.
##   HUCUM    (Faz 2) Kilitli yönde dümdüz koşar. Yolda kamı ezerse büyük hasar; kam tam o
##            anda kargısını savuruyorsa KARŞILAR ve hasar almaz. Hız alıp ağaca çarparsa
##            boynuzu SAPLANIR; duvara çarparsa ya da hız almadan ağaca değerse sendeler.
##   SAPLANDI Büyük hasar penceresi: hareketsiz, aldığı hasar ×2 (karşılandıysa daha uzun).
##   TOPARLAN Kısa sendeleme, sonra yeniden YAKLAS.
## Faz 1 → 2: geyik ölünce, kam faz1_darbe_siniri kez vurunca ya da can %70'in altına inince.
## Öfke (Faz 2 sürerken): can %40'ın altında hazırlık kısalır, hücum hızlanır, art arda iki hücum.
## Zayıflık: demir (Oğuz'un Kargısı) ×1.5 (Dusman.etkili_malzeme, CANAVAR → DEMIR).

signal faz_degisti(faz: int)
signal boynuz_saplandi
signal hucum_karsilandi
signal ofkelendi
signal yenildi(kiyand: Kiyand)

const DOKU := preload("res://assets/sprites/kat1/kiyand.png")
const KARELER := preload("res://assets/sprites/kat1/animasyon/kiyand.tres")
const YENI_KARELER := preload("res://assets/sprites/kat1/yeni/kiyand_yeni.tres")

## Deneme (SCRUM-32): PixelLab ile çizilen Kıyand. false: eski görsel.
## Yeni karelerde hücumun (run) ve saplanmanın (stuck) kendi animasyonu var.
static var yeni_cizim := true

enum Durum { YEM, YAKLAS, HAZIRLIK, HUCUM, SAPLANDI, TOPARLAN }

@export var hucum_hizi := 250.0
@export var hucum_hasari := 3.0
@export var hucum_azami_suresi := 1.6
@export var saplanma_suresi := 3.0
@export var saplanma_hasar_carpani := 2.0
@export var arkadan_vurma_carpani := 1.5
@export var yem_isirma_hasari := 2
@export var faz1_darbe_siniri := 4
## Ağaca bundan kısa koşuyla değerse saplanmaz (ağacın öbür yanında bekleyip kolayca
## saplatmak olmasın).
@export var saplanma_min_kosu := 50.0
## Hazırlıkta kam bu kadar yakındaysa geri geri gidip hız payı alır (dibindeki kamı da
## ağaca saplanacak hızla ezebilsin; oyuncuya da hücumu haber verir).
@export var gerileme_mesafesi := 120.0
@export var gerileme_hizi := 95.0
@export var karsilama_ek_suresi := 1.0
@export var ofke_esigi := 0.4
@export var ofke_hiz_carpani := 1.25
## Faz 1'de geyiğe yürürken hız çarpanı (oyuncu beklemesin).
@export var yem_hiz_carpani := 1.6

## Oda yöneticisi bağlar.
var agac: Node2D
var agac_yaricapi := 10.0
var geyik: Node2D

var faz := 1
var ofkeli := false
var durum := Durum.YEM
var _durum_kalan := 0.0
var _hucum_yonu := Vector2.ZERO
var _hucumda_vurdu := false
var _hucum_basi := Vector2.ZERO
var _karsilandi := false
var _faz1_darbe := 0
var _kalan_ardisik_hucum := 0


func _init() -> void:
	gorunen_ad = "Kıyand"
	tur = Tur.CANAVAR
	doku = DOKU
	hareket_kareleri = KARELER
	gorsel_yukseklik = 74.0  # sayfadaki boy 37 px → tam 2× (pikseller eşit kalır)
	azami_can = 170  # oda yöneticisi boss_cani ile ezer
	base_damage = 1.5
	kut_miktari = 25
	hiz = 42.0
	kosu_tozu = 1.4
	saldiri_bekleme = 1.2
	carpisma_yaricapi = 16.0
	visual_scale_multiplier = 1.0  # zaten 2×; arena ve saplanma ölçüleri buna göre
	engel_dolas = false  # ağacı kendi dolanır, hücumu dümdüzdür
	geri_itilme_gucu = 25.0
	dokunulmazlik_suresi = 0.1
	if yeni_cizim:
		hareket_kareleri = YENI_KARELER
		# Oyunda 1:1 çizilsin: görünen boy = kaynak boyu.
		gorsel_yukseklik = float(YENI_KARELER.get_meta("boy_piksel")) / visual_scale_multiplier
		olum_beklemesi = 1.1  # yere yığılsın, biraz yatsın, sonra solsun
		olum_suresi = 0.8


func _ready() -> void:
	super._ready()
	if geyik == null or not is_instance_valid(geyik):
		_faza_gec(2)


# ---------------------------------------------------------------- FSM

func _ai(delta: float) -> void:
	var kam := hedef_oyuncu()
	_durum_kalan -= delta
	match durum:
		Durum.YEM:
			_yem(delta)
		Durum.YAKLAS:
			if kam == null:
				velocity = Vector2.ZERO
				return
			velocity = _agaci_dolas(kam.global_position) * hiz
			temas_saldirisi(kam, base_damage, carpisma_yaricapi + 8.0)
			if _durum_kalan <= 0.0:
				_durum_degistir(Durum.HAZIRLIK)
		Durum.HAZIRLIK:
			velocity = Vector2.ZERO
			if kam != null and _durum_kalan > 0.25:
				_hucum_yonu = global_position.direction_to(kam.global_position)
				if global_position.distance_to(kam.global_position) < gerileme_mesafesi:
					velocity = -_hucum_yonu * gerileme_hizi
			if _durum_kalan <= 0.0:
				_durum_degistir(Durum.HUCUM)
		Durum.HUCUM:
			_hucum(kam)
		Durum.SAPLANDI:
			velocity = Vector2.ZERO
			if _durum_kalan <= 0.0:
				_durum_degistir(Durum.TOPARLAN)
		Durum.TOPARLAN:
			velocity = Vector2.ZERO
			if _durum_kalan <= 0.0:
				if _kalan_ardisik_hucum > 0:
					_kalan_ardisik_hucum -= 1
					_durum_degistir(Durum.HAZIRLIK)
				else:
					_durum_degistir(Durum.YAKLAS)
	queue_redraw()


func _durum_degistir(yeni: Durum) -> void:
	# Hücum kamın içinden geçer (ezer ama takılmaz): kam ağacın önünde durursa
	# Kıyand onu aşıp boynuzunu ağaca saplar.
	if durum == Durum.HUCUM and yeni != Durum.HUCUM:
		_kam_carpismasi(true)
	elif yeni == Durum.HUCUM:
		_kam_carpismasi(false)
	durum = yeni
	# Önceki durumun tuttuğu animasyon (hazırlık / saplanma) bırakılır.
	animasyon_birak()
	match yeni:
		Durum.YAKLAS:
			_durum_kalan = 0.8 if ofkeli else 1.4
			if ofkeli:
				_kalan_ardisik_hucum = 1
		Durum.HAZIRLIK:
			_durum_kalan = 0.65 if ofkeli else 0.95
			animasyon_tut("special", 0.6)
		Durum.HUCUM:
			_durum_kalan = hucum_azami_suresi
			_hucumda_vurdu = false
			_karsilandi = false
			_hucum_basi = global_position
			if hareket_kareleri == YENI_KARELER:
				animasyon_tut("run")
		Durum.SAPLANDI:
			_durum_kalan = saplanma_suresi + (karsilama_ek_suresi if _karsilandi else 0.0)
			boynuz_saplandi.emit()
			animasyon_tut("stuck" if hareket_kareleri == YENI_KARELER else "hurt")
		Durum.TOPARLAN:
			_durum_kalan = 0.4 if ofkeli else 0.7
			animasyon_oyna("hurt", _durum_kalan)


func _kam_carpismasi(acik: bool) -> void:
	for o in get_tree().get_nodes_in_group("oyuncu"):
		if o is PhysicsBody2D:
			if acik:
				remove_collision_exception_with(o)
			else:
				add_collision_exception_with(o)


func _faza_gec(yeni_faz: int) -> void:
	if yeni_faz <= faz and durum != Durum.YEM:
		return
	faz = yeni_faz
	faz_degisti.emit(faz)
	if durum == Durum.YEM or durum == Durum.YAKLAS:
		_durum_degistir(Durum.YAKLAS)


func _ofkelen() -> void:
	ofkeli = true
	hucum_hizi *= ofke_hiz_carpani
	ofkelendi.emit()


## Kama yürürken arada ağaç varsa çevresinden dolanır (köklere takılıp kalmasın).
func _agaci_dolas(hedef: Vector2) -> Vector2:
	var yon := global_position.direction_to(hedef)
	if agac == null or not is_instance_valid(agac):
		return yon
	var m := agac.global_position
	var pay := agac_yaricapi + carpisma_yaricapi + 6.0
	var yakin := Geometry2D.get_closest_point_to_segment(m, global_position, hedef)
	if yakin.distance_to(m) >= pay or yakin.is_equal_approx(global_position):
		return yon
	var disari := m.direction_to(global_position)
	var teget := disari.orthogonal()
	if teget.dot(yon) < 0.0:
		teget = -teget
	return (teget + disari * (0.6 if global_position.distance_to(m) < pay else 0.0)).normalized()


func _yem(_delta: float) -> void:
	if geyik == null or not is_instance_valid(geyik) or ("olu" in geyik and geyik.olu):
		_faza_gec(2)
		return
	var d := global_position.distance_to(geyik.global_position)
	if d > carpisma_yaricapi + 14.0:
		velocity = global_position.direction_to(geyik.global_position) * hiz * yem_hiz_carpani
	else:
		velocity = Vector2.ZERO
		_yuz_sag = geyik.global_position.x > global_position.x
		_yonu_zorla()
		if _saldiri_kalan <= 0.0:
			_saldiri_kalan = 1.2
			animasyon_oyna("attack")
			if geyik.has_method("yaralan"):
				geyik.yaralan(yem_isirma_hasari)


func _hucum(kam: Node2D) -> void:
	velocity = _hucum_yonu * hucum_hizi
	if kam != null and not _hucumda_vurdu and global_position.distance_to(kam.global_position) <= carpisma_yaricapi + 10.0:
		_hucumda_vurdu = true
		if kam.has_method("kargi_savruluyor_mu") and kam.kargi_savruluyor_mu():
			_karsilandi = true
			hucum_karsilandi.emit()
		else:
			hasar_ver(kam, hucum_hasari)
	# Boynuz ağaca saplandı mı?
	if agac != null and is_instance_valid(agac) and global_position.distance_to(agac.global_position) <= agac_yaricapi + carpisma_yaricapi + 5.0 \
			and _hucum_yonu.dot(global_position.direction_to(agac.global_position)) > 0.35:
		velocity = Vector2.ZERO
		_durum_degistir(Durum.SAPLANDI if _hucum_basi.distance_to(global_position) >= saplanma_min_kosu else Durum.TOPARLAN)
		return
	# Duvara çarptı mı? (move_and_slide bir önceki karede çarpıştıysa)
	for i in get_slide_collision_count():
		var c := get_slide_collision(i)
		var diger := c.get_collider()
		if diger != null and not (diger is Node and (diger as Node).is_in_group("oyuncu")):
			_durum_degistir(Durum.TOPARLAN)
			return
	if _durum_kalan <= 0.0:
		_durum_degistir(Durum.TOPARLAN)


# ---------------------------------------------------------------- hasar

func silah_carpani(malzeme: Malzeme) -> float:
	var c := super.silah_carpani(malzeme)
	if durum == Durum.SAPLANDI:
		c *= saplanma_hasar_carpani
	return c


func hasar_al(miktar: int, kaynak_konumu: Vector2) -> void:
	var m := miktar
	if durum == Durum.YEM:
		# Geyik yerken arkadan vurmak: kaynak, baktığı yönün tersinde mi?
		var kaynaga := global_position.direction_to(kaynak_konumu)
		if kaynaga.dot(bakis_yonu()) < 0.0:
			m = roundi(miktar * arkadan_vurma_carpani)
	var onceki := can
	super.hasar_al(m, kaynak_konumu)
	if can == onceki or olu:
		return
	if durum == Durum.YEM:
		_faz1_darbe += 1
		if _faz1_darbe >= faz1_darbe_siniri or can_orani() <= 0.7:
			_faza_gec(2)
	if faz == 2 and not ofkeli and can_orani() <= ofke_esigi:
		_ofkelen()


func _oldugunde() -> void:
	queue_redraw()  # uyarı çizgisi ve yıldızlar kalmasın
	yenildi.emit(self)
	super._oldugunde()


func _yonu_zorla() -> void:
	if animator != null:
		animator.yone_bak(Vector2.RIGHT if _yuz_sag else Vector2.LEFT)
	elif gorsel is Sprite2D:
		(gorsel as Sprite2D).flip_h = not _yuz_sag


## Dururken: Faz 1'de geyiğe, hücum hazırlığında kilitli yöne, saplanınca ağaca bakar.
func _animasyon_bakisi() -> Vector2:
	if durum == Durum.YEM and geyik != null and is_instance_valid(geyik):
		return geyik.global_position - global_position
	if durum == Durum.HAZIRLIK and _hucum_yonu != Vector2.ZERO:
		return _hucum_yonu
	if durum == Durum.SAPLANDI and agac != null and is_instance_valid(agac):
		return agac.global_position - global_position
	return super._animasyon_bakisi()


func durum_adi() -> String:
	return Durum.keys()[durum]


func _draw() -> void:
	if olu:
		return
	match durum:
		Durum.HAZIRLIK:
			# Hücum uyarısı: kilitli yönde kırmızı çizgi.
			draw_line(Vector2(0, -8), Vector2(0, -8) + _hucum_yonu * 220.0, Color(1.0, 0.2, 0.15, 0.55), 3.0)
		Durum.SAPLANDI:
			var a := Time.get_ticks_msec() / 150.0
			for i in 3:
				var p := Vector2(0, -gorunen_boy() - 6.0) + Vector2.RIGHT.rotated(a + i * TAU / 3.0) * 12.0
				draw_circle(p, 2.5, Color(1.0, 0.9, 0.3))
