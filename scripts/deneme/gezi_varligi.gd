class_name GeziVarligi
extends CharacterBody2D
## Çizim gezisi (SCRUM-32, deneme): Kat 2, Kat 3 ve yeraltı çizimlerini oyunda görmek için.
## Gerçek düşman değildir: kama hasar vermez. Gezinir, kam yaklaşınca ona dönüp saldırısını
## oynar; kam vurunca irkilir, VURUS_SAYISI darbede düşer ve biraz sonra yeniden kalkar.

signal dustu

const VURUS_SAYISI := 5
const DIRILME := 3.0
const GORME := 130.0
## Kamın dibine girmez; evinden bu kadar uzaklaşınca peşini bırakır.
const YAKIN := 46.0
const TASMA := 150.0
## Güreş (Kuğu Kız): uzakta sakin durur, bu kadar yaklaşan kamı yakalar.
const YAKALAMA := 52.0
const GURES_SURESI := 2.4
const GURES_BEKLEME := 4.0
const GURES_ARALIGI := 28.0
## İkisinin birlikte çizildiği güreş (12 kare). Kuğu Kız'ın ayağı karenin (66, 132) noktasındadır.
const GURES_CIZIMI := {false: preload("res://assets/sprites/kat2/kugu_gures_kadin.png"), true: preload("res://assets/sprites/kat2/kugu_gures_erkek.png")}
const GURES_KARE := 12
const GURES_AYAK := Vector2(66.0, 132.0)

var ad := ""
## Kapalıysa düşünce yerde kalır (katı bitiren varlık).
var dirilir := true
var kareler: SpriteFrames
var hiz := 34.0
## Gezinirken seçilen hedefler bu noktanın çevresindedir.
var ev := Vector2.ZERO
var gorsel_yukseklik := 0.0
var animator: DusmanAnimatoru
var _hedef := Vector2.ZERO
var _yuru_kalan := 0.0
var _bekle_kalan := 0.0
var _saldiri_kalan := 1.5
var _darbe := 0
var _yatis := 0.0
var guresci := false
var _gures_kalan := 0.0
var _gures_bekle := 0.0
var _gures_darbe := 0
var _gures_yonu := 1.0
var _rakip: KamOyuncu
var _gures_gorseli: Sprite2D


func _ready() -> void:
	add_to_group("tarafsizlar")  # KamOyuncu.vur bu gruba kamdan_darbe ile vurur
	collision_layer = 0
	# Kam "hareketli zemin" sayılıp varlığı sırtında taşımasın.
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	platform_floor_layers = 0
	ev = position
	_hedef = ev
	_saldiri_kalan = randf_range(1.0, 3.5)
	var sekil := CollisionShape2D.new()
	var daire := CircleShape2D.new()
	daire.radius = 12.0
	sekil.shape = daire
	add_child(sekil)
	gorsel_yukseklik = float(kareler.get_meta("boy_piksel"))
	animator = DusmanAnimatoru.new()
	animator.referans_hiz = hiz
	animator.kur(kareler, gorsel_yukseklik)  # 1:1
	add_child(animator)
	var yazi := Label.new()
	yazi.text = ad
	yazi.add_theme_font_size_override("font_size", 8)
	yazi.add_theme_color_override("font_outline_color", Color.BLACK)
	yazi.add_theme_constant_override("outline_size", 3)
	yazi.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	yazi.size = Vector2(120, 12)
	yazi.position = Vector2(-60, 5)
	add_child(yazi)


func _physics_process(delta: float) -> void:
	if _yatis > 0.0:
		_yatis -= delta
		if _yatis <= 0.0:
			_kalk()
		return
	if _rakip != null:
		_gures(delta)
		return
	_gures_bekle = maxf(_gures_bekle - delta, 0.0)
	var bakis := Vector2.ZERO
	velocity = Vector2.ZERO
	_saldiri_kalan -= delta
	if animator.kilit == "":
		var kam := get_tree().get_first_node_in_group("oyuncu") as Node2D
		if kam != null and global_position.distance_to(kam.global_position) < GORME and _goruyor_mu(kam):
			bakis = global_position.direction_to(kam.global_position)
			var d := global_position.distance_to(kam.global_position)
			if guresci:
				if _gures_bekle > 0.0 and d < YAKALAMA + 30.0:
					velocity = -bakis * hiz  # bıraktıktan sonra geri çekilir
				elif _gures_bekle <= 0.0 and d < YAKALAMA and not (kam as KamOyuncu).yakali_mi() and not (kam as KamOyuncu).kaciniyor_mu():
					_yakala(kam as KamOyuncu)
					return
			elif _saldiri_kalan <= 0.0:
				_saldiri_kalan = randf_range(1.8, 3.2)
				animator.yone_bak(bakis)
				animator.oyna("special" if kareler.has_animation("special_asagi") and randf() < 0.5 else "attack")
			elif d < YAKIN - 8.0:
				velocity = -bakis * hiz
			elif d > YAKIN + 14.0 and position.distance_to(ev) < TASMA:
				velocity = bakis * hiz
		else:
			_gezin(delta)
	move_and_slide()
	animator.guncelle(velocity, delta, bakis)


## Kamı kollarından yakalar: yan yana, yüz yüze dururlar.
func _yakala(kam: KamOyuncu) -> void:
	_rakip = kam
	_gures_kalan = GURES_SURESI
	_gures_darbe = 0
	_gures_yonu = 1.0 if kam.global_position.x >= global_position.x else -1.0
	kam.yakalan(GURES_SURESI)
	# İki ayrı çizim yerine birlikte çizilmiş güreş görünür.
	_gures_gorseli = Sprite2D.new()
	_gures_gorseli.texture = GURES_CIZIMI[kam.scene_file_path.contains("erkek")]
	_gures_gorseli.hframes = GURES_KARE
	_gures_gorseli.flip_h = _gures_yonu < 0.0
	var kare := Vector2(_gures_gorseli.texture.get_width() / float(GURES_KARE), _gures_gorseli.texture.get_height())
	_gures_gorseli.offset = kare * 0.5 - GURES_AYAK
	_gures_gorseli.offset.x *= _gures_yonu
	add_child(_gures_gorseli)
	animator.visible = false
	kam.visible = false


## Güreş: ikisi birlikte bir o yana bir bu yana çekişir. Süre bitince ya da kam iki kez
## vurunca ayrılırlar; süreyle biterse kamı savurur.
func _gures(delta: float) -> void:
	if not is_instance_valid(_rakip) or _rakip.olu:
		_ayril(false)
		return
	_gures_kalan -= delta
	var gecen := GURES_SURESI - _gures_kalan
	_rakip.bak(_gures_yonu > 0.0)
	# Hızla değil çarpışarak itilir: ikisi de duvardan geçemez.
	_rakip.move_and_collide(Vector2(cos(gecen * 9.0) * 1.3, 0.0))
	var yer := _rakip.global_position + Vector2(-_gures_yonu * GURES_ARALIGI, 1.0)
	move_and_collide((yer - global_position).limit_length(260.0 * delta))
	_gures_gorseli.frame = int(gecen * 11.0) % GURES_KARE
	if _gures_kalan <= 0.0:
		_ayril(true)


func _ayril(savur: bool) -> void:
	if is_instance_valid(_rakip):
		_rakip.visible = true
		_rakip.serbest_birak()
		if savur:
			_rakip.move_and_collide(Vector2(_gures_yonu * 30.0, 0.0))
	_rakip = null
	_gures_bekle = GURES_BEKLEME
	if _gures_gorseli != null:
		_gures_gorseli.queue_free()
		_gures_gorseli = null
	animator.visible = true


## Arada istinat duvarı varsa (başka yükseklikteyse) kamı görmez.
func _goruyor_mu(kam: Node2D) -> bool:
	var s := PhysicsRayQueryParameters2D.create(global_position, kam.global_position, 1, [get_rid(), (kam as CollisionObject2D).get_rid()])
	return get_world_2d().direct_space_state.intersect_ray(s).is_empty()


func _gezin(delta: float) -> void:
	if _bekle_kalan > 0.0:
		_bekle_kalan -= delta
		return
	_yuru_kalan -= delta
	if _yuru_kalan <= 0.0 or position.distance_to(_hedef) < 5.0:
		_yuru_kalan = randf_range(1.5, 3.0)
		_bekle_kalan = randf_range(0.4, 1.4)
		_hedef = ev + Vector2.RIGHT.rotated(randf() * TAU) * randf_range(15.0, 60.0)
		return
	velocity = position.direction_to(_hedef) * hiz


func kamdan_darbe(_miktar: int, _malzeme: int, kaynak: Vector2) -> void:
	if _yatis > 0.0:
		return
	_darbe += 1
	if _rakip != null:
		_gures_darbe += 1
		if _gures_darbe < 2 and _darbe < VURUS_SAYISI:
			_gures_gorseli.modulate = Color(1.8, 1.8, 1.8)
			create_tween().tween_property(_gures_gorseli, "modulate", Color.WHITE, 0.2)
			return
		_ayril(false)
	animator.yone_bak(global_position.direction_to(kaynak))
	if _darbe >= VURUS_SAYISI:
		_yatis = DIRILME if dirilir else INF
		animator.oyna("death")
		dustu.emit()
	else:
		animator.oyna("hurt")


func _kalk() -> void:
	_darbe = 0
	animator.kur(kareler, gorsel_yukseklik)
	animator.modulate.a = 0.0
	create_tween().tween_property(animator, "modulate:a", 1.0, 0.4)
