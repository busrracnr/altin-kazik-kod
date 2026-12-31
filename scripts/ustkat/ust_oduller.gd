class_name UstOduller
extends RefCounted
## Kat 2, yer altı ve Kat 3'ün elit ve boss ödülleri. Etkiler veriden okunur:
##   carpan (kargı hasarı ×), ek (kargı hasarı +), zirh, can (azami can), dolar, hiz (yürüyüş), terazi

const HIZ_PAYI := 1.1

const ESYALAR := {
	"Kuğu Tüyü": {"soz": "Yürüyüşün %10 hızlanır", "hiz": true},
	"Ay Parçası": {"soz": "Kargı hasarı +%20", "carpan": 1.2},
	"Bengisu Matarası": {"soz": "Azami can +6, can dolar", "can": 6, "dolar": true},
	"Baykuş Pençesi": {"soz": "Kargı hasarı +1", "ek": 1},
	"Keçe Çizme": {"soz": "Yürüyüşün %10 hızlanır", "hiz": true},
	"Süt Kâsesi": {"soz": "Azami can +5, can dolar", "can": 5, "dolar": true},
	"Kara Güneş Parçası": {"soz": "Kargı hasarı +%30, azami can −4", "carpan": 1.3, "can": -4, "terazi": -10},
	"Ardıç Dalı": {"soz": "Zırh +1", "zirh": 1},
	"Kurt Çenesi": {"soz": "Kargı hasarı +%15", "carpan": 1.15},
	"Yada Taşı": {"soz": "Zırh +1, azami can +3", "zirh": 1, "can": 3},
	"Koç Boynuzu": {"soz": "Zırh +1", "zirh": 1},
	"Kurt Postu Eldiveni": {"soz": "Kargı hasarı +%20", "carpan": 1.2},
	"Yedi Köşeli Yıldız": {"soz": "Azami can +7, can dolar", "can": 7, "dolar": true},
}
const HAVUZ := {
	"2e": ["Kuğu Tüyü", "Ay Parçası", "Bengisu Matarası"],
	"2b": ["Baykuş Pençesi", "Keçe Çizme", "Süt Kâsesi"],
	"20e": ["Kara Güneş Parçası", "Ardıç Dalı", "Süt Kâsesi"],
	"20b": ["Kurt Çenesi", "Yada Taşı", "Bengisu Matarası"],
	"3e": ["Koç Boynuzu", "Kurt Postu Eldiveni", "Yedi Köşeli Yıldız"],
}


static func secenekler(kat: int, boss: bool, veri: Node) -> Array[Dictionary]:
	var s: Array[Dictionary] = []
	for ad in HAVUZ["%d%s" % [kat, "b" if boss else "e"]]:
		if veri == null or not veri.esya_var_mi(ad):
			s.append({"kimlik": "ust", "metin": ad, "aciklama": ESYALAR[ad]["soz"], "aktif": true, "terazi": int(ESYALAR[ad].get("terazi", 0))})
	if veri != null and veri.harita_karisik:
		s.shuffle()
		s = s.slice(0, 1)
		s.append_array(OdulTablosu.dovus_esyalari(veri, 2))
	if s.is_empty():
		s.append({"kimlik": "dilek_bolluk", "metin": "Kut ışığı", "aciklama": "+10 Kut", "aktif": true, "terazi": 0})
	return s


static func uygula(secenek: Dictionary, veri: Node) -> String:
	var ad: String = secenek["metin"]
	var e: Dictionary = ESYALAR[ad]
	veri.hasar_carpani *= float(e.get("carpan", 1.0))
	veri.hasar_bonusu += int(e.get("ek", 0))
	veri.zirh += int(e.get("zirh", 0))
	if e.has("can"):
		veri.azami_can_degistir(e["can"])
	if e.has("dolar"):
		veri.can_doldur(&"umay")
	if e.has("terazi"):
		veri.terazi_kaydir(e["terazi"])
	veri.esya_ekle(ad)
	return "%s: %s" % [ad, e["soz"]]


## Eşyalardan gelen yürüyüş çarpanı.
static func hiz_carpani(veri: Node) -> float:
	var c := 1.0
	for ad in ESYALAR:
		if ESYALAR[ad].has("hiz") and veri.esya_var_mi(ad):
			c *= HIZ_PAYI
	return c
