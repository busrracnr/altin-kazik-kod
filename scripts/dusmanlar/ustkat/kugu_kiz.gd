class_name KuguKiz
extends UstDusman
## Kuğu Kız (Elit, Kat 2): kamı kollarından tutup güreşir. İki vuruşla sıyrılınır; süre dolarsa
## kamı yere çalar. Ölürken kamın yazgısını fısıldar.

const KARELER := preload("res://assets/sprites/kat2/kugu_kiz.tres")
const CIZIM := GeziVarligi.GURES_CIZIMI
const KARE := GeziVarligi.GURES_KARE
const AYAK := GeziVarligi.GURES_AYAK
const TUTMA := 44.0
const SURE := 2.2

var _rakip: KamOyuncu
var _kalan := 0.0
var _bekle := 1.5
var _darbe := 0
var _yon := 1.0
var _gures: Sprite2D


func _init() -> void:
	_gorunum(KARELER, "Kuğu Kız")
	tur = Tur.UCAN
	elit = true
	azami_can = 46
	base_damage = 1.6
	kut_miktari = 10
	hiz = 62.0
	saldiri_bekleme = 1.5
	geri_itilme_gucu = 60.0
	zayifliklar = {Malzeme.BAKIR: 1.5}


func _ai(delta: float) -> void:
	if _rakip == null:
		_bekle = maxf(_bekle - delta, 0.0)
		super._ai(delta)
		return
	velocity = Vector2.ZERO
	if not is_instance_valid(_rakip) or _rakip.olu:
		_ayril(false)
		return
	_kalan -= delta
	var gecen := SURE - _kalan
	_rakip.move_and_collide(Vector2(cos(gecen * 9.0) * 1.3, 0.0))
	move_and_collide((_rakip.global_position + Vector2(-_yon * GeziVarligi.GURES_ARALIGI, 1.0) - global_position).limit_length(260.0 * delta))
	_gures.frame = int(gecen * 11.0) % KARE
	if _kalan <= 0.0:
		_ayril(true)


func _yapay(kam: Node2D, _delta: float) -> void:
	var d := uzaklik(kam)
	if _bekle <= 0.0:
		yaklas(kam, 20.0, 1.25)
		if d < TUTMA and kam is KamOyuncu and not kam.yakali_mi():
			_tut(kam)
		return
	yaklas(kam, 30.0)
	if d < 46.0 and _saldiri_kalan <= 0.0:
		hazirla("kanat", 0.6, 58.0, 3.0)


func _tut(kam: KamOyuncu) -> void:
	_rakip = kam
	_kalan = SURE
	_darbe = 0
	_yon = 1.0 if kam.global_position.x >= global_position.x else -1.0
	kam.yakalan(SURE)
	soz.emit("Kuğu Kız seni tuttu! İki kez vur, sıyrıl.")
	_gures = Sprite2D.new()
	_gures.texture = CIZIM[kam.scene_file_path.contains("erkek")]
	_gures.hframes = KARE
	_gures.flip_h = _yon < 0.0
	_gures.offset = Vector2(_gures.texture.get_width() / float(KARE), _gures.texture.get_height()) * 0.5 - AYAK
	_gures.offset.x *= _yon
	add_child(_gures)
	gorsel.visible = false
	kam.visible = false


func _ayril(yere_cal: bool) -> void:
	if is_instance_valid(_rakip):
		_rakip.visible = true
		_rakip.serbest_birak()
		if yere_cal:
			hasar_ver(_rakip, 4.0)
			_rakip.move_and_collide(Vector2(_yon * 34.0, 0.0))
	_rakip = null
	_bekle = 5.0
	if _gures != null:
		_gures.queue_free()
		_gures = null
	if gorsel != null:
		gorsel.visible = true


func _hasar_alindiginda(miktar: int, kaynak: Vector2) -> void:
	super._hasar_alindiginda(miktar, kaynak)
	_darbe += 1
	if _rakip != null and (_darbe >= 2 or can == 0):
		_ayril(false)


func _oldugunde() -> void:
	soz.emit("Kuğu Kız: \"Senin ağırlığın göğe değil, yere ait.\"")
	super._oldugunde()


func _exit_tree() -> void:
	if _rakip != null and is_instance_valid(_rakip):
		_rakip.visible = true
		_rakip.serbest_birak()
