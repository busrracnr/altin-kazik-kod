class_name GokHaritasi
extends RefCounted
## Yetenek ağacı (Tasarım Dokümanı, 5. bölüm): Uluğ Kayın'da Kut ile yakılan yıldızlar. Kalıcıdır.
## Burada yalnız veri ve kurallar var; ekranı GokHaritasiEkrani, etkileri SavasEtkileri işler.
##
## Kollar aşağıdan yukarı açılır. Takımyıldız iki komşu kolun ilk iki yıldızını ister ve yakılınca,
## o yolculukta ufkun üstünde değilken de yarı güçte çalışır.

const KOLLAR := {
	"gun": {"ad": "Gün Han", "renk": Color(1.0, 0.72, 0.28), "yildizlar": ["gunes_sicakligi", "altin_cadir", "sahin_pencesi", "gunes_bayrak"]},
	"ay": {"ad": "Ay Han", "renk": Color(0.72, 0.84, 1.0), "yildizlar": ["ay_isigi", "dolunay", "ay_golgesi", "ay_koca"]},
	"yildiz": {"ad": "Yıldız Han", "renk": Color(0.62, 0.95, 0.85), "yildizlar": ["yildiz_bilgisi", "atesli_ok", "tavsancil_gozu", "uc_ok"]},
}
const BEDELLER: Array[int] = [50, 100, 200, 350]
const TAKIMYILDIZ_BEDELI := 300

const YILDIZLAR := {
	"gunes_sicakligi": ["Güneşin Sıcaklığı", "Vuruşların %20 ihtimalle düşmanı yakar."],
	"altin_cadir": ["Altın Çadır", "1 saniye kıpırdamazsan kalkan oluşur, sonraki darbeyi karşılar. Kalkan 12 saniyede bir kurulur."],
	"sahin_pencesi": ["Şahin Pençesi", "Yanan düşmanlara %25 fazla vurursun."],
	"gunes_bayrak": ["Güneş Bayrak", "Savaş başlarken durduğun yere bayrak dikilir. Yanındayken %30 fazla vurursun."],
	"ay_isigi": ["Ay Ata'nın Işığı", "Ay evresinin verdiği güç yarı yarıya artar."],
	"dolunay": ["Dolunay", "Vuruşların %5 ihtimalle iki kat vurur. Dolunayda bu ihtimal %15 artar."],
	"ay_golgesi": ["Ay Gölgesi", "Her savaşta yediğin ilk darbeden sonra 2 saniye hasar almazsın."],
	"ay_koca": ["Ay-Koca", "Her yolculukta bir kez, düşünce Ay-Koca seni yarı canla kaldırır."],
	"yildiz_bilgisi": ["Yıldız Bilgisi", "Haritada komşu odaların ne olduğu görünür."],
	"atesli_ok": ["Ateşli Ok", "Her 6. isabetinde düşmanın üstüne yıldız düşer."],
	"tavsancil_gozu": ["Tavşancıl Gözü", "Eşya seçerken bir kez başka eşyalar isteyebilirsin."],
	"uc_ok": ["Üç Ok", "Üçüncü vuruşun önündeki geniş alana değer."],
	"merkut": ["Merküt", "Ufukta değilken de vuruşların düşmanı yakabilir, yarı güçte."],
	"ulker": ["Ülker", "Ufukta değilken de vuruşların düşmanı dondurabilir, yarı güçte."],
	"uc_maral": ["Üç Maral", "Ufukta değilken de öldürünce atılman dolabilir, yarı güçte."],
}
## Takımyıldız: iki komşu kolu.
const TAKIMYILDIZLAR := {"merkut": ["gun", "ay"], "ulker": ["ay", "yildiz"], "uc_maral": ["yildiz", "gun"]}


static func kolu(id: String) -> String:
	for k in KOLLAR:
		if id in KOLLAR[k]["yildizlar"]:
			return k
	return ""


static func bedel(id: String) -> int:
	if TAKIMYILDIZLAR.has(id):
		return TAKIMYILDIZ_BEDELI
	return BEDELLER[(KOLLAR[kolu(id)]["yildizlar"] as Array).find(id)]


static func var_mi(veri: Node, id: String) -> bool:
	return veri != null and veri.yildizlar.has(id)


## Önündeki yıldızlar yanıyor mu?
static func yolu_acik_mi(veri: Node, id: String) -> bool:
	if TAKIMYILDIZLAR.has(id):
		return TAKIMYILDIZLAR[id].all(func(k: String) -> bool: return var_mi(veri, KOLLAR[k]["yildizlar"][1]))
	var kol: Array = KOLLAR[kolu(id)]["yildizlar"]
	var i := kol.find(id)
	return i == 0 or var_mi(veri, kol[i - 1])


## Neden yakılamıyor? Yakılabiliyorsa "".
static func engel(veri: Node, id: String) -> String:
	if var_mi(veri, id):
		return "Yanıyor"
	if not yolu_acik_mi(veri, id):
		if TAKIMYILDIZLAR.has(id):
			return "Önce %s ve %s kollarının ilk iki yıldızını yak" % TAKIMYILDIZLAR[id].map(func(k: String) -> String: return KOLLAR[k]["ad"])
		return "Önce altındaki yıldızı yak"
	if veri.kut < bedel(id):
		return "%d Kut eksik" % (bedel(id) - veri.kut)
	return ""


## Şu an Kut'un yettiği, yolu açık yıldız sayısı.
static func yakilabilir(veri: Node) -> int:
	return 0 if veri == null else YILDIZLAR.keys().filter(func(id: String) -> bool: return engel(veri, id) == "").size()


static func yak(veri: Node, id: String) -> bool:
	if engel(veri, id) != "" or not veri.kut_harca(bedel(id)):
		return false
	veri.yildizlar.append(id)
	veri.kaydi_yaz()
	Ses.cal("esya")
	return true


static func simge(id: String) -> Texture2D:
	return load("res://assets/yildizlar/%s.png" % id)
