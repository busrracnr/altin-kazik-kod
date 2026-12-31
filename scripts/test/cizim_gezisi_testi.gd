extends SceneTree
## Çizim gezisi (SCRUM-32, deneme): duraklar açılır, varlıklar vurulur/düşer/kalkar, kam odadan çıkamaz.
## godot --headless --fixed-fps 60 --path . -s scripts/test/cizim_gezisi_testi.gd

func _dogru(kosul: bool, ad: String) -> void:
	print("  ", "✓ " if kosul else "✗ ", ad)


func _bas(tus: Key) -> void:
	var e := InputEventKey.new()
	e.physical_keycode = tus
	e.keycode = tus
	e.pressed = true
	root.push_input(e)


func _initialize() -> void:
	await process_frame
	change_scene_to_file("res://scenes/deneme/cizim_gezisi.tscn")
	await create_timer(1.0).timeout
	var g: Node = null
	for c in root.get_children():
		if "DURAKLAR" in c:
			g = c
	for i in g.DURAKLAR.size():
		_bas(g.DURAKLAR[i][0])
		await create_timer(1.0).timeout
		_dogru(current_scene != null and current_scene.scene_file_path == g.DURAKLAR[i][2], "durak: " + g.DURAKLAR[i][1])
		if i == 1 or g.DURAKLAR[i][2] == g.ODA:
			await _merdivenleri_cik(g.DURAKLAR[i][1])
		if g.DURAKLAR[i][2] == g.ODA:
			await _oda_dene(g.DURAKLAR[i][1])
			await _yapisma_dene(g.DURAKLAR[i][1])
		if i == 5:
			await _gures_dene()
		if i == 8:
			await _kus_dene()
	_bas(KEY_4)
	await create_timer(1.0).timeout
	var ilk: String = current_scene.oda_yoneticisi.konum
	_bas(KEY_N)
	await create_timer(0.5).timeout
	_dogru(current_scene.oda_yoneticisi.konum != ilk, "N sonraki odayı açar")
	await _gok_dene()
	_bas(KEY_6)
	await create_timer(1.0).timeout
	_bas(KEY_K)
	await create_timer(1.0).timeout
	_dogru(current_scene.kam.scene_file_path.contains("erkek"), "K kamı değiştirir")
	quit()


## Her merdivene alttan, basılı tuşlarla tırmanır: tepeyi aşmalı, basamakta yavaşlamalı.
func _merdivenleri_cik(ad: String) -> void:
	var kam: KamOyuncu = get_first_node_in_group("oyuncu")
	var m: Merdiven = null
	for n in current_scene.get_children():
		if n is Merdiven:
			m = n
	var cikilan := 0
	var yavas := 0
	for b in m.basamaklar:
		# Dört köşe: alt kenar en alttaki iki nokta, üst kenar en üstteki iki nokta.
		var n := Array(b)
		n.sort_custom(func(x, y): return x.y > y.y)
		var alt: Vector2 = (n[0] + n[1]) * 0.5
		var ust: Vector2 = (n[2] + n[3]) * 0.5
		if absf(alt.x - ust.x) > 15.0:  # çapraz merdiven: köşe değil kenar ortası
			alt = (n[0] + (n[1] if n[1].distance_to(n[0]) < n[2].distance_to(n[0]) else n[2])) * 0.5
			ust = b[0] + b[1] + b[2] + b[3] - alt * 2.0
			ust *= 0.5
		kam.global_position = alt + ust.direction_to(alt) * 4.0
		var yon := ust - alt
		var tuslar := ["move_up"]
		if absf(yon.x) > 25.0:
			tuslar.append("move_right" if yon.x > 0.0 else "move_left")
		for t in tuslar:
			Input.action_press(t)
		var yavasladi := false
		for i in 300:
			await physics_frame
			yavasladi = yavasladi or kam.zemin_carpani < 1.0
			if kam.global_position.y < ust.y - 1.0 or (kam.global_position - ust).dot(yon) > 0.0:
				cikilan += 1
				break
		for t in tuslar:
			Input.action_release(t)
		yavas += int(yavasladi)
		await physics_frame
	_dogru(cikilan == m.basamaklar.size() and yavas == cikilan, "%s: %d/%d merdiven tuşlarla çıkılıyor" % [ad, cikilan, m.basamaklar.size()])


## Kam üst üste durduğu varlığı sırtında taşımamalı.
func _yapisma_dene(ad: String) -> void:
	var kam: KamOyuncu = current_scene.kam
	var varliklar := get_nodes_in_group("tarafsizlar")
	var geyik := TarafsizVarlik.new()
	geyik.tur = TarafsizVarlik.Tur.AK_GEYIK
	current_scene._dunya.add_child(geyik)
	varliklar.append(geyik)
	var tasinan: Array[String] = []
	for v in varliklar:
		for y in [0.0, 4.0, 14.0]:
			kam.serbest_birak()
			kam.global_position = Vector2(current_scene.ODALAR["kat3" if ad.begins_with("8") else ["kat2", "kat3", "", "yeralti"][int(ad.left(1)) - 6]]["dogum"]) + Vector2(-60.0, 0.0)
			v.global_position = kam.global_position - Vector2(0.0, y)
			if "_gures_bekle" in v:
				v._gures_bekle = 9.0
			var bas: float = v.global_position.x
			Input.action_press("move_right")
			for i in 45:
				await physics_frame
			Input.action_release("move_right")
			if v.global_position.x - bas > 50.0:
				tasinan.append(str(v.name))
	geyik.queue_free()
	await physics_frame
	_dogru(tasinan.is_empty(), "%s: kam kimseyi sırtında taşımıyor %s" % [ad, tasinan])


func _gures_dene() -> void:
	var kam: KamOyuncu = current_scene.kam
	var kugu: GeziVarligi = null
	for v in get_nodes_in_group("tarafsizlar"):
		if v is GeziVarligi and v.guresci:
			kugu = v
	for vurarak in [false, true]:
		kugu._gures_bekle = 0.0
		kugu.global_position = Vector2(950, 362)
		kam.global_position = Vector2(1070, 362)
		await create_timer(1.0).timeout
		var uzakta := kugu._rakip == null and kugu.global_position.distance_to(Vector2(950, 362)) < 70.0
		kam.global_position = kugu.global_position + Vector2(40, 0)
		await create_timer(0.4).timeout
		var tuttu := kugu._rakip == kam and kugu._gures_gorseli != null and not kam.visible and not kugu.animator.visible and kam.yakali_mi() and absf(absf(kam.global_position.x - kugu.global_position.x) - GeziVarligi.GURES_ARALIGI) < 6.0
		if vurarak:
			for i in 2:
				kam._vurus_kalan = 0.0
				kam.vur()
				await create_timer(0.45).timeout
		else:
			await create_timer(2.4).timeout
		_dogru(uzakta and tuttu and kugu._rakip == null and kam.visible and kugu.animator.visible and not kam.yakali_mi(), "Kuğu Kız uzakta bekliyor, yaklaşınca güreşiyor, " + ("iki vuruşta bırakıyor" if vurarak else "süre bitince bırakıyor"))


## G: altı gök olayının hepsi amblemiyle ve ekran görüntüsüyle açılır, oda değişince silinir.
func _gok_dene() -> void:
	var eksik: Array[String] = []
	for o in GokOlaylari.OLAYLAR:
		_bas(KEY_G)
		await create_timer(0.7).timeout
		var s := current_scene
		var g: GokEtkisi = s.oda_yoneticisi.gok_etkisi
		var kart: BilgiKarti = s.hud.gok_karti
		if g == null or g.ad != o["ad"] or g.gorsel == null or not kart.visible or not kart.amblem.visible or kart.baslik() != o["ad"] or not kart.amblem.is_playing():
			eksik.append(o["ad"])
		if get_nodes_in_group("gok_gorseli").size() != 1:
			eksik.append(o["ad"] + ": eski görüntü kaldı")
		if o["ad"] == "Ülker'in Soğuğu" and (not g._zemin.is_inside_tree() or g._zemin.get_child_count() != 1):
			eksik.append("buz yok")
	_dogru(eksik.is_empty(), "G: altı gök olayı amblemi ve görüntüsüyle açılıyor %s" % [eksik])


func _kus_bul() -> KaraKus:
	for n in get_nodes_in_group("etkilesimli"):
		if n is KaraKus:
			return n
	return null


## Kara Kuş yalnızca kat bitince gelir, düz yere iner; binince kamı Kat 3'e götürür.
func _kus_dene() -> void:
	_bas(KEY_9)
	await create_timer(1.0).timeout
	var kam: KamOyuncu = current_scene.kam
	var sokor: GeziVarligi = null
	for v in get_nodes_in_group("tarafsizlar"):
		if v is GeziVarligi and v.ad == "Kara Sokor":
			sokor = v
	_dogru(_kus_bul() == null, "Kara Kuş kat bitmeden yok")
	kam.global_position = Vector2(230, 720)
	for i in GeziVarligi.VURUS_SAYISI:
		sokor.kamdan_darbe(1, 0, kam.global_position)
	await create_timer(2.5).timeout
	var kus := _kus_bul()
	var erken: bool = kus != null and not kus.bekliyor
	_bas(KEY_E)
	_dogru(erken and kus.binici == null, "Kara Kuş kat bitince geliyor, inmeden binilmiyor")
	await create_timer(2.0).timeout
	var oda: Dictionary = current_scene.ODALAR["yeralti"]
	var engeller: Array[PackedVector2Array] = []
	for e in oda["engel"]:
		engeller.append(current_scene._noktalar(e))
	_dogru(kus.bekliyor and KaraKus.inilir_mi(kus.position, current_scene._noktalar(oda["kenar"]), engeller) and sokor._yatis > 100.0, "Kara Kuş düz yere iniyor, Kara Sokor yerde kalıyor")
	kam.global_position = kus.global_position + Vector2(-200, 0)
	await physics_frame
	_bas(KEY_E)
	var uzakta := kus.binici == null
	kam.global_position = kus.global_position + Vector2(-40, 0)
	await physics_frame
	_bas(KEY_E)
	_dogru(uzakta and kus.binici == kam and not kam.visible, "Kara Kuş'a yalnızca yanında E ile biniliyor")
	await create_timer(2.5).timeout
	var u := current_scene
	_dogru(u.scene_file_path.ends_with("kus_yukselisi.tscn"), "Kara Kuş yükseliş sahnesine çıkarıyor")
	await create_timer(7.0).timeout
	var takildi: float = u.ilerleme
	_dogru(u._ac and takildi < 0.3, "Yükseliş: et verilmeyince kuş yavaşlıyor")
	for i in 60:
		if not is_instance_valid(u) or current_scene != u:
			break
		_bas(KEY_E)
		await create_timer(0.5).timeout
		if is_instance_valid(u) and u.bitti:
			_dogru(u.verilen == 3 and u._etler.is_empty(), "Yükseliş: iki et, sonra kamın kendi eti")
			break
	await create_timer(1.5).timeout
	kam = current_scene.kam
	_dogru(current_scene.secili == "kat3" and not kam.visible, "Yükseliş Kat 3'e varıyor, kam kuşun sırtında")
	await create_timer(6.0).timeout
	var once := kam.global_position
	Input.action_press("move_left")
	await create_timer(0.5).timeout
	Input.action_release("move_left")
	_dogru(kam.visible and once.x - kam.global_position.x > 20.0 and _kus_bul() == null, "Kuş kamı bırakıp gidiyor, kam Kat 3'te yürüyor")


func _oda_dene(ad: String) -> void:
	var s = current_scene
	var kenar := PackedVector2Array()
	for p in s.find_children("*", "CollisionPolygon2D", true, false):
		if p.build_mode == CollisionPolygon2D.BUILD_SEGMENTS:
			kenar = p.polygon
	var varliklar := get_nodes_in_group("tarafsizlar")
	var icerde := true
	for v in varliklar:
		icerde = icerde and Geometry2D.is_point_in_polygon(v.position, kenar)
	_dogru(varliklar.size() > 0 and icerde, "%s: %d varlık odanın içinde" % [ad, varliklar.size()])
	var disari := false
	for yon in ["move_left", "move_up", "move_right", "move_down"]:
		Input.action_press(yon)
		for i in 240:
			await physics_frame
			disari = disari or not Geometry2D.is_point_in_polygon(s.kam.position, kenar)
		Input.action_release(yon)
	_dogru(not disari, ad + ": kam duvardan çıkmaz")
	var yatan := 0
	for v in varliklar:
		s.kam.global_position = v.global_position + Vector2(10, 0)
		var once: int = v._darbe
		s.kam._vurus_kalan = 0.0
		s.kam.yone_bak(v.global_position - s.kam.global_position)
		s.kam.vur()
		await create_timer(0.45).timeout
		var vuruldu: bool = v._darbe > once or v._yatis > 0.0
		for i in 5:
			v.kamdan_darbe(1, 0, s.kam.global_position)
		if vuruldu and v._yatis > 0.0 and v.animator.calan_durum() == "death":
			yatan += 1
	_dogru(yatan == varliklar.size(), "%s: vurulan %d varlık düşer" % [ad, yatan])
	await create_timer(3.6).timeout
	var kalkan := varliklar.filter(func(v): return v.dirilir == (v._yatis <= 0.0 and v.animator.calan_durum() != "death")).size()
	_dogru(kalkan == varliklar.size(), ad + ": hepsi yeniden kalkar (katı bitiren yerde kalır)")
