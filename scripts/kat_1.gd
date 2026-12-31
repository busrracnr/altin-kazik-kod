extends Node2D
## Kat 1: Kayın Ormanı (Yeryüzü). Engel 1.
##
## Sahne (scenes/kat_1.tscn): ArkaPlan (zemin görseli, 2x) · Cevre (kenar ağaçları ve nehir)
## · ArenaSiniri (oynanabilir alan) · Dunya (y-sıralı: Engeller [sunak, sütun, kaya; araclar/
## engelleri_uret.py yazar], kapılar, kam, düşmanlar, varlıklar) · OnSis (ön parallax sis) · Kamera · OdaYoneticisi · Arayuz (KatHud).
## Bu script: seçili kamı yerleştirir, Yazgı Kartı'nı ve seçim ekranlarını açar, HUD'u besler,
## yıl kurallarının kat tarafını (Yunt süresi, Luu Akçası, Koy evliliği) yürütür.
## Kıyand yenilince sağ kemer Kat 2'ye açılır.
## Kam düşerse Oba'ya döner; oradaki YOLA ÇIK öldüğü odayı, girerkenki canıyla açar. Esc / "Oba'ya Dön" ile her an çıkılabilir.

const OBA_SAHNESI := "res://scenes/bozkir_haritasi.tscn"
## Kat 2, yer altı ve Kat 3 aynı sahnedir (scripts/ustkat/ust_kat.gd); hangisi olduğunu kati_gec söyler.
const KAT2_SAHNESI := "res://scenes/ust_kat.tscn"
const ERKEK_SAHNESI := "res://scenes/erkekkarakter.tscn"
const KADIN_SAHNESI := "res://scenes/kadınkarakter.tscn"
const KAFTAN_YAVASLATMASI := 0.85

@export var donus_bekleme := 1.6
@export_group("Yunt Yılı")
@export var yunt_suresi := 60.0
@export var yunt_elit_suresi := 90.0
@export var yunt_hasar_araligi := 3.0
@export_group("")

@onready var dunya: Node2D = $Dunya
@onready var kamera: Camera2D = $Kamera
@onready var oda_yoneticisi: OdaYoneticisi = $OdaYoneticisi
@onready var hud: KatHud = $Arayuz

var kam: KamOyuncu
var secim_paneli: SecimPaneli
var yazgi_karti: YazgiKarti
var _kabus: ColorRect
var _gok_isigi: ColorRect
var _yunt_acik := false
var _yunt_kalan := 0.0
var _yunt_toplam := 0.0
var _evli_oda := 0
var _muhafiz: SarayMuhafizi
var _donuluyor := false
## Yazgı Kartı yolculuğun başında (Kat 1) okunur; üst katlarda yeniden açılmaz.
var kart_goster := true


func _ready() -> void:
	var veri := _oyun_verisi()
	# Bir odada düştüyse ya da yarıda bıraktıysa yolculuk sürer: YOLA ÇIK o odayı açar.
	# Değilse yeni kata giriliyordur ve can yenilenir (ilk odanın can kaydından önce).
	var dirilis: Dictionary = veri.kata_gir(oda_yoneticisi.kat) if veri != null else {}

	_kami_yerlestir()
	_arayuzu_kur()

	oda_yoneticisi.dunya = dunya
	oda_yoneticisi.kam = kam
	oda_yoneticisi.oda_basladi.connect(_on_oda_basladi)
	oda_yoneticisi.dalga_basladi.connect(_on_dalga_basladi)
	oda_yoneticisi.oda_temizlendi.connect(_on_oda_temizlendi)
	oda_yoneticisi.secim_istendi.connect(_on_secim_istendi)
	oda_yoneticisi.kat_bitti.connect(_on_kat_bitti)
	oda_yoneticisi.dusman_dogdu.connect(_on_dusman_dogdu)
	oda_yoneticisi.kat_cikisi.connect(_on_kat_cikisi)
	oda_yoneticisi.bildirim.connect(_mesaj_goster.bind(2.4))
	_haritayi_bagla()

	if veri != null:
		for s in ["kut_degisti", "can_degisti", "terazi_degisti", "akca_degisti"]:
			if veri.has_signal(s):
				veri.connect(s, _on_veri_degisti)
		veri.can_yenilendi.connect(_on_can_yenilendi)

	if kam != null:
		kam.global_position = oda_yoneticisi.dunyaya(oda_yoneticisi.giris_noktasi)
		kamera.global_position = kam.global_position
		kamera.reset_smoothing()
	if dirilis.is_empty() and kart_goster and veri != null:
		veri.gok_acilan = 0  # yeni yolculuk: gök yeniden açılacak
	# Yazgı seçildiyse önce kart okunur; ilk oda (ve düşmanlar) kart kapanınca kurulur.
	if veri != null and veri.yazgi_secildi and int(veri.secilen_takvim_yili) >= 0:
		hud.serit.yazgi_ayarla(veri.secilen_takvim_yili, veri.aktif_takimyildiz, veri.secilen_ay_evresi, veri.gok_acilan)
	if not dirilis.is_empty():
		_odaya_don(dirilis)
	elif kart_goster and veri != null and veri.yazgi_secildi and int(veri.secilen_takvim_yili) >= 0:
		yazgi_karti.kapandi.connect(oda_yoneticisi.baslat)
		yazgi_karti.goster(veri)
	else:
		_basla()
	_durumu_guncelle()


func _basla() -> void:
	oda_yoneticisi.baslat()


## Kapılar, engeller ve yürünen alan oda yöneticisine verilir.
func _haritayi_bagla() -> void:
	for k in [$Dunya/SagKapi, $Dunya/SolKapi, $Dunya/PatikaKapisi, $Dunya/GeriKapisi]:
		oda_yoneticisi.kapilar.append(k as OdaKapisi)
	for c in $Dunya/Calilar.get_children():
		oda_yoneticisi.calilar.append(c as Cali)
	for e in $Dunya/Engeller.get_children():
		var t: CollisionPolygon2D = e.get_node("Taban")
		oda_yoneticisi.tabanlar.append(t.global_transform * t.polygon)
	oda_yoneticisi.sunak = $Dunya/Engeller/Sunak
	oda_yoneticisi.arena = $ArenaSiniri/Kenar.polygon


## Kaldığı oda baştan kurulur; kam kısa süre dokunulmazdır.
func _odaya_don(kayit: Dictionary) -> void:
	var veri := _oyun_verisi()
	if veri.evli:
		_muhafiz_cagir()
		_evli_oda = veri.evlilik_bedeli + 1
		if veri.evlilik_bedeli >= 2:
			kam.hiz *= KAFTAN_YAVASLATMASI
	oda_yoneticisi.baslat(kayit)
	kam.dirilis_korumasi()


func _process(delta: float) -> void:
	if kam != null and is_instance_valid(kam):
		kamera.global_position = kam.global_position
	if hud.boss_acik_mi():
		var k := oda_yoneticisi.kiyand
		if k != null and is_instance_valid(k):
			hud.boss_ayarla(k.can_orani(), "Kıyand%s" % ("  ·  Saplandı!" if k.durum == Kiyand.Durum.SAPLANDI else ("  ·  Öfkeli" if k.ofkeli else "")))
	_yunt_isle(delta)


## Yunt Yılı: savaş odasında süre dolunca kam her yunt_hasar_araligi saniyede 1 hasar alır.
func _yunt_isle(delta: float) -> void:
	if not _yunt_acik:
		return
	if oda_yoneticisi.temiz or kam == null or kam.olu:
		_yunt_acik = false
		hud.serit.yaris_gizle()
		return
	var once := _yunt_kalan
	_yunt_kalan -= delta
	hud.serit.yaris_goster(_yunt_kalan, _yunt_toplam)
	if _yunt_kalan <= 0.0:
		if once > 0.0:
			_mesaj_goster("Süre doldu! Odayı bitir.", 1.8)
		if floori(-_yunt_kalan / yunt_hasar_araligi) > floori(-minf(once, 0.0) / yunt_hasar_araligi):
			kam.hasar_al(1)


func _oyun_verisi() -> Node:
	return get_node_or_null("/root/OyunVerisi")


# ---------------------------------------------------------------- kam

func _kami_yerlestir() -> void:
	var veri := _oyun_verisi()
	var erkek: bool = veri != null and veri.has_method("erkek_secili_mi") and bool(veri.erkek_secili_mi())
	var yol := ERKEK_SAHNESI if erkek else KADIN_SAHNESI
	var sahne := load(yol) as PackedScene
	if sahne == null:
		push_error("Kam sahnesi yüklenemedi: " + yol)
		return
	var dugum := sahne.instantiate()
	kam = dugum as KamOyuncu
	if kam == null:
		push_error("Kam sahnesi KamOyuncu değil: " + yol)
		dugum.queue_free()
		return
	kam.name = "Kam"
	kam.savas_acik = true
	dunya.add_child(kam)
	hud.davul.kam = kam
	kam.oldu.connect(_kam_dustu)
	kam.kabus_basladi.connect(_kabus_goster)
	kam.dusman_oldurdu.connect(_on_kam_dusman_oldurdu)


## Kafatası Kadeh: her öldürmede +1 can.
func _on_kam_dusman_oldurdu(_d: Node) -> void:
	var veri := _oyun_verisi()
	if veri != null and veri.has_method("esya_var_mi") and veri.esya_var_mi(OdulTablosu.KAFATASI_KADEH):
		veri.heal_kam(1, &"kafatasi_kadeh")
	if veri != null and veri.yil_mi(veri.YIL_LUU):
		veri.akca_ekle(randi_range(2, 4))


func _kam_dustu() -> void:
	if not is_inside_tree():
		return  # Esc ile çoktan Oba'ya dönüldü
	_mesaj_goster("Kamın ruhu Oba'ya çekiliyor...", 0.0)
	await get_tree().create_timer(donus_bekleme).timeout
	while is_inside_tree() and GecisEfekti.suruyor(get_tree()):
		await get_tree().process_frame  # oda geçişi sürerken düştüyse önce o bitsin
	if not is_inside_tree() or _donuluyor:
		return
	obaya_don()


# ---------------------------------------------------------------- oda olayları

func _on_oda_basladi(_sira: int, tip: int, ad: String) -> void:
	hud.boss_goster(tip == OdaYoneticisi.Tip.BOSS)
	# Göz ve alevli kafalar savaş odalarında belirir; sunak, ocak gibi odalar sakin kalır.
	_tehdit_goster(not oda_yoneticisi.temiz and tip in [OdaYoneticisi.Tip.SAVAS, OdaYoneticisi.Tip.ELIT, OdaYoneticisi.Tip.BOSS])
	var metin := ad
	match tip if not oda_yoneticisi.temiz else -1:
		OdaYoneticisi.Tip.BOSS:
			metin = _boss_sozu()
			Ses.cal("boss_gel")
	_mesaj_goster(metin, 2.2)
	kamera.global_position = kam.global_position
	kamera.reset_smoothing()

	var veri := _oyun_verisi()
	if veri != null and veri.has_method("oda_basladi"):
		veri.oda_basladi()
	var gok := oda_yoneticisi.gok_olayi
	_gok_isigi.color = gok.get("isik", Color(0, 0, 0, 0))
	if not gok.is_empty():
		hud.gok_karti.goster(gok["ad"], gok["soz"], gok["renk"], 3.4, GokGorseli.amblem(gok["ad"]))

	if kam.etkiler != null and not oda_yoneticisi.temiz and tip in [OdaYoneticisi.Tip.SAVAS, OdaYoneticisi.Tip.ELIT, OdaYoneticisi.Tip.BOSS]:
		kam.etkiler.savas_basladi(oda_yoneticisi)
	_yunt_acik = veri != null and veri.yil_mi(veri.YIL_YUNT) and tip in [OdaYoneticisi.Tip.SAVAS, OdaYoneticisi.Tip.ELIT]
	_yunt_toplam = yunt_elit_suresi if tip == OdaYoneticisi.Tip.ELIT else yunt_suresi
	_yunt_kalan = _yunt_toplam
	if not _yunt_acik:
		hud.serit.yaris_gizle()
	if not oda_yoneticisi.temiz and not oda_yoneticisi.kayittan:
		_saraydan_haber()  # geri dönülen ve yeniden denenen oda sayılmaz
	_durumu_guncelle()


func _tehdit_goster(acik: bool) -> void:
	$Susler/Tehdit.visible = acik


func _boss_sozu() -> String:
	return "Kıyand! Ak Geyik'i koru!"


## Evliliğin ilk odasında yalnızca iyi taraf görünür; sonraki üç odada bedeller sırayla çıkar.
func _saraydan_haber() -> void:
	var veri := _oyun_verisi()
	if veri == null or not veri.evli:
		return
	_evli_oda += 1
	if _evli_oda < 2:
		return
	var haber: String = veri.saray_haberi()
	if haber == "":
		return
	if veri.evlilik_bedeli == 2 and "hiz" in kam:
		kam.hiz *= KAFTAN_YAVASLATMASI
	hud.saray_karti.goster("Saraydan haber", haber, Color(1.0, 0.62, 0.55), 5.0)


func _on_dalga_basladi(dalga: int, toplam: int) -> void:
	if oda_yoneticisi.oda_tipi() != OdaYoneticisi.Tip.BOSS and toplam > 1:
		_mesaj_goster("Dalga %d/%d" % [dalga, toplam], 1.2)
	_durumu_guncelle()


func _on_dusman_dogdu(d: EnemyBase) -> void:
	d.oldu.connect(_on_dusman_oldu)
	if kam != null and kam.etkiler != null:
		d.oldu.connect(kam.etkiler.dusman_oldu)
	if d is Kiyand:
		d.faz_degisti.connect(func(_f: int) -> void: _mesaj_goster("Kıyand sana döndü! Ağacı arkana al.", 2.4))
		d.boynuz_saplandi.connect(_mesaj_goster.bind("Boynuzu ağaca saplandı! Şimdi vur!", 2.0))
		d.hucum_karsilandi.connect(_mesaj_goster.bind("Hücumu karşıladın!", 1.2))
		d.boynuz_saplandi.connect(Ses.cal.bind("yere_vurus"))
		d.ofkelendi.connect(_mesaj_goster.bind("Kıyand öfkelendi!", 1.8))


func _on_dusman_oldu(_d: Dusman) -> void:
	_durumu_guncelle.call_deferred()


func _on_oda_temizlendi(_sira: int) -> void:
	if oda_yoneticisi.oda_tipi() in [OdaYoneticisi.Tip.SAVAS, OdaYoneticisi.Tip.ELIT]:
		Ses.cal("oda_temiz")
	if oda_yoneticisi.oda_tipi() == OdaYoneticisi.Tip.SAVAS:
		_gogu_ac()
		_mesaj_goster("Oda temizlendi! Yolunu seç." if oda_yoneticisi.komsular(oda_yoneticisi.konum).size() > 1 else "Oda temizlendi! Sağdaki kapı açıldı.", 2.4)
	_durumu_guncelle()


## Yolculuğun başında yalnız yılın hayvanı görünür. Temizlenen ilk savaş odası ay evresini, ikincisi
## takımyıldızı, üçüncüsü yazgı sözünü açar. Ay ve takımyıldızın gücü o anda başlar (GokGucleri).
func _gogu_ac() -> void:
	var veri := _oyun_verisi()
	if veri == null or not veri.yazgi_secildi or int(veri.secilen_takvim_yili) < 0 or veri.gok_acilan >= 3:
		return
	veri.gok_acilan += 1
	hud.serit.ac(veri.gok_acilan)
	match int(veri.gok_acilan):
		1:
			var a := GokGucleri.ay(veri)
			hud.gok_karti.goster(YazgiKarti.MENU.AY_EVRELERI[a]["ad"], GokGucleri.AY_METNI[a], Color(0.8, 0.88, 1.0), 5.0, GokSeridi.ay_karesi(a) if a > 0 else null)
		2:
			var y := GokGucleri.yildiz(veri)
			hud.gok_karti.goster(y, GokGucleri.YILDIZ_METNI.get(y, ""), Color(0.72, 0.85, 1.0), 5.0)
		3:
			if str(veri.yazgi_sozu) != "":
				hud.gok_karti.goster("Yazgı sözü", str(veri.yazgi_sozu), Color(0.95, 0.85, 0.6), 5.0)


## yenilenebilir: Tavşancıl Gözü'nün bu seçimdeki hakkı duruyor mu?
func _on_secim_istendi(tip: int, yenilenebilir := true) -> void:
	var secenekler := _odul_secenekleri(tip)
	var ganimet := tip in [OdaYoneticisi.Tip.SAVAS, OdaYoneticisi.Tip.ELIT, OdaYoneticisi.Tip.BOSS]
	if ganimet and yenilenebilir and GokHaritasi.var_mi(_oyun_verisi(), "tavsancil_gozu") and _oyun_verisi().harita_karisik:
		secenekler.append({"kimlik": "yenile", "metin": "Tavşancıl Gözü", "aciklama": "Başka eşyalara bak", "aktif": true, "terazi": 0})
	secim_paneli.goster(_odul_basligi(tip), _odul_aciklamasi(tip), secenekler, ganimet or tip in [OdaYoneticisi.Tip.SUNAK, OdaYoneticisi.Tip.KERVAN])


func _odul_basligi(tip: int) -> String:
	return OdulTablosu.baslik(tip)


func _odul_aciklamasi(tip: int) -> String:
	return OdulTablosu.aciklama(tip, _oyun_verisi())


func _odul_secenekleri(tip: int) -> Array[Dictionary]:
	return OdulTablosu.secenekler(tip, _oyun_verisi())


func _odulu_uygula(secenek: Dictionary) -> String:
	return OdulTablosu.uygula(secenek, _oyun_verisi())


func _on_secim_yapildi(secenek: Dictionary) -> void:
	if str(secenek.get("kimlik", "")) == "yenile":
		_on_secim_istendi(oda_yoneticisi.oda_tipi(), false)
		return
	var mesaj := _odulu_uygula(secenek)
	if kam != null and is_instance_valid(kam) and mesaj != "":
		kam.guclen()  # lütuf / güçlenme
	_mesaj_goster(mesaj, 2.5)
	if str(secenek.get("kimlik", "")) == "evlen":
		_muhafiz_cagir()
	if int(secenek.get("fiyat", 0)) > 0:
		_on_secim_istendi(OdaYoneticisi.Tip.LUU)  # tüccar vedalaşana kadar satar
		return
	oda_yoneticisi.secim_tamamlandi()
	if oda_yoneticisi.oda_tipi() == OdaYoneticisi.Tip.BOSS:
		_mesaj_goster(_yol_sozu(), 4.0)
	_durumu_guncelle()


func _yol_sozu() -> String:
	return "Yol açıldı: sağda Kat 2, solda Oba."


func _muhafiz_cagir() -> void:
	if _muhafiz != null or kam == null:
		return
	_evli_oda = 0
	_muhafiz = SarayMuhafizi.new()
	_muhafiz.name = "SarayMuhafizi"
	_muhafiz.kam = kam
	_muhafiz.position = kam.position + Vector2(-26, 4)
	dunya.add_child(_muhafiz)


func _on_kat_bitti(geyik_kurtuldu: bool) -> void:
	OdulTablosu.kat_sonu_uygula(_oyun_verisi(), geyik_kurtuldu)
	hud.boss_goster(false)
	if geyik_kurtuldu:
		_mesaj_goster("Ak Geyik kurtuldu: canın yenilendi.", 3.0)
	_durumu_guncelle()


## Boss sonrası kapılar.
func _on_kat_cikisi(ileri: bool) -> void:
	if not ileri:
		obaya_don()
		return
	if ResourceLoader.exists(KAT2_SAHNESI):
		if GecisEfekti.sahneye(get_tree(), KAT2_SAHNESI) and _oyun_verisi() != null:
			_oyun_verisi().kati_gec(oda_yoneticisi.kat + 1)  # yolculuk sürer, can yeni katta yenilenir
		return
	_mesaj_goster("Ay Ata'nın Katı henüz uykuda. Ruhun Oba'ya dönüyor...", 0.0)
	await get_tree().create_timer(2.2).timeout
	if is_inside_tree():
		obaya_don()


## Her iyileşme kamın üstünde yazar: can hiçbir zaman sebepsiz artmış görünmesin.
func _on_can_yenilendi(miktar: int, _kaynak: StringName) -> void:
	if not is_inside_tree() or kam == null or kam.olu:
		return
	Ses.cal("can")
	var l := Label.new()
	l.name = "CanYazisi"
	l.text = "+%d Can" % miktar
	l.add_theme_font_size_override("font_size", 8)
	l.add_theme_color_override("font_color", Color(1.0, 0.62, 0.6))
	l.add_theme_color_override("font_outline_color", Color(0.1, 0.02, 0.04))
	l.add_theme_constant_override("outline_size", 3)
	l.z_index = 60
	l.position = kam.position + Vector2(-14, -66)
	dunya.add_child(l)
	var t := l.create_tween()
	t.tween_property(l, "position:y", l.position.y - 14.0, 0.9)
	t.parallel().tween_property(l, "modulate:a", 0.0, 0.9).set_ease(Tween.EASE_IN)
	t.tween_callback(l.queue_free)


func _on_veri_degisti(_a = null, _b = null) -> void:
	_durumu_guncelle()


# ---------------------------------------------------------------- arayüz

func _arayuzu_kur() -> void:
	hud.harita.yonetici = oda_yoneticisi

	# Arayüzün altında, oyunun üstünde: gök olayının ışığı, Kara Albıs kâbusu.
	var katman := CanvasLayer.new()
	katman.name = "Kabus"
	katman.layer = 5
	add_child(katman)
	_gok_isigi = _tam_ekran_renk(katman, "GokIsigi", Color(0, 0, 0, 0))
	_kabus = _tam_ekran_renk(katman, "KabusKarartmasi", Color(0.02, 0.0, 0.03, 0.0))

	yazgi_karti = YazgiKarti.new()
	yazgi_karti.name = "YazgiKarti"
	add_child(yazgi_karti)

	secim_paneli = SecimPaneli.new()
	secim_paneli.name = "SecimPaneli"
	add_child(secim_paneli)
	secim_paneli.secildi.connect(_on_secim_yapildi)


func _tam_ekran_renk(katman: CanvasLayer, ad: String, renk: Color) -> ColorRect:
	var c := ColorRect.new()
	c.name = ad
	c.color = renk
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.set_anchors_preset(Control.PRESET_FULL_RECT)
	katman.add_child(c)
	return c


func _kabus_goster(sure: float) -> void:
	var tw := create_tween()
	tw.tween_property(_kabus, "color:a", 0.88, 0.15)
	tw.tween_interval(maxf(sure - 0.9, 0.2))
	tw.tween_property(_kabus, "color:a", 0.0, 0.75)


func kabus_aktif_mi() -> bool:
	return _kabus != null and _kabus.color.a > 0.3


func _durumu_guncelle() -> void:
	if not is_inside_tree():
		return  # Oba'ya dönerken değerler değişir; bu sahne artık ağaçta değildir
	var veri := _oyun_verisi()
	if veri == null:
		return
	hud.durum_ayarla(veri.can, veri.azami_can, veri.kut, veri.akca if veri.yil_mi(veri.YIL_LUU) else -1)
	hud.sayac_ayarla(oda_yoneticisi.kalan_dusman(), get_tree().get_nodes_in_group("dostlar").size())
	hud.davul.terazi_ayarla(veri.ak_kara)


func _mesaj_goster(metin: String, sure: float) -> void:
	hud.mesaj_goster(metin, sure)


func obaya_don() -> void:
	if _donuluyor:
		return
	var veri := _oyun_verisi()  # sade geçişten sonra bu sahne ağaçta değildir
	var olum := oda_yoneticisi.olum_bilgisi()
	var kat_bitti := oda_yoneticisi.kat_bitti_mi()
	var oda_bitti := oda_yoneticisi.cikisa_hazirla()
	if not GecisEfekti.sade(get_tree(), OBA_SAHNESI):
		return
	_donuluyor = true
	if veri == null or _yolculugu_birak(veri, olum, kat_bitti, oda_bitti):
		return  # yolculuk sürüyor: YOLA ÇIK bu odayı açar
	if veri.esya_var_mi(OdulTablosu.ALTIN_KESE) and veri.akca >= 10:
		@warning_ignore("integer_division")
		veri.kut_ekle(veri.akca / 10)
	veri.evliligi_bitir()  # evlilik yolculukla biter


## Kaldığı odayı saklar. Kat bittiyse saklanacak oda yoktur: false.
func _yolculugu_birak(veri: Node, olum: Dictionary, kat_bitti: bool, oda_bitti: bool) -> bool:
	if veri.can <= 0:
		return veri.olumu_kaydet(olum)
	if kat_bitti:
		veri.yolculugu_unut()
		return false
	return veri.yolculugu_beklet(oda_bitti)


## Oyun penceresi kapanıyor: yolculuk diske yazılır, sonraki açılışta sürer.
func _notification(ne: int) -> void:
	if ne != NOTIFICATION_WM_CLOSE_REQUEST or _donuluyor or not is_inside_tree() or oda_yoneticisi == null:
		return
	_donuluyor = true
	_yolculugu_birak(_oyun_verisi(), oda_yoneticisi.olum_bilgisi(), oda_yoneticisi.kat_bitti_mi(), oda_yoneticisi.cikisa_hazirla())


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") and not secim_paneli.acik_mi():
		get_viewport().set_input_as_handled()
		Duraklat.ac()
