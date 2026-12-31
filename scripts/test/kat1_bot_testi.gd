extends SceneTree
## Kat 1'i baştan sona oynayan bot: dalgalar takılmadan ilerliyor mu, kat kaç dakika sürüyor?
## Çalıştırma: godot --headless --fixed-fps 60 --path . -s res://scripts/test/kat1_bot_testi.gd -- [tohum] [ölümsüz: 0/1] [yıl, -1: yok] [vur: hiç kaçmaz]
## --fixed-fps 60: adım gerçek oyundaki gibi 1/60 sn kalır, oyun beklemeden hızlı akar.
## Bot insan temposunda vurur (vurus_arasi), vurduktan sonra bazen çekilir, seçimlerde bekler.
const HUCRE := 12.0
var vurus_arasi := 0.55
var secim_bekleme := 5.0
var v
var s
var oy: OdaYoneticisi
var kam: KamOyuncu
var izgara := AStarGrid2D.new()
var izgara_oda := ""
var sure := 0.0
var oda_suresi := 0.0
var bekleme := 0.0
var cekil := 0.0
var vur_kalan := 0.0
var alinan := 0
var boss_hasari := 0
var saplanma := 0
var son_oda := ""
var satirlar: Array[String] = []
var olumsuz := false
var kacar := true
var bitti := false
var kapi_dali := -1


func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	seed(int(a[0]) if a.size() > 0 else 1)
	olumsuz = a.size() > 1 and a[1] == "1"
	kacar = not (a.size() > 3 and a[3] == "vur")
	await process_frame
	v = root.get_node("OyunVerisi")
	v.can = v.base_max_hp
	if a.size() > 2 and int(a[2]) >= 0:
		v.yazgi_secildi = true
		v.secilen_takvim_yili = int(a[2])
		if OS.has_environment("BOT_YILDIZ"):  # ör. "Ülker,3": takımyıldız, ay evresi
			var g := OS.get_environment("BOT_YILDIZ").split(",")
			v.aktif_takimyildiz = g[0]
			v.secilen_ay_evresi = int(g[1])
	# Oyundaki gibi karışık harita ve ödüller; BOT_AGAC: ağaçta yanan yıldızlar ("hepsi" ya da "a,b").
	v.harita_karisik = not OS.has_environment("BOT_SABIT")
	if OS.has_environment("BOT_AGAC"):
		var agac := OS.get_environment("BOT_AGAC")
		v.yildizlar.assign(GokHaritasi.YILDIZLAR.keys() if agac == "hepsi" else Array(agac.split(",")))
	change_scene_to_file("res://scenes/kat_1.tscn")
	await create_timer(0.8).timeout
	s = current_scene
	oy = s.oda_yoneticisi
	kam = s.kam
	if s.yazgi_karti.acik_mi():
		s.yazgi_karti.kapat()
	kam.hasar_aldi.connect(func(m, _k):
		alinan += m
		if oy.oda_tipi() == OdaYoneticisi.Tip.BOSS: boss_hasari += m)
	physics_frame.connect(_adim)


func _bitir(sonuc: String) -> void:
	if bitti:
		return
	bitti = true
	satirlar.append("%s:%.0f" % [son_oda, oda_suresi])
	print("BOT %s · %.1f dk · alınan hasar %d (boss %d) · saplanma %d · can %d/%d · kut %d · eşya %d · odalar(sn) %s" % [
		sonuc, sure / 60.0, alinan, boss_hasari, saplanma, v.can, v.azami_can, v.kut, SavasEtkileri.LISTE.keys().filter(func(e): return v.esya_var_mi(e)).size(), " ".join(satirlar)])
	quit(0 if sonuc != "TAKILDI" else 1)


func _adim() -> void:
	if bitti or s == null or not is_instance_valid(s) or not s.is_inside_tree() or oy.sira < 0:
		return
	var delta := 1.0 / Engine.physics_ticks_per_second
	sure += delta
	if oy.konum != son_oda:
		if son_oda != "":
			satirlar.append("%s:%.0f" % [son_oda, oda_suresi])
		son_oda = oy.konum
		oda_suresi = 0.0
		kapi_dali = -1
	oda_suresi += delta
	if olumsuz and v.can < v.azami_can * 0.5:
		v.can = v.azami_can
	if kam.olu:
		_bitir("ÖLDÜ (oda %d)" % (oy.sira + 1))
		return
	if oda_suresi > 240.0:
		print("  takılan oda %d dalga %d kalan %d kam %s: %s" % [oy.sira + 1, oy.dalga + 1, oy.kalan_dusman(), kam.global_position,
			get_nodes_in_group("dusmanlar").map(func(d): return [d.gorunen_ad, d.global_position.round(), d.can])])
		_bitir("TAKILDI")
		return
	if s.secim_paneli.acik_mi():
		_yuru(Vector2.ZERO)
		bekleme += delta
		if bekleme > secim_bekleme:
			bekleme = 0.0
			var adet: int = s.secim_paneli._secenekler.size()
			if oy.oda_tipi() == OdaYoneticisi.Tip.LUU:
				s.secim_paneli.sec(adet - 1)
			for i in 12:
				if s.secim_paneli.acik_mi():
					s.secim_paneli.sec(randi() % adet)
		return
	vur_kalan -= delta
	cekil -= delta
	if oy.temiz:
		if oy.oda_tipi() == OdaYoneticisi.Tip.BOSS and oy.kapi_acik_mi():
			_bitir("KAT BİTTİ")
			return
		if oy.kapi_acik_mi() and not oy._geciliyor and _cali_kes():
			return
		if oy.kapi_acik_mi() and not oy._geciliyor:
			if kapi_dali < 0:
				var acik := oy.kapilar.filter(func(k): return k.acik_mi() and (k.dal != OdaYoneticisi.DAL_GERI or oy.komsular(oy.konum).is_empty()))
				if oy.konum == "gecit" and oy.ziyaret.has("kovuk"):
					acik = acik.filter(func(k): return k.dal != OdaYoneticisi.DAL_PATIKA)
				kapi_dali = acik.pick_random().dal
			_git(oy.dunyaya([OdaYoneticisi.CIKIS, OdaYoneticisi.CIKIS_SOL, OdaYoneticisi.CIKIS_PATIKA, OdaYoneticisi.CIKIS_GERI][kapi_dali]))
		else:
			_yuru(Vector2.ZERO)
		return
	if oy.kiyand != null and is_instance_valid(oy.kiyand) and not oy.kiyand.olu:
		_boss(oy.kiyand)
		return
	var hedef: Node2D = null
	for d in get_nodes_in_group("dusmanlar"):
		if d is Dusman and not d.olu and (hedef == null or d.global_position.distance_to(kam.global_position) < hedef.global_position.distance_to(kam.global_position)):
			hedef = d
	if hedef == null:
		var n := get_nodes_in_group("etkilesimli")
		if not n.is_empty() and not oy._savas:
			if n[0].global_position.distance_to(kam.global_position) < 28.0:
				kam.etkiles()
			else:
				_git(n[0].global_position)
		else:
			_yuru(Vector2.ZERO)
		return
	_dovus(hedef)


## Oda temizken canı eksikse önce düşen küreleri toplar, sonra en yakın çalıyı keser.
func _cali_kes() -> bool:
	if v.can > v.azami_can - 2 or oda_suresi > 150.0:
		return false
	var hedef: Node2D = null
	for k in get_nodes_in_group("oda_icerigi"):
		if k is CanKuresi and (hedef == null or _uzaklik(k) < _uzaklik(hedef)):
			hedef = k
	if hedef != null:
		_git(hedef.global_position)
		return true
	for c in oy.calilar:
		if not c.kesik and (hedef == null or _uzaklik(c) < _uzaklik(hedef)):
			hedef = c
	if hedef == null:
		return false
	if _uzaklik(hedef) < 26.0:
		_yuru(kam.global_position.direction_to(hedef.global_position))
		if vur_kalan <= 0.0:
			vur_kalan = vurus_arasi
			kam.yone_bak(hedef.global_position - kam.global_position)
			kam.vur()
	else:
		_git(hedef.global_position)
	return true


func _uzaklik(n: Node2D) -> float:
	return n.global_position.distance_to(kam.global_position)


func _dovus(hedef: Node2D) -> void:
	if _hamleden_kac():
		return
	var m := hedef.global_position.distance_to(kam.global_position)
	if m < 27.0 and vur_kalan <= 0.0:
		vur_kalan = vurus_arasi
		kam.yone_bak(hedef.global_position - kam.global_position)
		kam.vur()
		if kacar and randf() < 0.4:
			cekil = 0.35
	if cekil > 0.0:
		_yuru(hedef.global_position.direction_to(kam.global_position))
	elif m > 20.0:
		_git(hedef.global_position)
	else:
		_yuru(Vector2.ZERO)


## kacar: hamle görününce yana / geriye atılır (tepki süresi 0,2 sn). Kapalıysa yerinde vurup durur.
func _hamleden_kac() -> bool:
	if not kacar:
		return false
	for d in get_nodes_in_group("dusmanlar"):
		if d is EnemyBase and d.hamlede_mi() and d._hamle_kalan < d.saldiri_hazirligi - 0.2 and d.global_position.distance_to(kam.global_position) < d._hamle_menzili + 16.0:
			_yuru(d.global_position.direction_to(kam.global_position))
			if kam.atilma_hazirligi() >= 1.0:
				kam.atil()
			cekil = maxf(cekil, 0.15)
			return true
	return false


## Hücumda ağacı arkasına alır, son anda yana kaçar; saplanınca vurur.
func _boss(k: Kiyand) -> void:
	if not k.boynuz_saplandi.is_connected(_saplandi):
		k.boynuz_saplandi.connect(_saplandi)
	match k.durum:
		Kiyand.Durum.HAZIRLIK, Kiyand.Durum.HUCUM:
			var yon := k.agac.global_position.direction_to(k.global_position)
			var on := k.agac.global_position + yon * 62.0
			if k.durum == Kiyand.Durum.HUCUM and k.global_position.distance_to(kam.global_position) < 95.0:
				_yuru(yon.orthogonal())
			elif kam.global_position.distance_to(on) > 8.0:
				_git(on)
			else:
				_yuru(Vector2.ZERO)
		Kiyand.Durum.YEM:
			if k.global_position.distance_to(k.geyik.global_position) < 40.0:
				_dovus(k)
			else:
				_git(k.global_position + Vector2(40, 10))
		_:
			_dovus(k)


func _saplandi() -> void:
	saplanma += 1


func _git(hedef: Vector2) -> void:
	if izgara_oda != oy.konum:
		_izgarayi_kur()
	var bas := _hucre(kam.global_position)
	var son := _hucre(hedef)
	var yol := izgara.get_point_path(bas, son, true)
	var nokta := hedef
	if yol.size() > 2:
		nokta = yol[2]
	elif yol.size() > 1 and kam.global_position.distance_to(hedef) > HUCRE * 2:
		nokta = yol[1]
	_yuru(kam.global_position.direction_to(nokta))


func _hucre(p: Vector2) -> Vector2i:
	var h := Vector2i((p / HUCRE).floor())
	h = h.clamp(Vector2i.ZERO, izgara.region.size - Vector2i.ONE)
	if not izgara.is_point_solid(h):
		return h
	for r in range(1, 6):
		for x in range(-r, r + 1):
			for y in range(-r, r + 1):
				var q := h + Vector2i(x, y)
				if izgara.region.has_point(q) and not izgara.is_point_solid(q):
					return q
	return h


func _izgarayi_kur() -> void:
	izgara_oda = oy.konum
	izgara.region = Rect2i(0, 0, 99, 55)
	izgara.cell_size = Vector2(HUCRE, HUCRE)
	izgara.offset = Vector2(HUCRE, HUCRE) * 0.5
	izgara.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	izgara.update()
	var engeller: Array = []
	for a in get_nodes_in_group("agaclar"):
		engeller.append([a.global_position, a.govde_yaricapi])
	for x in 99:
		for y in 55:
			var p := (Vector2(x, y) + Vector2(0.5, 0.5)) * HUCRE
			var dolu := not Geometry2D.is_point_in_polygon(p, oy.arena)
			if not dolu:
				for i in oy.arena.size():
					if Geometry2D.get_closest_point_to_segment(p, oy.arena[i], oy.arena[(i + 1) % oy.arena.size()]).distance_to(p) < 9.0:
						dolu = true
			dolu = dolu or oy.alan.kesin_bosluk(p) < 9.0
			for e in engeller:
				dolu = dolu or p.distance_to(e[0]) < e[1] + 10.0
			izgara.set_point_solid(Vector2i(x, y), dolu)


func _yuru(yon: Vector2) -> void:
	# İzometrik y çarpanı normalleştirilmeden önce uygulanır; bot bunu telafi eder.
	var y := Vector2(yon.x, yon.y / 0.65).limit_length(1.0)
	for e in [["ui_left", -y.x], ["ui_right", y.x], ["ui_up", -y.y], ["ui_down", y.y]]:
		if e[1] > 0.05:
			Input.action_press(e[0], e[1])
		else:
			Input.action_release(e[0])
