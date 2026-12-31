extends SceneTree
## Düşman hasarı: seviye ölçeği, kesirli birikim, çifte hasar koruması, kritik can eşiği.
## Çalıştırma: godot --headless --path . -s res://scripts/test/hasar_dengesi_testi.gd
const TURLER := ["kormos", "kara_tilki", "kizil_albis", "sari_albis", "kara_albis", "kiyand"]
## Denge değişikliğinden önceki en güçlü vuruşlar.
const ESKI := {"kormos": 1.0, "kara_tilki": 2.0, "kizil_albis": 1.0, "sari_albis": 2.0, "kara_albis": 4.0, "kiyand": 4.0}
var hata := 0


func d(k: bool, m: String) -> void:
	print(("  ✓ " if k else "  ✗ ") + m)
	if not k:
		hata += 1


func bekle(t: float) -> void:
	await create_timer(t).timeout


func en_guclu(e: EnemyBase) -> float:
	var t := e.base_damage
	for ad in ["sikma_hasari", "keci_hasari", "agir_darbe_hasari", "hucum_hasari"]:
		if ad in e:
			t = maxf(t, e.get(ad))
	return t


func _initialize() -> void:
	await process_frame
	var v = root.get_node("OyunVerisi")
	print("== Seviye tablosu (en güçlü vuruş)")
	for tur in TURLER:
		var e := OdaYoneticisi.dusman_olustur(tur) if tur != "kiyand" else Kiyand.new()
		var deger: Array[float] = []
		for s in [1.0, 1.5, 3.0, 5.0, 7.0, 10.0, 40.0]:
			e.seviye = s
			deger.append(snappedf(e.hasar_hesapla(en_guclu(e)), 0.01))
		var artan := true
		for i in range(1, deger.size()):
			artan = artan and deger[i] >= deger[i - 1]
		d(artan and deger[0] <= ESKI[tur] * 0.5 and deger[4] < ESKI[tur] and deger[4] > deger[0], "%s: önce %.0f → sv 1/1.5/3/5/7/10/40 %s" % [tur, ESKI[tur], deger])
		e.seviye = 1.0
		d(e.hasar_hesapla(0.01) == e.min_damage and e.hasar_hesapla(0.0) == 0.0, "%s: alt sınır" % tur)
		e.free()

	print("== Odada seviye")
	change_scene_to_file("res://scenes/kat_1.tscn")
	await bekle(0.8)
	var s = current_scene
	if s.yazgi_karti.acik_mi():
		s.yazgi_karti.kapat()
	var oy: OdaYoneticisi = s.oda_yoneticisi
	var kam: KamOyuncu = s.kam
	var ilk := get_nodes_in_group("dusmanlar")
	d(ilk.size() > 0 and ilk.all(func(x): return is_equal_approx(x.seviye, 1.0)), "1. oda 1. dalga: seviye 1")
	oy.dalga = 1
	d(is_equal_approx(oy.dusman_seviyesi(), 1.5), "2. dalga: 1.5")
	oy.dalga = 0
	oy.oda_baslat("kiyand")
	await bekle(0.2)
	d(oy.kiyand != null and is_equal_approx(oy.kiyand.seviye, 10.0), "Kıyand: seviye 10")

	print("== Kam: kesir ve dokunulmazlık")
	oy.set_physics_process(false)
	oy._savas = false
	oy._odayi_temizle()
	await bekle(0.1)
	v.zirh = 0
	v.ipek_mendil = false
	v.can = v.azami_can
	kam._dokunulmaz_kalan = 0.0
	kam._hasar_kesri = 0.0
	var canlar: Array[int] = []
	for i in 5:
		kam._dokunulmaz_kalan = 0.0
		kam.kesirli_hasar_al(0.4, kam.global_position)
		canlar.append(v.azami_can - v.can)
	d(canlar == [0, 0, 1, 1, 2], "0.4 × 5 vuruş = 2 can %s" % [canlar])
	kam._dokunulmaz_kalan = 0.0
	v.can = v.azami_can
	for i in 6:
		kam.kesirli_hasar_al(3.0)
		kam.hasar_al(3)
	d(v.can == v.azami_can - 3, "aynı anda 12 vuruş: yalnız biri işledi")
	await bekle(kam.dokunulmazlik_suresi * 0.6)
	kam.kesirli_hasar_al(3.0)
	d(v.can == v.azami_can - 3, "süre dolmadan işlemez")
	await bekle(kam.dokunulmazlik_suresi * 0.6)
	kam.kesirli_hasar_al(3.0)
	d(v.can == v.azami_can - 6, "süre dolunca işler")
	kam._dokunulmaz_kalan = 0.0
	kam._hasar_kesri = 0.0
	v.can = 10
	v.zirh = 2
	kam.kesirli_hasar_al(3.0)
	d(v.can == 9, "zırh 2: 3 hasar → 1")
	v.zirh = 0

	print("== Kritik can (burning)")
	kam._dokunulmaz_kalan = 0.0
	var esik := floori(v.azami_can * kam.yanma_esigi)
	v.can = esik + 1
	kam.hasar_al(1)
	d(v.can == esik and kam.yaniyor_mu() and kam._dokunulmaz_kalan > kam.dokunulmazlik_suresi, "eşiğe düşünce ateş + uzun dokunulmazlık (%.1f sn)" % kam._dokunulmaz_kalan)
	await bekle(1.0)
	d(v.can == esik and not kam.olu, "ateş can yakmaz")
	kam._dokunulmaz_kalan = 0.0
	kam.hasar_al(1)
	d(is_equal_approx(kam._dokunulmaz_kalan, kam.dokunulmazlik_suresi), "zaten kritikse süre normal")
	# Kat 1'in en ağır vuruşu bile eşiğin üstündeki kamı tek seferde öldüremez.
	d(3.0 < v.azami_can * kam.yanma_esigi, "en ağır vuruş (3) < kritik eşik (%.0f)" % (v.azami_can * kam.yanma_esigi))

	print("== 1. odada 20 sn hareketsiz")
	v.can = v.azami_can
	kam._hasar_kesri = 0.0
	oy.set_physics_process(true)
	oy._haritayi_kur()
	oy.oda_baslat("esik")
	Engine.time_scale = 4.0
	await bekle(20.0)
	Engine.time_scale = 1.0
	d(not kam.olu and v.can > 0, "vurmadan duran kam 20 sn sonra hayatta (can %d/%d)" % [v.can, v.azami_can])
	print("SONUC: %s (%d hata)" % ["GEÇTİ" if hata == 0 else "BAŞARISIZ", hata])
	quit(1 if hata else 0)
