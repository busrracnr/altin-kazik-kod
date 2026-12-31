extends Node2D
## Kutsal Ağaç — Oba haritasındaki ağaca tıklayınca kam buraya ışınlanır.
## Sahne (scenes/kutsal_agac_ikinci_kisim.tscn): ArkaPlan (yeni_agac.png) · Sinir (yürünebilir alan)
## · Dunya (y_sort: Engeller [kayalar; araclar/engelleri_uret.py yazar], kam) · Kamera.
## Arayüz (Bozkıra Dön, can çubuğu, İyileş, Gök Haritası) bu scriptte kurulur.
## İyileş: OyunVerisi.agacta_iyiles() — yalnızca kam öldükten sonra, her ölümde bir kez can
## verir (death_heal_pending). Başka zaman düğme kapalıdır.

const BOZKIR_SAHNESI := "res://scenes/bozkir_haritasi.tscn"
const ERKEK_SAHNESI := "res://scenes/erkekkarakter.tscn"
const KADIN_SAHNESI := "res://scenes/kadınkarakter.tscn"
const BUTON_BOLGESI := Rect2(0, 208, 256, 33)
## Arka plan görselinin dünyadaki boyutu (641x360, 1:1).
const SAHNE_BOYUTU := Vector2(641.0, 360.0)

@export var isinlanma_suresi := 0.6

@onready var dunya: Node2D = $Dunya
@onready var dogum_noktasi: Marker2D = $Dunya/KamDogumNoktasi
@onready var kamera: Camera2D = $Kamera

var kam: KamOyuncu
var _can_cubugu: SoulsCubugu
var _can_label: Label
var _iyiles_buton: TextureButton
var _iyiles_yazi: Label
var _mesaj_label: Label
var _mesaj_tween: Tween
var _donuluyor := false
var gok_haritasi: GokHaritasiEkrani
var _harita_yazi: Label


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_kamerayi_sigdir()
	get_viewport().size_changed.connect(_kamerayi_sigdir)
	_kami_isinla()
	_arayuzu_kur()
	var veri := _oyun_verisi()
	if veri != null and veri.has_signal("can_degisti"):
		veri.can_degisti.connect(_on_can_degisti)
	_durumu_guncelle()


func _process(_delta: float) -> void:
	if kam != null and is_instance_valid(kam):
		kamera.global_position = kam.global_position


func _oyun_verisi() -> Node:
	return get_node_or_null("/root/OyunVerisi")


## Pencere 16:9 değilse (ör. 16:10) görsel kenarlarında boşluk kalmasın diye yakınlaştırır.
func _kamerayi_sigdir() -> void:
	var gorunen := get_viewport().get_visible_rect().size
	var z := maxf(gorunen.x / SAHNE_BOYUTU.x, gorunen.y / SAHNE_BOYUTU.y)
	kamera.zoom = Vector2.ONE * maxf(z, 1.0)


# ---------------------------------------------------------------- kam

func _kami_isinla() -> void:
	var veri := _oyun_verisi()
	var erkek: bool = veri != null and veri.has_method("erkek_secili_mi") and bool(veri.erkek_secili_mi())
	var yol := ERKEK_SAHNESI if erkek else KADIN_SAHNESI
	var sahne := load(yol) as PackedScene
	if sahne == null:
		push_error("Kam sahnesi yüklenemedi: " + yol)
		return
	var dugum := sahne.instantiate()
	kam = dugum as KamOyuncu
	if kam == null:
		push_error("Kam sahnesi KamOyuncu değil: " + yol)
		dugum.queue_free()
		return
	kam.name = "Kam"
	kam.savas_acik = false  # ağaç başında vuruş yok
	dunya.add_child(kam)
	# Ayaklar doğum noktasına bassın (kam sahnelerinin orijini ayakta değil).
	var ayak := IyilesmeEfekti.ayak_hizasi(kam)
	kam.position = dogum_noktasi.position - Vector2(0.0, ayak)
	# Kadın Kam'ın sahnedeki çarpışma şekli boş; sınır duvarlarına takılsın diye garanti edilir.
	# Bu sahnede şekil ayaklara indirilir: yürünebilir alan sınırı zemine göre çizildi.
	kam._carpisma_sekli_garantile()
	var sekil := kam.get_node_or_null("CollisionShape2D") as CollisionShape2D
	if sekil != null:
		sekil.position = Vector2(0.0, ayak - 4.0)
		var taban := CircleShape2D.new()
		taban.radius = 6.0  # kayaların arasından geçebilsin
		sekil.shape = taban
	kamera.global_position = kam.global_position
	kamera.reset_smoothing()

	# Işınlanma: beyaz parıltıdan belirerek gelir.
	kam.modulate = Color(2.2, 2.2, 1.8, 0.0)
	var t := kam.create_tween()
	t.tween_property(kam, "modulate", Color.WHITE, isinlanma_suresi).set_ease(Tween.EASE_OUT)


# ---------------------------------------------------------------- iyileşme

## İyileş butonu. İyileşen can miktarını döndürür (0 = ölüm sonrası hakkı yok ya da can dolu).
func iyiles() -> int:
	var veri := _oyun_verisi()
	if veri == null or not veri.has_method("agacta_iyiles"):
		return 0
	var miktar: int = veri.agacta_iyiles()
	if miktar > 0:
		if kam != null and is_instance_valid(kam):
			IyilesmeEfekti.oynat(kam, miktar)
		_mesaj_goster("Kutsal Ağaç yaralarını sardı.  +%d Can" % miktar, 2.4)
	_durumu_guncelle()
	return miktar


func _on_can_degisti(_can: int, _azami: int) -> void:
	_durumu_guncelle()


func _durumu_guncelle() -> void:
	var veri := _oyun_verisi()
	var can := 0
	var azami := 1
	var oldu := false  # öldü, odasına dönmeyi bekliyor
	var hak := false  # bu ölümün hakkı duruyor
	var iyilesebilir := false
	if veri != null:
		can = int(veri.get("can")) if "can" in veri else 0
		azami = maxi(int(veri.get("azami_can")) if "azami_can" in veri else 1, 1)
		oldu = bool(veri.pending_room_revive.get("olum", false))
		hak = veri.death_heal_pending
		iyilesebilir = veri.has_method("agacta_iyilesebilir_mi") and bool(veri.agacta_iyilesebilir_mi())
	if _can_cubugu != null:
		_can_cubugu.max_value = azami
		_can_cubugu.value = can
	if _harita_yazi != null:
		var adet := GokHaritasi.yakilabilir(veri)
		_harita_yazi.text = "Gök Haritası" + (" (%d)" % adet if adet > 0 else "")
	if _can_label != null:
		_can_label.text = "Can  %d / %d" % [can, azami]
	if _iyiles_buton != null:
		_iyiles_buton.disabled = not iyilesebilir
		_iyiles_buton.modulate = Color.WHITE if iyilesebilir else Color(0.6, 0.6, 0.6, 0.85)
		_iyiles_buton.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if iyilesebilir else Control.CURSOR_ARROW
		if iyilesebilir:
			_iyiles_yazi.text = "İyileş  +%d" % mini(veri.olum_sonrasi_iyilesme, azami - can)
		elif hak:
			_iyiles_yazi.text = "Canın dolu"
		elif oldu:
			_iyiles_yazi.text = "Ağaç dinleniyor"
		else:
			_iyiles_yazi.text = "Ağaç uyuyor"
		_iyiles_buton.tooltip_text = "Ağaç yalnızca öldükten sonra, her ölümde bir kez can verir."


# ---------------------------------------------------------------- arayüz

func _arayuzu_kur() -> void:
	var katman := CanvasLayer.new()
	katman.name = "Arayuz"
	katman.layer = 10
	add_child(katman)

	var geri := _dilimli_buton("BtnBozkiraDon", "Bozkıra Dön", Vector2(110.0, 26.0))
	geri.position = Vector2(10.0, 10.0)
	geri.pressed.connect(bozkira_don)
	katman.add_child(geri)

	var baslik := _yazi("Kutsal Ağaç", 14)
	baslik.name = "Baslik"
	baslik.set_anchors_preset(Control.PRESET_CENTER_TOP)
	baslik.offset_left = -100.0
	baslik.offset_right = 100.0
	baslik.offset_top = 12.0
	baslik.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	baslik.add_theme_color_override("font_color", Color(1.0, 0.92, 0.65))
	katman.add_child(baslik)

	# Sağ üst: can çubuğu
	var can_kutu := VBoxContainer.new()
	can_kutu.name = "CanKutusu"
	can_kutu.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	can_kutu.offset_left = -168.0
	can_kutu.offset_right = -48.0
	can_kutu.offset_top = 10.0
	can_kutu.add_theme_constant_override("separation", 4)
	katman.add_child(can_kutu)
	_can_label = _yazi("", 11)
	_can_label.name = "CanYazisi"
	_can_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	can_kutu.add_child(_can_label)
	_can_cubugu = SoulsCubugu.new(Vector2(120.0, 8.0))
	_can_cubugu.name = "CanCubugu"
	can_kutu.add_child(_can_cubugu)

	# Sağ alt: İyileş (alt ortadaki patikada kamın önünü kapatmasın)
	_iyiles_buton = _dilimli_buton("BtnIyiles", "İyileş", Vector2(140.0, 30.0))
	_iyiles_yazi = _iyiles_buton.get_node("Yazi") as Label
	_iyiles_yazi.add_theme_font_size_override("font_size", 13)
	_iyiles_yazi.add_theme_color_override("font_color", Color(0.8, 1.0, 0.72))
	_iyiles_buton.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_iyiles_buton.offset_left = -150.0
	_iyiles_buton.offset_right = -10.0
	_iyiles_buton.offset_top = -42.0
	_iyiles_buton.offset_bottom = -12.0
	_iyiles_buton.pressed.connect(iyiles)
	katman.add_child(_iyiles_buton)

	# İyileş'in üstü: Kut ile yıldız yakılan ekran.
	var harita := _dilimli_buton("BtnGokHaritasi", "Gök Haritası", Vector2(140.0, 30.0))
	_harita_yazi = harita.get_node("Yazi") as Label
	_harita_yazi.add_theme_font_size_override("font_size", 13)
	_harita_yazi.add_theme_color_override("font_color", Color(0.7, 0.92, 1.0))
	harita.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	harita.offset_left = -150.0
	harita.offset_right = -10.0
	harita.offset_top = -80.0
	harita.offset_bottom = -50.0
	katman.add_child(harita)
	gok_haritasi = GokHaritasiEkrani.new()
	gok_haritasi.name = "GokHaritasi"
	add_child(gok_haritasi)
	harita.pressed.connect(gok_haritasi.ac)
	gok_haritasi.yakildi.connect(func(_id: String) -> void: _durumu_guncelle())

	_mesaj_label = _yazi("", 12)
	_mesaj_label.name = "Mesaj"
	_mesaj_label.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_mesaj_label.offset_left = -220.0
	_mesaj_label.offset_right = 220.0
	_mesaj_label.offset_top = 34.0
	_mesaj_label.offset_bottom = 52.0
	_mesaj_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_mesaj_label.visible = false
	katman.add_child(_mesaj_label)


## Oba'daki "Geri" ile aynı dilimli buton görünümü.
func _dilimli_buton(ad: String, metin: String, boyut: Vector2) -> TextureButton:
	var btn := TextureButton.new()
	btn.name = ad
	btn.focus_mode = Control.FOCUS_NONE
	for cift in [["buton_normal.png", "texture_normal"], ["buton_hover.png", "texture_hover"]]:
		var doku := load("res://" + cift[0]) as Texture2D
		if doku != null:
			var atlas := AtlasTexture.new()
			atlas.atlas = doku
			atlas.region = BUTON_BOLGESI
			btn.set(cift[1], atlas)
	btn.ignore_texture_size = true
	btn.stretch_mode = TextureButton.STRETCH_SCALE
	btn.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	btn.custom_minimum_size = boyut
	btn.size = boyut
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var l := _yazi(metin, 11)
	l.name = "Yazi"
	l.set_anchors_preset(Control.PRESET_FULL_RECT)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	btn.add_child(l)
	return btn


func _yazi(metin: String, boyut: int) -> Label:
	var l := Label.new()
	l.text = metin
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_font_size_override("font_size", boyut)
	l.add_theme_color_override("font_color", Color(1.0, 0.97, 0.88))
	l.add_theme_color_override("font_outline_color", Color(0.02, 0.03, 0.07, 0.95))
	l.add_theme_constant_override("outline_size", 3)
	return l


func _mesaj_goster(metin: String, sure: float) -> void:
	_mesaj_label.text = metin
	_mesaj_label.visible = true
	_mesaj_label.modulate.a = 1.0
	if _mesaj_tween != null:
		_mesaj_tween.kill()
	_mesaj_tween = create_tween()
	_mesaj_tween.tween_interval(sure)
	_mesaj_tween.tween_property(_mesaj_label, "modulate:a", 0.0, 0.5)


# ---------------------------------------------------------------- çıkış

func bozkira_don() -> void:
	if _donuluyor:
		return
	_donuluyor = true
	if not GecisEfekti.sade(get_tree(), BOZKIR_SAHNESI):
		_donuluyor = false


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") and not gok_haritasi.visible:
		bozkira_don()
