extends SceneTree
## Geçişler (kapıda efekt, Oba / Geri / menüde sade, mızraklı yolculuk sekansı) ve süs testi.
## Çalıştırma: godot --headless --path . -s res://scripts/test/gecis_ve_sus_testi.gd
var hata := 0
var v
var son_sahne: Node
var yanlis_gecis := 0
var degisim := 0


func d(k: bool, m: String) -> void:
	print(("  ✓ " if k else "  ✗ ") + m)
	if not k:
		hata += 1


func bekle(t: float) -> void:
	await create_timer(t).timeout


## Geçiş bitene kadar bekler; takılırsa false.
func bitsin() -> bool:
	var t := Time.get_ticks_msec() + 8000
	while GecisEfekti.suruyor(self) and Time.get_ticks_msec() < t:
		await process_frame
	await process_frame
	return not GecisEfekti.suruyor(self) and root.get_node_or_null("GecisEfekti") == null


## Sahne gelene kadar bekler; sonra hiçbir geçiş düğümü ya da kilidi kalmamalı.
func varsin(ad: String) -> bool:
	var t := Time.get_ticks_msec() + 8000
	while adi() != ad and Time.get_ticks_msec() < t:
		await process_frame
	await process_frame
	await process_frame
	return adi() == ad and temiz_mi()


func temiz_mi() -> bool:
	return not GecisEfekti.suruyor(self) and root.find_children("YolculukSekansi*", "", true, false).is_empty() \
			and root.get_node_or_null("GecisEfekti") == null


func adi() -> String:
	return current_scene.scene_file_path.get_file() if current_scene != null else "-"


func _process(_d: float) -> bool:
	if current_scene != null and current_scene != son_sahne:
		son_sahne = current_scene
		degisim += 1
		if degisim > 1:
			var g = get_meta("GecisEfekti") if GecisEfekti.suruyor(self) else null
			# Efekt yalnızca Oba kapısından Kat 1'e girerken; o da ekran örtülüyken.
			var kapi := adi() == "kat_1.tscn"
			if kapi != (g != null and g.asama == GecisEfekti.Asama.DEGISIYOR):
				yanlis_gecis += 1
				print("  yanlış geçiş türü: ", adi())
	return false


func esc() -> void:
	for basili in [true, false]:
		var e := InputEventKey.new()
		e.keycode = KEY_ESCAPE
		e.physical_keycode = KEY_ESCAPE
		e.pressed = basili
		root.push_input(e)


func _initialize() -> void:
	await process_frame
	v = root.get_node("OyunVerisi")
	print("== Menü → Oba → Kat 1")
	change_scene_to_file("res://scenes/menu.tscn")
	await bekle(0.6)
	var b: BaseButton = current_scene.find_child("BtnDevamEt", true, false)
	b.pressed.emit()
	b.pressed.emit()
	d(current_scene.find_children("YolculukSekansi*", "", true, false).size() == 1 and not GecisEfekti.suruyor(self), "Devam Et: çift tıkta tek mızrak sekansı, kapı efekti yok")
	d(await varsin("bozkir_haritasi.tscn"), "Oba'da, sekans temizlendi")
	current_scene._kat1_sahnesine_gec()
	current_scene._kat1_sahnesine_gec()
	d(GecisEfekti.suruyor(self) and not GecisEfekti.sade(self, "res://scenes/menu.tscn"), "kapı efekti kapanırken başka geçiş reddedildi")
	await process_frame
	esc()
	d(await bitsin() and adi() == "kat_1.tscn", "YOLA ÇIK: çift tık ve Esc'e rağmen Kat 1")
	if current_scene.yazgi_karti.acik_mi():
		current_scene.yazgi_karti.kapat()
	d(degisim == 3, "üç sahne, fazladan değişim yok (%d)" % degisim)

	print("== Süsler")
	var pol: PackedVector2Array = current_scene.get_node("ArenaSiniri/Kenar").polygon
	var susler: Array = current_scene.find_children("*", "AnimatedSprite2D", true, false).filter(func(n): return n is SusNesnesi)
	d(susler.size() == 11, "Kat 1'de 11 süs")
	var turler := {}
	for n in susler:
		turler[n.sprite_frames.resource_path.get_file()] = true
		var kotu: bool = Geometry2D.is_point_in_polygon(n.global_position, pol) or not Rect2(0, 0, 1182, 658).has_point(n.global_position)
		if kotu or not n.is_playing() or n.z_index != 0:
			d(false, "%s yolda, kadraj dışında ya da duruyor" % n.name)
	d(turler.size() == 5, "beş *_sus görselinin hepsi kullanıldı")

	print("== Oda geçişi")
	var s = current_scene
	var oy = s.oda_yoneticisi
	for hedef in [1, 2]:
		oy._odayi_temizle()
		oy._savas = false
		oy.temiz = true
		oy._kapiyi_ac()
		await bekle(0.1)
		for k in oy.kapilar.slice(0, 2):
			s.kam.global_position = k.get_node("Tetik").global_position
			k._govde_girdi(s.kam)
			k._govde_girdi(s.kam)
		d(oy.sira == hedef - 1 and GecisEfekti.suruyor(self), "ekran örtülmeden oda değişmez")
		await process_frame
		esc()
		d(await bitsin() and oy.sira == hedef and adi() == "kat_1.tscn" and not oy._geciliyor, "oda %d, kilit açık" % (hedef + 1))
	d(not s.get_node("Susler/Tehdit").visible, "sakin odada göz ve kafalar gizli")

	print("== Geçiş sırasında ölüm")
	oy.temiz = true
	oy._geciliyor = false
	oy._kapidan_gecildi(oy.kapilar[0])
	s.donus_bekleme = 0.05
	s.kam.hasar_al(999)
	d(await varsin("bozkir_haritasi.tscn") and v.can > 0, "takılmadan Oba'ya döndü")
	Engine.time_scale = 1.0

	print("== Kutsal Ağaç, menü ve hatalı yol")
	current_scene._on_kutsal_agac_pressed()
	current_scene._on_kutsal_agac_pressed()
	await bekle(current_scene.gecis_bekleme_suresi + 0.2)
	d(await varsin("kutsal_agac_ikinci_kisim.tscn"), "Oba → Kutsal Ağaç")
	d(current_scene.find_children("*", "AnimatedSprite2D", true, false).filter(func(n): return n is SusNesnesi).size() == 3, "Kutsal Ağaç'ta 3 süs")
	esc()
	esc()
	d(await varsin("bozkir_haritasi.tscn"), "Esc → Oba")
	print("== Kat 1'den Oba'ya, kapı efekti açılırken")
	current_scene._kat1_sahnesine_gec()
	while not (GecisEfekti.suruyor(self) and get_meta("GecisEfekti").asama == GecisEfekti.Asama.ACILIYOR):
		await process_frame
	current_scene.obaya_don()
	d(await varsin("bozkir_haritasi.tscn"), "efekt kesildi, hemen Oba")
	var oba = current_scene
	oba._on_oba_geri_pressed()
	oba._on_oba_geri_pressed()
	d(await varsin("menu.tscn"), "Geri → menü")
	d(not GecisEfekti.sahneye(self, "res://scenes/yok.tscn") and not GecisEfekti.suruyor(self), "olmayan sahne kilit bırakmaz")
	current_scene.secilen_karakter = "kadin"
	current_scene._on_yola_cik_pressed()
	current_scene._on_yola_cik_pressed()
	d(current_scene.find_children("YolculukSekansi*", "", true, false).size() == 1, "Yeni Yolculuk sonu: aynı mızrak sekansı")
	d(await varsin("bozkir_haritasi.tscn"), "sekans → Oba")
	esc()
	d(await varsin("menu.tscn"), "sekanstan sonra Geri akışı normal")
	d(yanlis_gecis == 0, "efekt yalnızca kapıda (%d değişim)" % (degisim - 1))
	print("SONUC: %s (%d hata)" % ["GEÇTİ" if hata == 0 else "BAŞARISIZ", hata])
	quit(1 if hata else 0)
