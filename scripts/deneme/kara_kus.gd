class_name KaraKus
extends Node2D
## Çizim gezisi (SCRUM-32, deneme): Kara Kuş. Yer altı bitince gökten iner (gel), kam E ile binince
## havalanır (kalkti sinyali), Kat 3'te kamı bırakıp gider (birak). Yolun kendisi: kus_yukselisi.gd.
## Düğümün konumu kuşun yerdeki gölgesidir; kuş onun _yukseklik kadar üstünde çizilir.

signal indi
signal kalkti

const CIZIMLER := {
	"bos": preload("res://assets/sprites/yeralti/kara_kus_bos.png"),
	"kadin": preload("res://assets/sprites/yeralti/kara_kus_kadin.png"),
	"erkek": preload("res://assets/sprites/yeralti/kara_kus_erkek.png"),
}
const KARE := 8
## Pençelerin karedeki yeri.
const PENCE := Vector2(130.0, 182.0)
const BINME_MENZILI := 85.0
const YER := 6.0
const GOK := 420.0
const INIS_PAYI := 14.0

var binici: KamOyuncu
## Yerde, binilmeyi bekliyor.
var bekliyor := false
var _yukseklik := GOK
var _zaman := 0.0
var _gorsel: Sprite2D
var _ipucu: Label


## Kuşun çizimi; yükseliş sahnesi de bunu kullanır. Konumu pençelerdir.
static func cizim(ad: String) -> Sprite2D:
	var s := Sprite2D.new()
	s.hframes = KARE
	s.texture = CIZIMLER[ad]
	dondur(s, false)
	return s


## Çizim sola bakar; saga ise aynalanır.
static func dondur(s: Sprite2D, saga: bool) -> void:
	var kare := Vector2(s.texture.get_width() / float(KARE), s.texture.get_height())
	s.flip_h = saga
	s.offset = kare * 0.5 - PENCE
	if saga:
		s.offset.x *= -1.0


static func binici_cizimi(erkek: bool) -> String:
	return "erkek" if erkek else "kadin"


func _ready() -> void:
	add_to_group("etkilesimli")
	z_index = 5  # havadayken her şeyin üstünde; yerdeyken y sırasında
	_gorsel = cizim("bos")
	add_child(_gorsel)
	_ipucu = Label.new()
	_ipucu.add_theme_font_size_override("font_size", 9)
	_ipucu.add_theme_color_override("font_color", Color(1.0, 0.86, 0.42))
	_ipucu.add_theme_color_override("font_outline_color", Color.BLACK)
	_ipucu.add_theme_constant_override("outline_size", 4)
	_ipucu.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_ipucu.size = Vector2(120, 12)
	_ipucu.position = Vector2(-60, 8)
	add_child(_ipucu)


func _physics_process(delta: float) -> void:
	_zaman += delta
	_gorsel.position.y = roundf(-_yukseklik + sin(_zaman * 2.4) * 3.0)
	_gorsel.frame = int(_zaman * (8.0 if bekliyor else 12.0)) % KARE
	if is_instance_valid(binici):
		binici.global_position = global_position
	var kam := get_tree().get_first_node_in_group("oyuncu") as Node2D
	var yakin := kam != null and kam.global_position.distance_to(global_position) < BINME_MENZILI
	_ipucu.text = "" if not bekliyor else "E · Bin" if yakin else "Kara Kuş"
	queue_redraw()


func _draw() -> void:
	# Gölge: yükseldikçe küçülür ve solar.
	var o := 1.0 - 0.9 * clampf(_yukseklik / GOK, 0.0, 1.0)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.32))
	draw_circle(Vector2.ZERO, 46.0 * o, Color(0, 0, 0, 0.38 * o))
	draw_set_transform(Vector2.ZERO)


## Gökten süzülüp hedefe konar.
func _suzul(hedef: Vector2, sure: float) -> void:
	Ses.cal("kus")
	dondur(_gorsel, true)
	position = hedef - Vector2(260.0, 0.0)
	_yukseklik = GOK
	var t := create_tween().set_parallel().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	t.tween_property(self, "position", hedef, sure)
	t.tween_property(self, "_yukseklik", YER, sure)
	await t.finished
	z_index = 0


func gel(hedef: Vector2) -> void:
	await _suzul(hedef, 2.2)
	bekliyor = true
	indi.emit()


func etkilesime_acik_mi() -> bool:
	return bekliyor


## KamOyuncu E tuşunda çağırır: kam biner, kuş ekranın üstünden çıkana dek yükselir.
func etkiles(kam: KamOyuncu) -> void:
	if not bekliyor or kam.olu or kam.yakali_mi():
		return
	bekliyor = false
	Ses.cal("kus")
	_bindir(kam)
	var t := create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	t.tween_property(self, "_yukseklik", GOK, 1.8)
	await t.finished
	kalkti.emit()


## Kam sırtında gelir, hedefte iner; boş kuş uçup gider.
func birak(kam: KamOyuncu, hedef: Vector2) -> void:
	_bindir(kam)
	await _suzul(hedef, 2.4)
	binici = null
	kam.global_position = global_position + Vector2(0.0, 4.0)
	kam.visible = true
	kam.savas_acik = true
	kam.set_physics_process(true)
	_gorsel.texture = CIZIMLER["bos"]
	indi.emit()
	await get_tree().create_timer(0.9).timeout
	z_index = 5
	var t := create_tween().set_parallel().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	t.tween_property(self, "position:x", hedef.x + 300.0, 2.0)
	t.tween_property(self, "_yukseklik", GOK, 2.0)
	await t.finished
	queue_free()


func _bindir(kam: KamOyuncu) -> void:
	binici = kam
	z_index = 5
	kam.velocity = Vector2.ZERO
	kam.visible = false
	kam.savas_acik = false  # havadayken vurmaz
	kam.set_physics_process(false)
	_gorsel.texture = CIZIMLER[binici_cizimi(kam.scene_file_path.contains("erkek"))]


## p'ye en yakın düz yer (halka halka aranır).
static func inis_yeri(p: Vector2, kenar: PackedVector2Array, engeller: Array[PackedVector2Array]) -> Vector2:
	for r in range(0, 700, 8):
		for i in 24:
			var aday := p + Vector2.RIGHT.rotated(TAU * i / 24.0) * r
			if inilir_mi(aday, kenar, engeller):
				return aday
	return p


static func inilir_mi(p: Vector2, kenar: PackedVector2Array, engeller: Array[PackedVector2Array]) -> bool:
	if ArenaAlani._kenara(p, kenar) < INIS_PAYI:
		return false
	for e in engeller:
		if ArenaAlani._kenara(p, e) > -INIS_PAYI:
			return false
	return true
