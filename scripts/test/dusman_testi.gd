extends SceneTree
## SCRUM-25 otomatik testi. Godot'u açmadan çalıştır:
##     godot --headless --path . -s res://scripts/test/dusman_testi.gd
## Hepsi geçerse "TÜM TESTLER GEÇTİ" yazar ve 0 ile çıkar.

var _hata := 0


func _initialize() -> void:
	await process_frame
	await _test_hasar_ve_geri_itilme()
	await _test_dokunulmazlik()
	_test_silah_carpani()
	await _test_olum_ve_kut()
	await _test_kut_toplama()
	if _hata == 0:
		print("TÜM TESTLER GEÇTİ")
	else:
		printerr("%d TEST BAŞARISIZ" % _hata)
	quit(1 if _hata else 0)


func _dogrula(kosul: bool, mesaj: String) -> void:
	if kosul:
		print("  ✓ ", mesaj)
	else:
		_hata += 1
		printerr("  ✗ ", mesaj)


func _dusman_yap(can := 10, kut := 3) -> Dusman:
	var d := Dusman.new()
	d.azami_can = can
	d.kut_miktari = kut
	d.dokunulmazlik_suresi = 0.0
	var sekil := CollisionShape2D.new()
	sekil.shape = CircleShape2D.new()
	d.add_child(sekil)
	root.add_child(d)
	return d


func _temizle() -> void:
	for c in root.get_children():
		c.free()


func _test_hasar_ve_geri_itilme() -> void:
	print("Hasar ve geri itilme")
	var d := _dusman_yap(10)
	d.position = Vector2(100, 100)
	var sinyal := []
	d.hasar_aldi.connect(func(m, k): sinyal.append([m, k]))
	d.hasar_al(4, Vector2(50, 100))  # soldan vuruldu → sağa itilmeli
	_dogrula(d.can == 6, "can 10 → 6")
	_dogrula(sinyal == [[4, 6]], "hasar_aldi sinyali (4, 6)")
	await physics_frame
	await physics_frame
	_dogrula(d.position.x > 100.0, "sağa geri itildi (x=%.1f)" % d.position.x)
	d.hasar_al(0, Vector2.ZERO)
	d.hasar_al(-3, Vector2.ZERO)
	_dogrula(d.can == 6, "0 ve negatif hasar yok sayılır")
	_temizle()


func _test_dokunulmazlik() -> void:
	print("Dokunulmazlık")
	var d := _dusman_yap(10)
	d.dokunulmazlik_suresi = 0.5
	d.hasar_al(2, Vector2.ZERO)
	d.hasar_al(2, Vector2.ZERO)
	_dogrula(d.can == 8, "aynı anda ikinci darbe yok sayılır")
	_temizle()


func _test_silah_carpani() -> void:
	print("Silah çarpanı")
	var d := Dusman.new()
	d.tur = Dusman.Tur.CANAVAR
	_dogrula(d.silah_carpani(Dusman.Malzeme.DEMIR) == 1.5, "Demir → Canavar ×1.5")
	_dogrula(d.silah_carpani(Dusman.Malzeme.GUMUS) == 1.0, "Gümüş → Canavar ×1.0")
	d.tur = Dusman.Tur.UCAN
	_dogrula(d.silah_carpani(Dusman.Malzeme.BAKIR) == 1.5, "Bakır → Uçan ×1.5")
	d.tur = Dusman.Tur.RUH
	_dogrula(d.silah_carpani(Dusman.Malzeme.GUMUS) == 1.5, "Gümüş → Ruh ×1.5")
	_dogrula(d.silah_carpani(Dusman.Malzeme.DEMIR) == 1.0, "Demir → Ruh ×1.0")
	d.free()


func _test_olum_ve_kut() -> void:
	print("Ölüm ve Kut düşürme")
	var d := _dusman_yap(5, 11)
	var olen := []
	d.oldu.connect(func(x): olen.append(x))
	d.hasar_al(99, Vector2.ZERO)
	_dogrula(d.olu and d.can == 0, "can 0, olu = true")
	_dogrula(olen.size() == 1, "oldu sinyali bir kez")
	d.hasar_al(5, Vector2.ZERO)
	_dogrula(olen.size() == 1, "ölüyken yeni darbe sinyal üretmez")
	await process_frame
	await process_frame
	var kutlar := root.get_children().filter(func(c): return c is Kut)
	var toplam := 0
	for k in kutlar:
		toplam += k.miktar
	_dogrula(kutlar.size() == 8, "11 Kut en çok 8 parçaya bölündü (%d)" % kutlar.size())
	_dogrula(toplam == 11, "parçaların toplamı 11 (%d)" % toplam)
	_dogrula(not is_instance_valid(d), "düşman sahneden silindi")
	_temizle()


class _SahteOyuncu extends CharacterBody2D:
	var kut := 0
	func kut_topla(m: int) -> void:
		kut += m


func _test_kut_toplama() -> void:
	print("Kut toplama")
	var o := _SahteOyuncu.new()
	o.add_to_group("oyuncu")
	o.collision_layer = 1
	var sekil := CollisionShape2D.new()
	sekil.shape = CircleShape2D.new()
	o.add_child(sekil)
	o.position = Vector2(30, 0)
	root.add_child(o)
	var k: Kut = load("res://scenes/toplanabilir/kut.tscn").instantiate()
	k.miktar = 3
	root.add_child(k)
	for i in 90:  # ~1.5 sn
		await physics_frame
	_dogrula(o.kut == 3, "oyuncu 3 Kut topladı (%d)" % o.kut)
	_dogrula(not is_instance_valid(k), "Kut toplanınca silindi")
	_temizle()
