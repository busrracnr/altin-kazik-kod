extends SceneTree
## Büyütülen canavarlar: görsel boy, çarpışma dairesi, ayak hizası, temas menzili, doğuş boşluğu.
## Çalıştırma: godot --headless --fixed-fps 60 --path . -s res://scripts/test/canavar_boyut_testi.gd
const TURLER := ["kormos", "kara_tilki", "kizil_albis", "sari_albis", "kara_albis", "gok_kurdu", "kiyand"]
var hata := 0


func d(k: bool, m: String) -> void:
	print(("  ✓ " if k else "  ✗ ") + m)
	if not k:
		hata += 1


func _initialize() -> void:
	await process_frame
	var v = root.get_node("OyunVerisi")
	change_scene_to_file("res://scenes/kat_1.tscn")
	await create_timer(0.6).timeout
	var s = current_scene
	var oy: OdaYoneticisi = s.oda_yoneticisi
	oy._savas = false
	oy._odayi_temizle()
	for tur in TURLER:
		var ham := OdaYoneticisi.dusman_olustur(tur)
		var yaricap := ham.carpisma_yaricapi
		var e := OdaYoneticisi.dusman_olustur(tur)
		e.alan = oy.alan
		e.position = Vector2(700, 480)
		oy._ekle(e)
		e.set_physics_process(false)
		await process_frame
		var c := e.visual_scale_multiplier
		var daire: CircleShape2D = e.get_node("CollisionShape2D").shape
		var a := e.animator
		var kareler := a.sprite_frames
		var olcek := a.scale.x
		# Kare içindeki ayak satırı ekranda düğümün orijinine düşmeli.
		var boy_kare := kareler.get_frame_texture(a.animation, 0).get_height()
		var ayak := (a.offset.y + float(kareler.get_meta("ayak_piksel")) - boy_kare * 0.5) * olcek + a.position.y
		var oran := e.gorunen_boy() / ham.gorsel_yukseklik
		var buyudu := is_equal_approx(oran, 1.0) if tur == "kiyand" else oran > 1.45 and oran < 1.9
		var keskin: bool = a.texture_filter == CanvasItem.TEXTURE_FILTER_NEAREST and (olcek < 1.0 or is_zero_approx(fposmod(olcek * 4.0 + 0.001, 1.0) - 0.001))
		d(buyudu and is_equal_approx(daire.radius, yaricap * c) and absf(ayak) < 0.01 and a.scale.x == a.scale.y and e.scale == Vector2.ONE,
			"%s: boy %.0f → %.0f, çarpışma r %.1f → %.1f, ayak sapması %.2f" % [tur, ham.gorsel_yukseklik, e.gorunen_boy(), yaricap, daire.radius, ayak])
		d(keskin, "%s: nearest, piksel katı %.2f" % [tur, olcek])
		d(e.temas_mesafesi >= daire.radius + 8.0 or tur == "kiyand", "%s: kama dayandığında vurabilir (menzil %.1f)" % [tur, e.temas_mesafesi])
		ham.free()
		e.free()
	print("== Doğuşta duvara gömülme")
	var kotu := 0
	var say := 0
	for id in oy.harita:
		if not oy.harita[id].has("dalgalar"):
			continue
		oy.oda_baslat(id)
		for i in oy.harita[id]["dalgalar"].size():
			for x in get_nodes_in_group("dusmanlar"):
				x.free()
			oy.dalga = i
			oy._siradaki.clear()
			oy._dalga_baslat()
			for x in get_nodes_in_group("dusmanlar"):
				say += 1
				if oy.alan.bosluk(x.global_position) < x.carpisma_yaricapi - 0.5:
					kotu += 1
					print("    ", id, " ", x.gorunen_ad, " ", x.global_position, " boşluk ", oy.alan.bosluk(x.global_position))
	d(kotu == 0, "%d doğuşun hepsi duvar ve ağaçtan açıkta" % say)
	print("== Kovalama: canavar kama ulaşıyor mu?")
	for id in ["koru", "gecit", "nehir", "yuva"]:
		for yer in [OdaYoneticisi.CIKIS, OdaYoneticisi.CIKIS_SOL, OdaYoneticisi.CIKIS_PATIKA, Kat1Haritasi.NIS_SOL, OdaYoneticisi.CIKIS_GERI]:
			oy.oda_baslat(id)
			oy._savas = false
			for x in get_nodes_in_group("dusmanlar"):
				x.free()
			s.kam.global_position = oy.dunyaya(yer)
			var e := KaraAlbis.new()
			e.alan = oy.alan
			e.position = oy.dunyaya(Vector2(290, 225))
			oy._ekle(e)
			e.agir_darbe_menzili = 0.0
			var t := 0.0
			while e.global_position.distance_to(s.kam.global_position) > 26.0 and t < 25.0:
				v.set_hp(v.azami_can)
				await physics_frame
				t += 1.0 / 60.0
			if t >= 25.0:
				d(false, "%s: %s noktasına ulaşamadı (%s'de kaldı)" % [id, yer, e.global_position.round()])
	d(true, "20 kovalama denendi")
	print("SONUC: %s (%d hata)" % ["GEÇTİ" if hata == 0 else "BAŞARISIZ", hata])
	quit(1 if hata else 0)
