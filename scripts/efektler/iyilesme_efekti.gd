class_name IyilesmeEfekti
extends Node2D
## Kamın ayağında yeşil iyileşme halkası (heal_efekt.png, 7x13 kare) + yukarı süzülen "+N Can".
## Hedefin çocuğu olur; animasyon bitince kendini siler. Sahne değişirse hedefle birlikte gider.

const SAYFA_YOLU := "res://assets/efektler/heal_efekt.png"
const KARE := Vector2i(256, 136)
const SUTUN := 7
const SATIR := 13
const FPS := 40.0
## Halkanın zemine değdiği nokta (kare içinde, piksel).
const ZEMIN_PIKSELI := Vector2(128.0, 112.0)

static var _kareler: SpriteFrames


## hedef: kam düğümü. miktar: yazıda gösterilecek can. olcek: halkanın dünya ölçeği.
static func oynat(hedef: Node2D, miktar: int, olcek := 0.34) -> IyilesmeEfekti:
	var efekt := IyilesmeEfekti.new()
	efekt.name = "IyilesmeEfekti"
	efekt._olcek = olcek
	efekt._miktar = miktar
	hedef.add_child(efekt)
	return efekt


var _olcek := 0.34
var _miktar := 0


func _ready() -> void:
	z_index = 50
	# Yüksek çözünürlüklü efekt küçültülerek çizildiği için doğrusal süzgeç: kenarlar
	# pürüzsüz kalır, piksel piksel kırpışmaz.
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	var ust := get_parent() as Node2D
	# Kamın ölçeği (0.3 / 0.5) ve yön çevirmesi efekte bulaşmasın: dünya ölçeği 1.
	var ust_olcek := ust.global_scale.abs() if ust != null else Vector2.ONE
	scale = Vector2(1.0 / maxf(ust_olcek.x, 0.01), 1.0 / maxf(ust_olcek.y, 0.01))
	position = Vector2(0.0, ayak_hizasi(ust))

	var kareler := _kareleri_getir()
	if kareler != null:
		var anim := AnimatedSprite2D.new()
		anim.name = "Halka"
		anim.sprite_frames = kareler
		anim.centered = false
		anim.offset = -ZEMIN_PIKSELI
		anim.scale = Vector2.ONE * _olcek
		# Toplamalı karışım: yeşil ışık kamın üstünde parlar, siyah/koyu lekeler oluşmaz.
		var malzeme := CanvasItemMaterial.new()
		malzeme.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		anim.material = malzeme
		add_child(anim)
		anim.animation_finished.connect(queue_free)
		anim.play("iyiles")

	_yaziyi_kur()
	_hedefi_parlat(ust)
	# Doku bulunamasa bile efekt takılı kalmasın.
	_guvence_zamanlayicisi_ekle()


## "+N Can" yazısı: kamın başının üstünden süzülür, solar.
func _yaziyi_kur() -> void:
	var yazi := Label.new()
	yazi.name = "ArtiCan"
	yazi.text = "+%d Can" % _miktar
	yazi.add_theme_font_size_override("font_size", 12)
	yazi.add_theme_color_override("font_color", Color(0.75, 1.0, 0.65))
	yazi.add_theme_color_override("font_outline_color", Color(0.02, 0.12, 0.03, 0.95))
	yazi.add_theme_constant_override("outline_size", 3)
	yazi.size = Vector2(80.0, 16.0)
	yazi.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var bas := _bas_hizasi(get_parent())
	yazi.position = Vector2(-40.0, bas - position.y - 20.0)
	yazi.scale = Vector2(0.6, 0.6)
	yazi.pivot_offset = yazi.size * 0.5
	add_child(yazi)
	var t := yazi.create_tween().set_parallel(true)
	t.tween_property(yazi, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_property(yazi, "position:y", yazi.position.y - 22.0, 1.5).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	t.tween_property(yazi, "modulate:a", 0.0, 0.5).set_delay(1.1)


## Kamın görselini (efekt hariç) kısa bir yeşil parıltıyla yıkar.
func _hedefi_parlat(hedef: Node) -> void:
	if hedef == null:
		return
	for c in hedef.get_children():
		if c is AnimatedSprite2D or c is Sprite2D:
			var g := c as CanvasItem
			var t := g.create_tween()
			t.tween_property(g, "self_modulate", Color(0.75, 1.5, 0.75, 1.0), 0.2)
			t.tween_property(g, "self_modulate", Color.WHITE, 0.6)
			return


## Görünen piksellerin üst kenarı (yerel y); yazı başın üstüne konur.
static func _bas_hizasi(hedef: Node) -> float:
	var r := gorsel_araligi(hedef)
	return r.x


## Hedefin görselinde ayakların (görünen piksellerin alt kenarı) yerel y'si.
## Kam sahnelerinin orijini ayakta değil (Kadın Kam'da çok yukarıda); efekt ve
## ışınlanma noktası buna göre hizalanır. Görsel bulunamazsa 0 (orijin).
static func ayak_hizasi(hedef: Node) -> float:
	return gorsel_araligi(hedef).y


## (üst, alt): hedefin ilk sprite'ının görünen piksellerinin yerel y aralığı.
static func gorsel_araligi(hedef: Node) -> Vector2:
	if hedef == null:
		return Vector2.ZERO
	for c in hedef.get_children():
		var doku: Texture2D = null
		var merkezli := true
		var ofset := Vector2.ZERO
		if c is AnimatedSprite2D:
			var a := c as AnimatedSprite2D
			if a.sprite_frames != null and a.sprite_frames.has_animation(a.animation):
				doku = a.sprite_frames.get_frame_texture(a.animation, a.frame)
			merkezli = a.centered
			ofset = a.offset
		elif c is Sprite2D:
			var sp := c as Sprite2D
			doku = sp.texture
			merkezli = sp.centered
			ofset = sp.offset
		if doku == null:
			continue
		var boy := doku.get_size()
		var ust_px := 0.0
		var alt_px := boy.y
		var img := doku.get_image()
		if img != null and not img.is_empty():
			var dolu := img.get_used_rect()
			if dolu.size.y > 0:
				ust_px = float(dolu.position.y)
				alt_px = float(dolu.end.y)
		var n := c as Node2D
		var bas := -boy.y * 0.5 if merkezli else 0.0
		return Vector2(n.position.y + (ofset.y + bas + ust_px) * n.scale.y,
				n.position.y + (ofset.y + bas + alt_px) * n.scale.y)
	return Vector2.ZERO


## Kareler bitmezse (ör. doku yok) 3 sn sonra yine silinir.
func _guvence_zamanlayicisi_ekle() -> void:
	var zaman := Timer.new()
	zaman.one_shot = true
	zaman.wait_time = 3.0
	zaman.autostart = true
	zaman.timeout.connect(queue_free)
	add_child(zaman)


static func _kareleri_getir() -> SpriteFrames:
	if _kareler != null:
		return _kareler
	if not ResourceLoader.exists(SAYFA_YOLU):
		push_warning("İyileşme efekti bulunamadı: " + SAYFA_YOLU)
		return null
	var sayfa := load(SAYFA_YOLU) as Texture2D
	if sayfa == null:
		return null
	var kareler := SpriteFrames.new()
	kareler.add_animation("iyiles")
	kareler.set_animation_speed("iyiles", FPS)
	kareler.set_animation_loop("iyiles", false)
	for i in range(SUTUN * SATIR):
		var atlas := AtlasTexture.new()
		atlas.atlas = sayfa
		@warning_ignore("integer_division")
		atlas.region = Rect2((i % SUTUN) * KARE.x, (i / SUTUN) * KARE.y, KARE.x, KARE.y)
		kareler.add_frame("iyiles", atlas)
	_kareler = kareler
	return _kareler
