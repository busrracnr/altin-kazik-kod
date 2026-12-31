extends Node2D
## Anadolu Bozkırı — izometrik fantastik bozkır haritası (15x15 karo).

const HARITA_BOYUT := 15
const MERKEZ_KARO := Vector2i(7, 7)   ## 15x15 haritanın merkez karosu
const MENU_SAHNESI := "res://scenes/menu.tscn"
const KUTSAL_AGAC_IKON := "res://assets/oba/yeni/kutsal_agac.png"
const IKINCI_KISIM_SAHNESI := "res://scenes/kutsal_agac_ikinci_kisim.tscn"
const ON_ENGEL := preload("res://scripts/efektler/on_engel.gd")
const KAT1_SAHNESI := "res://scenes/kat_1.tscn"
const KUTSAL_SUTUN_YOLU := "res://holy-pillar.png"
## Bu adları taşıyan Detaylar katıdır; ot, çiçek ve çalının içinden geçilir.
const KATI_DETAYLAR: Array[String] = ["rock_large", "boulders", "stump", "log"]
## Kutsal ağacın kökleri (ağacın dibine göre, piksel).
const KUTSAL_AGAC_TABANI: Array[Vector2] = [Vector2(-92, -24), Vector2(-44, -58), Vector2(44, -58),
	Vector2(92, -22), Vector2(88, -4), Vector2(-88, -4)]
## Haritanın üç yüksekliğini bağlayan taş merdivenler.
const BASAMAKLAR := [
	[Vector2(410, 362), Vector2(537, 362), Vector2(537, 495), Vector2(410, 495)],
	[Vector2(858, 262), Vector2(938, 192), Vector2(968, 258), Vector2(893, 322)]]
## Kam bu kadar yakındayken E ile geçide girer ya da kutsal ağaca dokunur.
const ETKILESIM_MENZILI := 95.0
const YAZGI_KAYIT_YOLU := "user://yazgi_kaydi.save"

## Holy Pillar sayfa özellikleri: 192x232 px, 106 kare, 30 FPS, pivot (96, 204)
const KARE_GENISLIK := 192
const KARE_YUKSEKLIK := 232
const SUTUN_TOPLAM_KARE := 106
const SUTUN_FPS := 30.0
const PIVOT_PX := Vector2(96.0, 204.0)

@export var dogum_konumu := Vector2(660.0, 180.0)
@export var karakter_asagi_ofset := Vector2(0.0, 96.0)
@export var kutsal_agac_boyutu := Vector2(224.0, 256.0)
## Ağacın dibi (orta basamaktaki teras).
@export var kutsal_agac_konumu := Vector2(330.0, 332.0)
@export var geri_buton_kenar_boslugu := Vector2(10.0, 10.0)   ## sol ve alt boşluk
@export var geri_buton_boyutu := Vector2(96.0, 26.0)
## "YOLA ÇIK" yazısının geçit görselindeki yeri (görselin merkezine göre, doku pikseli)
@export var yola_cik_yazi_ofseti := Vector2(0.0, 12.0)
@export var sutun_olcegi := Vector2(0.75, 0.75)
@export var sutun_ofseti := Vector2(0.0, 0.0)
@export var erkek_sutun_ofseti := Vector2(0.0, -28.0)
## Kam sahnelerinin orijini ayaklarında (sprite Kadın'da 62.5, Erkek'te 33.3 px yukarıda).
## Oba'da eski yerlerinde görünsünler diye doğum noktası bu kadar aşağı alınır,
## ışık sütunu da gövdelerine taşınır.
@export var kadin_ayak_ofseti := Vector2(0.0, 62.5)
@export var erkek_ayak_ofseti := Vector2(0.0, 33.3)
@export var gecis_bekleme_suresi := 2.0

@onready var zemin_layer: TileMapLayer = get_node_or_null("ZeminLayer")
@onready var detaylar: Node2D = get_node_or_null("Detaylar")
@onready var kamera: Camera2D = get_node_or_null("Kamera")

var _karakter: Node2D
var _aktif_karakter_turu := "kadin"
var _gecis_basladi := false
var _ui_katmani: CanvasLayer
var _geri_buton: TextureButton


func _resolve_scene_path(scene_path: String) -> String:
	if ResourceLoader.exists(scene_path):
		return scene_path
	var file_name := scene_path.get_file()
	for candidate in ["res://scenes/" + file_name, "res://" + file_name]:
		if ResourceLoader.exists(candidate):
			return candidate
	return ""


func _resolve_asset_path(file_name: String) -> String:
	for candidate in ["res://" + file_name, "res://assets/" + file_name, "res://Assets/" + file_name]:
		if ResourceLoader.exists(candidate):
			return candidate
	return ""


func _load_asset_texture(file_name: String) -> Texture2D:
	var path := _resolve_asset_path(file_name)
	if path != "":
		return ResourceLoader.load(path) as Texture2D
	return null


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_kayitli_yazgiyi_yukle()

	_aktif_karakter_turu = _aktif_karakteri_getir()
	var karakter_dosyasi := "erkekkarakter.tscn" if _aktif_karakter_turu == "erkek" else "kadınkarakter.tscn"
	var karakter_sahne_yolu := _resolve_scene_path("res://scenes/" + karakter_dosyasi)
	if karakter_sahne_yolu != "":
		var secilen_sahne := ResourceLoader.load(karakter_sahne_yolu) as PackedScene
		if secilen_sahne != null:
			_karakter = secilen_sahne.instantiate() as Node2D
			_karakter.position = dogum_konumu + karakter_asagi_ofset + _aktif_ayak_ofseti()
			_karakteri_yerlestir()
	else:
		push_warning("Karakter sahnesi bulunamadı: " + karakter_dosyasi)

	_kaya_engellerini_kur()
	_kutsal_agac_butonunu_olustur()
	_merdivenleri_kur()
	if kamera != null and _karakter != null:
		kamera.global_position = _karakter.global_position
		kamera.reset_smoothing()
	_sol_alt_geri_butonunu_olustur()
	_gecis_kapisini_bagla()
	_yola_cik_yazisini_olustur()


## Kam y-sıralı Dunya'ya girer: çadırın ve ateşin arkasında kalabilir, içinden geçemez.
func _karakteri_yerlestir() -> void:
	var dunya := get_node_or_null("Dunya")
	(dunya if dunya != null else self).add_child(_karakter)
	if _karakter is KamOyuncu:
		(_karakter as KamOyuncu)._carpisma_sekli_garantile()  # Kadın Kam'ın sahnedeki şekli boş


## Yerdeki iri taş, kütük ve tomruklar: çarpışma görselin alfa maskesinden üretilir.
func _kaya_engellerini_kur() -> void:
	if detaylar == null:
		return
	for d in detaylar.get_children():
		for tur in KATI_DETAYLAR:
			if d is Sprite2D and str(d.name).contains(tur):
				EngelUretici.sprite_engeli(d as Sprite2D)
				break


func _merdivenleri_kur() -> void:
	var m := Merdiven.new()
	m.name = "Merdivenler"
	for b in BASAMAKLAR:
		m.basamaklar.append(PackedVector2Array(b))
	m.kam = _karakter as KamOyuncu
	add_child(m)


## Harita ekrandan büyüktür: kamera kamı izler, harita kenarında durur.
func _process(_delta: float) -> void:
	if kamera != null and _karakter != null:
		kamera.global_position = _karakter.global_position


func _kayitli_yazgiyi_yukle() -> void:
	if _kayitli_yazgi_var_mi():
		return
	if not FileAccess.file_exists(YAZGI_KAYIT_YOLU):
		return
	var f := FileAccess.open(YAZGI_KAYIT_YOLU, FileAccess.READ)
	if f == null:
		return
	var veri_dict = f.get_var()
	if veri_dict is Dictionary and veri_dict.get("yazgi_secildi", false):
		var kar := str(veri_dict.get("secilen_karakter", ""))
		var yil := int(veri_dict.get("secilen_takvim_yili", 0))
		var ay := int(veri_dict.get("secilen_ay_evresi", 0))
		var veri := get_node_or_null("/root/OyunVerisi")
		if veri != null:
			if veri.has_method("karakter_sec") and kar != "":
				veri.karakter_sec(kar)
			elif "secili_karakter" in veri:
				veri.secili_karakter = "Erkek Kam" if kar == "erkek" else "Kadın Kam"
			if "yazgi_secildi" in veri:
				veri.yazgi_secildi = true
			if "secilen_takvim_yili" in veri:
				veri.secilen_takvim_yili = yil
			if "secilen_ay_evresi" in veri:
				veri.secilen_ay_evresi = ay
		get_tree().set_meta("yazgi_secildi", true)
		get_tree().set_meta("secilen_karakter", kar)
		get_tree().set_meta("secilen_takvim_yili", yil)
		get_tree().set_meta("secilen_ay_evresi", ay)


func _aktif_karakteri_getir() -> String:
	var veri := get_node_or_null("/root/OyunVerisi")
	if veri != null and "secili_karakter" in veri:
		var raw := str(veri.secili_karakter).strip_edges().to_lower()
		if raw == "erkek kam" or raw == "erkek":
			return "erkek"
		if raw == "kadın kam" or raw == "kadin":
			return "kadin"
	if get_tree().has_meta("secilen_karakter"):
		var meta_kar := str(get_tree().get_meta("secilen_karakter")).strip_edges().to_lower()
		if meta_kar == "erkek":
			return "erkek"
	return "kadin"


func _aktif_sutun_ofseti() -> Vector2:
	var ofset := sutun_ofseti - _aktif_ayak_ofseti()
	if _aktif_karakter_turu == "erkek":
		ofset += erkek_sutun_ofseti
	return ofset


func _aktif_ayak_ofseti() -> Vector2:
	return erkek_ayak_ofseti if _aktif_karakter_turu == "erkek" else kadin_ayak_ofseti


func _kayitli_yazgi_var_mi() -> bool:
	var veri := get_node_or_null("/root/OyunVerisi")
	if veri != null:
		if "yazgi_secildi" in veri and bool(veri.yazgi_secildi):
			return true
		if "secili_karakter" in veri and str(veri.secili_karakter).strip_edges() != "":
			return true
	if get_tree().has_meta("yazgi_secildi") and bool(get_tree().get_meta("yazgi_secildi")):
		return true
	return FileAccess.file_exists(YAZGI_KAYIT_YOLU)


## Oba ekranında tek arayüz butonu: sol alttaki "Geri" (menüye döner).
func _sol_alt_geri_butonunu_olustur() -> void:
	if _ui_katmani == null:
		_ui_katmani = CanvasLayer.new()
		_ui_katmani.name = "KutsalAgacKatmani"
		_ui_katmani.layer = 10
		add_child(_ui_katmani)

	_geri_buton = _dilimli_buton_olustur("BtnGeriOba", "Geri", Rect2(0, 208, 256, 33))
	_geri_buton.custom_minimum_size = geri_buton_boyutu
	_geri_buton.size = geri_buton_boyutu
	_geri_buton.pressed.connect(_on_oba_geri_pressed)
	_ui_katmani.add_child(_geri_buton)

	_alt_butonlari_konumlandir()
	if not get_viewport().size_changed.is_connected(_alt_butonlari_konumlandir):
		get_viewport().size_changed.connect(_alt_butonlari_konumlandir)


func _dilimli_buton_olustur(ad: String, yazi: String, bolge: Rect2) -> TextureButton:
	var btn := TextureButton.new()
	btn.name = ad

	var norm_sheet := _load_asset_texture("buton_normal.png")
	if norm_sheet != null:
		var norm_atlas := AtlasTexture.new()
		norm_atlas.atlas = norm_sheet
		norm_atlas.region = bolge
		btn.texture_normal = norm_atlas

	var hover_sheet := _load_asset_texture("buton_hover.png")
	if hover_sheet != null:
		var hover_atlas := AtlasTexture.new()
		hover_atlas.atlas = hover_sheet
		hover_atlas.region = bolge
		btn.texture_hover = hover_atlas

	btn.ignore_texture_size = true
	btn.stretch_mode = TextureButton.STRETCH_SCALE
	btn.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	btn.custom_minimum_size = Vector2(148, 26)
	btn.size = Vector2(148, 26)
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND

	var lbl := Label.new()
	lbl.text = yazi
	lbl.set_anchors_preset(Control.PRESET_FULL_RECT)
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lbl.add_theme_color_override("font_color", Color.WHITE)
	lbl.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.85))
	lbl.add_theme_constant_override("shadow_offset_x", 1)
	lbl.add_theme_constant_override("shadow_offset_y", 1)
	lbl.add_theme_font_size_override("font_size", 11)
	btn.add_child(lbl)

	btn.mouse_entered.connect(func() -> void:
		if not btn.disabled:
			btn.self_modulate = Color(1.2, 1.2, 1.2, 1.0)
	)
	btn.mouse_exited.connect(func() -> void:
		btn.self_modulate = Color(1.0, 1.0, 1.0, 1.0)
	)
	return btn


func _alt_butonlari_konumlandir() -> void:
	if _geri_buton == null:
		return
	var ekran := get_viewport_rect().size
	_geri_buton.size = geri_buton_boyutu
	_geri_buton.position = Vector2(geri_buton_kenar_boslugu.x, ekran.y - geri_buton_boyutu.y - geri_buton_kenar_boslugu.y)


func _on_oba_geri_pressed() -> void:
	if _gecis_basladi:
		return
	_gecis_basladi = true
	var hedef_menu := _resolve_scene_path(MENU_SAHNESI)
	if hedef_menu != "":
		if not GecisEfekti.sade(get_tree(), hedef_menu):
			_gecis_basladi = false
	else:
		push_error("Menü sahnesi bulunamadı: " + MENU_SAHNESI)
		_gecis_basladi = false


func _gecis_kapisini_bagla() -> void:
	var alan := find_child("GecisKapisiAlan", true, false) as Area2D
	if alan != null:
		alan.input_pickable = true
		alan.monitoring = true
		if not alan.input_event.is_connected(_on_gecis_kapisi_input_event):
			alan.input_event.connect(_on_gecis_kapisi_input_event)


func _on_gecis_kapisi_input_event(_viewport: Node, event: InputEvent, _shape_idx: int) -> void:
	if _gecis_basladi:
		return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_kat1_sahnesine_gec()


## Geçidin portalı üzerinde okunan "YOLA ÇIK" yazısı. Geçidin çocuğu olduğu için
## geçitle birlikte taşınır; geçidin eşit olmayan ölçeği yazıyı bozmasın diye
## ters ölçek uygulanır.
func _yola_cik_yazisini_olustur() -> void:
	var kapi := find_child("GecisKapisi", true, false) as Sprite2D
	var portal := kapi.get_node_or_null("Portal") as Sprite2D if kapi != null else null
	if portal != null:
		var tw := create_tween().set_loops()
		tw.tween_property(portal, "frame", portal.hframes - 1, 0.8).from(0)
	if kapi == null or kapi.get_node_or_null("YolaCikYazisi") != null:
		return
	var tutucu := Node2D.new()
	tutucu.name = "YolaCikYazisi"
	tutucu.position = yola_cik_yazi_ofseti
	if kapi.scale.x != 0.0 and kapi.scale.y != 0.0:
		tutucu.scale = Vector2(1.0 / kapi.scale.x, 1.0 / kapi.scale.y)
	tutucu.z_index = 5
	var isaret := EtkilesimIsareti.ekle(tutucu, Vector2(0.0, 24.0))
	isaret.merkez = Vector2(0.0, 80.0) - yola_cik_yazi_ofseti * kapi.scale - isaret.position
	isaret.menzil = ETKILESIM_MENZILI
	kapi.add_child(tutucu)

	var yazi := Label.new()
	yazi.name = "YolaCikLabel"
	yazi.text = "YOLA ÇIK"
	yazi.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	yazi.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	yazi.mouse_filter = Control.MOUSE_FILTER_IGNORE
	yazi.add_theme_font_size_override("font_size", 14)
	yazi.add_theme_color_override("font_color", Color(1.0, 0.86, 0.42, 1.0))
	yazi.add_theme_color_override("font_outline_color", Color(0.05, 0.03, 0.08, 1.0))
	yazi.add_theme_constant_override("outline_size", 5)
	yazi.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.9))
	yazi.add_theme_constant_override("shadow_offset_x", 1)
	yazi.add_theme_constant_override("shadow_offset_y", 1)
	tutucu.add_child(yazi)
	yazi.size = yazi.get_combined_minimum_size()
	yazi.position = -yazi.size * 0.5


func _kapida_tiklandi_mi(_event: InputEventMouseButton) -> bool:
	var kapi := find_child("GecisKapisi", true, false) as Sprite2D
	if kapi == null or kapi.texture == null:
		return false
	var tik_konumu := kapi.get_global_mouse_position()
	var boyut := kapi.texture.get_size() * kapi.global_scale
	var sol_ust := kapi.global_position if not kapi.centered else kapi.global_position - (boyut * 0.5)
	var dikdortgen := Rect2(sol_ust, boyut)
	return dikdortgen.has_point(tik_konumu)


func _kat1_sahnesine_gec() -> void:
	if _gecis_basladi:
		return
	_gecis_basladi = true
	var hedef_kat1 := _resolve_scene_path(KAT1_SAHNESI)
	# Yarım yolculuk varsa kaldığı odanın katı açılır.
	var veri := get_node_or_null("/root/OyunVerisi")
	if veri != null and veri.devam_sahnesi() != "":
		hedef_kat1 = veri.devam_sahnesi()
	print("KAT 1 GECIS TETIKLENDI -> ", hedef_kat1)
	if hedef_kat1 != "":
		if not GecisEfekti.sahneye(get_tree(), hedef_kat1):
			_gecis_basladi = false
	else:
		push_warning("Kat 1 sahnesi bulunamadı: " + KAT1_SAHNESI)
		_gecis_basladi = false


func _kutsal_agac_butonunu_olustur() -> void:
	var agac_tex := load(KUTSAL_AGAC_IKON) as Texture2D
	if agac_tex == null:
		push_warning("Kutsal ağaç görseli bulunamadı: " + KUTSAL_AGAC_IKON)
		return

	# Ağaç dünyada, y-sıralı: kam arkasına geçince ağaç saydamlaşır, köklerin içine girilmez.
	var govde := StaticBody2D.new()
	govde.name = "KutsalAgacEngeli"
	govde.position = kutsal_agac_konumu
	var sekil := CollisionPolygon2D.new()
	sekil.name = "Taban"
	sekil.polygon = PackedVector2Array(KUTSAL_AGAC_TABANI)
	govde.add_child(sekil)
	var on := Node2D.new()
	on.name = "On"
	on.set_script(ON_ENGEL)
	on.set("alan", Rect2(-100.0, -230.0, 200.0, 230.0))
	govde.add_child(on)

	var btn := TextureButton.new()
	btn.name = "KutsalAgacButon"
	btn.texture_normal = agac_tex
	btn.ignore_texture_size = true
	btn.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_CENTERED
	btn.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	btn.custom_minimum_size = kutsal_agac_boyutu
	btn.size = kutsal_agac_boyutu
	btn.position = Vector2(-kutsal_agac_boyutu.x * 0.5, -kutsal_agac_boyutu.y + 4.0)
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND

	btn.mouse_entered.connect(func() -> void:
		if not _gecis_basladi:
			btn.self_modulate = Color(1.2, 1.2, 1.2, 1.0)
	)
	btn.mouse_exited.connect(func() -> void:
		if not _gecis_basladi:
			btn.self_modulate = Color(1.0, 1.0, 1.0, 1.0)
	)
	btn.pressed.connect(_on_kutsal_agac_pressed)

	on.add_child(btn)
	get_node("Dunya").add_child(govde)
	var yildiz := GokHaritasi.yakilabilir(get_node_or_null("/root/OyunVerisi"))
	EtkilesimIsareti.ekle(govde, Vector2(0.0, -58.0), "Kutsal Ağaç" + (" · %d yıldız yakılabilir" % yildiz if yildiz > 0 else "")).menzil = ETKILESIM_MENZILI + 25.0


func _on_kutsal_agac_pressed() -> void:
	if _gecis_basladi:
		return
	_gecis_basladi = true

	var buton := find_child("KutsalAgacButon", true, false) as BaseButton
	if buton != null:
		buton.disabled = true

	_karakter_ustunde_efekt_oynat()

	await get_tree().create_timer(gecis_bekleme_suresi).timeout
	if not is_inside_tree():
		return

	var hedef_ikinci := _resolve_scene_path(IKINCI_KISIM_SAHNESI)
	if hedef_ikinci != "":
		if not GecisEfekti.sade(get_tree(), hedef_ikinci):
			_gecis_basladi = false
	else:
		push_warning("İkinci kısım sahnesi bulunamadı: " + IKINCI_KISIM_SAHNESI)
		_gecis_basladi = false


func _karakter_ustunde_efekt_oynat() -> void:
	var sheet := _load_asset_texture(KUTSAL_SUTUN_YOLU.get_file())
	if sheet == null:
		return

	var sutun_sayisi := maxi(1, int(sheet.get_width() / KARE_GENISLIK))
	var satir_sayisi := maxi(1, int(sheet.get_height() / KARE_YUKSEKLIK))
	var max_kare := mini(SUTUN_TOPLAM_KARE, sutun_sayisi * satir_sayisi)

	var frames := SpriteFrames.new()
	frames.set_animation_speed("default", SUTUN_FPS)
	frames.set_animation_loop("default", false)

	for i in range(max_kare):
		var col := i % sutun_sayisi
		@warning_ignore("integer_division")
		var row := i / sutun_sayisi
		var atlas := AtlasTexture.new()
		atlas.atlas = sheet
		atlas.region = Rect2(col * KARE_GENISLIK, row * KARE_YUKSEKLIK, KARE_GENISLIK, KARE_YUKSEKLIK)
		frames.add_frame("default", atlas)

	var ofset := _aktif_sutun_ofseti()

	var efekt := AnimatedSprite2D.new()
	efekt.name = "KutsalIsikSutunu"
	efekt.sprite_frames = frames
	efekt.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	efekt.centered = true
	efekt.scale = sutun_olcegi
	efekt.position = ofset
	efekt.z_index = 100

	if _karakter != null and _karakter.is_inside_tree():
		_karakter.add_child(efekt)
	else:
		efekt.position = dogum_konumu + karakter_asagi_ofset + _aktif_ayak_ofseti() + ofset
		add_child(efekt)

	efekt.play("default")


func karo_dunya(karo: Vector2i) -> Vector2:
	if zemin_layer == null:
		return Vector2.ZERO
	return zemin_layer.map_to_local(karo)


func dunya_karo(konum: Vector2) -> Vector2i:
	if zemin_layer == null:
		return Vector2i.ZERO
	return zemin_layer.local_to_map(konum)


func harita_merkezi() -> Vector2:
	return karo_dunya(MERKEZ_KARO)


## Kamın E ile yapabileceği iş: "gecit", "agac" ya da "".
func yakindaki() -> String:
	if _karakter == null:
		return ""
	var kapi := find_child("GecisKapisi", true, false) as Node2D
	if kapi != null and _karakter.global_position.distance_to(kapi.global_position + Vector2(0.0, 80.0)) < ETKILESIM_MENZILI:
		return "gecit"
	if _karakter.global_position.distance_to(kutsal_agac_konumu) < ETKILESIM_MENZILI + 25.0:
		return "agac"
	return ""


func _unhandled_input(olay: InputEvent) -> void:
	if olay is InputEventKey and olay.pressed and not olay.echo and olay.physical_keycode == KEY_E and not _gecis_basladi:
		match yakindaki():
			"gecit":
				_kat1_sahnesine_gec()
			"agac":
				_on_kutsal_agac_pressed()
		return
	if olay is InputEventMouseButton and olay.pressed and olay.button_index == MOUSE_BUTTON_LEFT:
		if not _gecis_basladi and _kapida_tiklandi_mi(olay):
			_kat1_sahnesine_gec()
			return
	if olay.is_action_pressed("ui_cancel"):
		_on_oba_geri_pressed()
