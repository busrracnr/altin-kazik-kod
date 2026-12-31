extends SceneTree
## Dövüş: kargı yalnız öne vurur, üçlü kombo, düşman hamlesi, atılma; yazgının sırayla açılması.
## godot --headless --fixed-fps 60 --path . -s res://scripts/test/dovus_testi.gd

var hata := 0
var kam: KamOyuncu
var v: Node


func d(kosul: bool, ad: String) -> void:
	print("  ", "✓ " if kosul else "✗ ", ad)
	hata += int(not kosul)


func bekle(t: float) -> void:
	await create_timer(t).timeout


func vur(e: EnemyBase, yer: Vector2) -> int:
	e.global_position = kam.global_position + yer
	e._dokunulmaz_kalan = 0.0
	e._geri_itilme = Vector2.ZERO
	kam.bak(false)
	kam._vurus_kalan = 0.0
	var once := e.can
	kam.vur()
	await bekle(0.3)
	return once - e.can


func _initialize() -> void:
	await process_frame
	v = root.get_node("OyunVerisi")
	v.kayit_yolu = ""
	print("== Yeni Yolculuk: karakterden sonra doğrudan Oba")
	change_scene_to_file("res://scenes/menu.tscn")
	await bekle(0.6)
	current_scene.secilen_karakter = "kadin"
	current_scene._on_karakter_secimi_tamamlandi()
	for i in 900:
		await process_frame
		if current_scene != null and current_scene.scene_file_path.contains("bozkir"):
			break
	d(current_scene.scene_file_path.contains("bozkir") and v.yazgi_secildi and v.aktif_takimyildiz != "", "Oba'da, yazgı belirlendi (%s)" % v.aktif_takimyildiz)
	d(current_scene.find_children("EtkilesimIsareti*", "", true, false).size() == 2, "kutsal ağaçta ve kapıda E işareti")
	print("== Gök sırayla açılır")
	change_scene_to_file("res://scenes/kat_1.tscn")
	await bekle(0.6)
	var s := current_scene
	if s.yazgi_karti.acik_mi():
		s.yazgi_karti.kapat()
	d(v.gok_acilan == 0 and s.hud.serit.acilan == 0, "başta yalnız yıl")
	s._gogu_ac()
	d(s.hud.serit.acilan == 1, "sonra ay")
	s._gogu_ac()
	d(v.gok_acilan == 2, "sonra takımyıldız")
	s._gogu_ac()
	s._gogu_ac()
	d(v.gok_acilan == 3, "en son yazgı sözü")
	v.gok_acilan = 0  # aşağıdaki sayılar güçsüz
	kam = s.kam
	s.oda_yoneticisi.set_physics_process(false)
	for e in get_nodes_in_group("dusmanlar"):
		e.queue_free()
	await bekle(0.1)
	print("== Kargının yönü")
	var k: EnemyBase = s.oda_yoneticisi._dusman_dogur("kormos", kam.global_position)
	d(k != null and k.saldiri_hazirligi > 0.0, "Kat 1 düşmanı hamlesini belli eder")
	k.set_physics_process(false)
	k.azami_can = 500
	k.can = 500
	d(await vur(k, Vector2(28, 0)) > 0, "öndeki vuruluyor")
	d(await vur(k, Vector2(-20, 0)) == 0, "arkadaki vurulmuyor")
	d(await vur(k, Vector2(-8, 3)) == 0, "sırtına yapışan da vurulmuyor")
	await bekle(1.5)
	print("== Kombo")
	var h: Array[int] = []
	for i in 3:
		h.append(await vur(k, Vector2(28, 0)))
	d(h[0] == h[1] and h[2] > h[1] and kam.bitiris_mi(), "üçüncü vuruş ağır %s" % [h])
	print("== Hamle ve atılma")
	k._donma = 0.0
	k._geri_itilme = Vector2.ZERO
	k.set_physics_process(true)
	for kac in [false, true]:
		v.set_hp(v.azami_can)
		kam._dokunulmaz_kalan = 0.0
		kam._hasar_kesri = 0.99
		kam._atilma_bekleme = 0.0
		k.hamleyi_boz()
		k.global_position = kam.global_position + Vector2(20, 0)
		k._hamleye_basla(kam, 2.0, 20.0)
		await bekle(0.2)
		var once: int = v.can
		d(once == v.azami_can and k.hamlede_mi(), "hazırlanırken hasar yok")
		if kac:
			kam.bak(true)
			var yer := kam.global_position
			d(kam.atil() and kam.kaciniyor_mu(), "atıldı")
			kam.yakalan(1.0)
			await bekle(0.4)
			d(v.can == once and kam.global_position.distance_to(yer) > 40.0, "atılınca hamle boşa gitti")
		else:
			await bekle(0.35)
			d(v.can < once, "yerinde kalan vuruldu (%d → %d)" % [once, v.can])
	d(not kam.atil(), "atılma hemen yinelenemez")
	k.azami_can = 60  # boss sayılmasın
	k.hamleyi_boz()
	k._hamleye_basla(kam, 2.0, 20.0)
	k.darbe_hissi(Vector2.RIGHT, false)
	d(k.hamlede_mi(), "hafif vuruş hamleyi bozmaz")
	k.darbe_hissi(Vector2.RIGHT, true)
	d(not k.hamlede_mi(), "ağır vuruş hamleyi bozar")
	print("== Ay ve takımyıldız güçleri")
	k.set_physics_process(false)
	k.azami_can = 500
	k.can = 500
	v.gok_acilan = 3
	v.aktif_takimyildiz = ""
	v.secilen_ay_evresi = 0
	kam._kombo_kalan = 0.0
	kam._pusu_kalan = 0.0
	var duz := await vur(k, Vector2(28, 0))
	kam._kombo_kalan = 0.0
	kam._pusu_kalan = 1.0
	var iki := await vur(k, Vector2(28, 0))
	d(absi(iki - duz * 2) <= 1 and iki > duz, "Yeni Ay: atılmadan sonraki ilk vuruş iki kat")
	kam._kombo_kalan = 0.0
	d(await vur(k, Vector2(28, 0)) == duz, "ikincisi olağan")
	var yavas := kam.zemin_hizi(Vector2(100, 0), 0.016).x
	v.secilen_ay_evresi = 1
	d(is_equal_approx(kam.zemin_hizi(Vector2(100, 0), 0.016).x, yavas * 1.1), "Hilal: yürüyüş hızlı")
	v.secilen_ay_evresi = 2
	v.set_hp(v.azami_can)
	kam._dokunulmaz_kalan = 0.0
	kam._hasar_kesri = 0.0
	kam.kesirli_hasar_al(1.2)
	d(v.can == v.azami_can, "İlk Dördün: 1,2'lik darbe 1'in altına indi")
	v.secilen_ay_evresi = 3
	var kritik := 0
	for i in 120:
		k.can = 500
		k._dokunulmaz_kalan = 0.0
		k.global_position = kam.global_position + Vector2(28, 0)
		kam._kombo = 1
		kam._kargi_yonu = Vector2.RIGHT
		kam._vurusu_uygula()
		kritik += int(500 - k.can == iki)
	d(kritik in range(6, 34), "Dolunay: 120 vuruşta %d kritik" % kritik)
	v.secilen_ay_evresi = 1
	k.set_physics_process(true)
	k.global_position = kam.global_position + Vector2(300, 0)
	k.can = 500
	k.yak(3, 2)
	d(k.yaniyor_mu(), "yaratık yanıyor")
	await bekle(2.2)
	d(k.can == 494 and not k.yaniyor_mu(), "üç kez yandı, söndü (%d)" % k.can)
	k.azami_can = 60
	k.can = 1
	k.yak(1, 2)
	await bekle(0.8)
	d(not is_instance_valid(k) or k.olu, "ateş öldürebiliyor")
	for ad in ["Merküt", "Ülker", "Üç Maral"]:
		v.aktif_takimyildiz = ad
		var y: EnemyBase = s.oda_yoneticisi._dusman_dogur("kormos", kam.global_position)
		y.set_physics_process(false)
		y.azami_can = 140
		var oldu := false
		for i in 80:
			y.can = 140
			y._dokunulmaz_kalan = 0.0
			y.global_position = kam.global_position + Vector2(28, 0)
			kam._kargi_yonu = Vector2.RIGHT
			kam._vurusu_uygula()
			oldu = oldu or (y.yaniyor_mu() if ad == "Merküt" else y.sersem_mi() and y.has_node("BuzKalibi"))
		if ad == "Üç Maral":
			kam._atilma_bekleme = 0.9
			y.can = 1
			y._dokunulmaz_kalan = 0.0
			kam._vurusu_uygula()
			d(y.olu and kam.atilma_hazirligi() >= 1.0 and not oldu, "Üç Maral: öldürünce atılma doldu")
		else:
			d(oldu and (y.yaniyor_mu() != y.sersem_mi()), "%s: %s" % [ad, "yakıyor" if ad == "Merküt" else "donduruyor"])
		y.queue_free()
		await bekle(0.1)
	d(GokGucleri.satirlar(v, s.yazgi_karti.MENU.AY_EVRELERI).size() == 2, "duraklatma ekranında iki satır")
	print("HATA: ", hata)
	quit(1 if hata > 0 else 0)
