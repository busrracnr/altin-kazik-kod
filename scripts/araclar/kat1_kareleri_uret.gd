extends SceneTree
## Kat 1 düşman hareket sayfalarından SpriteFrames (.tres) üretir.
## Çalıştırma (proje kökünde):
##     godot --headless --path . -s res://scripts/araclar/kat1_kareleri_uret.gd
##
## Kaynak: assets/sprites/kat1/hareket/<ad>_hareket.png (şeffaf zemin, magenta yok)
##   4 satırlı sayfalar: satır 0 aşağı (ön), 1 yukarı (arka), 2 sağ, 3 sol · 6 kare
##   Körmös: tek satır 6 kare (ön yüz); altındaki etiket yazıları kırpılır.
## Çıktı: assets/sprites/kat1/animasyon/<ad>.tres
##   idle_<yön> · walk_<yön> · attack_<yön> · hurt_<yön>
##   (special/death tanımlı değil: DusmanAnimatoru en yakın animasyona düşer.)
## Her kare aynı tuval boyuna AtlasTexture.margin ile oturtulur; ayaklar (gölgenin
## ortası) tuvalde sabit yükseklikte durur: satırlar arası geçişte görsel zıplamaz.
## Meta: ayak_piksel (tuval içinde ayak y'si), boy_piksel (ayaktan tepeye görünen boy).

const KAYNAK := "res://assets/sprites/kat1/hareket/"
const HEDEF := "res://assets/sprites/kat1/animasyon/"
const YONLER_4 := ["asagi", "yukari", "sag", "sol"]

## ad: [satır, sütun, kırpma_y (0 = yok), gölge payı px, idle kareleri, walk fps]
const SAYFALAR := {
	"kormos": [1, 6, 117, 0, [0, 1, 2, 3, 4, 5], 8.0],
	"kara_tilki": [4, 6, 0, 2, [0], 10.0],
	"kizil_albis": [4, 6, 0, 2, [0], 8.0],
	"sari_albis": [4, 6, 0, 2, [0], 8.0],
	"kara_albis": [4, 6, 0, 2, [0], 7.0],
	"kiyand": [4, 6, 0, 2, [0], 8.0],
}


func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(HEDEF))
	var hata := 0
	for ad in SAYFALAR:
		if not _uret(ad, SAYFALAR[ad]):
			hata += 1
	print("KARE_URETIM hata=%d" % hata)
	quit(hata)


func _uret(ad: String, ayar: Array) -> bool:
	var yol: String = KAYNAK + ad + "_hareket.png"
	var doku := load(yol) as Texture2D
	if doku == null:
		push_error("Sayfa yok: " + yol)
		return false
	var img := doku.get_image()
	if img.is_compressed():
		img.decompress()
	var satir: int = ayar[0]
	var sutun: int = ayar[1]
	var kirp_y: int = ayar[2] if ayar[2] > 0 else img.get_height()
	var golge: int = ayar[3]

	var satir_bantlari := _bantlar(img, true, kirp_y, satir)
	var sutun_bantlari := _bantlar(img, false, kirp_y, sutun)

	# Her satırın ayak çizgisi (görünen piksellerin en altı) ve tepe çizgisi, bant içinde.
	var ayaklar: Array[int] = []
	var tepeler: Array[int] = []
	for r in satir:
		var b: Vector2i = satir_bantlari[r]
		var alt := 0
		var ust := b.y - b.x
		for c in sutun:
			var s: Vector2i = sutun_bantlari[c]
			var kullanilan := img.get_region(Rect2i(s.x, b.x, s.y - s.x, b.y - b.x)).get_used_rect()
			if kullanilan.size.y > 0:
				alt = maxi(alt, kullanilan.end.y)
				ust = mini(ust, kullanilan.position.y)
		ayaklar.append(alt)
		tepeler.append(ust)

	var tuval_g := 0
	for s in sutun_bantlari:
		tuval_g = maxi(tuval_g, s.y - s.x)
	var ust_pay := 0
	var alt_pay := 0
	for r in satir:
		var b: Vector2i = satir_bantlari[r]
		ust_pay = maxi(ust_pay, ayaklar[r])
		alt_pay = maxi(alt_pay, (b.y - b.x) - ayaklar[r])
	var tuval_y := ust_pay + alt_pay
	var boy := 0
	for r in satir:
		boy = maxi(boy, ayaklar[r] - tepeler[r] - golge)

	var kareler := SpriteFrames.new()
	if kareler.has_animation("default"):
		kareler.remove_animation("default")
	var yonler: Array = YONLER_4 if satir == 4 else ["asagi"]
	for r in satir:
		var yon: String = yonler[r]
		var b: Vector2i = satir_bantlari[r]
		var dokular: Array[AtlasTexture] = []
		for c in sutun:
			var s: Vector2i = sutun_bantlari[c]
			var at := AtlasTexture.new()
			at.atlas = doku
			at.region = Rect2(s.x, b.x, s.y - s.x, b.y - b.x)
			var gen := s.y - s.x
			var yuk := b.y - b.x
			@warning_ignore("integer_division")
			var sol := (tuval_g - gen) / 2
			at.margin = Rect2(sol, ust_pay - ayaklar[r], tuval_g - gen, tuval_y - yuk)
			at.filter_clip = true
			dokular.append(at)
		_animasyon(kareler, "walk_" + yon, dokular, range(sutun), ayar[5], true)
		_animasyon(kareler, "idle_" + yon, dokular, ayar[4], 6.0, true)
		_animasyon(kareler, "attack_" + yon, dokular, [1, 2, 3, 4], 14.0, false)
		_animasyon(kareler, "hurt_" + yon, dokular, [0], 6.0, false)
	kareler.set_meta("ayak_piksel", ust_pay - golge)
	kareler.set_meta("boy_piksel", boy)
	kareler.set_meta("yonler", yonler)
	var cikti: String = HEDEF + ad + ".tres"
	var sonuc := ResourceSaver.save(kareler, cikti)
	print("%s: %d satır × %d · tuval %dx%d · ayak %d · boy %d · %d animasyon → %s (%s)" % [
		ad, satir, sutun, tuval_g, tuval_y, ust_pay - golge, boy,
		kareler.get_animation_names().size(), cikti, error_string(sonuc)])
	return sonuc == OK


func _animasyon(kareler: SpriteFrames, ad: String, dokular: Array[AtlasTexture], sira: Array, fps: float, dongu: bool) -> void:
	kareler.add_animation(ad)
	kareler.set_animation_speed(ad, fps)
	kareler.set_animation_loop(ad, dongu)
	for i in sira:
		kareler.add_frame(ad, dokular[int(i) % dokular.size()])


## Dolu piksel şeritlerini bulur, beklenen sayıya indirger; sınırlar boşlukların ortası.
## Bulunamazsa eşit ızgaraya düşer.
func _bantlar(img: Image, satirlar: bool, kirp_y: int, beklenen: int) -> Array[Vector2i]:
	var n := kirp_y if satirlar else img.get_width()
	var dolu: Array[bool] = []
	for i in n:
		var var_mi := false
		var m := img.get_width() if satirlar else kirp_y
		for j in m:
			var p := img.get_pixel(j, i) if satirlar else img.get_pixel(i, j)
			if p.a > 0.04:
				var_mi = true
				break
		dolu.append(var_mi)
	var seritler: Array[Vector2i] = []
	var bas := -1
	for i in n:
		if dolu[i] and bas < 0:
			bas = i
		elif not dolu[i] and bas >= 0:
			seritler.append(Vector2i(bas, i))
			bas = -1
	if bas >= 0:
		seritler.append(Vector2i(bas, n))
	# Fazla şeritleri en küçük boşluktan birleştir (ör. bitişik kareler arası 1 px boşluk yoksa).
	while seritler.size() > beklenen:
		var en_kucuk := 0
		for k in range(1, seritler.size() - 1):
			if seritler[k + 1].x - seritler[k].y < seritler[en_kucuk + 1].x - seritler[en_kucuk].y:
				en_kucuk = k
		seritler[en_kucuk] = Vector2i(seritler[en_kucuk].x, seritler[en_kucuk + 1].y)
		seritler.remove_at(en_kucuk + 1)
	var sonuc: Array[Vector2i] = []
	if seritler.size() != beklenen:
		var adim := float(n) / beklenen
		for k in beklenen:
			sonuc.append(Vector2i(roundi(k * adim), roundi((k + 1) * adim)))
		return sonuc
	for k in beklenen:
		var a := 0 if k == 0 else (seritler[k - 1].y + seritler[k].x) / 2
		var b := n if k == beklenen - 1 else (seritler[k].y + seritler[k + 1].x) / 2
		sonuc.append(Vector2i(a, b))
	return sonuc
