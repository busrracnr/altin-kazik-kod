class_name EngelUretici
extends RefCounted
## Görselin alfa maskesinden çarpışma üretir. Yalnızca alt kısım (taban) katıdır;
## üst kısmın arkasından geçilebilir.

const ALFA_ESIGI := 0.5


## Sprite'ın altına StaticBody2D ekler. taban_orani: alttan yüzde kaçı katı.
static func sprite_engeli(s: Sprite2D, taban_orani := 0.7) -> StaticBody2D:
	if s == null or s.texture == null:
		return null
	var resim := s.texture.get_image()
	if resim == null:
		return null
	if resim.is_compressed():
		resim.decompress()
	var maske := BitMap.new()
	maske.create_from_image_alpha(resim, ALFA_ESIGI)
	var boyut := resim.get_size()
	var ust := int(boyut.y * (1.0 - taban_orani))
	var sol_ust := s.offset - (Vector2(boyut) * 0.5 if s.centered else Vector2.ZERO)
	var govde := StaticBody2D.new()
	govde.name = "Engel"
	for parca in maske.opaque_to_polygons(Rect2i(0, ust, boyut.x, boyut.y - ust), 1.0):
		if parca.size() < 3:
			continue
		var c := CollisionPolygon2D.new()
		var nokta := PackedVector2Array()
		for p in parca:
			nokta.append(p + sol_ust + Vector2(0, ust))
		c.polygon = nokta
		govde.add_child(c)
	s.add_child(govde)
	return govde
