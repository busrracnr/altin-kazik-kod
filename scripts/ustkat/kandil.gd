class_name Kandil
extends Node2D
## Kat 2'nin turkuaz kandili. Alevi haritanın kendi çizimindedir; sönünce üstüne alevsiz hâli gelir.
## Ay Yiyen Kurt söndürür, kam E ile yeniden yakar. Düğümün yeri kamın durabileceği noktadır.

signal degisti

const SONUK := preload("res://assets/kat2/sonuk_kandil.png")

var yanik := true
## Şeritteki sırası ve haritadaki alevin düğüme göre yeri.
var sira := 0
var alev := Vector2.ZERO
var _gorsel: Sprite2D
var _istem: Label
var _t := 0.0


func _ready() -> void:
	add_to_group("etkilesimli")
	_gorsel = Sprite2D.new()
	_gorsel.texture = SONUK
	_gorsel.hframes = 6
	_gorsel.frame = sira
	_gorsel.position = alev + Vector2(0, -10)
	_gorsel.visible = false
	add_child(_gorsel)
	_istem = Label.new()
	_istem.text = "E: Yak"
	_istem.add_theme_font_size_override("font_size", 8)
	_istem.add_theme_color_override("font_color", Color(0.6, 1.0, 1.0))
	_istem.add_theme_color_override("font_outline_color", Color.BLACK)
	_istem.add_theme_constant_override("outline_size", 3)
	_istem.position = Vector2(-14, 4)
	_istem.visible = false
	add_child(_istem)


func etkilesime_acik_mi() -> bool:
	return not yanik


func etkiles(_kam: Node) -> void:
	_ayarla(true)


func sondur() -> void:
	_ayarla(false)


func _ayarla(yeni: bool) -> void:
	if yanik == yeni:
		return
	yanik = yeni
	_gorsel.visible = not yanik
	_istem.visible = not yanik
	degisti.emit()
	Ses.cal("can" if yanik else "isik_son")


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


func _draw() -> void:
	if yanik:
		var r := 26.0 + sin(_t * 5.0 + sira) * 1.5
		draw_circle(alev, r, Color(0.3, 1.0, 1.0, 0.08))
		draw_circle(alev, r * 0.6, Color(0.5, 1.0, 1.0, 0.1))
