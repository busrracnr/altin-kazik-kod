class_name GokSeridi
extends Control
## Üst orta şerit: yılın hayvanı, bu run'da tam güçte olan takımyıldız ve ay evresi.
## Yunt (At) Yılı'nda altında at koşusu: at sağa vardığında süre biter, çubuk kızarır.

const HAYVAN_DOKU := preload("res://assets/arayuz/yil_hayvanlari.png")
const AY_DOKU := preload("res://ay_evre.png")
const HAYVAN_KARE := 72
## ay_evre.png (128x128, 2x2) içinde ayların merkezleri.
const AY_MERKEZLERI: Array[Vector2] = [Vector2(33, 38), Vector2(95, 38), Vector2(33, 93), Vector2(94, 93)]
const YOL := 150.0
const BOY := 28.0
const BOY_YARIS := 50.0

## Yıldız konumları 0–24 arası; çizgiler yıldız indeks çiftleri.
const TAKIMYILDIZLAR := {
	"Merküt": {"y": [Vector2(2, 7), Vector2(8, 10), Vector2(12, 5), Vector2(16, 10), Vector2(22, 7), Vector2(12, 19)],
		"c": [0, 1, 1, 2, 2, 3, 3, 4, 1, 5, 3, 5]},
	"Ülker": {"y": [Vector2(6, 8), Vector2(11, 5), Vector2(16, 8), Vector2(18, 14), Vector2(12, 12), Vector2(7, 15), Vector2(13, 19)],
		"c": [0, 1, 1, 2, 2, 3, 2, 4, 4, 5, 4, 6]},
	"Üç Maral": {"y": [Vector2(4, 18), Vector2(4, 9), Vector2(12, 15), Vector2(12, 5), Vector2(20, 18), Vector2(20, 9)],
		"c": [0, 1, 2, 3, 4, 5]},
}

var yil := -1
var ay := 0
var takimyildiz := ""
## Kaç gök işareti açıldı: 0 yalnız yıl, 1 ay da, 2 takımyıldız da. Kapalı olan "?" görünür.
var acilan := 2
var _parlayan := -1
var _parla := 0.0
var _sure := 0.0
var _kalan := 0.0
var _yaris := false


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	custom_minimum_size = Vector2(YOL, BOY)
	size = custom_minimum_size


func yazgi_ayarla(yeni_yil: int, yeni_takimyildiz: String, yeni_ay: int, yeni_acilan := 2) -> void:
	acilan = yeni_acilan
	yil = yeni_yil
	takimyildiz = yeni_takimyildiz
	ay = yeni_ay
	queue_redraw()


## Sıradaki işaret göğe çıkar ve bir süre parlar.
func ac(kac: int) -> void:
	acilan = kac
	_parlayan = kac
	_parla = 3.0


func _process(delta: float) -> void:
	if _parla > 0.0:
		_parla = maxf(_parla - delta, 0.0)
		queue_redraw()


static func ay_karesi(i: int) -> SpriteFrames:
	var a := AtlasTexture.new()
	a.atlas = AY_DOKU
	a.region = ay_bolgesi(i)
	var k := SpriteFrames.new()
	k.add_frame("default", a)
	return k


## Yunt Yılı süresi. kalan <= 0: süre doldu.
func yaris_goster(kalan: float, sure: float) -> void:
	_yaris = true
	size.y = BOY_YARIS
	_kalan = kalan
	_sure = sure
	queue_redraw()


func yaris_gizle() -> void:
	if _yaris:
		_yaris = false
		size.y = BOY
		queue_redraw()


func yaris_acik_mi() -> bool:
	return _yaris


static func hayvan_bolgesi(i: int) -> Rect2:
	return Rect2(i * HAYVAN_KARE, 0, HAYVAN_KARE, HAYVAN_KARE)


static func ay_bolgesi(i: int) -> Rect2:
	return Rect2(AY_MERKEZLERI[clampi(i, 0, 3)] - Vector2(12, 12), Vector2(24, 24))


func _draw() -> void:
	if yil >= 0 and yil < 12:
		var x := size.x * 0.5 - 42.0
		draw_circle(Vector2(x + 12, 13), 13.0, Color(0.78, 0.62, 0.3))
		draw_texture_rect_region(HAYVAN_DOKU, Rect2(x, 1, 24, 24), hayvan_bolgesi(yil))
		draw_circle(Vector2(x + 42, 13), 13.0, Color(0.78, 0.62, 0.3))
		draw_circle(Vector2(x + 42, 13), 12.0, Color(0.06, 0.08, 0.18))
		if acilan >= 2:
			_takimyildiz_ciz(Vector2(x + 30, 1))
		else:
			_soru(Vector2(x + 42, 13))
		draw_circle(Vector2(x + 72, 13), 13.0, Color(0.78, 0.62, 0.3))
		draw_circle(Vector2(x + 72, 13), 12.0, Color(0.24, 0.31, 0.48))
		if acilan >= 1:
			draw_texture_rect_region(AY_DOKU, Rect2(x + 63, 4, 18, 18), ay_bolgesi(ay))
		else:
			_soru(Vector2(x + 72, 13))
		if _parla > 0.0:
			var m := Vector2(x + (72 if _parlayan == 1 else 42), 13)
			draw_arc(m, 14.0 + 3.0 * absf(sin(_parla * 5.0)), 0.0, TAU, 28, Color(1.0, 0.95, 0.7, minf(_parla, 1.0)), 2.0)
	if _yaris:
		_yarisi_ciz()


## Henüz bulutların ardında.
func _soru(m: Vector2) -> void:
	draw_circle(m, 12.0, Color(0.1, 0.1, 0.14))
	draw_string(get_theme_default_font(), m + Vector2(-12, 5), "?", HORIZONTAL_ALIGNMENT_CENTER, 24, 12, Color(0.6, 0.58, 0.55))


func _takimyildiz_ciz(kose: Vector2) -> void:
	var t: Dictionary = TAKIMYILDIZLAR.get(takimyildiz, {})
	if t.is_empty():
		return
	var y: Array = t["y"]
	var c: Array = t["c"]
	for i in range(0, c.size(), 2):
		draw_line(kose + y[c[i]], kose + y[c[i + 1]], Color(0.55, 0.7, 1.0, 0.7), 1.0)
	for p in y:
		draw_rect(Rect2(kose + p - Vector2.ONE, Vector2(2, 2)), Color(1.0, 0.96, 0.75))


func _yarisi_ciz() -> void:
	var bitti := _kalan <= 0.0
	var oran := clampf(1.0 - _kalan / maxf(_sure, 0.01), 0.0, 1.0)
	var y := 41.0
	draw_rect(Rect2(-1, y - 1, YOL + 2, 5), Color(0.04, 0.04, 0.06, 0.85))
	draw_rect(Rect2(0, y, YOL, 3), Color(0.35, 0.28, 0.2))
	draw_rect(Rect2(0, y, YOL * oran, 3), Color(0.85, 0.2, 0.15) if oran > 0.75 else Color(0.9, 0.72, 0.32))
	draw_texture_rect_region(HAYVAN_DOKU, Rect2(oran * (YOL - 14.0), y - 12 - absf(sin(_kalan * 9.0)) * 2.0, 14, 14), hayvan_bolgesi(6))
	var yazi := "Süre doldu!" if bitti else "%d sn" % ceili(_kalan)
	var f := get_theme_default_font()
	draw_string_outline(f, Vector2(YOL + 5, y + 5), yazi, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, 3, Color(0.02, 0.03, 0.07))
	draw_string(f, Vector2(YOL + 5, y + 5), yazi, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color(1.0, 0.55, 0.5) if bitti else Color(1.0, 0.97, 0.88))
