class_name UstOdaYoneticisi
extends OdaYoneticisi
## Kat 2, yer altı ve Kat 3'ün oda / dalga yöneticisi. Oda akışı, kayıt, gök olayları ve kapılar
## Kat 1 ile aynıdır (OdaYoneticisi); burada katın haritası, düşmanları, ışığı, atları ve
## bossları vardır.

## Yer altının boss'u yenildi ve ödül seçildi: Erlik'in teklifi ya da Kara Kuş gelir.
signal yeralti_bitti

const AY_ISIGI := Vector2(688, 625)
const AY_ISIGI_YARICAPI := 215.0
const AYAZ_ARALIGI := 1.4
const SEL_ALANI := [100, 440, 495, 440, 495, 458, 540, 484, 612, 492, 763, 492, 835, 484, 882, 458, 882, 440, 1275, 440, 1278, 475, 1010, 610, 920, 655, 690, 735, 440, 660, 345, 605, 100, 475]
const SEL_YAVASLATMA := 0.55
## Yedi Kardeş'in geliş sırası; meydanda hep iki kardeş olur.
const KARDES_SIRASI := [5, 1, 6, 2, 3, 4, 7]
const KURT_SAYISI := 7

@export var dalga_kuresi := 2

## UstKat verir.
var isiklar: Array[Kandil] = []
var atlar: AtCifti
var karanlik: Karanlik
var merdiven: Merdiven
var zemin: Node2D
## Yolculuk bitti (son sahnesi görüldü).
var bitti := false
var bosslar: Array[UstDusman] = []
var _boss_can_toplami := 0.0
var _bekleyen_kardesler: Array = []
var _bekleyen_kurtlar := 0
var _karart_kalan := 0.0
var _ayaz := 0.0
var _sel_kalan := 0.0
var _sel: Polygon2D
var _bekliyordu := false


func kata_ayarla(yeni: int) -> void:
	kat = yeni
	var k: Dictionary = UstKatHaritasi.KATLAR[kat]
	olcek = 1.0
	baslangic = UstKatHaritasi.baslangic(kat)
	giris_noktasi = k["giris"]
	dogum_duzenleri = k["duzenler"]
	donus_noktalari = k["donus"]
	kat_adi = k["ad"]
	boss_adi = k["boss"]
	sutun_sayisi = UstKatHaritasi.sutun_sayisi(kat)
	satir_sayisi = 3
	can_seviye_payi = 0.05
	dogum_guvenli_mesafe = 110.0
	# Buz çizimi Kat 1'in zeminidir, kısrak koşusu Kat 1'in çayırıdır; yer altından gök görünmez.
	olmayan_olaylar = ["Ülker'in Soğuğu", "Yedi Kurt Koşusu"]
	if kat == UstKatHaritasi.YERALTI:
		olmayan_olaylar = GokOlaylari.OLAYLAR.map(func(o: Dictionary) -> String: return o["ad"])


func _haritayi_kur() -> void:
	super._haritayi_kur()
	harita = UstKatHaritasi.KATLAR[kat]["odalar"].duplicate(true)
	HaritaKaristir.karistir(harita, tohum, UstKatHaritasi.GRUPLAR[kat])


func _alan_kur(v: PackedVector2Array) -> ArenaAlani:
	return UstAlan.new(kat, v, tabanlar)


func dusman_seviyesi() -> float:
	return UstKatHaritasi.KATLAR[kat]["seviye"] + sira + 1 + dalga * dalga_seviye_payi


func oda_baslat(id: String, giris := Vector2.INF, kayit: Dictionary = {}) -> void:
	if harita.has(id):
		_ortami_hazirla(harita[id])
	super.oda_baslat(id, giris, kayit)


## Işıklar yanar, atlar yerine döner, önceki odanın karanlığı ve seli kalkar.
func _ortami_hazirla(o: Dictionary) -> void:
	bosslar.clear()
	_bekleyen_kardesler = []
	_bekleyen_kurtlar = 0
	_karart_kalan = 0.0
	_sel_bitir()
	_bekliyordu = false
	for k in isiklar:
		k._ayarla(true)
	if atlar != null:
		atlar.hazirla(int(o.get("atlar", 0)))
	if zemin != null:
		zemin.modulate = o.get("renk", Color.WHITE)
	karanlik.merkez = Vector2.INF
	karanlik.yaricap = 120.0
	karanlik.hedef = 0.0


func _physics_process(delta: float) -> void:
	super._physics_process(delta)
	if _kam_olu_mu():
		return
	if _dalga_bekleniyor and not _bekliyordu:
		can_kuresi_birak(dogum_duzenleri["dagik"].pick_random())
	_bekliyordu = _dalga_bekleniyor
	if savas_suruyor_mu() and oda_tipi() == Tip.BOSS:
		_alan_disini_topla(delta)
	_karart_kalan = maxf(_karart_kalan - delta, 0.0)
	_sel_kalan = maxf(_sel_kalan - delta, 0.0)
	if _sel != null and _sel_kalan <= 0.0:
		_sel_bitir()
	if merdiven != null:
		var suda: bool = _sel != null and kam != null and Geometry2D.is_point_in_polygon(kam.global_position, _sel.polygon)
		merdiven.ek_carpan = SEL_YAVASLATMA if suda else 1.0
	_isigi_guncelle(delta)


func _isigi_guncelle(delta: float) -> void:
	var c := _celbegen()
	if c != null and not c.dolunay:
		karanlik.merkez = AY_ISIGI
		karanlik.yaricap = AY_ISIGI_YARICAPI
		karanlik.hedef = 0.86
		if kam != null and not UstDusman.icinde(kam.global_position, AY_ISIGI, AY_ISIGI_YARICAPI * 1.08):
			_ayaz += delta
			if _ayaz >= AYAZ_ARALIGI:
				_ayaz = 0.0
				kam.call("hasar_al", 1)
				bildirim.emit("Ayaz ısırıyor: ay ışığına dön!")
		else:
			_ayaz = 0.0
		return
	karanlik.merkez = Vector2.INF
	var sonuk := isiklar.size() - _yanan()
	karanlik.hedef = 0.9 if _karart_kalan > 0.0 else 0.82 * sonuk / maxf(isiklar.size(), 1.0)
	karanlik.yaricap = 105.0 if karanlik_mi() else 170.0


func _celbegen() -> Celbegen:
	for b in bosslar:
		if is_instance_valid(b) and b is Celbegen and not b.olu:
			return b
	return null


# ---------------------------------------------------------------- düşmanların kullandıkları

func _yanan() -> int:
	var n := 0
	for k in isiklar:
		n += int(k.yanik)
	return n


## Kandillerin yarısı sönünce, Karaş Han ya da küçülen ay karartınca oda karanlıktır.
func karanlik_mi() -> bool:
	var c := _celbegen()
	return _karart_kalan > 0.0 or (c != null and not c.dolunay) or (not isiklar.is_empty() and _yanan() * 2 <= isiklar.size())


func en_yakin_isik(p: Vector2) -> Kandil:
	var en: Kandil = null
	for k in isiklar:
		if k.yanik and (en == null or k.global_position.distance_to(p) < en.global_position.distance_to(p)):
			en = k
	return en


func karart(sure: float) -> void:
	_karart_kalan = sure


func say(tur_adi: String) -> int:
	var n := 0
	for d in get_tree().get_nodes_in_group("dusmanlar"):
		n += int(d is KaraNeme and not d.olu and tur_adi == "kara_neme")
	return n + (3 if oda_tipi() == Tip.BOSS else 0)  # boss odasında daha az bölünsünler


func yanina_dogur(tur_adi: String, p: Vector2) -> void:
	_dusman_dogur.call_deferred(tur_adi, p + Vector2(34, 0).rotated(randf() * TAU))


func can_kuresi_birak(p: Vector2) -> void:
	var kure: CanKuresi = CAN_KURESI.instantiate()
	kure.miktar = dalga_kuresi
	kure.position = alan.icine_al(p, 12.0)
	_ekle.call_deferred(kure)


func yarali_kardes() -> YediKardes:
	var en: YediKardes = null
	for b in bosslar:
		if is_instance_valid(b) and b is YediKardes and not b.olu and b.can_orani() < 0.95 and (en == null or b.can_orani() < en.can_orani()):
			en = b
	return en


func sel_bas(sure: float) -> void:
	_sel_kalan = sure
	if _sel != null:
		return
	_sel = Polygon2D.new()
	_sel.polygon = UstKatHaritasi.noktalar(SEL_ALANI)
	_sel.color = Color(0.25, 0.55, 0.95, 0.0)
	zemin.get_parent().add_child(_sel)
	zemin.get_parent().move_child(_sel, zemin.get_index() + 1)
	_sel.create_tween().tween_property(_sel, "color:a", 0.5, 0.5)


func _sel_bitir() -> void:
	_sel_kalan = 0.0
	if _sel != null:
		_sel.queue_free()
		_sel = null


# ---------------------------------------------------------------- düşmanlar

func _tur_olustur(tur_adi: String) -> EnemyBase:
	var d: UstDusman
	match tur_adi:
		"kara_neme":
			d = KaraNeme.new()
		"ay_yiyen_kurt":
			d = AyYiyenKurt.new()
		"aldaci":
			d = Aldaci.new()
		"kugu_kiz":
			d = KuguKiz.new()
		"yildiz_kurdu":
			d = YildizKurdu.new()
		"katay_kopegi":
			d = KatayKopegi.new()
		"kan_yagmuru":
			d = KanYagmuru.new()
		"karas_han":
			d = KarasHan.new()
		_:
			return super._tur_olustur(tur_adi)
	_bagla(d)
	return d


## Kuş bakışı haritada zemin yoktur: düşmanlar birbirini hareketli zemin sayıp savrulmasın.
func _ekle(n: Node) -> void:
	if n is EnemyBase:
		n.motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
		n.platform_floor_layers = 0
		n.wall_min_slide_angle = 0.0
	super._ekle(n)


## Kandiller de dolaşılacak engeldir.
func _engelleri_isle() -> void:
	super._engelleri_isle()
	if alan != null:
		for k in isiklar:
			alan.engeller.append(Vector3(k.global_position.x, k.global_position.y, 7.0))


## Duvarın içine itilen düşman da alana döner (uçanlar duvarların üstünden geçebilir).
func _alan_disini_topla(delta: float) -> void:
	super._alan_disini_topla(delta)
	if _alan_kontrolu < 0.5:
		return
	for d in get_tree().get_nodes_in_group("dusmanlar"):
		if d is EnemyBase and not d.olu and d.tur != EnemyBase.Tur.UCAN and dunya.is_ancestor_of(d) and alan.kesin_bosluk(d.global_position) < -3.0:
			d.global_position = alan.icine_al(d.global_position, d.carpisma_yaricapi + 1.0)


func _bagla(d: UstDusman) -> void:
	d.yonetici = self
	d.soz.connect(bildirim.emit)


# ---------------------------------------------------------------- bosslar

func _boss_kur() -> void:
	dalga_basladi.emit(1, 1)
	match kat:
		UstKatHaritasi.KAT2:
			_boss_dogur(Celbegen.new(), oda()["boss"])
		UstKatHaritasi.YERALTI:
			_boss_dogur(KaraSokor.new(), oda()["boss"])
		UstKatHaritasi.KAT3:
			_bekleyen_kardesler = KARDES_SIRASI.duplicate()
			_bekleyen_kurtlar = KURT_SAYISI
			_siradaki_kardes()
			_siradaki_kardes()
	_boss_can_toplami = 0.0
	for b in bosslar:
		_boss_can_toplami += b.azami_can
	if kat == UstKatHaritasi.KAT3:
		_boss_can_toplami *= KARDES_SIRASI.size() / 2.0


func _boss_dogur(d: UstDusman, yer: Vector2) -> void:
	_bagla(d)
	d.seviye = dusman_seviyesi()
	d.azami_can = maxi(roundi(d.azami_can * dusman_can_carpani), 1)
	_olaylari_uygula(d)
	d.saldiri_hazirligi = 0.0  # üst katların düşmanları kendi hazırlıklarını yönetir
	d.alan = alan
	d.position = alan.icine_al(yer, 24.0)
	d.oldu.connect(_boss_dustu)
	bosslar.append(d)
	_ekle(d)
	dusman_dogdu.emit(d)


func _siradaki_kardes() -> void:
	if _bekleyen_kardesler.is_empty():
		return
	var k := YediKardes.olustur(_bekleyen_kardesler.pop_front())
	var yerler: Array = dogum_duzenleri["kanatlar"].filter(func(p: Vector2) -> bool: return kam == null or p.distance_to(kam.global_position) > 160.0)
	_boss_dogur(k, yerler.pick_random())
	bildirim.emit("%s geldi!" % k.gorunen_ad)


func _boss_dustu(_d: Dusman) -> void:
	if kat == UstKatHaritasi.KAT3:
		if not _bekleyen_kardesler.is_empty():
			_siradaki_kardes.call_deferred()
			return
		if yasayan_boss() > 0:
			return
		if _bekleyen_kurtlar > 0:
			_kurtlari_sal.call_deferred()
			return
	elif yasayan_boss() > 0:
		return
	_ust_boss_yenildi.call_deferred()


## Son evre: yedi kardeş yedi kurda döner ve atlara koşar (önce dördü, sonra üçü).
func _kurtlari_sal() -> void:
	var n := mini(4, _bekleyen_kurtlar)
	_bekleyen_kurtlar -= n
	bildirim.emit("Yedi Kardeş yedi kurda döndü! Atları koru!" if _bekleyen_kurtlar > 0 else "Son kurtlar geliyor!")
	for i in n:
		_boss_dogur(YildizKurdu.new(), dogum_duzenleri["kanatlar"][i])


func yasayan_boss() -> int:
	var n := 0
	for b in bosslar:
		n += int(is_instance_valid(b) and not b.olu)
	return n


func savas_suruyor_mu() -> bool:
	return not temiz and (_savas or yasayan_boss() > 0)


## Boss çubuğu: [oran, yazı].
func boss_durumu() -> Array:
	if kat == UstKatHaritasi.KAT3:
		var can := 0.0
		var adlar: Array[String] = []
		var kurt := 0
		for b in bosslar:
			if is_instance_valid(b) and not b.olu:
				if b is YediKardes:
					can += b.can
					adlar.append(b.gorunen_ad)
				else:
					kurt += 1
		if kurt > 0 or (adlar.is_empty() and _bekleyen_kurtlar > 0):
			return [float(kurt + _bekleyen_kurtlar) / KURT_SAYISI, "Yedi Kurt  ·  %d kaldı" % (kurt + _bekleyen_kurtlar)]
		can += _boss_can_toplami / KARDES_SIRASI.size() * _bekleyen_kardesler.size()
		return [can / maxf(_boss_can_toplami, 1.0), "Yedi Kardeş  ·  " + " ve ".join(adlar)]
	if bosslar.is_empty() or not is_instance_valid(bosslar[0]):
		return [0.0, boss_adi]
	return [bosslar[0].can_orani(), bosslar[0].durum_yazisi()]


func _ust_boss_yenildi() -> void:
	if temiz:
		return
	temiz = true
	for d in get_tree().get_nodes_in_group("dusmanlar"):
		if d is Dusman and not d.olu and dunya.is_ancestor_of(d):
			d.kut_miktari = 0
			d._ol()
	await get_tree().create_timer(1.4).timeout
	if not is_inside_tree() or _kam_olu_mu():
		return
	kat_bitti.emit(atlar != null and atlar.ayakta_mi())
	if kat != UstKatHaritasi.KAT3:
		secim_istendi.emit(Tip.BOSS)


func _oda_sonu_odulu() -> void:
	super._oda_sonu_odulu()
	if atlar != null and atlar.ayakta_mi():
		var v := get_node_or_null("/root/OyunVerisi")
		if v != null:
			v.kut_ekle(4)
			bildirim.emit("Atlar güvende: +4 Kut")


func _kat_kapilarini_ac() -> void:
	if kat == UstKatHaritasi.YERALTI:
		yeralti_bitti.emit()
		return
	for k in kapilar:
		if k.dal == 0:
			k.ac("Aşağı Yol" if asagi_mi() else "Kat 3 › Altın Kazık")
		elif k.dal == 1:
			k.ac("Oba'ya dön")


## Kara'ya fazla kayan kamın yolu yer altına iner.
func asagi_mi() -> bool:
	var v := get_node_or_null("/root/OyunVerisi")
	return v != null and v.ak_kara <= UstKatHaritasi.ASAGI_YOL_ESIGI


func kat_bitti_mi() -> bool:
	return bitti or super.kat_bitti_mi()
