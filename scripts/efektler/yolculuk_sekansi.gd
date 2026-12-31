class_name YolculukSekansi
extends CanvasLayer
## Menüden Oba'ya yolculuk: Kam mızrağı yere vurur, zeminden şok dalgası çıkar, Kam havalanır.
## Yeni Yolculuk ve Devam Et aynı sekansı kullanır.
##
##   var s := YolculukSekansi.oynat(self, erkek)
##   await s.bitti          # ekran tamamen karanlık; şimdi sahne değiştirilir
##
## Çağıran düğümün çocuğudur: sahne değişince menüyle birlikte silinir, Oba'ya hiçbir şey taşımaz.

signal vurdu
signal bitti

const KAREYOLU := "res://assets/sprites/kam/kam_yere_vurus_%s.png"
const KARE := Vector2(220, 344)
const AYAK := Vector2(110, 330)
## 0.5: 1280x720 pencerede bir kaynak pikseli tam bir ekran pikseli olur.
const KAM_OLCEK := 0.5
## Kare sırası ve süreleri (sn). DARBE karesinde şok çıkar.
const VURUS := [[0, 0.22], [1, 0.13], [2, 0.2], [3, 0.06], [4, 0.3], [5, 0.22], [6, 0.12], [7, 0.1]]
const DARBE := 4
const ISIK := preload("res://blessing.png")
const KANAT := preload("res://resurrection.png")
const KATMAN := 120

@export var suzulme_suresi := 0.55
@export var suzulme_yuksekligi := 34.0
@export var yukselis_suresi := 0.65

var _erkek := false
var _sahne: Node2D
var _kam: Node2D
var _govde: Sprite2D
var _sok: Sok
var _perde: ColorRect


static func oynat(ebeveyn: Node, erkek: bool) -> YolculukSekansi:
	var s := YolculukSekansi.new()
	s.name = "YolculukSekansi"
	s.layer = KATMAN
	s._erkek = erkek
	ebeveyn.add_child(s)
	return s


func _ready() -> void:
	var ekran := get_viewport().get_visible_rect().size
	var renk := Color(1.0, 0.72, 0.3) if _erkek else Color(0.3, 0.95, 0.85)
	var arka := ColorRect.new()
	arka.name = "Arka"
	arka.color = Color(0.03, 0.025, 0.05)
	arka.set_anchors_preset(Control.PRESET_FULL_RECT)
	arka.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(arka)

	_sahne = Node2D.new()
	_sahne.name = "Sahne"
	_sahne.position = Vector2(ekran.x * 0.5, ekran.y * 0.78).round()
	_sahne.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(_sahne)
	_sok = Sok.new()
	_sok.name = "Sok"
	_sok.renk = renk
	_sahne.add_child(_sok)
	_kam = Node2D.new()
	_kam.name = "Kam"
	_sahne.add_child(_kam)
	_govde = Sprite2D.new()
	_govde.name = "Govde"
	_govde.texture = load(KAREYOLU % ("erkek" if _erkek else "kadin"))
	_govde.hframes = VURUS.size()
	_govde.centered = false
	_govde.offset = -AYAK
	_govde.scale = Vector2.ONE * KAM_OLCEK
	_kam.add_child(_govde)

	_perde = ColorRect.new()
	_perde.name = "Perde"
	_perde.color = Color(0, 0, 0, 0)
	_perde.set_anchors_preset(Control.PRESET_FULL_RECT)
	_perde.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_perde)

	arka.modulate.a = 0.0
	_sahne.modulate.a = 0.0
	var t := create_tween()
	t.tween_property(arka, "modulate:a", 1.0, 0.18)
	t.tween_property(_sahne, "modulate:a", 1.0, 0.12)
	for adim in VURUS:
		t.tween_callback(_kare_goster.bind(adim[0]))
		t.tween_interval(adim[1])
	t.tween_callback(_havalan)


func _kare_goster(kare: int) -> void:
	_govde.frame = kare
	if kare != DARBE:
		return
	vurdu.emit()
	_sok.baslat()
	# Işık sütunu zeminde kalır; Kam onun içinden yükselir.
	var isik := _sayfa_efekti(ISIK, Vector2i(80, 128), Vector2(40, 108), 0, 90, 30.0)
	isik.name = "IsikSutunu"
	_sahne.add_child(isik)
	_sahne.move_child(isik, 0)
	isik.modulate.a = 0.0
	create_tween().tween_property(isik, "modulate:a", 1.0, 0.35)
	var yer := _sahne.position
	var sarsinti := create_tween()
	for kayma in [Vector2(0, 5), Vector2(-3, -3), Vector2(3, 2), Vector2(-1, -1), Vector2.ZERO]:
		sarsinti.tween_property(_sahne, "position", yer + kayma, 0.04)


## Önce yavaşça süzülür, sonra hızla yukarı çıkar; ekran kararınca biter.
func _havalan() -> void:
	# Sayfanın ilk kareleri taş heykeldir; kanatların açıldığı yerden başlanır.
	var kanat := _sayfa_efekti(KANAT, Vector2i(192, 160), Vector2(96, 140), 44, 66, 48.0)
	kanat.name = "Kanat"
	_kam.add_child(kanat)
	_kam.move_child(kanat, 0)
	_sok.baslat()
	var t := create_tween()
	t.tween_property(_kam, "position:y", -suzulme_yuksekligi, suzulme_suresi) \
			.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	t.tween_property(_kam, "position:y", -_sahne.position.y - 60.0, yukselis_suresi) \
			.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	t.parallel().tween_property(_perde, "color:a", 1.0, 0.25).set_delay(maxf(yukselis_suresi - 0.25, 0.0))
	t.tween_callback(bitti.emit)


func _sayfa_efekti(sayfa: Texture2D, kare: Vector2i, pivot: Vector2, ilk: int, adet: int, fps: float) -> AnimatedSprite2D:
	var k := SpriteFrames.new()
	k.set_animation_speed("default", fps)
	@warning_ignore("integer_division")
	var sutun := sayfa.get_width() / kare.x
	for i in range(ilk, ilk + adet):
		var a := AtlasTexture.new()
		a.atlas = sayfa
		@warning_ignore("integer_division")
		a.region = Rect2(Vector2(i % sutun, i / sutun) * Vector2(kare), kare)
		k.add_frame("default", a)
	var e := AnimatedSprite2D.new()
	e.sprite_frames = k
	e.centered = false
	e.offset = -pivot
	e.scale = Vector2(2, 2)
	e.play("default")
	return e


## Sekans boyunca tuşlar arkadaki menüye geçmesin.
func _input(event: InputEvent) -> void:
	if event is InputEventKey or event is InputEventJoypadButton:
		get_viewport().set_input_as_handled()


## Zeminde yayılan basık halkalar ve sıçrayan taşlar.
class Sok extends Node2D:
	const SURE := 0.7
	var renk := Color.WHITE
	var _t := SURE

	func baslat() -> void:
		_t = 0.0

	func _process(delta: float) -> void:
		if _t < SURE:
			_t += delta
			queue_redraw()

	func _draw() -> void:
		if _t >= SURE:
			return
		for i in 3:
			var p := clampf((_t - i * 0.09) / (SURE - 0.18), 0.0, 1.0)
			if p <= 0.0 or p >= 1.0:
				continue
			var r := lerpf(14.0, 210.0 - i * 40.0, 1.0 - pow(1.0 - p, 2.5))
			draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.28))
			draw_arc(Vector2.ZERO, r, 0.0, TAU, 48, Color(renk, 1.0 - p), 6.0 * (1.0 - p) + 1.0)
		draw_set_transform(Vector2.ZERO)
		for i in 14:
			var aci := PI + PI * (i + 0.5) / 14.0
			var hiz := 120.0 + 45.0 * (i % 3)
			var k := Vector2(cos(aci) * hiz * _t, sin(aci) * hiz * _t + 260.0 * _t * _t)
			if k.y <= 0.0:
				draw_rect(Rect2(k.round(), Vector2(2, 2)), Color(renk, 1.0 - _t / SURE))
