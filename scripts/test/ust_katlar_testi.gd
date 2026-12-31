extends SceneTree
## Kat 2, yer altı ve Kat 3: harita verisi, bütün odalar, bosslar, iki yol (yukarı / aşağı), sonlar,
## kayıt ve ekrandaki eşyalar.
## Çalıştırma: godot --headless --fixed-fps 60 --path . -s res://scripts/test/ust_katlar_testi.gd [-- kat2 | kat3 | yeralti]
## Bölüm verilmezse üçü de sırayla koşar.
## Sahne betikleri çalışırken yüklenir: Dokunmatik gibi otomatik yüklenenler o zaman hazırdır.
const SAHNE := "res://scenes/ust_kat.tscn"
var hata := 0
var saat := 0.0
var v: Node
var harita: GDScript


func _process(delta: float) -> bool:
	saat += delta
	return false


func _dogru(kosul: bool, ad: String) -> void:
	print(("✓ " if kosul else "✗ ") + ad)
	if not kosul:
		hata += 1


func bekle(sn: float) -> void:
	await create_timer(sn, false).timeout


func bekle_ki(kosul: Callable, sn := 12.0) -> bool:
	var son := saat + sn  # oyun saati: bilgisayar yavaşken de aynı süre
	while saat < son:
		if kosul.call():
			return true
		await process_frame
	return false


func kat_acik(kat: int) -> bool:
	return await bekle_ki(func() -> bool:
		var s := current_scene
		return s != null and s.scene_file_path == SAHNE and s.is_node_ready() and s.kat == kat and s.ust.konum != "" and not GecisEfekti.suruyor(self), 20.0)


func sahne_acik(ad: String) -> bool:
	return await bekle_ki(func() -> bool: return current_scene != null and current_scene.is_node_ready() and current_scene.scene_file_path.ends_with(ad), 20.0)


func kata(kat: int) -> void:
	v.kati_gec(kat)
	change_scene_to_file(SAHNE)
	await process_frame
	await process_frame
	await kat_acik(kat)


## Kamı korur, sahnedeki bütün düşmanları düşürür.
func vur_gec() -> void:
	v.set_hp(v.azami_can)
	for d in get_nodes_in_group("dusmanlar"):
		if d is Dusman and not d.olu:
			d._dokunulmaz_kalan = 0.0
			if d is KaraSokor and d.elli:
				d._eli_kopar()
			if d is Celbegen:
				d.dolunay = true
			d.hasar_al(9999, d.global_position + Vector2.DOWN * 20)


## İçinde bulunulan odayı bitirir; seçim çıkarsa sec. seçeneği seçer.
func odayi_bitir(sec := 0) -> bool:
	var s := current_scene
	var oy = s.ust
	if oy.oda_tipi() in [OdaYoneticisi.Tip.SUNAK, OdaYoneticisi.Tip.OCAK, OdaYoneticisi.Tip.KIYRA]:
		s.kam.global_position = oy.oda()["nesne"] + Vector2(0, 14)
		await physics_frame
		s.kam.etkiles()
	var son := saat + 40.0
	while saat < son:
		if s.secim_paneli.acik_mi():
			var p = s.secim_paneli
			for i in p._secenekler.size():
				var j: int = (sec + i) % p._secenekler.size()
				if p._secenekler[j].get("aktif", true):
					p.sec(j)
					break
		if oy.kapi_acik_mi() or s._kus != null:
			return true
		vur_gec()
		await process_frame
	return false


func haritayi_dene(kat: int) -> void:
	var s := current_scene
	var oy = s.ust
	var k: Dictionary = harita.KATLAR[kat]
	var kotu: Array[String] = []
	var bak := func(p: Vector2, pay: float, ad: String) -> void:
		var y: PackedVector2Array = oy.alan.yol(k["giris"], p)
		if oy.alan.kesin_bosluk(p) < pay or y.is_empty() or y[-1].distance_to(p) > 20.0:
			kotu.append("%s %s (boşluk %.0f)" % [ad, p, oy.alan.kesin_bosluk(p)])
	bak.call(k["giris"], 14.0, "giriş")
	for d in k["duzenler"]:
		for p in k["duzenler"][d]:
			bak.call(p, 12.0, "doğum " + d)
	for i in 4:
		bak.call(k["kapilar"][i] + Vector2(0, 14), 6.0, "kapı %d" % i)
	for p in k["donus"].values():
		bak.call(p, 10.0, "dönüş")
	for y in k.get("kandiller", []):
		var en := INF
		for x in range(-30, 31, 6):
			for z in range(-24, 25, 6):
				if oy.alan.kesin_bosluk(y[1] + Vector2(x, z)) > 9.0:
					en = minf(en, Vector2(x, z).length())
		if en > 30.0:
			kotu.append("kandil %s" % y[1])
	var gorulen := {}
	var kuyruk: Array = [harita.baslangic(kat)]
	while not kuyruk.is_empty():
		var id: String = kuyruk.pop_front()
		if gorulen.has(id):
			continue
		gorulen[id] = true
		var o: Dictionary = k["odalar"][id]
		for ad in ["nesne", "boss"]:
			if o.has(ad):
				bak.call(o[ad], 6.0, ad)
		for p in o.get("kesif", []):
			bak.call(p, 8.0, "keşif")
		for y in o["yollar"]:
			if y != "":
				if not k["odalar"].has(y) or k["odalar"][y]["yer"].x <= o["yer"].x:
					kotu.append("%s → %s" % [id, y])
				kuyruk.append(y)
	_dogru(kotu.is_empty() and gorulen.size() == k["odalar"].size(), "%s haritası sağlam: %d oda %s" % [k["ad"], gorulen.size(), kotu])


## Kattaki her odayı kurar ve bitirir.
func butun_odalar(kat: int) -> void:
	var oy = current_scene.ust
	var olmadi: Array[String] = []
	for id in harita.KATLAR[kat]["odalar"]:
		if harita.KATLAR[kat]["odalar"][id]["tip"] == OdaYoneticisi.Tip.BOSS:
			continue
		oy.oda_baslat(id)
		await physics_frame
		if not await odayi_bitir(randi() % 3):
			olmadi.append(id)
	_dogru(olmadi.is_empty(), "%s: bütün odalar bitiyor %s" % [harita.KATLAR[kat]["ad"], olmadi])


func kapidan(dal: int) -> void:
	var s := current_scene
	for k in s.ust.kapilar:
		if k.dal == dal:
			s.kam.global_position = k.global_position + Vector2(0, 14)
	await bekle(0.3)


func dusman(sinif: String) -> Node:
	for d in get_nodes_in_group("dusmanlar"):
		if d.get_script().get_global_name() == sinif and not d.olu:
			return d
	return null


func _initialize() -> void:
	await process_frame
	v = root.get_node("OyunVerisi")
	harita = load("res://scripts/ustkat/ust_kat_haritasi.gd")
	v.karakter_sec("kadin")
	var istenen := OS.get_cmdline_user_args()
	if istenen.is_empty() or "kat2" in istenen:
		await bolum_kat2()
	if istenen.is_empty() or "kat3" in istenen:
		await bolum_kat3()
	if istenen.is_empty() or "yeralti" in istenen:
		await bolum_yeralti()
	print("SONUÇ: ", "GEÇTİ" if hata == 0 else "%d HATA" % hata)
	quit(1 if hata else 0)


func bolum_kat2() -> void:
	change_scene_to_file("res://scenes/kat_1.tscn")
	await sahne_acik("kat_1.tscn")
	await bekle(0.5)
	v.akca = 7
	v.esya_ekle("Nazar Boncuğu")
	v.nazar_kalan = 5
	v.yetenek_ekle("Oğuz'un Avı")
	await bekle(0.1)
	_dogru(current_scene.hud.esyalar.visible and current_scene.hud.esyalar._esyalar.size() == 2, "alınan eşya ve yetenek ekranda görünüyor")
	current_scene._on_kat_cikisi(true)
	_dogru(await kat_acik(2), "Kat 1'in sağ kapısı Kat 2'ye çıkarıyor")
	_dogru(v.akca == 7 and v.esya_var_mi("Nazar Boncuğu") and v.oda_kaydi.get("floor_id") == 2, "yolculuk ve eşyalar sürüyor, kayda yazıldı")
	var cubuk = current_scene.hud.esyalar
	await process_frame
	_dogru(cubuk._esyalar.size() == 2 and cubuk._esyalar[1]["rozet"] == "5", "Nazar Boncuğu kalan darbesiyle Kat 2'de de görünüyor")
	cubuk.ac()
	_dogru(paused and cubuk.acik_mi(), "eşya listesi açılınca oyun duruyor")
	cubuk.kapat()
	_dogru(not paused, "liste kapanınca sürüyor")
	haritayi_dene(2)
	# Düşman merdivenden geçip kama ulaşıyor ve vuruyor
	var s := current_scene
	v.nazar_kalan = 0
	v.nazar_hazir = false
	for k in s.ust.isiklar:
		k.sondur()
	_dogru(s.ust.karanlik_mi(), "ışıklar sönünce oda karanlık")
	var x := 620.0
	for d in get_nodes_in_group("dusmanlar"):
		d.global_position = Vector2(x, 330)
		x += 60.0
	s.kam.global_position = Vector2(688, 690)
	var once: int = v.can
	_dogru(await bekle_ki(func() -> bool: return v.can < once, 25.0), "Kara Neme üst kattan merdivenle inip vuruyor")
	_dogru(await bekle_ki(func() -> bool: return get_nodes_in_group("dusmanlar").size() > 3, 12.0), "Kara Neme karanlıkta çoğalıyor")
	s.kam.global_position = s.ust.isiklar[0].global_position + Vector2(12, 14)
	await physics_frame
	s.kam.etkiles()
	_dogru(s.ust.isiklar[0].yanik, "kam kandili yeniden yakıyor")
	# Kapıdan gerçek geçiş, geri dönüş
	await odayi_bitir()
	await kapidan(0)
	_dogru(await bekle_ki(func() -> bool: return s.ust.konum == "kum"), "kapı sıradaki odayı açıyor")
	# Yarıda bırakma ve ölüm
	v.set_hp(12)
	await bekle(1.0)
	s.obaya_don()
	_dogru(await sahne_acik("bozkir_haritasi.tscn") and v.devam_sahnesi() == SAHNE, "Oba'ya Dön: oda bekliyor")
	change_scene_to_file(v.devam_sahnesi())
	_dogru(await kat_acik(2) and current_scene.ust.konum == "kum", "YOLA ÇIK kaldığı odayı açıyor")
	v.nazar_hazir = false
	current_scene.kam._dokunulmaz_kalan = 0.0
	current_scene.kam.hasar_al(999, Vector2.ZERO)
	_dogru(await sahne_acik("bozkir_haritasi.tscn") and v.can > 0 and v.devam_sahnesi() == SAHNE, "ölünce de oda bekliyor")
	change_scene_to_file(v.devam_sahnesi())
	await kat_acik(2)
	await butun_odalar(2)
	# Davranışlar
	var oy = current_scene.ust
	oy.bitenler.clear()
	oy.oda_baslat("golge")
	await bekle(0.2)
	var kurt := dusman("AyYiyenKurt")
	current_scene.kam.global_position = Vector2(688, 180)
	_dogru(kurt != null and await bekle_ki(func() -> bool: return oy._yanan() < 6, 15.0), "Ay Yiyen Kurt ışığı söndürüyor")
	oy.oda_baslat("ocak")
	await physics_frame
	v.set_hp(v.azami_can)
	oy.can_kuresi_birak(Vector2(900, 640))
	oy.yanina_dogur("aldaci", Vector2(860, 640))
	await bekle(0.2)
	dusman("Aldaci").can = 3
	_dogru(await bekle_ki(func() -> bool: return dusman("Aldaci").can > 3, 8.0), "Aldaçı can küresini çalıyor")
	vur_gec()
	oy.yanina_dogur("kugu_kiz", Vector2(700, 640))
	await bekle(0.2)
	current_scene.kam.global_position = Vector2(690, 640)
	dusman("KuguKiz")._bekle = 0.0
	_dogru(await bekle_ki(func() -> bool: return current_scene.kam.yakali_mi(), 6.0), "Kuğu Kız kamı tutuyor")
	for i in 2:
		dusman("KuguKiz")._dokunulmaz_kalan = 0.0
		dusman("KuguKiz").hasar_al(1, current_scene.kam.global_position)
	_dogru(not current_scene.kam.yakali_mi() and current_scene.kam.visible, "iki vuruşla sıyrılıyor")
	vur_gec()
	# Celbegen
	oy.oda_baslat("celbegen")
	await physics_frame
	var c = dusman("Celbegen")
	c._evreyi_degistir()
	v.set_hp(v.azami_can)
	c.hasar_al(9999, Vector2.ZERO)
	_dogru(c.can >= 1 and not c.olu, "Celbegen küçülen ayda düşmüyor")
	current_scene.kam.global_position = Vector2(1200, 640)
	once = v.can
	_dogru(await bekle_ki(func() -> bool: return v.can < once, 6.0), "ay ışığının dışında ayaz ısırıyor")
	v.ak_kara = 0
	_dogru(await odayi_bitir(), "Celbegen dolunayda yeniliyor, ödül ve kapılar geliyor")
	await kapidan(0)
	_dogru(await kat_acik(3), "Ak yol: Kat 2 → Kat 3")


func bolum_kat3() -> void:
	await kata(3)
	haritayi_dene(3)
	var s := current_scene
	var oy = s.ust
	s.kam.global_position = Vector2(688, 180)
	_dogru(await bekle_ki(func() -> bool: return s.ust.atlar.can < s.ust.atlar.azami_can, 20.0), "Yıldız Kurdu atlara saldırıyor")
	await butun_odalar(3)
	oy.oda_baslat("ocak")
	await physics_frame
	s.kam.kana(3.2)
	v.set_hp(20)
	_dogru(await bekle_ki(func() -> bool: return v.can <= 18, 5.0), "kanama can götürüyor")
	oy.oda_baslat("kardesler")
	await physics_frame
	_dogru(oy.yasayan_boss() == 2 and oy._bekleyen_kardesler.size() == 5, "Yedi Kardeş ikişer geliyor")
	oy.sel_bas(3.0)
	s.kam.global_position = Vector2(688, 670)
	await bekle(0.1)
	_dogru(s.kam.zemin_carpani < 0.7, "sel meydanda yavaşlatıyor")
	v.ak_kara = 40
	var kurt_oldu := [false]
	_dogru(await bekle_ki(func() -> bool:
		kurt_oldu[0] = kurt_oldu[0] or dusman("YildizKurdu") != null
		vur_gec()
		return s.secim_paneli.acik_mi(), 40.0) and kurt_oldu[0], "yedi kardeş, sonra yedi kurt düşüyor")
	_dogru(s.secim_paneli._baslik.text == "Ak Son", "teraziye göre son: " + s.secim_paneli._baslik.text)
	_dogru(s.secim_paneli._resim.texture != null, "son sahnesinin resmi görünüyor")
	for ad in s.SONLAR:
		_dogru(ResourceLoader.exists(s.SON_RESMI % ad), "%s sonunun resmi var" % ad)
	s.secim_paneli.sec(0)
	_dogru(await sahne_acik("bozkir_haritasi.tscn") and v.devam_sahnesi() == "", "yolculuk Oba'da bitiyor, kayıt silindi")


func bolum_yeralti() -> void:
	v.run_baslat()
	await kata(2)
	current_scene.ust.oda_baslat("celbegen")
	await physics_frame
	await odayi_bitir()
	v.ak_kara = -60
	current_scene.ust._kat_kapilarini_ac()
	v.dostlar.assign(["Kara Tilki"])
	var azami: int = v.azami_can
	await kapidan(0)
	_dogru(await kat_acik(20), "Kara yol: Kat 2 → yer altı")
	_dogru(v.azami_can == azami - roundi(azami * 0.3), "Yulasız: azami can %d → %d" % [azami, v.azami_can])
	_dogru(get_nodes_in_group("dostlar").size() == 1, "dost yeni katta da yanında")
	haritayi_dene(20)
	await butun_odalar(20)
	var s := current_scene
	var oy = s.ust
	oy.oda_baslat("sokor")
	await physics_frame
	var ks = dusman("KaraSokor")
	v.set_hp(v.azami_can)
	v.nazar_hazir = false
	s.kam._dokunulmaz_kalan = 0.0
	var once: int = v.can
	ks.animator.yon = "asagi"
	ks.hasar_al(5, ks.global_position + Vector2(0, 30))
	_dogru(v.can < once and ks.can == ks.azami_can, "kafese vurmak kamı acıtıyor")
	for i in ks.el_vurusu:
		ks._dokunulmaz_kalan = 0.0
		ks.animator.yon = "asagi"
		ks.hasar_al(5, ks.global_position + Vector2(0, -30))
	_dogru(not ks.elli and ks.sersem_mi(), "arkadan vurunca eli kopuyor")
	v.ak_kara = -50
	var dusuk: int = v.azami_can
	ks._dokunulmaz_kalan = 0.0
	ks.hasar_al(9999, Vector2.ZERO)
	_dogru(await bekle_ki(func() -> bool: return s.secim_paneli.acik_mi(), 10.0) and v.azami_can > dusuk and v.can == v.azami_can, "ruh dönüyor: azami can %d → %d" % [dusuk, v.azami_can])
	s.secim_paneli.sec(0)
	_dogru(await bekle_ki(func() -> bool: return s.secim_paneli.acik_mi() and s.secim_paneli._baslik.text.begins_with("Erlik"), 10.0), "Erlik teklifini yapıyor")
	s.secim_paneli.sec(0)
	_dogru(await bekle_ki(func() -> bool: return s._kus != null and s._kus.bekliyor, 12.0), "reddedince Kara Kuş iniyor")
	azami = v.azami_can
	s.kam.global_position = s._kus.global_position
	s.kam.etkiles()
	_dogru(await sahne_acik("kus_yukselisi.tscn"), "Kara Kuş kaldırıyor")
	_dogru(v.azami_can < azami and v.ak_kara == -20, "kuşun bedeli: azami can %d → %d, terazi %d" % [azami, v.azami_can, v.ak_kara])
	current_scene._var()
	_dogru(await kat_acik(3), "Kara Kuş Kat 3'e indiriyor")
	_dogru(current_scene.kam.visible and current_scene.kam.savas_acik, "kam kuştan indi")
	# Erlik'in teklifini kabul
	await kata(20)
	v.ak_kara = -50
	current_scene.ust.oda_baslat("sokor")
	await physics_frame
	s = current_scene
	await bekle_ki(func() -> bool:
		vur_gec()
		if s.secim_paneli.acik_mi() and not s.secim_paneli._baslik.text.begins_with("Erlik"):
			s.secim_paneli.sec(0)
		return s.secim_paneli.acik_mi() and s.secim_paneli._baslik.text.begins_with("Erlik"), 20.0)
	s.secim_paneli.sec(1)
	_dogru(s.secim_paneli.acik_mi() and s.secim_paneli._baslik.text == "Kara Son", "kabul edince Kara Son")
	s.secim_paneli.sec(0)
	_dogru(await sahne_acik("bozkir_haritasi.tscn"), "Oba'ya dönülüyor")
	# 0.2 kaydı
	v.run_baslat()
	await kata(2)
	v.yolculugu_beklet(false)
	var eski: Dictionary = v.pending_room_revive.duplicate(true)
	eski.merge({"sahne": "res://scenes/deneme/gezi_odasi.tscn", "floor_id": 4, "room_id": "kardesler_eski"}, true)
	v.kayit_yolu = "user://ust_kat_testi.save"
	var f := FileAccess.open(v.kayit_yolu, FileAccess.WRITE)
	f.store_var({"oda": eski, "olum_hakki": false})
	f.close()
	v.pending_room_revive = {}
	v.kaydi_yukle()
	_dogru(v.devam_sahnesi() == SAHNE, "0.2 sürümünün kaydı yeni katlara taşınıyor")
	change_scene_to_file(v.devam_sahnesi())
	_dogru(await kat_acik(3) and current_scene.ust.konum == "kapi", "eski kayıt Kat 3'ün başından açılıyor")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(v.kayit_yolu))
