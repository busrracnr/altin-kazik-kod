extends CanvasLayer
## Telefon ve tablet için ekrandaki kontroller (autoload: Dokunmatik). Solda yürüme kolu, sağda VUR
## ve E düğmeleri. Klavyeyle aynı olayları üretir: move_* eylemleri, Boşluk ve E tuşları; oyunun geri
## kalanı dokunmatikten habersizdir. Bilgisayarda görünmez.
## Kol yerinde sabittir. Yanındaki kilide basınca kam son yöne kendiliğinden yürür; kilide ya da
## kola yeniden dokununca durur.
## Bilgisayarda denemek için: ALTIN_DOKUNMATIK=1 ortam değişkeni.

const KOL_DOKU := preload("res://assets/arayuz/dokunmatik/kol.png")
const VUR_DOKU := preload("res://assets/arayuz/dokunmatik/vur.png")
const E_DOKU := preload("res://assets/arayuz/dokunmatik/e.png")
const KILIT_DOKU := preload("res://assets/arayuz/dokunmatik/kilit.png")
const EN_AZ := Vector2i(640, 360)
const KOL_YARICAP := 38.0
const OLU_BOLGE := 0.2
## Kolun bu kadar yakınına dokunmak onu tutar.
const KOL_ERISIM := 92.0
const YONLER := {"move_left": Vector2.LEFT, "move_right": Vector2.RIGHT, "move_up": Vector2.UP, "move_down": Vector2.DOWN}

var acik := false
var _gorunur := false
var _vur_var := false
## Ayarlar açıkken kontroller örnek olarak görünür.
var onizleme := false
## Yanında etkileşilecek bir şey var: E düğmesi parlar.
var _e_parla := false
var _t := 0.0
var _cizim: Control
var _kol_parmak := -1
var _kol_merkez := Vector2.ZERO
var _kol := Vector2.ZERO
var _son_yon := Vector2.ZERO
var _kilitli := false
## parmak -> "vur" / "e" / "kilit"
var _basili := {}
## Dokunmadan türetilen fare olayı da bizim düğmemize mi ait?
var _fare_bizim := false
## Görünen arayüz düğmelerinin yerleri (yarım saniyede bir tazelenir): kontroller üstlerine binmez.
var _butonlar: Array[Rect2] = []
var _buton_sayaci := 0.0


func _ready() -> void:
	layer = 90
	process_mode = Node.PROCESS_MODE_ALWAYS
	acik = OS.has_feature("mobile") or (OS.has_feature("web") and DisplayServer.is_touchscreen_available()) or OS.has_environment("ALTIN_DOKUNMATIK")
	set_process(false)
	set_process_input(false)
	if acik:
		ac()
	_cizim = Control.new()
	_cizim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cizim.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_cizim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_cizim.draw.connect(_ciz)
	_cizim.visible = false
	add_child(_cizim)


func ac() -> void:
	acik = true
	set_process(true)
	set_process_input(true)
	var pencere := get_tree().root
	if not pencere.size_changed.is_connected(_ekrani_doldur):
		pencere.size_changed.connect(_ekrani_doldur)
	_ekrani_doldur()


## Tam kat büyütme, 640×360'ın katı olmayan ekranlarda (ör. 2712×1220) kenarları siyah bırakır.
## Kat aynı kalır (pikseller net), görünen alan ekrana göre genişler: 2712×1220 -> 3 kat, 904×406.
func _ekrani_doldur() -> void:
	var pencere := get_tree().root
	var e := pencere.size
	var kat := maxi(mini(e.x / EN_AZ.x, e.y / EN_AZ.y), 1)
	var alan := Vector2i(maxi(e.x / kat, EN_AZ.x), maxi(e.y / kat, EN_AZ.y))
	if pencere.content_scale_size != alan:
		pencere.content_scale_size = alan


## Kontroller yalnızca kam yürüyebilirken görünür; menüde, kart ve seçim panellerinde ekran boş kalır.
func _boy() -> float:
	return Ayarlar.kontrol_boyu


func _process(delta: float) -> void:
	_t += delta
	_buton_sayaci -= delta
	if _buton_sayaci <= 0.0:
		_buton_sayaci = 0.5
		_butonlari_tara()
	var g := false
	_vur_var = false
	_e_parla = false
	if onizleme:
		_vur_var = true
		_cizim.visible = true
		_gorunur = false
		_cizim.queue_redraw()
		return
	if not get_tree().paused:
		if get_tree().get_first_node_in_group("dokunmatik_ister") != null:
			g = true
		else:
			var kam := get_tree().get_first_node_in_group("oyuncu") as KamOyuncu
			if kam != null and not kam.girdi_kilitli():
				g = true
				_vur_var = kam.savas_acik
				_e_parla = kam.yakindaki_etkilesim() != null
		var s := get_tree().current_scene
		if s != null and s.has_method("yakindaki"):
			_e_parla = s.yakindaki() != ""
	if g != _gorunur or _cizim.visible != g:
		_gorunur = g
		_cizim.visible = g
		if not g:
			_hepsini_birak()
	if g:
		_cizim.queue_redraw()


func _notification(ne: int) -> void:
	if ne == NOTIFICATION_WM_GO_BACK_REQUEST:  # Android geri tuşu = Esc; ana menüde çıkış
		var s := get_tree().current_scene
		if s != null and s.scene_file_path == str(ProjectSettings.get_setting("application/run/main_scene")):
			get_tree().quit()
			return
		for basili in [true, false]:
			var o := InputEventAction.new()
			o.action = "ui_cancel"
			o.pressed = basili
			Input.parse_input_event(o)
	elif ne == NOTIFICATION_APPLICATION_FOCUS_OUT or ne == NOTIFICATION_APPLICATION_PAUSED:
		_hepsini_birak()


## Çentik ve yuvarlak köşelerin dışında kalan alan (görünen alanın koordinatında).
func _alan() -> Rect2:
	var e := _cizim.size
	var pencere := Vector2(DisplayServer.window_get_size())
	var alan := Rect2(Vector2.ZERO, e)
	if OS.has_feature("mobile") and pencere.x > 0.0 and pencere.y > 0.0:
		var g := DisplayServer.get_display_safe_area()
		var o := e / pencere
		alan = Rect2(Vector2(g.position) * o, Vector2(g.size) * o).intersection(alan)
	return alan.grow(-4.0)


func _vur_yeri() -> Vector2:
	return _alan().end - Vector2(56, 58) * _boy()


## Atılma düğmesi, VUR'un üstünde.
func _atil_yeri() -> Vector2:
	return _vur_yeri() + Vector2(6, -88) * _boy()


func _e_yeri() -> Vector2:
	return _uste_cek(_alan().end - Vector2(142, 38) * _boy(), 34.0 * _boy())


func _kol_yeri() -> Vector2:
	var a := _alan()
	return _uste_cek(Vector2(a.position.x + 66.0 * _boy(), a.end.y - 62.0 * _boy()), 48.0 * _boy())


func _kilit_yeri() -> Vector2:
	return _kol_yeri() + Vector2(68, -48) * _boy()


## Altında arayüz düğmesi varsa kontrol onun üstüne kayar.
func _uste_cek(p: Vector2, r: float) -> Vector2:
	for b in _butonlar:
		if b.intersects(Rect2(p - Vector2(r, r), Vector2(r, r) * 2.0)):
			p.y = b.position.y - r - 4.0
	return p


func _butonlari_tara() -> void:
	_butonlar.clear()
	for b in get_tree().root.find_children("*", "BaseButton", true, false):
		if (b as BaseButton).is_visible_in_tree():
			_butonlar.append((b as BaseButton).get_global_rect())


## Bu noktaya dokunmak hangi kontrolü çalıştırır? ("": hiçbiri, dokunuş oyuna / arayüze geçer)
func _neresi(p: Vector2) -> String:
	if not _gorunur:
		return ""
	if _vur_var and p.distance_to(_vur_yeri()) < 56.0 * _boy():
		return "vur"
	if _vur_var and p.distance_to(_atil_yeri()) < 34.0 * _boy():
		return "atil"
	if p.distance_to(_e_yeri()) < 36.0 * _boy():
		return "e"
	if p.distance_to(_kilit_yeri()) < 28.0 * _boy():
		return "kilit"
	if p.distance_to(_kol_yeri()) < KOL_ERISIM * _boy() and not _buton_var_mi(p):
		return "kol"
	return ""


func _buton_var_mi(p: Vector2) -> bool:
	_butonlari_tara()
	return _butonlar.any(func(b: Rect2) -> bool: return b.has_point(p))


func _input(olay: InputEvent) -> void:
	if olay is InputEventMouse and olay.device == InputEvent.DEVICE_ID_EMULATION:
		# Aynı dokunuşun fare kopyası: kontrole aitse arkadaki arayüze geçmesin.
		if olay is InputEventMouseButton and olay.pressed:
			_fare_bizim = _neresi(olay.position) != ""
		if _fare_bizim:
			get_viewport().set_input_as_handled()
	elif olay is InputEventScreenTouch:
		if olay.pressed:
			_dokundu(olay.index, olay.position)
		else:
			_birakti(olay.index)
			_isaretciyi_uzaklastir()
	elif olay is InputEventScreenDrag and olay.index == _kol_parmak:
		_kolu_cek(olay.position)
		get_viewport().set_input_as_handled()


## Parmak kalkınca fare işaretçisi son dokunulan yerde kalır; o düğmenin açıklama baloncuğu açılır
## ve ilk geri tuşunu yutar. Dokunuş işlendikten sonra işaretçi ekranın dışına alınır.
func _isaretciyi_uzaklastir() -> void:
	await get_tree().process_frame
	if not _basili.is_empty() or _kol_parmak != -1:
		return
	var o := InputEventMouseMotion.new()
	o.position = Vector2(-500, -500)
	o.global_position = o.position
	Input.parse_input_event(o)


func _dokundu(parmak: int, p: Vector2) -> void:
	match _neresi(p):
		"kol":
			if _kol_parmak != -1:
				return
			_kol_parmak = parmak
			_kilitli = false
			_kol_merkez = _kol_yeri()
			_kolu_cek(p)
		"vur":
			_basili[parmak] = "vur"
			_tus(KEY_SPACE)
		"atil":
			_basili[parmak] = "atil"
			_tus(KEY_SHIFT)
		"e":
			_basili[parmak] = "e"
			_tus(KEY_E)
		"kilit":
			_basili[parmak] = "kilit"
			_kilidi_cevir()
		_:
			return
	get_viewport().set_input_as_handled()


func _birakti(parmak: int) -> void:
	_basili.erase(parmak)
	if parmak == _kol_parmak:
		_kol_parmak = -1
		_kol = _son_yon if _kilitli else Vector2.ZERO
		_yonu_yaz()


## Yürürken ya da kolu bıraktıktan sonra basılabilir. Hiç yürünmediyse yön yoktur, kilit tutmaz.
func _kilidi_cevir() -> void:
	_kilitli = not _kilitli and _son_yon != Vector2.ZERO
	if _kol_parmak == -1:
		_kol = _son_yon if _kilitli else Vector2.ZERO
		_yonu_yaz()


func _hepsini_birak() -> void:
	_basili.clear()
	_kilitli = false
	_son_yon = Vector2.ZERO
	_kol_parmak = -1
	_kol = Vector2.ZERO
	_yonu_yaz()


func _kolu_cek(p: Vector2) -> void:
	var f := p - _kol_merkez
	_kol = (f / (KOL_YARICAP * _boy())).limit_length(1.0)
	if _kol.length() < OLU_BOLGE:
		_kol = Vector2.ZERO
	else:
		_son_yon = _kol.normalized()
	_yonu_yaz()


func _yonu_yaz() -> void:
	for y: String in YONLER:
		var guc := maxf(_kol.dot(YONLER[y]), 0.0)
		if guc > 0.0:
			Input.action_press(y, guc)
		elif Input.is_action_pressed(y):
			Input.action_release(y)


func _tus(kod: Key) -> void:
	for basili in [true, false]:
		var o := InputEventKey.new()
		o.keycode = kod
		o.physical_keycode = kod
		o.pressed = basili
		Input.parse_input_event(o)


## Dokuyu merkezine göre, ayardaki boyda basar.
func _doku(doku: Texture2D, yer: Vector2, renk: Color) -> void:
	var b := (doku.get_size() * _boy()).round()
	_cizim.draw_texture_rect(doku, Rect2((yer - b * 0.5).round(), b), false, renk)


func _ciz() -> void:
	var b := _boy()
	var tutuyor := _kol_parmak != -1
	var m := _kol_yeri().round()
	var sol := Color(1, 1, 1, 0.9 if tutuyor or _kilitli else 0.6)
	_doku(KOL_DOKU, m, sol)
	var t := (m + _kol * KOL_YARICAP * 0.8 * b).round()
	_cizim.draw_circle(t, 17.0 * b, Color(0.05, 0.03, 0.03, 0.75 * sol.a))
	_cizim.draw_circle(t, 14.0 * b, Color(0.78, 0.55, 0.3, sol.a))
	_cizim.draw_circle(t + Vector2(-3, -3) * b, 7.0 * b, Color(0.93, 0.74, 0.46, sol.a))
	_doku(KILIT_DOKU, _kilit_yeri(), Color(1.3, 1.25, 1.1) if _kilitli else Color(0.8, 0.8, 0.8, 0.6))
	if _vur_var:
		_dugme(VUR_DOKU, _vur_yeri(), "vur")
		_atilma_dugmesi()
	var e := _e_yeri().round()
	if _e_parla:
		var h := fmod(_t, 0.9) / 0.9
		_cizim.draw_arc(e, (28.0 + 14.0 * h) * b, 0.0, TAU, 36, Color(1.0, 0.86, 0.42, 1.0 - h), 3.0)
	_dugme(E_DOKU, e, "e")
	var f := ThemeDB.fallback_font
	var boyut := roundi(24.0 * b)
	var p := e + Vector2(-40, 8) * b
	_cizim.draw_string_outline(f, p, "E", HORIZONTAL_ALIGNMENT_CENTER, 80.0 * b, boyut, 5, Color(0.04, 0.03, 0.05))
	_cizim.draw_string(f, p, "E", HORIZONTAL_ALIGNMENT_CENTER, 80.0 * b, boyut, Color(1.0, 0.93, 0.75))


## Üç ok ucu; bekleme sürerken soluktur, çevresindeki halka dolar.
func _atilma_dugmesi() -> void:
	var b := _boy()
	var m := _atil_yeri().round()
	var kam := get_tree().get_first_node_in_group("oyuncu") as KamOyuncu
	var hazir := kam.atilma_hazirligi() if kam != null else 1.0
	_dugme(E_DOKU, m, "atil")
	var renk := Color(0.7, 0.93, 1.0) if hazir >= 1.0 else Color(0.55, 0.55, 0.6, 0.7)
	for i in 3:
		var x := (-11.0 + i * 8.0) * b
		var ok := PackedVector2Array([m + Vector2(x, -8.0 * b), m + Vector2(x + 7.0 * b, 0), m + Vector2(x, 8.0 * b)])
		_cizim.draw_polyline(ok, Color(0.04, 0.03, 0.05), 6.0)
		_cizim.draw_polyline(ok, renk, 3.0)
	if hazir < 1.0:
		_cizim.draw_arc(m, 29.0 * b, -PI * 0.5, -PI * 0.5 + TAU * hazir, 32, Color(0.55, 0.85, 1.0, 0.9), 3.0)


func _dugme(doku: Texture2D, yer: Vector2, ad: String) -> void:
	var basili := ad in _basili.values()
	var renk := Color(1.3, 1.2, 1.1) if basili else Color(1, 1, 1, 0.85)
	if ad == "e" and _e_parla and not basili:
		renk = Color(1.15, 1.1, 1.0).lerp(Color(1.6, 1.45, 1.1), 0.5 + 0.5 * sin(_t * 7.0))
	_doku(doku, yer + (Vector2(0, 2) if basili else Vector2.ZERO), renk)
