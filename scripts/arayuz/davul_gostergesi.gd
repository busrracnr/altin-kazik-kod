class_name DavulGostergesi
extends Control
## Alt orta: kamın davulu. Derisi Ak–Kara terazisine göre ağarır (+100) ya da kararır (−100),
## −40 ve altında çatlar (Aşağı Yol'un habercisi).
## Değer yazıyla gösterilmez; kam ruhunun nereye kaydığını yalnızca deriden sezer. Çevresindeki halka silahın hazırlığıdır.

const YARICAP := 20.0
const HALKA := 25.0
const KARA := Color(0.09, 0.07, 0.09)
const ORTA := Color(0.68, 0.51, 0.33)
const AK := Color(0.98, 0.96, 0.89)
const CATLAK_ESIGI := -40

var kam: KamOyuncu
var deger := 0.0
var _hedef := 0
var _hazirlik := 1.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(110, 68)
	size = custom_minimum_size


func terazi_ayarla(yeni: int) -> void:
	_hedef = yeni
	queue_redraw()


func deri_rengi() -> Color:
	# Küçük kaymalar da sezilsin diye eğri dik başlar.
	var t := signf(deger) * pow(clampf(absf(deger) / 100.0, 0.0, 1.0), 0.7)
	return ORTA.lerp(AK, t) if t >= 0.0 else ORTA.lerp(KARA, -t)


func _process(delta: float) -> void:
	var eski := deger
	deger = move_toward(deger, float(_hedef), 60.0 * delta)
	var h := kam.silah_hazirligi() if kam != null and is_instance_valid(kam) else 1.0
	if eski != deger or h != _hazirlik:
		_hazirlik = h
		queue_redraw()


func _draw() -> void:
	var m := Vector2(size.x * 0.5, 28)
	draw_circle(m, HALKA + 2.0, Color(0.04, 0.04, 0.06, 0.7))
	draw_arc(m, HALKA, 0.0, TAU, 40, Color(0.25, 0.24, 0.28), 2.0)
	var dolu := _hazirlik >= 1.0
	draw_arc(m, HALKA, -PI * 0.5, -PI * 0.5 + TAU * _hazirlik, 40, Color(1.0, 0.84, 0.4) if dolu else Color(0.45, 0.8, 0.95), 2.0)
	draw_circle(m, YARICAP + 2.0, Color(0.32, 0.18, 0.1))
	var deri := deri_rengi()
	draw_circle(m, YARICAP, deri)
	# Davul resmi: göğü yerden ayıran çizgi, güneş, ay ve dünya ağacı.
	var boya := Color(0.6, 0.14, 0.1) if deger > -50.0 else Color(0.72, 0.22, 0.18)
	draw_line(m + Vector2(-19, -4), m + Vector2(19, -4), boya, 1.0)
	draw_line(m + Vector2(0, 14), m + Vector2(0, -10), boya, 1.0)
	for i in 3:
		var y := 9.0 - i * 5.0
		draw_line(m + Vector2(0, y), m + Vector2(-6, y - 4), boya, 1.0)
		draw_line(m + Vector2(0, y), m + Vector2(6, y - 4), boya, 1.0)
	draw_circle(m + Vector2(-9, -10), 3.0, boya)
	draw_circle(m + Vector2(9, -10), 3.0, boya)
	draw_circle(m + Vector2(10.5, -11), 2.4, deri)
	if deger <= CATLAK_ESIGI:
		var c := Color(0.85, 0.12, 0.1)
		draw_polyline(PackedVector2Array([m + Vector2(-17, 5), m + Vector2(-9, 2), m + Vector2(-6, 8), m + Vector2(1, 4)]), c, 1.0)
		draw_polyline(PackedVector2Array([m + Vector2(16, 6), m + Vector2(10, 9), m + Vector2(8, 15)]), c, 1.0)
