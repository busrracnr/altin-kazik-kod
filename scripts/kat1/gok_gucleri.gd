class_name GokGucleri
extends RefCounted
## Yolculuğun ay evresi ve takımyıldızının kama verdiği güçler (Tasarım Dokümanı, 5. bölüm).
## Güç, gökte açıldığı anda başlar (OyunVerisi.gok_acilan: 1 ay, 2 takımyıldız).
## Yalnız ufkun üstündeki takımyıldız çalışır; diğer ikisi Gök Haritası yapılınca yarı güçte eklenecek.

enum Ay { YOK = -1, YENI, HILAL, DORDUN, DOLUNAY }

const AY_METNI: Array[String] = [
	"Atıldıktan hemen sonraki ilk vuruşun iki kat vurur.",
	"Yürüyüşün %10 hızlanır, atılman daha çabuk dolar.",
	"Düşman darbeleri %20 hafifler.",
	"Vuruşların %15 ihtimalle iki kat vurur.",
]
const YILDIZ_METNI := {
	"Merküt": "Vuruşların %25 ihtimalle düşmanı yakar. Ay büyüdükçe daha uzun yanar.",
	"Ülker": "Vuruşların %15 ihtimalle düşmanı dondurur.",
	"Üç Maral": "Düşman öldürünce atılman hemen dolar.",
}
const PUSU_SURESI := 1.5
const HILAL_HIZI := 1.1
const HILAL_ATILMA := 0.7
const DORDUN_HASARI := 0.8
const KRITIK_IHTIMALI := 0.15
const KRITIK_CARPANI := 2.0
const YAKMA_IHTIMALI := 0.25
const DONMA_IHTIMALI := 0.15
const DONMA_SURESI := 1.5


## Takımyıldız ne kadar güçlü çalışıyor: 1 ufkun üstünde, 0,5 yalnız ağaçta yakılmış, 0 yok.
static func pay(veri: Node, ad: String) -> float:
	if yildiz(veri) == ad:
		return 1.0
	return 0.5 if GokHaritasi.var_mi(veri, {"Merküt": "merkut", "Ülker": "ulker", "Üç Maral": "uc_maral"}[ad]) else 0.0


static func _isikli(veri: Node) -> bool:
	return GokHaritasi.var_mi(veri, "ay_isigi")


## Ay evresinin sayıları; Ay Ata'nın Işığı yakılmışsa yarı yarıya güçlü.
static func pusu_carpani(veri: Node) -> float:
	return 2.5 if _isikli(veri) else KRITIK_CARPANI


static func hilal_hizi(veri: Node) -> float:
	return 1.15 if _isikli(veri) else HILAL_HIZI


static func hilal_atilma(veri: Node) -> float:
	return 0.55 if _isikli(veri) else HILAL_ATILMA


static func dordun_hasari(veri: Node) -> float:
	return 0.7 if _isikli(veri) else DORDUN_HASARI


static func kritik_ihtimali(veri: Node) -> float:
	var p := 0.0
	var dolunay := ay(veri) == Ay.DOLUNAY
	if dolunay:
		p += 0.22 if _isikli(veri) else KRITIK_IHTIMALI
	if GokHaritasi.var_mi(veri, "dolunay"):
		p += 0.2 if dolunay else 0.05
	return p


static func ay(veri: Node) -> int:
	if veri == null or not veri.yazgi_secildi or veri.gok_acilan < 1:
		return Ay.YOK
	return clampi(int(veri.secilen_ay_evresi), 0, 3)


static func yildiz(veri: Node) -> String:
	return str(veri.aktif_takimyildiz) if veri != null and veri.yazgi_secildi and veri.gok_acilan >= 2 else ""


## Merküt: yanma kaç kez can yakar (Yeni Ay 3 … Dolunay 6).
static func yanma_adedi(veri: Node) -> int:
	return 3 + maxi(ay(veri), 0)


## Duraklatma ekranındaki satırlar: açılmış olan güçler.
static func satirlar(veri: Node, ay_adlari: Array) -> Array[String]:
	var l: Array[String] = []
	if ay(veri) != Ay.YOK:
		l.append("%s: %s" % [ay_adlari[ay(veri)]["ad"], AY_METNI[ay(veri)]])
	if YILDIZ_METNI.has(yildiz(veri)):
		l.append("%s: %s" % [yildiz(veri), YILDIZ_METNI[yildiz(veri)]])
	return l
