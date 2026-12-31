class_name GorselSarmalayici
extends RefCounted
## Düşman / varlık görsellerini tek tip sarmalayan yardımcı.
##
## - Tek kare PNG  → Sprite2D (şeffaf kenarlar kırpılır, ayaklar düğümün orijinine oturur).
## - Yatay sprite sheet (kare_sayisi > 1) → AnimatedSprite2D ("yuru" animasyonu).
## Sonradan sprite sheet gelirse yalnızca kare_sayisi değiştirilir; düşman kodu değişmez.

## Kırpma dikdörtgenleri önbelleği (aynı PNG her düşmanda yeniden taranmasın).
static var _kirpma_onbellegi: Dictionary = {}


static func olustur(doku: Texture2D, hedef_yukseklik: float, kare_sayisi: int = 1, fps: float = 8.0) -> Node2D:
	if doku == null:
		return Node2D.new()
	if kare_sayisi > 1:
		return _animasyonlu(doku, hedef_yukseklik, kare_sayisi, fps)
	var bolge := kirpma_dikdortgeni(doku)
	var atlas := AtlasTexture.new()
	atlas.atlas = doku
	atlas.region = bolge
	var s := Sprite2D.new()
	s.name = "Gorsel"
	s.texture = atlas
	s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var olcek := hedef_yukseklik / maxf(bolge.size.y, 1.0)
	s.scale = Vector2(olcek, olcek)
	# Ayaklar (görselin alt kenarı) düğümün orijininde dursun.
	s.offset = Vector2(0.0, -bolge.size.y * 0.5)
	return s


static func _animasyonlu(doku: Texture2D, hedef_yukseklik: float, kare_sayisi: int, fps: float) -> Node2D:
	var kare_g := doku.get_width() / kare_sayisi
	var kare_y := doku.get_height()
	var kareler := SpriteFrames.new()
	kareler.add_animation("yuru")
	kareler.set_animation_speed("yuru", fps)
	for i in kare_sayisi:
		var atlas := AtlasTexture.new()
		atlas.atlas = doku
		atlas.region = Rect2(i * kare_g, 0, kare_g, kare_y)
		kareler.add_frame("yuru", atlas)
	var a := AnimatedSprite2D.new()
	a.name = "Gorsel"
	a.sprite_frames = kareler
	a.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var olcek := hedef_yukseklik / maxf(float(kare_y), 1.0)
	a.scale = Vector2(olcek, olcek)
	a.offset = Vector2(0.0, -kare_y * 0.5)
	a.play("yuru")
	return a


## PNG'nin şeffaf olmayan kısmı. Görüntü okunamazsa bütün doku.
static func kirpma_dikdortgeni(doku: Texture2D) -> Rect2:
	var anahtar := doku.resource_path if doku.resource_path != "" else str(doku.get_instance_id())
	if _kirpma_onbellegi.has(anahtar):
		return _kirpma_onbellegi[anahtar]
	var bolge := Rect2(Vector2.ZERO, doku.get_size())
	var img := doku.get_image()
	if img != null:
		var r := img.get_used_rect()
		if r.size.x > 0 and r.size.y > 0:
			bolge = Rect2(r)
	_kirpma_onbellegi[anahtar] = bolge
	return bolge
