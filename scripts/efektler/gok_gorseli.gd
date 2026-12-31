class_name GokGorseli
extends CanvasLayer
## Gök olayının ekrandaki görüntüsü (Tasarım Dokümanı, Bölüm 11): yağmur, kar, ay ışığı, kül, kayan
## yıldızlar, gökte koşan yedi kurt. Yalnızca görüntüdür; kurallar GokEtkisi'nde. Oyunun üstünde,
## arayüzün altındadır ve ebeveyniyle birlikte silinir.

const AMBLEMLER := {
	"Yıldırım": [preload("res://assets/gok/amblem_yildirim.png"), 12, true],
	"Ay Tutulması": [preload("res://assets/gok/amblem_tutulma.png"), 17, false],
	"Dolunay": [preload("res://assets/gok/amblem_dolunay.png"), 12, true],
	"Kayan Yıldız Yağmuru": [preload("res://assets/gok/amblem_yildiz.png"), 12, true],
	"Ülker'in Soğuğu": [preload("res://assets/gok/amblem_ulker.png"), 12, true],
	"Yedi Kurt Koşusu": [preload("res://assets/gok/amblem_kurt.png"), 12, true],
}
const DON := preload("res://assets/gok/don_cercevesi.png")
const KURT := preload("res://assets/sprites/kat1/yeni/gok_kurdu_yeni.tres")
const TANE := {"Yıldırım": 150, "Ay Tutulması": 34, "Dolunay": 34, "Kayan Yıldız Yağmuru": 30, "Ülker'in Soğuğu": 130, "Yedi Kurt Koşusu": 26}
const KOSU_ARASI := 9.0

var ad := ""
var _cizim: Control
var _zaman := 0.0
var _parlama := 0.0
var _sonraki_kosu := 0.8
## x, y, derinlik (0.5-1.5), faz
var _taneler: Array[Vector4] = []
## Kayan yıldız: x, y, geçen süre
var _yildizlar: Array[Vector3] = []
var _kurtlar: Array[AnimatedSprite2D] = []
static var _bellek := {}


## Olayın hareketli amblemi (yoksa null).
static func amblem(olay: String) -> SpriteFrames:
	if not AMBLEMLER.has(olay):
		return null
	var a: Array = AMBLEMLER[olay]
	return serit_kareleri(a[0], a[1], 10.0, a[2])


static func serit_kareleri(doku: Texture2D, adet: int, hiz: float, dongu: bool) -> SpriteFrames:
	if _bellek.has(doku):
		return _bellek[doku]
	var k := SpriteFrames.new()
	k.set_animation_loop("default", dongu)
	k.set_animation_speed("default", hiz)
	var en := doku.get_width() / float(adet)
	for i in adet:
		var a := AtlasTexture.new()
		a.atlas = doku
		a.region = Rect2(i * en, 0, en, doku.get_height())
		k.add_frame("default", a)
	_bellek[doku] = k
	return k


func _ready() -> void:
	layer = 4
	add_to_group("gok_gorseli")
	_cizim = Control.new()
	_cizim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cizim.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_cizim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_cizim.draw.connect(_ciz)
	add_child(_cizim)
	for i in TANE.get(ad, 0):
		_taneler.append(Vector4(randf(), randf(), randf_range(0.5, 1.5), randf() * TAU))
	if ad == "Ülker'in Soğuğu":
		# Don, ekranın kenarlarından içeri doğru büyür.
		var d := NinePatchRect.new()
		d.texture = DON
		d.patch_margin_left = 150
		d.patch_margin_right = 150
		d.patch_margin_top = 110
		d.patch_margin_bottom = 130
		d.mouse_filter = Control.MOUSE_FILTER_IGNORE
		d.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		d.modulate.a = 0.0
		d.set_anchors_preset(Control.PRESET_FULL_RECT)
		_kenara_it(d, 130.0)
		add_child(d)
		var t := create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		t.tween_property(d, "modulate:a", 0.75, 1.0)
		t.tween_method(func(v: float) -> void: _kenara_it(d, v), 130.0, 46.0, 2.6)


func _kenara_it(d: Control, pay: float) -> void:
	d.offset_left = -pay
	d.offset_top = -pay
	d.offset_right = pay
	d.offset_bottom = pay


## Yıldırım ya da meteor düştü: ekran kısa bir an parlar (guc 0-1).
func carpma(guc: float) -> void:
	_parlama = maxf(_parlama, guc)


func _process(delta: float) -> void:
	_zaman += delta
	_parlama = move_toward(_parlama, 0.0, delta * 3.5)
	var hiz := Vector2.ZERO
	match ad:
		"Yıldırım": hiz = Vector2(-0.22, 1.7)
		"Ay Tutulması": hiz = Vector2(0.01, -0.07)
		"Dolunay": hiz = Vector2(0.012, -0.05)
		"Kayan Yıldız Yağmuru": hiz = Vector2(0.09, 0.2)
		"Ülker'in Soğuğu": hiz = Vector2(-0.16, 0.24)
		"Yedi Kurt Koşusu": hiz = Vector2(0.3, 0.0)
	for i in _taneler.size():
		var t := _taneler[i]
		t.x = fposmod(t.x + hiz.x * t.z * delta, 1.0)
		t.y = fposmod(t.y + hiz.y * t.z * delta, 1.0)
		_taneler[i] = t
	if ad == "Kayan Yıldız Yağmuru":
		if randf() < delta * 1.6:
			_yildizlar.append(Vector3(randf_range(-0.1, 0.8), randf_range(-0.1, 0.35), 0.0))
		for i in range(_yildizlar.size() - 1, -1, -1):
			_yildizlar[i].z += delta
			if _yildizlar[i].z > 0.6:
				_yildizlar.remove_at(i)
	elif ad == "Yedi Kurt Koşusu":
		_sonraki_kosu -= delta
		if _sonraki_kosu <= 0.0:
			_sonraki_kosu = KOSU_ARASI
			_surusu_kos()
	_cizim.queue_redraw()


## Yıldızlardan yedi kurt ekranı soldan sağa geçer.
func _surusu_kos() -> void:
	var ekran := _cizim.size
	for i in 7:
		var k := AnimatedSprite2D.new()
		k.sprite_frames = KURT
		k.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		k.modulate = Color(0.55, 0.6, 1.0, 0.0)
		var y := ekran.y * (0.3 + 0.085 * ((i * 3) % 7))
		k.position = Vector2(-60.0 - i * 46.0, y)
		k.z_index = int(y)
		add_child(k)
		var ani: String = "run_sag" if KURT.has_animation("run_sag") else "walk_sag"
		k.play(ani)
		k.frame = i % maxi(KURT.get_frame_count(ani), 1)
		k.speed_scale = 1.4
		var sure := 2.6 + i * 0.12
		var t := k.create_tween()
		t.tween_property(k, "modulate:a", 0.62, 0.4)
		t.parallel().tween_property(k, "position:x", ekran.x + 80.0, sure)
		t.tween_callback(k.queue_free)


func _ciz() -> void:
	var e := _cizim.size
	match ad:
		"Yıldırım":
			for t in _taneler:
				var p := Vector2(t.x * e.x, t.y * (e.y + 30.0) - 20.0).round()
				_cizim.draw_line(p, p + Vector2(-2.0, 14.0) * t.z, Color(0.72, 0.84, 1.0, 0.3 + 0.25 * t.z), 1.0 if t.z < 1.1 else 2.0)
				# Yere düşen damlanın küçük sıçraması
				if fposmod(_zaman * 2.0 + t.w, 1.0) < 0.3:
					var y := Vector2(fposmod(t.w * 97.0, 1.0) * e.x, fposmod(t.w * 53.0, 1.0) * e.y).round()
					_cizim.draw_rect(Rect2(y, Vector2(5, 1)), Color(0.8, 0.9, 1.0, 0.7))
		"Ay Tutulması":
			_kenar_karart(e, Color(0.12, 0.0, 0.02), 0.75)
			for t in _taneler:
				var p := Vector2(t.x * e.x + sin(_zaman + t.w) * 8.0, t.y * e.y).round()
				var b := 2.0 if t.z < 1.0 else 3.0
				_cizim.draw_rect(Rect2(p, Vector2(b, b)), Color(0.9, 0.16, 0.12, 0.35 + 0.35 * sin(_zaman * 2.0 + t.w)))
		"Dolunay":
			# Yukarıdan süzülen ay ışığı şeritleri
			for i in 4:
				var x := e.x * (0.12 + 0.25 * i) + sin(_zaman * 0.35 + i * 1.7) * 14.0
				var a := 0.07 + 0.035 * sin(_zaman * 0.8 + i * 2.1)
				var en := 46.0 + 18.0 * (i % 2)
				_cizim.draw_polygon(PackedVector2Array([Vector2(x, 0), Vector2(x + en, 0), Vector2(x + en * 1.9 - 120.0, e.y), Vector2(x - 120.0, e.y)]),
						PackedColorArray([Color(0.85, 0.92, 1.0, a * 2.2), Color(0.85, 0.92, 1.0, a * 2.2), Color(0.85, 0.92, 1.0, 0.0), Color(0.85, 0.92, 1.0, 0.0)]))
			for t in _taneler:
				var p := Vector2(t.x * e.x + sin(_zaman * 0.8 + t.w) * 10.0, t.y * e.y).round()
				_pirilti(p, Color(0.9, 0.96, 1.0, maxf(0.0, sin(_zaman * 2.2 + t.w)) * 0.9), t.z > 1.2)
		"Kayan Yıldız Yağmuru":
			for y in _yildizlar:
				var u := y.z / 0.6
				var p := Vector2(y.x * e.x, y.y * e.y) + Vector2(190.0, 130.0) * u
				var sol := sin(u * PI)
				_cizim.draw_line(p, p - Vector2(46.0, 31.0) * sol, Color(1.0, 0.72, 0.35, 0.55 * sol), 2.0)
				_pirilti(p.round(), Color(1.0, 0.95, 0.75, sol), true)
			for t in _taneler:
				var p := Vector2(t.x * e.x, t.y * e.y).round()
				_cizim.draw_rect(Rect2(p, Vector2(2, 2)), Color(1.0, 0.55, 0.2, 0.45 + 0.35 * sin(_zaman * 5.0 + t.w)))
		"Ülker'in Soğuğu":
			for t in _taneler:
				var p := Vector2(t.x * e.x + sin(_zaman * 1.4 + t.w) * 9.0, t.y * e.y).round()
				var b := 2.0 if t.z < 1.0 else 3.0 if t.z < 1.35 else 4.0
				_cizim.draw_rect(Rect2(p, Vector2(b, b)), Color(0.93, 0.98, 1.0, 0.85))
		"Yedi Kurt Koşusu":
			_kenar_karart(e, Color(0.1, 0.05, 0.25), 0.45)
			for t in _taneler:
				var p := Vector2(t.x * e.x, t.y * e.y).round()
				_pirilti(p, Color(0.8, 0.8, 1.0, 0.35 + 0.35 * sin(_zaman * 3.0 + t.w)), t.z > 1.3)
	if _parlama > 0.0:
		var r := Color(0.88, 0.93, 1.0) if ad == "Yıldırım" else Color(1.0, 0.7, 0.35)
		_cizim.draw_rect(Rect2(Vector2.ZERO, e), Color(r, _parlama * 0.38))


## Dört kollu küçük yıldız.
func _pirilti(p: Vector2, renk: Color, buyuk: bool) -> void:
	var k := 3.0 if buyuk else 1.0
	_cizim.draw_rect(Rect2(p - Vector2(k, 0), Vector2(k * 2.0 + 1.0, 1)), renk)
	_cizim.draw_rect(Rect2(p - Vector2(0, k), Vector2(1, k * 2.0 + 1.0)), renk)


## Ekranın kenarlarından içeri solan karartma.
func _kenar_karart(e: Vector2, renk: Color, guc: float) -> void:
	var g := guc * (0.9 + 0.1 * sin(_zaman * 1.3))
	var d := Color(renk, g)
	var b := Color(renk, 0.0)
	var i := Rect2(e * 0.26, e * 0.48)
	var dis := [Vector2.ZERO, Vector2(e.x, 0), e, Vector2(0, e.y)]
	var ic := [i.position, Vector2(i.end.x, i.position.y), i.end, Vector2(i.position.x, i.end.y)]
	for k in 4:
		var n := (k + 1) % 4
		_cizim.draw_polygon(PackedVector2Array([dis[k], dis[n], ic[n], ic[k]]), PackedColorArray([d, d, b, b]))
