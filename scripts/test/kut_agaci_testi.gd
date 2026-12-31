extends SceneTree
## Uluğ Kayın'daki Gök Haritası, kalıcı Kut, dövüşü değiştiren eşyalar ve karışan harita.
## godot --headless --fixed-fps 60 --path . -s res://scripts/test/kut_agaci_testi.gd

const KALICI := "user://kalici_test.save"
var hata := 0
var kam: KamOyuncu
var s: Node
var v: Node


func d(kosul: bool, ad: String) -> void:
	print("  ", "✓ " if kosul else "✗ ", ad)
	hata += int(not kosul)


func bekle(t: float) -> void:
	await create_timer(t).timeout


func dusman(yer: Vector2, can := 500) -> EnemyBase:
	var e: EnemyBase = s.oda_yoneticisi._dusman_dogur("kormos", kam.global_position + yer)
	e.set_physics_process(false)
	e.global_position = kam.global_position + yer
	e.azami_can = 100
	e.can = can
	e.set_meta("yer", yer)
	return e


func temizle() -> void:
	for e in get_nodes_in_group("dusmanlar"):
		e.remove_from_group("dusmanlar")
		e.queue_free()
	await bekle(0.05)


func vur(kombo := 1) -> void:
	# Kam vururken öne süzülür: düşmanlar her vuruşta yerine konur.
	for e in get_nodes_in_group("dusmanlar"):
		e.global_position = kam.global_position + e.get_meta("yer")
		e._dokunulmaz_kalan = 0.0
	kam.bak(false)
	kam._vurus_kalan = 0.0
	kam._kombo = kombo - 1
	kam._kombo_kalan = 1.0
	kam.vur()
	await bekle(0.3)


func _initialize() -> void:
	await process_frame
	v = root.get_node("OyunVerisi")
	seed(3)
	_agac_kurallari()
	_harita()
	_odul_havuzu()
	await _ekran()
	await _kayitli_harita()
	await _dovus()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(KALICI))
	print("SONUC: ", "TAMAM" if hata == 0 else "%d HATA" % hata)
	quit(hata)


func _agac_kurallari() -> void:
	print("== Kut ağacı")
	d(GokHaritasi.YILDIZLAR.size() == 15, "12 yıldız, 3 takımyıldız")
	d(GokHaritasi.YILDIZLAR.keys().all(func(id): return ResourceLoader.exists("res://assets/yildizlar/%s.png" % id) and GokHaritasiEkrani.YERLER.has(id)), "hepsinin simgesi ve yeri var")
	v.kut = 0
	d(not GokHaritasi.yak(v, "gunes_sicakligi"), "Kut yoksa yanmaz")
	v.kut = 1000
	d(not GokHaritasi.yak(v, "altin_cadir") and v.kut == 1000, "sıra atlanmaz")
	v.kalici_yolu = KALICI
	d(GokHaritasi.yak(v, "gunes_sicakligi") and v.kut == 950, "ilk yıldız 50 Kut")
	d(not GokHaritasi.yak(v, "gunes_sicakligi") and v.kut == 950, "yanan yıldız yeniden alınmaz")
	GokHaritasi.yak(v, "altin_cadir")
	d(GokHaritasi.engel(v, "merkut") != "", "Merküt iki kolu da ister")
	GokHaritasi.yak(v, "ay_isigi")
	GokHaritasi.yak(v, "dolunay")
	d(GokHaritasi.yak(v, "merkut"), "iki kolun ilk ikisiyle Merküt yanar")
	var kalan: int = v.kut
	v.kut = 0
	v.yildizlar.clear()
	v.kalici_yukle()
	d(v.kut == kalan and v.yildizlar.size() == 5, "oyun kapanıp açılınca duruyor")
	v.run_baslat()
	d(v.kut == kalan and v.yildizlar.size() == 5, "yeni yolculuk silmiyor")
	v.pending_room_revive = {"durum": {&"kut": 999}}
	v.kut_harca(10)
	d(v.pending_room_revive["durum"][&"kut"] == v.kut, "harcanan Kut kaldığı odaya dönünce geri gelmiyor")
	v.pending_room_revive = {}
	v.kalici_yolu = ""
	v.yildizlar.clear()


func _harita() -> void:
	print("== Karışan harita")
	d(Kat1Haritasi.kur(false, false, 0) == Kat1Haritasi.kur(false, false), "tohum 0: olağan harita")
	d(Kat1Haritasi.kur(false, false, 5) == Kat1Haritasi.kur(false, false, 5), "aynı tohum aynı harita")
	var asil := Kat1Haritasi.kur(false, false)
	var farkli := {}
	var saglam := true
	var esyali := 0
	for t in range(1, 41):
		var h := Kat1Haritasi.kur(t % 2 == 0, t % 3 == 0, t)
		farkli[str(h["koru"].get("tip")) + str(h["koru"].get("dalgalar")) + str(h["taslik"].get("dalgalar")) + str(h["gecit"].get("dalgalar"))] = true
		for id in asil:
			saglam = saglam and h[id]["yer"] == asil[id]["yer"] and h[id]["yollar"] == asil[id]["yollar"]
			for dalga in h[id].get("dalgalar", []):
				saglam = saglam and not dalga.is_empty()
			esyali += int(h[id].get("esya", false))
	d(saglam, "yollar ve yerler değişmiyor, boş dalga yok")
	d(farkli.size() > 10, "ilk odalar her yolculukta başka (%d dizilim)" % farkli.size())
	d(esyali >= 80 and esyali <= 320, "her haritada birkaç eşyalı savaş odası (ort. %.1f)" % (esyali / 40.0))
	var ust := true
	for kat in UstKatHaritasi.GRUPLAR:
		for t in range(1, 21):
			var h: Dictionary = UstKatHaritasi.KATLAR[kat]["odalar"].duplicate(true)
			var once := h.duplicate(true)
			HaritaKaristir.karistir(h, t, UstKatHaritasi.GRUPLAR[kat])
			for id in once:
				ust = ust and h.has(id) and h[id]["yer"] == once[id]["yer"] and h[id]["yollar"] == once[id]["yollar"]
				if once[id].has("atlar"):
					ust = ust and h[id].has("atlar")
	d(ust, "üst katlar da karışıyor, atlı odalar yerinde")


func _odul_havuzu() -> void:
	print("== Ödüller")
	v.run_baslat()
	v.harita_karisik = true
	var tamam := true
	var alinan := {}
	for i in 60:
		var e := OdulTablosu.secenekler(OdaYoneticisi.Tip.ELIT, v)
		tamam = tamam and e.size() == 3
		for o in e:
			alinan[o["metin"]] = true
			tamam = tamam and EsyaBilgisi.LISTE.has(o["metin"]) or str(o["kimlik"]).begins_with("dilek")
		var sn := OdulTablosu.secenekler(OdaYoneticisi.Tip.SUNAK, v)
		tamam = tamam and sn.size() == 3 and sn.filter(func(o): return int(o["terazi"]) < 0).size() == 1
		for o in sn:
			tamam = tamam and not "Ak" in str(o["aciklama"]).split(" ") and not "Kara" in str(o["aciklama"])
	d(tamam, "elit 3 seçenek, sunakta 2 Ak 1 Kara (söylenmeden)")
	d(alinan.size() >= 15, "ödüller değişiyor (%d çeşit)" % alinan.size())
	for ad in SavasEtkileri.LISTE:
		d(EsyaBilgisi.LISTE.has(ad) and ResourceLoader.exists("res://assets/esyalar/%s.png" % EsyaBilgisi.LISTE[ad][0]) and EsyaBilgisi.LISTE[ad][1] == SavasEtkileri.LISTE[ad], ad + ": simge ve açıklama")
		v.esya_ekle(ad)
	d(OdulTablosu.dovus_esyalari(v, 2).is_empty() and OdulTablosu.secenekler(OdaYoneticisi.Tip.ELIT, v).size() >= 1, "hepsi alınınca boş kalmıyor")
	var kayitli := {}
	for o in OdulTablosu.secenekler(OdaYoneticisi.Tip.SUNAK, v) + OdulTablosu.secenekler(OdaYoneticisi.Tip.SAVAS, v):
		kayitli[o["kimlik"]] = OdulTablosu.uygula(o, v)
	d(kayitli.size() >= 4, "seçilen ödüller uygulanıyor")
	v.run_baslat()
	v.harita_karisik = false


func _ekran() -> void:
	print("== Gök Haritası ekranı")
	v.kut = 60
	change_scene_to_file("res://scenes/kutsal_agac_ikinci_kisim.tscn")
	await bekle(0.6)
	var g: GokHaritasiEkrani = current_scene.gok_haritasi
	d(not g.visible and current_scene._harita_yazi.text.contains("(3)"), "düğmede yakılabilecek yıldız sayısı")
	current_scene.find_child("BtnGokHaritasi", true, false).pressed.emit()
	d(g.visible and current_scene.kam.girdi_kilitli(), "açılınca kam durur")
	g.sec("dolunay")
	d(g._yak.disabled and g._bedel.text != "", "yolu kapalı yıldız yakılamaz, nedeni yazar")
	g.sec("yildiz_bilgisi")
	g._yak.pressed.emit()
	d(v.yildizlar.has("yildiz_bilgisi") and v.kut == 10 and g._yak.disabled, "Yak: yıldız yandı, 10 Kut kaldı")
	var ekran := root.get_visible_rect().size
	d(g._dugumler.values().all(func(b): return b.position.x >= 0 and b.global_position.y >= 0 and b.global_position.y + b.size.y <= ekran.y and b.global_position.x + b.size.x < ekran.x - GokHaritasiEkrani.KART_ENI), "yıldızlar ekrana sığıyor")
	g.kapat()
	d(not current_scene.kam.girdi_kilitli(), "kapanınca kam yürür")
	v.yildizlar.clear()


func _kayitli_harita() -> void:
	print("== Karışık haritanın kaydı")
	for sahne in ["res://scenes/kat_1.tscn", "res://scenes/ust_kat.tscn"]:
		v.run_baslat()
		v.harita_karisik = true
		change_scene_to_file(sahne)
		await bekle(0.6)
		var oy: OdaYoneticisi = current_scene.oda_yoneticisi
		var harita := oy.harita.duplicate(true)
		var tohum := oy.tohum
		d(tohum > 0, "yeni katta tohum seçildi")
		current_scene.obaya_don()
		await bekle(2.5)
		d(not v.pending_room_revive.is_empty(), "oda bekliyor")
		change_scene_to_file(v.devam_sahnesi())
		await bekle(0.8)
		oy = current_scene.oda_yoneticisi
		d(oy.tohum == tohum and oy.harita == harita, "dönünce harita aynı")
	v.harita_karisik = false


func _dovus() -> void:
	v.run_baslat()
	change_scene_to_file("res://scenes/kat_1.tscn")
	await bekle(0.6)
	s = current_scene
	if s.yazgi_karti.acik_mi():
		s.yazgi_karti.kapat()
	kam = s.kam
	s.oda_yoneticisi.set_physics_process(false)
	await temizle()
	print("== Dövüşü değiştiren eşyalar")
	var yanda := dusman(Vector2(-24, 0))
	await vur(3)
	d(yanda.can == 500, "eşyasız bitiriş arkaya değmez")
	v.esya_ekle("Kasırga Püskülü")
	await vur(3)
	d(yanda.can < 500, "Kasırga Püskülü: bitiriş arkaya da değer")
	await temizle()
	v.esyalar.clear()
	var uzak := dusman(Vector2(kam._kargi_erimi() + 10.0, 0))
	await vur()
	var degmedi := uzak.can == 500
	v.esya_ekle("Uzun Sap")
	await vur()
	d(degmedi and uzak.can < 500, "Uzun Sap: uzaktaki de vurulur")
	await temizle()
	v.esyalar.clear()
	v.esya_ekle("Yıldırım Taşı")
	var on := dusman(Vector2(24, 0))
	await vur(1)
	var tek: int = 500 - on.can
	on.can = 500
	await vur(3)
	await bekle(0.6)
	d(500 - on.can > tek * 2, "Yıldırım Taşı: bitirişte yıldırım (%d → %d)" % [tek, 500 - on.can])
	v.esyalar.clear()
	on.can = 500
	v.esya_ekle("Yankı Çanı")
	kam.etkiler._isabet = 4
	on._dokunulmaz_kalan = 0.0
	await vur(1)
	await bekle(0.4)
	d(500 - on.can >= tek * 2, "Yankı Çanı: 5. isabet yinelenir")
	v.esyalar.clear()
	var duz: int = kam.hasar_hesapla(on)
	kam.vurus_hasari = 20
	duz = kam.hasar_hesapla(on)
	v.esya_ekle("Kızıl Kuşak")
	v.can = 2
	d(kam.hasar_hesapla(on) == roundi(duz * 1.5), "Kızıl Kuşak: az canla %50 fazla")
	v.can = v.azami_can
	v.esya_ekle("Buz Saçağı")
	on.sersemlet(1.0)
	d(kam.hasar_hesapla(on) == roundi(duz * 1.5), "Buz Saçağı: sersemlemişe %50 fazla")
	await temizle()
	v.esyalar.clear()
	var e1 := dusman(Vector2(24, 0), 1)
	var e2 := dusman(Vector2(50, 10))
	v.esya_ekle("Od Yılanı")
	v.esya_ekle("Ongun Boynuzu")
	e1.temas_hasari = 0
	e1.set_physics_process(true)
	e1.yak(3, 1)
	await bekle(2.5)
	d(not is_instance_valid(e1) or e1.olu, "yanan düşman öldü")
	d(e2.can < 500, "Od Yılanı ve Ongun Boynuzu komşuya geçti")
	await temizle()
	v.esyalar.clear()
	v.esya_ekle("Yel Nalı")
	kam._atilma_bekleme = 0.0
	var ilk := kam.atil()
	var hemen := kam.atil()
	await bekle(0.35)
	var ikinci := kam.atil()
	await bekle(0.35)
	d(ilk and not hemen and ikinci and not kam.atil(), "Yel Nalı: iki atılma, üçüncüsü bekler")
	await bekle(1.0)
	v.esyalar.clear()
	v.esya_ekle("Köz Kesesi")
	v.esya_ekle("Davul Tokmağı")
	kam.bak(false)
	var yol := dusman(Vector2(20, 0))
	var yol2 := dusman(Vector2(-20, 0))
	kam._atilma_bekleme = 0.0
	kam.atil()
	await bekle(0.5)
	d(yol.sersem_mi() or yol2.sersem_mi(), "Davul Tokmağı: içinden geçilen sersemler")
	d(s.oda_yoneticisi.dunya.get_children().any(func(n): return n is AtesIzi), "Köz Kesesi: ateş izi kaldı")
	await temizle()
	v.esyalar.clear()
	v.esya_ekle("Küzgü Ayna")
	var yakin := dusman(Vector2(30, 0))
	kam._dokunulmaz_kalan = 0.0
	kam._kacinma_kalan = 0.0
	v.can = v.azami_can
	kam.hasar_al(1, yakin.global_position)
	d(yakin.can == 497, "Küzgü Ayna: vuran 3 hasar yer")
	await temizle()
	v.esyalar.clear()
	print("== Yıldızlar")
	v.yildizlar.assign(["gunes_sicakligi", "altin_cadir", "sahin_pencesi", "gunes_bayrak"])
	kam.kaygan_ivme = 0.0
	kam.etkiler.savas_basladi(s.oda_yoneticisi)
	await bekle(1.8)
	d(kam.etkiler.bayrak_yaninda_mi(), "Güneş Bayrak dikildi")
	d(kam.etkiler.kalkan, "Altın Çadır: durunca kalkan")
	kam._dokunulmaz_kalan = 0.0
	var c: int = v.can
	kam.hasar_al(3)
	d(v.can == c and not kam.etkiler.kalkan, "kalkan darbeyi karşıladı")
	v.yildizlar.assign(["ay_golgesi", "ay_koca"])
	kam.etkiler.savas_basladi(s.oda_yoneticisi)
	kam._dokunulmaz_kalan = 0.0
	kam.hasar_al(1)
	d(kam._dokunulmaz_kalan > 1.5, "Ay Gölgesi: ilk darbeden sonra 2 sn")
	await bekle(2.2)
	d(kam.modulate.is_equal_approx(Color.WHITE), "gölge geçti")
	kam._dokunulmaz_kalan = 0.0
	kam.hasar_al(999)
	d(not kam.olu and v.can >= v.azami_can / 2 and v.ay_koca_kullanildi, "Ay-Koca kaldırdı (%d/%d)" % [v.can, v.azami_can])
	kam._dokunulmaz_kalan = 0.0
	kam.hasar_al(999)
	d(kam.olu, "ikincisinde düşer")
	v.yildizlar.clear()
	v.run_baslat()
