class_name KosuTozu
extends Node2D
## Koşarken ayak tabanından çıkan kısa ömürlü toz ve yaprak parçacıkları.
## Ebeveyni (CharacterBody2D) izler: hızı esik'i geçince hareketin tersine savurur, hızı
## atilma_hizi'nı geçince (atılma, hücum) ikinci, yoğun kaynak da açılır. Durunca kesilir,
## ışınlanınca (oda değişimi) havadaki parçacıklar silinir. Ebeveynle birlikte sahneden çıkar.

const TOZ: Array[Color] = [Color(0.86, 0.79, 0.64), Color(0.70, 0.62, 0.48), Color(0.96, 0.91, 0.78)]
const YAPRAK := Color(0.45, 0.58, 0.27)
const SU: Array[Color] = [Color(0.62, 0.85, 0.88), Color(0.40, 0.66, 0.72)]
## Bir fizik karesinde bundan uzağa giden ebeveyn yürümemiş, ışınlanmıştır.
const ISINLANMA := 40.0

## Bu hızın altında toz çıkmaz (px/sn).
var esik := 20.0
var atilma_hizi := 260.0
var yogunluk := 1.0

var _adim: CPUParticles2D
var _atilma: CPUParticles2D
var _govde: CharacterBody2D
var _onceki := Vector2.INF
var _suda := false


static func ekle(govde: CharacterBody2D, ayak := Vector2.ZERO, yogunluk_ := 1.0, atilma_hizi_ := 260.0) -> KosuTozu:
	var t := KosuTozu.new()
	t.name = "KosuTozu"
	t.position = ayak
	t.yogunluk = yogunluk_
	t.atilma_hizi = atilma_hizi_
	govde.add_child(t)
	govde.move_child(t, 0)  # gövde görselinin arkasında çizilsin
	return t


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_govde = get_parent() as CharacterBody2D
	_adim = _kaynak("Adim", maxi(roundi(18 * yogunluk), 5), 0.5, 34.0)
	_atilma = _kaynak("Atilma", maxi(roundi(30 * yogunluk), 10), 0.55, 70.0)
	_renk_ver(false)


func _kaynak(ad: String, adet: int, omur: float, hiz: float) -> CPUParticles2D:
	var p := CPUParticles2D.new()
	p.name = ad
	p.emitting = false
	p.amount = adet
	p.lifetime = omur
	p.local_coords = false  # toz yerde kalır, kamla sürüklenmez
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = Vector2(5, 1.5)
	p.spread = 32.0
	p.gravity = Vector2(0, -14)
	p.initial_velocity_min = hiz * 0.5
	p.initial_velocity_max = hiz
	p.damping_min = 30.0
	p.damping_max = 60.0
	# Dokusuz parçacık 1 pikseldir; tam sayı boylar pikseli keskin tutar.
	p.scale_amount_min = 2.0
	p.scale_amount_max = 4.0
	var sonme := Gradient.new()
	sonme.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CONSTANT
	sonme.offsets = PackedFloat32Array([0.0, 0.45, 0.75])
	sonme.colors = PackedColorArray([Color(1, 1, 1, 0.95), Color(1, 1, 1, 0.7), Color(1, 1, 1, 0.35)])
	p.color_ramp = sonme
	add_child(p)
	return p


func _renk_ver(suda: bool) -> void:
	_suda = suda
	var renkler: Array[Color] = SU.duplicate() if suda else TOZ.duplicate()
	if not suda:
		renkler.append(YAPRAK)
	var g := Gradient.new()
	g.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CONSTANT
	var yerler := PackedFloat32Array()
	for i in renkler.size():
		yerler.append(float(i) / renkler.size())
	g.offsets = yerler
	g.colors = PackedColorArray(renkler)
	for p in [_adim, _atilma]:
		p.color_initial_ramp = g


func _physics_process(_delta: float) -> void:
	if _govde == null:
		return
	var yer := _govde.global_position
	if _onceki.is_finite() and yer.distance_to(_onceki) > ISINLANMA:
		temizle()
	_onceki = yer
	var h: float = _govde.velocity.length() if _govde.is_physics_processing() else 0.0
	var kosuyor: bool = h > esik and not ("olu" in _govde and _govde.olu)
	if kosuyor:
		var suda: bool = "zemin_carpani" in _govde and _govde.zemin_carpani < 1.0
		if suda != _suda:
			_renk_ver(suda)
		var geri := -_govde.velocity / h
		_adim.direction = geri
		_atilma.direction = geri
	_adim.emitting = kosuyor
	_atilma.emitting = kosuyor and h > atilma_hizi


func toz_cikiyor_mu() -> bool:
	return _adim.emitting


func yogun_mu() -> bool:
	return _atilma.emitting


## Havadaki parçacıkları da siler (oda / sahne geçişi).
func temizle() -> void:
	for p in [_adim, _atilma]:
		p.restart()
		p.emitting = false
