extends RefCounted
## Anadolu Bozkırı — izometrik harita ÜRETİCİ (build aracı).
##
## Bu dosya bir "build" aracıdır; oyun çalışırken kullanılmaz.
## Görevi: Assets/Terrain içindeki Antahonist paketinden yola çıkarak
##   1) bozkir_haritasi_tileset.tres  (Godot TileSet kaynağı)
##   2) bozkir_haritasi.tscn          (hazır sahne: zemin + detaylar + kamera)
## dosyalarını yazmak.
##
## Yeniden üretmek için (editör içinden):
##   res://scripts/bozkir_haritasi_uret_editor.gd betiğini açıp "Run" (Ctrl+Shift+X).
## Komut satırından / Ziva ile:
##   load("res://scripts/bozkir_haritasi_uret.gd").new().uret()
##
## Kullanılan paket : Free Isometric Terrain & Nature — Antahonist (free sürüm)
## Izgara           : 2:1 izometrik, 96 ölçek -> 32x16 px karo
## Mevsim seçimi     : summer (yeşil çalı/ot; taşlar her mevsim nötr gridir)
## Atmosfer         : yeşil mistik — CanvasModulate yeşil ışığı + radyal vinyet
## Zemin            : 15x15'lik TASARIM alanı + çevresine CEVRE karo çim kuşağı,
##                    böylece görünen ekranın tamamı toprak/çimen ile dolu olur.

const PAKET := "res://"
## 96 px detay ve geçiş karoları (kökteki summer/, autumn/, grass__dirt/ 192 px setidir)
const PAKET_96 := "res://assets/terrain/"

## Çıktı dosyaları
const CIKTI_SAHNE := "res://scenes/bozkir_haritasi.tscn"
const CIKTI_TILESET := "res://bozkir_haritasi_tileset.tres"
const SAHNE_SCRIPT := "res://scripts/bozkir_haritasi.gd"
const ONIZLEME_PNG := "res://bozkir_haritasi_onizleme.png"

## Izgara ve harita ölçüsü
const KARO := 32          ## bir karo genişliği (px)
const KARO_Y := 16        ## bir karo yüksekliği (px)
const HARITA := 15        ## tasarım alanı: 15x15 karo
const MERKEZ_KARO := Vector2i(7, 7)   ## 15x15 haritanın merkez karosu
const MEVSIM := "summer"
const TOHUM := 20260214   ## sabit tohum -> her üretimde aynı harita
const CEVRE := 18         ## tasarım alanının çevresine eklenen çim kuşağı (karo)

## --- Görünüm ve atmosfer --------------------------------------------------
const GORUNUM := Vector2(640, 360)              ## sanal viewport (project.godot)
const KAMERA_MERKEZ := Vector2(240, 8)          ## map_to_local(7, 7)
const FON_RENGI := Color(0.055, 0.098, 0.070)   ## zemin yetmezse görünen koyu yeşil
const MISTIK_TINT := Color(0.74, 1.0, 0.83)     ## CanvasModulate: sahneyi yeşile çeker
const VIGNETTE_RENGI := Color(0.02, 0.085, 0.055, 0.70)   ## kenar koyulaştırma

## --- Kompozisyon (karo uzayı) --------------------------------------------
## Yol, a+b = yatay / b-a = dikey eksen olacak şekilde kıvrılarak geçer.
const YOL: Array[Vector2] = [
	Vector2(-17.5, -0.6), ## ekranın solundan girer
	Vector2(-0.6, 2.2),   ## tasarım alanının sol kenarı
	Vector2(1.5, 2.6),
	Vector2(3.6, 3.4),
	Vector2(5.4, 6.2),
	Vector2(7.0, 8.5),    ## Kurgan (taş oba) meydanı
	Vector2(9.5, 7.0),
	Vector2(11.0, 5.5),   ## Kamp / ocak meydanı
	Vector2(13.0, 7.0),
	Vector2(15.6, 10.0),  ## tasarım alanının sağ kenarı
	Vector2(29.0, 25.5),  ## ekranın sağından çıkar
]
const YOL_YARICAP := 0.72        ## yolun yarım genişliği (karo)
const YOL_DALGA := 0.22          ## yol kenarının organik dalgalanması

const OBA := Vector2(7.0, 8.5)         ## taş oba / kurgan merkezi
const OBA_MEYDAN := 1.60               ## obanın toprak meydanı yarıçapı
const OBA_YASAK := 2.85                ## çevresine serpiştirme yapılmayacak alan

const KAMP := Vector2(11.0, 5.5)       ## ocak / konaklama meydanı
const KAMP_MEYDAN := 1.45
const KAMP_YASAK := 2.35

const KAYALIK := Vector2(3.6, 11.6)    ## doğal kayalık kümesi
const KAYALIK_YASAK := 2.00

const CALILIK := Vector2(12.6, 11.4)   ## çalı kümesi
const CALILIK_YASAK := 1.75

## --- Ocak (ateş) ----------------------------------------------------------
## Görsel OCAK.PNG (4 sütun x 3 satır = 12 kare, hücre 64x84) ve sahne
## res://scenes/ocak.tscn içinde hazırlanır; burada yalnızca yerleştirilir.
const OCAK_SAHNESI := "res://scenes/ocak.tscn"
## TEK ocak. Ekranın alt-orta kenarında, çim üzerinde durur: haritanın merkezi,
## kurgan meydanı ve yürüyüş yolu (toprak yol) tamamen açık kalır.
## Yerini değiştirmek için bu listeyi düzenleyip haritayı yeniden üretin;
## birden fazla ocak için listeye yeni Vector2 satırları ekleyin.
const OCAKLAR: Array[Vector2] = [
	Vector2(0.4375, 17.6875),
]

var _rng := RandomNumberGenerator.new()
var _manifest: Dictionary = {}


# =========================================================================
#  ANA ÜRETİM
# =========================================================================
func uret() -> void:
	var ts := _tileset_olustur()
	var hata := ResourceSaver.save(ts, CIKTI_TILESET)
	if hata != OK:
		push_error("TileSet kaydedilemedi: %d" % hata)
		return
	## Kaynak yolunu sabitle: sahne böylece TileSet'i gömmez, .tres'e referans verir.
	ts.take_over_path(CIKTI_TILESET)

	var yerlesim := _yerlesim()
	var kok := _sahneyi_kur(ts, yerlesim)
	var sahne := PackedScene.new()
	var pack_hata := sahne.pack(kok)
	if pack_hata != OK:
		push_error("Sahne paketlenemedi: %d" % pack_hata)
		return
	var kayit_hata := ResourceSaver.save(sahne, CIKTI_SAHNE)
	if kayit_hata != OK:
		push_error("Sahne kaydedilemedi: %d" % kayit_hata)
		return

	_ozet_yazdir(yerlesim)
	print("ÜRETİM TAMAM -> ", CIKTI_SAHNE, " + ", CIKTI_TILESET)


func _ozet_yazdir(yerlesim: Dictionary) -> void:
	var sayac := {}
	for p in yerlesim["props"]:
		var k: String = String(p["key"]).get_slice("_r", 0)
		sayac[k] = int(sayac.get(k, 0)) + 1
	print("zemin karosu: %d   detay: %d" % [yerlesim["zemin"].size(), yerlesim["props"].size()])
	print("detay dağılımı: ", sayac)


# =========================================================================
#  TİLESET
# =========================================================================
## Kaynak kimlikleri:
##   0..3    yeşil çim (grass) 4 varyant
##   4..19   çim <-> toprak köşe geçişleri, NN = 0..15
##   20..23  toprak (dirt) 4 varyant
func _tileset_olustur() -> TileSet:
	var ts := TileSet.new()
	ts.tile_shape = TileSet.TILE_SHAPE_ISOMETRIC
	ts.tile_layout = TileSet.TILE_LAYOUT_DIAMOND_RIGHT
	ts.tile_size = Vector2i(KARO, KARO_Y)

	for i in range(4):
		_kaynak_ekle(ts, i, "tiles_96/grass/grass_v%d.png" % i)
	for nn in range(16):
		_kaynak_ekle(ts, 4 + nn, PAKET_96 + "transitions_96/grass__dirt/grass__dirt_%02d.png" % nn)
	for i in range(4):
		_kaynak_ekle(ts, 20 + i, "tiles_96/dirt/dirt_v%d.png" % i)
	return ts


func _kaynak_ekle(ts: TileSet, id: int, paket_yolu: String) -> void:
	var doku: Texture2D = load(paket_yolu if paket_yolu.begins_with("res://") else PAKET + paket_yolu) as Texture2D
	if doku == null:
		push_error("Doku yüklenemedi: " + paket_yolu)
		return
	var kaynak := TileSetAtlasSource.new()
	kaynak.texture = doku
	kaynak.use_texture_padding = false          ## piksel-hassas, kayma yok
	kaynak.texture_region_size = Vector2i(KARO, KARO_Y)
	kaynak.create_tile(Vector2i(0, 0))
	ts.add_source(kaynak, id)


# =========================================================================
#  YERLEŞİM (zemin + detaylar) — deterministik
# =========================================================================
func _yerlesim() -> Dictionary:
	_manifest = JSON.parse_string(FileAccess.get_file_as_string(PAKET + "manifest.json"))
	if _manifest.is_empty():
		push_error("manifest.json okunamadı")
	_rng.seed = TOHUM

	# 1) Köşe haritası: toprak mı, çim mi? (tasarım alanı + çevre kuşağı)
	var koseler: Array = []
	for a in range(-CEVRE, HARITA + CEVRE + 1):
		var satir: Array = []
		for b in range(-CEVRE, HARITA + CEVRE + 1):
			satir.append(_toprak_mi(float(a), float(b)))
		koseler.append(satir)

	# 2) Zemin: her karo dört köşesinden seçilir (Wang/köşe autotile)
	var zemin: Array = []
	for x in range(-CEVRE, HARITA + CEVRE):
		for y in range(-CEVRE, HARITA + CEVRE):
			var nn := _nn(koseler, x, y)
			var kaynak_id: int
			if nn == 0:
				kaynak_id = _rng.randi_range(0, 3)          ## saf çim, varyantlı
			elif nn == 15:
				kaynak_id = 20 + _rng.randi_range(0, 3)      ## saf toprak, varyantlı
			else:
				kaynak_id = 4 + nn                           ## geçiş karosu
			zemin.append({"x": x, "y": y, "kaynak": kaynak_id})

	# 3) Detaylar — ekranın tamamına, tasarım alanına özel kompozisyon korunarak
	var props: Array = []
	var yerlesen: Array[Vector2] = []
	var yasak: Array = [
		{"c": OBA, "r": OBA_YASAK},
		{"c": KAMP, "r": KAMP_YASAK},
		{"c": KAYALIK, "r": KAYALIK_YASAK},
		{"c": CALILIK, "r": CALILIK_YASAK},
	]

	for s in _serpistirme_listesi():
		var adet := 0
		var deneme := 0
		while adet < int(s["adet"]) and deneme < 8000:
			deneme += 1
			var fx := _rng.randf_range(float(-CEVRE), float(HARITA + CEVRE))
			var fy := _rng.randf_range(float(-CEVRE), float(HARITA + CEVRE))
			var p := Vector2(fx, fy)
			if not _ekranda_mi(_dunya(fx, fy)):
				continue
			if _yasakta(p, yasak):
				continue
			if _rng.randf() > _yogunluk(fx, fy):
				continue
			var toprak := 1 if _toprak_mi(fx, fy) else 0
			var istenen := int(s["toprak"])
			if istenen != 2 and istenen != toprak:
				continue
			var ok := true
			for q in yerlesen:
				if p.distance_to(q) < float(s["mesafe"]):
					ok = false
					break
			if not ok:
				continue
			yerlesen.append(p)
			_prop_ekle(props, "%s_r%d" % [s["anahtar"], _rng.randi_range(0, 3)], fx, fy)
			adet += 1

	_oba_kur(props)
	_kamp_kur(props)
	_kayalik_kur(props)
	_calilik_kur(props)

	return {"zemin": zemin, "props": props, "koseler": koseler}


func _serpistirme_listesi() -> Array:
	## toprak: 0 = sadece çim, 1 = sadece toprak, 2 = serbest
	## Sayılar ekranın tamamı (tasarım alanının ~4 katı) için ölçeklendi.
	return [
		{"anahtar": "grass_tuft", "adet": 36, "toprak": 0, "mesafe": 1.00},
		{"anahtar": "flowers", "adet": 15, "toprak": 0, "mesafe": 1.20},
		{"anahtar": "bush", "adet": 16, "toprak": 0, "mesafe": 1.35},
		{"anahtar": "bush_large", "adet": 4, "toprak": 0, "mesafe": 1.90},
		{"anahtar": "rock_small", "adet": 9, "toprak": 2, "mesafe": 1.20},
		{"anahtar": "rock_large", "adet": 4, "toprak": 2, "mesafe": 1.70},
		{"anahtar": "pebbles", "adet": 14, "toprak": 1, "mesafe": 0.95},
		{"anahtar": "stump", "adet": 3, "toprak": 2, "mesafe": 1.60},
	]


## Düşük frekanslı yoğunluk maskesi: detaylar her yere eşit serpilmez,
## bazı yerler açık kalır bazı yerlerde doğal öbekler oluşur.
func _yogunluk(a: float, b: float) -> float:
	var n := 0.5 + 0.5 * sin(a * 0.62 + b * 0.31) * cos(b * 0.47 - a * 0.23)
	return 0.22 + 0.78 * clampf(n, 0.0, 1.0)


## Taş oba (kurgan): aynı irilikte taşlardan oluşan, neredeyse bitişik bir
## çember (kerb) + merkez taşı. Bozkır inanışındaki "oba / taş yığını" imgesi.
func _oba_kur(props: Array) -> void:
	for i in range(8):
		var a := TAU * float(i) / 8.0 + 0.26
		_prop_ekle(props, "rock_large_r%d" % (i % 4), OBA.x + cos(a) * 1.15, OBA.y + sin(a) * 1.15)
	_prop_ekle(props, "rock_small_r1", OBA.x, OBA.y)
	_prop_ekle(props, "grass_tuft_r2", OBA.x - 1.95, OBA.y + 0.90)
	_prop_ekle(props, "grass_tuft_r0", OBA.x + 2.00, OBA.y - 1.00)


## Kamp: küçük taşlardan ocak çemberi, devrilmiş kütük ve kütük dibi.
func _kamp_kur(props: Array) -> void:
	for i in range(6):
		var a := TAU * float(i) / 6.0 + 0.3
		_prop_ekle(props, "rock_small_r%d" % (1 if i % 2 == 0 else 3), KAMP.x + cos(a) * 0.52, KAMP.y + sin(a) * 0.52)
	_prop_ekle(props, "log_r1", KAMP.x - 1.55, KAMP.y + 1.00)
	_prop_ekle(props, "stump_r0", KAMP.x + 1.40, KAMP.y + 0.90)
	_prop_ekle(props, "bush_r3", KAMP.x + 0.30, KAMP.y - 1.70)


## Kayalık: irili ufaklı taşların doğal kümesi.
func _kayalik_kur(props: Array) -> void:
	_prop_ekle(props, "boulders_r1", KAYALIK.x - 0.35, KAYALIK.y + 0.30)
	_prop_ekle(props, "rock_large_r2", KAYALIK.x + 0.80, KAYALIK.y - 0.60)
	_prop_ekle(props, "rock_large_r0", KAYALIK.x - 1.00, KAYALIK.y - 0.80)
	_prop_ekle(props, "rock_small_r2", KAYALIK.x + 1.00, KAYALIK.y + 0.80)
	_prop_ekle(props, "rock_small_r0", KAYALIK.x - 0.10, KAYALIK.y - 1.25)


## Çalılık: seyrek çalı kümesi (biri büyük).
func _calilik_kur(props: Array) -> void:
	_prop_ekle(props, "bush_large_r1", CALILIK.x, CALILIK.y)
	_prop_ekle(props, "bush_r0", CALILIK.x - 0.95, CALILIK.y + 0.55)
	_prop_ekle(props, "bush_r2", CALILIK.x + 0.35, CALILIK.y - 0.85)
	_prop_ekle(props, "bush_r1", CALILIK.x - 0.55, CALILIK.y - 1.15)


# =========================================================================
#  SAHNEYİ KURMA
# =========================================================================
func _sahneyi_kur(ts: TileSet, yerlesim: Dictionary) -> Node2D:
	var kok := Node2D.new()
	kok.name = "BozkirHaritasi"
	kok.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

	## Arka plan: kameradan etkilenmemesi için CanvasLayer içinde (güvenlik ağı;
	## zemin zaten ekranın tamamını kaplar).
	var arka := CanvasLayer.new()
	arka.name = "ArkaPlan"
	arka.layer = -1
	kok.add_child(arka)

	var fon := ColorRect.new()
	fon.name = "Fon"
	fon.color = FON_RENGI
	fon.set_anchors_preset(Control.PRESET_FULL_RECT)
	fon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	arka.add_child(fon)

	## Zemin katmanı (TileMapLayer + TileSet)
	var zemin := TileMapLayer.new()
	zemin.name = "ZeminLayer"
	zemin.tile_set = ts
	zemin.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	kok.add_child(zemin)

	for k in yerlesim["zemin"]:
		zemin.set_cell(Vector2i(k["x"], k["y"]), k["kaynak"], Vector2i(0, 0))

	## Detay katmanı (ayak pivotuna göre yerleşmiş, Y-sıralı sprite'lar)
	var detay := Node2D.new()
	detay.name = "Detaylar"
	detay.y_sort_enabled = true
	kok.add_child(detay)

	var i := 0
	for p in yerlesim["props"]:
		var doku: Texture2D = load(p["yol"]) as Texture2D
		if doku == null:
			continue
		var sp := Sprite2D.new()
		sp.name = "Detay_%03d_%s" % [i, String(p["key"]).get_slice("_r", 0)]
		sp.texture = doku
		sp.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		sp.centered = true
		## Paketin "foot" pivotunu karo merkezine oturt:
		## böylece düğümün konumu tam olarak ayak noktası olur (Y-sıralama doğru).
		var bacak: Vector2 = p["bacak"]
		sp.offset = Vector2(doku.get_width() * 0.5 - bacak.x, doku.get_height() * 0.5 - bacak.y)
		sp.position = p["pos"]
		detay.add_child(sp)
		i += 1

	## Ocaklar (ateş): animasyonlu dekoratif öğeler. Detaylar düğümü Y-sıralı
	## olduğu için taş/çalı ile aynı derinlik kuralına uyar; tabanları ayak
	## noktasına oturduğu için ne havada durur ne zeminden taşar.
	if ResourceLoader.exists(OCAK_SAHNESI):
		var ocak_sahnesi: PackedScene = load(OCAK_SAHNESI) as PackedScene
		if ocak_sahnesi != null:
			var no := 0
			for k in OCAKLAR:
				var ocak: Node2D = ocak_sahnesi.instantiate() as Node2D
				if ocak == null:
					continue
				ocak.name = "Ocak_%02d" % no
				ocak.position = _dunya(k.x, k.y)
				detay.add_child(ocak)
				no += 1
			print("yerleştirilen ocak: ", no)
	else:
		push_warning("Ocak sahnesi bulunamadı: " + OCAK_SAHNESI)

	## Mistik yeşil ışık: aynı canvas'taki tüm çizimleri yeşile çeker.
	var isik := CanvasModulate.new()
	isik.name = "MistikIsik"
	isik.color = MISTIK_TINT
	kok.add_child(isik)

	## Vinyet: ekran kenarlarını koyulaştıran radyal geçiş.
	## Doku motor tarafından üretilir (GradientTexture2D) — ek dosya yok.
	var hava := CanvasLayer.new()
	hava.name = "Hava"
	hava.layer = 1
	kok.add_child(hava)

	var vinyet := TextureRect.new()
	vinyet.name = "Vinyet"
	vinyet.texture = _vinyet_dokusu()
	vinyet.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	vinyet.stretch_mode = TextureRect.STRETCH_SCALE
	vinyet.set_anchors_preset(Control.PRESET_FULL_RECT)
	vinyet.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hava.add_child(vinyet)

	## Kamera: tasarım alanının merkezine bakar; zemin zaten ekranı doldurur.
	var kamera := Camera2D.new()
	kamera.name = "Kamera"
	kamera.zoom = Vector2.ONE
	kamera.position = zemin.map_to_local(MERKEZ_KARO)
	kok.add_child(kamera)

	if ResourceLoader.exists(SAHNE_SCRIPT):
		kok.script = load(SAHNE_SCRIPT)

	_sahiplik_ata(kok)
	return kok


## Merkezi saydam, kenarları koyu yeşile giden radyal geçiş dokusu.
func _vinyet_dokusu() -> GradientTexture2D:
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.55, 1.0])
	g.colors = PackedColorArray([
		Color(VIGNETTE_RENGI.r, VIGNETTE_RENGI.g, VIGNETTE_RENGI.b, 0.0),
		Color(VIGNETTE_RENGI.r, VIGNETTE_RENGI.g, VIGNETTE_RENGI.b, VIGNETTE_RENGI.a * 0.07),
		VIGNETTE_RENGI,
	])
	var t := GradientTexture2D.new()
	t.gradient = g
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(1.0, 0.5)
	t.width = 256
	t.height = 256
	return t


## PackedScene'e girmesi için HER düğümün owner'ı sahne kökü olmalı.
## (Ara düğümlerin değil — bu yüzden kök ayrı taşınır.)
## Sahneye "instance" olarak konan alt sahnelerin (ör. ocak.tscn) İÇİNE
## girilmez; onların iç sahipliği kendi sahnesinde kalmalıdır.
func _sahiplik_ata(kok: Node, dal: Node = null) -> void:
	var dugum: Node = dal if dal != null else kok
	for c in dugum.get_children():
		c.owner = kok
		if c.scene_file_path.is_empty():
			_sahiplik_ata(kok, c)


# =========================================================================
#  GEOMETRİ / YARDIMCILAR
# =========================================================================
func _dunya(fx: float, fy: float) -> Vector2:
	return Vector2((fx + fy) * KARO * 0.5 + KARO * 0.5, (fy - fx) * KARO_Y * 0.5 + KARO_Y * 0.5)


## Nokta, kameranın gördüğü dikdörtgenin içinde mi? (kenarda küçük pay)
func _ekranda_mi(w: Vector2) -> bool:
	var pay := 10.0
	return absf(w.x - KAMERA_MERKEZ.x) <= GORUNUM.x * 0.5 - pay \
		and absf(w.y - KAMERA_MERKEZ.y) <= GORUNUM.y * 0.5 - pay


func _yasakta(p: Vector2, yasak: Array) -> bool:
	for y in yasak:
		if p.distance_to(y["c"]) < float(y["r"]):
			return true
	return false


func _segment_mesafe(p: Vector2, s: Vector2, e: Vector2) -> float:
	var ab := e - s
	var t := clampf((p - s).dot(ab) / ab.length_squared(), 0.0, 1.0)
	return (p - (s + ab * t)).length()


func _yola_mesafe(p: Vector2) -> float:
	var en := 999.0
	for i in range(YOL.size() - 1):
		en = minf(en, _segment_mesafe(p, YOL[i], YOL[i + 1]))
	return en


## (a,b) noktası toprak mı? Yol koridoru + meydanlar + organik dalgalanma.
func _toprak_mi(a: float, b: float) -> bool:
	var p := Vector2(a, b)
	var dalga := 0.16 * sin(a * 2.1 + b * 1.4) + 0.12 * cos(a * 0.9 - b * 2.3)
	if _yola_mesafe(p) < YOL_YARICAP + YOL_DALGA * absf(sin(a * 1.5 + b * 0.6)) + dalga:
		return true
	if p.distance_to(OBA) < OBA_MEYDAN + 0.22 * sin(a * 2.6 - b * 1.2):
		return true
	if p.distance_to(KAMP) < KAMP_MEYDAN + 0.22 * cos(a * 1.8 + b * 2.4):
		return true
	return false


## Karo (x,y) için köşe biti: NW*8 + NE*4 + SE*2 + SW*1
## Ekran: NW = üst, NE = sağ, SE = alt, SW = sol köşesi.
## Köşe haritası CEVRE kadar kaydırılmış indekslenir.
func _nn(koseler: Array, x: int, y: int) -> int:
	var nw := 1 if koseler[x + 1 + CEVRE][y + CEVRE] else 0
	var ne := 1 if koseler[x + 1 + CEVRE][y + 1 + CEVRE] else 0
	var se := 1 if koseler[x + CEVRE][y + 1 + CEVRE] else 0
	var sw := 1 if koseler[x + CEVRE][y + CEVRE] else 0
	return nw * 8 + ne * 4 + se * 2 + sw


func _bacak(anahtar: String) -> Vector2:
	var d: Dictionary = _manifest["size_96"]["nature"][MEVSIM][anahtar]
	var f: Dictionary = d["foot"]
	return Vector2(float(f["x"]), float(f["y"]))


func _prop_ekle(props: Array, anahtar: String, fx: float, fy: float) -> void:
	var yol := PAKET_96 + "nature_96/%s/%s.png" % [MEVSIM, anahtar]
	var doku: Texture2D = load(yol) as Texture2D
	if doku == null:
		push_error("Detay dokusu yüklenemedi: " + anahtar)
		return
	props.append({
		"key": anahtar,
		"yol": yol,
		"pos": _dunya(fx, fy),
		"bacak": _bacak(anahtar),
		"boyut": Vector2(doku.get_width(), doku.get_height()),
	})


# =========================================================================
#  ÖNİZLEME (editör dışı görsel kontrol; oyunu etkilemez)
# =========================================================================
## Kameranın gördüğü kareyi, oyunun atmosferiyle (yeşil ışık + vinyet) birlikte
## PNG olarak yazar. Bakmak için: res://bozkir_haritasi_onizleme.png
func onizleme(olcek: int = 2) -> void:
	var yerlesim := _yerlesim()
	var kaydir := GORUNUM * 0.5 - KAMERA_MERKEZ     ## dünya -> tuval
	var resim := Image.create(int(GORUNUM.x) * olcek, int(GORUNUM.y) * olcek, false, Image.FORMAT_RGBA8)
	resim.fill(FON_RENGI)

	for k in yerlesim["zemin"]:
		var doku := _kaynak_doku(int(k["kaynak"]))
		if doku == null:
			continue
		var kok := _dunya(float(k["x"]), float(k["y"])) - Vector2(KARO * 0.5, KARO_Y * 0.5) + kaydir
		_blit(resim, doku.get_image(), int(kok.x), int(kok.y), olcek)

	## Nesneler (çalı/taş + ocaklar) ayak noktalarına göre Y-sıralı çizilir.
	## Önizlemede ocaklar ilk kareleriyle görünür; oyunda animasyonludurlar.
	var cizim: Array = []
	for p in yerlesim["props"]:
		var doku: Texture2D = load(p["yol"]) as Texture2D
		if doku == null:
			continue
		cizim.append({"y": float(p["pos"].y), "doku": doku,
			"sol_ust": (p["pos"] as Vector2) - (p["bacak"] as Vector2)})

	if ResourceLoader.exists(OCAK_SAHNESI):
		var ocak_sahnesi: PackedScene = load(OCAK_SAHNESI) as PackedScene
		if ocak_sahnesi != null:
			var ornek: Node = ocak_sahnesi.instantiate()
			var alev: AnimatedSprite2D = ornek.get_node_or_null("Alev") as AnimatedSprite2D
			if alev != null and alev.sprite_frames != null:
				var kare: Texture2D = alev.sprite_frames.get_frame_texture(alev.animation, 0)
				if kare != null:
					var boy := kare.get_size()
					for k in OCAKLAR:
						var ayak: Vector2 = _dunya(k.x, k.y)
						cizim.append({"y": ayak.y, "doku": kare,
							"sol_ust": ayak + alev.offset - boy * 0.5})
			ornek.free()

	cizim.sort_custom(func(a, b): return float(a["y"]) < float(b["y"]))
	for c in cizim:
		var sol: Vector2 = (c["sol_ust"] as Vector2) + kaydir
		_blit(resim, (c["doku"] as Texture2D).get_image(), int(sol.x), int(sol.y), olcek)

	_atmosfer_uygula(resim)
	var hata := resim.save_png(ONIZLEME_PNG)
	print("önizleme kaydedildi: ", ONIZLEME_PNG, " (hata=", hata, ")")
	_ozet_yazdir(yerlesim)


func _kaynak_doku(id: int) -> Texture2D:
	if id < 4:
		return load(PAKET + "tiles_96/grass/grass_v%d.png" % id) as Texture2D
	if id < 20:
		return load(PAKET_96 + "transitions_96/grass__dirt/grass__dirt_%02d.png" % (id - 4)) as Texture2D
	return load(PAKET + "tiles_96/dirt/dirt_v%d.png" % (id - 20)) as Texture2D


## Oyunun atmosferini önizlemeye uygular: CanvasModulate tinti + radyal vinyet.
func _atmosfer_uygula(resim: Image) -> void:
	var en := float(resim.get_width())
	var boy := float(resim.get_height())
	for y in range(resim.get_height()):
		var ny := (float(y) + 0.5) / boy * 2.0 - 1.0
		for x in range(resim.get_width()):
			var nx := (float(x) + 0.5) / en * 2.0 - 1.0
			var c := resim.get_pixel(x, y)
			var d := sqrt(nx * nx + ny * ny)
			var a := clampf((d - 0.55) / 0.45, 0.0, 1.0)
			a = a * a * VIGNETTE_RENGI.a
			resim.set_pixel(x, y, Color(
				lerpf(c.r * MISTIK_TINT.r, VIGNETTE_RENGI.r, a),
				lerpf(c.g * MISTIK_TINT.g, VIGNETTE_RENGI.g, a),
				lerpf(c.b * MISTIK_TINT.b, VIGNETTE_RENGI.b, a), 1.0))


## Kaynağın yalnızca hedefe düşen bölümünü çizer (kırpma) — hız için şart.
func _blit(hedef: Image, kaynak: Image, px: int, py: int, olcek: int) -> void:
	var sinir_x := int(ceil(float(hedef.get_width()) / float(olcek)))
	var sinir_y := int(ceil(float(hedef.get_height()) / float(olcek)))
	var x0 := maxi(0, -px)
	var y0 := maxi(0, -py)
	var x1 := mini(kaynak.get_width(), sinir_x - px)
	var y1 := mini(kaynak.get_height(), sinir_y - py)
	for y in range(y0, y1):
		for x in range(x0, x1):
			var c := kaynak.get_pixel(x, y)
			if c.a <= 0.004:
				continue
			for sy in range(olcek):
				for sx in range(olcek):
					var dx := (px + x) * olcek + sx
					var dy := (py + y) * olcek + sy
					if dx < 0 or dy < 0 or dx >= hedef.get_width() or dy >= hedef.get_height():
						continue
					var d := hedef.get_pixel(dx, dy)
					hedef.set_pixel(dx, dy, Color(
						c.r * c.a + d.r * (1.0 - c.a),
						c.g * c.a + d.g * (1.0 - c.a),
						c.b * c.a + d.b * (1.0 - c.a), 1.0))
