class_name GokVurusu
extends Node2D
## Kamın çağırdığı gök vuruşu: Yıldırım Taşı'nın yıldırımı ya da Ateşli Ok'un kayan yıldızı.
## Yere değdiği an çevresindeki düşmanlara hasar verir; kama işlemez.

enum Tur { YILDIRIM, YILDIZ }

const YARICAP := 34.0
const DUSUS := 0.2

var _etkiler: SavasEtkileri
var _tur := Tur.YILDIRIM
var _hasar := 1
var _kalan := DUSUS


static func cikar(etkiler: SavasEtkileri, yer: Vector2, tur: Tur, hasar: int) -> void:
	var g := GokVurusu.new()
	g._etkiler = etkiler
	g._tur = tur
	g._hasar = hasar
	g.z_index = 40
	etkiler.kam.get_parent().add_child(g)
	g.global_position = yer


func _process(delta: float) -> void:
	if _kalan <= 0.0:
		return
	_kalan -= delta
	queue_redraw()
	if _kalan > 0.0:
		return
	if is_instance_valid(_etkiler):
		_etkiler.alan_hasari(global_position, YARICAP, _hasar)
	var s := AnimatedSprite2D.new()
	s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if _tur == Tur.YILDIRIM:
		s.sprite_frames = GokEtkisi.yildirim_kareleri()
		s.offset = Vector2(8, -98)
		Ses.cal("yildirim", 1.2)
	else:
		s.sprite_frames = GokGorseli.serit_kareleri(GokEtkisi.PATLAMA, 11, 20.0, false)
		s.position = Vector2(0, -26)
		Ses.cal("yere_vurus", 1.3)
	s.animation_finished.connect(queue_free)
	add_child(s)
	s.play()


func _draw() -> void:
	if _tur != Tur.YILDIZ or _kalan <= 0.0:
		return
	var bas := Vector2(-90, -200) * (_kalan / DUSUS)
	draw_line(bas + Vector2(-22, -48), bas, Color(0.6, 0.85, 1.0, 0.6), 4.0)
	draw_line(bas + Vector2(-10, -22), bas, Color(1.0, 1.0, 0.9), 3.0)
	draw_circle(bas, 4.0, Color(1.0, 0.98, 0.8))
