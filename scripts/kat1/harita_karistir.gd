class_name HaritaKaristir
extends RefCounted
## Her yolculukta kat haritasını değiştirir: yakın sütunlardaki odalar yer değiştirir, dalgalardaki
## düşmanlar aynı güçte başka türlerle yeniden kurulur, bazı savaş odalarına eşya konur.
## Aynı tohum aynı haritayı verir (öldüğü odaya dönüşte ve kayıttan devamda harita bozulmaz).
## Yollar ve odaların haritadaki yeri değişmez; ilk oda, boss ve boss öncesi oda hep aynıdır.

## Odayla birlikte taşınmayanlar: haritadaki yer ve yollar.
const SABIT := ["yer", "yollar"]
## Düşmanın dalgadaki ağırlığı. Burada olmayan (elit) türlere dokunulmaz.
const AGIRLIK := {"kormos": 1, "kara_tilki": 2, "kizil_albis": 3, "sari_albis": 3,
	"kara_neme": 1, "aldaci": 2, "ay_yiyen_kurt": 2, "kan_yagmuru": 2, "katay_kopegi": 3}
const EN_COK := {"kormos": 7, "kara_tilki": 3, "kizil_albis": 2, "sari_albis": 1,
	"kara_neme": 5, "aldaci": 3, "ay_yiyen_kurt": 3, "kan_yagmuru": 3, "katay_kopegi": 2}
## Savaş odalarının bu kadarda birinde oda sonunda eşya çıkar.
const ESYA_ARALIGI := 3


## gruplar: içeriği kendi arasında karışan oda adları.
static func karistir(h: Dictionary, tohum: int, gruplar: Array) -> void:
	if tohum == 0:
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = tohum
	for grup in gruplar:
		_yer_degistir(h, grup, rng)
	var savaslar: Array = []
	for id in h:
		if h[id].has("dalgalar"):
			_dalgalari_kur(h[id], rng)
		if int(h[id]["tip"]) == OdaYoneticisi.Tip.SAVAS and int(h[id]["yer"].x) > 0:
			savaslar.append(id)
	# Eşyalı odalar haritaya yayılır: sıradaki her üç savaş odasından biri.
	savaslar.sort_custom(func(a: String, b: String) -> bool: return h[a]["yer"].x * 10 + h[a]["yer"].y < h[b]["yer"].x * 10 + h[b]["yer"].y)
	for i in range(0, savaslar.size(), ESYA_ARALIGI):
		h[savaslar[mini(i + rng.randi() % ESYA_ARALIGI, savaslar.size() - 1)]]["esya"] = true


static func _yer_degistir(h: Dictionary, grup: Array, rng: RandomNumberGenerator) -> void:
	var icerikler: Array[Dictionary] = []
	for id in grup:
		var ic: Dictionary = {}
		for alan in h[id]:
			if not alan in SABIT:
				ic[alan] = h[id][alan]
		icerikler.append(ic)
	for i in range(icerikler.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var t := icerikler[i]
		icerikler[i] = icerikler[j]
		icerikler[j] = t
	for i in grup.size():
		var yeni := icerikler[i]
		for alan in SABIT:
			yeni[alan] = h[grup[i]][alan]
		h[grup[i]] = yeni


static func _dalgalari_kur(o: Dictionary, rng: RandomNumberGenerator) -> void:
	# Kurtların atlara koştuğu odaların dalgası bozulmaz.
	if not o.has("atlar"):
		var turler: Array[String] = []
		for d in o["dalgalar"]:
			for t in d:
				if AGIRLIK.has(t) and not t in turler:
					turler.append(t)
		turler.sort()
		for i in (o["dalgalar"] as Array).size():
			o["dalgalar"][i] = _dalga(o["dalgalar"][i], turler, rng)
	if o.has("duzenler"):
		var d: Array = (o["duzenler"] as Array).duplicate()
		for i in range(d.size() - 1, 0, -1):
			var j := rng.randi_range(0, i)
			var t: Variant = d[i]
			d[i] = d[j]
			d[j] = t
		o["duzenler"] = d


## Aynı toplam ağırlıkta, bu odanın türlerinden yeni bir dalga.
static func _dalga(eski: Dictionary, turler: Array[String], rng: RandomNumberGenerator) -> Dictionary:
	var yeni := {}
	var butce := 0
	for t in eski:
		if AGIRLIK.has(t):
			butce += int(eski[t]) * int(AGIRLIK[t])
		else:
			yeni[t] = eski[t]
	while butce > 0:
		var secenek := turler.filter(func(t: String) -> bool: return AGIRLIK[t] <= butce and int(yeni.get(t, 0)) < EN_COK[t])
		if secenek.is_empty():
			break
		var t: String = secenek[rng.randi() % secenek.size()]
		yeni[t] = int(yeni.get(t, 0)) + 1
		butce -= AGIRLIK[t]
	return yeni if not yeni.is_empty() else eski
