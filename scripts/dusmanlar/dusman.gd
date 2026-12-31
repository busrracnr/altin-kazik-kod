class_name Dusman
extends CharacterBody2D
## Bütün düşmanların türediği temel sınıf (SCRUM-25).
##
## Can, hasar alma, geri itilme, kısa dokunulmazlık, ölüm ve Kut düşürme burada.
## Yeni bir düşman yazarken bu sınıftan türet, kendi hareketini [method _davran] içinde yap:
##
##     extends Dusman
##     func _davran(delta: float) -> void:
##         velocity = yon * hiz
##
## Hasar sözleşmesi (SCRUM-23): oyuncu da düşman da hasarı
## [code]hasar_al(miktar: int, kaynak_konumu: Vector2)[/code] ile alır.
## Silah bonusu çağıran tarafta hesaplanır: [method silah_carpani] ile çarp, sonra hasar_al'ı çağır.

## Tasarım dokümanı, Bölüm 6: her silah bir düşman türüne +%50 etkili.
enum Tur { CANAVAR, UCAN, RUH }
## ATES / SUT / ARDIC sona eklendi (Kat 1 düşmanları için); ilk üç değer değişmedi.
enum Malzeme { DEMIR, BAKIR, GUMUS, ATES, SUT, ARDIC }

const ETKILI_CARPAN := 1.5
const KUT_SAHNESI := preload("res://scenes/toplanabilir/kut.tscn")

signal hasar_aldi(miktar: int, kalan_can: int)
signal oldu(dusman: Dusman)

@export var tur: Tur = Tur.CANAVAR
@export var azami_can: int = 10
## Oyuncuya değince verdiği hasar. 0 ise temas hasarı yok.
@export var temas_hasari: int = 1
## Öldüğünde düşürdüğü toplam Kut. Birkaç parçaya bölünerek saçılır.
@export var kut_miktari: int = 3
## Geri itilmenin başlangıç hızı (piksel/sn). Ağır düşmanlarda düşük tut.
@export var geri_itilme_gucu: float = 160.0
## Geri itilmenin ne kadar çabuk söneceği (piksel/sn²).
@export var geri_itilme_sonumu: float = 900.0
## Darbe sonrası yeni hasar almadığı süre (sn). Çok vuruşlu silahların aynı anda çoklamasını önler.
@export var dokunulmazlik_suresi: float = 0.15

var can: int
var olu := false
var _geri_itilme := Vector2.ZERO
var _dokunulmaz_kalan := 0.0
## İsabet anındaki kısa donma (sn).
var _donma := 0.0


func _ready() -> void:
	# Kuşbakışı oyunda zemin yoktur: değdiği gövde "hareketli zemin" sayılıp onu sürüklemesin.
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	wall_min_slide_angle = 0.0
	can = azami_can
	add_to_group("dusmanlar")


func _physics_process(delta: float) -> void:
	if olu:
		return
	_dokunulmaz_kalan = maxf(_dokunulmaz_kalan - delta, 0.0)
	if _donma > 0.0:
		_donma -= delta
		return
	_davran(delta)
	velocity += _geri_itilme
	move_and_slide()
	velocity -= _geri_itilme
	_geri_itilme = _geri_itilme.move_toward(Vector2.ZERO, geri_itilme_sonumu * delta)


## Türeyen düşmanın hareket ve saldırı mantığı. [member velocity]'yi burada ayarla;
## geri itilme ve move_and_slide temel sınıfta eklenir.
func _davran(_delta: float) -> void:
	pass


## Ortak hasar fonksiyonu. Geri itilme yönü kaynak_konumu'ndan bu düşmana doğrudur.
func hasar_al(miktar: int, kaynak_konumu: Vector2) -> void:
	if olu or miktar <= 0 or _dokunulmaz_kalan > 0.0:
		return
	can = maxi(can - miktar, 0)
	_dokunulmaz_kalan = dokunulmazlik_suresi
	var yon := kaynak_konumu.direction_to(global_position)
	if yon == Vector2.ZERO:
		yon = Vector2.RIGHT
	_geri_itilme = yon * geri_itilme_gucu
	hasar_aldi.emit(miktar, can)
	_hasar_alindiginda(miktar, kaynak_konumu)
	if can == 0:
		_ol()


## Kargı değdiği an: kısa donma, bitirişte daha uzağa savrulma. EnemyBase görseli de ezer.
func darbe_hissi(_yon: Vector2, agir: bool) -> void:
	_donma = 0.1 if agir else 0.05
	if agir:
		_geri_itilme *= 1.6


## Bu düşmana karşı verilen silah malzemesinin çarpanı: etkiliyse 1.5, değilse 1.0.
func silah_carpani(malzeme: Malzeme) -> float:
	return ETKILI_CARPAN if Dusman.etkili_malzeme(tur) == malzeme else 1.0


## Demir canavarlara, bakır uçanlara, gümüş ruhlara etkili.
static func etkili_malzeme(t: Tur) -> Malzeme:
	match t:
		Tur.UCAN:
			return Malzeme.BAKIR
		Tur.RUH:
			return Malzeme.GUMUS
		_:
			return Malzeme.DEMIR


func can_orani() -> float:
	return float(can) / float(azami_can) if azami_can > 0 else 0.0


## Türeyen sınıflar hasar tepkisi (renk yanıp sönmesi, ses, faz değişimi) için ezebilir.
func _hasar_alindiginda(_miktar: int, _kaynak_konumu: Vector2) -> void:
	_yanip_son()


## Türeyen sınıflar ölüm animasyonu için ezebilir. Ezen sınıf işi bitince queue_free() çağırmalı.
func _oldugunde() -> void:
	queue_free()


## Azami canı bu kadar olan düşman bosstur: ölürken kükrer.
const DEV_CANI := 150


func _ol() -> void:
	olu = true
	velocity = Vector2.ZERO
	set_deferred("collision_layer", 0)
	set_deferred("collision_mask", 0)
	oldu.emit(self)
	Ses.cal("boss_olum" if azami_can >= DEV_CANI else "dusman_olum")
	_kut_dusur()
	_oldugunde()


func _kut_dusur() -> void:
	if kut_miktari <= 0:
		return
	var parent := get_parent()
	if parent == null:
		return
	# En çok 8 parçaya böl: çok Kut düşen bosslarda yerde yüzlerce parça olmasın.
	var parca_sayisi := clampi(kut_miktari, 1, 8)
	var kalan := kut_miktari
	for i in parca_sayisi:
		var deger := kalan / (parca_sayisi - i)
		kalan -= deger
		var kut: Kut = KUT_SAHNESI.instantiate()
		kut.miktar = deger
		kut.position = position
		kut.sacilma_hizi = Vector2.RIGHT.rotated(randf() * TAU) * randf_range(40.0, 90.0)
		parent.add_child.call_deferred(kut)


func _yanip_son() -> void:
	modulate = Color(3, 3, 3)
	var tw := create_tween()
	tw.tween_property(self, "modulate", Color.WHITE, 0.12)
