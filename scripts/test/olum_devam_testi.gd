extends SceneTree
## Ölüm → olum_efekt → Oba → YOLA ÇIK → öldüğü oda (odaya girerkenki canla).
## Çalıştırma: godot --headless --fixed-fps 60 --path . -s res://scripts/test/olum_devam_testi.gd -- [oda|boss]
const OBA := "bozkir_haritasi.tscn"
var hata := 0
var v: Node
var s: Node
var oy: OdaYoneticisi
var kam: KamOyuncu


func d(k: bool, m: String) -> void:
	print(("  ✓ " if k else "  ✗ ") + m)
	if not k:
		hata += 1


func bekle(t: float) -> void:
	await create_timer(t).timeout


## Esc duraklatır; oradan "Oba'ya Dön" seçilir.
func esc() -> void:
	var e := InputEventAction.new()
	e.action = "ui_cancel"
	e.pressed = true
	Input.parse_input_event(e)
	await process_frame
	await process_frame
	var dr := root.get_node("Duraklat")
	d(dr.acik_mi() and paused, "Esc oyunu duraklattı")
	dr._cik()


func varsin(ad: String) -> bool:
	for i in 900:
		await process_frame
		if current_scene != null and current_scene.scene_file_path.ends_with(ad) and not GecisEfekti.suruyor(self):
			await process_frame
			return true
	return false


func bagla() -> void:
	s = current_scene
	oy = s.oda_yoneticisi
	kam = s.kam


func ac(cinsiyet: String, yil := -1) -> void:
	v.secili_karakter = cinsiyet
	v.yazgi_secildi = yil >= 0
	v.secilen_takvim_yili = yil
	v.pending_room_revive = {}
	v.can = v.base_max_hp
	change_scene_to_file("res://scenes/kat_1.tscn")
	await varsin("kat_1.tscn")
	bagla()
	if s.yazgi_karti.acik_mi():
		s.yazgi_karti.kapat()
	await bekle(0.05)


func dusmanlar() -> Array:
	return get_nodes_in_group("dusmanlar").filter(func(x): return not x.olu and not x.is_queued_for_deletion())


func oldur() -> void:
	kam._dokunulmaz_kalan = 0.0
	kam.hasar_al(9999, kam.global_position + Vector2(5, 0))


## Oba'daki geçitten YOLA ÇIK.
func yola_cik() -> void:
	current_scene._kat1_sahnesine_gec()
	await varsin("kat_1.tscn")
	bagla()


func ol_ve_don() -> bool:
	oldur()
	var oba := await varsin(OBA)
	await yola_cik()
	return oba


func hud_uyumlu() -> bool:
	return s.hud._can_yazi.text == "%d / %d" % [v.can, v.azami_can] and int(s.hud._can_cubugu.max_value) == v.azami_can and int(s.hud._can_cubugu.value) == v.can


func kam_saglam() -> bool:
	return not kam.olu and not kam.girdi_kilitli() and kam.is_physics_processing() and kam._dokunulmaz_kalan > 1.0 \
		and is_equal_approx(Engine.time_scale, 1.0) and not s.kabus_aktif_mi() and not kam.ters_mi()


## Odayı savaşmadan bitirir.
func odayi_bitir() -> void:
	oy._odayi_temizle()
	oy._savas = false
	oy.temiz = true
	oy._kapiyi_ac()


func _initialize() -> void:
	var parca := OS.get_cmdline_user_args()
	await process_frame
	v = root.get_node("OyunVerisi")
	if parca.is_empty() or "oda" in parca:
		await oda()
	if parca.is_empty() or "boss" in parca:
		await boss()
	print("SONUC: %s (%d hata)" % ["GEÇTİ" if hata == 0 else "BAŞARISIZ", hata])
	quit(1 if hata else 0)


func oda() -> void:
	for cins in ["Kadın Kam", "Erkek Kam"]:
		print("== Oda A → Oda B → ölüm → Oba → YOLA ÇIK · ", cins)
		await ac(cins)
		d(v.azami_can == v.base_max_hp and v.oda_kaydi["entry_hp"] == v.base_max_hp and hud_uyumlu(), "ilk odada kayıt: tam can %d" % v.can)
		v.kut = 40
		v.azami_can_degistir(3)
		v.can = 21
		v.terazi_kaydir(-10)
		odayi_bitir()
		oy.kapidan_gec(0)
		await bekle(0.1)
		d(oy.konum == "koru" and v.oda_kaydi["entry_hp"] == 21 and v.oda_kaydi["entry_max_hp"] == 29, "Oda B'ye 21/29 canla girildi, kaydedildi")
		var olay: String = oy.gok_olayi.get("ad", "")
		v.kut_ekle(17)
		v.terazi_kaydir(-5)
		v.can_azalt(v.can - 4)
		oy.dalga = 1
		kam.kontrolleri_ters_cevir(9.0)
		kam.kabus_gor(6.0)
		await bekle(0.1)
		d(kam.yaniyor_mu() and v.oda_kaydi["entry_hp"] == 21, "savaşta 4 cana düştü ve yandı, kayıt hâlâ 21")
		oldur()
		await process_frame
		d(kam.find_children("OlumEfekt*", "", true, false).size() == 1 and v.pending_room_revive.is_empty(), "önce ölüm efekti")
		var efektli := false
		for i in 900:
			await process_frame
			efektli = efektli or GecisEfekti.suruyor(self)
			if current_scene != null and current_scene.scene_file_path.ends_with(OBA):
				break
		d(current_scene.scene_file_path.ends_with(OBA) and not efektli, "Oba'ya kapı efektsiz döndü")
		await bekle(0.1)
		var p: Dictionary = v.pending_room_revive
		d(p.get("floor_id") == 1 and p.get("room_id") == "koru" and p.get("entry_hp") == 21 and p.get("dalga") == 1 and p.has("giris") and p.has("boss_fazi"), "bekleyen dönüş: koru, 21 can, 2. dalgada düştü")
		var oba_kam: KamOyuncu = current_scene._karakter
		d(not oba_kam.yaniyor_mu() and not oba_kam.girdi_kilitli() and v.can == 21 and is_equal_approx(Engine.time_scale, 1.0), "Oba'da ateş ve kilit yok")
		d(v.kut == 40 and v.ak_kara == -10, "Kut 40 ve terazi −10, odaya girerkenki gibi")
		d(v.agacta_iyilesebilir_mi() and v.death_heal_pending, "ölünce Kutsal Ağaç hakkı açıldı; gidilmezse can 21 kalır")
		current_scene._kat1_sahnesine_gec()
		await process_frame
		d(GecisEfekti.suruyor(self), "YOLA ÇIK kendi geçiş efektini oynatıyor")
		await varsin("kat_1.tscn")
		bagla()
		d(oy.konum == "koru" and v.can == 21 and v.azami_can == 29 and hud_uyumlu(), "Oda B, 21/29 can, HUD aynı")
		d(kam_saglam() and v.pending_room_revive.is_empty() and v.oda_kaydi["entry_hp"] == 21, "kilit yok, dokunulmaz, bayrak tüketildi")
		d(oy.dalga == 0 and not dusmanlar().is_empty() and oy.gok_olayi.get("ad", "") == olay, "dalga 1'den, %d düşman" % dusmanlar().size())
		d(oy.gecmis == (["esik"] as Array[String]) and oy.bitenler.has("esik") and v.kut == 40 and v.ak_kara == -10, "harita, Kut ve terazi duruyor")
		kam.hasar_al(5)
		d(v.can == 21, "dokunulmazken hasar yok")
		oy.set_physics_process(false)
		for x in dusmanlar():
			x.set_physics_process(false)
		await bekle(2.1)
		kam._dokunulmaz_kalan = 0.0
		kam.hasar_al(1)
		d(v.can == 20 and is_equal_approx(kam.modulate.a, 1.0), "süre bitince hasar alıyor")
		if cins == "Erkek Kam":
			break

		print("== Tekrar tekrar ölüm")
		for tur in 3:
			v.kut_ekle(5)
			if not await ol_ve_don() or oy.konum != "koru" or v.can != 21 or v.kut != 40 or not kam_saglam() or not hud_uyumlu():
				d(false, "%d. dönüş bozuk: %s can %d kut %d" % [tur + 1, oy.konum, v.can, v.kut])
		d(true, "üç kez daha: hep koru, 21 can, Kut 40")
		v.can = 13
		odayi_bitir()
		oy.kapidan_gec(0)
		await bekle(0.05)
		var yeni := oy.konum
		v.can = 5
		await ol_ve_don()
		d(yeni != "koru" and oy.konum == yeni and v.can == 13, "sonraki odada kendi kaydı geçerli (%s, 13 can)" % yeni)

		print("== Temiz oda, kapıdan geçerken ölüm")
		odayi_bitir()
		oy._kapidan_gecildi(oy.kapilar[0])
		await ol_ve_don()
		d(oy.konum == yeni and oy.temiz and oy.kapi_acik_mi() and v.can == 13 and kam_saglam(), "yarım kalan geçiş sayılmaz: temiz oda, kapılar açık")
		oy.kapidan_gec(OdaYoneticisi.DAL_GERI)
		await bekle(0.05)
		d(oy.konum == "koru" and v.oda_kaydi["room_id"] == "koru", "Geri kapısı çalışıyor")

		print("== Gök olayları")
		for o in GokOlaylari.OLAYLAR:
			oy.bitenler.erase("koru")
			oy.oda_baslat("koru", OdaYoneticisi.GIRIS, {"gok_olayi": o})
			await ol_ve_don()
			if oy.gok_olayi.get("ad", "") != o["ad"] or not kam_saglam() or v.can != 13:
				d(false, "%s bozuk (%s, can %d)" % [o["ad"], oy.gok_olayi.get("ad", ""), v.can])
		d(true, "altı gök olayı da aynı kuruldu")

	print("== Bekleyen dönüş ve diğer yollar")
	await ac("Kadın Kam")
	oy.oda_baslat("koru")
	v.can = 9
	oy.oda_baslat("cukur")
	oldur()
	await varsin(OBA)
	current_scene._on_oba_geri_pressed()
	d(await varsin("menu.tscn") and v.pending_room_revive.get("room_id") == "cukur", "Geri → menü: dönüş bekliyor")
	change_scene_to_file("res://scenes/kutsal_agac_ikinci_kisim.tscn")
	await varsin("kutsal_agac_ikinci_kisim.tscn")
	d(current_scene._iyiles_yazi.text == "İyileş  +5" and not current_scene._iyiles_buton.disabled, "Kutsal Ağaç: düğme +5 yazıyor")
	d(current_scene.iyiles() == 5 and v.can == 14 and not v.death_heal_pending, "can 9 → 14, hak tüketildi")
	d(current_scene.iyiles() == 0 and v.can == 14 and current_scene._iyiles_yazi.text == "Ağaç dinleniyor", "ikinci kez iyileştirmiyor")
	change_scene_to_file("res://scenes/" + OBA)
	await varsin(OBA)
	await yola_cik()
	d(oy.konum == "cukur" and v.can == 14 and v.oda_kaydi["entry_hp"] == 14 and hud_uyumlu(), "çukura 14 canla döndü, HUD aynı")
	v.can = 2
	oldur()
	await varsin(OBA)
	d(v.can == 14 and v.agacta_iyiles() == 5 and v.can == 19 and v.agacta_iyiles() == 0, "ikinci ölümde hak yenilendi: 14 → 19, bir kez")
	v.pending_room_revive["entry_hp"] = 9
	await yola_cik()
	await esc()
	d(await varsin(OBA) and v.pending_room_revive.get("room_id") == "cukur" and v.can == 9 and not v.death_heal_pending, "sağken Esc: kaldığı oda bekliyor, ağaç hakkı yok")
	await yola_cik()
	d(oy.konum == "cukur" and v.can == 9, "YOLA ÇIK kaldığı odayı açtı")
	v.yolculugu_unut()
	v.oda_kaydi = {}
	change_scene_to_file("res://scenes/" + OBA)
	await varsin(OBA)
	await yola_cik()
	d(oy.konum == "esik" and v.azami_can == v.base_max_hp, "unutulunca yeni yolculuk ilk odadan")
	oldur()
	await bekle(0.1)
	await esc()
	d(await varsin(OBA) and v.pending_room_revive.get("room_id") == "esik" and v.can > 0 and is_equal_approx(Engine.time_scale, 1.0), "ölüm efekti sürerken Esc de öldüğü odayı saklıyor")
	v.yolculugu_unut()
	d(v.pending_room_revive.is_empty() and v.can == v.azami_can, "Yeni Yolculuk eski odayı unutuyor")
	await yola_cik()
	v.oda_kaydi = {}
	oldur()
	d(await varsin(OBA) and v.can == v.azami_can and v.pending_room_revive.is_empty(), "kayıt yoksa tam can, yeni yolculuk")

	print("== Yüzdeler")
	await ac("Kadın Kam")
	v.can = 5
	d(v.agacta_iyiles() == 0 and v.can == 5, "ölmeden Kutsal Ağaç can vermiyor")
	v.can = v.azami_can - 2
	oy.oda_baslat("koru")
	oldur()
	await varsin(OBA)
	d(v.agacta_iyiles() == 2 and v.can == v.azami_can, "ölünce azami canı aşmadan iyileştirdi (+2)")
	await yola_cik()
	var esik := floori(v.azami_can * kam.yanma_esigi)
	v.can = esik + 1
	var sonmus := not kam.kritik_mi()
	v.can = esik
	d(sonmus and kam.kritik_mi(), "ateş %d canda yanar, %d canda yanmaz" % [esik, esik + 1])


func boss() -> void:
	print("== Kıyand")
	await ac("Kadın Kam")
	v.can = 18
	oy.oda_baslat("kiyand")
	await bekle(0.3)
	oy.geyik.yaralan(999)
	oy.kiyand.hasar_al(roundi(oy.kiyand.azami_can * 0.6), oy.kiyand.global_position)
	await bekle(1.0)
	d(oy.kiyand.faz == 2, "ikinci faza geçti")
	oldur()
	d(await varsin(OBA) and v.pending_room_revive["boss_fazi"] == 2, "Oba'da, boss fazı kayıtlı")
	await yola_cik()
	await bekle(0.2)
	d(oy.konum == "kiyand" and v.can == 18 and oy.kiyand.faz == 1 and oy.kiyand.can == oy.kiyand.azami_can, "Kıyand dolu canla 1. fazda, kam 18 canla")
	d(is_instance_valid(oy.geyik) and not oy.geyik.olu and is_instance_valid(oy.kiyand.agac), "Ak Geyik ve Kutsal Ağaç yerinde")
	d(s.hud.boss_acik_mi() and kam_saglam() and hud_uyumlu(), "boss barı açık, kam sağlam")
	print("== Kam ve Kıyand birlikte düşerse")
	oy.kiyand.hasar_al(99999, oy.kiyand.global_position)
	await ol_ve_don()
	await bekle(1.5)
	d(not s.secim_paneli.acik_mi() and oy.konum == "kiyand" and not oy.kiyand.olu, "ödül verilmedi, Kıyand yeniden karşında")
	kam._dokunulmaz_kalan = 99.0
	oy.kiyand.hasar_al(99999, oy.kiyand.global_position)
	await bekle(1.6)
	d(s.secim_paneli.acik_mi(), "yenince kat sonu ödülü çıktı")
	s.secim_paneli.sec(0)
	await bekle(0.2)
	d(oy.kapilar[0].acik_mi() and oy.kapilar[1].acik_mi(), "Kat 2 ve Oba kapıları açık")
	print("== Koy Yılı evliliği")
	await ac("Kadın Kam", 7)
	v.evlen()
	s._muhafiz_cagir()
	for id in ["koru", "gecit", "in"]:
		oy.oda_baslat(id)
	var bedel: int = v.evlilik_bedeli
	var hiz: float = kam.hiz
	await ol_ve_don()
	d(bedel == 2 and v.evli and v.evlilik_bedeli == bedel and is_equal_approx(kam.hiz, hiz) and v.azami_can == v.base_max_hp + 6, "evlilik sürüyor: bedel, hız ve %d azami can aynı" % v.azami_can)
	d(s._muhafiz != null and s._evli_oda == 3 and not s.yazgi_karti.acik_mi(), "muhafız yanında, Yazgı Kartı yeniden açılmadı")
	print("== İt Yılı dostu")
	await ac("Kadın Kam", 10)
	var t := oy._dusman_dogur("kara_tilki", kam.global_position + Vector2(20, 0))
	t.dost_ol()
	odayi_bitir()
	oy.kapidan_gec(0)
	await bekle(0.1)
	d(is_instance_valid(t) and get_nodes_in_group("dostlar").size() == 1, "dost sonraki odaya geldi")
	await ol_ve_don()
	d(get_nodes_in_group("dostlar").size() == 1 and v.dostlar.size() == 1, "dost dönüşte de yanında, listede bir kez")
