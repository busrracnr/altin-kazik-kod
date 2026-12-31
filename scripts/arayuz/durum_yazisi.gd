class_name DurumYazisi
extends CanvasLayer
## Kamın üstünde, yediği etkinin adı ve kalan süresi (KamOyuncu.durumlar()).
## Kâbus karartmasının (katman 5) üstünde çizilir ki karanlıkta da okunsun.

const YAZI := 11

var _kam: KamOyuncu
var _cizim := Control.new()
var _dolu := false


func _ready() -> void:
	layer = 6
	_kam = get_parent() as KamOyuncu
	_cizim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cizim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_cizim.draw.connect(_ciz)
	add_child(_cizim)


func _process(_delta: float) -> void:
	var dolu := not _kam.durumlar().is_empty()
	if dolu or _dolu:  # bittiği karede de: yazı ekranda kalmasın
		_cizim.queue_redraw()
	_dolu = dolu


func _ciz() -> void:
	var f := ThemeDB.fallback_font
	var p := _kam.get_global_transform_with_canvas().origin.round() + Vector2(0, -92)
	for d in _kam.durumlar():
		var renk: Color = d["renk"]
		var ad: String = d["ad"]
		var g := f.get_string_size(ad, HORIZONTAL_ALIGNMENT_LEFT, -1, YAZI).x
		var bas := (p - Vector2(g * 0.5, 0)).round()
		_cizim.draw_string_outline(f, bas, ad, HORIZONTAL_ALIGNMENT_LEFT, -1, YAZI, 4, Color(0.03, 0.02, 0.05))
		_cizim.draw_string(f, bas, ad, HORIZONTAL_ALIGNMENT_LEFT, -1, YAZI, renk)
		if d["toplam"] > 0.0:
			_cizim.draw_rect(Rect2(p.x - 25, p.y + 3, 50, 4), Color(0.05, 0.03, 0.05, 0.95))
			_cizim.draw_rect(Rect2(p.x - 24, p.y + 4, roundf(48.0 * clampf(d["kalan"] / d["toplam"], 0.0, 1.0)), 2), renk)
		p.y -= 19.0
