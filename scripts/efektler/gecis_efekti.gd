class_name GecisEfekti
extends CanvasLayer
## Kapı ve oda geçişi (assets/efektler/gecis_efekt.tres). Yalnızca kapılarda oynar;
## Oba'ya dönüş, Geri ve menü yolları efektsiz sade() ile geçer.
##
## Sıra: KAPANIYOR (sayfa ekranı örter) → DEGISIYOR (ekran tamamen örtülüyken değişim)
## → ACILIYOR (sayfa çekilir) → düğüm kendini siler.
## Kök pencerenin çocuğudur; sahne değişse de yaşar, autoload gerektirmez.
##
## Kilit: aynı anda tek geçiş olur. Sürerken gelen istek false döner, hiçbir şey değişmez.
## Ekran örtülene ve değişim bitene kadar tuş ve fare girdisi de yutulur.
##
##   GecisEfekti.sahneye(get_tree(), yol)   kapıdan başka sahneye (Oba kapısı → Kat 1)
##   GecisEfekti.odaya(get_tree(), islev)   ekran örtülüyken islev'i çağırır
##   GecisEfekti.sade(get_tree(), yol)      efektsiz, anında sahne değişimi

enum Asama { KAPANIYOR, DEGISIYOR, ACILIYOR }

const KARELER := preload("res://assets/efektler/gecis_efekt.tres")
const DUGUM := "GecisEfekti"
const KATMAN := 110
const ILK := 2
## Bu kareler arasında sayfa ekranı tamamen örter.
const KAPALI_ILK := 13
const KAPALI_SON := 22
const SON := 46
const FPS := 40.0
## Yeni sahne bu sürede gelmezse örtü yine de açılır.
const ZAMAN_ASIMI := 5.0

var asama := Asama.KAPANIYOR
var _kare := float(ILK)
var _yol := ""
var _degistir := Callable()
var _gorsel: TextureRect
## Son sade geçişin karesi: aynı anda gelen ikinci istek onun üstüne yazmasın.
static var _sade_kare := -10


static func suruyor(agac: SceneTree) -> bool:
	return agac.has_meta(DUGUM) and is_instance_valid(agac.get_meta(DUGUM))


## Ekran örtülüyor ya da oda / sahne değişiyor: kam bu sürede yürümesin.
static func girdi_kapali_mi(agac: SceneTree) -> bool:
	return suruyor(agac) and (agac.get_meta(DUGUM) as GecisEfekti).asama != Asama.ACILIYOR


## Kapı efektiyle sahne değiştirir.
## Geçiş sürüyorsa ya da sahne yoksa false.
static func sahneye(agac: SceneTree, yol: String) -> bool:
	if not ResourceLoader.exists(yol):
		push_error("Geçilecek sahne yok: " + yol)
		return false
	var g := _baslat(agac)
	if g == null:
		return false
	g._yol = yol
	return true


## Efektsiz geçiş; kilit bırakmaz. Kapı efekti ekranı örterken ya da oda değişirken false
## döner; yalnızca açılıyorsa efekt kaldırılır ve hemen geçilir.
## true dönünce çağıran sahne ağaçtan çıkmıştır: sonrasında get_tree() / get_node() kullanma.
static func sade(agac: SceneTree, yol: String) -> bool:
	if not ResourceLoader.exists(yol):
		push_error("Geçilecek sahne yok: " + yol)
		return false
	if _sade_surer():
		return false
	if suruyor(agac):
		var g: GecisEfekti = agac.get_meta(DUGUM)
		if g.asama != Asama.ACILIYOR:
			return false
		g._kapat()
	var hata := agac.change_scene_to_file(yol)
	if hata != OK:
		push_error("Sahneye geçilemedi (hata %d): %s" % [hata, yol])
		return false
	_sade_kare = Engine.get_process_frames()
	return true


static func _sade_surer() -> bool:
	return Engine.get_process_frames() - _sade_kare <= 1


static func odaya(agac: SceneTree, islev: Callable) -> bool:
	var g := _baslat(agac)
	if g == null:
		return false
	g._degistir = islev
	return true


static func _baslat(agac: SceneTree) -> GecisEfekti:
	if suruyor(agac) or _sade_surer():
		return null
	var g := GecisEfekti.new()
	g.name = DUGUM
	g.layer = KATMAN
	g.process_mode = Node.PROCESS_MODE_ALWAYS
	agac.set_meta(DUGUM, g)
	g._gorseli_kur()
	agac.root.add_child.call_deferred(g)
	return g


func _gorseli_kur() -> void:
	_gorsel = TextureRect.new()
	_gorsel.name = "Gorsel"
	_gorsel.set_anchors_preset(Control.PRESET_FULL_RECT)
	_gorsel.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_gorsel.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_gorsel.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_gorsel.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_gorsel)
	_kareyi_goster()


func _kareyi_goster() -> void:
	_gorsel.texture = KARELER.get_frame_texture("oyna", clampi(int(_kare), 0, SON))


func _process(delta: float) -> void:
	# Yükleme takılması kareleri atlatmasın.
	var adim := minf(delta, 0.05) * FPS
	match asama:
		Asama.KAPANIYOR:
			_kare = minf(_kare + adim, KAPALI_ILK)
			_kareyi_goster()
			if _kare >= KAPALI_ILK:
				asama = Asama.DEGISIYOR
				_degisimi_yap()
		Asama.ACILIYOR:
			_kare += adim
			_kareyi_goster()
			if _kare >= SON:
				_kapat()


func _degisimi_yap() -> void:
	# Örtülü kare ekrana çizilsin, sonra değişsin.
	await get_tree().process_frame
	await get_tree().process_frame
	if _yol != "":
		var eski := get_tree().current_scene
		var hata := get_tree().change_scene_to_file(_yol)
		if hata != OK:
			push_error("Sahneye geçilemedi (hata %d): %s" % [hata, _yol])
		else:
			var bitis := Time.get_ticks_msec() + int(ZAMAN_ASIMI * 1000.0)
			while Time.get_ticks_msec() < bitis:
				await get_tree().process_frame
				var yeni := get_tree().current_scene
				if yeni != null and yeni != eski and yeni.is_node_ready():
					break
	elif _degistir.is_valid():
		_degistir.call()
	await get_tree().process_frame
	_kare = KAPALI_SON
	_gorsel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	asama = Asama.ACILIYOR


func _kapat() -> void:
	set_process(false)
	get_tree().remove_meta(DUGUM)
	queue_free()


func _input(event: InputEvent) -> void:
	if asama != Asama.ACILIYOR and not event is InputEventMouseMotion:
		get_viewport().set_input_as_handled()
