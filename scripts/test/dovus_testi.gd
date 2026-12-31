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
	s._gogu_ac()
	d(s.hud.serit.acilan == 2, "sonra takımyıldız")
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
	print("HATA: ", hata)
	quit(1 if hata > 0 else 0)
