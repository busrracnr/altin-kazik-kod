class_name UstDusman
extends EnemyBase
## Kat 2, yer altı ve Kat 3 düşmanlarının ortak tabanı.
##
## Ağır saldırıların hepsi önceden yerde görünür: hazirla() bir uyarı dairesi açar, süre dolunca
## içindeki kama hasar verir ve _indi() çağrılır. Türeyen düşman _yapay() içinde karar verir.

## Ekranda okunacak kısa söz (oda yöneticisi mesaja çevirir).
signal soz(metin: String)

const EZIKLIK := 0.6

## Oda yöneticisi verir; test sahnelerinde null olabilir.
var yonetici: UstOdaYoneticisi
## Süren hazırlık: ad, kalan, toplam, yaricap, hasar, yer (null: kendi çevresi).
var _haz: Dictionary = {}


## PixelLab kareleri oyunda 1:1 çizilir.
func _gorunum(kareler: SpriteFrames, ad: String) -> void:
	gorunen_ad = ad
	hareket_kareleri = kareler
	gorsel_yukseklik = float(kareler.get_meta("boy_piksel")) / visual_scale_multiplier
	olum_suresi = 0.7


func _ai(delta: float) -> void:
	if not _haz.is_empty():
		velocity = Vector2.ZERO
		_hazirligi_isle(delta)
		return
	var kam := hedef_oyuncu()
	if kam == null:
		velocity = Vector2.ZERO
		return
	_yapay(kam, delta)


func _yapay(kam: Node2D, _delta: float) -> void:
	yaklas(kam, temas_mesafesi)
	temas_saldirisi(kam, base_damage)


func yaklas(hedef: Node2D, mesafe: float, carpan := 1.0) -> void:
	velocity = global_position.direction_to(hedef.global_position) * hiz * carpan if uzaklik(hedef) > mesafe else Vector2.ZERO


func uzaklik(n: Node2D) -> float:
	return global_position.distance_to(n.global_position)


## Hedef düz çizgide görünüyor mu (arada istinat duvarı yok mu)?
func gorur_mu(n: Node2D) -> bool:
	return alan == null or not alan is UstAlan or (alan as UstAlan).gorus_acik(global_position, n.global_position)


func hazirlaniyor_mu() -> bool:
	return not _haz.is_empty()


func hazirla(ad: String, sure: float, yaricap: float, hasar: float, yer: Variant = null, durum := "attack") -> void:
	_haz = {"ad": ad, "kalan": sure, "toplam": sure, "yaricap": yaricap, "hasar": hasar, "yer": yer}
	hirla()
	var kam := hedef_oyuncu()
	if animator != null:
		if kam != null:
			animator.yone_bak(kam.global_position - global_position)
		animasyon_tut(durum, 0.55)
	queue_redraw()


func _hazirligi_isle(delta: float) -> void:
	_haz["kalan"] -= delta
	queue_redraw()
	if _haz["kalan"] > 0.0:
		return
	var h := _haz
	_haz = {}
	animasyon_birak()
	_saldiri_kalan = saldiri_bekleme
	var merkez: Vector2 = global_position if h["yer"] == null else h["yer"]
	var kam := hedef_oyuncu()
	if kam != null and h["hasar"] > 0.0 and icinde(kam.global_position, merkez, h["yaricap"]):
		hasar_ver(kam, h["hasar"])
		_vurdu(h["ad"], kam)
	if azami_can >= DEV_CANI:
		Ses.cal("yere_vurus")
	_indi(h["ad"], merkez)


## Yarım kalan hazırlığı bozar (ör. büyücüye vurulunca).
func hazirligi_boz() -> void:
	if _haz.is_empty():
		return
	_haz = {}
	animasyon_birak()
	_saldiri_kalan = saldiri_bekleme
	queue_redraw()


static func icinde(p: Vector2, merkez: Vector2, yaricap: float) -> bool:
	var f := p - merkez
	return Vector2(f.x, f.y / EZIKLIK).length() <= yaricap


## Hazırlanan saldırı kama değdi.
func _vurdu(_ad: String, _kam: Node2D) -> void:
	pass


## Hazırlanan saldırı indi (değse de değmese de).
func _indi(_ad: String, _merkez: Vector2) -> void:
	pass


func _oldugunde() -> void:
	_haz = {}
	queue_redraw()
	super._oldugunde()


func _draw() -> void:
	if _haz.is_empty():
		return
	var p := 1.0 - clampf(_haz["kalan"] / _haz["toplam"], 0.0, 1.0)
	var renk := Color(0.95, 0.2, 0.2) if _haz["hasar"] > 0.0 else Color(0.5, 0.95, 0.6)
	var m := Vector2.ZERO if _haz["yer"] == null else to_local(_haz["yer"])
	draw_set_transform(m, 0.0, Vector2(1.0, EZIKLIK))
	draw_circle(Vector2.ZERO, _haz["yaricap"] * p, Color(renk, 0.24))
	draw_arc(Vector2.ZERO, _haz["yaricap"], 0.0, TAU, 40, Color(renk, 0.45 + 0.5 * p), 2.0)
	draw_set_transform(Vector2.ZERO)
