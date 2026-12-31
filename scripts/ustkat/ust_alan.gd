class_name UstAlan
extends ArenaAlani
## Üç yükseklikli haritanın yürünen alanı. Düşman hedefini düz çizgide göremiyorsa (arada istinat
## duvarı varsa) yolu merdivenlerden bulur.

const PAY := 9.0

var _izgara := AStarGrid2D.new()
## Uzaklık ızgarası ağırdır ve her kat için aynıdır: bir kez hesaplanır.
static var _onbellek: Dictionary = {}


func _init(kat: int, cokgen: PackedVector2Array, tabanlar_: Array[PackedVector2Array]) -> void:
	if _onbellek.has(kat):
		super(PackedVector2Array(), [] as Array[PackedVector2Array])
		sinir = cokgen
		tabanlar = tabanlar_
		_en = _onbellek[kat][0]
		_boy = _onbellek[kat][1]
		_uzaklik = _onbellek[kat][2]
	else:
		super(cokgen, tabanlar_)
		_onbellek[kat] = [_en, _boy, _uzaklik]
	_izgara.region = Rect2i(0, 0, _en, _boy)
	_izgara.cell_size = Vector2(HUCRE, HUCRE)
	_izgara.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	_izgara.update()
	for y in _boy:
		for x in _en:
			if _uzaklik[y * _en + x] < PAY:
				_izgara.set_point_solid(Vector2i(x, y))


func gorus_acik(a: Vector2, b: Vector2) -> bool:
	var n := ceili(a.distance_to(b) / 8.0)
	for i in range(1, n):
		if bosluk(a.lerp(b, float(i) / n)) < 5.0:
			return false
	return true


## p'den hedefe yürünecek köşe noktaları (boş: yol yok).
func yol(p: Vector2, hedef: Vector2) -> PackedVector2Array:
	return _izgara.get_point_path(_acik_hucre(p), _acik_hucre(hedef), true)


func yol_yonu(p: Vector2, istenen: Vector2, hedef: Vector2) -> Vector2:
	if istenen.dot(p.direction_to(hedef)) < 0.3 or gorus_acik(p, hedef):
		return istenen
	var y := yol(p, hedef)
	return p.direction_to(y[mini(2, y.size() - 1)]) if y.size() > 1 else istenen


func _acik_hucre(p: Vector2) -> Vector2i:
	var h := Vector2i((p / HUCRE).round()).clamp(Vector2i.ZERO, Vector2i(_en - 1, _boy - 1))
	for r in 7:
		var en := Vector2i(-1, -1)
		for x in range(-r, r + 1):
			for y in range(-r, r + 1):
				var q := h + Vector2i(x, y)
				if maxi(absi(x), absi(y)) == r and _izgara.is_in_boundsv(q) and not _izgara.is_point_solid(q) \
						and (en.x < 0 or (Vector2(q) * HUCRE).distance_squared_to(p) < (Vector2(en) * HUCRE).distance_squared_to(p)):
					en = q
		if en.x >= 0:
			return en
	return h
