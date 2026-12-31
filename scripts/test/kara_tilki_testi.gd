extends SceneTree
## Kara Tilki hareket ölçümü: takılma, yön titremesi, sınır dışı, It Yılı dostluğu.
## Çalıştırma: godot --headless --fixed-fps 60 --path . -s res://scripts/test/kara_tilki_testi.gd
const SURE := 20.0
var hata := 0
var v
var s
var oy
var kam


func d(k: bool, m: String) -> void:
	print(("  ✓ " if k else "  ✗ ") + m)
	if not k:
		hata += 1


func bekle(t: float) -> void:
	await create_timer(t).timeout


func bosalt() -> void:
	oy._savas = false
	oy._odayi_temizle()
	await bekle(0.1)


func tilki_koy(p: Vector2) -> KaraTilki:
	var t := KaraTilki.new()
	t.azami_can = 1000
	if "alan" in t:
		t.alan = oy.alan
	t.position = p
	oy._ekle(t)
	return t


## kam_yolu(t): kamın o andaki yeri. Dönen: takılma sn, ters dönüş/sn, alan dışı kare, tekrar için iz.
func kos(tilki_yeri: Vector2, tuzaklar: Array, kam_yolu: Callable) -> Dictionary:
	await bosalt()
	for p in tuzaklar:
		var tz := Tuzak.new()
		tz.position = p
		oy._ekle(tz)
	kam.global_position = kam_yolu.call(0.0)
	await physics_frame
	await physics_frame
	var t := tilki_koy(tilki_yeri)
	var arena: PackedVector2Array = s.get_node("ArenaSiniri/Kenar").polygon
	var son: Vector2 = t.global_position
	var eski_yon: String = t.animator.yon
	var onceki_yon := ""
	var donus := 0
	var takili := 0.0
	var disari := 0
	var bozuk := false
	var son_donus := -1.0
	var pencere: Array[Vector2] = []
	for i in int(SURE * 60):
		v.set_hp(v.azami_can)
		kam.global_position = kam_yolu.call(i / 60.0)
		await physics_frame
		bozuk = bozuk or not t.global_position.is_finite() or not t.velocity.is_finite()
		if t.animator.yon != eski_yon:
			# 0,25 sn içinde aynı yöne geri dönüş (sağ → sol → sağ) = titreme
			if t.animator.yon == onceki_yon and i / 60.0 - son_donus < 0.25:
				donus += 1
			son_donus = i / 60.0
			onceki_yon = eski_yon
			eski_yon = t.animator.yon
		pencere.append(t.global_position)
		if pencere.size() > 30:
			pencere.pop_front()
			# Yarım saniyedir gitmek istiyor ama yerinde sayıyor.
			if t.velocity.length() > 40.0 and pencere[0].distance_to(pencere[29]) < 6.0:
				takili += 1.0 / 60.0
		if not Geometry2D.is_point_in_polygon(t.global_position, arena):
			disari += 1
		son = t.global_position
	return {"takili": takili, "titreme": donus / SURE, "disari": disari, "bozuk": bozuk, "son": son}


func _initialize() -> void:
	await process_frame
	v = root.get_node("OyunVerisi")
	change_scene_to_file("res://scenes/kat_1.tscn")
	await bekle(0.6)
	s = current_scene
	oy = s.oda_yoneticisi
	kam = s.kam
	kam.set_physics_process(false)  # kam burada yalnızca hedef: yeri tam olarak verilen yer
	var tz := [Vector2(500, 520), Vector2(830, 500)]
	var senaryolar := {
		"kam uzakta sabit (mesafe sınırı)": [Vector2(560, 480), [], func(_t): return Vector2(700, 480)],
		"kam yaklaşıyor, tuzak yakında": [Vector2(560, 500), tz, func(t): return Vector2(640 + 20 * sin(t), 470)],
		"kam ile tilki aynı noktada": [Vector2(700, 480), [], func(_t): return Vector2(700, 480)],
		"sol köşeye sıkışma": [Vector2(230, 470), [], func(t): return Vector2(290 + 10 * sin(t), 470)],
		"kam tuzağın üstünde": [Vector2(560, 520), tz, func(_t): return tz[0]],
		"dolaşan kam": [Vector2(800, 450), tz, func(t): return Vector2(580 + 250 * cos(t * 0.5), 480 + 50 * sin(t * 0.8))],
	}
	for ad in senaryolar:
		var a: Array = senaryolar[ad]
		var r: Dictionary = await kos(a[0], a[1], a[2])
		d(r["takili"] < 1.0 and r["titreme"] < 0.5 and r["disari"] == 0 and not r["bozuk"],
			"%s: takılı %.1f sn, titreme %.1f/sn, alan dışı %d kare" % [ad, r["takili"], r["titreme"], r["disari"]])
	var x: Array = senaryolar["dolaşan kam"]
	# Kamın gövdesi kapalı: iki gövdenin çarpışma sırası karardan bağımsız 1-3 px oynatır.
	var katman: int = kam.collision_layer
	kam.collision_layer = 0
	var bir: Dictionary = await kos(x[0], x[1], x[2])
	var iki: Dictionary = await kos(x[0], x[1], x[2])
	d(bir["son"].distance_to(iki["son"]) < 1.0, "aynı girdi aynı yolu verir")
	kam.collision_layer = katman

	print("== Harita odalarında tilki")
	for id in ["gecit", "yuva", "nehir"]:
		oy.oda_baslat(id)
		oy._savas = false
		for eski in get_nodes_in_group("dusmanlar"):
			eski.remove_from_group("dusmanlar")
			eski.queue_free()
		var t2 := tilki_koy(oy.alan.icine_al(Vector2(800, 460), 9.0))
		var iz := {}
		var takili := 0
		var pencere: Array[Vector2] = []
		for i in 900:
			v.set_hp(v.azami_can)
			var a := i / 60.0
			kam.global_position = Vector2(580 + 270 * cos(a * 0.6), 470 + 60 * sin(a * 0.9))
			await physics_frame
			pencere.append(t2.global_position)
			iz[Vector2i(t2.global_position / 40.0)] = true
			if pencere.size() > 30:
				pencere.pop_front()
				if t2.velocity.length() > 40.0 and pencere[0].distance_to(pencere[29]) < 6.0:
					takili += 1
		d(takili < 30 and oy.alan.bosluk(t2.global_position) > 0.0, "%s: takılı %.1f sn, %d ayrı bölge gezdi" % [id, takili / 60.0, iz.size()])
	print("== İt Yılı")
	v.yazgi_secildi = true
	v.secilen_takvim_yili = v.YIL_IT
	await bosalt()
	kam.global_position = Vector2(700, 480)
	var t := tilki_koy(Vector2(740, 480))
	await bekle(0.2)
	t.can = 100
	await bekle(0.2)
	d(t.yarali and t.animator.kilit == "crouch", "can azalınca çöktü")
	t.sersemlet(0.3)
	await bekle(0.6)
	d(t.animator.kilit == "crouch", "sersemleme bitince de çökük kalır")
	d(oy.kalan_dusman() == 0, "çöken tilki dalgayı kilitlemez")
	kam.global_position = t.global_position + Vector2(-14, 0)
	await bekle(0.05)
	kam.etkiles()
	await bekle(0.2)
	d(t.dost and t.animator.kilit == "" and is_zero_approx(t.gorsel.rotation), "E ile dost oldu, animasyon kilidi açıldı")
	kam.global_position = Vector2(400, 500)
	await bekle(5.0)
	d(t.global_position.distance_to(kam.global_position) < 60.0, "dost tilki kamı izliyor (%.0f px)" % t.global_position.distance_to(kam.global_position))
	print("SONUC: %s (%d hata)" % ["GEÇTİ" if hata == 0 else "BAŞARISIZ", hata])
	quit(1 if hata else 0)
