extends SceneTree
## Can barı renkleri, ekrana yazılan etkiler ve suda sönen ateş.
## godot --headless --path . -s res://scripts/test/durum_testi.gd


func _initialize() -> void:
	await process_frame
	var v := root.get_node("OyunVerisi")
	v.kayit_yolu = "user://durum_testi.save"
	v.secili_karakter = "Kadın Kam"
	change_scene_to_file("res://scenes/kat_1.tscn")
	await create_timer(1.0).timeout
	var s := current_scene
	if s.yazgi_karti.acik_mi():
		s.yazgi_karti.kapat()
	var kam: KamOyuncu = s.kam
	kam._dokunulmaz_kalan = 60.0
	await create_timer(0.5).timeout
	var dusmanlar := get_nodes_in_group("dusmanlar")
	_dogru(not dusmanlar.is_empty() and dusmanlar.all(func(d: Node) -> bool: return d.get_node("CanBari").renk() == CanBari.YARATIK), "%d yaratığın can barı kırmızı" % dusmanlar.size())
	var t := TarafsizVarlik.new()
	t.position = kam.position + Vector2(60, 0)
	s.dunya.add_child(t)
	await process_frame
	_dogru(t.get_node("CanBari").renk() == (CanBari.YARATIK if t.saldirgan else CanBari.TARAFSIZ), "tarafsızın can barı gri")
	_dogru(kam.durumlar().is_empty(), "etki yokken yazı yok")
	kam.yakalan(1.0)
	kam.kontrolleri_ters_cevir(1.0)
	kam.kabus_gor(1.0)
	_dogru(_adlar(kam) == ["YAKALANDIN!", "KONTROLLER TERS!", "KÂBUS!"], "etkiler yazılıyor: %s" % [_adlar(kam)])
	await create_timer(1.2).timeout
	_dogru(_adlar(kam).is_empty(), "süre bitince yazı siliniyor")
	# Dost tilki: kamdan zayıf ve seyrek vurur
	var tilki := KaraTilki.new()
	tilki.position = kam.position + Vector2(-60, 0)
	s.dunya.add_child(tilki)
	tilki.dost_ol()
	await process_frame
	var tilki_gucu := tilki.dost_hasari / tilki.dost_saldiri_bekleme
	_dogru(tilki.get_node("CanBari").renk() == CanBari.DOST and tilki_gucu < 0.25 * kam.vurus_hasari / kam.vurus_bekleme, "dost tilki saniyede %.1f, kam %.1f vuruyor" % [tilki_gucu, kam.vurus_hasari / kam.vurus_bekleme])
	tilki.queue_free()
	# Ateş ve su
	for d in get_nodes_in_group("dusmanlar"):
		d.queue_free()
	var dere := Dere.new()
	dere.ad = "nehir"
	s.dunya.add_child(dere)
	var su := Vector2(370, 242) * dere.olcek
	var kara := kam.global_position
	v.can = 2
	kam._can_durumu()
	_dogru(kam.yaniyor_mu(), "can azalınca yanıyor")
	kam.global_position = su
	await create_timer(0.1).timeout
	_dogru(dere.suda_mi(kam.global_position) and not kam.yaniyor_mu(), "suya girince ateş sönüyor")
	_dogru(_adlar(kam) == ["YAVAŞLADIN", "ATEŞ SÖNDÜ"], "suda yazılanlar: %s" % [_adlar(kam)])
	kam.global_position = kara
	await create_timer(1.8).timeout
	kam._can_durumu()
	_dogru(not kam.yaniyor_mu() and _adlar(kam).is_empty(), "sudan çıkınca yeniden yanmıyor")
	v.can = v.azami_can
	kam._can_durumu()
	v.can = 2
	kam._can_durumu()
	_dogru(kam.yaniyor_mu(), "iyileşip yeniden düşünce yine yanıyor")
	quit()


func _adlar(kam: KamOyuncu) -> Array:
	return kam.durumlar().map(func(d: Dictionary) -> String: return d["ad"])


func _dogru(kosul: bool, ad: String) -> void:
	print("  ", "✓ " if kosul else "✗ ", ad)
