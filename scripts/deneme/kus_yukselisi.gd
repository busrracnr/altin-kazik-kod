extends Node2D
## Çizim gezisi (SCRUM-32, deneme): yer altından Kat 3'e uçuş (tasarım dokümanı Bölüm 9, "Yukarı
## dönüş: Kara Kuş"). Kuş yolda üç kez acıkır; E ile et verilir. İki et vardır, üçüncüde kam kendi
## etini verir. Beslenmeyen kuş yavaşlar ama düşmez. WASD kuşu ekranda gezdirir.
## Kalıcı bedel (can üst sınırı) ve terazi burada işlenmez: gezi gerçek yolculuk değildir.

const ARKA := preload("res://assets/yeralti/yukselis.png")
const ET := preload("res://assets/esyalar/et.png")
const SURE := 20.0
const ACIKMA: Array[float] = [0.2, 0.45, 0.7]
const ET_SAYISI := 2
const ALAN := Rect2(150, 185, 340, 125)
const HIZ := 150.0

var ilerleme := 0.0
var verilen := 0
var bitti := false
var _ac := false
var _tempo := 1.0
var _zaman := 0.0
var _arka: Sprite2D
var _kus: Sprite2D
var _yer := Vector2(320, 300)
var _yazi: Label
var _etler: Array[Sprite2D] = []
var _perde: ColorRect
var _izler: Array[Vector3] = []


func _ready() -> void:
	add_to_group("dokunmatik_ister")
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_arka = Sprite2D.new()
	_arka.texture = ARKA
	_arka.centered = false
	_arka.z_index = -1
	add_child(_arka)
	for i in 26:
		_izler.append(Vector3(randf() * 640.0, randf() * 360.0, randf_range(0.5, 1.4)))
	var veri := get_node_or_null("/root/OyunVerisi")
	var erkek := veri != null and String(veri.secili_karakter).begins_with("Erkek")
	_kus = KaraKus.cizim(KaraKus.binici_cizimi(erkek))
	add_child(_kus)
	_yazi = Label.new()
	_yazi.add_theme_font_size_override("font_size", 12)
	_yazi.add_theme_color_override("font_color", Color(1.0, 0.86, 0.42))
	_yazi.add_theme_color_override("font_outline_color", Color.BLACK)
	_yazi.add_theme_constant_override("outline_size", 5)
	_yazi.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_yazi.position = Vector2(0, 14)
	_yazi.size = Vector2(640, 20)
	add_child(_yazi)
	for i in ET_SAYISI:
		var e := Sprite2D.new()
		e.texture = ET
		e.position = Vector2(26 + i * 34, 26)
		add_child(e)
		_etler.append(e)
	_perde = ColorRect.new()
	_perde.color = Color.BLACK
	_perde.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_perde)
	create_tween().tween_property(_perde, "color:a", 0.0, 0.7)
	_yazi.text = "Kara Kuş seni yukarı taşıyor"
	_yerles()


func _physics_process(delta: float) -> void:
	_zaman += delta
	if not _ac and not bitti and verilen < ACIKMA.size() and ilerleme >= ACIKMA[verilen]:
		_ac = true
		_yazi.text = "Kara Kuş acıktı!   E · Et ver" if verilen < ET_SAYISI else "Et bitti!   E · Kendi etinden ver"
	_tempo = move_toward(_tempo, 0.12 if _ac else 1.0, delta * 1.5)
	ilerleme = minf(ilerleme + delta / SURE * _tempo, 1.0)
	_yerles()
	var istek := (Input.get_vector("move_left", "move_right", "move_up", "move_down")
			+ Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")).limit_length(1.0)
	_yer = (_yer + istek * HIZ * delta).clamp(ALAN.position, ALAN.end)
	if absf(istek.x) > 0.1:
		KaraKus.dondur(_kus, istek.x > 0.0)
	_kus.position = (_yer + Vector2(0.0, sin(_zaman * 2.4) * 4.0 + (1.0 - _tempo) * 16.0)).round()
	_kus.frame = int(_zaman * 12.0) % KaraKus.KARE
	for i in _izler.size():
		_izler[i].y += (90.0 + 260.0 * _tempo) * _izler[i].z * delta
		if _izler[i].y > 370.0:
			_izler[i] = Vector3(randf() * 640.0, -20.0, randf_range(0.5, 1.4))
	queue_redraw()
	if ilerleme >= 1.0 and not bitti:
		_var()


## Pencere 16:9 değilse görünen alan 640x360'tan büyüktür: sahne ortalanır, resim ve perde hepsini örter.
func _yerles() -> void:
	var ekran := get_viewport_rect().size
	var pay := ((ekran - Vector2(640, 360)) * 0.5).round()
	position = pay
	_arka.position = Vector2(320.0 - ARKA.get_width() * 0.5, -pay.y - roundf((ARKA.get_height() - ekran.y) * (1.0 - ilerleme)))
	_perde.position = -pay
	_perde.size = ekran


## Yanından geçen kül (altta) ve bulut/yıldız tozu (üstte).
func _draw() -> void:
	var renk := Color(0.75, 0.22, 0.2, 0.55).lerp(Color(0.85, 0.88, 1.0, 0.5), smoothstep(0.2, 0.5, ilerleme))
	for z in _izler:
		draw_rect(Rect2(roundf(z.x), roundf(z.y), 2.0, 4.0 + 14.0 * z.z * _tempo), renk)


func _unhandled_input(olay: InputEvent) -> void:
	if olay is InputEventKey and olay.pressed and not olay.echo and olay.physical_keycode == KEY_E:
		besle()


func besle() -> void:
	if not _ac:
		return
	_ac = false
	verilen += 1
	var gaga := _kus.position + Vector2(86.0 if _kus.flip_h else -86.0, -44.0)
	if verilen <= ET_SAYISI:
		var e: Sprite2D = _etler.pop_back()
		var t := create_tween()
		t.tween_property(e, "position", gaga, 0.35).set_trans(Tween.TRANS_QUAD)
		t.tween_callback(e.queue_free)
		_yazi.text = "Kara Kuş doydu, yükseliyor"
	else:
		_yazi.text = "Kam kendi etini verdi. Kuş son gücüyle yükseliyor"
		_perde.color = Color(0.7, 0.05, 0.05, 0.6)
		create_tween().tween_property(_perde, "color:a", 0.0, 0.7)
	_kus.modulate = Color(1.7, 1.6, 1.3)
	create_tween().tween_property(_kus, "modulate", Color.WHITE, 0.4)


func _var() -> void:
	bitti = true
	_perde.color = Color(1.0, 0.93, 0.7, 0.0)
	var t := create_tween()
	t.tween_property(_perde, "color:a", 1.0, 0.8)
	await t.finished
	var veri := get_node_or_null("/root/OyunVerisi")
	if veri != null and veri.gecilen_kat != 0:  # gerçek yolculuk: Kat 3'e iner
		(load("res://scripts/ustkat/ust_kat.gd") as GDScript).set("kusla_gelis", true)
		get_tree().change_scene_to_file("res://scenes/ust_kat.tscn")
		return
	var oda: GDScript = load("res://scripts/deneme/gezi_odasi.gd")
	oda.set("secili", "kat3")
	oda.set("kusla_gelis", true)
	get_tree().call_group("cizim_gezisi", "durak_goster", "kat3")
	get_tree().change_scene_to_file("res://scenes/deneme/gezi_odasi.tscn")
