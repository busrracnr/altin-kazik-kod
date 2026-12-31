extends SceneTree
## Can yalnızca bilinen kaynaklardan artar; kat geçişinde yenilenir; Albıslar az kaçar.
## Çalıştırma: godot --headless --fixed-fps 60 --path . -s res://scripts/test/can_kaynagi_testi.gd
var hata := 0
var v: Node
var s: Node
var oy: OdaYoneticisi
var kam: KamOyuncu
var onceki := 0
var aciklanan := 0
var kaynaklar: Array[StringName] = []
var hayalet: Array[String] = []


func d(k: bool, m: String) -> void:
	print(("  ✓ " if k else "  ✗ ") + m)
	if not k:
		hata += 1


func bekle(t: float) -> void:
	await create_timer(t).timeout


func _can_degisti(can: int, _azami: int) -> void:
	if can > onceki:
		aciklanan -= can - onceki  # ardından gelen can_yenilendi bunu kapatır
	onceki = can


func _can_yenilendi(miktar: int, kaynak: StringName) -> void:
	aciklanan += miktar
	kaynaklar.append(kaynak)


func izle() -> void:
	onceki = v.can
	aciklanan = 0
	kaynaklar.clear()


func _initialize() -> void:
	await process_frame
	v = root.get_node("OyunVerisi")
	v.yazgi_secildi = false
	v.can_degisti.connect(_can_degisti)
	v.can_yenilendi.connect(_can_yenilendi)
	tara()
	v.can = 5
	change_scene_to_file("res://scenes/kat_1.tscn")
	await bekle(0.5)
	s = current_scene
	oy = s.oda_yoneticisi
	kam = s.kam
	d(v.can == v.azami_can and v.oda_kaydi["entry_hp"] == v.azami_can, "yeni yolculuk: Kat 1'e girince can yenilendi, ilk odanın kaydı da yeni can")
	await hayalet_can()
	await albislar()
	await kat_gecisi()
	print("SONUC: %s (%d hata)" % ["GEÇTİ" if hata == 0 else "BAŞARISIZ", hata])
	quit(1 if hata else 0)


## Kaynak taraması: canı OyunVerisi dışında kimse yazmaz.
func tara() -> void:
	print("== Tek can kapısı")
	var yazan := RegEx.create_from_string("\\b(veri|v|_veri\\(\\))\\.can\\s*(=|\\+=|-=)[^=]")
	var kotu: Array[String] = []
	var kuyruk: Array[String] = ["res://scripts"]
	while not kuyruk.is_empty():
		var yol: String = kuyruk.pop_back()
		if yol.ends_with("/test"):
			continue
		for alt in DirAccess.get_directories_at(yol):
			kuyruk.append(yol + "/" + alt)
		for f in DirAccess.get_files_at(yol):
			if f.ends_with(".gd") and f != "oyun_verisi.gd" and yazan.search(FileAccess.get_file_as_string(yol + "/" + f)) != null:
				kotu.append(f)
	d(kotu.is_empty(), "canı doğrudan yazan başka dosya yok %s" % [kotu])


func hayalet_can() -> void:
	print("== Hayalet can")
	kam._dokunulmaz_kalan = 9999.0
	v.set_hp(10)
	izle()
	var gezilen := 0
	for id in oy.harita:
		if id == "kiyand":
			continue
		oy.oda_baslat(id)
		await bekle(0.1)
		var t := 0.0
		while not oy.temiz and oy.harita[id].has("dalgalar") and t < 20.0:
			for e in get_nodes_in_group("dusmanlar"):
				e.hasar_al(99999, e.global_position)
			await bekle(0.2)
			t += 0.2
		await bekle(0.3)
		gezilen += 1
		if v.can != 10:
			hayalet.append("%s: %d" % [id, v.can])
			v.set_hp(10)
	d(hayalet.is_empty() and kaynaklar.is_empty(), "%d oda gezildi, savaşlar bitti: çalı kesmeden can 10 kaldı %s" % [gezilen, hayalet])
	oy.oda_baslat("sunak")
	v.ak_kara = 0
	await bekle(5.0)
	d(v.can == 10, "sakin odada 5 sn beklemek can vermiyor")
	izle()
	OdulTablosu.uygula({"kimlik": "ocak_can"}, v)
	OdulTablosu.uygula({"kimlik": "umay"}, v)
	OdulTablosu.uygula({"kimlik": "dilek_saglik"}, v)
	d(aciklanan == 0 and kaynaklar == ([&"ocak", &"azami_can", &"umay", &"azami_can"] as Array[StringName]), "seçilen iyileşmelerin hepsi kaynağını bildiriyor: %s" % [kaynaklar])
	d(s.find_children("CanYazisi*", "Label", true, false).size() >= 1, "iyileşme kamın üstünde yazıyor")
	for sahne in ["res://scenes/bozkir_haritasi.tscn", "res://scenes/kutsal_agac_ikinci_kisim.tscn", "res://scenes/bozkir_haritasi.tscn"]:
		v.set_hp(10)
		change_scene_to_file(sahne)
		await bekle(1.0)
		if v.can != 10:
			d(false, "%s açılınca can %d oldu" % [sahne, v.can])
	d(v.can == 10, "Oba ve Kutsal Ağaç açılınca can değişmiyor")


## Kam yerinde durup sürekli kargı savurur; Albıs ne kadar uzaklaşıyor?
func albislar() -> void:
	print("== Kızıl ve Sarı Albıs")
	change_scene_to_file("res://scenes/kat_1.tscn")
	await bekle(0.5)
	s = current_scene
	oy = s.oda_yoneticisi
	kam = s.kam
	for tur in ["kizil_albis", "sari_albis"]:
		oy.oda_baslat("sunak")
		kam.global_position = oy.dunyaya(Vector2(290, 252))
		var e := oy._dusman_dogur(tur, kam.global_position + Vector2(90, 0))
		e.azami_can = 99999
		e.can = 99999
		if e is SariAlbis:
			e._form_kalan = 9999.0
		var kacis := 0
		var kare := 0
		var en_uzun := 0
		var seri := 0
		var yakin := 0
		var etki := 0
		for i in 60 * 20:
			v.set_hp(v.azami_can)
			kam._yakali_kalan = maxf(kam._yakali_kalan, 0.0)
			if i % 36 == 0:
				kam.yone_bak(e.global_position - kam.global_position)
				kam.vur()
			await physics_frame
			# Yana yürüyüş geri çekilme sayılmaz.
			var uzaga := e.velocity.length() > 4.0 and e.velocity.normalized().dot(kam.global_position.direction_to(e.global_position)) > 0.3
			kare += 1
			kacis += int(uzaga)
			seri = seri + 1 if uzaga else 0
			en_uzun = maxi(en_uzun, seri)
			yakin += int(e.global_position.distance_to(kam.global_position) < 60.0)
			etki += int(kam.yakali_mi() or kam.ters_mi())
		d(kacis < kare * 0.2 and en_uzun <= 36, "%s: zamanın %%%d'inde geriliyor, en uzunu %.2f sn" % [e.gorunen_ad, kacis * 100 / kare, en_uzun / 60.0])
		d(yakin > kare * 0.6 and etki > 0, "%s: %%%d yakında, saldırmaya dönüyor" % [e.gorunen_ad, yakin * 100 / kare])
		e.free()
	kam.serbest_birak()


func kat_gecisi() -> void:
	print("== Kat geçişi")
	v.kut = 30
	for kat in [2, 3]:
		v.set_hp(6)
		v.terazi_kaydir(20)
		v.azami_can_degistir(2)
		var azami: int = v.azami_can
		var terazi: int = v.ak_kara
		v.set_hp(6)
		v.kati_gec(kat)
		var yeni: Node = (load("res://scenes/kat_1.tscn") as PackedScene).instantiate()
		yeni.get_node("OdaYoneticisi").kat = kat
		var eski := current_scene
		root.add_child(yeni)
		current_scene = yeni
		eski.queue_free()
		await bekle(0.3)
		s = yeni
		d(v.can == azami and v.azami_can == azami and v.oda_kaydi["floor_id"] == kat and v.oda_kaydi["entry_hp"] == azami, "Kat %d: can 6 → %d, giriş kaydı da %d" % [kat, v.can, v.oda_kaydi["entry_hp"]])
		d(v.ak_kara == terazi and v.kut == 30, "yolculuk sürüyor: terazi %d, Kut 30" % v.ak_kara)
		d(s.hud._can_yazi.text == "%d / %d" % [azami, azami], "HUD aynı")
	s.oda_yoneticisi.oda_baslat("koru")
	v.set_hp(4)
	s.kam._dokunulmaz_kalan = 0.0
	s.kam.hasar_al(9999)
	for i in 900:
		await process_frame
		if current_scene != null and current_scene != s:
			break
	d(v.pending_room_revive["floor_id"] == 3 and v.can == v.azami_can, "üst katta ölünce o katın odası bekliyor, giriş canı ezilmedi")
	d(v.kata_gir(1).is_empty() and v.can == v.azami_can, "bekleyen kat başkaysa yeni yolculuk açılıyor")
