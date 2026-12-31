extends CanvasLayer
## Çizim gezisi (SCRUM-32, deneme): bütün yeni çizimleri oyunun içinde gezmek için duraklar.
## Sayı tuşları durağa götürür, K kamı değiştirir, N Kat 1'de sonraki odayı, G sonraki gök olayını
## açar, H şeridi gizler.
## Çalıştırma: scenes/deneme/cizim_gezisi.tscn. Oyunun kendi akışına bağlı değildir.

const ODA := "res://scenes/deneme/gezi_odasi.tscn"
const DURAKLAR := [
	[KEY_1, "1 Menü", "res://scenes/menu.tscn", ""],
	[KEY_2, "2 Oba", "res://scenes/bozkir_haritasi.tscn", ""],
	[KEY_3, "3 Kutsal Ağaç", "res://scenes/kutsal_agac_ikinci_kisim.tscn", ""],
	[KEY_4, "4 Kat 1", "res://scenes/kat_1.tscn", ""],
	[KEY_5, "5 Kıyand", "res://scenes/kat_1.tscn", "kiyand"],
	[KEY_6, "6 Kat 2", ODA, "kat2"],
	[KEY_7, "7 Kat 3", ODA, "kat3"],
	[KEY_8, "8 Yedi Kardeş", ODA, "kardesler"],
	[KEY_9, "9 Yeraltı", ODA, "yeralti"],
	[KEY_0, "0 Eşyalar", "res://scenes/deneme/gezi_esyalar.tscn", ""],
]
const GeziOdasi := preload("res://scripts/deneme/gezi_odasi.gd")

var durak := -1
var _yazi: RichTextLabel
var _gidiyor := false
var _gok := -1


func _ready() -> void:
	layer = 120
	add_to_group("cizim_gezisi")
	process_mode = Node.PROCESS_MODE_ALWAYS
	var veri := get_node_or_null("/root/OyunVerisi")
	if veri != null:
		veri.kayit_yolu = "user://cizim_gezisi.save"  # gerçek yolculuk kaydına dokunma
		if String(veri.secili_karakter) == "":
			veri.secili_karakter = "Kadın Kam"
	_yazi = RichTextLabel.new()
	_yazi.bbcode_enabled = true
	_yazi.fit_content = true
	_yazi.scroll_active = false
	_yazi.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_yazi.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_yazi.offset_top = -13
	_yazi.add_theme_font_size_override("normal_font_size", 8)
	var kutu := StyleBoxFlat.new()
	kutu.bg_color = Color(0, 0, 0, 0.75)
	_yazi.add_theme_stylebox_override("normal", kutu)
	add_child(_yazi)
	# Sahneler değişse de şerit kalsın: köke taşın.
	(func() -> void:
		var agac := get_tree()
		if agac.current_scene == self:
			agac.current_scene = null
		reparent(agac.root)
		git(5)).call_deferred()


func _input(event: InputEvent) -> void:
	if not (event is InputEventKey and event.pressed and not event.echo):
		return
	for i in DURAKLAR.size():
		if event.physical_keycode == DURAKLAR[i][0]:
			git(i)
			get_viewport().set_input_as_handled()
			return
	match event.keycode:
		KEY_H:
			visible = not visible
		KEY_K:
			var veri := get_node("/root/OyunVerisi")
			veri.secili_karakter = "Kadın Kam" if String(veri.secili_karakter).begins_with("Erkek") else "Erkek Kam"
			git(durak)
		KEY_N:
			_sonraki_oda()
		KEY_G:
			_sonraki_gok_olayi()


func git(i: int) -> void:
	if _gidiyor:
		return
	_gidiyor = true
	durak = i
	var d: Array = DURAKLAR[i]
	var veri := get_node_or_null("/root/OyunVerisi")
	if veri != null:
		veri.set_hp(veri.azami_can)
	GeziOdasi.kusla_gelis = false
	if d[2] == ODA:
		GeziOdasi.secili = d[3]
	Engine.time_scale = 1.0
	get_tree().paused = false
	var eski := get_tree().current_scene
	get_tree().change_scene_to_file(d[2])
	while get_tree().current_scene == null or get_tree().current_scene == eski:
		await get_tree().process_frame
	_seridi_yaz()
	if d[3] == "kiyand":
		await get_tree().create_timer(0.4).timeout
		_oda_ac("kiyand")
	_gidiyor = false


## Oyun içinden başka durağa geçilince (Kara Kuş) şerit de geçer.
func durak_goster(oda: String) -> void:
	for i in DURAKLAR.size():
		if DURAKLAR[i][3] == oda:
			durak = i
	_seridi_yaz()


func _oda_ac(id: String) -> void:
	var s := get_tree().current_scene
	if s == null or not "oda_yoneticisi" in s:
		return
	if s.yazgi_karti != null and s.yazgi_karti.acik_mi():
		s.yazgi_karti.kapat()
	s.oda_yoneticisi.oda_baslat(id)


## Kat 1'in 22 odasını sırayla açar; savaşı bitirmeyi beklemez.
func _sonraki_oda() -> void:
	var s := get_tree().current_scene
	if s == null or not "oda_yoneticisi" in s:
		return
	var sira: Array = Kat1Haritasi.ODALAR.keys()
	_oda_ac(sira[(sira.find(s.oda_yoneticisi.konum) + 1) % sira.size()])


## Kat 1'in ilk savaş odasını sıradaki gök olayıyla açar.
func _sonraki_gok_olayi() -> void:
	var s := get_tree().current_scene
	if s == null or not "oda_yoneticisi" in s:
		await git(3)
		await get_tree().create_timer(0.4).timeout
		s = get_tree().current_scene
	_gok = (_gok + 1) % GokOlaylari.OLAYLAR.size()
	if s.yazgi_karti != null and s.yazgi_karti.acik_mi():
		s.yazgi_karti.kapat()
	var veri := get_node_or_null("/root/OyunVerisi")
	if veri != null:
		veri.set_hp(veri.azami_can)
	s.oda_yoneticisi.oda_baslat("koru", OdaYoneticisi.GIRIS, {"gok_olayi": GokOlaylari.OLAYLAR[_gok]})


func _seridi_yaz() -> void:
	var m := "[center]"
	for i in DURAKLAR.size():
		m += ("[color=#ffd75e]%s[/color]" if i == durak else "[color=#b8bccb]%s[/color]") % DURAKLAR[i][1] + "   "
	_yazi.text = m + "[color=#7fd0c8]K kam   N oda   G gök olayı   H gizle[/color][/center]"
