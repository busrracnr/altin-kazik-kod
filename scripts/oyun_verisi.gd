extends Node

const KARAKTER_KADIN := "Kadın Kam"
const KARAKTER_ERKEK := "Erkek Kam"

## menu.gd'deki TAKVIM_HAYVANLARI sırası (secilen_takvim_yili bu dizinin indeksidir).
const YIL_BARS := 2
const YIL_TAVISGAN := 3
const YIL_LUU := 4
const YIL_YUNT := 6
const YIL_KOY := 7
const YIL_BICIN := 8
const YIL_IT := 10
const YIL_TONGUZ := 11

## Koy Yılı evliliğinin bedelleri (bkz. saray_haberi).
const EVLILIK_IYILESME := 0.5
const EVLILIK_KUT := 0.6

const TERAZI_SINIRI := 100

## Kamı iyileştirebilen kaynaklar. true: miktar sabittir, Ak–Kara ve evlilik değiştirmez.
const CAN_KAYNAKLARI := {
	&"cali": true, &"kutsal_agac": true, &"azami_can": true, &"dinlenme": true,
	&"ocak": false, &"umay": false, &"kafatasi_kadeh": false, &"ak_geyik": false, &"kat_girisi": false, &"ay_koca": true,
}

signal kut_degisti(toplam: int)
## Kut bir şeye harcandığında (sunak, güçlenme): kam güçlenme efektini oynatır.
signal kut_harcandi(miktar: int, kalan: int)
signal can_degisti(can: int, azami: int)
## Kam iyileşti: gerçekten eklenen can ve kaynağı.
signal can_yenilendi(miktar: int, kaynak: StringName)
signal yetenek_kazanildi(ad: String)
signal terazi_degisti(deger: int)
signal esya_kazanildi(ad: String)
signal akca_degisti(toplam: int)

@export var secili_karakter: String = KARAKTER_KADIN
## Yolculuk boyunca kazanılan yeteneklerin adları ("Yazgı ve Yetenekler" panelinde listelenir).
var kazanilan_yetenekler: Array[String] = []
## Toplanan Kut (düşmanlardan düşen ruh ışıkları). Kalıcıdır; Uluğ Kayın'da yıldızlara harcanır.
var kut: int = 0
## Kamın başlangıç azami canı. Yolculuk içindeki artış ve eksilişler bunun üstüne eklenir;
## iyileşme oranları ve kritik eşik (burning) azami cana göre yüzdeyle hesaplanır.
@export_range(1, 200) var base_max_hp: int = 26
## Yeni kata girerken yenilenen pay: eksik canın oranı (1 = can dolar). Her katta işler.
@export_range(0.0, 1.0) var kat_girisi_iyilesmesi: float = 1.0
## Kutsal Ağaç'ın her ölümden sonra verdiği can.
@export_range(0, 200) var olum_sonrasi_iyilesme: int = 5
var azami_can: int = base_max_hp
var can: int = base_max_hp

# --- Yazgı (menu.gd bu alanlar varsa doldurur) ---
var yazgi_secildi := false
var secilen_takvim_yili: int = -1
var secilen_ay_evresi: int = 0
var aktif_takimyildiz: String = ""
## Bu yolculukta açılan gök işaretleri: 0 yalnız yıl, 1 ay, 2 takımyıldız, 3 yazgı sözü (kat_1.gd, _gogu_ac).
var gok_acilan := 3
var yazgi_sozu: String = ""

# --- Run içi (Oba'dan her yola çıkışta sıfırlanır) ---
## Ak–Kara Terazisi: −100 (Kara) … +100 (Ak).
var ak_kara: int = 0
var akca: int = 0
var yildiz_tozu: int = 0
## Run boyunca alınan eşyalar / lütuflar (ad listesi).
var esyalar: Array[String] = []
## Run sonuna kadar yanında savaşan dostların adları (ör. It Yılı'nda Kara Tilki).
var dostlar: Array[String] = []
## Kargı hasarına eklenen run içi bonus ve çarpan.
var hasar_bonusu: int = 0
var hasar_carpani: float = 1.0
## Bu ölümün Kutsal Ağaç hakkı: her ölümde açılır, kullanınca ya da YOLA ÇIK'ta kapanır.
var death_heal_pending := false
## Alınan her darbeden düşülür (darbe en az 1 kalır).
var zirh: int = 0
## İpek mendil: alınan ilk darbeyi yarıya indirir.
var ipek_mendil := false
## Nazar Boncuğu: her odada ilk darbeyi engeller, bu kadar darbede kırılır.
var nazar_kalan: int = 0
var nazar_hazir := false
var evli := false
## Evliliğin ortaya çıkan bedelleri: 1 iyileşme yarım, 2 kaftan yavaşlatır, 3 Kut payı gider.
var evlilik_bedeli: int = 0
var _kut_kusuru := 0.0
## Uluğ Kayın'da yakılan yıldızlar (GokHaritasi). Kalıcı.
var yildizlar: Array[String] = []
## Kut ve yıldızların kalıcı kaydı. Boşsa diske yazılmaz.
var kalici_yolu := "user://kalici.save"
## Ay-Koca bu yolculukta kamı kaldırdı mı?
var ay_koca_kullanildi := false
## Yeni katlarda harita ve ödüller karıştırılsın mı? Testler kapatır.
var harita_karisik := true

# --- Kaldığı odaya dönüş ---
## Diskteki yolculuk kaydı: oyun kapanıp açılınca da kaldığı oda bekler. Boşsa diske yazılmaz.
var kayit_yolu := "user://yolculuk_kaydi.save"
## İçinde bulunulan odanın giriş kaydı (OdaYoneticisi yazar): floor_id, room_id, giris, entry_hp,
## harita durumu ve yolculuk değerleri.
var oda_kaydi: Dictionary = {}
## Kam düşünce ya da yolculuğu yarıda bırakınca oda_kaydi buraya geçer. YOLA ÇIK ve menüdeki
## Devam Et bunu tüketip kaldığı odayı açar.
var pending_room_revive: Dictionary = {}
## kati_gec ile geçilen kat (0: yok).
var gecilen_kat := 0
## Oda kaydına giren yolculuk değerleri (can hariç: o entry_hp'dir).
const KAYIT_ALANLARI: Array[StringName] = [&"kut", &"azami_can", &"ak_kara", &"akca", &"yildiz_tozu",
	&"esyalar", &"dostlar", &"kazanilan_yetenekler", &"hasar_bonusu", &"hasar_carpani",
	&"zirh", &"ipek_mendil", &"nazar_kalan", &"nazar_hazir", &"evli", &"evlilik_bedeli", &"_kut_kusuru"]


func _ready() -> void:
	# Test betikleri (-s) oyuncunun kaydına dokunmaz.
	if get_tree().get_script() != null:
		kayit_yolu = ""
		kalici_yolu = ""
		harita_karisik = false
	kalici_yukle()
	kaydi_yukle()


func karakter_sec(karakter_adi: String) -> void:
	var temiz := karakter_adi.strip_edges().to_lower()
	if temiz in ["erkek", "erkek kam"]:
		secili_karakter = KARAKTER_ERKEK
	elif temiz in ["kadin", "kadın", "kadin kam", "kadın kam"]:
		secili_karakter = KARAKTER_KADIN
	else:
		secili_karakter = karakter_adi.strip_edges()


func erkek_secili_mi() -> bool:
	return secili_karakter.strip_edges().to_lower() in ["erkek", "erkek kam"]


## Kapatılırken ya da telefonda arka plana alınırken Kut ve yıldızlar saklanır.
func _notification(ne: int) -> void:
	if ne in [NOTIFICATION_WM_CLOSE_REQUEST, NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_WM_GO_BACK_REQUEST]:
		kalici_yaz()


## Seçili takvim yılı verilen yıl mı (YIL_IT, YIL_BARS ...)?
func yil_mi(yil: int) -> bool:
	return yazgi_secildi and secilen_takvim_yili == yil


## Oba'dan yola çıkarken run içi değerleri sıfırlar; Kut ve yazgı kalır.
func run_baslat() -> void:
	ak_kara = 0
	akca = 0
	esyalar.clear()
	dostlar.clear()
	hasar_bonusu = 0
	hasar_carpani = 1.0
	ay_koca_kullanildi = false
	azami_can = base_max_hp
	oda_kaydi = {}
	pending_room_revive = {}
	evliligi_bitir()
	ipek_mendil = false
	nazar_kalan = 0
	nazar_hazir = false
	akca_degisti.emit(akca)
	gecilen_kat = 0
	set_hp(maxi(can, 1))
	death_heal_pending = false
	terazi_degisti.emit(ak_kara)
	kaydi_yaz()


# ---------------------------------------------------------------- katlar

## Bütün kat sahneleri _ready'de çağırır. Kaldığı odaya dönüyorsa o kaydı verir (can entry_hp).
## Yoksa yeni kata giriliyordur: alt kattan geçildiyse yolculuk sürer, Oba'dan gelindiyse baştan
## başlar; iki durumda da can yenilenir. İlk odanın entry_hp kaydı bundan sonra alınır.
func kata_gir(kat: int) -> Dictionary:
	var dirilis := dirilisi_tuket(kat)
	if not dirilis.is_empty():
		return dirilis
	if gecilen_kat == kat:
		gecilen_kat = 0
		oda_kaydi = {}
	else:
		run_baslat()
	heal_kam(ceili((azami_can - can) * kat_girisi_iyilesmesi), &"kat_girisi")
	return {}


## Kat bitti, sıradaki kata geçiliyor: yolculuk değerleri korunur.
func kati_gec(sonraki_kat: int) -> void:
	gecilen_kat = sonraki_kat


# ---------------------------------------------------------------- ölünce odaya dönüş

## Yolculuk değerlerinin kopyası (oda kaydı için).
func durum_kopyasi() -> Dictionary:
	var d := {}
	for a in KAYIT_ALANLARI:
		var deger: Variant = get(a)
		d[a] = deger.duplicate() if deger is Array else deger
	return d


## Kam düştü: odanın giriş kaydı bekleyen dönüşe çevrilir, yolculuk değerleri ve can odaya
## girerkenki hâline döner. olum: ölüm anının bilgisi (dalga, boss fazı).
## Kayıt yoksa can dolar ve false döner; sıradaki YOLA ÇIK yeni yolculuk başlatır.
func olumu_kaydet(olum: Dictionary = {}) -> bool:
	if oda_kaydi.is_empty():
		evliligi_bitir()
		can_doldur(&"dinlenme")
		return false
	oda_kaydi.merge(olum, true)
	_beklet(true)
	return true


## Kam sağken yolculuğu yarıda bıraktı (Esc, Oba'ya Dön, pencereyi kapatma): kaldığı oda bekler.
## Bitmemiş oda girişteki hâliyle, bitmiş oda (oda_bitti) o anki canla açılır.
func yolculugu_beklet(oda_bitti: bool) -> bool:
	if oda_kaydi.is_empty():
		return false
	if oda_bitti:
		oda_kaydi["entry_hp"] = can
	_beklet(false)
	return true


func _beklet(oldu: bool) -> void:
	pending_room_revive = oda_kaydi
	oda_kaydi = {}
	pending_room_revive["olum"] = oldu
	death_heal_pending = oldu
	_kayda_don()
	kaydi_yaz()


## Yolculuk değerlerini ve canı bekleyen odanın kaydına getirir.
func _kayda_don() -> void:
	var durum: Dictionary = pending_room_revive["durum"]
	for a in KAYIT_ALANLARI:
		var deger: Variant = durum[a]
		if deger is Array:
			get(a).assign(deger)
		else:
			set(a, deger)
	set_hp(maxi(int(pending_room_revive["entry_hp"]), 1))
	kut_degisti.emit(kut)
	terazi_degisti.emit(ak_kara)
	akca_degisti.emit(akca)


## Bekleyen odanın kat sahnesi; bekleyen yolculuk yoksa "".
func devam_sahnesi() -> String:
	var yol := str(pending_room_revive.get("sahne", ""))
	return yol if yol != "" and ResourceLoader.exists(yol) else ""


## Yarım yolculuğu diske yazar; yolculuk yoksa kaydı siler.
func kaydi_yaz() -> void:
	kalici_yaz()
	if kayit_yolu == "":
		return
	var kayit := pending_room_revive if not pending_room_revive.is_empty() else oda_kaydi
	if kayit.is_empty():
		if FileAccess.file_exists(kayit_yolu):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(kayit_yolu))
		return
	var f := FileAccess.open(kayit_yolu, FileAccess.WRITE)
	if f == null:
		push_warning("Yolculuk kaydı yazılamadı: %d" % FileAccess.get_open_error())
		return
	f.store_var({"oda": kayit, "olum_hakki": death_heal_pending, "gok": gok_acilan, "ay_koca": ay_koca_kullanildi})


## Kut ve yıldızlar, yolculuk kaydından ayrı durur: yolculuk bitince de kalır.
func kalici_yaz() -> void:
	if kalici_yolu == "":
		return
	var f := FileAccess.open(kalici_yolu, FileAccess.WRITE)
	if f == null:
		push_warning("Kalıcı kayıt yazılamadı: %d" % FileAccess.get_open_error())
		return
	f.store_var({"kut": kut, "yildizlar": yildizlar})


func kalici_yukle() -> void:
	if kalici_yolu == "" or not FileAccess.file_exists(kalici_yolu):
		return
	var f := FileAccess.open(kalici_yolu, FileAccess.READ)
	var k: Variant = f.get_var() if f != null else null
	if not (k is Dictionary and k.get("yildizlar") is Array):
		return
	kut = maxi(int(k.get("kut", 0)), 0)
	yildizlar.clear()
	for id in k["yildizlar"]:
		if GokHaritasi.YILDIZLAR.has(id) and not id in yildizlar:
			yildizlar.append(id)


## Oyun açılırken: önceki oturumda yarım kalan yolculuk varsa kaldığı oda bekler.
func kaydi_yukle() -> void:
	if kayit_yolu == "" or not FileAccess.file_exists(kayit_yolu):
		return
	var f := FileAccess.open(kayit_yolu, FileAccess.READ)
	var veri: Variant = f.get_var() if f != null else null
	if not (veri is Dictionary and veri.get("oda") is Dictionary):
		return
	var oda: Dictionary = veri["oda"]
	gok_acilan = int(veri.get("gok", 3))
	ay_koca_kullanildi = bool(veri.get("ay_koca", false))
	# 0.7 ve öncesinde Kut yalnız yolculuk kaydındaydı.
	if not FileAccess.file_exists(kalici_yolu) and oda.get("durum") is Dictionary:
		kut = maxi(int(oda["durum"].get(&"kut", 0)), 0)
	# Eski sürümden kalan eksik kayıt yolculuğu bozmasın.
	if not (oda.has_all(["floor_id", "room_id", "entry_hp", "giris", "kat_hasar_carpani", "gecmis", "ziyaret",
			"bitenler", "yurunen", "kesfedilen", "toplanan_calilar"]) and oda.get("durum") is Dictionary and oda["durum"].has_all(KAYIT_ALANLARI)):
		return
	if str(oda.get("sahne", "")).ends_with("gezi_odasi.tscn"):  # 0.2 sürümünün tek odalık üst katları
		oda["sahne"] = "res://scenes/ust_kat.tscn"
		oda["floor_id"] = 3 if int(oda["floor_id"]) == 4 else int(oda["floor_id"])
	pending_room_revive = oda
	death_heal_pending = bool(veri.get("olum_hakki", false))
	_kayda_don()


## Bu katta bekleyen dönüşü verir ve siler (yoksa boş). Diskteki kayıt oda açılınca yenilenir.
func dirilisi_tuket(kat: int) -> Dictionary:
	if int(pending_room_revive.get("floor_id", -1)) != kat:
		return {}
	var kayit := pending_room_revive
	pending_room_revive = {}
	death_heal_pending = false
	set_hp(maxi(int(kayit["entry_hp"]), 1))
	return kayit


## Yeni Yolculuk: başka bir yazgıyla başlanıyor, yarım kalan yolculuk biter.
func yolculugu_unut() -> void:
	var bekliyordu := not pending_room_revive.is_empty()
	oda_kaydi = {}
	pending_room_revive = {}
	kaydi_yaz()
	if not bekliyordu:
		return
	death_heal_pending = false
	evliligi_bitir()
	can_doldur(&"dinlenme")


## Kut ekler, yeni toplamı döndürür.
func kut_ekle(miktar: int) -> int:
	if miktar > 0 and evlilik_bedeli >= 3:
		var pay := miktar * EVLILIK_KUT + _kut_kusuru
		miktar = floori(pay + 0.001)
		_kut_kusuru = maxf(pay - miktar, 0.0)
	kut = maxi(kut + miktar, 0)
	kut_degisti.emit(kut)
	return kut


## Kut harcar; yetmiyorsa hiçbir şey değişmez ve false döner.
func kut_harca(miktar: int) -> bool:
	if miktar <= 0 or kut < miktar:
		return false
	kut -= miktar
	# Bekleyen yolculuk açılınca eski Kut geri yüklenmesin.
	if pending_room_revive.get("durum") is Dictionary:
		pending_room_revive["durum"][&"kut"] = kut
	kut_degisti.emit(kut)
	kut_harcandi.emit(miktar, kut)
	return true


# ---------------------------------------------------------------- can (tek kapı)
# Kamın canını yalnızca buradaki fonksiyonlar değiştirir. Can artışı heal_kam'dan geçer ve
# kaynağını söylemek zorundadır; can_yenilendi ile ekranda görünür, sessiz iyileşme olmaz.

## Canı verilen değere ayarlar (0 … azami) ve duyurur. İyileşme için heal_kam kullan.
func set_hp(deger: int) -> int:
	can = clampi(deger, 0, azami_can)
	can_degisti.emit(can, azami_can)
	return can


## Kamı iyileştirir; gerçekten eklenen canı döndürür. source CAN_KAYNAKLARI'nda olmalı:
## değeri true ise miktar olduğu gibi eklenir, false ise Ak–Kara ve evlilik payı işler.
func heal_kam(amount: int, source: StringName) -> int:
	if not CAN_KAYNAKLARI.has(source):
		push_error("Bilinmeyen can kaynağı: " + source)
		return 0
	if amount <= 0:
		return 0
	if not CAN_KAYNAKLARI[source]:
		amount = roundi(amount * terazi_iyilesme_carpani())
		if evlilik_bedeli >= 1:
			amount = maxi(floori(amount * EVLILIK_IYILESME), 1)
	var once := can
	set_hp(can + amount)
	if can > once:
		can_yenilendi.emit(can - once, source)
	return can - once


## Eksik canın tamamı kadar iyileştirir (evlilikte yarısı).
func can_doldur(source: StringName) -> int:
	return heal_kam(azami_can - can, source)


## Canı azaltır (0'ın altına inmez), kalan canı döndürür.
func can_azalt(miktar: int) -> int:
	return set_hp(can - miktar)


## Azami canı değiştirir; artışta can da o kadar artar.
func azami_can_degistir(fark: int) -> void:
	azami_can = maxi(azami_can + fark, 1)
	set_hp(maxi(can, 1))
	heal_kam(fark, &"azami_can")


## Kutsal Ağaç yalnızca ölümden sonra iyileştirir: bu ölümün hakkı duruyor mu, can eksik mi?
func agacta_iyilesebilir_mi() -> bool:
	return death_heal_pending and can < azami_can


## Ölüm sonrası iyileşme: her ölümde bir kez. Öldüğü odaya bu canla dönülür.
## İyileşen miktarı döndürür (0 = iyileşme olmadı).
func agacta_iyiles() -> int:
	if not agacta_iyilesebilir_mi():
		return 0
	death_heal_pending = false
	var miktar := heal_kam(olum_sonrasi_iyilesme, &"kutsal_agac")
	pending_room_revive["entry_hp"] = can
	kaydi_yaz()
	return miktar


func akca_ekle(miktar: int) -> int:
	akca = maxi(akca + miktar, 0)
	akca_degisti.emit(akca)
	return akca


## Yeni oda: Nazar Boncuğu yeniden korur.
func oda_basladi() -> void:
	nazar_hazir = nazar_kalan > 0


## Darbeyi Nazar Boncuğu mu karşıladı? (true ise can hiç azalmaz)
func nazar_engelledi_mi() -> bool:
	if not nazar_hazir or nazar_kalan <= 0:
		return false
	nazar_hazir = false
	nazar_kalan -= 1
	if nazar_kalan == 0:
		esyalar.erase("Nazar Boncuğu")
	return true


## Kama gelen darbenin mendil ve zırhtan sonraki değeri. Mendil bu darbede harcanır.
func darbe_hesapla(miktar: int) -> int:
	if miktar <= 0:
		return miktar
	if ipek_mendil:
		ipek_mendil = false
		miktar = ceili(miktar * 0.5)
	return maxi(miktar - zirh, 1)


# ---------------------------------------------------------------- Koy Yılı: evlilik

func evlen() -> void:
	if evli:
		return
	evli = true
	evlilik_bedeli = 0
	_kut_kusuru = 0.0
	zirh += 2
	azami_can_degistir(6)


## Evliliğin sıradaki bedelini açığa çıkarır, "Saraydan haber" metnini döndürür (kalmadıysa "").
func saray_haberi() -> String:
	if not evli or evlilik_bedeli >= 3:
		return ""
	evlilik_bedeli += 1
	return [
		"Saray hekimi yalnızca saraydakileri iyileştirir. İyileşme %50 azaldı.",
		"İpek kaftan yerlere kadar uzunmuş. Yürüyüşün %15 yavaşladı.",
		"Muhafız ganimeti çeyiz için saraya taşıyor. Kut kazancı %40 azaldı.",
	][evlilik_bedeli - 1]


func evliligi_bitir() -> void:
	evli = false
	evlilik_bedeli = 0
	zirh = 0


## Teraziyi kaydırır (+ Ak, − Kara). Biçin (Maymun) Yılı'nda Kara'ya kayış ×1.5.
## Yeni değeri döndürür.
func terazi_kaydir(miktar: int) -> int:
	var etki := miktar
	if miktar < 0 and yil_mi(YIL_BICIN):
		etki = roundi(miktar * 1.5)
	ak_kara = clampi(ak_kara + etki, -TERAZI_SINIRI, TERAZI_SINIRI)
	terazi_degisti.emit(ak_kara)
	return ak_kara


## Terazinin sezdirilmeden işleyen etkileri (tasarım, Bölüm 10): her −25 için hasar +%5,
## her +25 için iyileşme +%10. Değer hiçbir ekranda yazılmaz.
func terazi_hasar_carpani() -> float:
	@warning_ignore("integer_division")
	return 1.0 + (maxi(-ak_kara, 0) / 25) * 0.05


func terazi_iyilesme_carpani() -> float:
	@warning_ignore("integer_division")
	return 1.0 + (maxi(ak_kara, 0) / 25) * 0.10


## "Ak", "Kara", "Denge" ya da "Orta" (tasarım dokümanı, Bölüm 2).
func terazi_durumu() -> String:
	if ak_kara >= 80:
		return "Ak"
	if ak_kara <= -80:
		return "Kara"
	if absi(ak_kara) <= 10:
		return "Denge"
	return "Orta"


func esya_ekle(ad: String) -> void:
	esyalar.append(ad)
	esya_kazanildi.emit(ad)
	Ses.cal("esya")


func esya_var_mi(ad: String) -> bool:
	return ad in esyalar


func yetenek_var_mi(ad: String) -> bool:
	return ad in kazanilan_yetenekler


## Yeteneği listeye bir kez ekler; yeni eklendiyse true döner.
func yetenek_ekle(ad: String) -> bool:
	var temiz := ad.strip_edges()
	if temiz == "" or temiz in kazanilan_yetenekler:
		return false
	kazanilan_yetenekler.append(temiz)
	yetenek_kazanildi.emit(temiz)
	Ses.cal("esya")
	return true
