class_name PikselSimge
extends Control
## Yazı yerine kullanılan küçük gösterge simgeleri ("Düşman: 3" yerine kafatası ve 3).

const KAFATASI := ["..xxxxxx..", ".xxxxxxxx.", "xxxxxxxxxx", "xx..xx..xx", "xx..xx..xx", "xxxx..xxxx", ".xxxxxxxx.", "..xxxxxx..", "..x.xx.x.."]
const PATI := ["..xx..xx..", "..xx..xx..", "xx......xx", "xx.xxxx.xx", "..xxxxxx..", ".xxxxxxxx.", ".xxxxxxxx.", "..xx..xx.."]
const AKCA := ["..xxxxxx..", ".xxxxxxxx.", "xxxx..xxxx", "xxx....xxx", "xxx....xxx", "xxxx..xxxx", ".xxxxxxxx.", "..xxxxxx.."]

var _harita: Array
var _renk: Color


func _init(harita: Array, renk: Color) -> void:
	_harita = harita
	_renk = renk
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(12, 12)


func _draw() -> void:
	var y0 := floorf((size.y - _harita.size()) * 0.5)
	for golge in [true, false]:
		for y in _harita.size():
			for x in (_harita[y] as String).length():
				if _harita[y][x] == "x":
					if golge:
						draw_rect(Rect2(x, y0 + y - 1, 3, 3), Color(0.03, 0.03, 0.06))
					else:
						draw_rect(Rect2(x + 1, y0 + y, 1, 1), _renk if y < _harita.size() - 3 else _renk.darkened(0.2))
