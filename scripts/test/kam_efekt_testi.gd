extends SceneTree
## Kam vuruş görselleri ve VFX doğrulaması (headless).
## Çalıştırma: godot --headless --path . -s res://scripts/test/kam_efekt_testi.gd
var hata := 0

func dogrula(k: bool, m: String) -> void:
	print(("  ✓ " if k else "  ✗ ") + m)
	if not k: hata += 1

func bekle(s: float) -> void:
	await create_timer(s).timeout

func efektler(kok: Node, ad := "") -> Array:
	var l := []
	for n in kok.find_children("*", "SayfaEfekti", true, false):
		if ad == "" or String(n.name).begins_with(ad):
			l.append(n)
	return l

func kareleri_denetle(yol: String, animler: Array, adet := -1) -> void:
	var k := load(yol) as SpriteFrames
	dogrula(k != null, "%s yüklendi" % yol.get_file())
	if k == null: return
	for a in animler:
		var n := k.get_frame_count(a) if k.has_animation(a) else 0
		dogrula(n > 0 and (adet < 0 or n == adet), "%s/%s: %d kare" % [yol.get_file(), a, n])
		var bos := 0
		var disari := 0
		for i in n:
			var at := k.get_frame_texture(a, i) as AtlasTexture
			if at == null or at.atlas == null:
				disari += 1; continue
			var r := at.region
			var boy := at.atlas.get_size()
			if r.position.x < 0 or r.position.y < 0 or r.end.x > boy.x + 0.5 or r.end.y > boy.y + 0.5:
				disari += 1
			if at.get_image().get_used_rect().size.x == 0:
				bos += 1
		dogrula(disari == 0, "%s/%s: tüm bölgeler atlas içinde" % [yol.get_file(), a])
		# Efektlerde aradaki boş kareler zamanlama için korunur; ilk ve son kare dolu olmalı.
		var ilk_dolu := n > 0 and (k.get_frame_texture(a, 0) as AtlasTexture).get_image().get_used_rect().size.x > 0
		var son_dolu := n > 0 and (k.get_frame_texture(a, n - 1) as AtlasTexture).get_image().get_used_rect().size.x > 0
		dogrula(ilk_dolu and son_dolu and (adet < 0 or bos == 0), "%s/%s: boş kare yok (ara boş %d)" % [yol.get_file(), a, bos])

func _initialize() -> void:
	await process_frame
	var v = root.get_node("OyunVerisi")
	print("== Kare kaynakları")
	for c in ["kadin", "erkek"]:
		kareleri_denetle("res://assets/sprites/kam/kam_vurus_%s.tres" % c, ["attack_right", "attack_left"], 8)
	for e in ["vurus_efekt", "burning", "olum_efekt", "guclenme_efekt"]:
		kareleri_denetle("res://assets/efektler/%s.tres" % e, ["oyna"])
	var dongu := (load("res://assets/efektler/burning.tres") as SpriteFrames).get_animation_loop("oyna")
	var tek := not (load("res://assets/efektler/vurus_efekt.tres") as SpriteFrames).get_animation_loop("oyna")
	dogrula(dongu and tek, "burning döngülü, vuruş efekti tek seferlik")

	for cins in ["erkek", "kadin"]:
		print("== %s Kam" % cins)
		var dunya := Node2D.new(); dunya.name = "Dunya"
		root.add_child(dunya)
		var yol := "res://scenes/erkekkarakter.tscn" if cins == "erkek" else "res://scenes/kadınkarakter.tscn"
		var kam: KamOyuncu = (load(yol) as PackedScene).instantiate()
		kam.savas_acik = true
		kam.position = Vector2(200, 200)
		dunya.add_child(kam)
		v.set_hp(v.azami_can)
		await bekle(0.1)
		var anim: AnimatedSprite2D = kam.get_node("AnimatedSprite2D")
		var dusman := Kormos.new(); dusman.position = kam.position + Vector2(20, 0)
		dunya.add_child(dusman); await bekle(0.05); dusman.set_physics_process(false); dusman.set_process(false)
		dusman.can = 99; dusman.azami_can = 99
		# sağa vuruş
		kam.bak(false)
		var once := dusman.can
		var r := kam.vur()
		dogrula(r == 0 and kam.vuruyor_mu(), "vur(): vuruş görseli başladı, hasar hemen değil")
		var g: AnimatedSprite2D = kam.get_node("VurusGorseli")
		await bekle(0.03)
		dogrula(g.animation in ["attack_right", "vurus_dogu"] and g.visible and not anim.visible, "sağa bakarken attack_right; yürüme sprite'ı gizli")
		dogrula(dusman.can == once, "kare 0-2'de hasar yok")
		var boy_kam: float = kam._boy()
		var g_boy := (g.sprite_frames.get_meta("boy_piksel") as int) * g.scale.y
		dogrula(absf(g_boy - boy_kam) < 1.0, "vuruş görseli kam boyunda (%.1f ≈ %.1f)" % [g_boy, boy_kam])
		var ayak_g := g.position.y
		dogrula(absf(ayak_g - kam._olcu().y) < 0.5, "vuruş görselinin ayağı kamın ayağında (y %.1f)" % ayak_g)
		await bekle(0.15)
		dogrula(dusman.can < once, "hasar karesinde hasar verildi (%d → %d)" % [once, dusman.can])
		dogrula(efektler(dunya, "VurusEfekt").size() == 1, "temas noktasında vuruş efekti")
		var ve: Array = efektler(dunya, "VurusEfekt")
		if ve.size() > 0:
			var p: Vector2 = (ve[0] as Node2D).global_position
			dogrula(p.x > kam.global_position.x and p.x <= dusman.global_position.x + 1 and p.y < dusman.global_position.y, "efekt kam ile düşman arasında, gövde hizasında %s" % p)
		await bekle(0.3)
		dogrula(not kam.vuruyor_mu() and anim.visible, "vuruş bitince yürüme sprite'ı geri geldi")
		await bekle(0.5)
		dogrula(efektler(dunya, "VurusEfekt").size() == 0, "vuruş efekti kendini sildi")
		# sola vuruş
		kam.bak(true)
		dusman.position = kam.position + Vector2(-20, 0)
		kam._vurus_kalan = 0.0; kam.vur(); await bekle(0.03)
		dogrula(g.animation in ["attack_left", "vurus_bati"], "sola bakarken attack_left")
		await bekle(0.4)
		# ölü hedef: efekt dünyada kalır, düşmanla silinmez
		dusman.can = 1; dusman._dokunulmaz_kalan = 0.0; kam.bak(false); dusman.position = kam.position + Vector2(20, 0)
		kam._vurus_kalan = 0.0; kam.vur(); await bekle(0.2)
		dogrula(dusman.olu and efektler(dunya, "VurusEfekt").size() >= 1, "öldüren vuruşta da efekt çıktı")
		await bekle(1.0)
		# yanma
		v.set_hp(v.azami_can); await bekle(0.05)
		var azami: int = v.azami_can
		v.can_azalt(azami - int(floor(azami * 0.30)))
		await bekle(0.05)
		dogrula(kam.yaniyor_mu(), "can ≤ %%30 → burning (%d/%d)" % [v.can, azami])
		var yanma_sayisi := efektler(kam, "Burning").size()
		v.can_azalt(1); await bekle(0.05)
		dogrula(efektler(kam, "Burning").size() == yanma_sayisi, "can düşmeye devam edince ikinci burning açılmadı")
		kam._vurus_kalan = 0.0
		dogrula(kam.vur() == 0 and kam.vuruyor_mu(), "yanarken vuruş çalışıyor")
		dogrula(kam._hareket_girdisi() == Vector2.ZERO and not kam.yakali_mi(), "yanma hareketi kilitlemiyor")
		await bekle(0.4)
		v.set_hp(v.can + azami); await bekle(0.35)
		dogrula(not kam.yaniyor_mu() and efektler(kam, "Burning").size() == 0, "can dolunca burning söndü ve silindi")
		v.can_azalt(azami - int(floor(azami * 0.30)) - 1); await bekle(0.05)
		dogrula(not kam.yaniyor_mu(), "can %%30'un üstünde (%d/%d) → burning yok" % [v.can, azami])
		v.set_hp(v.azami_can)
		# güçlenme
		kam.guclen(); kam.guclen()
		await bekle(0.05)
		dogrula(efektler(kam, "GuclenmeEfekt").size() == 1, "güçlenme tek efekt (çift tetik birleşti)")
		await bekle(3.0)
		dogrula(efektler(kam, "GuclenmeEfekt").size() == 0, "güçlenme efekti kendini sildi")
		v.kut_ekle(10)
		var harcandi: bool = v.kut_harca(5)
		await bekle(0.05)
		dogrula(harcandi and efektler(kam, "GuclenmeEfekt").size() == 1, "Kut harcama → güçlenme")
		dogrula(not v.kut_harca(9999), "yetmeyen Kut harcanmaz")
		await bekle(3.0)
		v.esya_ekle("Test Eşyası"); await bekle(0.05)
		dogrula(efektler(kam, "GuclenmeEfekt").size() == 1, "lütuf/eşya → güçlenme")
		await bekle(3.0)
		# ölüm
		var basladi := [false]
		var oldu := [false]
		kam.olum_basladi.connect(func(): basladi[0] = true)
		kam.oldu.connect(func(): oldu[0] = true)
		v.can_azalt(azami - 1)
		await bekle(0.05)
		dogrula(kam.yaniyor_mu(), "ölümden önce yanıyor")
		kam._dokunulmaz_kalan = 0.0
		kam.hasar_al(999, kam.global_position + Vector2(5, 0))
		dogrula(v.can == 0, "can 0'ın altına inmedi (%d)" % v.can)
		dogrula(kam.olu and basladi[0] and not oldu[0], "ölüm: önce efekt, oldu henüz yok")
		dogrula(Engine.time_scale < 1.0, "kısa ağır çekim (%.2f)" % Engine.time_scale)
		await process_frame
		dogrula(efektler(kam, "OlumEfekt").size() == 1 and not kam.yaniyor_mu(), "ölüm efekti oynuyor, burning söndü")
		kam._vurus_kalan = 0.0
		dogrula(kam.vur() == 0 and not kam.vuruyor_mu(), "ölüyken vuruş kilitli")
		await bekle(0.6)
		dogrula(is_equal_approx(Engine.time_scale, 1.0), "ağır çekim bitti")
		var t := 0.0
		while not oldu[0] and t < 4.0:
			await bekle(0.1); t += 0.1
		dogrula(oldu[0], "efekt bitince oldu yayınlandı (%.1f sn sonra)" % (t + 0.65))
		dogrula(efektler(kam).size() == 0, "kamda asılı efekt kalmadı")
		v.set_hp(v.can + azami)
		v.set_hp(v.can + 9999)
		dogrula(v.can == v.azami_can, "can azamiyi aşmadı (%d/%d)" % [v.can, v.azami_can])
		dunya.queue_free(); await bekle(0.1)

	print("== Sahne çıkışı efekt ortasında")
	var dunya2 := Node2D.new(); root.add_child(dunya2)
	var kam2: KamOyuncu = (load("res://scenes/erkekkarakter.tscn") as PackedScene).instantiate()
	kam2.savas_acik = true; dunya2.add_child(kam2)
	v.set_hp(v.azami_can); await bekle(0.05)
	v.can_azalt(v.azami_can - 2); await bekle(0.05)
	var d2 := Kormos.new(); d2.position = Vector2(20, 0); dunya2.add_child(d2); await bekle(0.05); d2.set_physics_process(false); d2.set_process(false)
	kam2.bak(false); kam2.vur(); await bekle(0.15)
	kam2.guclen()
	kam2._dokunulmaz_kalan = 0.0; kam2.hasar_al(999)
	await process_frame
	dogrula(Engine.time_scale < 1.0 and efektler(dunya2).size() >= 3, "yanma + vuruş + güçlenme yok, ölüm efekti açık (%d)" % efektler(dunya2).size())
	dunya2.queue_free(); await bekle(0.2)
	dogrula(is_equal_approx(Engine.time_scale, 1.0), "sahne kapanınca ağır çekim sıfırlandı")
	dogrula(efektler(root).size() == 0, "sahne kapanınca efekt kalmadı")

	print("== kat_1: ölüm → Oba akışı")
	v.secili_karakter = "kadin"
	v.set_hp(v.azami_can)
	change_scene_to_file("res://scenes/kat_1.tscn"); await bekle(1.0)
	var s = current_scene
	var k: KamOyuncu = s.kam
	dogrula(k is KamOyuncu and k.has_node("AnimatedSprite2D"), "kat_1'de kam var")
	v.can_azalt(v.azami_can - 1)
	k._dokunulmaz_kalan = 0.0; k.hasar_al(5)
	await bekle(1.0)
	dogrula(current_scene == s, "ölüm efekti sürerken sahne değişmedi")
	var t2 := 0.0
	while current_scene == s and t2 < 8.0:
		await bekle(0.2); t2 += 0.2
	await bekle(0.1)  # sahne değişirken current_scene bir an boştur
	dogrula(current_scene != null and current_scene.scene_file_path.ends_with("bozkir_haritasi.tscn"), "ölüm efekti → Oba (%.1f sn)" % (t2 + 1.0))
	dogrula(v.can == v.azami_can, "Oba'ya dönünce can dolu")
	dogrula(is_equal_approx(Engine.time_scale, 1.0), "zaman ölçeği normal")
	print("SONUC hata=%d" % hata)
	quit(hata)
