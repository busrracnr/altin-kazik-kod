extends SceneTree
## Çalıştırma: godot --headless --path . -s res://scripts/test/kat1_yeni_testi.gd
## Kat 1 yenilikleri: sınırlar, kapılar, harita, HUD çakışması, yıl kuralları.
var hata := 0
var v
var s
var oy
var kam
func d(k: bool, m: String) -> void:
	print(("  ✓ " if k else "  ✗ ") + m)
	if not k: hata += 1
func bekle(t: float) -> void:
	await create_timer(t).timeout
	while GecisEfekti.suruyor(self): await process_frame  # kapı geçişi bitsin
func ac(yil: int) -> void:
	v.yazgi_secildi = yil >= 0; v.secilen_takvim_yili = yil; v.aktif_takimyildiz = "Ülker"; v.can = 20
	change_scene_to_file("res://scenes/kat_1.tscn"); await bekle(0.5)
	s = current_scene; oy = s.oda_yoneticisi; kam = s.kam
	if yil >= 0:
		d(s.yazgi_karti.acik_mi() and oy.sira == -1, "yıl %d: Yazgı Kartı önce" % yil)
		s.yazgi_karti.kapat(); s.yazgi_karti.kapat(); await bekle(0.1)
		d(oy.sira == 0, "kart kapanınca oda 1")
func bitir() -> void:
	oy._odayi_temizle(); oy._savas = false; oy.temiz = true; oy._kapiyi_ac(); await bekle(0.1)
func dunya_kut() -> int:
	return s.dunya.get_children().filter(func(c): return c is Kut and not c.is_queued_for_deletion()).size()
func _initialize() -> void:
	await process_frame
	v = root.get_node("OyunVerisi")
	print("== Sınırlar"); await ac(-1)
	var pol: PackedVector2Array = s.get_node("ArenaSiniri/Kenar").polygon
	var kisi := func(p: Vector2, pay: float, ad: String) -> void:
		var ic := Geometry2D.is_point_in_polygon(p, pol)
		for i in pol.size():
			if Geometry2D.get_closest_point_to_segment(p, pol[i], pol[(i + 1) % pol.size()]).distance_to(p) < pay: ic = false
		if oy.alan.kesin_bosluk(p) < pay: ic = false
		if not ic: d(false, "%s alan dışında/engelde: %s" % [ad, p / 2.0])
	for ad in OdaYoneticisi.DOGUM_DUZENLERI: for p in OdaYoneticisi.DOGUM_DUZENLERI[ad]: kisi.call(oy.dunyaya(p), 14.0, "doğum")
	kisi.call(oy.dunyaya(OdaYoneticisi.GIRIS), 14.0, "giriş")
	for id in oy.harita:
		var o: Dictionary = oy.harita[id]
		if true:
			var agaclar: Array = o.get("agaclar", [])
			if o.has("dalgalar"): d(not agaclar.is_empty() and o["dalgalar"].size() in [3, 4], "%s: %d dalga, %d ağaç" % [o["ad"], o["dalgalar"].size(), agaclar.size()])
			for a in agaclar:
				kisi.call(oy.dunyaya(a[1]), 8.0, "ağaç")
				var yerler: Array = o.get("tuzaklar", []) + o.get("tarafsizlar", []).map(func(t): return t["konum"])
				for dz in o.get("duzenler", []): yerler += OdaYoneticisi.DOGUM_DUZENLERI[dz]
				for y in yerler + o.get("kesif", []) + [OdaYoneticisi.GIRIS, OdaYoneticisi.CIKIS_PATIKA, OdaYoneticisi.CIKIS_GERI] + OdaYoneticisi.DONUS_NOKTALARI.values():
					if y.distance_to(a[1]) * oy.olcek < 24.0: d(false, "%s: %s ağaca çok yakın %s" % [id, y, a[1]])
			for p in o.get("kesif", []): kisi.call(oy.dunyaya(p), 8.0, id + " keşif")
			for t in o.get("tuzaklar", []): kisi.call(oy.dunyaya(t), 9.0, "tuzak")
			for t in o.get("tarafsizlar", []): kisi.call(oy.dunyaya(t["konum"]), 9.0, "tarafsız")
			for a in ["geyik", "boss"]:
				if o.has(a): kisi.call(oy.dunyaya(o[a]), 16.0 if a == "boss" else 9.0, a)
			if o.has("nesne"): d(Geometry2D.is_point_in_polygon(oy.dunyaya(o["nesne"]), pol), "nesne alanda")
	for p in [OdaYoneticisi.CIKIS_PATIKA, OdaYoneticisi.CIKIS_GERI] + OdaYoneticisi.DONUS_NOKTALARI.values(): kisi.call(oy.dunyaya(p), 9.0, "geçit")
	d(Geometry2D.is_point_in_polygon(oy.dunyaya(oy.harita["kiyand"]["agac"]), oy.tabanlar[0]) and s.get_node("Dunya/Engeller").get_child(0) == oy.sunak, "kutsal ağaç ortadaki taşın üstünde")
	kisi.call(oy.dunyaya(Kat1Haritasi.LUU_ODASI["nesne"]), 5.0, "tüccar")
	kisi.call(oy.dunyaya(Kat1Haritasi.KERVAN_ODASI["nesne"]), 5.0, "kervan")
	var kr: Camera2D = s.kamera
	var zem: Sprite2D = s.get_node("ArkaPlan/Zemin")
	var b := zem.texture.get_size() * zem.scale
	d(kr.limit_right == int(b.x) and kr.limit_bottom == int(b.y) and is_equal_approx(b.x, 591.0 * oy.olcek), "kamera sınırı = zemin %s, ölçek ortak" % b)
	for p in pol: if not Rect2(Vector2.ZERO, b).has_point(p): d(false, "arena zemin dışında")
	for k in oy.kapilar:
		var g: Sprite2D = k.get_node("Gorsel")
		var r := Rect2(g.global_position - g.get_rect().size * g.scale * 0.5, g.get_rect().size * g.scale)
		d(Rect2(Vector2.ZERO, b).encloses(r) and Geometry2D.is_point_in_polygon(k.get_node("Tetik").global_position, pol), "kapı %d kadraj ve alan içinde" % k.dal)
	print("== HUD çakışması"); 
	s.hud.durum_ayarla(20, 20, 99999, 9999); s.hud.boss_goster(true); s.hud.serit.yazgi_ayarla(6, "Ülker", 1)
	s.hud.gok_karti.goster("Kayan Yıldız Yağmuru", "Yedi Kurt aç, gökte ulumalar var.", Color.WHITE, 3.0)
	s.hud.saray_karti.goster("Saraydan haber", "Muhafız ganimeti çeyiz için saraya taşıyor. Kut kazancı %40 azaldı.", Color.WHITE, 3.0)
	s.hud.mesaj_goster("Oda temizlendi! Sağ kemerdeki kapı açıldı.", 3.0); await bekle(0.2)
	var ks: Array = []
	for c in s.hud.get_children(): if c is Control and c.visible: ks.append(c)
	var ekran: Rect2 = s.get_viewport().get_visible_rect()
	for i in ks.size():
		if not ekran.encloses(ks[i].get_global_rect()): d(false, "%s ekran dışında %s" % [ks[i].name, ks[i].get_global_rect()])
		for j in range(i + 1, ks.size()):
			if ks[i].get_global_rect().intersects(ks[j].get_global_rect()): d(false, "çakışma: %s %s / %s %s" % [ks[i].name, ks[i].get_global_rect(), ks[j].name, ks[j].get_global_rect()])
	print("    %d öğe, ekran %s" % [ks.size(), ekran.size])
	print("== Kapılar")
	d(not oy.kapi_acik_mi(), "savaşta kapılar kapalı")
	kam.global_position = oy.dunyaya(OdaYoneticisi.CIKIS); await bekle(0.2)
	d(oy.sira == 0, "kapalı kapıdan geçilmez")
	kam.global_position = oy.dunyaya(OdaYoneticisi.GIRIS); await bekle(0.1); await bitir()
	d(oy.acik_kapi_sayisi() == 2 and not oy.kapilar[2].visible and not oy.kapilar[3].visible, "ilk oda: iki kemer açık, patika ve geri gizli")
	# gerçek yürüyüş
	kam.global_position = oy.dunyaya(OdaYoneticisi.GIRIS); await bekle(0.1)
	for h in [[Vector2(215, 262), 0], [Vector2(360, 262), 0], [Vector2(400, 236), 0], [Vector2(385, 185), 0], [Vector2(431, 126), 0]]:
		var t := 0.0
		while oy.sira == 0 and kam.global_position.distance_to(oy.dunyaya(h[0])) > 7.0 and t < 6.0:
			var y: Vector2 = kam.global_position.direction_to(oy.dunyaya(h[0]))
			for e in [["ui_left", -y.x], ["ui_right", y.x], ["ui_up", -y.y], ["ui_down", y.y]]:
				if e[1] > 0.05: Input.action_press(e[0], e[1])
				else: Input.action_release(e[0])
			await process_frame; t += root.get_process_delta_time()
	for e in ["ui_left", "ui_right", "ui_up", "ui_down"]: Input.action_release(e)
	await bekle(0.3)
	d(oy.sira == 1, "yürüyerek merdivenden kapıya ulaşıldı (oda %d)" % (oy.sira + 1))
	d(kam.global_position.distance_to(oy.dunyaya(OdaYoneticisi.GIRIS)) < 30 and not oy.kapi_acik_mi(), "girişte, kapılar yeniden kapalı")
	d(oy.konum == "koru", "sağ kemer Koru'ya açıldı")
	await bitir()
	oy.kapilar[1].kilitle()  # iki kapı da kamı görse bile tek geçiş: ikincisini elle dene
	kam.global_position = oy.kapilar[0].get_node("Tetik").global_position
	for i in 2: oy.kapilar[0]._govde_girdi(kam); oy._kapidan_gecildi(oy.kapilar[0])
	await bekle(0.3); d(oy.konum == "sunak" and oy.gecmis.size() == 2, "çift tetik tek geçiş yaptı")
	print("== Geri dönüş")
	oy.secim_tamamlandi(); await bekle(0.1)
	d(oy.kapilar[1].durum == OdaKapisi.Durum.KILITLI and oy.kapilar[3].acik_mi(), "yolu olmayan kemer kilitli, geri kapısı açık")
	kam.global_position = oy.dunyaya(OdaYoneticisi.CIKIS_GERI); await bekle(0.3)
	d(oy.konum == "koru" and oy.temiz and oy.kalan_dusman() == 0, "geri: Koru temiz kaldı")
	d(kam.global_position.distance_to(oy.dunyaya(OdaYoneticisi.CIKIS)) < 90.0 and oy.acik_kapi_sayisi() == 2, "çıktığı kapının önünde, yollar açık")
	await bekle(0.6); d(oy.konum == "koru", "belirdiği yerde kapıya basmıyor")
	kam.global_position = oy.dunyaya(OdaYoneticisi.CIKIS_SOL); await bekle(0.3)
	d(oy.konum == "cukur" and ",".join(oy.gecmis) == "esik,koru", "başka kola sapıldı")
	print("== Yan patika ve keşif")
	oy.oda_baslat("gecit"); await bitir(); d(oy.kapilar[2].visible and oy.kapilar[2].acik_mi(), "Geçit'te patika göründü")
	kam.global_position = oy.dunyaya(OdaYoneticisi.CIKIS_PATIKA); await bekle(0.3)
	d(oy.konum == "kovuk" and oy.oda_tipi() == OdaYoneticisi.Tip.KIYRA, "patika Kayın Kovuğu'na çıktı")
	oy.secim_tamamlandi(); await bekle(0.1); d(oy.acik_kapi_sayisi() == 0 and oy.kapilar[3].acik_mi(), "çıkmaz sapak: yalnız geri")
	var kk: int = v.kut; kam.global_position = oy.dunyaya(Kat1Haritasi.NIS_SOL); await bekle(0.6)
	d(v.kut - kk == oy.kesif_kutu, "nişteki gizli Kut bulundu")
	oy.oda_baslat("kovuk"); await bekle(0.1)
	d(dunya_kut() == 1, "alınan gelmez, alınmayan yerinde durur")
	kk = v.kut; oy._odayi_temizle(); d(v.kut == kk, "bulunmayan gizli Kut hediye edilmez")
	print("== Dere"); oy.oda_baslat("nehir"); await bitir()
	oy.oda_baslat("nehir"); await bekle(0.1); var dere: Dere = s.dunya.get_node("Dere")
	kam.global_position = oy.dunyaya(Vector2(280, 238)); await bekle(0.05); d(is_equal_approx(kam.zemin_carpani, dere.yavaslik), "suda yavaşlar")
	kam.global_position = oy.dunyaya(Vector2(310, 241)); await bekle(0.05); d(kam.zemin_carpani == 1.0, "taş geçitte yavaşlamaz")
	kam.global_position = oy.dunyaya(Vector2(280, 238)); await bekle(0.05); oy.oda_baslat("koz"); await bekle(0.1); d(kam.zemin_carpani == 1.0, "oda değişince hız düzelir")
	for ad in Dere.SEKILLER:
		var im: Image = load("res://assets/kat1/yeni/dere_%s.png" % ad).get_image()
		for p in Dere.SEKILLER[ad]["noktalar"].slice(1, -1): if im.get_pixelv(p * Dere.DOKU_KATI).a < 0.5: d(false, "dere görseli veriyle uyuşmuyor: %s %s" % [ad, p])
	print("== Harita")
	var gor := {}; var kuyruk: Array = [[Kat1Haritasi.BASLANGIC, 1]]; var boylar := {}
	while not kuyruk.is_empty():
		var q: Array = kuyruk.pop_back(); gor[q[0]] = true
		if q[0] == "kiyand": boylar[q[1] - 1] = true
		for k in oy.komsular(q[0]):
			if oy.harita[k]["yer"].x < oy.harita[q[0]]["yer"].x: d(false, "yol geriye gidiyor: %s>%s" % [q[0], k])
			kuyruk.append([k, q[1] + 1])
	d(gor.size() == oy.harita.size() and oy.harita.size() == 22, "%d odanın hepsine ulaşılıyor" % gor.size())
	d(boylar.keys().min() >= 8 and boylar.keys().max() <= 10, "boss'a dek oda sayısı: %s" % [boylar.keys()])
	var yerler := {}; var say_tip := {}
	for id in oy.harita:
		yerler[oy.harita[id]["yer"]] = true; say_tip[OdaYoneticisi.TIP_ADI[oy.harita[id]["tip"]]] = say_tip.get(OdaYoneticisi.TIP_ADI[oy.harita[id]["tip"]], 0) + 1
	d(yerler.size() == oy.harita.size(), "mini haritada üst üste oda yok · dağılım %s" % say_tip)
	oy._haritayi_kur(); oy.oda_baslat("esik")
	d(not oy.oda_bilinir_mi("koru") and oy.oda_bilinir_mi("kiyand"), "komşu gizli, boss belli")
	v.yetenek_ekle("Yıldız Bilgisi"); d(oy.oda_bilinir_mi("koru") and oy.oda_bilinir_mi("taslik") and not oy.oda_bilinir_mi("sunak"), "Yıldız Bilgisi: yalnız komşular")
	oy.oda_baslat("taslik"); d(oy.oda_bilinir_mi("pinar"), "Yıldız Bilgisi patikanın ucunu da gösterir")
	v.esya_ekle("Kürek Kemiği"); d(oy.harita.keys().all(func(x): return oy.oda_bilinir_mi(x)), "Kürek Kemiği: bütün kat")
	v.kazanilan_yetenekler.clear()
	print("== Yunt"); await ac(v.YIL_YUNT)
	d(s.hud.serit.yaris_acik_mi() and s._yunt_toplam == 60.0, "at koşusu görünür, 60 sn")
	oy._odayi_temizle(); oy._savas = false
	s._yunt_kalan = 0.05; s.yunt_hasar_araligi = 1.0; v.can = 20; await bekle(2.4)
	d(v.can == 18, "süre dolunca aralıkla hasar (can %d)" % v.can)
	oy.temiz = true; await bekle(0.1); d(not s.hud.serit.yaris_acik_mi(), "oda bitince gizlendi")
	print("== Luu"); await ac(v.YIL_LUU)
	d(s.hud._akca_yazi.visible, "Akça görünür"); s._on_kam_dusman_oldurdu(null); d(v.akca >= 2, "öldürünce Akça")
	d(int(oy.harita["sunak2"]["tip"]) == OdaYoneticisi.Tip.LUU and oy.harita["sunak2"]["yollar"][0] == "nehir", "Luu Tüccarı haritada")
	oy.oda_baslat("sunak2"); v.akca_ekle(75 - v.akca); await bekle(0.1)
	kam.global_position = oy.dunyaya(Kat1Haritasi.LUU_ODASI["nesne"]) + Vector2(0, 16); await bekle(0.1); kam.etkiles(); await bekle(0.1)
	s.secim_paneli.sec(0); await bekle(0.1)
	d(v.zirh == 2 and v.akca == 35 and s.secim_paneli.acik_mi(), "Ejder Pulu alındı, tezgâh açık (akça %d)" % v.akca)
	s.secim_paneli.sec(3); d(s.secim_paneli.acik_mi() and v.akca == 35, "Akça yetmezse satmaz")
	s.secim_paneli.sec(4); await bekle(0.1); d(not s.secim_paneli.acik_mi() and oy.kapi_acik_mi(), "vedalaşınca kapı açıldı")
	print("== Koy"); await ac(v.YIL_KOY)
	d(int(oy.harita["cukur"]["tip"]) == OdaYoneticisi.Tip.KERVAN and oy.oda_bilinir_mi("cukur"), "Kervan haritada")
	oy.oda_baslat("koru"); await bitir(); kam.global_position = oy.dunyaya(OdaYoneticisi.CIKIS_SOL); await bekle(0.3)
	d(oy.oda_tipi() == OdaYoneticisi.Tip.KERVAN, "Kervan odası")
	kam.global_position = oy.dunyaya(Kat1Haritasi.KERVAN_ODASI["nesne"]) + Vector2(0, 16); await bekle(0.1); kam.etkiles(); await bekle(0.1)
	d(s.secim_paneli.acik_mi(), "teklif açıldı"); s.secim_paneli.sec(0); await bekle(0.1)
	d(v.evli and v.azami_can == v.base_max_hp + 6 and v.zirh == 2 and s._muhafiz != null and v.evlilik_bedeli == 0, "evlenince yalnız iyi taraf")
	var bedeller := []
	for i in ["gecit", "in", "ocak", "nehir"]:
		oy.oda_baslat(i); await bekle(0.05); bedeller.append(v.evlilik_bedeli)
		if i == "in": d(s.hud.saray_karti.visible, "Saraydan haber göründü")
	d(bedeller == [0, 1, 2, 3], "bedeller sırayla %s" % [bedeller])
	oy._odayi_temizle(); v.can = 6; v.can_doldur(&"ocak"); d(v.can == 6 + (v.azami_can - 6) / 2, "iyileşme yarım (%d)" % v.can)
	var k0: int = v.kut; for i in 10: v.kut_ekle(1)
	d(v.kut - k0 == 6, "Kut −%%40 (%d/10)" % (v.kut - k0)); d(is_equal_approx(kam.hiz, 119.0), "kaftan: hız −%15")
	s.obaya_don(); await bekle(0.5); d(v.evli, "yarım yolculukta evlilik sürüyor"); v.yolculugu_unut(); d(not v.evli and v.zirh == 0, "yolculuk bitince evlilik de bitti")
	v.ipek_mendil = true; d(v.darbe_hesapla(4) == 2 and v.darbe_hesapla(4) == 4, "mendil bir darbeyi yarıladı")
	print("== Gök"); v.secilen_takvim_yili = 0; v.yazgi_sozu = "\"x\" → Yıldırım olayı"
	var say := {}; for i in 4000:
		var g: String = GokOlaylari.sec(v).get("ad", "-"); say[g] = say.get(g, 0) + 1
	d(absf(1.0 - say["-"] / 4000.0 - 0.15) < 0.025 and say["Yıldırım"] > say["Dolunay"] * 2, "%%15 ve yazgı ağırlığı %s" % say)
	print("SONUC: %s (%d hata)" % ["GEÇTİ" if hata == 0 else "BAŞARISIZ", hata]); quit(1 if hata else 0)
