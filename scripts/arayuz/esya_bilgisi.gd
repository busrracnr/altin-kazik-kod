class_name EsyaBilgisi
extends RefCounted
## Kazanılan eşya, lütuf ve yeteneklerin simgesi ile tek satırlık açıklaması. Ekrandaki eşya sırası
## ve eşya listesi buradan okur. Seçim ekranında simge gösterilmez: seçenekler birbirinden ayırt edilmemeli. Yeni eşya: listeye bir satır, assets/esyalar'a 48x48 simge.

const KLASOR := "res://assets/esyalar/%s.png"

const LISTE := {
	"Kafatası Kadeh": ["kafatasi_kadeh", "Her öldürmede +1 can; ocaklar iyileştirmez"],
	"Kıyra Bezi": ["kiyra_bezi", "Kıyra Ağacı'nda bir dilek daha"],
	"Kurt Dişi": ["kurt_disi", "Kargı hasarı +%15"],
	"Nazar Boncuğu": ["goz_boncugu", "Her odada ilk darbeyi karşılar, 5 darbede kırılır"],
	"Bakır Çıngırak": ["cingirak", "Zırh +1"],
	"Kürek Kemiği": ["kurek_kemigi", "Haritada bütün kat görünür"],
	"Balık Gözü": ["balik_gozu", "Haritanın tamamı görünür"],
	"Ejder Pulu": ["ejder_pulu", "Zırh +2"],
	"Altın Kese": ["akca_kesesi", "Yolculuk sonunda her 10 Akça 1 Kut olur"],
	"Bereket Boncuğu": ["bereket_boncugu", "Oda sonunda %15 ihtimalle ikinci ödül"],
	"Umay'ın Lütfu": ["umay_besigi", "Azami can +5"],
	"Kızagan'ın Lütfu": ["kizagan_kalkani", "Kargı hasarı +1"],
	"Karaş Han'ın Eli": ["karas_eli", "Kargı hasarı ×1.5, azami can −5"],
	"Od İyesi'nin Alevi": ["od_alevi", "Kargı hasarı +1"],
	"Sağlık Dileği": ["sifali_ot", "Azami can +3"],
	"Yol Dileği": ["kiyra_bezi", "Kargı hasarı +1"],
	"Yıldız Bilgisi": ["yildiz_haritasi", "Haritada komşu odalar görünür"],
	"Oğuz'un Avı": ["oguz_avi", "Kıyand'ı yenen kamın nişanı"],
	"İpek Mendil": ["ipek_mendil", "Alacağın ilk darbe yarıya iner"],
	"İpek Kaftan": ["ipek_kaftan", "Zırh +2, azami can +6"],
	"Kuğu Tüyü": ["kugu_tuyu", "Yürüyüşün %10 hızlanır"],
	"Ay Parçası": ["ay_parcasi", "Kargı hasarı +%20"],
	"Bengisu Matarası": ["bengisu_matarasi", "Azami can +6"],
	"Baykuş Pençesi": ["baykus_pencesi", "Kargı hasarı +1"],
	"Keçe Çizme": ["kece_cizme", "Yürüyüşün %10 hızlanır"],
	"Süt Kâsesi": ["sut_kasesi", "Azami can +5"],
	"Kara Güneş Parçası": ["kara_gunes_parcasi", "Kargı hasarı +%30, azami can −4"],
	"Ardıç Dalı": ["ardic", "Zırh +1"],
	"Kurt Çenesi": ["kurt_cenesi", "Kargı hasarı +%15"],
	"Yada Taşı": ["yada_tasi", "Zırh +1, azami can +3"],
	"Koç Boynuzu": ["koc_boynuzu", "Zırh +1"],
	"Kurt Postu Eldiveni": ["kurt_postu_eldiveni", "Kargı hasarı +%20"],
	"Yedi Köşeli Yıldız": ["yedi_yildiz", "Azami can +7"],
	"Ülgen'in Nefesi": ["yada_tasi", "Zırh +1"],
	"Ayısıt'ın Sütü": ["sut_kasesi", "Azami can +8"],
	"Erlik'in Tılsımı": ["erlik_tilsimi", "Kargı hasarı +2, azami can −6"],
	# Dövüşü değiştirenler (SavasEtkileri)
	"Yıldırım Taşı": ["yildirim_tasi", "Üçüncü vuruşun düşmanın üstüne yıldırım düşürür"],
	"Köz Kesesi": ["koz_kesesi", "Atılınca arkanda düşmanları yakan ateş kalır"],
	"Kasırga Püskülü": ["kasirga_puskulu", "Üçüncü vuruşun çevrendeki herkese değer"],
	"Küzgü Ayna": ["kuzgu_ayna", "Darbe yiyince yakınındaki düşmanlar 3 hasar alıp savrulur"],
	"Davul Tokmağı": ["davul_tokmagi", "Atılırken içinden geçtiğin düşmanlar sersemler"],
	"Buz Saçağı": ["buz_sacagi", "Donan ya da sersemleyen düşmana %50 fazla vurursun"],
	"Od Yılanı": ["od_yilani", "Yanan düşman ölünce ateşi yanındakilere sıçrar"],
	"Yel Nalı": ["yel_nali", "Art arda iki kez atılabilirsin"],
	"Uzun Sap": ["uzun_sap", "Kargın daha uzağa erişir"],
	"Ongun Boynuzu": ["ongun_boynuzu", "Ölen düşmanın ruhu en yakın düşmana çarpar, 3 hasar"],
	"Kızıl Kuşak": ["kizil_kusak", "Canın %40'ın altındayken %50 fazla vurursun"],
	"Yankı Çanı": ["yanki_cani", "Her 5. isabetin kendini bir kez tekrarlar"],
}


## Simgeler burada tutulur: _draw içinde yüklenip bırakılan resim ekrana beyaz çıkar.
static var _resimler: Dictionary = {}


static func simge(ad: String) -> Texture2D:
	if not LISTE.has(ad):
		return null
	if not _resimler.has(ad):
		_resimler[ad] = load(KLASOR % LISTE[ad][0])
	return _resimler[ad]


## Kamın üstündekiler, alınış sırasıyla: {ad, adet, rozet}. rozet simgenin köşesine yazılır.
static func ustundekiler(veri: Node) -> Array[Dictionary]:
	var l: Array[Dictionary] = []
	if veri == null:
		return l
	var adlar: Array = veri.kazanilan_yetenekler + veri.esyalar
	if veri.evli:
		adlar.append("İpek Kaftan")
	if veri.ipek_mendil:
		adlar.append("İpek Mendil")
	for ad in adlar:
		if not LISTE.has(ad) or l.any(func(o: Dictionary) -> bool: return o["ad"] == ad):
			continue
		var adet := adlar.count(ad)
		var rozet := str(veri.nazar_kalan) if ad == "Nazar Boncuğu" else "×%d" % adet if adet > 1 else ""
		l.append({"ad": ad, "adet": adet, "rozet": rozet})
	return l
