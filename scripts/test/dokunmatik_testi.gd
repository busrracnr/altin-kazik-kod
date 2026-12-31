extends SceneTree
## Telefon kontrolleri (scripts/arayuz/dokunmatik.gd): gerçek dokunma olaylarıyla yürüme, vurma, E,
## arayüz düğmeleri ve kontrollerin gizlenmesi.
## godot --headless --path . -s res://scripts/test/dokunmatik_testi.gd

var dk: Node


func _initialize() -> void:
	await process_frame
	dk = root.get_node("Dokunmatik")
	_dogru(not dk.acik and not dk._cizim.visible, "bilgisayarda kontroller kapalı")
	dk.ac()
	var veri := root.get_node("OyunVerisi")
	veri.kayit_yolu = "user://dokunmatik_testi.save"
	veri.secili_karakter = "Kadın Kam"
	change_scene_to_file("res://scenes/kat_1.tscn")
	await create_timer(1.0).timeout
	var s := current_scene
	if s.yazgi_karti.acik_mi():
		await process_frame
		_dogru(not dk._cizim.visible, "kart açıkken kontroller gizli")
		s.yazgi_karti.kapat()
	s.oda_yoneticisi.oda_baslat("koru", OdaYoneticisi.GIRIS, {"gok_olayi": {}})
	await create_timer(0.3).timeout
	var kam: KamOyuncu = s.kam
	_dogru(dk._cizim.visible and dk._vur_var, "savaşta kol, VUR ve E görünüyor")
	var e: Vector2 = dk._cizim.size
	# Yürüme: kol sağa çekilir.
	var kol: Vector2 = dk._kol_yeri()
	var once := kam.global_position
	_dokun(0, kol, true)
	_dogru(kam._vurus_kalan <= 0.0, "kola dokunmak vuruş saymıyor")
	_cek(0, kol + Vector2(40, 0))
	await create_timer(0.5).timeout
	_dogru(kam.global_position.x - once.x > 20.0, "kol sağa çekilince kam sağa yürüyor")
	# İkinci parmakla aynı anda vuruş.
	_dokun(1, dk._vur_yeri(), true)
	await process_frame
	await process_frame
	_dogru(kam._vurus_kalan > 0.0 and Input.is_action_pressed("move_right"), "yürürken ikinci parmakla vuruluyor")
	_dokun(1, dk._vur_yeri(), false)
	_dokun(0, kol, false)
	await create_timer(0.2).timeout
	once = kam.global_position
	await create_timer(0.3).timeout
	_dogru(not Input.is_action_pressed("move_right") and once.distance_to(kam.global_position) < 4.0, "parmak kalkınca kam duruyor")
	await create_timer(0.6).timeout
	# Kilit: parmak kalksa da yürür, kola dokununca bırakır.
	_dokun(0, kol, true)
	_cek(0, kol + Vector2(-40, 0))
	_dokun(1, dk._kilit_yeri(), true)
	_dokun(1, dk._kilit_yeri(), false)
	_dokun(0, kol, false)
	once = kam.global_position
	await create_timer(0.4).timeout
	_dogru(dk._kilitli and once.x - kam.global_position.x > 15.0, "kilitliyken kam kendiliğinden yürüyor")
	_dokun(0, dk._kilit_yeri(), true)
	_dokun(0, dk._kilit_yeri(), false)
	await create_timer(0.2).timeout
	_dogru(not dk._kilitli and not Input.is_action_pressed("move_left"), "kilide yeniden basınca duruyor")
	_dokun(0, dk._kilit_yeri(), true)
	_dokun(0, dk._kilit_yeri(), false)
	var kilitlendi: bool = dk._kilitli and Input.is_action_pressed("move_left")
	_dokun(0, kol, true)
	_dokun(0, kol, false)
	_dogru(kilitlendi and not dk._kilitli and not Input.is_action_pressed("move_left"), "kola dokunmak kilidi açıyor")
	await create_timer(0.6).timeout
	kam._vurus_kalan = 0.0
	_dokun(0, e * 0.5, true)
	_dokun(0, e * 0.5, false)
	await process_frame
	await process_frame
	_dogru(kam._vurus_kalan <= 0.0, "boş yere dokunmak vurmuyor")
	# Arayüz düğmesi kol bölgesinde de olsa çalışır.
	var dr := root.get_node("Duraklat")
	var p: Vector2 = dr.dugme.get_global_rect().get_center()
	_dokun(0, p, true)
	await process_frame
	_dokun(0, p, false)
	await process_frame
	await process_frame
	_dogru(dr.acik_mi() and paused and dk._kol_parmak == -1 and not dk._cizim.visible, "duraklat düğmesine dokunulabiliyor")
	# Ayarlar: kol örnek olarak görünür, boyu kaydırıcıyla değişir.
	dr._sayfa(true)
	await process_frame
	await process_frame
	var ay := root.get_node("Ayarlar")
	var eski: float = ay.kontrol_boyu
	var kd: HSlider = dr.find_child("Kaydirici_kontrol_boyu", true, false)
	var eski_yer: Vector2 = dk._vur_yeri()
	_dogru(dk._cizim.visible and kd != null, "ayarlarda kontroller örnek olarak görünüyor")
	kd.value = 2.0
	_dogru(is_equal_approx(ay.kontrol_boyu, 2.0) and dk._vur_yeri().x < eski_yer.x - 10.0, "kaydırıcı kolu ve düğmeleri büyütüyor")
	kd.value = eski
	dr.kapat()
	await process_frame
	await process_frame
	_dogru(not paused and dk._cizim.visible, "devam edince kontroller geri geldi")
	# Atılma düğmesi
	once = kam.global_position
	_dokun(0, dk._atil_yeri(), true)
	_dokun(0, dk._atil_yeri(), false)
	await process_frame
	await process_frame
	_dogru(kam.atiliyor_mu() and kam.kaciniyor_mu(), "atılma düğmesi çalışıyor")
	await create_timer(0.3).timeout
	_dogru(kam.global_position.distance_to(once) > 25.0, "kam atıldı (%.0f px)" % kam.global_position.distance_to(once))
	# E: Oba'da kutsal ağaç
	change_scene_to_file("res://scenes/bozkir_haritasi.tscn")
	await create_timer(1.0).timeout
	_dogru(dk._cizim.visible and not dk._vur_var, "Oba'da VUR yok, kol ve E var")
	var oba := current_scene
	oba._karakter.global_position = oba.kutsal_agac_konumu + Vector2(0, 40)
	await create_timer(0.2).timeout
	_dokun(0, dk._e_yeri(), true)
	_dokun(0, dk._e_yeri(), false)
	await create_timer(4.0).timeout
	_dogru(current_scene != null and current_scene.scene_file_path.contains("kutsal_agac"), "E düğmesi kutsal ağaca götürüyor")
	# Android geri tuşu
	await create_timer(2.0).timeout
	dk._butonlari_tara()
	_dogru(not dk._butonlar.any(func(b): return b.has_point(dk._e_yeri()) or b.has_point(dk._kol_yeri())), "kontroller arayüz düğmelerinin üstüne binmiyor")
	dk.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	await create_timer(3.0).timeout
	_dogru(current_scene != null and current_scene.scene_file_path.contains("bozkir"), "geri tuşu Oba'ya döndürüyor (%s)" % (current_scene.scene_file_path if current_scene != null else "sahne yok"))
	change_scene_to_file("res://scenes/menu.tscn")
	await create_timer(0.8).timeout
	_dogru(not dk._cizim.visible, "menüde kontroller gizli")
	# Ekranı doldurma: 640×360'ın katı olmayan ekranlarda da siyah kenar kalmaz.
	for b in [Vector2i(2712, 1220), Vector2i(2400, 1080), Vector2i(2340, 1080), Vector2i(1612, 720), Vector2i(3200, 1440), Vector2i(2560, 1600)]:
		root.size = b
		await process_frame
		var kat := root.get_final_transform().get_scale().x
		var bos := Vector2(b) - root.get_visible_rect().size * kat
		_dogru(maxf(bos.x, bos.y) <= kat, "%s ekranı doluyor (boş: %s piksel)" % [b, bos])
	quit()


func _dokun(parmak: int, p: Vector2, bas: bool) -> void:
	var o := InputEventScreenTouch.new()
	o.index = parmak
	o.position = root.get_final_transform() * p
	o.pressed = bas
	Input.parse_input_event(o)
	Input.flush_buffered_events()


func _cek(parmak: int, p: Vector2) -> void:
	var o := InputEventScreenDrag.new()
	o.index = parmak
	o.position = root.get_final_transform() * p
	Input.parse_input_event(o)
	Input.flush_buffered_events()


func _dogru(kosul: bool, ad: String) -> void:
	print("  ", "✓ " if kosul else "✗ ", ad)
