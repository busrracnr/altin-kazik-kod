class_name KatayKopegi
extends UstDusman
## Katay Han'ın Köpeği (Canavar, Kat 3): zincirlidir, zinciri kadar uzanır. Canı yarılanınca ya da
## çok kışkırtılınca zinciri kopar ve çok hızlanır.

const KARELER := preload("res://assets/sprites/kat3/katay_kopegi.tres")
const ZINCIR := 120.0

@export var kopma_suresi := 9.0

var zincirli := true
var kazik := Vector2.INF


func _init() -> void:
	_gorunum(KARELER, "Katay Han'ın Köpeği")
	kurt_soyu = true
	azami_can = 18
	base_damage = 2.0
	kut_miktari = 3
	hiz = 66.0
	saldiri_bekleme = 1.2


func _ai(delta: float) -> void:
	if not kazik.is_finite():
		kazik = global_position
	if zincirli:
		kopma_suresi -= delta
		queue_redraw()
		if can_orani() <= 0.5 or kopma_suresi <= 0.0:
			_kop()
	super._ai(delta)


func _yapay(kam: Node2D, _delta: float) -> void:
	yaklas(kam, temas_mesafesi)
	if zincirli and (global_position + velocity * 0.1).distance_to(kazik) > ZINCIR and velocity.dot(kazik - global_position) < 0.0:
		velocity = Vector2.ZERO
	if uzaklik(kam) < 40.0 and _saldiri_kalan <= 0.0:
		hazirla("isir", 0.45, 46.0, 2.6)


func _kop() -> void:
	zincirli = false
	hiz *= 1.75
	saldiri_bekleme = 0.8
	animasyon_oyna("attack")
	soz.emit("Zincir koptu!")
	queue_redraw()


func _draw() -> void:
	if zincirli and kazik.is_finite() and not olu:
		var k := to_local(kazik)
		var n := maxi(int(k.length() / 7.0), 1)
		for i in n + 1:
			var p := (k * i / n + Vector2(0, -8.0 + 5.0 * sin(PI * i / n))).round()
			draw_rect(Rect2(p - Vector2(2, 1), Vector2(4, 3)), Color(0.12, 0.1, 0.14))
			draw_rect(Rect2(p - Vector2(1, 0), Vector2(2, 1)), Color(0.85, 0.72, 0.4))
		draw_circle(k, 4.0, Color(0.12, 0.1, 0.14))
		draw_circle(k, 2.5, Color(0.85, 0.72, 0.4))
	super._draw()
