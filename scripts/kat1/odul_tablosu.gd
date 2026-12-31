class_name OdulTablosu
extends RefCounted
## Kat 1 seçim / ödül ekranlarının içeriği ve etkileri. Ak–Kara Terazisi burada kayar.
##
## Her seçenek: {kimlik, metin, aciklama, terazi, aktif, fiyat}
##   terazi: seçilince teraziye eklenecek değer (+ Ak, − Kara; Biçin Yılı'nda Kara ×1.5).
##   Yalnızca burada durur: metin ve açıklamalar seçimin Ak mı Kara mı olduğunu SÖYLEMEZ.
##   Teraziyi tasarıma göre yalnızca sunaklar (±15), lanetli eşyalar (−10) ve tarafsız
##   varlıklara saldırmak (−5) kaydırır.
## Yeni ödül eklemek için secenekler()'e satır, uygula()'ya bir "match" kolu ekle.

const KAFATASI_KADEH := "Kafatası Kadeh"
const KIYRA_BEZI := "Kıyra Bezi"
const KURT_DISI := "Kurt Dişi"
const NAZAR_BONCUGU := "Nazar Boncuğu"
const BAKIR_CINGIRAK := "Bakır Çıngırak"
## Haritada bütün katı gösterir.
const KUREK_KEMIGI := "Kürek Kemiği"
const BALIK_GOZU := "Balık Gözü"
const EJDER_PULU := "Ejder Pulu"
const ALTIN_KESE := "Altın Kese"
const BEREKET_BONCUGU := "Bereket Boncuğu"
## Haritada komşu odaların tipini gösterir (Yıldız Han kolu, kalıcı yetenek).
const YILDIZ_BILGISI := "Yıldız Bilgisi"

const TERAZI_SUNAK := 15
const TERAZI_LANET := -10


static func baslik(tip: int) -> String:
	match tip:
		OdaYoneticisi.Tip.SAVAS:
			return "Ganimet"
		OdaYoneticisi.Tip.SUNAK:
			return "Sunak"
		OdaYoneticisi.Tip.OCAK:
			return "Ocak"
		OdaYoneticisi.Tip.KIYRA:
			return "Kıyra Ağacı"
		OdaYoneticisi.Tip.ELIT:
			return "Ulu Eşya"
		OdaYoneticisi.Tip.BOSS:
			return "Kıyand Yenildi"
		OdaYoneticisi.Tip.KERVAN:
			return "Çin Prensesi'nin Teklifi"
		OdaYoneticisi.Tip.LUU:
			return "Luu Tüccarı"
	return ""


static func aciklama(tip: int, veri: Node) -> String:
	match tip:
		OdaYoneticisi.Tip.SAVAS:
			return "Düşmanların ardında bir şeyler kalmış. Birini al."
		OdaYoneticisi.Tip.SUNAK:
			return "Taşın üstünde üç ateş yanıyor, üç ses adını biliyor. Yalnızca birine eğilebilirsin."
		OdaYoneticisi.Tip.OCAK:
			return "Od Ana'nın ateşi: canını yenile ya da Od İyesi Kargını güçlendirsin."
		OdaYoneticisi.Tip.KIYRA:
			return "Kutsal kayına bez bağla ve bir dilek tut."
		OdaYoneticisi.Tip.ELIT:
			return "Albıs düştü. Geride kalanlardan birini al."
		OdaYoneticisi.Tip.KERVAN:
			return "\"Ülkelerimiz arasında dostluk olsun. Benimle evlen.\"\nYaşlı bir ses fısıldıyor: Tatlı söze, yumuşak ipeğe kanma..."
		OdaYoneticisi.Tip.LUU:
			return "Pullu kaftanlı bir tüccar gülümsüyor: \"Bu yıl bereket yılı.\"\nAkçan: %d" % (int(veri.akca) if veri != null else 0)
		OdaYoneticisi.Tip.BOSS:
			var geyik := ""
			if veri != null and veri.has_meta("kat1_geyik_kurtuldu") and veri.get_meta("kat1_geyik_kurtuldu"):
				geyik = "\nAk Geyik kurtuldu ve sana doğru eğildi: canın doldu, +5 Kut."
			return "Gökten bir sungur iniyor. +1 Yıldız Tozu, yetenek: Oğuz'un Avı" + geyik + "\nCanavarın ininde kalanlardan birini al."
	return ""


static func secenekler(tip: int, veri: Node) -> Array[Dictionary]:
	var s: Array[Dictionary] = []
	var kadeh := _var_mi(veri, KAFATASI_KADEH)
	if veri != null and veri.harita_karisik and tip in [OdaYoneticisi.Tip.SUNAK, OdaYoneticisi.Tip.ELIT, OdaYoneticisi.Tip.BOSS, OdaYoneticisi.Tip.SAVAS]:
		s = _karisik(tip, veri)
		return s
	match tip:
		OdaYoneticisi.Tip.SUNAK:
			s.append({"kimlik": "umay", "metin": "Umay'ın beşiği", "aciklama": "Azami can +5, can dolar", "terazi": TERAZI_SUNAK})
			s.append({"kimlik": "kizagan", "metin": "Kızagan'ın kalkanı", "aciklama": "Kargı hasarı +1", "terazi": TERAZI_SUNAK})
			s.append({"kimlik": "kara_pakt", "metin": "Karaş Han'ın eli", "aciklama": "Kargı hasarı ×1.5, azami can −5", "terazi": -TERAZI_SUNAK})
		OdaYoneticisi.Tip.OCAK:
			s.append({"kimlik": "ocak_can", "metin": "Ateşin başında dinlen",
				"aciklama": "Kafatası Kadeh: ocak seni iyileştirmez" if kadeh else "Azami canının %40'ı yenilenir",
				"aktif": not kadeh})
			s.append({"kimlik": "od_iyesi", "metin": "Od İyesi'ne Kargını uzat", "aciklama": "Kargı hasarı +1"})
		OdaYoneticisi.Tip.KIYRA:
			s.append({"kimlik": "dilek_saglik", "metin": "Sağlık dileği", "aciklama": "Azami can +3"})
			s.append({"kimlik": "dilek_bolluk", "metin": "Bolluk dileği", "aciklama": "+10 Kut"})
			if not _var_mi(veri, NAZAR_BONCUGU):
				s.append({"kimlik": "nazar", "metin": "Korunma dileği", "aciklama": "Nazar Boncuğu: her odada ilk darbeyi karşılar, 5 darbede kırılır"})
			if _var_mi(veri, KIYRA_BEZI):
				s.append({"kimlik": "dilek_yol", "metin": "Yol dileği (Kıyra Bezi)", "aciklama": "Kargı hasarı +1"})
			if veri != null and veri.has_method("yetenek_var_mi") and not veri.yetenek_var_mi(YILDIZ_BILGISI) and not GokHaritasi.var_mi(veri, "yildiz_bilgisi"):
				s.append({"kimlik": "dilek_yildiz", "metin": "Yıldız dileği", "aciklama": "Yıldız Bilgisi: haritada komşu odalar görünür"})
		OdaYoneticisi.Tip.ELIT:
			s.append({"kimlik": "kurt_disi", "metin": KURT_DISI, "aciklama": "Kargı hasarı +%15"})
			s.append({"kimlik": "kiyra_bezi", "metin": KIYRA_BEZI, "aciklama": "Kıyra Ağacı'nda bir dilek daha"})
			s.append({"kimlik": "kafatasi", "metin": KAFATASI_KADEH, "aciklama": "Her öldürmede +1 can; ocaklar iyileştirmez", "terazi": TERAZI_LANET})
			s.append({"kimlik": "kurek_kemigi", "metin": KUREK_KEMIGI, "aciklama": "Haritada bütün kat görünür"})
		OdaYoneticisi.Tip.KERVAN:
			s.append({"kimlik": "evlen", "metin": "Evlen", "aciklama": "Çeyiz: azami can +6\nİpek Kaftan: zırh +2\nSaray Muhafızı yanında yürür"})
			s.append({"kimlik": "evlenme", "metin": "Nazikçe reddet", "aciklama": "Prenses gülümser ve küçük bir veda hediyesi bırakır"})
		OdaYoneticisi.Tip.LUU:
			for m in [
				["ejder_pulu", EJDER_PULU, "Zırh +2", 40],
				["balik_gozu", BALIK_GOZU, "Haritanın tamamı görünür", 30],
				["altin_kese", ALTIN_KESE, "Yolculuk sonunda her 10 Akça 1 Kut olur", 50],
				["bereket", BEREKET_BONCUGU, "Oda sonunda %15 ihtimalle ikinci ödül", 60]]:
				var alindi := _var_mi(veri, m[1])
				s.append({"kimlik": m[0], "metin": m[1], "fiyat": m[3],
					"aciklama": "%s  ·  %s" % [m[2], "alındı" if alindi else "%d Akça" % m[3]],
					"aktif": not alindi and veri != null and veri.akca >= m[3]})
			s.append({"kimlik": "ayril", "metin": "Vedalaş", "aciklama": ""})
		OdaYoneticisi.Tip.BOSS:
			s.append({"kimlik": "cingirak", "metin": BAKIR_CINGIRAK, "aciklama": "Zırh +1"})
			if not _var_mi(veri, KURT_DISI):
				s.append({"kimlik": "kurt_disi", "metin": KURT_DISI, "aciklama": "Kargı hasarı +%15"})
			if not _var_mi(veri, NAZAR_BONCUGU):
				s.append({"kimlik": "nazar", "metin": NAZAR_BONCUGU, "aciklama": "Her odada ilk darbeyi karşılar, 5 darbede kırılır"})
	for o in s:
		o["terazi"] = int(o.get("terazi", 0))
		o["aktif"] = bool(o.get("aktif", true))
	return s


## Havuzdan gelen seçenekler: sunakta iki Ak, bir Kara lütuf karışık sırada; ganimette dövüşü
## değiştiren eşyalar (SavasEtkileri) ve bir sayı eşyası. Alınmış eşya yeniden çıkmaz.
static func _karisik(tip: int, veri: Node) -> Array[Dictionary]:
	var s: Array[Dictionary] = []
	if tip == OdaYoneticisi.Tip.SUNAK:
		var ak: Array = [
			{"kimlik": "umay", "metin": "Umay'ın beşiği", "aciklama": "Azami can +5, can dolar"},
			{"kimlik": "kizagan", "metin": "Kızagan'ın kalkanı", "aciklama": "Kargı hasarı +1"},
			{"kimlik": "ulgen", "metin": "Ülgen'in nefesi", "aciklama": "Zırh +1"},
			{"kimlik": "ayisit", "metin": "Ayısıt'ın sütü", "aciklama": "Azami can +8"}]
		var kara: Array = [
			{"kimlik": "kara_pakt", "metin": "Karaş Han'ın eli", "aciklama": "Kargı hasarı ×1.5, azami can −5"},
			{"kimlik": "erlik_tilsimi", "metin": "Erlik'in tılsımı", "aciklama": "Kargı hasarı +2, azami can −6"}]
		ak.shuffle()
		kara.shuffle()
		for o in [ak[0], ak[1], kara[0]]:
			o["terazi"] = TERAZI_SUNAK if o != kara[0] else -TERAZI_SUNAK
			s.append(o)
		s.shuffle()
	else:
		s = dovus_esyalari(veri, 1 if tip == OdaYoneticisi.Tip.SAVAS else 2)
		var havuz: Array = []
		if tip == OdaYoneticisi.Tip.SAVAS:
			for ad in ["Baykuş Pençesi", "Ardıç Dalı", "Koç Boynuzu", "Kurt Çenesi", "Süt Kâsesi"]:
				havuz.append({"kimlik": "ust", "metin": ad, "aciklama": UstOduller.ESYALAR[ad]["soz"]})
			s.append({"kimlik": "ganimet_can", "metin": "Şifalı ot", "aciklama": "Azami canının %35'i yenilenir"})
		else:
			havuz = [
				{"kimlik": "kurt_disi", "metin": KURT_DISI, "aciklama": "Kargı hasarı +%15"},
				{"kimlik": "cingirak", "metin": BAKIR_CINGIRAK, "aciklama": "Zırh +1"},
				{"kimlik": "nazar", "metin": NAZAR_BONCUGU, "aciklama": "Her odada ilk darbeyi karşılar, 5 darbede kırılır"}]
			if tip == OdaYoneticisi.Tip.ELIT:
				havuz.append({"kimlik": "kafatasi", "metin": KAFATASI_KADEH, "aciklama": "Her öldürmede +1 can; ocaklar iyileştirmez", "terazi": TERAZI_LANET})
				havuz.append({"kimlik": "kurek_kemigi", "metin": KUREK_KEMIGI, "aciklama": "Haritada bütün kat görünür"})
				havuz.append({"kimlik": "kiyra_bezi", "metin": KIYRA_BEZI, "aciklama": "Kıyra Ağacı'nda bir dilek daha"})
		havuz = havuz.filter(func(o: Dictionary) -> bool: return not _var_mi(veri, o["metin"]))
		havuz.shuffle()
		s.append_array(havuz.slice(0, 1) if not havuz.is_empty() else [{"kimlik": "dilek_bolluk", "metin": "Kut ışığı", "aciklama": "+10 Kut"}])
	for o in s:
		o["terazi"] = int(o.get("terazi", 0))
		o["aktif"] = true
	return s


## Kamda olmayan dövüş eşyalarından rastgele adet tane.
static func dovus_esyalari(veri: Node, adet: int) -> Array[Dictionary]:
	var adlar: Array = SavasEtkileri.LISTE.keys().filter(func(ad: String) -> bool: return not _var_mi(veri, ad))
	adlar.shuffle()
	var s: Array[Dictionary] = []
	for ad in adlar.slice(0, adet):
		s.append({"kimlik": "dovus", "metin": ad, "aciklama": SavasEtkileri.LISTE[ad], "aktif": true, "terazi": 0})
	return s


static func _var_mi(veri: Node, ad: String) -> bool:
	return veri != null and veri.has_method("esya_var_mi") and bool(veri.esya_var_mi(ad))


## Seçimi uygular; ekranda gösterilecek kısa mesajı döndürür (terazi kayması söylenmez).
static func uygula(secenek: Dictionary, veri: Node) -> String:
	if veri == null:
		return ""
	var terazi := int(secenek.get("terazi", 0))
	if terazi != 0 and veri.has_method("terazi_kaydir"):
		veri.terazi_kaydir(terazi)
	var fiyat := int(secenek.get("fiyat", 0))
	if fiyat > 0:
		if veri.akca < fiyat:
			return "Akçan yetmiyor."
		veri.akca_ekle(-fiyat)
	match str(secenek.get("kimlik", "")):
		"dovus":
			veri.esya_ekle(str(secenek["metin"]))
		"ust":
			return UstOduller.uygula(secenek, veri)
		"ganimet_can":
			veri.heal_kam(ceili(veri.azami_can * 0.35), &"ocak")
		"ulgen":
			veri.zirh += 1
			veri.esya_ekle("Ülgen'in Nefesi")
		"ayisit":
			veri.azami_can_degistir(8)
			veri.esya_ekle("Ayısıt'ın Sütü")
		"erlik_tilsimi":
			veri.hasar_bonusu += 2
			veri.azami_can_degistir(-6)
			veri.esya_ekle("Erlik'in Tılsımı")
		"umay":
			veri.azami_can_degistir(5)
			veri.can_doldur(&"umay")
			veri.esya_ekle("Umay'ın Lütfu")
		"kizagan":
			veri.hasar_bonusu += 1
			veri.esya_ekle("Kızagan'ın Lütfu")
		"kara_pakt":
			veri.hasar_carpani *= 1.5
			veri.azami_can_degistir(-5)
			veri.esya_ekle("Karaş Han'ın Eli")
		"ocak_can":
			veri.heal_kam(ceili(veri.azami_can * 0.4), &"ocak")
		"od_iyesi":
			veri.hasar_bonusu += 1
			veri.esya_ekle("Od İyesi'nin Alevi")
		"dilek_saglik":
			veri.azami_can_degistir(3)
			veri.esya_ekle("Sağlık Dileği")
		"dilek_bolluk":
			veri.kut_ekle(10)
		"dilek_yol":
			veri.hasar_bonusu += 1
			veri.esya_ekle("Yol Dileği")
		"nazar":
			veri.nazar_kalan = 5
			veri.nazar_hazir = true
			veri.esya_ekle(NAZAR_BONCUGU)
		"cingirak":
			veri.zirh += 1
			veri.esya_ekle(BAKIR_CINGIRAK)
		"kurt_disi":
			veri.hasar_carpani *= 1.15
			veri.esya_ekle(KURT_DISI)
		"kiyra_bezi":
			veri.esya_ekle(KIYRA_BEZI)
		"kafatasi":
			veri.esya_ekle(KAFATASI_KADEH)
		"kurek_kemigi":
			veri.esya_ekle(KUREK_KEMIGI)
		"dilek_yildiz":
			veri.yetenek_ekle(YILDIZ_BILGISI)
		"ejder_pulu":
			veri.zirh += 2
			veri.esya_ekle(EJDER_PULU)
		"balik_gozu":
			veri.esya_ekle(BALIK_GOZU)
		"altin_kese":
			veri.esya_ekle(ALTIN_KESE)
		"bereket":
			veri.esya_ekle(BEREKET_BONCUGU)
		"evlen":
			veri.evlen()
			return "Düğün kuruldu! Saray sana ipekler gönderdi."
		"evlenme":
			veri.ipek_mendil = true
			return "İpek mendil: alacağın ilk darbe yarıya iner."
		"ayril":
			return "\"Yolun açık olsun, genç kam.\""
	var alt := str(secenek.get("aciklama", "")) if fiyat == 0 else "senin oldu"
	return "%s: %s" % [secenek.get("metin", ""), alt]


## Boss sonrası kat sonu ödülleri (panel açılmadan uygulanır).
static func kat_sonu_uygula(veri: Node, geyik_kurtuldu: bool) -> void:
	if veri == null:
		return
	veri.set_meta("kat1_geyik_kurtuldu", geyik_kurtuldu)
	if "yildiz_tozu" in veri:
		veri.yildiz_tozu += 1
	if veri.has_method("yetenek_ekle"):
		veri.yetenek_ekle("Oğuz'un Avı")
	if geyik_kurtuldu:
		veri.can_doldur(&"ak_geyik")
		veri.kut_ekle(5)
