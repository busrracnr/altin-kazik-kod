class_name TarafsizVarlik
extends CharacterBody2D
## Tarafsız varlıklar: Örek, Ak Geyik, Yayuçı ruhu. Düşman sayılmazlar ("dusmanlar"
## grubunda değiller); oda temizlenmesini beklemezler.
##
## Kural kancaları (tasarım dokümanı):
##   - Kam vurursa terazi Kara'ya kayar (her darbe değil, varlık başına bir kez −5).
##   - Örek gümüşle vurulursa huzura erer: küçük Kut ödülü.
##   - Bars (Pars) Yılı: tarafsız varlıklar saldırgandır (kama yürür, değince vurur).
##   - Tavışgan (Tavşan) Yılı: saldırı işlemez, hasar almaz (dokunulmaz).
## CIZIMLER'de karesi olan tür kendi çizimiyle görünür; olmayan yer tutucu şekillerle çizilir.

signal oldu(varlik: TarafsizVarlik)
signal huzura_erdi(varlik: TarafsizVarlik)

## KISRAK: Yedi Kurt Koşusu'nda kurtların kovaladığı gök kısrağı.
enum Tur { OREK, AK_GEYIK, YAYUCI, KISRAK }

const KUT_SAHNESI := preload("res://scenes/toplanabilir/kut.tscn")
const TERAZI_DARBE := -5
## Vurulunca görünen söz: seçimin bedelini söylemez.
const DARBE_SOZU := {Tur.OREK: "…ah…", Tur.AK_GEYIK: "Geyik ürperdi", Tur.YAYUCI: "Işık titredi", Tur.KISRAK: "Kısrak kişnedi"}

## Deneme (SCRUM-32): PixelLab ile çizilen varlıklar. yeni_cizim false: yer tutucu şekiller.
const CIZIMLER := {
	Tur.OREK: preload("res://assets/sprites/kat1/yeni/orek.tres"),
	Tur.AK_GEYIK: preload("res://assets/sprites/kat1/yeni/ak_geyik.tres"),
	Tur.YAYUCI: preload("res://assets/sprites/kat1/yeni/yayuci.tres"),
	Tur.KISRAK: preload("res://assets/sprites/kat1/yeni/gok_kisragi.tres"),
}
static var yeni_cizim := true

@export var tur: Tur = Tur.OREK
@export var azami_can := 8
## true: yerinden kıpırdamaz (Kıyand odasında ağaca bağlı geyik).
@export var bagli := false
@export var hiz := 22.0

var can := 0
var olu := false
## Bağlıysa ipin gittiği nokta (dünya koordinatı).
var ip_ucu := Vector2.INF
var _kamdan_vuruldu := false
var saldirgan := false
var _gezinme_hedefi := Vector2.ZERO
var _gezinme_kalan := 0.0
var _saldiri_kalan := 0.0
var _inleme_kalan := 3.0
var _yazi: Label
var _zaman := 0.0
## Çizimi olan türün görseli (yoksa null: _draw yer tutucuyu çizer).
var animator: DusmanAnimatoru
var _boy := 0.0


func _ready() -> void:
	add_to_group("tarafsizlar")
	can = azami_can
	_gezinme_hedefi = global_position
	var sekil := CollisionShape2D.new()
	var daire := CircleShape2D.new()
	daire.radius = 9.0 if tur in [Tur.AK_GEYIK, Tur.KISRAK] else 6.0
	sekil.shape = daire
	add_child(sekil)
	# Kamı itip yolunu kesmesinler: yalnızca dünyaya (duvarlara) çarpsınlar.
	collision_layer = 0
	# Kam "hareketli zemin" sayılıp varlığı sırtında taşımasın.
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	platform_floor_layers = 0
	saldirgan = _yil_mi("YIL_BARS") and not bagli and tur != Tur.KISRAK
	_yazi = Label.new()
	_yazi.add_theme_font_size_override("font_size", 7)
	_yazi.add_theme_color_override("font_outline_color", Color.BLACK)
	_yazi.add_theme_constant_override("outline_size", 3)
	_yazi.position = Vector2(-16, -36)
	_yazi.modulate.a = 0.0
	_gorseli_kur()
	CanBari.ekle(self, -(_boy if animator != null else 34.0), 28 if tur in [Tur.AK_GEYIK, Tur.KISRAK] else 20, true)
	add_child(_yazi)


func _gorseli_kur() -> void:
	if not yeni_cizim or not CIZIMLER.has(tur):
		return
	var kareler: SpriteFrames = CIZIMLER[tur]
	_boy = float(kareler.get_meta("boy_piksel"))
	animator = DusmanAnimatoru.new()
	animator.name = "Gorsel"
	# Ağır gezinirler: düşman eşikleriyle hiç yürümüş sayılmazlardı.
	animator.hareket_esigi = 4.0
	animator.durma_esigi = 2.0
	animator.referans_hiz = hiz
	animator.kur(kareler, _boy)  # 1:1
	add_child(animator)
	_yazi.position.y = -_boy - 22.0


func _physics_process(delta: float) -> void:
	if olu:
		return
	_zaman += delta
	_saldiri_kalan = maxf(_saldiri_kalan - delta, 0.0)
	if bagli:
		velocity = Vector2.ZERO
	elif saldirgan:
		var kam := _kam()
		if kam != null:
			velocity = global_position.direction_to(kam.global_position) * hiz * 2.0
			if global_position.distance_to(kam.global_position) < 14.0 and _saldiri_kalan <= 0.0:
				_saldiri_kalan = 1.0
				kam.hasar_al(1, global_position)
	else:
		_gezin(delta)
	move_and_slide()
	if animator != null:
		animator.guncelle(velocity, delta)
	if tur == Tur.OREK:
		_inleme_kalan -= delta
		if _inleme_kalan <= 0.0:
			_inleme_kalan = randf_range(3.0, 5.0)
			_yazi_goster("…ııhh…")
	queue_redraw()


func _gezin(delta: float) -> void:
	_gezinme_kalan -= delta
	if _gezinme_kalan <= 0.0 or global_position.distance_to(_gezinme_hedefi) < 4.0:
		_gezinme_kalan = randf_range(1.5, 3.0)
		_gezinme_hedefi = global_position + Vector2.RIGHT.rotated(randf() * TAU) * randf_range(20.0, 50.0)
	velocity = global_position.direction_to(_gezinme_hedefi) * hiz


## Kam vurdu (KamOyuncu.vur çağırır).
func kamdan_darbe(miktar: int, malzeme: int, _kaynak: Vector2) -> void:
	if olu:
		return
	if _yil_mi("YIL_TAVISGAN"):
		_yazi_goster("Dokunulmaz")
		return
	if tur == Tur.OREK and malzeme == Dusman.Malzeme.GUMUS:
		_huzura_er()
		return
	var v := _veri()
	if not _kamdan_vuruldu and v != null and v.has_method("terazi_kaydir"):
		v.terazi_kaydir(TERAZI_DARBE)
	_kamdan_vuruldu = true
	_yazi_goster(str(DARBE_SOZU[tur]))
	yaralan(miktar)


## Kam dışı hasar (ör. Kıyand geyiği ısırır): teraziyi etkilemez.
func yaralan(miktar: int) -> void:
	if olu or miktar <= 0:
		return
	if _yil_mi("YIL_TAVISGAN") and not tur in [Tur.AK_GEYIK, Tur.KISRAK]:
		return
	can = maxi(can - miktar, 0)
	modulate = Color(2, 1.2, 1.2)
	create_tween().tween_property(self, "modulate", Color.WHITE, 0.15)
	if can == 0:
		_ol()
	elif animator != null and animator.kilit == "":
		animator.oyna("hurt")


func can_orani() -> float:
	return float(can) / float(azami_can) if azami_can > 0 else 0.0


func _huzura_er() -> void:
	olu = true
	_kut_birak(2)
	huzura_erdi.emit(self)
	_yazi_goster("Huzura erdi")
	var tw := create_tween()
	if animator != null:  # ruh ışığa karışıp dağılsın
		animator.oyna("death")
		queue_redraw()
		tw.tween_interval(0.8)
	tw.tween_property(self, "modulate:a", 0.0, 0.8)
	tw.tween_callback(queue_free)


func _ol() -> void:
	olu = true
	if tur == Tur.YAYUCI:
		_kut_birak(3)  # Kut taşıyan ruh
	elif _kamdan_vuruldu:
		_kut_birak(2)
	oldu.emit(self)
	var tw := create_tween()
	if animator != null:  # yere uzansın, biraz yatsın, sonra solsun
		animator.oyna("death")
		queue_redraw()
		tw.tween_interval(1.4)
	tw.tween_property(self, "modulate:a", 0.0, 0.4)
	tw.tween_callback(queue_free)


func _kut_birak(miktar: int) -> void:
	var parent := get_parent()
	if parent == null:
		return
	var k: Kut = KUT_SAHNESI.instantiate()
	k.miktar = miktar
	k.position = position
	parent.add_child.call_deferred(k)


func _yazi_goster(metin: String) -> void:
	if _yazi == null:
		return
	_yazi.text = metin
	_yazi.modulate.a = 1.0
	var tw := create_tween()
	tw.tween_interval(0.8)
	tw.tween_property(_yazi, "modulate:a", 0.0, 0.6)


func _kam() -> Node2D:
	for o in get_tree().get_nodes_in_group("oyuncu"):
		if o is Node2D and not ("olu" in o and o.olu):
			return o
	return null


func _veri() -> Node:
	return get_node_or_null("/root/OyunVerisi")


func _yil_mi(sabit: String) -> bool:
	var v := _veri()
	if v == null or not v.has_method("yil_mi"):
		return false
	var harita: Dictionary = v.get_script().get_script_constant_map()
	return harita.has(sabit) and v.yil_mi(int(harita[sabit]))


func _draw() -> void:
	if animator != null:
		if olu:
			return
		if bagli and ip_ucu != Vector2.INF:
			_ip_ciz(Vector2(0, -_boy * 0.55))
		if saldirgan:
			draw_circle(Vector2(0, -_boy - 13.0), 2.0, Color(1, 0.2, 0.2))
		return
	match tur:
		Tur.OREK:
			# Soluk, yarı saydam ölü ruhu.
			var dalga := sin(_zaman * 3.0) * 1.5
			draw_circle(Vector2(0, -16 + dalga), 6.0, Color(0.8, 0.85, 0.95, 0.45))
			draw_rect(Rect2(-5, -12 + dalga, 10, 12), Color(0.8, 0.85, 0.95, 0.35))
			draw_circle(Vector2(-2, -17 + dalga), 1.0, Color(0.1, 0.1, 0.15, 0.8))
			draw_circle(Vector2(2, -17 + dalga), 1.0, Color(0.1, 0.1, 0.15, 0.8))
		Tur.AK_GEYIK, Tur.KISRAK:
			var ak := Color(0.96, 0.95, 0.9) if tur == Tur.AK_GEYIK else Color(0.72, 0.84, 1.0)
			draw_rect(Rect2(-11, -16, 20, 8), ak)              # gövde
			draw_rect(Rect2(-9, -8, 2, 8), ak)                 # bacaklar
			draw_rect(Rect2(5, -8, 2, 8), ak)
			draw_rect(Rect2(7, -24, 4, 9), ak)                 # boyun
			draw_rect(Rect2(8, -27, 7, 4), ak)                 # baş
			if tur == Tur.AK_GEYIK:
				draw_line(Vector2(10, -27), Vector2(7, -35), Color(0.85, 0.75, 0.5), 1.0)
				draw_line(Vector2(12, -27), Vector2(15, -35), Color(0.85, 0.75, 0.5), 1.0)
			else:  # yele ve kuyruk
				draw_line(Vector2(7, -25), Vector2(5, -15), Color(0.95, 0.97, 1.0), 2.0)
				draw_line(Vector2(-11, -15), Vector2(-15, -5), Color(0.95, 0.97, 1.0), 2.0)
			if bagli and ip_ucu != Vector2.INF:
				_ip_ciz(Vector2(8, -19))
		Tur.YAYUCI:
			var n := 0.75 + 0.25 * sin(_zaman * 5.0)
			draw_circle(Vector2(0, -14), 7.0 * n, Color(0.5, 0.8, 1.0, 0.3))
			draw_circle(Vector2(0, -14), 3.0, Color(0.85, 0.95, 1.0))
	if saldirgan:
		draw_circle(Vector2(0, -26), 1.5, Color(1, 0.2, 0.2))


## Bağlı varlığın boynundan ip_ucu noktasına sarkan ip.
func _ip_ciz(boyun: Vector2) -> void:
	var uc := to_local(ip_ucu)
	draw_polyline(PackedVector2Array([boyun, (boyun + uc) * 0.5 + Vector2(0, 5), uc]), Color(0.72, 0.56, 0.36), 1.5)
