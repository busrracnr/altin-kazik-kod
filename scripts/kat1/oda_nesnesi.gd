class_name OdaNesnesi
extends Node2D
## Savaşsız odaların etkileşim noktası: Sunak, Ocak, Kıyra Ağacı, İpek Kervanı.
## Kam yanına gelip E'ye basınca etkilesildi sinyali gider; kat sahnesi seçim ekranını açar.

signal etkilesildi(nesne: OdaNesnesi)

## PixelLab çizimleri (SCRUM-32): görselin alt kenarı düğümün tabanıdır, 1:1 basılır.
const DOKULAR := {
	OdaYoneticisi.Tip.KIYRA: preload("res://assets/kat1/yeni/kiyra.png"),
	OdaYoneticisi.Tip.KERVAN: preload("res://assets/kat1/yeni/kervan.png"),
	OdaYoneticisi.Tip.LUU: preload("res://assets/kat1/yeni/luu_tuccari.png"),
}
const ATES_DOKU := preload("res://assets/kat1/yeni/ates.png")
const ATES_KARE := 8

@export var tip: int = OdaYoneticisi.Tip.SUNAK
@export var istem := "E: Yaklaş"

var kullanildi := false
var _istem: Label
var _zaman := 0.0
var _ates: Sprite2D


func _ready() -> void:
	add_to_group("etkilesimli")
	add_to_group("oda_icerigi")
	if DOKULAR.has(tip):
		var s := Sprite2D.new()
		s.name = "Gorsel"
		s.texture = DOKULAR[tip]
		s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		s.offset = Vector2(0, -s.texture.get_height() * 0.5 + 6.0)
		add_child(s)
	elif tip == OdaYoneticisi.Tip.OCAK:
		_ates = Sprite2D.new()
		_ates.name = "Gorsel"
		_ates.texture = ATES_DOKU
		_ates.hframes = ATES_KARE
		_ates.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		_ates.offset = Vector2(0, -16)
		add_child(_ates)
	_istem = Label.new()
	_istem.text = istem
	_istem.add_theme_font_size_override("font_size", 8)
	_istem.add_theme_color_override("font_color", Color(1.0, 0.9, 0.6))
	_istem.add_theme_color_override("font_outline_color", Color.BLACK)
	_istem.add_theme_constant_override("outline_size", 3)
	_istem.position = Vector2(-24, 14 if tip == OdaYoneticisi.Tip.OCAK else 6)
	add_child(_istem)


func _process(delta: float) -> void:
	_zaman += delta
	if _ates != null:
		_ates.frame = int(_zaman * 10.0) % ATES_KARE


func etkilesime_acik_mi() -> bool:
	return not kullanildi


func etkiles(_kam: Node) -> void:
	if kullanildi:
		return
	kullanildi = true
	_istem.visible = false
	etkilesildi.emit(self)


func _draw() -> void:
	if tip == OdaYoneticisi.Tip.SUNAK:
		# Arka plandaki sunağın üstünde ince bir ışık halkası.
		draw_arc(Vector2(0, -6), 16.0, 0.0, TAU, 32, Color(1.0, 0.9, 0.55, 0.5), 1.5)
