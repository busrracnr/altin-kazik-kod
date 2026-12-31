class_name BilgiKarti
extends PanelContainer
## Kısa süre görünüp sönen küçük kart: gök olayı ve "Saraydan haber". Fareyi ve oyunu engellemez.
## İstenirse solunda hareketli bir amblem oynar (gök olaylarının amblemleri 128x128, 1:1).

var _baslik: Label
var _metin: Label
var _stil: StyleBoxFlat
var _tween: Tween
var amblem: AnimatedSprite2D


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stil = StyleBoxFlat.new()
	_stil.bg_color = Color(0.09, 0.07, 0.06, 0.88)
	_stil.set_border_width_all(1)
	_stil.set_corner_radius_all(2)
	_stil.content_margin_left = 8
	_stil.content_margin_right = 8
	_stil.content_margin_top = 4
	_stil.content_margin_bottom = 5
	add_theme_stylebox_override("panel", _stil)
	var v := VBoxContainer.new()
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_theme_constant_override("separation", 1)
	add_child(v)
	_baslik = _yazi(11)
	v.add_child(_baslik)
	_metin = _yazi(8)
	_metin.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(_metin)
	amblem = AnimatedSprite2D.new()
	amblem.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(amblem)
	visible = false


func goster(baslik: String, metin: String, renk: Color, sure: float, kareler: SpriteFrames = null) -> void:
	amblem.visible = kareler != null
	if kareler != null:
		amblem.sprite_frames = kareler
		amblem.frame = 0
		amblem.play()
	_baslik.text = baslik
	_baslik.add_theme_color_override("font_color", renk)
	_metin.text = metin
	_stil.border_color = renk.darkened(0.2)
	# Satır kaydıran yazının yüksekliği genişliğe bağlı: önce genişlik verilir, sonra kart sıkılır.
	_metin.custom_minimum_size.x = custom_minimum_size.x - 16.0
	_metin.size.x = _metin.custom_minimum_size.x
	visible = true
	_sik.call_deferred()
	if _tween != null:
		_tween.kill()
	modulate.a = 0.0
	_tween = create_tween()
	_tween.tween_property(self, "modulate:a", 1.0, 0.25)
	_tween.tween_interval(sure)
	_tween.tween_property(self, "modulate:a", 0.0, 0.5)
	_tween.tween_callback(hide)


func _sik() -> void:
	size.y = 0.0
	amblem.position = Vector2(-60.0, roundf(size.y * 0.5))


func baslik() -> String:
	return _baslik.text


func _yazi(boyut: int) -> Label:
	var l := Label.new()
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", boyut)
	l.add_theme_color_override("font_color", Color(0.92, 0.88, 0.8))
	l.add_theme_color_override("font_outline_color", Color(0.02, 0.02, 0.04))
	l.add_theme_constant_override("outline_size", 3)
	return l
