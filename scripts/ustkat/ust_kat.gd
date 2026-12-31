extends "res://scripts/kat_1.gd"
## Kat 2 (Ay Ata'nın Katı), yer altı (Erlik'in Yurdu) ve Kat 3 (Altın Kazık). Üçü aynı sahnedir;
## hangisi olduğunu bekleyen oda kaydı ya da OyunVerisi.kati_gec söyler.
##
##   Kat 1 › Kat 2 › Kat 3 › son
##             └ (terazi ≤ −40) › yer altı › Erlik'in teklifi › Kara Kuş › Kat 3
## Kat 1'in bütün işleyişi (HUD, yıl kuralları, evlilik, Oba'ya dönüş, kayıt) buradan da geçer.

const KAPI := preload("res://scenes/kat1/oda_kapisi.tscn")
const KUS_SAHNESI := "res://scenes/deneme/kus_yukselisi.tscn"
const ERLIK := preload("res://assets/sprites/yeralti/erlik.tres")
const TEKLIF_ESIGI := -30
const YULASIZ_PAYI := 0.3
const KUS_BEDELI := 0.25
const KUS_TERAZISI := 30
const SON_ESIGI := 30

const SONLAR := {
	"ak": ["Ak Son", "Utkuçı'nın ak kazı gökten indi. Altın Kazık yeniden parlıyor, atlar yıldızların çevresinde dönüyor.\nKam göğe kabul edildi; Oba'da çocuklar onun adıyla uyuyacak."],
	"denge": ["Denge Sonu", "Ne ak ne kara: kam ikisini de taşıdı. Altın Kazık yerinde duruyor.\nO gece gökte yeni bir yıldız belirdi. Yolunu yitirenler artık ona bakacak."],
	"kara": ["Kara Son", "Altın Kazık yerinde, ama gölgesi uzun. Kam Oba'ya döndüğünde köpekler ona havladı.\nErlik uzaktan gülümsüyor: bir dahaki sefere."],
	"erlik": ["Kara Son", "\"Öyleyse otur yanıma.\" Kam, Erlik'in demir tahtının dibinde yeni bir ad aldı.\nYer altının kapısı kapandı. Yukarıda, Oba'da bir davul kendi kendine sustu."],
}

const SON_RESMI := "res://assets/sonlar/%s_son.png"

## Kara Kuş kamı Kat 3'e getiriyor (kus_yukselisi.gd açar).
static var kusla_gelis := false

var kat := UstKatHaritasi.KAT2
var ust: UstOdaYoneticisi
var _taze := false
var _kus: KaraKus
var _esya_hizi := 1.0


func _enter_tree() -> void:
	var v := _oyun_verisi()
	if v != null:
		var bekleyen := int(v.pending_room_revive.get("floor_id", -1))
		_taze = not UstKatHaritasi.KATLAR.has(bekleyen)
		if not _taze:
			kat = bekleyen
		elif UstKatHaritasi.KATLAR.has(v.gecilen_kat):
			kat = v.gecilen_kat
	kart_goster = false
	ust = $OdaYoneticisi
	ust.kata_ayarla(kat)
	var veri := UstKatHaritasi.harita_verisi(kat)
	var bilgi: Dictionary = UstKatHaritasi.KATLAR[kat]
	var doku: Texture2D = load(veri["resim"])
	($Zemin as Sprite2D).texture = doku
	ust.zemin = $Zemin
	($Kamera as Camera2D).limit_right = doku.get_width()
	($Kamera as Camera2D).limit_bottom = doku.get_height()
	_cokgen_ekle(UstKatHaritasi.noktalar(veri["kenar"]), CollisionPolygon2D.BUILD_SEGMENTS)
	for e in veri["engel"]:
		_cokgen_ekle(UstKatHaritasi.noktalar(e), CollisionPolygon2D.BUILD_SOLIDS)
		ust.tabanlar.append(UstKatHaritasi.noktalar(e))
	for i in 4:
		var k: OdaKapisi = KAPI.instantiate()
		k.dal = i
		k.position = bilgi["kapilar"][i]
		$Dunya.add_child(k)
		ust.kapilar.append(k)
	for i in bilgi.get("kandiller", []).size():
		var y: Array = bilgi["kandiller"][i]
		var kandil := Kandil.new()
		kandil.sira = i
		kandil.position = y[1]
		kandil.alev = y[0] - y[1]
		$Dunya.add_child(kandil)
		ust.isiklar.append(kandil)
	if veri.has("atlar"):
		ust.atlar = AtCifti.new()
		ust.atlar.position = veri["atlar"]
		$Dunya.add_child(ust.atlar)
		ust.atlar.dustu.connect(_atlar_dustu)
	ust.karanlik = Karanlik.new()
	add_child(ust.karanlik)


func _cokgen_ekle(nokta: PackedVector2Array, kip: CollisionPolygon2D.BuildMode) -> void:
	var c := CollisionPolygon2D.new()
	c.build_mode = kip
	c.polygon = nokta
	$Duvar.add_child(c)


func _haritayi_bagla() -> void:
	var veri := UstKatHaritasi.harita_verisi(kat)
	ust.arena = UstKatHaritasi.noktalar(veri["kenar"])
	ust.yeralti_bitti.connect(_yeralti_bitti)
	ust.karanlik.kam = kam
	var m := Merdiven.new()
	m.kam = kam
	for b in veri["merdiven"]:
		m.basamaklar.append(UstKatHaritasi.noktalar(b))
	add_child(m)
	ust.merdiven = m
	hud.harita.boyutla(ust.sutun_sayisi, ust.satir_sayisi)
	_esya_hizi = UstOduller.hiz_carpani(_oyun_verisi())
	kam.hiz *= _esya_hizi
	if _taze and kat == UstKatHaritasi.YERALTI:
		var v := _oyun_verisi()
		v.azami_can_degistir(-roundi(v.azami_can * YULASIZ_PAYI))


func _basla() -> void:
	if _taze:
		_yanindakileri_getir()
	if not kusla_gelis:
		super._basla()
		return
	kusla_gelis = false
	_kus = KaraKus.new()
	dunya.add_child(_kus)
	_mesaj_goster("Kat 3: Altın Kazık", 3.0)
	_kus.indi.connect(func() -> void: super_basla(), CONNECT_ONE_SHOT)
	_kus.birak(kam, ust.giris_noktasi)


func super_basla() -> void:
	super._basla()


## Kat 1'den gelen dost (It Yılı'nın tilkisi) ve saray muhafızı yeni katta da yanındadır.
func _yanindakileri_getir() -> void:
	var v := _oyun_verisi()
	if not v.dostlar.is_empty():
		ust._dostlari_cagir()
	if v.evli:
		_muhafiz_cagir()
		_evli_oda = v.evlilik_bedeli + 1
		if v.evlilik_bedeli >= 2:
			kam.hiz *= KAFTAN_YAVASLATMASI


func _process(delta: float) -> void:
	super._process(delta)
	if hud.boss_acik_mi():
		var d := ust.boss_durumu()
		hud.boss_ayarla(d[0], d[1])


func _tehdit_goster(_acik: bool) -> void:
	pass


func _boss_sozu() -> String:
	match kat:
		UstKatHaritasi.KAT2:
			return "Celbegen! Yalnızca dolunayda yenilir."
		UstKatHaritasi.YERALTI:
			return "Kara Sokor! Kafeste ruhun var: önden vurma, elini arkadan kopar."
	return "Yedi Kardeş! İkişer gelirler. Atları koru!"


func _on_oda_basladi(sira: int, tip: int, ad: String) -> void:
	super._on_oda_basladi(sira, tip, ad)
	if sira == 0 and not ust.temiz and not ust.kayittan:
		var ek := "\nYulasız: ruhun Sokor'un kafesinde, azami canın eksildi." if kat == UstKatHaritasi.YERALTI else ""
		_mesaj_goster("%s  ·  %s%s" % [ust.kat_adi, ad, ek], 4.0)


# ---------------------------------------------------------------- ödüller

func _ust_odul_mu(tip: int) -> bool:
	return tip in [OdaYoneticisi.Tip.ELIT, OdaYoneticisi.Tip.BOSS]


func _odul_basligi(tip: int) -> String:
	return ust.boss_adi + " Yenildi" if tip == OdaYoneticisi.Tip.BOSS else super._odul_basligi(tip)


func _odul_aciklamasi(tip: int) -> String:
	if tip == OdaYoneticisi.Tip.BOSS:
		return "Ay Ata yüzünü açtı. Geride kalanlardan birini al." if kat == UstKatHaritasi.KAT2 else "Kafes açıldı, ruhun geri döndü. Canın doldu.\nGeride kalanlardan birini al."
	return "Geride kalanlardan birini al." if tip == OdaYoneticisi.Tip.ELIT else super._odul_aciklamasi(tip)


func _odul_secenekleri(tip: int) -> Array[Dictionary]:
	if _ust_odul_mu(tip):
		return UstOduller.secenekler(kat, tip == OdaYoneticisi.Tip.BOSS, _oyun_verisi())
	var s := super._odul_secenekleri(tip)
	if tip == OdaYoneticisi.Tip.SUNAK and kat == UstKatHaritasi.YERALTI:
		# Aşağıda Ak sunaklar susar; kara el istemeyen kam boş geçebilir.
		for o in s:
			if int(o["terazi"]) > 0:
				o["aktif"] = false
				o["aciklama"] = "Işığı buraya ulaşmıyor"
		s.append({"kimlik": "gec", "metin": "Eğilmeden geç", "aciklama": "", "aktif": true, "terazi": 0})
	return s


func _odulu_uygula(secenek: Dictionary) -> String:
	match str(secenek["kimlik"]):
		"ust":
			var mesaj := UstOduller.uygula(secenek, _oyun_verisi())
			var yeni := UstOduller.hiz_carpani(_oyun_verisi())
			kam.hiz *= yeni / _esya_hizi
			_esya_hizi = yeni
			return mesaj
		"gec":
			return "Kam başını eğmedi."
	return super._odulu_uygula(secenek)


func _on_secim_yapildi(secenek: Dictionary) -> void:
	match str(secenek["kimlik"]):
		"erlik_kabul":
			_son_goster("erlik")
		"erlik_red":
			_kusu_cagir()
		"son":
			ust.bitti = true
			obaya_don()
		_:
			super._on_secim_yapildi(secenek)


func _yol_sozu() -> String:
	if kat == UstKatHaritasi.YERALTI:
		return "Ruhun sana döndü."
	return "Yer yarıldı: sağdaki kapı aşağı iniyor." if ust.asagi_mi() else "Yol açıldı: sağda Altın Kazık, solda Oba."


# ---------------------------------------------------------------- kat sonu

func _on_kat_bitti(atlar_ayakta: bool) -> void:
	var v := _oyun_verisi()
	v.yildiz_tozu += 1
	hud.boss_goster(false)
	match kat:
		UstKatHaritasi.YERALTI:
			v.azami_can_degistir(roundi(v.azami_can / (1.0 - YULASIZ_PAYI) * YULASIZ_PAYI))
			v.can_doldur(&"dinlenme")
		UstKatHaritasi.KAT3:
			if atlar_ayakta:
				v.kut_ekle(20)
			_son_goster("ak" if v.ak_kara >= SON_ESIGI else "kara" if v.ak_kara <= -SON_ESIGI else "denge", "\nİki at da ayakta: +20 Kut" if atlar_ayakta else "")
	_durumu_guncelle()


func _son_goster(ad: String, ek := "") -> void:
	var son: Array = SONLAR[ad]
	_oyun_verisi().set_meta("son_gorulen_son", ad)
	secim_paneli.goster(son[0], son[1] + ek, [{"kimlik": "son", "metin": "Oba'ya dön", "aciklama": "", "aktif": true, "terazi": 0}] as Array[Dictionary], false, load(SON_RESMI % ad))


func _atlar_dustu() -> void:
	if ust.oda_tipi() == OdaYoneticisi.Tip.BOSS:
		_mesaj_goster("Atlar kaçtı! Kardeşler güçlendi.", 3.0)
		for b in ust.bosslar:
			if is_instance_valid(b):
				b.hiz *= 1.2
	else:
		_mesaj_goster("Atlar kaçtı! Bu katta düşmanlar daha sert vuracak.", 3.0)
	ust.kat_hasar_carpani *= 1.1


func _on_kat_cikisi(ileri: bool) -> void:
	if not ileri:
		obaya_don()
		return
	var sonraki := UstKatHaritasi.YERALTI if ust.asagi_mi() else UstKatHaritasi.KAT3
	if GecisEfekti.sahneye(get_tree(), KAT2_SAHNESI):
		_oyun_verisi().kati_gec(sonraki)


## Ruh kurtuldu. Kara'ya yakın kama Erlik tahtından seslenir; değilse Kara Kuş gelir.
func _yeralti_bitti() -> void:
	if _oyun_verisi().ak_kara > TEKLIF_ESIGI:
		_kusu_cagir()
		return
	var e := DusmanAnimatoru.new()
	dunya.add_child(e)
	e.kur(ERLIK, float(ERLIK.get_meta("boy_piksel")))
	e.position = ust.alan.icine_al(kam.global_position + Vector2(64, -6), 16.0)
	e.yone_bak(kam.global_position - e.position)
	e.modulate.a = 0.0
	e.create_tween().tween_property(e, "modulate:a", 1.0, 0.8)
	_mesaj_goster("Erlik geldi...", 2.0)
	await get_tree().create_timer(1.8).timeout
	if not is_inside_tree() or kam.olu:
		return
	secim_paneli.goster("Erlik'in Teklifi", "\"Yukarıda seni kim bekliyor? İçin çoktan bizden.\nKal; sana ölümsüz bir ad, demirden bir taht vereyim.\"", [
		{"kimlik": "erlik_red", "metin": "Reddet", "aciklama": "Kara Kuş'u çağır, göğe dön", "aktif": true, "terazi": 0},
		{"kimlik": "erlik_kabul", "metin": "Kabul et", "aciklama": "Yolculuk burada biter", "aktif": true, "terazi": 0}] as Array[Dictionary], true)


func _kusu_cagir() -> void:
	_mesaj_goster("Kara Kuş geliyor!", 2.0)
	var engeller: Array[PackedVector2Array] = ust.tabanlar
	_kus = KaraKus.new()
	dunya.add_child(_kus)
	kam.etkilesim_menzili = KaraKus.BINME_MENZILI
	_kus.indi.connect(_mesaj_goster.bind("Kara Kuş seni yukarı taşıyacak: yanına git, E'ye bas", 0.0))
	_kus.kalkti.connect(_kusla_kalk)
	_kus.gel(KaraKus.inis_yeri(kam.global_position + Vector2(110.0, 0.0), ust.arena, engeller))


## Kuşu kendi etiyle besler: azami can eksilir, terazi Ak'a döner.
func _kusla_kalk() -> void:
	var v := _oyun_verisi()
	v.azami_can_degistir(-roundi(v.azami_can * KUS_BEDELI))
	v.terazi_kaydir(KUS_TERAZISI)
	v.kati_gec(UstKatHaritasi.KAT3)
	get_tree().change_scene_to_file(KUS_SAHNESI)
