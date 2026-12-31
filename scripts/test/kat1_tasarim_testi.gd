extends SceneTree
## Tasarım dokümanı kontrolleri: Ak/Kara gizliliği, gök olaylarının etkileri, Kıyand akışı.
## Çalıştırma: godot --headless --fixed-fps 60 --path . -s res://scripts/test/kat1_tasarim_testi.gd
var hata := 0
var v
var s
var oy: OdaYoneticisi
var kam: KamOyuncu


func d(k: bool, m: String) -> void:
	print(("  ✓ " if k else "  ✗ ") + m)
	if not k:
		hata += 1


func bekle(t: float) -> void:
	await create_timer(t).timeout
	while GecisEfekti.suruyor(self):
		await process_frame


func ac() -> void:
	v.can = 20
	change_scene_to_file("res://scenes/kat_1.tscn")
	await bekle(0.6)
	s = current_scene
	oy = s.oda_yoneticisi
	kam = s.kam


## Metinde seçimin tarafını ele veren söz var mı?
func sizinti(metin: String) -> bool:
	var t := metin
	for ad in ["Ak Geyik", "Kara Albıs", "Kara Tilki"]:
		t = t.replace(ad, "")
	var r := RegEx.create_from_string("(?i)(^|[^\\p{L}])(ak|kara|terazi\\p{L}*|lanet\\p{L}*|günah|sevap)($|[^\\p{L}])")
	return r.search(t) != null


func gizlilik() -> void:
	print("== Ak/Kara gizliliği")
	d(sizinti("Umay (Ak)") and sizinti("Terazi Ak'a kayar") and sizinti("KARA −15") and not sizinti("Karaş Han'ın eli, Akçan: 3"), "süzgeç bilinen sızıntıları yakalıyor")
	var terazili := 0
	for tip in OdaYoneticisi.Tip.values():
		var yazilar: Array[String] = [OdulTablosu.baslik(tip), OdulTablosu.aciklama(tip, v)]
		for o in OdulTablosu.secenekler(tip, v):
			terazili += 1 if o["terazi"] != 0 else 0
			yazilar.append_array([o["metin"], o["aciklama"]])
			v.akca = 500
			yazilar.append(OdulTablosu.uygula(o.duplicate(), v))
		for y in yazilar:
			if sizinti(y):
				d(false, "sızıntı: " + y)
	d(terazili == 4, "terazi kaydıran 4 seçenek var, hiçbiri metninde söylemiyor")
	v.run_baslat()
	# Panel: aynı ekrandaki bütün seçenekler aynı görünümde.
	for tip in [OdaYoneticisi.Tip.SUNAK, OdaYoneticisi.Tip.ELIT, OdaYoneticisi.Tip.KIYRA]:
		s.secim_paneli.goster("x", "", OdulTablosu.secenekler(tip, v), tip == OdaYoneticisi.Tip.SUNAK)
		var gorunum := {}
		var yazi := ""
		for b in s.secim_paneli._liste.get_children():
			var st = b.get_theme_stylebox("normal")
			var renkler := [st.bg_color, st.border_color] if st is StyleBoxFlat else [st]
			for l in b.find_children("*", "Label", true, false):
				renkler.append(l.get_theme_color("font_color"))
				yazi += l.text + " | "
			renkler.append(b.get_theme_color("font_color"))
			gorunum[str(renkler)] = true
			yazi += b.text + " | "
			if not b.find_children("*", "TextureRect", true, false).is_empty() or b.icon != null:
				d(false, "seçenekte simge var")
		d(gorunum.size() == 1 and not sizinti(yazi), "%s: seçenekler tek görünümde" % OdulTablosu.baslik(tip))
	s.secim_paneli.visible = false
	# Terazi arka planda işler, pasifler dokümandaki gibi.
	v.ak_kara = 0
	OdulTablosu.uygula(OdulTablosu.secenekler(OdaYoneticisi.Tip.SUNAK, v)[0], v)
	d(v.ak_kara == 15, "Umay sessizce +15")
	OdulTablosu.uygula(OdulTablosu.secenekler(OdaYoneticisi.Tip.SUNAK, v)[2], v)
	d(v.ak_kara == 0, "Karaş Han sessizce −15")
	v.ak_kara = -50
	d(is_equal_approx(v.terazi_hasar_carpani(), 1.10) and v.terazi_iyilesme_carpani() == 1.0, "−50: hasar +%10")
	v.ak_kara = 75
	d(is_equal_approx(v.terazi_iyilesme_carpani(), 1.30) and v.terazi_hasar_carpani() == 1.0, "+75: iyileşme +%30")
	v.run_baslat()
	v.nazar_kalan = 5
	oy.set_physics_process(false)
	oy._odayi_temizle()
	v.oda_basladi()
	for i in 2:
		kam._dokunulmaz_kalan = 0.0
		kam.hasar_al(2)
	d(v.can == v.azami_can - 2 and v.nazar_kalan == 4, "Nazar Boncuğu odada yalnız ilk darbeyi karşıladı")
	v.nazar_kalan = 0
	v.nazar_hazir = false
	oy.set_physics_process(true)


func olay_odasi(ad: String, id: String) -> GokEtkisi:
	oy.oda_baslat(id)
	if oy.gok_etkisi != null:
		oy.gok_etkisi.free()
	for x in get_nodes_in_group("dusmanlar"):
		x.free()
	oy._siradaki.clear()
	var g := GokEtkisi.new()
	g.ad = ad
	g.yonetici = oy
	oy.gok_olayi = {"ad": ad}
	oy.gok_etkisi = g
	oy._ekle(g)
	return g


func gok() -> void:
	print("== Gök olayları")
	var g := olay_odasi("Yıldırım", "koru")
	var agac: KayinAgaci = get_nodes_in_group("agaclar")[0]
	d(agac.gizli > 0, "ağaçta %d gizli düşman" % agac.gizli)
	kam.global_position = oy.dunyaya(OdaYoneticisi.GIRIS)
	oy._dalga_baslat()
	var gizli := agac.gizli
	var once := oy.kalan_dusman()
	g._dusur(agac.global_position, agac)
	d(agac.gizli == 0 and oy.kalan_dusman() == once + gizli, "ağaca düşen yıldırım %d saklananı çıkardı" % gizli)
	kam._dokunulmaz_kalan = 0.0
	v.can = 20
	g._dusur(kam.global_position, null)
	d(v.can == 19, "yıldırım kama da vurur")

	olay_odasi("Ay Tutulması", "esik")
	oy._dalga_baslat()
	var ruh := get_nodes_in_group("dusmanlar").filter(func(x): return x.tur == Dusman.Tur.RUH)
	d(not ruh.is_empty() and ruh.all(func(x): return is_equal_approx(x.olay_hasar_carpani, 1.3 * oy.dusman_hasar_carpani)) and oy.gok_etkisi.oda_sonu_kutu() > 0, "Ay Tutulması: ruhlar +%30, ek Kut")
	olay_odasi("Dolunay", "gecit")
	var duz := KaraTilki.new()
	d(oy._dusman_dogur("kara_tilki", Vector2(800, 400)).hiz > duz.hiz, "Dolunay: tilki hızlandı")
	duz.free()
	olay_odasi("Ülker'in Soğuğu", "esik")
	d(kam.kaygan_ivme > 0.0, "Ülker'in Soğuğu: zemin kaygan")
	olay_odasi("Ülker'in Soğuğu", "koru")
	await process_frame
	d(kam.kaygan_ivme > 0.0, "art arda iki Ülker odası: hâlâ kaygan")
	g = olay_odasi("Kayan Yıldız Yağmuru", "esik")
	await process_frame
	d(kam.kaygan_ivme == 0.0, "oda değişince zemin düzeldi")
	oy._dalga_baslat()
	await bekle(7.0)
	d(g._sayac > 1, "meteorlar düşüyor (%d)" % g._sayac)
	g = olay_odasi("Yedi Kurt Koşusu", "koru")
	await process_frame
	oy._dalga_baslat()
	d(is_instance_valid(g.kisrak) and get_nodes_in_group("dusmanlar").any(func(x): return x is GokKurdu and x.kisrak == g.kisrak), "kurtlar kısrağın peşinde")
	d(g.oda_sonu_kutu() == g.kisrak_kutu, "kısrak sağsa ödül")
	kam.global_position = oy.dunyaya(OdaYoneticisi.GIRIS)
	g.kisrak.yaralan(999)
	d(is_equal_approx(oy.kat_hasar_carpani, 1.15) and g.oda_sonu_kutu() == 0, "kısrak düştü: kat boyu +%15")
	# Her odaya girişte %15.
	var say := 0
	for i in 400:
		oy._gok_olayini_kur()
		if oy.gok_etkisi != null:
			say += 1
			oy.gok_etkisi.free()
	d(say > 32 and say < 90, "400 girişte %d gök olayı (≈%%15)" % say)


func dalgalar() -> void:
	print("== Dalga güvenliği")
	oy.oda_baslat("koru")
	for i in 4:
		await bekle(0.3)
		var kacak = get_nodes_in_group("dusmanlar")[0]
		kacak.global_position = Vector2(30, 30)
		await bekle(0.7)
		d(not is_instance_valid(kacak) or Geometry2D.is_point_in_polygon(kacak.global_position, oy.arena), "duvarın dışındaki düşman geri alındı")
		v.set_hp(v.azami_can)
		for x in get_nodes_in_group("dusmanlar"):
			x.hasar_al(9999, Vector2.ZERO)
		if i < 3:
			await bekle(1.0)
			d(oy.dalga == i and oy.kalan_dusman() == 0, "dalga %d bitti: nefes payı" % (i + 1))
			await bekle(oy.dalga_arasi)
			d(oy.dalga == i + 1 and oy.kalan_dusman() > 0, "dalga %d geldi" % (i + 2))
	await bekle(0.4)
	d(oy.temiz and oy.kapi_acik_mi(), "son dalgadan sonra kapı açıldı")
	# Nefes payında oda değişirse eski dalga yeni odaya sızmaz.
	oy.oda_baslat("esik")
	for x in get_nodes_in_group("dusmanlar"):
		x.hasar_al(9999, Vector2.ZERO)
	await bekle(0.5)
	oy.oda_baslat("sunak")
	await bekle(oy.dalga_arasi + 0.5)
	d(oy.kalan_dusman() == 0, "yarım kalan dalga sonraki odaya taşınmadı")


func vur(k: Kiyand) -> void:
	# Faz 1'de arkadan (geyiğin ters yanından): kargı geyiğe değmesin.
	var yan := Vector2.LEFT
	if k.durum == Kiyand.Durum.YEM:
		yan = oy.geyik.global_position.direction_to(k.global_position)
	kam.global_position = k.global_position + yan * 24.0
	kam.yone_bak(-yan)
	kam._vurus_kalan = 0.0
	kam.vur()
	await bekle(0.35)


func kiyand() -> void:
	print("== Kıyand")
	oy.oda_baslat("kiyand")
	var k := oy.kiyand
	var g := oy.geyik
	var olaylar: Array[String] = []
	k.faz_degisti.connect(func(f): olaylar.append("faz%d" % f))
	k.boynuz_saplandi.connect(func(): olaylar.append("saplandi"))
	k.hucum_karsilandi.connect(func(): olaylar.append("karsilandi"))
	k.oldu.connect(func(_x): olaylar.append("oldu"))
	kam.global_position = oy.dunyaya(OdaYoneticisi.GIRIS)
	d(g.bagli and g.ip_ucu != Vector2.INF and s.hud.boss_kutusu.visible if "boss_kutusu" in s.hud else g.bagli, "geyik ağaca bağlı")
	await bekle(5.0)
	d(k.faz == 1 and g.can < g.azami_can, "Faz 1: geyiğe saldırıyor (%d/%d)" % [g.can, g.azami_can])
	for i in k.faz1_darbe_siniri:
		await vur(k)
	d(k.faz == 2 and not g.olu, "vurunca Faz 2, geyik kurtuldu")
	# Ağacın önünde bekle, hücumda yana çekil.
	var t := 0.0
	while not "saplandi" in olaylar and t < 40.0:
		var yon := k.agac.global_position.direction_to(k.global_position)
		if k.durum == Kiyand.Durum.HAZIRLIK:
			kam.global_position = k.agac.global_position + yon * 60.0
		elif k.durum == Kiyand.Durum.HUCUM and k.global_position.distance_to(kam.global_position) < 90.0:
			kam.global_position = k.agac.global_position + yon.orthogonal() * 110.0
		v.set_hp(v.azami_can)
		await physics_frame
		t += 1.0 / 60.0
	d(k.durum == Kiyand.Durum.SAPLANDI, "hücumdan kaçınca boynuz ağaca saplandı (%.1f sn)" % t)
	d(is_equal_approx(k.silah_carpani(Dusman.Malzeme.DEMIR), 3.0) and k._durum_kalan > 1.0, "hasar penceresi %.1f sn, demir ×1.5 ×2" % k._durum_kalan)
	var duz := Kiyand.new()
	d(is_equal_approx(duz.silah_carpani(Dusman.Malzeme.DEMIR), 1.5), "demir zayıflığı +%50")
	duz.free()
	# Karşılama: hücum anında savurma hasarı siler.
	k._durum_degistir(Kiyand.Durum.HUCUM)
	k._hucum_yonu = Vector2.DOWN
	k.global_position = oy.dunyaya(Vector2(400, 200))
	kam.global_position = k.global_position + Vector2(0, 20)
	kam._dokunulmaz_kalan = 0.0
	kam._hasar_kesri = 0.0
	kam._vurus_kalan = 0.0
	v.set_hp(v.azami_can)
	kam.yone_bak(Vector2.UP)
	kam.vur()
	await bekle(0.12)
	d("karsilandi" in olaylar and v.can == v.azami_can, "tam anında savurma hücumu karşıladı")
	var kut: int = v.kut
	for i in 200:
		if k.olu:
			break
		v.set_hp(v.azami_can)
		await vur(k)
	d(k.ofkeli and k.faz == 2, "can azalınca öfkelendi, hâlâ Faz 2")
	await bekle(2.5)
	d(olaylar[0] == "faz2" and olaylar.back() == "oldu", "akış: %s" % " → ".join(olaylar))
	d(v.kut > kut and s.secim_paneli.acik_mi(), "Kut düştü (+%d), kat sonu ödülü açıldı" % (v.kut - kut))
	d(not oy.kapi_acik_mi(), "ödül seçilmeden kapı kapalı")
	s.secim_paneli.sec(0)
	await bekle(0.2)
	d(oy.acik_kapi_sayisi() == 2, "Kat 2 ve Oba kapıları açıldı")
	kam.global_position = oy.dunyaya(OdaYoneticisi.CIKIS)
	await bekle(4.5)
	var beklenen := "ust_kat.tscn"
	d(current_scene != null and current_scene.scene_file_path.ends_with(beklenen), "Kat 2 kapısı → " + beklenen)


func _initialize() -> void:
	seed(7)
	await process_frame
	v = root.get_node("OyunVerisi")
	v.yazgi_secildi = false
	await ac()
	await gizlilik()
	await gok()
	await dalgalar()
	await kiyand()
	print("SONUC: %s (%d hata)" % ["GEÇTİ" if hata == 0 else "BAŞARISIZ", hata])
	quit(1 if hata else 0)
