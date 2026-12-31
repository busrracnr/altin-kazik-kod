extends SceneTree
## Kat 1'in renkli çalıları: kesilme, can küresi, oda başına bir kez, terazi ve dalga akışı.
## Çalıştırma: godot --headless --fixed-fps 60 --path . -s res://scripts/test/cali_testi.gd
var hata := 0
var v: Node
var s: Node
var oy: OdaYoneticisi
var kam: KamOyuncu


func d(k: bool, m: String) -> void:
	print(("  ✓ " if k else "  ✗ ") + m)
	if not k:
		hata += 1


func bekle(t: float) -> void:
	await create_timer(t).timeout


func kureler() -> Array:
	return get_nodes_in_group("oda_icerigi").filter(func(n): return n is CanKuresi and not n.is_queued_for_deletion())


## Kamı çalının yanına (açık tarafa) koyar.
func yanina(c: Cali, uzaklik := 24.0) -> void:
	kam.global_position = c.global_position + c.global_position.direction_to(Vector2(590, 420)) * uzaklik
	kam.yone_bak(c.global_position - kam.global_position)


func vur() -> void:
	kam._vurus_kalan = 0.0
	kam.vur()
	await bekle(0.2)


func sakin(id: String) -> void:
	oy.oda_baslat(id)
	oy.set_physics_process(false)
	for e in get_nodes_in_group("dusmanlar"):
		e.set_physics_process(false)
		e.global_position = Vector2(590, 540)
	kam._dokunulmaz_kalan = 999.0


func _initialize() -> void:
	await process_frame
	v = root.get_node("OyunVerisi")
	v.yazgi_secildi = false
	for cins in ["Kadın Kam", "Erkek Kam"]:
		v.secili_karakter = cins
		v.can = v.base_max_hp
		change_scene_to_file("res://scenes/kat_1.tscn")
		await bekle(0.5)
		s = current_scene
		oy = s.oda_yoneticisi
		kam = s.kam
		await cins_testi(cins)
	print("SONUC: %s (%d hata)" % ["GEÇTİ" if hata == 0 else "BAŞARISIZ", hata])
	quit(1 if hata else 0)


func cins_testi(cins: String) -> void:
	print("== ", cins)
	sakin("koru")
	await bekle(0.1)
	d(oy.calilar.size() == 4 and s.get_node("Dunya/Calilar").y_sort_enabled, "4 çalı, y-sıralı")
	for c in oy.calilar:
		var bosluk := oy.alan.kesin_bosluk(c.global_position)
		var kapiya := INF
		for k in oy.kapilar:
			kapiya = minf(kapiya, k.global_position.distance_to(c.global_position))
		if bosluk < c.taban_yaricapi or kapiya < 50.0:
			d(false, "%s yeri kötü (boşluk %.0f, kapı %.0f)" % [c.name, bosluk, kapiya])
	d(true, "çalılar yürünen alanda, kapılardan uzak")
	# Gövde: içinden geçilmez, kesilince geçilir.
	var b := oy.calilar[0]
	yanina(b, 40.0)
	var yon := kam.global_position.direction_to(b.global_position)
	await physics_frame
	d(kam.test_move(kam.global_transform, yon * 36.0), "ayaktaki çalı yolu kapatıyor")
	v.can = 10
	v.ak_kara = 100  # Ak uçta iyileşme artar; çalı yine tam 2 verir
	var terazi: int = v.ak_kara
	var kut: int = v.kut
	var dusman := oy.kalan_dusman()
	for i in 4:
		var c := oy.calilar[i]
		yanina(c)
		await physics_frame
		await vur()
		var dustu := kureler().size()
		var kesik: bool = c.kesik and not c._gorsel.visible and c._taban.disabled
		await bekle(0.8)
		d(kesik and dustu == 1 and kureler().is_empty() and v.can == 12 + 2 * i, "%s kesildi, 1 küre, can %d" % [c.name, v.can])
	d(s.hud._can_yazi.text == "18 / %d" % v.azami_can and int(s.hud._can_cubugu.value) == 18, "HUD 18 gösteriyor")
	d(v.ak_kara == terazi and v.kut == kut and oy.kalan_dusman() == dusman, "terazi, Kut ve düşman sayısı değişmedi")
	d(oy.alan.engeller.size() == get_nodes_in_group("agaclar").size(), "düşmanlar kesilen çalıyı dolanmıyor")
	kam.global_position = b.global_position + yon * -40.0
	await physics_frame
	d(not kam.test_move(kam.global_transform, yon * 36.0), "kesilen çalının yerinden geçiliyor")
	yanina(b)
	await vur()
	await bekle(0.6)
	d(v.can == 18, "kesik çalı yeniden can vermiyor")
	sakin("cukur")
	d(oy.calilar.all(func(c): return not c.kesik), "yeni odada çalılar yeniden var")
	sakin("koru")
	d(oy.calilar.all(func(c): return c.kesik), "geri dönülen odada kesik kaldılar")

	print("  -- azami can ve yanma")
	sakin("cukur")
	v.can = v.azami_can
	yanina(b)
	await physics_frame
	await vur()
	await bekle(0.8)
	d(kureler().size() == 1 and v.can == v.azami_can, "can doluyken küre yerde bekliyor")
	v.can_azalt(1)
	await bekle(0.6)
	d(kureler().is_empty() and v.can == v.azami_can, "can eksilince alındı, azami aşılmadı")
	var esik := floori(v.azami_can * kam.yanma_esigi)
	v.can_azalt(v.can - esik)
	d(kam.yaniyor_mu(), "%d canda yanıyor" % esik)
	yanina(oy.calilar[1])
	await physics_frame
	await vur()
	await bekle(0.8)
	d(v.can == esik + 2 and not kam.yaniyor_mu(), "küreyle %d can: ateş söndü" % v.can)
	yanina(oy.calilar[2])
	v.can = v.azami_can
	await physics_frame
	await vur()
	sakin("koru")
	await bekle(0.1)
	sakin("cukur")
	d(kureler().is_empty() and not oy.calilar[2].kesik and oy.calilar[1].kesik, "alınmayan küre silindi, o çalı yeniden bitti")

	print("  -- dalga ve boss")
	oy._haritayi_kur()
	oy.set_physics_process(true)
	oy.oda_baslat("esik")
	var t := 0.0
	while not oy.temiz and t < 40.0:
		for e in get_nodes_in_group("dusmanlar"):
			e.hasar_al(99999, e.global_position)
		await bekle(0.25)
		t += 0.25
	d(oy.temiz and oy.kapi_acik_mi(), "çalılar dururken oda bitti, kapılar açıldı")
	sakin("kiyand")
	yanina(oy.calilar[3])
	v.can = 9
	await physics_frame
	await vur()
	await bekle(0.8)
	d(v.can == 11 and not oy.kiyand.olu and oy.savas_suruyor_mu(), "boss odasında da 2 can, savaş sürüyor")

	print("  -- ölüm")
	sakin("in")
	yanina(oy.calilar[0])
	await physics_frame
	await vur()
	await bekle(0.8)
	v.kut = 0
	kam._dokunulmaz_kalan = 0.0
	kam.hasar_al(9999)
	for i in 900:
		await process_frame
		if current_scene != null and current_scene != s:
			break
	current_scene._kat1_sahnesine_gec()
	await bekle(0.5)
	while GecisEfekti.suruyor(self):
		await process_frame
	oy = current_scene.oda_yoneticisi
	d(oy.konum == "in" and v.can == 11 and oy.calilar.all(func(c): return not c.kesik), "ölünce oda sıfırlandı: giriş canı 11, çalılar yeniden var")
	v.pending_room_revive = {}
