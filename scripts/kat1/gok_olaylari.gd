class_name GokOlaylari
extends RefCounted
## Gök olayları (Tasarım Dokümanı, Bölüm 11): odaya girişte %15 ihtimalle biri seçilir
## (Tonguz Yılı'nda %30). Yazgı sözünde adı geçen olay üç kat daha sık çıkar.
## Burada seçim, kart metni ve oda ışığı var; oyun etkileri GokEtkisi'nde.

const IHTIMAL := 0.15
const IHTIMAL_TONGUZ := 0.30
const YAZGI_AGIRLIGI := 3.0

const OLAYLAR: Array[Dictionary] = [
	{"ad": "Yıldırım", "soz": "Çakay Han yayını gerdi.", "renk": Color(1.0, 0.92, 0.45), "isik": Color(0.08, 0.1, 0.24, 0.3)},
	{"ad": "Ay Tutulması", "soz": "Ay Ata yüzünü örttü.", "renk": Color(0.85, 0.4, 0.4), "isik": Color(0.06, 0.0, 0.06, 0.32)},
	{"ad": "Dolunay", "soz": "Ay Ata bu gece dolgun.", "renk": Color(0.92, 0.95, 1.0), "isik": Color(0.7, 0.82, 1.0, 0.1)},
	{"ad": "Kayan Yıldız Yağmuru", "soz": "Gökten ateş yağıyor.", "renk": Color(1.0, 0.62, 0.3), "isik": Color(1.0, 0.45, 0.15, 0.08)},
	{"ad": "Ülker'in Soğuğu", "soz": "Ülker yükseldi, ayaz indi.", "renk": Color(0.55, 0.85, 1.0), "isik": Color(0.35, 0.65, 1.0, 0.13)},
	{"ad": "Yedi Kurt Koşusu", "soz": "Yedi Kurt aç, gökte ulumalar var.", "renk": Color(0.75, 0.75, 0.85), "isik": Color(0.15, 0.1, 0.3, 0.16)},
]


## Bu odanın gök olayı; olay yoksa boş sözlük. haric: bu odada çıkmaması gereken olaylar.
static func sec(veri: Node, haric: Array = []) -> Dictionary:
	var ihtimal := IHTIMAL
	if veri != null and veri.has_method("yil_mi") and veri.yil_mi(veri.YIL_TONGUZ):
		ihtimal = IHTIMAL_TONGUZ
	if randf() >= ihtimal:
		return {}
	var soz := str(veri.yazgi_sozu) if veri != null and "yazgi_sozu" in veri else ""
	var toplam := 0.0
	var agirliklar: Array[float] = []
	for o in OLAYLAR:
		var a := YAZGI_AGIRLIGI if soz.replace("→", "»").contains("» " + str(o["ad"])) else 1.0  # eski kayıtlarda → yazar
		if o["ad"] in haric:
			a = 0.0
		agirliklar.append(a)
		toplam += a
	if toplam <= 0.0:
		return {}
	var r := randf() * toplam
	for i in OLAYLAR.size():
		r -= agirliklar[i]
		if r <= 0.0 and agirliklar[i] > 0.0:
			return OLAYLAR[i]
	return OLAYLAR[0]
