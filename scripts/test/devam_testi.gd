extends SceneTree
## Kaldığı odadan devam: sağken çıkış, menüdeki Devam Et, oyunu kapatıp açma, kat sonu.
## Çalıştırma: godot --headless --fixed-fps 60 --path . -s res://scripts/test/devam_testi.gd
const KAYIT := "user://devam_testi.save"
var hata := 0
var v: Node
var s: Node
var oy: OdaYoneticisi


func d(k: bool, m: String) -> void:
	print(("  ✓ " if k else "  ✗ ") + m)
	if not k:
		hata += 1


func varsin(ad: String) -> bool:
	for i in 1500:
		await process_frame
		if current_scene != null and current_scene.scene_file_path.ends_with(ad) and not GecisEfekti.suruyor(self):
			await create_timer(0.1).timeout
			if ad == "kat_1.tscn":
				s = current_scene
				oy = s.oda_yoneticisi
				if s.yazgi_karti.acik_mi():
					s.yazgi_karti.kapat()
					await process_frame
			return true
	return false


func ac(yol: String) -> bool:
	change_scene_to_file("res://scenes/" + yol)
	await process_frame
	return await varsin(yol)


func yola_cik() -> void:
	current_scene._kat1_sahnesine_gec()
	await varsin("kat_1.tscn")


func devam_et() -> void:
	await ac("menu.tscn")
	current_scene._on_devam_et_pressed()


func odayi_bitir() -> void:
	oy._odayi_temizle()
	oy._savas = false
	oy.temiz = true
	oy._kapiyi_ac()


## Oyun kapanıp açılmış gibi: bellekteki her şey gider, kayıt diskten okunur.
func yeniden_ac() -> void:
	await ac("menu.tscn")
	v.oda_kaydi = {}
	v.pending_room_revive = {}
	v.death_heal_pending = false
	for a in v.KAYIT_ALANLARI:
		var x: Variant = v.get(a)
		if x is Array:
			x.clear()
	v.kut = 0
	v.ak_kara = 0
	v.azami_can = v.base_max_hp
	v.set_hp(v.azami_can)
	v.kaydi_yukle()


func _initialize() -> void:
	await process_frame
	v = root.get_node("OyunVerisi")
	d(v.kayit_yolu == "", "test oyuncunun kaydına dokunmuyor")
	v.kayit_yolu = KAYIT
	v.yazgi_secildi = false
	v.oda_kaydi = {}
	v.kaydi_yaz()

	print("== Sağken çıkış")
	await ac("kat_1.tscn")
	odayi_bitir()
	oy.kapidan_gec(0)
	await process_frame
	v.set_hp(15)
	oy.kapidan_gec(0)
	await process_frame
	var oda := oy.konum
	v.kut_ekle(9)
	v.set_hp(4)
	s.obaya_don()
	await varsin("bozkir_haritasi.tscn")
	d(v.can == 15 and v.kut == 0 and not v.agacta_iyilesebilir_mi(), "savaş yarım: giriş canı 15, yarım odanın Kut'u sayılmadı, ağaç hakkı yok")
	await yola_cik()
	d(oy.konum == oda and v.can == 15 and oy.gecmis.size() == 2 and not oy.temiz, "YOLA ÇIK → %s, 15 can" % oda)

	print("== Menü: Devam Et")
	s.obaya_don()
	await varsin("bozkir_haritasi.tscn")
	await devam_et()
	d(await varsin("kat_1.tscn") and oy.konum == oda and v.can == 15, "Devam Et doğrudan %s odasını açtı" % oda)

	print("== Bitmiş oda")
	odayi_bitir()
	v.set_hp(9)
	v.kut_ekle(6)
	v.esya_ekle("Kurt Dişi")
	oy._cali_kesildi(oy.calilar[0])
	oy.toplanan_calilar["%s:%s" % [oda, oy.calilar[0].name]] = true
	s.obaya_don()
	await varsin("bozkir_haritasi.tscn")
	await yola_cik()
	d(oy.konum == oda and oy.temiz and oy.kapi_acik_mi() and v.can == 9 and v.kut == 6 and v.esya_var_mi("Kurt Dişi"), "bitmiş oda, kapılar açık, 9 can, Kut ve eşya duruyor")
	d(oy.calilar[0].kesik, "toplanan çalı yeniden bitmedi")

	print("== Oyunu kapatıp açma")
	for o in [{}] + GokOlaylari.OLAYLAR:
		oy.bitenler.erase("koru")
		oy.oda_baslat("koru", OdaYoneticisi.GIRIS, {"gok_olayi": o})
		await yeniden_ac()
		if v.can != 9 or v.kut != 6 or not v.esya_var_mi("Kurt Dişi"):
			d(false, "kapatıp açınca değerler bozuk: can %d Kut %d %s" % [v.can, v.kut, v.esyalar])
		current_scene._on_devam_et_pressed()
		await varsin("kat_1.tscn")
		if oy.konum != "koru" or oy.gok_olayi.get("ad", "") != o.get("ad", "") or v.can != 9:
			d(false, "%s ile bozuk" % [o])
	d(true, "oyun aniden kapansa da aynı oda, can, Kut, eşya (altı gök olayıyla da)")
	odayi_bitir()
	v.set_hp(7)
	s.notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)
	await yeniden_ac()
	await ac("bozkir_haritasi.tscn")
	await yola_cik()
	d(oy.konum == "koru" and oy.temiz and v.can == 7, "pencere kapanınca son can (7) saklandı")

	print("== Ölüm ve kapatıp açma")
	s.kam._dokunulmaz_kalan = 0.0
	s.kam.hasar_al(9999)
	await varsin("bozkir_haritasi.tscn")
	await yeniden_ac()
	d(v.death_heal_pending and v.agacta_iyiles() == 5 and v.can == 12, "ağaç hakkı da saklandı: 7 → 12")
	await yeniden_ac()
	d(v.agacta_iyiles() == 0 and v.can == 12, "yeniden açmak hakkı geri vermiyor")
	current_scene._on_devam_et_pressed()
	await varsin("kat_1.tscn")
	d(oy.konum == "koru" and v.can == 12, "öldüğü odaya 12 canla döndü")

	print("== Kat bitince ve Yeni Yolculuk")
	oy.oda_baslat("kiyand")
	oy._savas = false
	oy.temiz = true
	oy._kat_kapilarini_ac()
	s.obaya_don()
	await varsin("bozkir_haritasi.tscn")
	d(v.pending_room_revive.is_empty() and not FileAccess.file_exists(KAYIT), "kat bitti: bekleyen oda ve kayıt yok")
	await devam_et()
	d(await varsin("bozkir_haritasi.tscn"), "yarım yolculuk yokken Devam Et Oba'yı açıyor")
	await yola_cik()
	d(oy.konum == "esik" and v.can == v.azami_can, "yeni yolculuk ilk odadan, dolu can")
	s.obaya_don()
	await varsin("bozkir_haritasi.tscn")
	v.yolculugu_unut()
	d(v.devam_sahnesi() == "" and not FileAccess.file_exists(KAYIT), "Yeni Yolculuk kaydı siliyor")
	var f := FileAccess.open(KAYIT, FileAccess.WRITE)
	f.store_var({"oda": {"room_id": "koru"}})
	f.close()
	v.kaydi_yukle()
	d(v.pending_room_revive.is_empty(), "bozuk kayıt yok sayılıyor")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(KAYIT))
	print("SONUC: %s (%d hata)" % ["GEÇTİ" if hata == 0 else "BAŞARISIZ", hata])
	quit(1 if hata else 0)
