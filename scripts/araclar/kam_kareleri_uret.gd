extends SceneTree
## Kam vuruş sayfalarından ve VFX sayfalarından SpriteFrames (.tres) üretir.
## Çalıştırma (proje kökünde):
##     godot --headless --path . -s res://scripts/araclar/kam_kareleri_uret.gd
##
## Kam vuruşu: assets/sprites/kam/kam_vurus_{kadin,erkek}_{sag,sol}.png — 8 karelik temiz şeritler.
##   Kaynak karakter_{sag,sol}_vurus.png (1344x756, 2 satır × 8 poz) düz ızgaraya oturmadığı için
##   (kargı / iz komşu hücreye taşıyor) önce araclar/kam_vurus_ayikla.py ile pozlarına ayrılır:
##   her karede ayak ortası hücre ortasında, ayak çizgisi sabit.
##   Çıktı: assets/sprites/kam/kam_vurus_{kadin,erkek}.tres — attack_right · attack_left
##   Meta: ayak (Vector2, karede), boy_piksel (1. karede görünen boy).
##
## VFX: assets/efektler/<ad>.png → assets/efektler/<ad>.tres — tek animasyon "oyna".
##   Baştaki ve sondaki boş kareler atılır (aradakiler korunur: zamanlama bozulmasın).
##   Meta: ust_piksel, alt_piksel, orta_x (tüm karelerin birleşik görünen alanı), kare (Vector2);
##   odak_alt, odak_x, odak_boy: en dolu karenin (ölümde kam silueti, güçlenmede ışık sütunu)
##   belirgin piksellerinin alt kenarı, yatay ortası ve boyu — ayağa hizalama bunu kullanır; uçuşan
##   parçacıklar birleşik alanı genişletse de efekt kamın üstüne oturur.

const KAM_KAYNAK := "res://assets/sprites/kam/"
const EFEKT := "res://assets/efektler/"

## ad: [sütun, satır, fps, döngü]
const EFEKTLER := {
	"vurus_efekt": [6, 12, 40.0, false],
	"burning": [7, 6, 24.0, true],
	"olum_efekt": [8, 13, 45.0, false],
	"guclenme_efekt": [9, 11, 40.0, false],
}

const KAM_SUTUN := 8
const KAM_FPS := 24.0


func _initialize() -> void:
	var hata := 0
	for satir in 2:
		if not _kam_uret(satir):
			hata += 1
	for ad in EFEKTLER:
		if not _efekt_uret(ad, EFEKTLER[ad]):
			hata += 1
	print("KAM_EFEKT_URETIM hata=%d" % hata)
	quit(hata)


# ---------------------------------------------------------------- kam vuruşu

func _kam_uret(satir: int) -> bool:
	var ad := "kadin" if satir == 0 else "erkek"
	var kareler := SpriteFrames.new()
	if kareler.has_animation("default"):
		kareler.remove_animation("default")
	var ayak := Vector2.ZERO
	var boy := 0
	for cift in [["attack_right", "sag"], ["attack_left", "sol"]]:
		var yol: String = KAM_KAYNAK + "kam_vurus_%s_%s.png" % [ad, cift[1]]
		var doku := load(yol) as Texture2D
		if doku == null:
			push_error("Şerit yok (önce araclar/kam_vurus_ayikla.py): " + yol)
			return false
		@warning_ignore("integer_division")
		var kg := doku.get_width() / KAM_SUTUN
		var ky := doku.get_height()
		if cift[1] == "sag":
			# Ayak çizgisi: 1. karede (duruş) belirgin piksellerin en altı; yatayda hücre ortası.
			var ilk := doku.get_image().get_region(Rect2i(0, 0, kg, ky))
			if ilk.is_compressed():
				ilk.decompress()
			var ust := ky
			var alt := 0
			for y in ky:
				for x in range(0, kg, 2):
					if ilk.get_pixel(x, y).a > 0.5:
						ust = mini(ust, y)
						alt = maxi(alt, y + 1)
						break
			ayak = Vector2(kg * 0.5, alt)
			boy = alt - ust
		kareler.add_animation(cift[0])
		kareler.set_animation_speed(cift[0], KAM_FPS)
		kareler.set_animation_loop(cift[0], false)
		for i in KAM_SUTUN:
			var at := AtlasTexture.new()
			at.atlas = doku
			at.region = Rect2(i * kg, 0, kg, ky)
			at.filter_clip = true
			kareler.add_frame(cift[0], at)
	kareler.set_meta("ayak", ayak)
	kareler.set_meta("boy_piksel", boy)
	var cikti := KAM_KAYNAK + "kam_vurus_%s.tres" % ad
	var sonuc := ResourceSaver.save(kareler, cikti)
	print("%s: 2 animasyon × %d kare · ayak %s · boy %d → %s (%s)" % [ad, KAM_SUTUN, ayak, boy, cikti, error_string(sonuc)])
	return sonuc == OK


# ---------------------------------------------------------------- VFX

func _efekt_uret(ad: String, ayar: Array) -> bool:
	var doku := load(EFEKT + ad + ".png") as Texture2D
	if doku == null:
		push_error("Efekt yok: " + ad)
		return false
	var img := doku.get_image()
	if img.is_compressed():
		img.decompress()
	var sutun: int = ayar[0]
	var satir: int = ayar[1]
	@warning_ignore("integer_division")
	var kg := img.get_width() / sutun
	@warning_ignore("integer_division")
	var ky := img.get_height() / satir
	var hucreler: Array[Rect2i] = []
	var dolular: Array[Rect2i] = []
	for r in satir:
		for c in sutun:
			var h := Rect2i(c * kg, r * ky, kg, ky)
			hucreler.append(h)
			dolular.append(_gorunen(img.get_region(h)))
	var bas := 0
	while bas < dolular.size() and dolular[bas].size.x == 0:
		bas += 1
	var son := dolular.size() - 1
	while son > bas and dolular[son].size.x == 0:
		son -= 1
	var odak := -1
	var odak_alfa := 0.0
	for i in range(bas, son + 1):
		if dolular[i].size.x == 0:
			continue
		var top := _alfa_toplami(img, hucreler[i])
		if top > odak_alfa:
			odak_alfa = top
			odak = i
	var birlesik := Rect2i()
	for i in range(bas, son + 1):
		if dolular[i].size.x > 0:
			birlesik = dolular[i] if birlesik.size.x == 0 else birlesik.merge(dolular[i])
	var kareler := SpriteFrames.new()
	if kareler.has_animation("default"):
		kareler.remove_animation("default")
	kareler.add_animation("oyna")
	kareler.set_animation_speed("oyna", ayar[2])
	kareler.set_animation_loop("oyna", ayar[3])
	for i in range(bas, son + 1):
		var at := AtlasTexture.new()
		at.atlas = doku
		at.region = Rect2(hucreler[i])
		at.filter_clip = true
		kareler.add_frame("oyna", at)
	kareler.set_meta("kare", Vector2(kg, ky))
	kareler.set_meta("ust_piksel", birlesik.position.y)
	kareler.set_meta("alt_piksel", birlesik.end.y)
	kareler.set_meta("orta_x", birlesik.get_center().x)
	var od := _guclu_alan(img, hucreler[odak])
	kareler.set_meta("odak_alt", od.end.y)
	kareler.set_meta("odak_x", _alfa_ortasi_x(img, hucreler[odak]))
	kareler.set_meta("odak_boy", od.size.y)
	var yol := EFEKT + ad + ".tres"
	var sonuc := ResourceSaver.save(kareler, yol)
	print("%s: %d×%d hücre %dx%d · kare %d..%d (%d kare, %.0f fps, %.2f sn) · görünen %s · odak kare %d %s → %s (%s)" % [
		ad, sutun, satir, kg, ky, bas, son, son - bas + 1, ayar[2], (son - bas + 1) / float(ayar[2]), birlesik, odak - bas, od, yol, error_string(sonuc)])
	return sonuc == OK


## Görünen (alfa > 0) piksellerin dikdörtgeni; boşsa boyutu 0.
func _gorunen(img: Image) -> Rect2i:
	return img.get_used_rect()


func _alfa_toplami(img: Image, h: Rect2i) -> float:
	var t := 0.0
	for y in range(h.position.y, h.end.y, 2):
		for x in range(h.position.x, h.end.x, 2):
			t += img.get_pixel(x, y).a
	return t


## Hücre içindeki belirgin (alfa ≥ 0.5) pikseller: en az 3 belirgin pikseli olan satır/sütunların
## sınırı (hücreye göre). Soluk hale ve tek tük kıvılcımlar odağı kaydırmaz.
func _guclu_alan(img: Image, h: Rect2i) -> Rect2i:
	var satirlar := PackedInt32Array()
	satirlar.resize(h.size.y)
	var sutunlar := PackedInt32Array()
	sutunlar.resize(h.size.x)
	for y in h.size.y:
		for x in h.size.x:
			if img.get_pixel(h.position.x + x, h.position.y + y).a >= 0.5:
				satirlar[y] += 1
				sutunlar[x] += 1
	var y0 := -1
	var y1 := -1
	for y in h.size.y:
		if satirlar[y] >= 3:
			if y0 < 0:
				y0 = y
			y1 = y
	var x0 := -1
	var x1 := -1
	for x in h.size.x:
		if sutunlar[x] >= 3:
			if x0 < 0:
				x0 = x
			x1 = x
	if y0 < 0 or x0 < 0:
		return img.get_region(h).get_used_rect()
	return Rect2i(x0, y0, x1 - x0 + 1, y1 - y0 + 1)


## Hücre içindeki belirgin piksellerin alfa ağırlıklı yatay ortası (hücreye göre).
func _alfa_ortasi_x(img: Image, h: Rect2i) -> float:
	var t := 0.0
	var tx := 0.0
	for y in range(h.position.y, h.end.y, 2):
		for x in range(h.position.x, h.end.x, 2):
			var a := img.get_pixel(x, y).a
			if a < 0.5:
				continue
			t += a
			tx += a * (x - h.position.x)
	return tx / maxf(t, 0.001)


## Satır şeritlerini bulur; sınırlar boşlukların ortası. Bulamazsa eşit böler.
func _bantlar(img: Image, beklenen: int) -> Array[Vector2i]:
	var n := img.get_height()
	var seritler: Array[Vector2i] = []
	var bas := -1
	for y in n:
		var dolu := false
		for x in range(0, img.get_width(), 2):
			if img.get_pixel(x, y).a > 0.04:
				dolu = true
				break
		if dolu and bas < 0:
			bas = y
		elif not dolu and bas >= 0:
			seritler.append(Vector2i(bas, y))
			bas = -1
	if bas >= 0:
		seritler.append(Vector2i(bas, n))
	while seritler.size() > beklenen:
		var en_kucuk := 0
		for k in range(1, seritler.size() - 1):
			if seritler[k + 1].x - seritler[k].y < seritler[en_kucuk + 1].x - seritler[en_kucuk].y:
				en_kucuk = k
		seritler[en_kucuk] = Vector2i(seritler[en_kucuk].x, seritler[en_kucuk + 1].y)
		seritler.remove_at(en_kucuk + 1)
	var sonuc: Array[Vector2i] = []
	if seritler.size() != beklenen:
		@warning_ignore("integer_division")
		var adim := n / beklenen
		for k in beklenen:
			sonuc.append(Vector2i(k * adim, (k + 1) * adim))
		return sonuc
	for k in beklenen:
		@warning_ignore("integer_division")
		var a := 0 if k == 0 else (seritler[k - 1].y + seritler[k].x) / 2
		@warning_ignore("integer_division")
		var b := n if k == beklenen - 1 else (seritler[k].y + seritler[k + 1].x) / 2
		sonuc.append(Vector2i(a, b))
	return sonuc
