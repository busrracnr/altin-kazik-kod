class_name SayfaEfekti
extends AnimatedSprite2D
## Sayfa tabanlı VFX (assets/efektler/<ad>.tres, tek animasyon "oyna").
## scripts/araclar/kam_kareleri_uret.gd üretir; meta: kare, ust_piksel, alt_piksel, orta_x,
## odak_alt, odak_x, odak_boy.
## Hiza.MERKEZ: birleşik görünen alanın ortası konuma gelir; yukseklik = birleşik alanın boyu.
## Hiza.AYAK: en dolu karenin alt-ortası konuma gelir; yukseklik = o karenin boyu
##   (ör. ölüm efektinde siluetin boyu = kamın boyu).
##
## - tek_sefer(): bir kez oynar, bitince kendini siler (güvenlik zamanlayıcısıyla).
## - dongu(): bitir() çağrılana ya da omur dolana dek döner; sonra söner ve silinir.
## Ebeveyn ölçeklenmişse (kam sahneleri 0.3 / 0.5) efekt dünya ölçeğinde kalır.
## Ebeveynin çocuğu olduğu için sahne değişince ebeveynle birlikte gider; asılı kalmaz.

enum Hiza { MERKEZ, AYAK }

const VURUS := "res://assets/efektler/vurus_efekt.tres"
const YANMA := "res://assets/efektler/burning.tres"
const OLUM := "res://assets/efektler/olum_efekt.tres"
const GUCLENME := "res://assets/efektler/guclenme_efekt.tres"

var _hedef_yukseklik := 32.0
var _hiza := Hiza.MERKEZ
var _sonuyor := false


static func kareler(yol: String) -> SpriteFrames:
	# load() kaynağı zaten önbellekte tutar; ayrıca statik önbellek gerekmez.
	var k: SpriteFrames = null
	if ResourceLoader.exists(yol):
		k = load(yol) as SpriteFrames
	if k == null:
		push_warning("Efekt kareleri bulunamadı: " + yol)
	return k


## Bir kez oynar. konum: ebeveynin yerel koordinatında. yukseklik: görünen alanın boyu (px).
static func tek_sefer(ebeveyn: Node, yol: String, konum: Vector2, yukseklik: float,
		hiza := Hiza.MERKEZ, toplamali := true, z := 60) -> SayfaEfekti:
	var e := _olustur(yol, yukseklik, hiza, toplamali, z)
	if e == null or ebeveyn == null:
		return null
	e.position = konum
	ebeveyn.add_child(e)
	e.animation_finished.connect(e.queue_free)
	e._guvence(e._sure() + 0.5)
	e.play("oyna")
	return e


## Döngülü efekt. omur > 0 ise o kadar saniye sonra kendiliğinden söner.
static func dongu(ebeveyn: Node, yol: String, konum: Vector2, yukseklik: float,
		hiza := Hiza.MERKEZ, toplamali := true, z := 1, omur := 0.0) -> SayfaEfekti:
	var e := _olustur(yol, yukseklik, hiza, toplamali, z)
	if e == null or ebeveyn == null:
		return null
	e.position = konum
	ebeveyn.add_child(e)
	e.play("oyna")
	if omur > 0.0:
		ebeveyn.get_tree().create_timer(omur).timeout.connect(e.bitir)
	return e


static func _olustur(yol: String, yukseklik: float, hiza: Hiza, toplamali: bool, z: int) -> SayfaEfekti:
	var k := kareler(yol)
	if k == null or not k.has_animation("oyna") or k.get_frame_count("oyna") == 0:
		return null
	var e := SayfaEfekti.new()
	e.name = yol.get_file().get_basename().to_pascal_case()
	e.sprite_frames = k
	e._hedef_yukseklik = yukseklik
	e._hiza = hiza
	e.z_index = z
	e.centered = true
	# Yüksek çözünürlüklü ışık efektleri çok küçültülerek çizilir: doğrusal süzgeç kırpışmayı
	# önler (karakter sprite'ları nearest kalır).
	e.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	if toplamali:
		var m := CanvasItemMaterial.new()
		m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		e.material = m
	var kare: Vector2 = k.get_meta("kare", Vector2(64, 64))
	var ust: float = float(k.get_meta("ust_piksel", 0))
	var alt: float = float(k.get_meta("alt_piksel", kare.y))
	var orta_x: float = float(k.get_meta("orta_x", kare.x * 0.5))
	if hiza == Hiza.AYAK and k.has_meta("odak_alt"):
		var odak_x := float(k.get_meta("odak_x"))
		var odak_alt := float(k.get_meta("odak_alt"))
		e.offset = Vector2(-(odak_x - kare.x * 0.5), -(odak_alt - kare.y * 0.5))
		e.set_meta("gorunen_boy", maxf(float(k.get_meta("odak_boy")), 1.0))
	else:
		var hedef_y := alt if hiza == Hiza.AYAK else (ust + alt) * 0.5
		e.offset = Vector2(-(orta_x - kare.x * 0.5), -(hedef_y - kare.y * 0.5))
		e.set_meta("gorunen_boy", maxf(alt - ust, 1.0))
	return e


func _ready() -> void:
	var ust := get_parent() as Node2D
	var ust_olcek := ust.global_scale.abs() if ust != null else Vector2.ONE
	var o := _hedef_yukseklik / float(get_meta("gorunen_boy", 1.0))
	scale = Vector2(o / maxf(ust_olcek.x, 0.01), o / maxf(ust_olcek.y, 0.01))


## Döngüyü kısa bir sönmeyle bitirir.
func bitir() -> void:
	if _sonuyor or not is_inside_tree():
		return
	_sonuyor = true
	var t := create_tween()
	t.tween_property(self, "modulate:a", 0.0, 0.2)
	t.tween_callback(queue_free)


func sonuyor_mu() -> bool:
	return _sonuyor


func _sure() -> float:
	return sprite_frames.get_frame_count("oyna") / maxf(sprite_frames.get_animation_speed("oyna"), 0.1)


func _guvence(sure: float) -> void:
	var t := Timer.new()
	t.one_shot = true
	t.wait_time = sure
	t.autostart = true
	t.timeout.connect(queue_free)
	add_child(t)
