extends CanvasLayer
## Oyun içi duraklatma (autoload: Duraklat). Sağ üstteki düğme, Esc ya da Android geri tuşu oyunu
## durdurur; ayarlar buradan, oyundan çıkmadan değişir. Kat, Oba ve Kutsal Ağaç sahnelerinde çalışır.

const SAHNELER := {
	"kat_1.tscn": ["Oba'ya Dön", "obaya_don"],
	"ust_kat.tscn": ["Oba'ya Dön", "obaya_don"],
	"bozkir_haritasi.tscn": ["Ana Menü", "_on_oba_geri_pressed"],
	"kutsal_agac_ikinci_kisim.tscn": ["Oba'ya Dön", "bozkira_don"],
}
const ALTIN := Color(1.0, 0.86, 0.42)
const DUGME := 28.0

var dugme: Button
var _dugme_katmani: CanvasLayer
var _ana: VBoxContainer
var _ayar: VBoxContainer
var _cikis: Button
var _boy_satiri: Control
var _tuslar: Label
var _guc: Label


func _ready() -> void:
	layer = 95
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	_dugmeyi_kur()
	_paneli_kur()


func _process(_delta: float) -> void:
	_dugme_katmani.visible = _acilabilir_mi()


func _sahne_bilgisi() -> Array:
	var s := get_tree().current_scene
	return SAHNELER.get(s.scene_file_path.get_file(), []) if s != null else []


func _acilabilir_mi() -> bool:
	return not visible and not get_tree().paused and not _sahne_bilgisi().is_empty() and not GecisEfekti.suruyor(get_tree())


func acik_mi() -> bool:
	return visible


func ac() -> void:
	if not _acilabilir_mi():
		return
	get_tree().paused = true
	_cikis.text = _sahne_bilgisi()[0]
	_guc.text = "\n".join(GokGucleri.satirlar(get_node_or_null("/root/OyunVerisi"), YazgiKarti.MENU.AY_EVRELERI))
	_guc.visible = _guc.text != ""
	_sayfa(false)
	visible = true


func kapat() -> void:
	if not visible:
		return
	_sayfa(false)
	visible = false
	get_tree().paused = false
	Ayarlar.kaydet()


func _sayfa(ayarlar: bool) -> void:
	_ana.visible = not ayarlar
	_ayar.visible = ayarlar
	_boy_satiri.visible = Dokunmatik.acik
	_tuslar.visible = not Dokunmatik.acik
	Dokunmatik.onizleme = ayarlar and Dokunmatik.acik  # boyut değişirken kol ve düğmeler görünsün


func _cik() -> void:
	var is_: String = _sahne_bilgisi()[1]
	kapat()
	get_tree().current_scene.call(is_)


func _input(olay: InputEvent) -> void:
	if visible and olay.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		if _ayar.visible:
			_sayfa(false)
		else:
			kapat()


func _notification(ne: int) -> void:
	# Telefonda başka uygulamaya geçilince savaş sürmesin.
	if ne == NOTIFICATION_APPLICATION_PAUSED and is_inside_tree():
		ac()


# ---------------------------------------------------------------- kurulum

func _dugmeyi_kur() -> void:
	_dugme_katmani = CanvasLayer.new()
	_dugme_katmani.layer = 15  # seçim ve yazgı kartlarının altında
	add_child(_dugme_katmani)
	dugme = Button.new()
	dugme.name = "BtnDuraklat"
	dugme.focus_mode = Control.FOCUS_NONE
	_stil_ver(dugme)
	dugme.anchor_left = 1.0
	dugme.anchor_right = 1.0
	dugme.offset_left = -DUGME - 8.0
	dugme.offset_right = -8.0
	dugme.offset_top = 6.0
	dugme.offset_bottom = 6.0 + DUGME
	dugme.pressed.connect(ac)
	dugme.draw.connect(func() -> void:
		for x in [9.0, 16.0]:
			dugme.draw_rect(Rect2(x - 1, 7, 5, 14), Color(0.05, 0.03, 0.04))
			dugme.draw_rect(Rect2(x, 8, 3, 12), ALTIN))
	_dugme_katmani.add_child(dugme)


func _paneli_kur() -> void:
	var karartma := ColorRect.new()
	karartma.color = Color(0.0, 0.0, 0.02, 0.6)
	karartma.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(karartma)
	var orta := CenterContainer.new()
	orta.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(orta)
	var kutu := PanelContainer.new()
	kutu.custom_minimum_size = Vector2(240, 0)
	kutu.add_theme_stylebox_override("panel", SecimPaneli.panel_stili())
	orta.add_child(kutu)
	_ana = _dikey(kutu)
	_ana.add_child(_baslik("Duraklatıldı"))
	_ana.add_child(_buton("Devam Et", kapat))
	_ana.add_child(_buton("Ayarlar", _sayfa.bind(true)))
	_cikis = _buton("Oba'ya Dön", _cik)
	_ana.add_child(_cikis)
	_guc = _yazi("", 9, Color(0.78, 0.88, 1.0))
	_guc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_guc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_ana.add_child(_guc)
	_tuslar = _yazi("Yürü  WASD / Oklar\nVur  Boşluk / Sol tık\nAtıl  Shift / Sağ tık\nEtkileşim  E      Eşyalar  I", 9, Color(0.85, 0.82, 0.76))
	_tuslar.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_ana.add_child(_tuslar)

	_ayar = _dikey(kutu)
	_ayar.add_child(_baslik("Ayarlar"))
	_ayar.add_child(_kaydirici("Ana ses", &"ses", 0.0, 100.0, 1.0))
	_ayar.add_child(_kaydirici("Müzik", &"muzik", 0.0, 100.0, 1.0))
	_ayar.add_child(_kaydirici("Efektler", &"efekt", 0.0, 100.0, 1.0))
	_boy_satiri = _kaydirici("Kol ve düğme boyu", &"kontrol_boyu", Ayarlar.KONTROL_EN_AZ, Ayarlar.KONTROL_EN_COK, 0.05)
	_ayar.add_child(_boy_satiri)
	_ayar.add_child(_buton("Tamam", _sayfa.bind(false)))
	_ayar.visible = false


func _dikey(kutu: Control) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 7)
	kutu.add_child(v)
	return v


func _baslik(metin: String) -> Label:
	var l := _yazi(metin, 16, ALTIN)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l


func _yazi(metin: String, boyut: int, renk: Color) -> Label:
	var l := Label.new()
	l.text = metin
	l.add_theme_font_size_override("font_size", boyut)
	l.add_theme_color_override("font_color", renk)
	l.add_theme_color_override("font_outline_color", Color(0.02, 0.02, 0.04))
	l.add_theme_constant_override("outline_size", 3)
	return l


func _stil_ver(b: Button) -> void:
	var zemin := Color(0.15, 0.13, 0.14, 0.92)
	b.add_theme_stylebox_override("normal", _dar(zemin, Color(0.78, 0.62, 0.3)))
	b.add_theme_stylebox_override("hover", _dar(zemin.lightened(0.12), ALTIN))
	b.add_theme_stylebox_override("pressed", _dar(zemin.darkened(0.2), ALTIN))
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND


func _dar(zemin: Color, kenar: Color) -> StyleBoxFlat:
	var s := SecimPaneli.panel_stili(zemin, kenar)
	s.set_border_width_all(1)
	s.set_content_margin_all(4)
	return s


func _buton(metin: String, is_: Callable) -> Button:
	var b := Button.new()
	b.text = metin
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(0, 30)
	b.add_theme_font_size_override("font_size", 12)
	_stil_ver(b)
	b.pressed.connect(is_)
	return b


func _kaydirici(metin: String, ad: StringName, en_az: float, en_cok: float, adim: float) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 0)
	var ust := HBoxContainer.new()
	v.add_child(ust)
	var l := _yazi(metin, 10, Color(0.95, 0.9, 0.8))
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ust.add_child(l)
	var deger := _yazi("", 10, ALTIN)
	ust.add_child(deger)
	var k := HSlider.new()
	k.name = "Kaydirici_" + ad
	k.min_value = en_az
	k.max_value = en_cok
	k.step = adim
	k.custom_minimum_size = Vector2(190, 20)
	k.focus_mode = Control.FOCUS_NONE
	v.add_child(k)
	var carpan := 1.0 if en_cok > 10.0 else 100.0
	var yaz := func() -> void:
		k.set_value_no_signal(Ayarlar.get(ad))
		deger.text = "%%%d" % roundi(k.value * carpan)
	k.value_changed.connect(func(d: float) -> void: Ayarlar.ayarla(ad, d))
	Ayarlar.degisti.connect(yaz)
	yaz.call()
	return v
