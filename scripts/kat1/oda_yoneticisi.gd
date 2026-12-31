class_name OdaYoneticisi
extends Node
## Kat 1 oda / dalga yöneticisi. Harita dallıdır (Kat1Haritasi: 22 oda, 10 sütun); odalar
## aynı arenada, kendi ağaç / dere / tuzak düzenleriyle kurulur.
##
## Kapılar (OdaKapisi.dal): 0 sağ kemer, 1 sol kemer, 2 yan patika (sağ sahanlık),
## 3 geri (sol ön köşe). Geri kapısı bir önceki odaya döner; temizlenmiş oda temiz kalır.
##
## Akış: oda_baslat → (savaş odası) dalgalar bitince oda temizlenir → (elit: ödül seçimi)
## → kapılar açılır → kam kapıya girince o oda. Savaşsız odalarda kam nesneyle
## (E) etkileşir, seçim yapılır, kapı açılır. Boss ölünce kat_bitti, ödül seçilince iki kapı
## açılır: sağ Kat 2, sol Oba (kat_cikisi).

signal oda_basladi(sira: int, tip: int, ad: String)
signal dalga_basladi(dalga: int, toplam: int)
signal oda_temizlendi(sira: int)
## Kat sahnesi bu sinyalle seçim ekranını açar; seçim bitince secim_tamamlandi() çağrılır.
signal secim_istendi(tip: int)
signal kat_bitti(geyik_kurtuldu: bool)
signal dusman_dogdu(dusman: EnemyBase)
## Boss yenildikten sonra kapıdan geçildi. ileri: Kat 2 kapısı, değilse Oba.
signal kat_cikisi(ileri: bool)
signal bildirim(metin: String)

enum Tip { SAVAS, ELIT, SUNAK, OCAK, KIYRA, BOSS, KERVAN, LUU }

const TIP_ADI := {
	Tip.SAVAS: "Savaş", Tip.ELIT: "Elit", Tip.SUNAK: "Sunak",
	Tip.OCAK: "Ocak", Tip.KIYRA: "Kıyra Ağacı", Tip.BOSS: "Boss: Kıyand", Tip.KERVAN: "İpek Kervanı", Tip.LUU: "Luu Tüccarı",
}

## Düşmanların doğabileceği noktalar (arenanın sağ yarısı ağırlıklı).
const DOGUM_NOKTALARI: Array[Vector2] = [
	Vector2(400, 140), Vector2(440, 195), Vector2(420, 250), Vector2(340, 255),
	Vector2(322, 132), Vector2(450, 237), Vector2(300, 245), Vector2(380, 200),
]
const DOGUM_DUZENLERI := {
	"dagik": DOGUM_NOKTALARI,
	# Güney kenarı boyunca sıra
	"hat": [Vector2(227, 266), Vector2(255, 270), Vector2(325, 270), Vector2(365, 268), Vector2(400, 255), Vector2(430, 238)],
	# Soldan ve sağdan
	"kanatlar": [Vector2(120, 212), Vector2(460, 212), Vector2(130, 236), Vector2(448, 236), Vector2(165, 252), Vector2(415, 252)],
	# İki taş kemerin önünden
	"kapilar": [Vector2(431, 130), Vector2(155, 130), Vector2(405, 138), Vector2(180, 138), Vector2(380, 150), Vector2(205, 150)],
	# Her yandan
	# Sahanlıklardan ve ön köşelerden: pusudan çıkar gibi
	"nisler": [Vector2(88, 184), Vector2(492, 184), Vector2(148, 281), Vector2(432, 281), Vector2(108, 190), Vector2(472, 190)],
	"kusatma": [Vector2(124, 230), Vector2(200, 262), Vector2(330, 266), Vector2(440, 232), Vector2(410, 140), Vector2(180, 140), Vector2(320, 140), Vector2(250, 140)],
}
const GIRIS := Vector2(172, 236)
## Sağ ve sol kemerin önündeki geçiş noktaları (kapıların tetik bölgesi).
const CIKIS := Vector2(431, 125)
const CIKIS_SOL := Vector2(155, 125)
const CIKIS_PATIKA := Vector2(490, 180)
const CIKIS_GERI := Vector2(141, 281)
const CAN_KURESI := preload("res://scenes/toplanabilir/can_kuresi.tscn")
const DAL_PATIKA := 2
const DAL_GERI := 3
## Geri dönen kam, vaktiyle çıktığı kapının önünde belirir (dal → konum).
const DONUS_NOKTALARI := {0: Vector2(395, 146), 1: Vector2(185, 146), 2: Vector2(450, 200)}

const BOSS_AGAC_DOKU := preload("res://assets/kat1/yeni/ulu_kayin.png")
const BOSS_AGAC_YARICAPI := 43.0

## Arka plan pikseli → dünya. kat_1.tscn'deki Zemin ölçeğiyle aynı olmalı.
@export var olcek := 2.0
@export_group("Tempo (Kat 1 hedefi: 10–12 dk)")
## Dalgalar arası nefes payı (sn). Son dogum_uyarisi saniyesinde doğacak yerler işaretlenir.
@export var dalga_arasi := 2.5
@export var dogum_uyarisi := 0.9
## Dalgalar kamın bu kadar yakınına doğmaz (piksel).
@export var dogum_guvenli_mesafe := 70.0
## Bütün dalgalardaki düşman sayısı ve canı.
@export var dusman_sayi_carpani := 1.0
@export var dusman_can_carpani := 1.5
## Bütün düşmanların hasarı. Odalar uzadığı için vuruşlar biraz hafifler.
@export var dusman_hasar_carpani := 0.6
## Kat 1 düşmanları vurmadan önce bu kadar hazırlanır (EnemyBase.saldiri_hazirligi).
@export var saldiri_hazirligi := 0.42
## Her seviyede cana eklenen pay (boss hariç).
@export var can_seviye_payi := 0.07
@export var boss_cani := 260
## Niş köşelere gizlenen her Kut öbeği.
@export var kesif_kutu := 2
@export_group("")
## Düşman seviyesi (hasar dengesi): kat, oda ve dalga birlikte artar.
@export var kat := 1
@export var dalga_seviye_payi := 0.5

## kat_1 bağlar.
var dunya: Node2D
var kam: Node2D

## kat_1 bağlar: sahnedeki OdaKapisi düğümleri.
var kapilar: Array[OdaKapisi] = []
## kat_1 bağlar: Dunya/Calilar altındaki renkli çalılar.
var calilar: Array[Cali] = []

## Oda kimliği → oda (Kat1Haritasi'nın yıla uyarlanmış kopyası).
var harita: Dictionary = {}
## İçinde bulunulan oda; sira onun sütunudur (0'dan).
var konum := ""
var sira := -1
## Geri kapısının izleyeceği yol (en sonda bir önceki oda).
var gecmis: Array[String] = []
var ziyaret: Dictionary = {}
var bitenler: Dictionary = {}
## Yürünen yollar: "a>b".
var yurunen: Dictionary = {}
## Alınan gizli Kut öbekleri.
var kesfedilen: Dictionary = {}
## Can küresi alınan çalılar: "oda:çalı". O odada yeniden bitmezler.
var toplanan_calilar: Dictionary = {}
var dalga := 0
var temiz := false
var kiyand: Kiyand
var geyik: TarafsizVarlik
## Bu odanın gök olayı (GokOlaylari kaydı; boş: olay yok) ve oyun etkisi.
var gok_olayi: Dictionary = {}
var gok_etkisi: GokEtkisi
## Kat boyu düşman hasarı çarpanı (yakalanan kısrak).
var kat_hasar_carpani := 1.0
## kat_1 verir: yürünebilir alan (dünya). Dışına itilen düşman geri alınır.
var arena := PackedVector2Array():
	set(v):
		arena = v
		alan = _alan_kur(v) if not v.is_empty() else null
var alan: ArenaAlani
## kat_1 verir (arena'dan önce): sahnedeki sabit engellerin taban çokgenleri (dünya).
var tabanlar: Array[PackedVector2Array] = []
## kat_1 verir: ortadaki taş sunak (Dunya/Engeller/Sunak).
var sunak: StaticBody2D
var _savas := false
var _dalga_bekleniyor := false
var _dalga_kalan := 0.0
var _siradaki: Array[Dictionary] = []
var _alan_kontrolu := 0.0
var _geciliyor := false
## Kata göre değişenler (üst katlar: UstOdaYoneticisi).
var baslangic := Kat1Haritasi.BASLANGIC
var giris_noktasi := GIRIS
var dogum_duzenleri: Dictionary = DOGUM_DUZENLERI
var donus_noktalari: Dictionary = DONUS_NOKTALARI
var kat_adi := "Kayın Ormanı"
var sutun_sayisi := Kat1Haritasi.SUTUN_SAYISI
var satir_sayisi := Kat1Haritasi.SATIR_SAYISI
var boss_adi := "Kıyand"
## Bu katta olmayan gök olayları.
var olmayan_olaylar: Array = []
## Oda, kam öldükten sonra kayıttan mı kuruldu (oda_basladi dinleyicileri için)?
var kayittan := false
## Bu katın haritasını kuran sayı (HaritaKaristir); 0: karışmamış.
var tohum := 0


## kayit: OyunVerisi.dirilisi_tuket'ten gelir; boşsa kat baştan başlar.
func baslat(kayit: Dictionary = {}) -> void:
	var veri := get_node_or_null("/root/OyunVerisi")
	if kayit.has("room_id"):
		tohum = int(kayit.get("tohum", 0))
	elif veri != null and veri.harita_karisik:
		tohum = randi_range(1, 1 << 30)
	_haritayi_kur()
	for k in kapilar:
		if not k.gecildi.is_connected(_kapidan_gecildi):
			k.gecildi.connect(_kapidan_gecildi)
	for c in calilar:
		if not c.kesildi.is_connected(_cali_kesildi):
			c.kesildi.connect(_cali_kesildi)
	if harita.has(kayit.get("room_id", "")):
		_kayittan_devam(kayit)
	else:
		oda_baslat(baslangic)


func _haritayi_kur() -> void:
	var v := get_node_or_null("/root/OyunVerisi")
	kat_hasar_carpani = 1.0
	harita = Kat1Haritasi.kur(v != null and v.yil_mi(v.YIL_KOY), v != null and v.yil_mi(v.YIL_LUU), tohum)
	gecmis.clear()
	ziyaret.clear()
	bitenler.clear()
	yurunen.clear()
	kesfedilen.clear()
	toplanan_calilar.clear()


## Bir odanın çıktığı odalar (sağ, sol, patika sırasıyla; boş yollar atlanır).
func komsular(id: String) -> Array[String]:
	var n: Array[String] = []
	for y in harita.get(id, {}).get("yollar", []):
		if y != "":
			n.append(y)
	return n


## Oyuncu bu odanın tipini görebilir mi? Girilen odalar, Boss ve (çan sesinden) Kervan hep
## bellidir. Çıkışların gittiği odalar "Yıldız Bilgisi", bütün kat "Kürek Kemiği" ile açılır.
func oda_bilinir_mi(id: String) -> bool:
	if ziyaret.has(id) or _harita_acik_mi():
		return true
	if int(harita[id]["tip"]) in [Tip.BOSS, Tip.KERVAN, Tip.LUU]:
		return true
	return id in komsular(konum) and (_var_mi("yetenek_var_mi", OdulTablosu.YILDIZ_BILGISI) or GokHaritasi.var_mi(get_node_or_null("/root/OyunVerisi"), "yildiz_bilgisi"))


func _harita_acik_mi() -> bool:
	return _var_mi("esya_var_mi", OdulTablosu.KUREK_KEMIGI) or _var_mi("esya_var_mi", OdulTablosu.BALIK_GOZU)


func _var_mi(fonksiyon: String, ad: String) -> bool:
	var v := get_node_or_null("/root/OyunVerisi")
	return v != null and v.has_method(fonksiyon) and bool(v.call(fonksiyon, ad))


func tip_adi(tip: int) -> String:
	return "Boss: " + boss_adi if tip == Tip.BOSS else str(TIP_ADI.get(tip, ""))


func _alan_kur(v: PackedVector2Array) -> ArenaAlani:
	return ArenaAlani.new(v, tabanlar)


func oda() -> Dictionary:
	return harita.get(konum, {})


func oda_tipi() -> int:
	return int(oda().get("tip", Tip.SAVAS))


func dunyaya(v: Vector2) -> Vector2:
	return v * olcek


# ---------------------------------------------------------------- oda kurulumu

## id odasını kurar. giris: kamın belireceği yer (arka plan pikseli).
## kayit: öldüğü odaya dönüşte dolu; dalgalar ve boss yine baştan başlar.
func oda_baslat(id: String, giris := Vector2.INF, kayit: Dictionary = {}) -> void:
	if not harita.has(id):
		return
	if not giris.is_finite():
		giris = giris_noktasi
	kayittan = not kayit.is_empty()
	_odayi_temizle()
	konum = id
	sira = harita[id]["yer"].x
	dalga = 0
	# Daha önce bitirilen oda temiz kalır: düşman ve nesne yeniden gelmez.
	temiz = bitenler.has(id)
	ziyaret[id] = true
	_savas = false
	_dalga_bekleniyor = false
	_siradaki.clear()
	_geciliyor = false
	for k in kapilar:
		k.kapat()
	kiyand = null
	geyik = null
	if kam != null:
		kam.global_position = dunyaya(giris)
	for d in get_tree().get_nodes_in_group("dostlar"):
		(d as Node2D).global_position = dunyaya(giris) + Vector2(-14, 12)

	var o := oda()
	if o.has("dere"):
		var dere := Dere.new()
		dere.name = "Dere"
		dere.ad = o["dere"]
		dere.olcek = olcek
		_ekle(dere)
	for a in o.get("agaclar", []):
		var ag := KayinAgaci.new()
		ag.cins = a[0]
		ag.position = dunyaya(a[1])
		_ekle(ag)
	for c in calilar:
		c.hazirla(not toplanan_calilar.has("%s:%s" % [id, c.name]))
	_engelleri_isle()
	if sunak != null:
		sunak.get_node("On").visible = oda_tipi() != Tip.BOSS  # boss odasında üstünde Kutsal Ağaç var
	for t in o.get("tuzaklar", []):
		var tz := Tuzak.new()
		tz.position = dunyaya(t)
		_ekle(tz)
	for p in o.get("kesif", []):
		var anahtar := "%s%s" % [id, p]
		if kesfedilen.has(anahtar):
			continue
		var kut: Kut = Dusman.KUT_SAHNESI.instantiate()
		kut.miktar = kesif_kutu
		kut.position = dunyaya(p)
		kut.set_meta("kesif", true)
		kut.toplandi.connect(func(_m: int) -> void: kesfedilen[anahtar] = true)
		_ekle(kut)
	for td in (o.get("tarafsizlar", []) if not temiz else []):
		var tv := TarafsizVarlik.new()
		tv.tur = td["tur"]
		tv.position = dunyaya(td["konum"])
		_ekle(tv)

	if temiz:
		gok_olayi = {}
		gok_etkisi = null
		if kam != null:
			kam.kaygan_ivme = 0.0
	else:
		_gok_olayini_kur(kayit)
	var baslik := tip_adi(oda_tipi())
	if o.has("ad"):
		baslik += "  ·  " + str(o["ad"])
	oda_basladi.emit(sira, oda_tipi(), baslik)
	_giris_kaydet(giris)
	if temiz:
		_kapiyi_ac()
		return
	match oda_tipi():
		Tip.SAVAS, Tip.ELIT:
			_savas = true
			_dalga_baslat()
		Tip.BOSS:
			_boss_kur()
		_:
			var n := OdaNesnesi.new()
			n.tip = oda_tipi()
			n.istem = tip_adi(oda_tipi())
			n.position = dunyaya(o.get("nesne", Vector2(290, 200)))
			n.etkilesildi.connect(func(_n: OdaNesnesi) -> void: secim_istendi.emit(oda_tipi()))
			_ekle(n)


## Düşmanların dolanacağı engeller: sahnedeki sütunlar + bu odanın ağaçları ve kesilmemiş çalıları.
func _engelleri_isle() -> void:
	if alan == null:
		return
	alan.engeller.clear()
	for a in get_tree().get_nodes_in_group("agaclar"):
		if a is KayinAgaci:
			alan.engeller.append(Vector3(a.global_position.x, a.global_position.y, a.govde_yaricapi))
	for c in calilar:
		if not c.kesik:
			alan.engeller.append(Vector3(c.global_position.x, c.global_position.y, c.taban_yaricapi))


## Kesilen çalıdan bir can küresi düşer. Küre alınınca çalı bu oda için toplanmış sayılır.
func _cali_kesildi(c: Cali) -> void:
	_engelleri_isle()
	var kure: CanKuresi = CAN_KURESI.instantiate()
	kure.position = dunya.to_local(c.global_position)
	var anahtar := "%s:%s" % [konum, c.name]
	kure.toplandi.connect(func() -> void: toplanan_calilar[anahtar] = true)
	_ekle(kure)


## Her odaya girişte %15 (GokOlaylari). Kurt koşusu yalnızca dalgalı odalarda olur.
func _gok_olayini_kur(kayit: Dictionary = {}) -> void:
	var dalgali := oda_tipi() in [Tip.SAVAS, Tip.ELIT]
	gok_olayi = kayit["gok_olayi"] if kayit.has("gok_olayi") else GokOlaylari.sec(get_node_or_null("/root/OyunVerisi"), olmayan_olaylar + ([] if dalgali else ["Yedi Kurt Koşusu"]))
	gok_etkisi = null
	if kam != null:
		kam.kaygan_ivme = 0.0
	if gok_olayi.is_empty():
		return
	gok_etkisi = GokEtkisi.new()
	gok_etkisi.name = "GokEtkisi"
	gok_etkisi.ad = gok_olayi["ad"]
	gok_etkisi.yonetici = self
	gok_etkisi.mesaj.connect(bildirim.emit)
	_ekle(gok_etkisi)


## Dalgalar ya da boss savaşı sürüyor mu?
func savas_suruyor_mu() -> bool:
	return not temiz and (_savas or (kiyand != null and is_instance_valid(kiyand) and not kiyand.olu))


func icerik_ekle(n: Node) -> void:
	_ekle(n)


func _ekle(n: Node) -> void:
	n.add_to_group("oda_icerigi")
	dunya.add_child(n)


## Önceki odanın kalıntılarını siler; yerde kalan Kut kama verilir.
func _odayi_temizle() -> void:
	if dunya == null:
		return
	for c in dunya.get_children():
		if c is Kut:
			# Nişteki gizli Kut hediye edilmez: bulan alır, dönünce yerindedir.
			if kam != null and kam.has_method("kut_topla") and not c.has_meta("kesif"):
				kam.kut_topla((c as Kut).miktar)
			c.queue_free()
		elif c.is_in_group("oda_icerigi") or (c is Dusman and c.is_in_group("dusmanlar")):
			# Gruptan hemen çık: silinme bir sonraki karede, sayaçlar beklemesin.
			c.remove_from_group("dusmanlar")
			c.remove_from_group("tarafsizlar")
			c.remove_from_group("etkilesimli")
			c.remove_from_group("tehlikeler")
			c.remove_from_group("agaclar")
			c.queue_free()


# ---------------------------------------------------------------- dalgalar

func _dalga_baslat() -> void:
	var dalgalar: Array = oda().get("dalgalar", [])
	if dalga >= dalgalar.size():
		return
	if _siradaki.is_empty():
		_siradaki = _dalgayi_hazirla(dalga)
	for s in _siradaki:
		_dusman_dogur(s["tur"], s["konum"])
	_siradaki.clear()
	dalga_basladi.emit(dalga + 1, dalgalar.size())


## i. dalganın düşmanları ve doğacakları yerler. Doğuş düzeni odanın verisinden gelir.
func _dalgayi_hazirla(i: int) -> Array[Dictionary]:
	var o := oda()
	var plan := _karsilik_uygula((o["dalgalar"][i] as Dictionary).duplicate())
	if gok_etkisi != null and gok_etkisi.ad == "Yedi Kurt Koşusu":
		plan["gok_kurdu"] = 2 if i == 0 else 1
	var duzenler: Array = o.get("duzenler", [])
	var hepsi: Array = dogum_duzenleri[duzenler[i] if i < duzenler.size() else "dagik"]
	var noktalar := hepsi.filter(func(p: Vector2) -> bool:
		return kam == null or dunyaya(p).distance_to(kam.global_position) >= dogum_guvenli_mesafe)
	if noktalar.is_empty():
		noktalar = hepsi.duplicate()
	noktalar.shuffle()
	var sonuc: Array[Dictionary] = []
	for tur_adi in plan:
		for j in maxi(roundi(int(plan[tur_adi]) * dusman_sayi_carpani), 1):
			var p: Vector2 = noktalar[sonuc.size() % noktalar.size()]
			sonuc.append({"tur": str(tur_adi), "konum": dunyaya(p) + Vector2(randf_range(-8, 8), randf_range(-6, 6))})
	return sonuc


func _dusman_dogur(tur_adi: String, yer: Vector2) -> EnemyBase:
	var d := _tur_olustur(tur_adi)
	if d == null:
		return null
	d.seviye = dusman_seviyesi()
	d.azami_can = maxi(roundi(d.azami_can * dusman_can_carpani * (1.0 + can_seviye_payi * (d.seviye - 1.0))), 1)
	_olaylari_uygula(d)
	d.alan = alan
	d.position = yer if alan == null else alan.icine_al(yer, d.carpisma_yaricapi * d.visual_scale_multiplier + 1.0)
	_ekle(d)
	dusman_dogdu.emit(d)
	return d


func _olaylari_uygula(d: EnemyBase) -> void:
	d.olay_hasar_carpani = dusman_hasar_carpani * kat_hasar_carpani
	d.saldiri_hazirligi = saldiri_hazirligi
	if gok_etkisi != null:
		gok_etkisi.dusmani_etkile(d)


## Yıldırım düşen ağaçtan çıkanlar: sersemlemiş doğarlar.
func gizlileri_cikar(merkez: Vector2, sayi: int) -> void:
	for i in sayi:
		var yer := merkez + Vector2(20, 0).rotated(PI * 0.25 + i * PI * 0.5)
		if not arena.is_empty() and not Geometry2D.is_point_in_polygon(yer, arena):
			yer = merkez + (merkez - yer)
		var d := _dusman_dogur("kormos" if i % 2 == 0 else "kara_tilki", yer)
		if d != null:
			d.sersemlet(1.4)


## Ak–Kara karşılık ilkesi: terazi Ak uçta (+80) ise Kara düşmanlar daha sık çıkar.
## (Kara uçta Ak varlıkların düşmanlaşması Kat 3'ün Kuğu Kızları için kancadır.)
func _karsilik_uygula(plan: Dictionary) -> Dictionary:
	var v := get_node_or_null("/root/OyunVerisi")
	if v != null and v.has_method("terazi_durumu") and v.terazi_durumu() == "Ak":
		plan["kormos"] = int(plan.get("kormos", 0)) + 2
	return plan


## Kat 1, ilk sütun, ilk dalga = 1.0; her sütun +1, her dalga +dalga_seviye_payi.
func dusman_seviyesi() -> float:
	return (kat - 1) * Kat1Haritasi.SUTUN_SAYISI + sira + 1 + dalga * dalga_seviye_payi


func _tur_olustur(tur_adi: String) -> EnemyBase:
	return dusman_olustur(tur_adi)


static func dusman_olustur(tur_adi: String) -> EnemyBase:
	match tur_adi:
		"kormos":
			return Kormos.new()
		"kara_tilki":
			return KaraTilki.new()
		"kizil_albis":
			return KizilAlbis.new()
		"sari_albis":
			return SariAlbis.new()
		"kara_albis":
			return KaraAlbis.new()
		"kiyand":
			return Kiyand.new()
		"gok_kurdu":
			return GokKurdu.new()
	push_warning("Bilinmeyen düşman türü: " + tur_adi)
	return null


func kalan_dusman() -> int:
	var n := 0
	if dunya == null:
		return 0
	for d in get_tree().get_nodes_in_group("dusmanlar"):
		# It Yılı'nda çöken tilki dövüşmez: dalgayı bekletmesin.
		if d is Dusman and not d.olu and dunya.is_ancestor_of(d) and not (d is KaraTilki and d.yarali):
			n += 1
	return n


func _physics_process(delta: float) -> void:
	if not _savas or temiz or _kam_olu_mu():
		return
	_alan_disini_topla(delta)
	if _dalga_bekleniyor:
		_dalga_kalan -= delta
		if _dalga_kalan <= dogum_uyarisi and _siradaki.is_empty():
			_siradaki = _dalgayi_hazirla(dalga + 1)
			for s in _siradaki:
				var isaret := DogumIsareti.new()
				isaret.sure = maxf(_dalga_kalan, 0.1)
				isaret.position = s["konum"]
				_ekle(isaret)
		if _dalga_kalan <= 0.0:
			_dalga_bekleniyor = false
			dalga += 1
			_dalga_baslat()
		return
	if kalan_dusman() > 0:
		return
	if dalga + 1 < (oda().get("dalgalar", []) as Array).size():
		_dalga_bekleniyor = true
		_dalga_kalan = dalga_arasi
	else:
		_oda_temizlendi()


## Geri itilmeyle duvarın dışına düşen düşman dalgayı kilitlemesin: alana geri alınır.
func _alan_disini_topla(delta: float) -> void:
	_alan_kontrolu -= delta
	if _alan_kontrolu > 0.0 or arena.is_empty():
		return
	_alan_kontrolu = 0.5
	for d in get_tree().get_nodes_in_group("dusmanlar"):
		if d is Dusman and not d.olu and dunya.is_ancestor_of(d) and not Geometry2D.is_point_in_polygon(d.global_position, arena):
			d.global_position = alan.icine_al(d.global_position, d.carpisma_yaricapi + 1.0 if d is EnemyBase else 8.0)

func _oda_temizlendi() -> void:
	temiz = true
	_savas = false
	_oda_sonu_odulu()
	oda_temizlendi.emit(sira)
	if oda_tipi() == Tip.ELIT:
		secim_istendi.emit(Tip.ELIT)
	elif oda_tipi() == Tip.SAVAS and oda().get("esya", false):
		secim_istendi.emit(Tip.SAVAS)
	elif oda_tipi() != Tip.BOSS:
		_kapiyi_ac()


func _oda_sonu_odulu() -> void:
	var v := get_node_or_null("/root/OyunVerisi")
	if v == null:
		return
	var kut := gok_etkisi.oda_sonu_kutu() if gok_etkisi != null else 0
	if kut > 0:
		v.kut_ekle(kut)
		bildirim.emit("Gök sana %d Kut bağışladı." % kut)
	if _var_mi("esya_var_mi", OdulTablosu.BEREKET_BONCUGU) and randf() < 0.15:
		v.kut_ekle(5)
		bildirim.emit("Bereket Boncuğu parladı: +5 Kut")


## Kat sahnesi seçim ekranı kapanınca çağırır.
func secim_tamamlandi() -> void:
	temiz = true
	if oda_tipi() == Tip.BOSS:
		_kat_kapilarini_ac()
	else:
		_kapiyi_ac()


# ---------------------------------------------------------------- oda kaydı (ölünce dönüş)

func _kam_olu_mu() -> bool:
	return kam != null and is_instance_valid(kam) and "olu" in kam and kam.olu


## Oda açıldı, savaş başlamadı: önceki odadan getirilen can (entry_hp) burada saklanır.
## Kapıdan geçerken düşen kam yeni odaya girmiş sayılmaz; önceki odanın kaydı kalır.
func _giris_kaydet(giris: Vector2) -> void:
	var v := get_node_or_null("/root/OyunVerisi")
	if v == null or not "oda_kaydi" in v or v.can <= 0:
		return
	v.oda_kaydi = {
		"floor_id": kat,
		"sahne": get_tree().current_scene.scene_file_path if get_tree().current_scene != null else "",
		"room_id": konum,
		"giris": giris,
		"entry_hp": v.can,
		"entry_max_hp": v.azami_can,
		"gok_olayi": gok_olayi,
		"tohum": tohum,
	}
	_ilerlemeyi_kaydet()


## Harita ve yolculuk değerleri. Oda bitince yenilenir (ödül geri alınmaz); entry_hp değişmez.
func _ilerlemeyi_kaydet() -> void:
	var v := get_node_or_null("/root/OyunVerisi")
	if v == null or not "oda_kaydi" in v or v.can <= 0 or v.oda_kaydi.get("room_id", "") != konum:
		return
	var durum: Dictionary = v.durum_kopyasi()
	for c in dunya.get_children():
		if c is Kut and not c.is_queued_for_deletion() and not c.has_meta("kesif"):
			durum[&"kut"] += (c as Kut).miktar  # yerde kalan da kamındır (bkz. _odayi_temizle)
	v.oda_kaydi.merge({
		"kat_hasar_carpani": kat_hasar_carpani,
		"gecmis": gecmis.duplicate(),
		"ziyaret": ziyaret.duplicate(),
		"bitenler": bitenler.duplicate(),
		"yurunen": yurunen.duplicate(),
		"kesfedilen": kesfedilen.duplicate(),
		"toplanan_calilar": toplanan_calilar.duplicate(),
		"durum": durum,
	}, true)
	v.kaydi_yaz()


## Kıyand yenildi ve kapılar açıldı: kat tamamlandı.
func kat_bitti_mi() -> bool:
	return oda_tipi() == Tip.BOSS and kapi_acik_mi()


## Kam çıkıyor: bitmiş odanın son hâli (ödül, çalılar, eşyalar) kayda geçer. Oda bittiyse true.
func cikisa_hazirla() -> bool:
	if not bitenler.has(konum):
		return false
	_ilerlemeyi_kaydet()
	return true


## Ölüm anının bilgisi (OyunVerisi.olumu_kaydet).
func olum_bilgisi() -> Dictionary:
	return {"dalga": dalga, "boss_fazi": kiyand.faz if kiyand != null and is_instance_valid(kiyand) else 0}


func _kayittan_devam(k: Dictionary) -> void:
	kat_hasar_carpani = k["kat_hasar_carpani"]
	gecmis.assign(k["gecmis"])
	ziyaret = k["ziyaret"].duplicate()
	bitenler = k["bitenler"].duplicate()
	yurunen = k["yurunen"].duplicate()
	kesfedilen = k["kesfedilen"].duplicate()
	toplanan_calilar = k["toplanan_calilar"].duplicate()
	_dostlari_cagir()
	oda_baslat(k["room_id"], k["giris"], k)


## Yeni sahnede dostlar da yeniden doğar (şimdilik yalnızca Kara Tilki dost olur).
func _dostlari_cagir() -> void:
	var v := get_node("/root/OyunVerisi")
	var sayi: int = v.dostlar.size()
	v.dostlar.clear()
	for i in sayi:
		var d := KaraTilki.new()
		d.position = kam.position
		dunya.add_child(d)
		d.dost_ol()  # adını yeniden listeye ekler


# ---------------------------------------------------------------- boss

func _boss_kur() -> void:
	var o := oda()
	var agac := _agac_olustur(dunyaya(o["agac"]))
	geyik = TarafsizVarlik.new()
	geyik.tur = TarafsizVarlik.Tur.AK_GEYIK
	geyik.bagli = true
	geyik.azami_can = 16
	geyik.position = dunyaya(o["geyik"])
	geyik.ip_ucu = agac.position + Vector2(-14, 34)
	_ekle(geyik)
	kiyand = Kiyand.new()
	kiyand.seviye = dusman_seviyesi()
	kiyand.azami_can = maxi(roundi(boss_cani * dusman_can_carpani), 1)
	_olaylari_uygula(kiyand)
	kiyand.agac = agac
	kiyand.agac_yaricapi = BOSS_AGAC_YARICAPI
	kiyand.geyik = geyik
	kiyand.position = dunyaya(o["boss"])
	kiyand.yenildi.connect(_boss_yenildi)
	_ekle(kiyand)
	if sunak != null:
		kiyand.add_collision_exception_with(sunak)  # hücumu taşa değil ağaca çarpsın
	dusman_dogdu.emit(kiyand)
	dalga_basladi.emit(1, 1)


## Kutsal ağaç: taş sunağın üstünü örter, kökleri sunakla aynı daireyi kaplar.
func _agac_olustur(konum: Vector2) -> Node2D:
	var agac := StaticBody2D.new()
	agac.name = "KutsalAgac"
	agac.position = konum
	var s := Sprite2D.new()
	s.name = "Gorsel"
	var doku: Texture2D = BOSS_AGAC_DOKU
	s.texture = doku
	s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	s.position = Vector2(0, 62)
	s.offset = Vector2(0, -doku.get_height() * 0.5)
	# Kam ya da düşman gövdenin arkasında kalınca ağaç saydamlaşır.
	var on := OnEngel.new()
	on.name = "On"
	on.saydamlik = 0.35
	on.alan = Rect2(-doku.get_width() * 0.42, 62 - doku.get_height(), doku.get_width() * 0.84, doku.get_height())
	on.add_child(s)
	agac.add_child(on)
	var sekil := CollisionShape2D.new()
	var daire := CircleShape2D.new()
	daire.radius = BOSS_AGAC_YARICAPI
	sekil.shape = daire
	agac.add_child(sekil)
	_ekle(agac)
	return agac


func _boss_yenildi(_k: Kiyand) -> void:
	temiz = true
	var kurtuldu := geyik != null and is_instance_valid(geyik) and not geyik.olu
	await get_tree().create_timer(1.2).timeout
	if not is_inside_tree() or _kam_olu_mu():
		return  # birlikte düştüler: kam öldüğü odaya döner, Kıyand da
	kat_bitti.emit(kurtuldu)
	secim_istendi.emit(Tip.BOSS)


# ---------------------------------------------------------------- kapı

## Odanın yolları için kapıları açar. Yolu olmayan kemer kilitli kalır; patika ve geri
## kapıları yolu yoksa hiç görünmez.
func _kapiyi_ac() -> void:
	if oda_tipi() == Tip.BOSS or kapi_acik_mi():
		return
	bitenler[konum] = true
	_ilerlemeyi_kaydet()
	var yollar: Array = oda()["yollar"]
	for k in kapilar:
		if k.dal == DAL_GERI:
			if not gecmis.is_empty():
				k.ac("‹ Geri")
			continue
		var hedef: String = yollar[k.dal]
		if hedef == "":
			k.kilitle()
			continue
		var ad := tip_adi(int(harita[hedef]["tip"])) if oda_bilinir_mi(hedef) else "?"
		k.ac(("Patika › " if k.dal == DAL_PATIKA else "İleri › ") + ad)


## Kıyand yenildi, ödül alındı: sağ kemer Kat 2'ye, sol kemer Oba'ya açılır.
func _kat_kapilarini_ac() -> void:
	for k in kapilar:
		if k.dal > 1:
			continue
		k.ac("Kat 2 › Ay Ata'nın Katı" if k.dal == 0 else "Oba'ya dön")


func kapi_acik_mi() -> bool:
	return kapilar.any(func(k: OdaKapisi) -> bool: return k.acik_mi())


## İleri giden açık kapılar (geri kapısı sayılmaz).
func acik_kapi_sayisi() -> int:
	var n := 0
	for k in kapilar:
		if k.acik_mi() and k.dal != DAL_GERI:
			n += 1
	return n


## İki kapıya aynı karede değilse bile yalnızca bir geçiş işlenir (_geciliyor).
func _kapidan_gecildi(k: OdaKapisi) -> void:
	if _geciliyor or not temiz:
		return
	_geciliyor = true
	Ses.cal("kapi")
	if oda_tipi() == Tip.BOSS:
		kat_cikisi.emit.call_deferred(k.dal == 0)  # sahne değişimi fizik adımında yapılamaz
		return
	# Oda, geçiş görseli ekranı örtünce kurulur. Başka geçiş sürüyorsa beklemeden değişir ki
	# kapı kilitli kalmasın.
	if not GecisEfekti.odaya(get_tree(), kapidan_gec.bind(k.dal)):
		kapidan_gec.call_deferred(k.dal)


## dal kapısının ardındaki odayı kurar (0 sağ, 1 sol, 2 patika, 3 geri).
func kapidan_gec(dal: int) -> void:
	if dal == DAL_GERI:
		if gecmis.is_empty():
			_geciliyor = false
			return
		var onceki: String = gecmis.pop_back()
		var kapi: int = (harita[onceki]["yollar"] as Array).find(konum)
		oda_baslat(onceki, donus_noktalari.get(kapi, giris_noktasi))
		return
	var hedef: String = oda()["yollar"][dal]
	if hedef == "":
		_geciliyor = false
		return
	yurunen[konum + ">" + hedef] = true
	gecmis.append(konum)
	oda_baslat(hedef)
