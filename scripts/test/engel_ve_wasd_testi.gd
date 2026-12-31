extends SceneTree
## Engellerin içinden geçilmemesi, y-sıralama, WASD, girdi kilidi ve koşu tozu.
## Tuşlar gerçek klavye olayı olarak gönderilir (physical_keycode).
## Çalıştırma: godot --headless --fixed-fps 60 --path . -s res://scripts/test/engel_ve_wasd_testi.gd -- [kat1|oba|agac]
## Parça verilmezse hepsi sırayla koşar.
const YONLER := {KEY_W: Vector2.UP, KEY_A: Vector2.LEFT, KEY_S: Vector2.DOWN, KEY_D: Vector2.RIGHT}
var hata := 0
var v: Node


func d(k: bool, m: String) -> void:
	print(("  ✓ " if k else "  ✗ ") + m)
	if not k:
		hata += 1


func tus(kod: Key, basili: bool) -> void:
	var e := InputEventKey.new()
	e.physical_keycode = kod
	e.keycode = kod
	e.pressed = basili
	Input.parse_input_event(e)


func birak() -> void:
	for k in YONLER:
		tus(k, false)
	tus(KEY_RIGHT, false)


func kare(n: int) -> void:
	for i in n:
		await physics_frame


func ac(yol: String, cinsiyet: String) -> Node:
	birak()
	v.yazgi_secildi = false
	v.secili_karakter = cinsiyet
	change_scene_to_file(yol)
	await create_timer(0.8).timeout
	return get_first_node_in_group("oyuncu")


## Gövdenin (bosluk işlevine göre) serbestçe durabildiği, başlangıca bağlı hücreler.
func yayil(basla: Vector2, bosluk: Callable, pay: float) -> Dictionary:
	var h := 4.0
	var gor := {}
	var kuyruk: Array[Vector2i] = [Vector2i((basla / h).round())]
	while not kuyruk.is_empty():
		var q: Vector2i = kuyruk.pop_back()
		if gor.has(q) or bosluk.call(Vector2(q) * h) < pay:
			continue
		gor[q] = true
		for y in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			kuyruk.append(q + y)
	return gor


func ulasildi(gor: Dictionary, p: Vector2, yakin: float) -> bool:
	var r := int(yakin / 4.0) + 1
	var m := Vector2i((p / 4.0).round())
	for x in range(-r, r + 1):
		for y in range(-r, r + 1):
			if gor.has(m + Vector2i(x, y)) and (Vector2(m + Vector2i(x, y)) * 4.0).distance_to(p) <= yakin:
				return true
	return false


## Her engele dört yandan, basılı tuşla yürür. Dönüş: tabanın içine girilen kare sayısı.
func engellere_yuru(kam: KamOyuncu, tabanlar: Dictionary, bosluk: Callable, yaricap: float, ayak: Vector2) -> void:
	for ad in tabanlar:
		var t: PackedVector2Array = tabanlar[ad]
		var kutu := Rect2(t[0], Vector2.ZERO)
		for p in t:
			kutu = kutu.expand(p)
		var ic := 0
		var durdu := 0
		var denendi := 0
		for k in YONLER:
			var yon: Vector2 = YONLER[k]
			var bas := kutu.get_center() - yon * (absf(yon.dot(kutu.size)) * 0.5 + yaricap + 14.0)
			if bosluk.call(bas) < yaricap:
				continue
			denendi += 1
			kam.global_position = bas - ayak
			await kare(2)
			tus(k, true)
			for i in 45:
				v.set_hp(v.azami_can)
				await physics_frame
				if -ArenaAlani._kenara(kam.global_position + ayak, t) < yaricap - 1.0:
					ic += 1
			tus(k, false)
			await kare(2)
			if (kam.global_position + ayak - bas).dot(yon) < absf(yon.dot(kutu.size)) + 2.0 * yaricap:
				durdu += 1
		d(ic == 0 and denendi > 0, "%s: %d yandan yüründü, içine girilmedi (%d'inde durdu, kalanında yanından kaydı)" % [ad, denendi, durdu])


func _initialize() -> void:
	var parca := OS.get_cmdline_user_args()
	await process_frame
	v = root.get_node("OyunVerisi")
	if parca.is_empty() or "kat1" in parca:
		await kat1()
	if parca.is_empty() or "oba" in parca:
		await oba()
	if parca.is_empty() or "agac" in parca:
		await agac()
	birak()
	print("SONUC: %s (%d hata)" % ["GEÇTİ" if hata == 0 else "BAŞARISIZ", hata])
	quit(1 if hata else 0)


func kat1() -> void:
	print("== Tuş tanımları")
	var sahip := {}
	for a in [["move_left", KEY_A], ["move_right", KEY_D], ["move_up", KEY_W], ["move_down", KEY_S]]:
		var var_mi := InputMap.has_action(a[0]) and InputMap.action_get_events(a[0]).any(func(e): return e is InputEventKey and e.physical_keycode == a[1])
		d(var_mi, "%s tanımlı" % a[0])
	for a in InputMap.get_actions():
		for e in InputMap.action_get_events(a):
			if e is InputEventKey and e.get_modifiers_mask() == 0 and e.physical_keycode in YONLER.keys():
				sahip[e.physical_keycode] = sahip.get(e.physical_keycode, []) + [a]
	d(sahip.values().all(func(x): return x.size() == 1), "W A S D başka eylemle çakışmıyor")

	for cins in ["Kadın Kam", "Erkek Kam"]:
		print("== Kat 1 · ", cins)
		var kam: KamOyuncu = await ac("res://scenes/kat_1.tscn", cins)
		var s := current_scene
		var oy: OdaYoneticisi = s.oda_yoneticisi
		oy._savas = false
		oy._odayi_temizle()
		await kare(2)
		await wasd_dene(kam, oy.dunyaya(Vector2(240, 253)))
		if cins == "Erkek Kam":
			break
		var tabanlar := {}
		for e in s.get_node("Dunya/Engeller").get_children():
			var t: CollisionPolygon2D = e.get_node("Taban")
			tabanlar[str(e.name)] = t.global_transform * t.polygon
		# Dışarıda kalan tabanların bir kısmı sınırdadır; yanlarından biri açık olmalı.
		var ic_tabanlar := {}
		for ad in tabanlar:
			if ad not in ["OnSutun", "SagDikili"]:
				ic_tabanlar[ad] = tabanlar[ad]
		await engellere_yuru(kam, ic_tabanlar, oy.alan.kesin_bosluk, 8.0, Vector2.ZERO)
		print("== Ulaşılabilirlik (Kat 1)")
		var gor := yayil(oy.dunyaya(OdaYoneticisi.GIRIS), oy.alan.kesin_bosluk, 8.5)
		var noktalar := {"sağ kapı": OdaYoneticisi.CIKIS, "sol kapı": OdaYoneticisi.CIKIS_SOL, "patika": OdaYoneticisi.CIKIS_PATIKA, "geri": OdaYoneticisi.CIKIS_GERI, "niş sol": Kat1Haritasi.NIS_SOL, "niş ön": Kat1Haritasi.NIS_ON}
		for ad in OdaYoneticisi.DOGUM_DUZENLERI:
			for i in OdaYoneticisi.DOGUM_DUZENLERI[ad].size():
				noktalar["%s %d" % [ad, i]] = OdaYoneticisi.DOGUM_DUZENLERI[ad][i]
		for id in oy.harita:
			if oy.harita[id].has("nesne"):
				noktalar[id + " nesne"] = oy.harita[id]["nesne"]
		var eksik := noktalar.keys().filter(func(n): return not ulasildi(gor, oy.dunyaya(noktalar[n]), 26.0 if "nesne" in n else 8.0))
		d(eksik.is_empty(), "%d noktanın hepsine yürünür %s" % [noktalar.size(), eksik])
		print("== Y-sıralama ve saydamlık")
		var on: OnEngel = s.get_node("Dunya/Engeller/SolSutun/On")
		kam.global_position = oy.dunyaya(Vector2(142, 200))
		await kare(20)
		d(on.modulate.a < 0.7 and kam.global_position.y < on.global_position.y, "sütunun arkasında: sütun önde ve saydam")
		kam.global_position = oy.dunyaya(Vector2(142, 230))
		await kare(20)
		d(on.modulate.a == 1.0 and kam.global_position.y > on.global_position.y, "önünde: kam üstte, sütun opak")
		d(s.get_node("Dunya").y_sort_enabled and s.get_node("Dunya/Engeller").y_sort_enabled, "Dunya ve Engeller y-sıralı")
		await kilit_dene(kam, s, oy)
		print("== Düşman tozu")
		var tilki := OdaYoneticisi.dusman_olustur("kara_tilki")
		tilki.position = oy.dunyaya(Vector2(240, 253))
		oy._ekle(tilki)
		tilki.set_process(false)
		var tt: KosuTozu = tilki.get_node("KosuTozu")
		tt.set_physics_process(false)
		tilki.velocity = Vector2(tilki.hiz, 0)
		tt._physics_process(0.016)
		var normal := tt.toz_cikiyor_mu() and not tt.yogun_mu()
		tilki.velocity = Vector2(tilki.hiz * 2.6, 0)
		tt._physics_process(0.016)
		d(normal and tt.yogun_mu(), "tilki koşarken hafif, atılırken yoğun toz")
		print("== Boss odası")
		oy.oda_baslat("kiyand")
		await kare(2)
		d(not s.get_node("Dunya/Engeller/Sunak/On").visible and oy.sunak in oy.kiyand.get_collision_exceptions(), "Kutsal Ağaç sunağın üstünde, Kıyand taşa takılmaz")
		oy.oda_baslat("esik")
		await kare(2)
		d(s.get_node("Dunya/Engeller/Sunak/On").visible, "başka odada sunak geri gelir")
		print("== Sahne çıkışı")
		oy._savas = false
		tus(KEY_D, true)
		await kare(10)
		var eski_toz: KosuTozu = kam.toz
		s.obaya_don()
		await create_timer(0.8).timeout
		var tozlar := root.find_children("*", "CPUParticles2D", true, false)
		d(not is_instance_valid(eski_toz) and tozlar.size() == 2, "Oba'da yalnız yeni kamın kaynakları var, eski toz silindi")
		var yeni: KamOyuncu = get_first_node_in_group("oyuncu")
		d(not yeni.girdi_kilitli() and yeni.velocity.x > 50.0, "kilit kalmadı: basılı D yeni sahnede de yürütüyor")
		birak()
		await kare(3)
		d(yeni.velocity == Vector2.ZERO and not yeni.toz.toz_cikiyor_mu(), "tuş bırakılınca durdu, toz kesildi")


func oba() -> void:
	for cins in ["Kadın Kam", "Erkek Kam"]:
		print("== Oba · ", cins)
		var kam: KamOyuncu = await ac("res://scenes/bozkir_haritasi.tscn", cins)
		await wasd_dene(kam, Vector2(660, 330))
		var s := current_scene
		var tabanlar := {}
		for t in s.find_children("Taban", "CollisionPolygon2D", true, false):
			tabanlar[str(t.get_parent().name)] = t.global_transform * t.polygon
		for t in s.get_node("Detaylar").find_children("*", "CollisionPolygon2D", true, false):
			tabanlar[str(t.get_parent().get_parent().name)] = t.global_transform * t.polygon
		var sinir: PackedVector2Array = s.get_node("Sinir/Kenar").polygon
		var alan := func(p: Vector2) -> float:
			var b := ArenaAlani._kenara(p, sinir)
			for t in tabanlar.values():
				b = minf(b, -ArenaAlani._kenara(p, t))
			return b
		d(tabanlar.size() >= 10 and alan.call(kam.global_position) > 8.0, "%d engel; kam boş yerde" % tabanlar.size())
		var gor := yayil(Vector2(660, 330), alan, 8.5)
		var yerler := {"üst meydan (geçidin önü)": Vector2(1130, 260), "orta teras": Vector2(700, 300), "çayır": Vector2(200, 700), "çadırın arkası": Vector2(1050, 535), "ateşin yanı": Vector2(865, 700)}
		for ad in yerler:
			d(ulasildi(gor, yerler[ad], 8.0), "merdivenlerle ulaşılıyor: " + ad)
		var icerdekiler := {}
		for ad in tabanlar:
			if (ad == "AtesTasi" or ArenaAlani._kenara(tabanlar[ad][0], sinir) > 20.0) and (cins == "Kadın Kam" or ad in ["Cadir", "AtesTasi"]):
				icerdekiler[ad] = tabanlar[ad]
		await engellere_yuru(kam, icerdekiler, alan, 8.0, Vector2.ZERO)
		var disari := false
		for k in YONLER:
			kam.global_position = Vector2(660, 330)
			tus(k, true)
			for i in 240:
				await physics_frame
				disari = disari or ArenaAlani._kenara(kam.global_position, sinir) < 6.0
			tus(k, false)
			await kare(2)
		d(not disari, "dört yönde de haritadan çıkılmıyor")


func agac() -> void:
	print("== Kutsal Ağaç")
	var kam3: KamOyuncu = await ac("res://scenes/kutsal_agac_ikinci_kisim.tscn", "Kadın Kam")
	var ks := current_scene
	var ktaban := {}
	for t in ks.find_children("Taban", "CollisionPolygon2D", true, false):
		ktaban[str(t.get_parent().name)] = t.global_transform * t.polygon
	var ksinir: PackedVector2Array = ks.get_node("Sinir/Kenar").polygon
	var kalan := func(p: Vector2) -> float:
		var b := ArenaAlani._kenara(p, ksinir)
		for t in ktaban.values():
			b = minf(b, -ArenaAlani._kenara(p, t))
		return b
	var sekil: CollisionShape2D = kam3.get_node("CollisionShape2D")
	var ayak := sekil.global_position - kam3.global_position
	var kgor := yayil(kam3.global_position + ayak, kalan, 6.5)
	d(ulasildi(kgor, Vector2(60, 320), 8.0) and ulasildi(kgor, Vector2(560, 320), 8.0), "patikanın iki ucuna yürünür")
	await engellere_yuru(kam3, ktaban, kalan, 6.0, ayak)

func wasd_dene(kam: KamOyuncu, yer: Vector2) -> void:
	for k in YONLER:
		kam.global_position = yer
		await kare(4)
		var once := kam.global_position
		tus(k, true)
		await kare(15)
		var yol := kam.global_position - once
		var toz_var := kam.toz.toz_cikiyor_mu() and kam.toz._adim.direction.dot(YONLER[k]) < -0.9
		tus(k, false)
		await kare(3)
		d(yol.normalized().dot(YONLER[k]) > 0.99 and yol.length() > 20.0 and toz_var and not kam.toz.toz_cikiyor_mu(),
			"%s: %.0f px, toz ters yönde çıktı, durunca kesildi" % [OS.get_keycode_string(k), yol.length()])
	kam.global_position = yer
	await kare(2)
	tus(KEY_D, true)
	await kare(5)
	var tek := kam.velocity.length()
	tus(KEY_S, true)
	await kare(5)
	var capraz := kam.velocity.length()
	tus(KEY_S, false)
	tus(KEY_RIGHT, true)
	await kare(5)
	d(absf(tek - capraz) < 1.0 and absf(kam.velocity.length() - tek) < 1.0, "çapraz ve WASD + ok birlikte hızı artırmıyor (%.0f / %.0f)" % [tek, capraz])
	birak()
	tus(KEY_RIGHT, true)
	await kare(5)
	d(kam.velocity.x > 50.0, "ok tuşları da çalışıyor")
	birak()
	await kare(2)


func kilit_dene(kam: KamOyuncu, s: Node, oy: OdaYoneticisi) -> void:
	print("== Girdi kilidi")
	kam.global_position = oy.dunyaya(Vector2(240, 253))
	await kare(3)
	s._on_secim_istendi(OdaYoneticisi.Tip.SUNAK)
	tus(KEY_D, true)
	await kare(15)
	d(kam.velocity == Vector2.ZERO and not kam.toz.toz_cikiyor_mu(), "seçim ekranı açıkken D yürütmüyor, toz yok")
	s.secim_paneli.visible = false
	await kare(5)
	d(kam.velocity.x > 50.0, "ekran kapanınca basılı D hemen çalışıyor")
	birak()
	s.yazgi_karti.visible = true
	tus(KEY_W, true)
	await kare(8)
	d(kam.velocity == Vector2.ZERO, "Yazgı Kartı açıkken kilitli")
	s.yazgi_karti.visible = false
	await kare(3)
	d(kam.velocity.y < -50.0, "kart kapanınca açıldı")
	birak()
	kam.global_position = oy.dunyaya(Vector2(240, 253))
	tus(KEY_D, true)
	await kare(6)
	GecisEfekti.odaya(self, func() -> void: oy.oda_baslat("sunak"))
	await kare(4)
	var kapali := kam.velocity == Vector2.ZERO and kam.girdi_kilitli()
	var bekle := 0
	while GecisEfekti.suruyor(self) and bekle < 400:
		bekle += 1
		await process_frame
	await kare(4)
	d(kapali and not kam.girdi_kilitli() and kam.velocity.x > 50.0, "kapı geçişinde kilitli, bitince açık")
	birak()
	kam.global_position = oy.dunyaya(Vector2(240, 253))
	await kare(3)
	d(not kam.toz.toz_cikiyor_mu() and not kam.toz.yogun_mu(), "ışınlanınca toz temiz")
