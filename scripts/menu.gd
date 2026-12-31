extends Control

# Düğümler
@onready var kayan_yildizlar: AnimatedSprite2D = get_node_or_null("KayanYildizlar")
@onready var kutup_yildizi: TextureRect = get_node_or_null("KutupYildizi")
@onready var logo: TextureRect = get_node_or_null("Logo")
@onready var genc_kam: TextureRect = get_node_or_null("GencKam")
@onready var erkek_kam: TextureRect = get_node_or_null("ErkekKam")
@onready var yildirim_efekti: AnimatedSprite2D = get_node_or_null("YildirimEfekti")
@onready var fog_layer: TextureRect = get_node_or_null("FogLayer")
@onready var ayarlar_paneli: Control = get_node_or_null("AyarlarPaneli")
@onready var gok_kitabi_paneli: Control = get_node_or_null("GokKitabiPaneli")
@onready var karakter_secim_paneli: Control = get_node_or_null("KarakterSecimPaneli")
@onready var btn_kadin_kam: Button = get_node_or_null("KarakterSecimPaneli/MarginContainer/VBoxContainer/CardsContainer/BtnKadinKam")
@onready var btn_erkek_kam: Button = get_node_or_null("KarakterSecimPaneli/MarginContainer/VBoxContainer/CardsContainer/BtnErkekKam")
@onready var btn_karakter_geri: TextureButton = get_node_or_null("KarakterSecimPaneli/MarginContainer/VBoxContainer/FooterButtons/BtnKarakterGeri")
@onready var btn_karakter_devam: TextureButton = get_node_or_null("KarakterSecimPaneli/MarginContainer/VBoxContainer/FooterButtons/BtnKarakterDevam")
@onready var takvim_secim_paneli: Control = get_node_or_null("TakvimSecimPaneli")
@onready var takvim_cark: TextureRect = get_node_or_null("TakvimSecimPaneli/MarginContainer/VBoxContainer/TakvimMask/TakvimCark")
@onready var takvim_ok: TextureRect = get_node_or_null("TakvimSecimPaneli/MarginContainer/VBoxContainer/TakvimMask/TakvimOk")
@onready var takvim_ad_label: Label = get_node_or_null("TakvimSecimPaneli/MarginContainer/VBoxContainer/TakvimAdLabel")
@onready var takvim_anlam_label: Label = get_node_or_null("TakvimSecimPaneli/MarginContainer/VBoxContainer/TakvimAnlamLabel")
@onready var btn_takvim_geri: TextureButton = get_node_or_null("TakvimSecimPaneli/MarginContainer/VBoxContainer/FooterButtons/BtnTakvimGeri")
@onready var btn_takvim_yeniden: TextureButton = get_node_or_null("TakvimSecimPaneli/MarginContainer/VBoxContainer/FooterButtons/BtnTakvimYeniden")
@onready var btn_takvim_devam: TextureButton = get_node_or_null("TakvimSecimPaneli/MarginContainer/VBoxContainer/FooterButtons/BtnTakvimDevam")
@onready var ay_evresi_secim_paneli: Control = get_node_or_null("AyEvresiSecimPaneli")
@onready var ay_icon: TextureRect = get_node_or_null("AyEvresiSecimPaneli/MarginContainer/VBoxContainer/AyIcon")
@onready var ay_ad_label: Label = get_node_or_null("AyEvresiSecimPaneli/MarginContainer/VBoxContainer/AyAdLabel")
@onready var ay_etki_label: Label = get_node_or_null("AyEvresiSecimPaneli/MarginContainer/VBoxContainer/AyEtkiLabel")
@onready var btn_ay_geri: TextureButton = get_node_or_null("AyEvresiSecimPaneli/MarginContainer/VBoxContainer/FooterButtons/BtnAyGeri")
@onready var btn_ay_yeniden: TextureButton = get_node_or_null("AyEvresiSecimPaneli/MarginContainer/VBoxContainer/FooterButtons/BtnAyYeniden")
@onready var btn_ay_basla: TextureButton = get_node_or_null("AyEvresiSecimPaneli/MarginContainer/VBoxContainer/FooterButtons/BtnAyBasla")
@onready var tam_ekran_check: CheckBox = get_node_or_null("AyarlarPaneli/MarginContainer/VBoxContainer/TamEkranCheck")
@onready var menu_muzik: AudioStreamPlayer = get_node_or_null("MenuMuzik")
@onready var ses_slider: HSlider = get_node_or_null("AyarlarPaneli/MarginContainer/VBoxContainer/HBoxContainer/SesSlider")
@onready var ses_deger_label: Label = get_node_or_null("AyarlarPaneli/MarginContainer/VBoxContainer/HBoxContainer/SesDegerLabel")

const STAR_ROTATION_SPEED: float = 0.1
const LIGHTNING_REVEAL_FRAME: int = 23
const YAZGI_KAYIT_YOLU := "user://yazgi_kaydi.save"
const HARITA_SAHNE_YOLU := "res://scenes/bozkir_haritasi.tscn"

## Yeni Yolculuk seçimine geçmeden önce gösterilen giriş hikâyesi.
const GIRIS_HIKAYESI := "Kutup Yıldızı göğe çakılmış bir kazıktır: Altın Kazık. Ona iki at bağlıdır ve her gece Yedi Kurt (Büyük Ayı) onları kovalar. Kurtlar atları yakalarsa kıyamet kopacaktır. Bir gece zincir gevşer ve kurtlar atlara hiç olmadığı kadar yaklaşır.\nSen obanın genç kamısın. Bir fırtınada yıldırım çarpar ve kam olarak uyanırsın. Kamlar ruhlarıyla göğe yolculuk edebilir. Görevin: Altın Kazık'a çıkıp atları Yedi Kurt'tan korumak."

@export var sol_menu_sol_bosluk: int = 6

var _active_tweens: Dictionary = {}
var _card_tweens: Dictionary = {}
var _characters_revealed: bool = false
var _fog_revealed: bool = false
var _fog_time: float = 0.0
var secilen_karakter: String = ""
var secilen_ay_evresi: int = 0
var secilen_takvim_yili: int = 0
var secilen_takimyildiz_index: int = 0
var secilen_takimyildiz: String = ""
var secilen_yazgi_sozu: String = ""
var _takvim_tween: Tween
var _yazgi_perdesi: ColorRect
var _yola_cik_gecis_aktif: bool = false

# Kodla oluşturulan dinamik paneller
var _takimyildiz_secim_paneli: PanelContainer
var _ty_ad_label: Label
var _ty_kol_label: Label
var _ty_etki_label: Label
var _ty_soz_label: Label
var _kader_rehberi_paneli: PanelContainer
var _giris_hikayesi_katmani: CanvasLayer

const AY_EVRELERI: Array[Dictionary] = [
	{"ad": "Yeni Ay", "etki": "Gizlilik ve içsel sezgi güçlenir (Ay kolu %0 temel)."},
	{"ad": "Hilal", "etki": "Çeviklik ve keşif ruhu artar (Ay kolu +%15)."},
	{"ad": "İlk Dördün", "etki": "Dayanıklılık ve irade yükselir (Ay kolu +%25)."},
	{"ad": "Dolunay", "etki": "Kamlık enerjisi ve bilgelik doruğa çıkar (Ay kolu +%40)."}
]

const TAKVIM_HAYVANLARI: Array[Dictionary] = [
	{"ad": "Sıçgan (Sıçan) Yılı", "anlam": "Hareket, sezgi, dinamizm: Kamın ve tüm düşmanların hareket ve saldırı hızı +%20."},
	{"ad": "Ud (Öküz) Yılı", "anlam": "Sakinlik, akıl, bilinç: Düşman yapay zekâsı yükselir; saldırılardan kaçar ve kuşatır."},
	{"ad": "Bars (Pars) Yılı", "anlam": "Atılganlık, kavga, hırs: Düşmanlar +%30 daha sık saldırır, geri çekilmez; tarafsız varlıklar saldırır."},
	{"ad": "Tavışgan (Tavşan) Yılı", "anlam": "Merhamet, korkaklık: Tarafsız varlıklara saldırı işlemez ve hasar vermez."},
	{"ad": "Luu (Ejder / Balık) Yılı", "anlam": "Talih, zenginlik, çoğalma: Düşmanlardan Akça düşer; her katta Luu Tüccarı özel eşyalar satar."},
	{"ad": "Yılan Yılı", "anlam": "Saygı, hürmet, korku: Bossların canı +%30 ve her faza yeni saldırı eklenir; ödül bir kat artar."},
	{"ad": "Yunt (At) Yılı", "anlam": "Acele, telaş, sürat: Savaş odalarında süre sınırı vardır (60 sn, elit 90 sn); bitince her 3 sn hasar."},
	{"ad": "Koy (Koyun) Yılı", "anlam": "Sevgi, dürüstlük, çokluk: Oda sonunda 1-3 şifalı ot düşer, düşman sayısı +%30 artar, İpek Kervanı çıkar."},
	{"ad": "Biçin (Maymun) Yılı", "anlam": "Eğlence, kurnazlık: Teraziyi Kara'ya kaydıran etkiler x1.5 olur."},
	{"ad": "Takagu (Tavuk) Yılı", "anlam": "İsyan, cimrilik, kıtlık: Eşya seçenekleri 3 yerine 2'ye düşer, Kut ödülü -%30 azalır."},
	{"ad": "İt (Köpek) Yılı", "anlam": "Sadakat, hissiyat, bağlılık: Canı %20 altı kurt/köpek düşmana yaklaşıp eğilince 1 dost edinilir."},
	{"ad": "Tonguz (Domuz) Yılı", "anlam": "Karmaşa ve sükûnet: Eşyalar, gök olayları ve düşmanlar karışır; gök olayı ihtimali %30 olur."}
]

const TAKIMYILDIZ_IHTIMALLERI: Array[Dictionary] = [
	{
		"id": "merkut",
		"ad": "Merküt",
		"kollar": "Komşu Kollar: Gün + Ay",
		"etki": "Tam Güçte (Bu Run): Kanatları Ay ve Güneş olan kuş; Ay evresi yükseldikçe yanma hasarı artar. (Ülker ve Üç Maral yarı güçte kalır.)"
	},
	{
		"id": "ulker",
		"ad": "Ülker",
		"kollar": "Komşu Kollar: Ay + Yıldız",
		"etki": "Tam Güçte (Bu Run): Saldırılar %15 ihtimalle düşmanı dondurur. (Merküt ve Üç Maral yarı güçte kalır.)"
	},
	{
		"id": "uc_maral",
		"ad": "Üç Maral",
		"kollar": "Komşu Kollar: Yıldız + Gün",
		"etki": "Tam Güçte (Bu Run): Düşman öldürmek atılmanı (dash) yeniler. (Merküt ve Ülker yarı güçte kalır.)"
	}
]

const YAZGI_SOZU_IHTIMALLERI: Array[String] = [
	"\"Çakay Han yayını germiş.\" » Yıldırım olayı daha sık görülür.",
	"\"Ay Ata bu gece yorgun.\" » Ay Tutulması daha sık görülür.",
	"\"Yedi Kurt bu gece aç.\" » Yedi Kurt Koşusu daha sık görülür.",
	"\"Ülker bu gece yüksekte.\" » Ülker'in Soğuğu daha sık görülür.",
	"\"Gökten ateş yağacak.\" » Kayan Yıldız Yağmuru daha sık görülür.",
	"\"Ay Ata bu gece dolgun.\" » Dolunay daha sık görülür."
]

var _card_style_normal: StyleBoxFlat
var _card_style_hover: StyleBoxFlat
var _card_style_selected: StyleBoxFlat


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
	if DisplayServer.get_name() != "headless":
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)

	var sahnede_dugum_var := (
		karakter_secim_paneli != null
		or takvim_secim_paneli != null
		or ay_evresi_secim_paneli != null
		or find_child("BtnYeniYolculuk", true, false) != null
	)

	if sahnede_dugum_var:
		_setup_scene_nodes()
	else:
		_build_ui_from_code()

	# Kayıt, panel kurulumundan SONRA okunur: _setup_karakter_secim_paneli seçimi sıfırlar.
	_kayitli_yazgilari_yukle()

	_yazgi_perdesini_olustur()
	_takimyildiz_secim_panelini_olustur()
	_start_lightning_loop()



func _yazgi_perdesini_olustur() -> void:
	if _yazgi_perdesi != null:
		return
	_yazgi_perdesi = ColorRect.new()
	_yazgi_perdesi.name = "YazgiSecimPerdesi"
	_yazgi_perdesi.color = Color(0.03, 0.05, 0.10, 0.88)
	_yazgi_perdesi.set_anchors_preset(Control.PRESET_FULL_RECT)
	_yazgi_perdesi.mouse_filter = Control.MOUSE_FILTER_STOP
	_yazgi_perdesi.visible = false
	add_child(_yazgi_perdesi)

	for p in [karakter_secim_paneli, takvim_secim_paneli, ay_evresi_secim_paneli, _takimyildiz_secim_paneli, _kader_rehberi_paneli]:
		if p != null and p.get_parent() == self:
			move_child(p, get_child_count() - 1)


func _yazgi_paneli_ac(panel: Control) -> void:
	_hide_all_panels()
	if _yazgi_perdesi != null:
		_yazgi_perdesi.visible = true
		if _yazgi_perdesi.get_parent() == self:
			move_child(_yazgi_perdesi, get_child_count() - 1)
	if panel != null:
		panel.visible = true
		if panel.get_parent() == self:
			move_child(panel, get_child_count() - 1)


func _process(delta: float) -> void:
	if kutup_yildizi:
		kutup_yildizi.rotation += STAR_ROTATION_SPEED * delta
	if _fog_revealed and fog_layer != null and fog_layer.visible:
		_fog_time += delta
		fog_layer.position.x = -64.0 + sin(_fog_time * 0.25) * 48.0


func _setup_scene_nodes() -> void:
	if kutup_yildizi:
		kutup_yildizi.pivot_offset = kutup_yildizi.size / 2.0

	for karakter in [genc_kam, erkek_kam]:
		if karakter:
			karakter.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			_hide_character_initially(karakter)
	if yildirim_efekti:
		yildirim_efekti.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if kayan_yildizlar:
		kayan_yildizlar.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		kayan_yildizlar.modulate.a = 0.65
		if not kayan_yildizlar.is_playing():
			kayan_yildizlar.play("default")

	resized.connect(_align_lightning_to_character)
	resized.connect(_align_shooting_stars)
	call_deferred("_align_lightning_to_character")
	call_deferred("_align_shooting_stars")

	_setup_sliced_menu_buttons()
	_setup_panel_buttons()
	_setup_fog_layer()

	if ayarlar_paneli:
		var ayarlar_kapat = ayarlar_paneli.find_child("BtnKapat", true, false) as TextureButton
		if ayarlar_kapat and not ayarlar_kapat.pressed.is_connected(_on_ayarlar_kapat_pressed):
			ayarlar_kapat.pressed.connect(_on_ayarlar_kapat_pressed)

	if gok_kitabi_paneli:
		var gok_kitabi_kapat = gok_kitabi_paneli.find_child("BtnKapat", true, false) as TextureButton
		if gok_kitabi_kapat and not gok_kitabi_kapat.pressed.is_connected(_on_gok_kitabi_kapat_pressed):
			gok_kitabi_kapat.pressed.connect(_on_gok_kitabi_kapat_pressed)

	if ses_slider:
		ses_slider.value = Ayarlar.ses
		ses_slider.value_changed.connect(_on_ses_slider_changed)
		_on_ses_slider_changed(ses_slider.value)
	if tam_ekran_check:
		var is_fs := DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN or DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN
		tam_ekran_check.button_pressed = is_fs
		tam_ekran_check.toggled.connect(_on_tam_ekran_toggled)

	_setup_menu_music()
	_setup_karakter_secim_paneli()
	_setup_takvim_secim_paneli()
	_setup_ay_evresi_secim_paneli()


func _on_ayarlar_kapat_pressed() -> void:
	if ayarlar_paneli:
		ayarlar_paneli.visible = false
	if _yazgi_perdesi:
		_yazgi_perdesi.visible = false


func _on_gok_kitabi_kapat_pressed() -> void:
	if gok_kitabi_paneli:
		gok_kitabi_paneli.visible = false
	if _yazgi_perdesi:
		_yazgi_perdesi.visible = false


func _align_lightning_to_character() -> void:
	if yildirim_efekti == null or genc_kam == null:
		return

	var height_ratio: float = genc_kam.size.y / 128.0
	if erkek_kam != null:
		var genc_center_x: float = genc_kam.position.x + genc_kam.size.x * 0.5
		var erkek_center_x: float = erkek_kam.position.x + erkek_kam.size.x * 0.5
		var mid_x: float = (genc_center_x + erkek_center_x) * 0.5
		var bottom_y: float = maxf(genc_kam.position.y + genc_kam.size.y, erkek_kam.position.y + erkek_kam.size.y)
		var span_x: float = absf(erkek_center_x - genc_center_x)
		var scale_x: float = maxf(height_ratio, (span_x + genc_kam.size.x * 0.5) / 104.0)
		var scale_y: float = height_ratio * 1.08
		yildirim_efekti.scale = Vector2(scale_x, scale_y)
		yildirim_efekti.position = Vector2(mid_x, bottom_y - 4.0 * height_ratio)
	else:
		yildirim_efekti.scale = Vector2(height_ratio, height_ratio)
		yildirim_efekti.position = genc_kam.position + Vector2(genc_kam.size.x * 0.5, genc_kam.size.y - 4.0 * height_ratio)


func _align_shooting_stars() -> void:
	if kayan_yildizlar == null:
		return
	var vp_size: Vector2 = get_viewport_rect().size
	if vp_size.x <= 0.0 or vp_size.y <= 0.0:
		return
	var sky_height: float = vp_size.y * 0.64
	kayan_yildizlar.scale = Vector2(vp_size.x / 320.0, sky_height / 180.0)
	kayan_yildizlar.position = Vector2(vp_size.x * 0.5, sky_height * 0.5)


func _hide_character_initially(karakter: TextureRect) -> void:
	karakter.visible = false
	karakter.modulate.a = 0.0


func _reveal_characters() -> void:
	if _characters_revealed:
		return
	_characters_revealed = true

	var tween := create_tween().set_parallel(true).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	for karakter in [genc_kam, erkek_kam]:
		if karakter != null:
			karakter.visible = true
			karakter.modulate = Color(1.6, 1.6, 1.6, 0.0)
			tween.tween_property(karakter, "modulate", Color(1.0, 1.0, 1.0, 1.0), 0.25)


func _on_lightning_frame_changed() -> void:
	if not _characters_revealed and yildirim_efekti != null and yildirim_efekti.frame >= LIGHTNING_REVEAL_FRAME:
		_reveal_characters()


func _start_lightning_loop() -> void:
	if yildirim_efekti == null:
		return

	yildirim_efekti.visible = false
	yildirim_efekti.stop()
	yildirim_efekti.frame = 0
	if not yildirim_efekti.frame_changed.is_connected(_on_lightning_frame_changed):
		yildirim_efekti.frame_changed.connect(_on_lightning_frame_changed)

	await get_tree().create_timer(0.5).timeout
	if not is_inside_tree():
		return

	while is_inside_tree() and yildirim_efekti != null:
		yildirim_efekti.visible = true
		yildirim_efekti.frame = 0
		yildirim_efekti.play("default")
		await yildirim_efekti.animation_finished
		if not is_inside_tree():
			return

		_reveal_characters()
		_reveal_fog()

		yildirim_efekti.visible = false
		yildirim_efekti.stop()
		yildirim_efekti.frame = 0

		var bekleme_suresi: float = randf_range(3.0, 6.0)
		await get_tree().create_timer(bekleme_suresi).timeout


func _menu_buton_hizalarini_esitle() -> void:
	var btn_isimler := ["BtnYeniYolculuk", "BtnDevamEt", "BtnYazgiYetenekler", "BtnAyarlar", "BtnCikis"]
	for ad in btn_isimler:
		var btn := find_child(ad, true, false) as TextureButton
		if btn == null:
			continue
		btn.position.x = 0.0
		btn.offset_left = 0.0
		btn.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN


func _setup_sliced_menu_buttons() -> void:
	var norm_sheet: Texture2D = _load_asset_texture("buton_normal.png")
	var hover_sheet: Texture2D = _load_asset_texture("buton_hover.png")
	var configs: Array[Dictionary] = [
		{"name": "BtnYeniYolculuk", "text": "Yeni Yolculuk", "region": Rect2(0, 18, 256, 45), "cb": _on_yeni_yolculuk_pressed},
		{"name": "BtnDevamEt", "text": "Devam Et", "region": Rect2(0, 71, 256, 39), "cb": _on_devam_et_pressed},
		{"name": "BtnYazgiYetenekler", "text": "Yazgı ve Yetenekler", "font_size": 9, "region": Rect2(0, 116, 256, 39), "cb": _on_yazgi_yetenekler_pressed},
		{"name": "BtnAyarlar", "text": "Ayarlar", "region": Rect2(0, 161, 256, 39), "cb": _on_ayarlar_pressed},
		{"name": "BtnCikis", "text": "Çıkış", "region": Rect2(0, 208, 256, 33), "cb": _on_cikis_pressed}
	]
	for cfg in configs:
		var btn := find_child(cfg["name"], true, false) as TextureButton
		if btn == null:
			continue
		if norm_sheet != null:
			var norm_atlas := AtlasTexture.new()
			norm_atlas.atlas = norm_sheet
			norm_atlas.region = cfg["region"]
			btn.texture_normal = norm_atlas
		if hover_sheet != null:
			var hover_atlas := AtlasTexture.new()
			hover_atlas.atlas = hover_sheet
			hover_atlas.region = cfg["region"]
			btn.texture_hover = hover_atlas
		btn.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		btn.ignore_texture_size = true
		btn.stretch_mode = TextureButton.STRETCH_SCALE
		btn.custom_minimum_size = Vector2(156, 26)
		btn.size = Vector2(156, 26)
		btn.position.x = 0.0
		var lbl := btn.get_node_or_null("Label") as Label
		if lbl != null:
			lbl.text = cfg["text"]
			lbl.visible = true
			if cfg.has("font_size"):
				lbl.add_theme_font_size_override("font_size", cfg["font_size"])
		_bind_button(cfg["name"], cfg["cb"])
	_menu_buton_hizalarini_esitle()
	call_deferred("_menu_buton_hizalarini_esitle")


func _get_panel_button_atlas() -> AtlasTexture:
	var sheet := _load_asset_texture("buton_type.png")
	if sheet == null:
		return null
	var atlas := AtlasTexture.new()
	atlas.atlas = sheet
	atlas.region = Rect2(29, 205, 198, 42)
	return atlas


func _apply_panel_button_style(btn: TextureButton, min_size: Vector2 = Vector2.ZERO) -> void:
	if btn == null:
		return
	var atlas := _get_panel_button_atlas()
	if atlas != null:
		btn.texture_normal = atlas
		btn.texture_hover = atlas
		btn.texture_pressed = atlas
	btn.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	btn.ignore_texture_size = true
	btn.stretch_mode = TextureButton.STRETCH_SCALE
	if min_size != Vector2.ZERO:
		btn.custom_minimum_size = min_size
	if not btn.mouse_entered.is_connected(_on_panel_btn_hover):
		btn.mouse_entered.connect(_on_panel_btn_hover.bind(btn))
	if not btn.mouse_exited.is_connected(_on_panel_btn_unhover):
		btn.mouse_exited.connect(_on_panel_btn_unhover.bind(btn))


func _on_panel_btn_hover(btn: TextureButton) -> void:
	btn.self_modulate = Color(1.2, 1.2, 1.2, 1.0)


func _on_panel_btn_unhover(btn: TextureButton) -> void:
	btn.self_modulate = Color(1.0, 1.0, 1.0, 1.0)


func _setup_panel_buttons() -> void:
	for panel in [ayarlar_paneli, gok_kitabi_paneli, karakter_secim_paneli, takvim_secim_paneli, ay_evresi_secim_paneli]:
		if panel == null:
			continue
		for node in panel.find_children("*", "TextureButton", true, false):
			var btn := node as TextureButton
			if btn != null:
				_apply_panel_button_style(btn)


func _setup_fog_layer() -> void:
	if fog_layer == null:
		return
	fog_layer.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	fog_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fog_layer.visible = false
	fog_layer.modulate.a = 0.0
	var fog_sheet := _load_asset_texture("fog.png")
	if fog_sheet != null:
		var fog_atlas := AtlasTexture.new()
		fog_atlas.atlas = fog_sheet
		fog_atlas.region = Rect2(0, 0, minf(640.0, fog_sheet.get_width()), minf(180.0, fog_sheet.get_height()))
		fog_layer.texture = fog_atlas


func _reveal_fog() -> void:
	if _fog_revealed or fog_layer == null or fog_layer.texture == null:
		return
	_fog_revealed = true
	fog_layer.visible = true
	fog_layer.modulate.a = 0.0
	var tween := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tween.tween_property(fog_layer, "modulate:a", 0.25, 1.5)


func _bind_button(btn_name: String, on_click: Callable) -> void:
	var btn := find_child(btn_name, true, false) as TextureButton
	if btn:
		btn.mouse_entered.connect(_on_button_hover.bind(btn))
		btn.mouse_exited.connect(_on_button_unhover.bind(btn))
		btn.focus_entered.connect(_on_button_hover.bind(btn))
		btn.focus_exited.connect(_on_button_unhover.bind(btn))
		if not btn.pressed.is_connected(on_click):
			btn.pressed.connect(on_click)


func _on_button_hover(btn: TextureButton) -> void:
	if _active_tweens.has(btn) and _active_tweens[btn].is_valid():
		_active_tweens[btn].kill()

	var tween := create_tween().set_parallel(true).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tween.tween_property(btn, "position:x", 6.0, 0.15)
	tween.tween_property(btn, "self_modulate", Color(1.25, 1.25, 1.25, 1.0), 0.15)
	_active_tweens[btn] = tween


func _on_button_unhover(btn: TextureButton) -> void:
	if _active_tweens.has(btn) and _active_tweens[btn].is_valid():
		_active_tweens[btn].kill()

	var tween := create_tween().set_parallel(true).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tween.tween_property(btn, "position:x", 0.0, 0.15)
	tween.tween_property(btn, "self_modulate", Color(1.0, 1.0, 1.0, 1.0), 0.15)
	_active_tweens[btn] = tween


func _hide_all_panels() -> void:
	for p in [ayarlar_paneli, gok_kitabi_paneli, karakter_secim_paneli, takvim_secim_paneli, ay_evresi_secim_paneli, _takimyildiz_secim_paneli, _kader_rehberi_paneli]:
		if p != null:
			p.visible = false
	if _yazgi_perdesi != null:
		_yazgi_perdesi.visible = false


# -------------------------------------------------------------
# 4. ADIM: TAKIMYILDIZ & YAZGI SÖZÜ PANELİ (GÖRSELSİZ METİN PANELİ)
# -------------------------------------------------------------
func _takimyildiz_secim_panelini_olustur() -> void:
	if _takimyildiz_secim_paneli != null:
		return

	_takimyildiz_secim_paneli = PanelContainer.new()
	_takimyildiz_secim_paneli.name = "TakimyildizSecimPaneli"
	_takimyildiz_secim_paneli.visible = false
	_takimyildiz_secim_paneli.set_anchors_preset(Control.PRESET_CENTER)
	_takimyildiz_secim_paneli.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_takimyildiz_secim_paneli.grow_vertical = Control.GROW_DIRECTION_BOTH
	_takimyildiz_secim_paneli.custom_minimum_size = Vector2(460, 235)

	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.06, 0.08, 0.14, 0.97)
	sb.border_color = Color(0.85, 0.72, 0.35, 1.0)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(6)
	sb.content_margin_left = 18
	sb.content_margin_right = 18
	sb.content_margin_top = 14
	sb.content_margin_bottom = 14
	_takimyildiz_secim_paneli.add_theme_stylebox_override("panel", sb)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 8)
	_takimyildiz_secim_paneli.add_child(vbox)

	var baslik := Label.new()
	baslik.text = "UFKUN ÜSTÜNDEKİ TAKIMYILDIZ"
	baslik.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	baslik.add_theme_font_size_override("font_size", 14)
	baslik.add_theme_color_override("font_color", Color(1.0, 0.85, 0.35))
	vbox.add_child(baslik)

	_ty_ad_label = Label.new()
	_ty_ad_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_ty_ad_label.add_theme_font_size_override("font_size", 16)
	_ty_ad_label.add_theme_color_override("font_color", Color(1.0, 0.98, 0.90))
	vbox.add_child(_ty_ad_label)

	_ty_kol_label = Label.new()
	_ty_kol_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_ty_kol_label.add_theme_font_size_override("font_size", 11)
	_ty_kol_label.add_theme_color_override("font_color", Color(0.72, 0.85, 1.0))
	vbox.add_child(_ty_kol_label)

	_ty_etki_label = Label.new()
	_ty_etki_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_ty_etki_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_ty_etki_label.add_theme_font_size_override("font_size", 11)
	_ty_etki_label.add_theme_color_override("font_color", Color(0.92, 0.94, 0.98))
	vbox.add_child(_ty_etki_label)

	_ty_soz_label = Label.new()
	_ty_soz_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_ty_soz_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_ty_soz_label.add_theme_font_size_override("font_size", 11)
	_ty_soz_label.add_theme_color_override("font_color", Color(1.0, 0.82, 0.45))
	vbox.add_child(_ty_soz_label)

	var footer := HBoxContainer.new()
	footer.alignment = BoxContainer.ALIGNMENT_CENTER
	footer.add_theme_constant_override("separation", 12)
	vbox.add_child(footer)

	var btn_geri := _create_panel_button("BtnTyGeri", "Geri", Vector2(105, 28))
	btn_geri.pressed.connect(func() -> void:
		_yazgi_paneli_ac(ay_evresi_secim_paneli)
	)
	footer.add_child(btn_geri)

	var btn_yeniden := _create_panel_button("BtnTyYeniden", "Gök Döndür", Vector2(125, 28))
	btn_yeniden.pressed.connect(_roll_takimyildiz)
	footer.add_child(btn_yeniden)

	var btn_basla := _create_panel_button("BtnTyBasla", "Yola Çık", Vector2(115, 28))
	btn_basla.pressed.connect(_on_yola_cik_pressed)
	footer.add_child(btn_basla)

	add_child(_takimyildiz_secim_paneli)


func _roll_takimyildiz() -> void:
	secilen_takimyildiz_index = randi_range(0, TAKIMYILDIZ_IHTIMALLERI.size() - 1)
	var ty_veri: Dictionary = TAKIMYILDIZ_IHTIMALLERI[secilen_takimyildiz_index]
	secilen_takimyildiz = str(ty_veri["ad"])

	if secilen_takvim_yili == 7:
		secilen_yazgi_sozu = "\"Tatlı söze, yumuşak ipeğe kanma.\" » İpek Kervanı çıkar."
	else:
		secilen_yazgi_sozu = YAZGI_SOZU_IHTIMALLERI[randi_range(0, YAZGI_SOZU_IHTIMALLERI.size() - 1)]

	if _ty_ad_label:
		_ty_ad_label.text = "• " + secilen_takimyildiz + " •"
	if _ty_kol_label:
		_ty_kol_label.text = str(ty_veri["kollar"])
	if _ty_etki_label:
		_ty_etki_label.text = str(ty_veri["etki"])
	if _ty_soz_label:
		_ty_soz_label.text = "Yazgı Sözü: " + secilen_yazgi_sozu


# -------------------------------------------------------------
# KADER YAZGISI BİLGİLENDİRME PANELİ (TÜM İHTİMALLER)
# -------------------------------------------------------------
func _secilen_yazgi_ozeti_metni() -> String:
	var kar_metin := "Erkek Kam" if secilen_karakter == "erkek" else ("Kadın Kam" if secilen_karakter == "kadin" else "Henüz Seçilmedi")
	var yil_ad := str(TAKVIM_HAYVANLARI[secilen_takvim_yili]["ad"]) if secilen_karakter != "" else "Henüz Seçilmedi"
	var ay_ad := str(AY_EVRELERI[secilen_ay_evresi]["ad"]) if secilen_karakter != "" else "Henüz Seçilmedi"
	var ty_ad := secilen_takimyildiz if secilen_takimyildiz != "" else "Henüz Seçilmedi"
	var soz_ad := secilen_yazgi_sozu if secilen_yazgi_sozu != "" else "Henüz Yazılmadı"

	return "[MEVCUT SEÇİLİ YAZGIN]\n• Kam: %s\n• Takvim Yılı: %s\n• Ay Evresi: %s\n• Aktif Takımyıldız (Tam Güç): %s\n• Yazgı Sözü: %s" % [
		kar_metin, yil_ad, ay_ad, ty_ad, soz_ad
	]


func _kazanilan_yetenekler_metni() -> String:
	var yetenekler: Array = []
	var veri := get_node_or_null("/root/OyunVerisi")
	if veri != null and "kazanilan_yetenekler" in veri:
		yetenekler = veri.kazanilan_yetenekler
	if yetenekler.is_empty():
		return "[KAZANILAN YETENEKLER]\n• Henüz yetenek kazanılmadı. Yetenekler yolculuk boyunca kazanılır."
	var satirlar: Array[String] = []
	for y in yetenekler:
		satirlar.append("• " + str(y))
	return "[KAZANILAN YETENEKLER]\n" + "\n".join(satirlar)


## Panelde yalnızca oyuncunun Yeni Yolculuk'ta çıkan yazgısı ve kazandığı yetenekler
## gösterilir; tüm ihtimallerin listesi bilinçli olarak gizli tutulur.
func _kader_yazgisi_rehber_metni() -> String:
	return "%s\n\n%s" % [_secilen_yazgi_ozeti_metni(), _kazanilan_yetenekler_metni()]


func _kader_rehberi_panelini_ac() -> void:
	_hide_all_panels()
	if _yazgi_perdesi != null:
		_yazgi_perdesi.visible = true
		if _yazgi_perdesi.get_parent() == self:
			move_child(_yazgi_perdesi, get_child_count() - 1)

	if _kader_rehberi_paneli == null:
		_kader_rehberi_paneli = PanelContainer.new()
		_kader_rehberi_paneli.name = "YazgiYeteneklerPaneli"
		_kader_rehberi_paneli.set_anchors_preset(Control.PRESET_CENTER)
		_kader_rehberi_paneli.grow_horizontal = Control.GROW_DIRECTION_BOTH
		_kader_rehberi_paneli.grow_vertical = Control.GROW_DIRECTION_BOTH
		_kader_rehberi_paneli.custom_minimum_size = Vector2(540, 290)

		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0.06, 0.08, 0.14, 0.98)
		sb.border_color = Color(0.85, 0.72, 0.35, 1.0)
		sb.set_border_width_all(2)
		sb.set_corner_radius_all(6)
		sb.content_margin_left = 14
		sb.content_margin_right = 14
		sb.content_margin_top = 12
		sb.content_margin_bottom = 12
		_kader_rehberi_paneli.add_theme_stylebox_override("panel", sb)

		var vbox := VBoxContainer.new()
		vbox.add_theme_constant_override("separation", 8)
		_kader_rehberi_paneli.add_child(vbox)

		var baslik := Label.new()
		baslik.text = "YAZGI VE YETENEKLER"
		baslik.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		baslik.add_theme_font_size_override("font_size", 14)
		baslik.add_theme_color_override("font_color", Color(1.0, 0.85, 0.35))
		vbox.add_child(baslik)

		var scroll := ScrollContainer.new()
		scroll.custom_minimum_size = Vector2(510, 210)
		scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
		scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		vbox.add_child(scroll)

		var lbl := Label.new()
		lbl.name = "RehberMetni"
		lbl.custom_minimum_size = Vector2(495, 0)
		lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		lbl.add_theme_font_size_override("font_size", 11)
		lbl.add_theme_color_override("font_color", Color(0.92, 0.94, 0.98))
		scroll.add_child(lbl)

		var btn_kapat := _create_panel_button("BtnRehberKapat", "Kapat", Vector2(115, 28))
		btn_kapat.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		btn_kapat.pressed.connect(func() -> void:
			_kader_rehberi_paneli.visible = false
			if _yazgi_perdesi != null:
				_yazgi_perdesi.visible = false
		)
		vbox.add_child(btn_kapat)
		add_child(_kader_rehberi_paneli)

	var metin_lbl := _kader_rehberi_paneli.find_child("RehberMetni", true, false) as Label
	if metin_lbl != null:
		metin_lbl.text = _kader_yazgisi_rehber_metni()

	_kader_rehberi_paneli.visible = true
	if _kader_rehberi_paneli.get_parent() == self:
		move_child(_kader_rehberi_paneli, get_child_count() - 1)


# -------------------------------------------------------------
# YAZGI KAYIT / YÜKLEME / SIFIRLAMA
# -------------------------------------------------------------
func _kayitli_yazgilari_yukle() -> void:
	if not FileAccess.file_exists(YAZGI_KAYIT_YOLU):
		return
	var f := FileAccess.open(YAZGI_KAYIT_YOLU, FileAccess.READ)
	if f == null:
		return
	var veri_dict = f.get_var()
	if veri_dict is Dictionary and veri_dict.get("yazgi_secildi", false):
		secilen_karakter = str(veri_dict.get("secilen_karakter", ""))
		secilen_takvim_yili = int(veri_dict.get("secilen_takvim_yili", 0))
		secilen_ay_evresi = int(veri_dict.get("secilen_ay_evresi", 0))
		secilen_takimyildiz = str(veri_dict.get("secilen_takimyildiz", ""))
		secilen_yazgi_sozu = str(veri_dict.get("secilen_yazgi_sozu", ""))
		_yazgilari_oyun_verisine_aktar(true)


func _yazgilari_kaydet() -> void:
	var f := FileAccess.open(YAZGI_KAYIT_YOLU, FileAccess.WRITE)
	if f != null:
		f.store_var({
			"yazgi_secildi": true,
			"secilen_karakter": secilen_karakter,
			"secilen_takvim_yili": secilen_takvim_yili,
			"secilen_ay_evresi": secilen_ay_evresi,
			"secilen_takimyildiz": secilen_takimyildiz,
			"secilen_yazgi_sozu": secilen_yazgi_sozu
		})
	_yazgilari_oyun_verisine_aktar(true)


func _yazgilari_oyun_verisine_aktar(secildi: bool) -> void:
	var veri := get_node_or_null("/root/OyunVerisi")
	if veri != null:
		if veri.has_method("karakter_sec") and secilen_karakter != "":
			veri.karakter_sec(secilen_karakter)
		elif "secili_karakter" in veri:
			veri.secili_karakter = "" if secilen_karakter == "" else ("Erkek Kam" if secilen_karakter == "erkek" else "Kadın Kam")
		if "yazgi_secildi" in veri:
			veri.yazgi_secildi = secildi
		if "secilen_takvim_yili" in veri:
			veri.secilen_takvim_yili = secilen_takvim_yili
		if "secilen_ay_evresi" in veri:
			veri.secilen_ay_evresi = secilen_ay_evresi
		if "aktif_takimyildiz" in veri:
			veri.aktif_takimyildiz = secilen_takimyildiz
		if "yazgi_sozu" in veri:
			veri.yazgi_sozu = secilen_yazgi_sozu
	get_tree().set_meta("yazgi_secildi", secildi)
	get_tree().set_meta("secilen_karakter", secilen_karakter)
	get_tree().set_meta("secilen_takvim_yili", secilen_takvim_yili)
	get_tree().set_meta("secilen_ay_evresi", secilen_ay_evresi)
	get_tree().set_meta("secilen_takimyildiz", secilen_takimyildiz)
	get_tree().set_meta("secilen_yazgi_sozu", secilen_yazgi_sozu)


func _yazgilari_sifirla() -> void:
	secilen_karakter = ""
	secilen_takvim_yili = 0
	secilen_ay_evresi = 0
	secilen_takimyildiz = ""
	secilen_yazgi_sozu = ""
	if FileAccess.file_exists(YAZGI_KAYIT_YOLU):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(YAZGI_KAYIT_YOLU))
	_yazgilari_oyun_verisine_aktar(false)


# -------------------------------------------------------------
# ANA MENÜ BUTON AKSİYONLARI
# -------------------------------------------------------------
## Yeni Yolculuk: giriş hikâyesi -> karakter -> Oba. Yazgı karakterle birlikte kurayla belirlenir.
## Kayıtlı yazgı, yeni seçim "Yola Çık" ile tamamlanınca üzerine yazılır; yarıda
## bırakılırsa eski kayıt korunur.
func _on_yeni_yolculuk_pressed() -> void:
	if _yola_cik_gecis_aktif:
		return
	_hide_all_panels()
	_giris_hikayesini_ac()


## Devam Et: kayıtlı yazgı ve aktif kam olduğu gibi kalır. Yarım yolculuk varsa kaldığı oda
## açılır, yoksa Oba'ya geçilir.
## Kayıt yoksa OyunVerisi'nin varsayılanıyla (Kadın Kam) açılır.
func _on_devam_et_pressed() -> void:
	if _yola_cik_gecis_aktif:
		return
	_hide_all_panels()
	if FileAccess.file_exists(YAZGI_KAYIT_YOLU):
		_kayitli_yazgilari_yukle()
	var veri := get_node_or_null("/root/OyunVerisi")
	var kaldigi_kat: String = veri.devam_sahnesi() if veri != null else ""
	_yolculugu_baslat(kaldigi_kat if kaldigi_kat != "" else HARITA_SAHNE_YOLU)


func _on_yazgi_yetenekler_pressed() -> void:
	# Yarıda bırakılmış bir Yeni Yolculuk seçimi değil, kayıtlı yazgı gösterilir.
	if FileAccess.file_exists(YAZGI_KAYIT_YOLU):
		_kayitli_yazgilari_yukle()
	_kader_rehberi_panelini_ac()


func _giris_hikayesini_ac() -> void:
	if _giris_hikayesi_katmani != null and is_instance_valid(_giris_hikayesi_katmani):
		_giris_hikayesi_katmani.queue_free()

	_giris_hikayesi_katmani = CanvasLayer.new()
	_giris_hikayesi_katmani.name = "YeniYolculukHikayeKatmani"
	_giris_hikayesi_katmani.layer = 50
	add_child(_giris_hikayesi_katmani)

	var kok := Control.new()
	kok.set_anchors_preset(Control.PRESET_FULL_RECT)
	kok.mouse_filter = Control.MOUSE_FILTER_STOP
	_giris_hikayesi_katmani.add_child(kok)

	var perde := ColorRect.new()
	perde.color = Color(0.03, 0.05, 0.10, 1.0)
	perde.set_anchors_preset(Control.PRESET_FULL_RECT)
	perde.mouse_filter = Control.MOUSE_FILTER_IGNORE
	kok.add_child(perde)

	var arkaplan := TextureRect.new()
	arkaplan.name = "HikayeArkaplan"
	arkaplan.set_anchors_preset(Control.PRESET_FULL_RECT)
	arkaplan.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	arkaplan.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	arkaplan.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	arkaplan.mouse_filter = Control.MOUSE_FILTER_IGNORE
	arkaplan.texture = _load_asset_texture("yazi_arkaplan.png")
	kok.add_child(arkaplan)

	var metin := Label.new()
	metin.name = "HikayeMetni"
	metin.text = GIRIS_HIKAYESI
	metin.set_anchors_preset(Control.PRESET_FULL_RECT)
	metin.offset_left = 48.0
	metin.offset_top = 36.0
	metin.offset_right = -48.0
	metin.offset_bottom = -56.0
	metin.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	metin.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	metin.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	metin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	metin.add_theme_font_size_override("font_size", 15)
	metin.add_theme_color_override("font_color", Color(1.0, 0.97, 0.88, 1.0))
	metin.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.98))
	metin.add_theme_constant_override("shadow_offset_x", 2)
	metin.add_theme_constant_override("shadow_offset_y", 2)
	metin.add_theme_color_override("font_outline_color", Color(0.02, 0.03, 0.07, 0.95))
	metin.add_theme_constant_override("outline_size", 4)
	kok.add_child(metin)

	var ipucu := Label.new()
	ipucu.name = "HikayeDevamIpucu"
	ipucu.text = "Yazgını seçmek için tıkla »"
	ipucu.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	ipucu.offset_left = -240.0
	ipucu.offset_top = -36.0
	ipucu.offset_right = -28.0
	ipucu.offset_bottom = -14.0
	ipucu.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	ipucu.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	ipucu.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ipucu.add_theme_font_size_override("font_size", 12)
	ipucu.add_theme_color_override("font_color", Color(1.0, 0.88, 0.52, 1.0))
	ipucu.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.98))
	ipucu.add_theme_constant_override("shadow_offset_x", 1)
	ipucu.add_theme_constant_override("shadow_offset_y", 1)
	ipucu.add_theme_color_override("font_outline_color", Color(0.02, 0.03, 0.07, 0.95))
	ipucu.add_theme_constant_override("outline_size", 3)
	kok.add_child(ipucu)

	var gecis_butonu := Button.new()
	gecis_butonu.name = "HikayeGecisButonu"
	gecis_butonu.set_anchors_preset(Control.PRESET_FULL_RECT)
	gecis_butonu.flat = true
	gecis_butonu.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	gecis_butonu.pressed.connect(_hikayeden_secime_gec)
	kok.add_child(gecis_butonu)
	gecis_butonu.grab_focus()


func _hikayeden_secime_gec() -> void:
	if _giris_hikayesi_katmani != null and is_instance_valid(_giris_hikayesi_katmani):
		_giris_hikayesi_katmani.queue_free()
	_giris_hikayesi_katmani = null
	_on_yeni_yazgi_secimi_ac()


## Yeni Yolculuk ve Devam Et'in ortak yolu: Kam mızrağı yere vurur, havalanır, hedef sahne açılır.
func _yolculugu_baslat(hedef: String) -> void:
	if _yola_cik_gecis_aktif:
		return
	if not ResourceLoader.exists(hedef):
		push_error("Yolculuk sahnesi bulunamadı: " + hedef)
		return
	_yola_cik_gecis_aktif = true
	var sekans := YolculukSekansi.oynat(self, secilen_karakter == "erkek")
	await sekans.bitti
	# Sekans menünün çocuğu: sahne değişince menüyle birlikte silinir.
	if not GecisEfekti.sade(get_tree(), hedef):
		sekans.queue_free()
		_yola_cik_gecis_aktif = false


func _on_yeni_yazgi_secimi_ac() -> void:
	_reset_karakter_secimi()
	_yazgi_paneli_ac(karakter_secim_paneli)


func _on_ayarlar_pressed() -> void:
	_hide_all_panels()
	if ayarlar_paneli:
		ayarlar_paneli.visible = true


func _on_tam_ekran_toggled(toggled_on: bool) -> void:
	if DisplayServer.get_name() == "headless":
		return
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if toggled_on else DisplayServer.WINDOW_MODE_WINDOWED)


func _on_cikis_pressed() -> void:
	get_tree().quit()


# -------------------------------------------------------------
# ARKA PLAN MÜZİĞİ ENTEGRASYONU
# -------------------------------------------------------------
func _setup_menu_music() -> void:
	# Müziği MuzikYoneticisi zaten çalıyor; burada da başlarsa iki kopya üst üste biner.
	if menu_muzik == null or get_node_or_null("/root/MuzikYoneticisi") != null:
		return

	menu_muzik.volume_db = -6.0
	menu_muzik.bus = &"Master"

	if menu_muzik.stream == null:
		var audio_path: String = _find_menu_music_path()
		if audio_path != "" and ResourceLoader.exists(audio_path):
			var stream := ResourceLoader.load(audio_path) as AudioStream
			if stream != null:
				if "loop" in stream:
					stream.loop = true
				elif stream is AudioStreamWAV:
					stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
				menu_muzik.stream = stream

	if menu_muzik.stream != null and not menu_muzik.playing:
		menu_muzik.play()


func _find_menu_music_path() -> String:
	for candidate in ["res://menu_arkaplan.ogg", "res://assets/menu_arkaplan.ogg", "res://menu_arkaplan.ogg"]:
		if ResourceLoader.exists(candidate):
			return candidate

	for search_dir in ["res://", "res://assets/", "res://Assets/"]:
		var dir := DirAccess.open(search_dir)
		if dir == null:
			continue
		dir.list_dir_begin()
		var file_name: String = dir.get_next()
		while file_name != "":
			if not dir.current_is_dir():
				var lower := file_name.to_lower()
				if lower.ends_with(".ogg") or lower.ends_with(".mp3") or lower.ends_with(".wav"):
					dir.list_dir_end()
					return search_dir + file_name
			file_name = dir.get_next()
		dir.list_dir_end()
	return ""


# -------------------------------------------------------------
# KARAKTER SEÇİM PANELİ YÖNETİMİ
# -------------------------------------------------------------
func _init_card_styles() -> void:
	if _card_style_normal != null:
		return
	_card_style_normal = _make_card_style(Color(0.10, 0.13, 0.22, 0.90), Color(0.45, 0.38, 0.24, 0.90), 2)
	_card_style_hover = _make_card_style(Color(0.14, 0.18, 0.30, 0.96), Color(0.85, 0.72, 0.35, 1.00), 2)
	_card_style_selected = _make_card_style(Color(0.20, 0.18, 0.12, 0.98), Color(1.00, 0.85, 0.25, 1.00), 3)


func _make_card_style(bg_color: Color, border_color: Color, border_width: int) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg_color
	sb.border_color = border_color
	sb.set_border_width_all(border_width)
	sb.set_corner_radius_all(6)
	return sb


func _setup_karakter_secim_paneli() -> void:
	_init_card_styles()
	if btn_kadin_kam:
		_bind_karakter_card(btn_kadin_kam, "kadin")
	if btn_erkek_kam:
		_bind_karakter_card(btn_erkek_kam, "erkek")
	if btn_karakter_geri and not btn_karakter_geri.pressed.is_connected(_on_karakter_geri_pressed):
		btn_karakter_geri.pressed.connect(_on_karakter_geri_pressed)
	if btn_karakter_devam and not btn_karakter_devam.pressed.is_connected(_on_karakter_secimi_tamamlandi):
		btn_karakter_devam.pressed.connect(_on_karakter_secimi_tamamlandi)
	_reset_karakter_secimi()


func _on_karakter_geri_pressed() -> void:
	_hide_all_panels()


func _bind_karakter_card(card: Button, karakter_id: String) -> void:
	card.pivot_offset = card.size / 2.0 if card.size != Vector2.ZERO else card.custom_minimum_size / 2.0
	card.mouse_entered.connect(_on_card_hover.bind(card, karakter_id, true))
	card.mouse_exited.connect(_on_card_hover.bind(card, karakter_id, false))
	card.focus_entered.connect(_on_card_hover.bind(card, karakter_id, true))
	card.focus_exited.connect(_on_card_hover.bind(card, karakter_id, false))
	var cb := _select_karakter.bind(karakter_id)
	if not card.pressed.is_connected(cb):
		card.pressed.connect(cb)


func _on_card_hover(card: Button, karakter_id: String, hovered: bool) -> void:
	if _card_tweens.has(card) and _card_tweens[card].is_valid():
		_card_tweens[card].kill()

	card.pivot_offset = card.size / 2.0
	var target_scale := Vector2(1.04, 1.04) if hovered else Vector2.ONE
	var tween := create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tween.tween_property(card, "scale", target_scale, 0.14)
	_card_tweens[card] = tween

	if secilen_karakter != karakter_id:
		var style := _card_style_hover if hovered else _card_style_normal
		card.add_theme_stylebox_override("normal", style)


func _kaydet_secilen_karakter_oyun_verisine() -> void:
	var veri := get_node_or_null("/root/OyunVerisi")
	if veri != null:
		if veri.has_method("karakter_sec") and secilen_karakter != "":
			veri.karakter_sec(secilen_karakter)
		elif "secili_karakter" in veri:
			veri.secili_karakter = "Erkek Kam" if secilen_karakter == "erkek" else "Kadın Kam"
	get_tree().set_meta("secilen_karakter", secilen_karakter)


func _select_karakter(karakter_id: String) -> void:
	secilen_karakter = karakter_id
	_kaydet_secilen_karakter_oyun_verisine()
	_refresh_card_styles()
	if btn_karakter_devam:
		btn_karakter_devam.disabled = false
		btn_karakter_devam.modulate = Color(1.0, 1.0, 1.0, 1.0)


func _reset_karakter_secimi() -> void:
	secilen_karakter = ""
	_refresh_card_styles()
	if btn_karakter_devam:
		btn_karakter_devam.disabled = true
		btn_karakter_devam.modulate = Color(1.0, 1.0, 1.0, 0.45)


func _refresh_card_styles() -> void:
	_apply_card_style(btn_kadin_kam, secilen_karakter == "kadin")
	_apply_card_style(btn_erkek_kam, secilen_karakter == "erkek")


func _apply_card_style(card: Button, is_selected: bool) -> void:
	if card == null:
		return
	var base_style := _card_style_selected if is_selected else _card_style_normal
	var hover_style := _card_style_selected if is_selected else _card_style_hover
	card.add_theme_stylebox_override("normal", base_style)
	card.add_theme_stylebox_override("hover", hover_style)
	card.add_theme_stylebox_override("pressed", _card_style_selected)
	card.add_theme_stylebox_override("focus", hover_style)


func _on_karakter_secimi_tamamlandi() -> void:
	if secilen_karakter == "":
		return
	_kaydet_secilen_karakter_oyun_verisine()
	# Yıl, ay ve takımyıldız burada art arda anlatılmaz: gök sessizce yazılır, oyun ilerledikçe
	# birer birer görünür (kat_1.gd, _gogu_ac).
	_roll_takvim()
	_roll_ay_evresi()
	_roll_takimyildiz()
	_on_yola_cik_pressed()


func _setup_takvim_secim_paneli() -> void:
	if takvim_cark:
		takvim_cark.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		var cark_tex := _load_asset_texture("takvim_3.png")
		if cark_tex == null:
			cark_tex = _load_asset_texture("takvim.png")
		if cark_tex != null:
			takvim_cark.texture = cark_tex
		takvim_cark.pivot_offset = takvim_cark.custom_minimum_size / 2.0
	if takvim_ok:
		takvim_ok.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		var ok_tex := _load_asset_texture("takvim_ikon.png")
		if ok_tex != null:
			takvim_ok.texture = ok_tex
	if btn_takvim_geri:
		btn_takvim_geri.pressed.connect(func():
			_yazgi_paneli_ac(karakter_secim_paneli)
		)
	if btn_takvim_yeniden:
		btn_takvim_yeniden.pressed.connect(_roll_takvim)
	if btn_takvim_devam:
		btn_takvim_devam.pressed.connect(func():
			_yazgi_paneli_ac(ay_evresi_secim_paneli)
			_roll_ay_evresi()
		)


func _setup_ay_evresi_secim_paneli() -> void:
	if ay_icon:
		ay_icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if btn_ay_geri:
		btn_ay_geri.pressed.connect(func():
			_yazgi_paneli_ac(takvim_secim_paneli)
		)
	if btn_ay_yeniden:
		btn_ay_yeniden.pressed.connect(_roll_ay_evresi)
	if btn_ay_basla:
		var ay_lbl := btn_ay_basla.get_node_or_null("Label") as Label
		if ay_lbl != null:
			ay_lbl.text = "Devam Et"
		for conn in btn_ay_basla.pressed.get_connections():
			btn_ay_basla.pressed.disconnect(conn["callable"])
		btn_ay_basla.pressed.connect(func():
			_takimyildiz_secim_panelini_olustur()
			_yazgi_paneli_ac(_takimyildiz_secim_paneli)
			_roll_takimyildiz()
		)


func _roll_takvim() -> void:
	secilen_takvim_yili = randi_range(0, 11)
	var takvim_bilgi: Dictionary = TAKVIM_HAYVANLARI[secilen_takvim_yili]
	if takvim_ad_label:
		takvim_ad_label.text = takvim_bilgi["ad"]
	if takvim_anlam_label:
		takvim_anlam_label.text = takvim_bilgi["anlam"]
	if takvim_cark:
		takvim_cark.pivot_offset = takvim_cark.size / 2.0 if takvim_cark.size != Vector2.ZERO else takvim_cark.custom_minimum_size / 2.0
		if _takvim_tween and _takvim_tween.is_valid():
			_takvim_tween.kill()
		var target_deg: float = 360.0 + (360.0 - secilen_takvim_yili * 30.0)
		takvim_cark.rotation_degrees = fmod(takvim_cark.rotation_degrees, 360.0)
		_takvim_tween = create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		_takvim_tween.tween_property(takvim_cark, "rotation_degrees", target_deg, 0.75)


func _roll_ay_evresi() -> void:
	secilen_ay_evresi = randi_range(0, 3)
	var ay_bilgi: Dictionary = AY_EVRELERI[secilen_ay_evresi]
	if ay_ad_label:
		ay_ad_label.text = ay_bilgi["ad"]
	if ay_etki_label:
		ay_etki_label.text = ay_bilgi["etki"]
	if ay_icon:
		var ay_sheet := _load_asset_texture("ay_evre.png")
		if ay_sheet == null:
			ay_sheet = _load_asset_texture("ay_evre_3.png")
		if ay_sheet != null:
			var w: float = ay_sheet.get_width() / 2.0
			var h: float = ay_sheet.get_height() / 2.0
			var col: int = secilen_ay_evresi % 2
			@warning_ignore("integer_division")
			var row: int = secilen_ay_evresi / 2
			var atlas := AtlasTexture.new()
			atlas.atlas = ay_sheet
			atlas.region = Rect2(col * w, row * h, w, h)
			ay_icon.texture = atlas
			ay_icon.visible = true


# -------------------------------------------------------------
# YOLA ÇIK: MIZRAK YERE VURUŞ + HAVALANMA (scripts/efektler/yolculuk_sekansi.gd)
# -------------------------------------------------------------
func _on_yola_cik_pressed() -> void:
	if _yola_cik_gecis_aktif:
		return

	if secilen_karakter == "":
		secilen_karakter = "kadin"
	if secilen_takimyildiz == "":
		_roll_takimyildiz()

	var veri := get_node_or_null("/root/OyunVerisi")
	if veri != null and veri.has_method("yolculugu_unut"):
		veri.yolculugu_unut()
	_yazgilari_kaydet()
	print(_secilen_yazgi_ozeti_metni())
	_hide_all_panels()
	# Seçim akışı Oba haritasında biter; Kat 1'e Oba'daki geçitten gidilir.
	_yolculugu_baslat(HARITA_SAHNE_YOLU)


func _on_ses_slider_changed(value: float) -> void:
	if ses_deger_label:
		ses_deger_label.text = "%%%d" % int(value)

	Ayarlar.ayarla(&"ses", value)
	Ayarlar.kaydet()


# -------------------------------------------------------------
# DİNAMİK KODLA ARAYÜZ OLUŞTURMA (Fallback Desteği)
# -------------------------------------------------------------
func _build_ui_from_code() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)

	var bg := TextureRect.new()
	bg.name = "Background"
	bg.texture = _load_asset_texture("arkaplan.png")
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)

	kayan_yildizlar = AnimatedSprite2D.new()
	kayan_yildizlar.name = "KayanYildizlar"
	kayan_yildizlar.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	kayan_yildizlar.modulate = Color(1.0, 1.0, 1.0, 0.65)
	var stars_tex := _load_asset_texture("shooting-stars.png")
	if stars_tex != null:
		kayan_yildizlar.sprite_frames = _create_sprite_frames_from_sheet(stars_tex, 13, 320, 180, 300, 24.0, true)
		kayan_yildizlar.play("default")
	add_child(kayan_yildizlar)
	resized.connect(_align_shooting_stars)
	call_deferred("_align_shooting_stars")

	kutup_yildizi = TextureRect.new()
	kutup_yildizi.name = "KutupYildizi"
	kutup_yildizi.texture = _load_asset_texture("kutup_yildizi.png")
	kutup_yildizi.position = Vector2(480, 205)
	kutup_yildizi.size = Vector2(128, 128)
	kutup_yildizi.pivot_offset = Vector2(64, 64)
	kutup_yildizi.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(kutup_yildizi)

	logo = TextureRect.new()
	logo.name = "Logo"
	logo.texture = _load_asset_texture("logo.png")
	logo.set_anchors_preset(Control.PRESET_CENTER_TOP)
	logo.position = Vector2((640.0 - 360.0) / 2.0, 20.0)
	logo.size = Vector2(360, 84)
	logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	logo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(logo)

	genc_kam = TextureRect.new()
	genc_kam.name = "GencKam"
	genc_kam.texture = _load_asset_texture("arayuz/kam/kadin_kam.png")
	genc_kam.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	genc_kam.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	genc_kam.position = Vector2(192, 168)
	genc_kam.size = Vector2(160, 160)
	genc_kam.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	genc_kam.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	genc_kam.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hide_character_initially(genc_kam)
	add_child(genc_kam)

	erkek_kam = TextureRect.new()
	erkek_kam.name = "ErkekKam"
	erkek_kam.texture = _load_asset_texture("arayuz/kam/erkek_kam.png")
	erkek_kam.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	erkek_kam.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	erkek_kam.position = Vector2(308, 152)
	erkek_kam.size = Vector2(176, 176)
	erkek_kam.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	erkek_kam.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	erkek_kam.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hide_character_initially(erkek_kam)
	add_child(erkek_kam)

	yildirim_efekti = AnimatedSprite2D.new()
	yildirim_efekti.name = "YildirimEfekti"
	yildirim_efekti.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var lightning_tex := _load_asset_texture("lightning-strike.png")
	if lightning_tex != null:
		yildirim_efekti.sprite_frames = _create_sprite_frames_from_sheet(lightning_tex, 11, 240, 264, 91, 24.0, false)
	yildirim_efekti.scale = Vector2(1.885, 1.35)
	yildirim_efekti.offset = Vector2(0, -100)
	yildirim_efekti.position = Vector2(330, 323)
	yildirim_efekti.visible = false
	add_child(yildirim_efekti)

	var margin := MarginContainer.new()
	margin.name = "SolMenu"
	margin.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	margin.grow_vertical = Control.GROW_DIRECTION_BEGIN
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_theme_constant_override("margin_left", sol_menu_sol_bosluk)
	margin.add_theme_constant_override("margin_bottom", 25)
	add_child(margin)

	var btn_vbox := VBoxContainer.new()
	btn_vbox.name = "ButtonVBox"
	btn_vbox.add_theme_constant_override("separation", 5)
	margin.add_child(btn_vbox)

	var button_data = [
		{"name": "Yeni Yolculuk", "id": "BtnYeniYolculuk", "action": _on_yeni_yolculuk_pressed},
		{"name": "Devam Et", "id": "BtnDevamEt", "action": _on_devam_et_pressed},
		{"name": "Yazgı ve Yetenekler", "id": "BtnYazgiYetenekler", "action": _on_yazgi_yetenekler_pressed},
		{"name": "Ayarlar", "id": "BtnAyarlar", "action": _on_ayarlar_pressed},
		{"name": "Çıkış", "id": "BtnCikis", "action": _on_cikis_pressed}
	]

	var tex_n = _load_asset_texture("buton_normal.png")
	var tex_h = _load_asset_texture("buton_hover.png")

	for item in button_data:
		var wrapper := Control.new()
		wrapper.custom_minimum_size = Vector2(162, 23)
		wrapper.mouse_filter = Control.MOUSE_FILTER_IGNORE
		btn_vbox.add_child(wrapper)

		var btn := TextureButton.new()
		btn.name = item["id"]
		btn.texture_normal = tex_n
		btn.texture_hover = tex_h
		btn.ignore_texture_size = true
		btn.stretch_mode = TextureButton.STRETCH_SCALE
		btn.custom_minimum_size = Vector2(148, 23)
		btn.position = Vector2(0.0, 0.0)
		wrapper.add_child(btn)

		var lbl := Label.new()
		lbl.text = item["name"]
		lbl.set_anchors_preset(Control.PRESET_FULL_RECT)
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		lbl.add_theme_color_override("font_color", Color.WHITE)
		lbl.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.8))
		lbl.add_theme_constant_override("shadow_offset_x", 1)
		lbl.add_theme_constant_override("shadow_offset_y", 1)
		lbl.add_theme_font_size_override("font_size", 11)
		btn.add_child(lbl)

		btn.mouse_entered.connect(_on_button_hover.bind(btn))
		btn.mouse_exited.connect(_on_button_unhover.bind(btn))
		btn.pressed.connect(item["action"])

	_build_settings_panel()
	_build_gok_kitabi_panel()
	_build_karakter_secim_panel()

	menu_muzik = AudioStreamPlayer.new()
	menu_muzik.name = "MenuMuzik"
	add_child(menu_muzik)
	_setup_menu_music()


func _create_sprite_frames_from_sheet(sheet: Texture2D, cols: int, frame_w: int, frame_h: int, frame_count: int, fps: float, loop_anim: bool) -> SpriteFrames:
	var frames := SpriteFrames.new()
	frames.set_animation_speed("default", fps)
	frames.set_animation_loop("default", loop_anim)
	for i in range(frame_count):
		var col: int = i % cols
		@warning_ignore("integer_division")
		var row: int = i / cols
		var atlas := AtlasTexture.new()
		atlas.atlas = sheet
		atlas.region = Rect2(col * frame_w, row * frame_h, frame_w, frame_h)
		frames.add_frame("default", atlas)
	return frames


func _build_settings_panel() -> void:
	ayarlar_paneli = Panel.new()
	ayarlar_paneli.name = "AyarlarPaneli"
	ayarlar_paneli.visible = false
	ayarlar_paneli.size = Vector2(320, 180)
	ayarlar_paneli.position = Vector2((640.0 - 320.0) / 2.0, (360.0 - 180.0) / 2.0)

	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.06, 0.08, 0.14, 0.96)
	sb.border_color = Color(0.35, 0.50, 0.75, 1.0)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(4)
	ayarlar_paneli.add_theme_stylebox_override("panel", sb)
	add_child(ayarlar_paneli)

	var vbox := VBoxContainer.new()
	vbox.set_anchors_preset(Control.PRESET_FULL_RECT)
	vbox.offset_left = 20
	vbox.offset_top = 15
	vbox.offset_right = -20
	vbox.offset_bottom = -15
	vbox.add_theme_constant_override("separation", 12)
	ayarlar_paneli.add_child(vbox)

	var title := Label.new()
	title.text = "AYARLAR"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 15)
	title.add_theme_color_override("font_color", Color(0.9, 0.95, 1.0))
	vbox.add_child(title)

	var ses_label := Label.new()
	ses_label.text = "Ana Ses Seviyesi"
	ses_label.add_theme_font_size_override("font_size", 11)
	vbox.add_child(ses_label)

	var hbox := HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 10)
	vbox.add_child(hbox)

	ses_slider = HSlider.new()
	ses_slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ses_slider.min_value = 0
	ses_slider.max_value = 100
	ses_slider.value = 80
	hbox.add_child(ses_slider)

	ses_deger_label = Label.new()
	ses_deger_label.text = "%80"
	ses_deger_label.custom_minimum_size = Vector2(40, 0)
	ses_deger_label.add_theme_font_size_override("font_size", 11)
	hbox.add_child(ses_deger_label)

	ses_slider.value_changed.connect(_on_ses_slider_changed)

	var btn_kapat := TextureButton.new()
	btn_kapat.name = "BtnKapat"
	btn_kapat.texture_normal = _load_asset_texture("buton_normal.png")
	btn_kapat.texture_hover = _load_asset_texture("buton_hover.png")
	btn_kapat.ignore_texture_size = true
	btn_kapat.stretch_mode = TextureButton.STRETCH_SCALE
	btn_kapat.custom_minimum_size = Vector2(100, 26)
	btn_kapat.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	vbox.add_child(btn_kapat)

	var lbl_kapat := Label.new()
	lbl_kapat.text = "Kapat"
	lbl_kapat.set_anchors_preset(Control.PRESET_FULL_RECT)
	lbl_kapat.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl_kapat.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl_kapat.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lbl_kapat.add_theme_font_size_override("font_size", 11)
	btn_kapat.add_child(lbl_kapat)

	btn_kapat.pressed.connect(func(): ayarlar_paneli.visible = false)


func _build_gok_kitabi_panel() -> void:
	gok_kitabi_paneli = Panel.new()
	gok_kitabi_paneli.name = "GokKitabiPaneli"
	gok_kitabi_paneli.visible = false
	gok_kitabi_paneli.size = Vector2(380, 230)
	gok_kitabi_paneli.position = Vector2((640.0 - 380.0) / 2.0, (360.0 - 230.0) / 2.0)

	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.06, 0.08, 0.14, 0.96)
	sb.border_color = Color(0.85, 0.70, 0.30, 1.0)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(4)
	gok_kitabi_paneli.add_theme_stylebox_override("panel", sb)
	add_child(gok_kitabi_paneli)

	var vbox := VBoxContainer.new()
	vbox.set_anchors_preset(Control.PRESET_FULL_RECT)
	vbox.offset_left = 20
	vbox.offset_top = 15
	vbox.offset_right = -20
	vbox.offset_bottom = -15
	vbox.add_theme_constant_override("separation", 10)
	gok_kitabi_paneli.add_child(vbox)

	var title := Label.new()
	title.text = "GÖK KİTABI - MİTOLOJİ NOTLARI"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 13)
	title.add_theme_color_override("font_color", Color(1.0, 0.85, 0.4))
	vbox.add_child(title)

	var lore_text := Label.new()
	lore_text.text = "• Kutup Yıldızı (Demirkazık): Göğün direği ve merkez çivisidir. Bütün takımyıldızlar ve gök kubbe onun çevresinde ebedi bir ahenkle döner.\n\nEski bozkır inanışında Tanrı'nın göksel sarayı bu kutlu ışığın ardındadır. Yolunu kaybeden her yolcuya gecenin bağrında umut verir."
	lore_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lore_text.add_theme_font_size_override("font_size", 10)
	lore_text.add_theme_color_override("font_color", Color(0.88, 0.90, 0.95))
	vbox.add_child(lore_text)

	var btn_kapat := TextureButton.new()
	btn_kapat.name = "BtnKapat"
	btn_kapat.texture_normal = _load_asset_texture("buton_normal.png")
	btn_kapat.texture_hover = _load_asset_texture("buton_hover.png")
	btn_kapat.ignore_texture_size = true
	btn_kapat.stretch_mode = TextureButton.STRETCH_SCALE
	btn_kapat.custom_minimum_size = Vector2(100, 26)
	btn_kapat.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	vbox.add_child(btn_kapat)

	var lbl_kapat := Label.new()
	lbl_kapat.text = "Kapat"
	lbl_kapat.set_anchors_preset(Control.PRESET_FULL_RECT)
	lbl_kapat.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl_kapat.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl_kapat.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lbl_kapat.add_theme_font_size_override("font_size", 11)
	btn_kapat.add_child(lbl_kapat)

	btn_kapat.pressed.connect(func(): gok_kitabi_paneli.visible = false)


func _build_karakter_secim_panel() -> void:
	karakter_secim_paneli = Panel.new()
	karakter_secim_paneli.name = "KarakterSecimPaneli"
	karakter_secim_paneli.visible = false
	karakter_secim_paneli.size = Vector2(460, 290)
	karakter_secim_paneli.position = Vector2((640.0 - 460.0) / 2.0, (360.0 - 290.0) / 2.0)

	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.06, 0.08, 0.14, 0.96)
	sb.border_color = Color(0.85, 0.70, 0.30, 1.0)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(4)
	karakter_secim_paneli.add_theme_stylebox_override("panel", sb)
	add_child(karakter_secim_paneli)

	var vbox := VBoxContainer.new()
	vbox.set_anchors_preset(Control.PRESET_FULL_RECT)
	vbox.offset_left = 20
	vbox.offset_top = 14
	vbox.offset_right = -20
	vbox.offset_bottom = -14
	vbox.add_theme_constant_override("separation", 12)
	karakter_secim_paneli.add_child(vbox)

	var title := Label.new()
	title.text = "Kamını Seç"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 16)
	title.add_theme_color_override("font_color", Color(1.0, 0.85, 0.4))
	vbox.add_child(title)

	var cards_hbox := HBoxContainer.new()
	cards_hbox.alignment = BoxContainer.ALIGNMENT_CENTER
	cards_hbox.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cards_hbox.add_theme_constant_override("separation", 24)
	vbox.add_child(cards_hbox)

	btn_kadin_kam = _create_karakter_card("BtnKadinKam", "Kadın Kam", _load_asset_texture("arayuz/kam/kadin_kam.png"))
	btn_erkek_kam = _create_karakter_card("BtnErkekKam", "Erkek Kam", _load_asset_texture("arayuz/kam/erkek_kam.png"))
	cards_hbox.add_child(btn_kadin_kam)
	cards_hbox.add_child(btn_erkek_kam)

	var footer := HBoxContainer.new()
	footer.alignment = BoxContainer.ALIGNMENT_CENTER
	footer.add_theme_constant_override("separation", 20)
	vbox.add_child(footer)

	btn_karakter_geri = _create_panel_button("BtnKarakterGeri", "Geri", Vector2(120, 28))
	btn_karakter_devam = _create_panel_button("BtnKarakterDevam", "Yolculuğa Devam Et", Vector2(170, 28))
	footer.add_child(btn_karakter_geri)
	footer.add_child(btn_karakter_devam)

	_setup_karakter_secim_paneli()


func _create_karakter_card(card_name: String, label_text: String, tex: Texture2D) -> Button:
	var card := Button.new()
	card.name = card_name
	card.custom_minimum_size = Vector2(180, 185)
	card.pivot_offset = Vector2(90, 92.5)

	var inner := VBoxContainer.new()
	inner.set_anchors_preset(Control.PRESET_FULL_RECT)
	inner.offset_left = 8
	inner.offset_top = 8
	inner.offset_right = -8
	inner.offset_bottom = -8
	inner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	inner.add_theme_constant_override("separation", 4)
	card.add_child(inner)

	var portrait := TextureRect.new()
	portrait.texture = tex
	portrait.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	portrait.custom_minimum_size = Vector2(140, 140)
	portrait.size_flags_vertical = Control.SIZE_EXPAND_FILL
	portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	inner.add_child(portrait)

	var lbl := Label.new()
	lbl.text = label_text
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lbl.add_theme_font_size_override("font_size", 12)
	lbl.add_theme_color_override("font_color", Color(0.95, 0.95, 1.0))
	inner.add_child(lbl)
	return card


func _create_panel_button(btn_name: String, text: String, min_size: Vector2) -> TextureButton:
	var btn := TextureButton.new()
	btn.name = btn_name
	_apply_panel_button_style(btn, min_size)

	var lbl := Label.new()
	lbl.text = text
	lbl.set_anchors_preset(Control.PRESET_FULL_RECT)
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lbl.add_theme_font_size_override("font_size", 11)
	btn.add_child(lbl)
	return btn


func _on_kadin_buton_pressed() -> void:
	_select_karakter("kadin")


func _on_erkek_buton_pressed() -> void:
	_select_karakter("erkek")
