class_name ArenaAlani
extends RefCounted
## Odanın yürünebilir alanı: sınır çokgeni − sabit engel tabanları (sunak, sütun, kaya) + bu
## odanın daire engelleri (ağaçlar). Duvara ve tabanlara uzaklık bir ızgaraya bir kez işlenir; düşmanlar her karede ucuza sorar.
## Fizik sorgusu ve rastgelelik yoktur: aynı girdi hep aynı yönü verir.

const HUCRE := 12.0
const SAPMALAR := [0.0, 0.45, 0.9, 1.35, 1.8, 2.3]

var sinir := PackedVector2Array()
## Sabit engellerin dünya koordinatındaki taban çokgenleri.
var tabanlar: Array[PackedVector2Array] = []
## Vector3(x, y, yarıçap)
var engeller: Array[Vector3] = []
var _en := 0
var _boy := 0
var _uzaklik := PackedFloat32Array()


func _init(cokgen: PackedVector2Array, tabanlar_: Array[PackedVector2Array] = []) -> void:
	sinir = cokgen
	tabanlar = tabanlar_
	var son := Vector2.ZERO
	for p in sinir:
		son = son.max(p)
	_en = int(son.x / HUCRE) + 3
	_boy = int(son.y / HUCRE) + 3
	_uzaklik.resize(_en * _boy)
	for y in _boy:
		for x in _en:
			_uzaklik[y * _en + x] = kesin_bosluk(Vector2(x, y) * HUCRE)


## Izgarasız, tam uzaklık (duvar + tabanlar; ağaçlar hariç).
func kesin_bosluk(p: Vector2) -> float:
	var b := _kenara(p, sinir)
	for t in tabanlar:
		b = minf(b, -_kenara(p, t))
	return b


## Çokgenin kenarına uzaklık; içerideyse artı, dışarıdaysa eksi.
static func _kenara(p: Vector2, cokgen: PackedVector2Array) -> float:
	var kisa := INF
	for i in cokgen.size():
		kisa = minf(kisa, Geometry2D.get_closest_point_to_segment(p, cokgen[i], cokgen[(i + 1) % cokgen.size()]).distance_squared_to(p))
	return sqrt(kisa) * (1.0 if Geometry2D.is_point_in_polygon(p, cokgen) else -1.0)


## En yakın duvara ya da engele kalan boşluk (piksel). Duvarın dışında / engelin içinde eksi.
func bosluk(p: Vector2) -> float:
	var g := (p / HUCRE).clamp(Vector2.ZERO, Vector2(_en - 1.001, _boy - 1.001))
	var x := int(g.x)
	var y := int(g.y)
	var i := y * _en + x
	var b := lerpf(lerpf(_uzaklik[i], _uzaklik[i + 1], g.x - x), lerpf(_uzaklik[i + _en], _uzaklik[i + _en + 1], g.x - x), g.y - y)
	for e in engeller:
		b = minf(b, p.distance_to(Vector2(e.x, e.y)) - e.z)
	return b


## p'den yon (birim) doğrultusunda mesafe kadar gidilebilir mi? Zaten sıkışmışsa (köşe),
## boşluğu artıran yön de açık sayılır.
func acik_mi(p: Vector2, yon: Vector2, mesafe: float, yaricap: float) -> bool:
	var simdi := bosluk(p)
	for k in [0.35, 0.7, 1.0]:
		var b := bosluk(p + yon * mesafe * k)
		if b < yaricap and b <= simdi + 0.5:
			return false
	return true


## İstenen yöne en yakın açık yön. taraf (±1): önce hangi yandan dolanılacağı; dönen
## dizinin ikincisi bir sonraki kare için hatırlanmalı ki düşman iki yan arasında titremesin.
func yonlendir(p: Vector2, yon: Vector2, yaricap: float, taraf: int, mesafe := 24.0) -> Array:
	for s in SAPMALAR:
		for t in ([taraf] if s == 0.0 else [taraf, -taraf]):
			var aday := yon.rotated(s * t)
			if acik_mi(p, aday, mesafe, yaricap):
				return [aday, t]
	return [yon, taraf]


## Hedefe giderken izlenecek yön; istenen yön hedefe doğru değilse aynen döner. Kat 1 tek yükseklik
## olduğu için düz gidilir; çok yükseklikli haritalar (UstAlan) merdivenlerden dolaşır.
func yol_yonu(_p: Vector2, istenen: Vector2, _hedef: Vector2) -> Vector2:
	return istenen


## p'yi alanın içine çeker (en az yaricap boşluk kalana dek duvardan uzaklaştırır).
func icine_al(p: Vector2, yaricap: float) -> Vector2:
	for i in 24:
		var b := bosluk(p)
		if b >= yaricap:
			return p
		var egim := Vector2(bosluk(p + Vector2(4, 0)) - bosluk(p - Vector2(4, 0)), bosluk(p + Vector2(0, 4)) - bosluk(p - Vector2(0, 4)))
		if egim.is_zero_approx():
			egim = p.direction_to(Vector2(_en, _boy) * HUCRE * 0.5)
		p += egim.normalized() * clampf(yaricap - b, 2.0, 24.0)
	return p
