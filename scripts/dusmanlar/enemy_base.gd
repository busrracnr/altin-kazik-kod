class_name EnemyBase
extends Dusman
## Kat 1 ve sonrası düşmanların ortak tabanı (SCRUM-25 Dusman'ın üstüne).
##
## Dusman'dan gelenler: can, hasar_al, geri itilme, dokunulmazlık, ölüm, Kut düşürme.
## Burada eklenenler:
##   - Görsel: hareket_kareleri (SpriteFrames .tres) varsa DusmanAnimatoru (idle/walk/attack/
##     hurt/special/death + 4 yön, tek yerden); yoksa tek PNG → Sprite2D (GorselSarmalayici)
##   - Sersemletme (sersemlet), zayıflık tablosu (zayifliklar: Malzeme → çarpan)
##   - Ak–Kara tetikleyicisi (terazi_olumde), elit ödülü sinyali
##   - Yıl kuralları: Bars Yılı'nda %30 daha sık saldırı ve geri çekilmeme
##   - Dost modu (dost_ol): It Yılı'nda Kara Tilki gibi, kamın yanında savaşır
## Türeyen düşman kendi yapay zekâsını _ai(delta) içinde yazar.

signal elit_odulu(dusman: EnemyBase)
signal dost_oldu(dusman: EnemyBase)

@export var gorunen_ad := "Düşman"
@export var doku: Texture2D
## Hareket animasyonları (scripts/araclar/kat1_kareleri_uret.gd üretir). Atanırsa doku yerine kullanılır.
@export var hareket_kareleri: SpriteFrames
@export var gorsel_yukseklik := 28.0
## Görseli, çarpışma dairesini ve temas menzilini birlikte büyütür. Ayaklar düğümün
## orijininde kaldığı için hizalama ve y-sıralama değişmez.
@export var visual_scale_multiplier: float = 1.65
## Büyütülen kare sayfaları bu katlara yuvarlanır (nearest pikseller eşit kalsın). 0: kapalı.
@export var piksel_adimi := 0.25
## 1: tek PNG (Sprite2D). >1: yatay sprite sheet (AnimatedSprite2D).
@export var kare_sayisi := 1
## Malzeme → hasar çarpanı. Örn. {Malzeme.DEMIR: 2.0}. Boşsa Dusman.etkili_malzeme (+%50) kullanılır.
@export var zayifliklar: Dictionary = {}
@export var elit := false
## Öldürülünce teraziye etkisi (+ Ak, − Kara). Kötü ruhları öldürmek hafif Ak'tır.
@export var terazi_olumde := 0
@export var hiz := 50.0
@export var temas_mesafesi := 16.0
@export var saldiri_bekleme := 0.9
@export var carpisma_yaricapi := 7.0
## Değince vurmadan önce hazırlandığı süre (sn). 0: anında vurur. Kat 1'de oda yöneticisi verir:
## yerde kırmızı alan dolar, kam çekilir ya da atılırsa hamle boşa gider. Hafif vuruş hamleyi
## bozmaz, komboyu bitiren ağır vuruş bozar.
@export var saldiri_hazirligi := 0.0
## Koşarken ayağından çıkan toz (0: yok). Atılma ve hücumda kendiliğinden yoğunlaşır.
@export var kosu_tozu := 0.0
## Yürürken önündeki duvar, sütun ve ağaçların çevresinden dolanır (alan verilmişse).
@export var engel_dolas := true
## Ölünce görselin sönüp silinme süresi (sn).
@export var olum_suresi := 0.25
## Ölünce solmaya başlamadan önce yerde yattığı süre (0: hemen solar).
@export var olum_beklemesi := 0.0

## Kama verilen hasar = taban × seviye çarpanı (hasar_hesapla). Sonuç kesirlidir; Kam kesirleri
## biriktirir, tam sayıya ulaşınca canı düşer (KamOyuncu.kesirli_hasar_al).
@export_group("Hasar dengesi")
## Temas hasarının tabanı (çarpan 1.0 iken). 0: temas hasarı yok. Ağır saldırıların tabanı
## ilgili düşmanın kendi dosyasındadır (agir_darbe_hasari, hucum_hasari, ...).
@export var base_damage := 1.0
## Seviye → çarpan: ilk eleman 1. seviye. Ara seviyeler (dalga payı) doğrusal geçer.
@export var damage_multiplier_by_level: Array[float] = [0.45, 0.49, 0.54, 0.6, 0.66, 0.72, 0.79, 0.86, 0.93, 1.0]
## Tablo bittikten sonra (üst katlar) her seviyede çarpana eklenen pay.
@export var level_damage_scale := 0.06
@export var max_damage_multiplier := 2.0
## Seviye ne olursa olsun bir vuruşun en az hasarı.
@export var min_damage := 0.4
## Dost iken (It Yılı) düşmanlara verdiği hasar; seviyeden etkilenmez.
@export var dost_hasari := 2
## Dost iken iki vuruşu arasındaki süre (sn): yardımcıdır, savaşı kamın yerine kazanmaz.
@export var dost_saldiri_bekleme := 1.6
@export_group("")
## Oda yöneticisi verir: önceki katların odaları + oda sırası (1'den) + dalga payı.
var seviye := 1.0
## Gök olayı ve kat boyu öfke (Ay Tutulması, yakalanan kısrak).
var olay_hasar_carpani := 1.0

## Oda yöneticisi verir: yürünebilir alan. null ise (test sahneleri) dolanma kapalıdır.
var alan: ArenaAlani
## Yürürken varmak istediği yer (merdivenli haritada yol buna göre bulunur). null: en yakın kam.
var yol_hedefi: Node2D
## Kurt / köpek soyu: Dolunay'da hızlanır.
var kurt_soyu := false
## Zeminin hız çarpanı (dere içinde < 1). Dere ayarlar.
var zemin_carpani := 1.0

var gorsel: Node2D
## hareket_kareleri atanmışsa gorsel'in kendisi (yoksa null).
var animator: DusmanAnimatoru
var sersem_kalan := 0.0
var dost := false
var _saldiri_kalan := 0.0
var _yuz_sag := true
var _sersem_animasyonu := false
var _dolasma_tarafi := 1
var _kama_yuruyor := false
## Önceden belli olan hamle: kalan hazırlık (< 0: yok), ardından açık kaldığı süre.
const HAMLE_HASARI := 1.7
const HAMLE_PAYI := 12.0
const HAMLE_SONRASI := 0.35
var _hamle_kalan := -1.0
var _hamle_sonra := 0.0
var _hamle_yonu := Vector2.RIGHT
var _hamle_taban := 0.0
var _hamle_menzili := 0.0
var _hamle_isareti: HamleIsareti


func _ready() -> void:
	super._ready()
	if _yil_mi(_veri_sabiti("YIL_BARS", -99)):
		saldiri_bekleme *= 0.77  # Bars Yılı: +%30 daha sık saldırı
	_boyutu_uygula()
	_carpisma_sekli_garantile()
	_gorseli_kur()
	CanBari.ekle(self, -gorunen_boy(), clampi(roundi(gorunen_boy() * 0.45), 20, 40))
	hasar_aldi.connect(_on_hasar_aldi_animasyon)
	if kosu_tozu > 0.0:
		KosuTozu.ekle(self, Vector2.ZERO, kosu_tozu, hiz * 1.8)


## Çarpışma ve menzil görselle aynı oranda büyür. Temas menzili, iki gövde birbirine
## dayandığında hâlâ vurabilecek kadar olmalı (kamın yarıçapı 8 + 3 pay).
func _boyutu_uygula() -> void:
	var eski := carpisma_yaricapi
	carpisma_yaricapi *= visual_scale_multiplier
	temas_mesafesi = maxf(temas_mesafesi + carpisma_yaricapi - eski, carpisma_yaricapi + 11.0)


## Büyüyen gövdenin yarıçapa eklediği pay: kamın vuruşu da bu kadar uzaktan değer.
func vurulma_payi() -> float:
	return carpisma_yaricapi * (1.0 - 1.0 / maxf(visual_scale_multiplier, 0.01))


## Ekranda ayaktan tepeye görünen boy (büyütme dahil).
func gorunen_boy() -> float:
	var boy := gorsel_yukseklik * visual_scale_multiplier
	if hareket_kareleri == null or piksel_adimi <= 0.0 or is_equal_approx(visual_scale_multiplier, 1.0):
		return boy
	var kaynak := float(hareket_kareleri.get_meta("boy_piksel", 0.0))
	if kaynak <= 0.0 or boy < kaynak:
		return boy  # küçültülen sayfa (Körmös) yuvarlanmaz
	return snappedf(boy / kaynak, piksel_adimi) * kaynak


func _gorseli_kur() -> void:
	var eski_yon := "asagi"
	if animator != null:
		eski_yon = animator.yon
	if gorsel != null:
		gorsel.queue_free()
		gorsel = null
	animator = null
	if hareket_kareleri != null:
		animator = DusmanAnimatoru.new()
		animator.name = "Gorsel"
		animator.referans_hiz = maxf(hiz * 0.8, 20.0)
		animator.yon = eski_yon
		animator.kur(hareket_kareleri, gorunen_boy())
		gorsel = animator
	elif doku != null:
		gorsel = GorselSarmalayici.olustur(doku, gorunen_boy(), kare_sayisi)
	if gorsel != null:
		add_child(gorsel)
		move_child(gorsel, 0)


## Formu değişen düşmanlar (Sarı / Kara Albıs) görseli böyle yeniler (tek PNG).
func gorseli_degistir(yeni_doku: Texture2D, yukseklik: float, renk := Color.WHITE) -> void:
	doku = yeni_doku
	hareket_kareleri = null
	gorsel_yukseklik = yukseklik
	_gorseli_kur()
	if gorsel != null:
		gorsel.modulate = renk


## Form değişimi (hareket animasyonlu): yeni SpriteFrames, boy ve renk. Yön korunur.
func formu_degistir(kareler: SpriteFrames, yukseklik: float, renk := Color.WHITE) -> void:
	var alfa := gorsel.modulate.a if gorsel != null else 1.0
	hareket_kareleri = kareler
	gorsel_yukseklik = yukseklik
	_gorseli_kur()
	if gorsel != null:
		gorsel.modulate = Color(renk.r, renk.g, renk.b, alfa)
	animasyon_oyna("special", 0.25)


# ---------------------------------------------------------------- animasyon (DusmanAnimatoru)

## Tek seferlik animasyon: "attack", "hurt", "special" ...  (animatör yoksa sessizce geçer)
func animasyon_oyna(durum: String, sure := -1.0, hiz_carpani := 1.0) -> void:
	if animator != null:
		animator.oyna(durum, sure, hiz_carpani)


## Süresiz tut (büyü hazırlığı, saplanma, yere çökme...). animasyon_birak() ile biter.
func animasyon_tut(durum: String, hiz_carpani := 1.0) -> void:
	if animator != null:
		animator.tut(durum, hiz_carpani)


func animasyon_birak() -> void:
	if animator != null:
		animator.birak()


## Dururken görselin bakacağı yön. Varsayılan: hedef kam (dostken en yakın düşman).
## Türeyen düşman ezebilir (ör. Kıyand geyiği yerken geyiğe bakar).
func _animasyon_bakisi() -> Vector2:
	var hedef: Node2D = _en_yakin_dusman(220.0) if dost else hedef_oyuncu()
	if hedef == null or not is_instance_valid(hedef):
		return Vector2.ZERO
	return hedef.global_position - global_position


func _animasyonu_guncelle(delta: float) -> void:
	if animator != null:
		animator.guncelle(velocity, delta, _animasyon_bakisi())


func _on_hasar_aldi_animasyon(_miktar: int, _kalan: int) -> void:
	if not olu and not hamlede_mi():
		animasyon_oyna("hurt", 0.18)


func _carpisma_sekli_garantile() -> void:
	for c in get_children():
		if c is CollisionShape2D:
			return
	var sekil := CollisionShape2D.new()
	sekil.name = "CollisionShape2D"
	var daire := CircleShape2D.new()
	daire.radius = carpisma_yaricapi
	sekil.shape = daire
	add_child(sekil)


# ---------------------------------------------------------------- hasar / zayıflık

func silah_carpani(malzeme: Malzeme) -> float:
	if zayifliklar.has(malzeme):
		return float(zayifliklar[malzeme])
	return super.silah_carpani(malzeme)


func sersemlet(sure: float) -> void:
	if olu:
		return
	sersem_kalan = maxf(sersem_kalan, sure)


func sersem_mi() -> bool:
	return sersem_kalan > 0.0


func _oldugunde() -> void:
	if terazi_olumde != 0:
		var v := _veri()
		if v != null and v.has_method("terazi_kaydir"):
			v.terazi_kaydir(terazi_olumde)
	if elit:
		elit_odulu.emit(self)
	hamleyi_boz()
	if animator != null:
		animator.oyna("death")
	# Kısa sönme animasyonu, sonra sil.
	var tw := create_tween()
	if olum_beklemesi > 0.0:
		tw.tween_interval(olum_beklemesi)
	tw.tween_property(self, "modulate:a", 0.0, olum_suresi)
	tw.tween_callback(queue_free)


# ---------------------------------------------------------------- davranış döngüsü

func _davran(delta: float) -> void:
	_saldiri_kalan = maxf(_saldiri_kalan - delta, 0.0)
	if sersem_kalan > 0.0:
		hamleyi_boz()
		sersem_kalan -= delta
		velocity = Vector2.ZERO
		if not _sersem_animasyonu:
			_sersem_animasyonu = true
			animasyon_tut("hurt")
		_animasyonu_guncelle(delta)
		return
	if _sersem_animasyonu:
		_sersem_animasyonu = false
		animasyon_birak()
	if _hamleyi_isle(delta):
		velocity = Vector2.ZERO
		_animasyonu_guncelle(delta)
		return
	if dost:
		_dost_davran(delta)
	else:
		_ai(delta)
	_hizi_denetle()
	_yonu_guncelle()
	_animasyonu_guncelle(delta)


## Son denetim: bozuk hız sıfırlanır, yürüyüş engellerin çevresinden dolanır, dere yavaşlatır.
## Hücum ve atılma gibi hızın çok üstündeki hareketler düz kalır.
func _hizi_denetle() -> void:
	if not velocity.is_finite():
		velocity = Vector2.ZERO
	var h := velocity.length()
	if alan != null and engel_dolas and h > 4.0 and h <= hiz * 2.4:
		var hedef := yol_hedefi if is_instance_valid(yol_hedefi) else hedef_oyuncu()
		var yon := velocity / h if hedef == null else alan.yol_yonu(global_position, velocity / h, hedef.global_position)
		var sonuc := alan.yonlendir(global_position, yon, maxf(carpisma_yaricapi - 2.0, 2.0), _dolasma_tarafi)
		velocity = sonuc[0] * h
		_dolasma_tarafi = sonuc[1]
	velocity *= zemin_carpani


## Türeyen düşmanın yapay zekâsı. Varsayılan: en yakın kamı kovala, değince vur.
func _ai(_delta: float) -> void:
	var hedef := hedef_oyuncu()
	if hedef == null:
		velocity = Vector2.ZERO
		return
	if global_position.distance_to(hedef.global_position) > temas_mesafesi:
		velocity = global_position.direction_to(hedef.global_position) * hiz
	else:
		velocity = Vector2.ZERO
	temas_saldirisi(hedef, base_damage)


## Dost iken: en yakın düşmana saldır, yoksa kamın yanında dur.
func _dost_davran(_delta: float) -> void:
	var dusman := _en_yakin_dusman(220.0)
	if dusman != null:
		var d := global_position.distance_to(dusman.global_position)
		velocity = global_position.direction_to(dusman.global_position) * hiz if d > temas_mesafesi else Vector2.ZERO
		if d <= temas_mesafesi + 4.0 and _saldiri_kalan <= 0.0:
			_saldiri_kalan = dost_saldiri_bekleme
			_saldiri_animasyonu(dusman)
			dusman.hasar_al(dost_hasari, global_position)
		return
	var kam := hedef_oyuncu()
	# Ayrı başlama / durma eşiği: kam yavaş yürürken dur-kalk yapmasın.
	if kam != null:
		_kama_yuruyor = global_position.distance_to(kam.global_position) > (30.0 if _kama_yuruyor else 46.0)
	velocity = global_position.direction_to(kam.global_position) * hiz if kam != null and _kama_yuruyor else Vector2.ZERO


## Run sonuna kadar kamın yanında savaşır (It Yılı kuralı).
func dost_ol() -> void:
	if dost or olu:
		return
	dost = true
	remove_from_group("dusmanlar")
	add_to_group("dostlar")
	remove_from_group("oda_icerigi")  # oda değişince silinmesin, kamla gelsin
	can = azami_can
	sersem_kalan = 0.0
	for o in get_tree().get_nodes_in_group("oyuncu"):
		if o is PhysicsBody2D:
			add_collision_exception_with(o)  # dost, dar yerde kamın yolunu kapatmasın
	if gorsel != null:
		gorsel.modulate = Color(0.75, 1.0, 0.8)
	var v := _veri()
	if v != null and "dostlar" in v:
		v.dostlar.append(gorunen_ad)
	dost_oldu.emit(self)


# ---------------------------------------------------------------- yardımcılar

## En yakın yaşayan kam (sınırsız menzil). Yoksa null.
func hedef_oyuncu() -> Node2D:
	var en_yakin: Node2D = null
	var en_kisa := INF
	for o in get_tree().get_nodes_in_group("oyuncu"):
		if o is Node2D and not ("olu" in o and o.olu):
			var d := global_position.distance_to(o.global_position)
			if d < en_kisa:
				en_kisa = d
				en_yakin = o
	return en_yakin


func _en_yakin_dusman(menzil: float) -> Dusman:
	var en_yakin: Dusman = null
	var en_kisa := menzil
	for d in get_tree().get_nodes_in_group("dusmanlar"):
		if d is Dusman and d != self and not d.olu:
			var m := global_position.distance_to(d.global_position)
			if m < en_kisa:
				en_kisa = m
				en_yakin = d
	return en_yakin


## Hazırlanan hamle ya da ardındaki açıklık sürüyorsa true: düşman yerinde kalır.
func _hamleyi_isle(delta: float) -> bool:
	if _hamle_kalan < 0.0:
		_hamle_sonra = maxf(_hamle_sonra - delta, 0.0)
		return _hamle_sonra > 0.0
	if dost:
		hamleyi_boz()
		return false
	_hamle_kalan -= delta
	_hamle_isareti.ayarla(_hamle_yonu, _hamle_menzili + HAMLE_PAYI, 1.0 - _hamle_kalan / maxf(saldiri_hazirligi, 0.01))
	if _hamle_kalan <= 0.0:
		var kam := hedef_oyuncu()
		hamleyi_boz()
		_hamle_sonra = HAMLE_SONRASI
		_geri_itilme = _hamle_yonu * 110.0
		if kam != null:
			var f := kam.global_position - global_position
			if f.length() <= _hamle_menzili + HAMLE_PAYI and (f.length() < carpisma_yaricapi + 6.0 or absf(_hamle_yonu.angle_to(f)) <= HamleIsareti.ACI):
				hasar_ver(kam, _hamle_taban * HAMLE_HASARI)
	return true


func hamlede_mi() -> bool:
	return _hamle_kalan >= 0.0


func hamleyi_boz() -> void:
	_hamle_kalan = -1.0
	if _hamle_isareti != null:
		_hamle_isareti.queue_free()
		_hamle_isareti = null


func _hamleye_basla(hedef: Node2D, taban: float, menzil: float) -> void:
	_hamle_kalan = saldiri_hazirligi
	_saldiri_kalan = saldiri_bekleme + saldiri_hazirligi
	_hamle_taban = taban
	_hamle_menzili = menzil
	_hamle_yonu = global_position.direction_to(hedef.global_position)
	if animator != null:
		animator.yone_bak(_hamle_yonu)
		animator.oyna("attack", saldiri_hazirligi + 0.15)
	hirla()
	_hamle_isareti = HamleIsareti.new()
	_hamle_isareti.show_behind_parent = true
	_hamle_isareti.tepe = gorunen_boy()
	add_child(_hamle_isareti)
	_hamle_isareti.ayarla(_hamle_yonu, menzil + HAMLE_PAYI, 0.0)


## Kargı değdi: görsel ezilip toparlanır. Hazırlanan hamleyi yalnız ağır vuruş bozar (boss hariç);
## hafif vuruş onu yerinden pek oynatmaz.
func darbe_hissi(yon: Vector2, agir: bool) -> void:
	super.darbe_hissi(yon, agir)
	if hamlede_mi():
		if agir and azami_can < DEV_CANI:
			hamleyi_boz()
			_saldiri_kalan = saldiri_bekleme * 0.7
			_hamle_sonra = 0.3
			animasyon_oyna("hurt", 0.3)
		else:
			_geri_itilme *= 0.25
	if gorsel == null or olu:
		return
	if not gorsel.has_meta("darbe_olcegi"):
		gorsel.set_meta("darbe_olcegi", gorsel.scale)
	var o: Vector2 = gorsel.get_meta("darbe_olcegi")
	gorsel.scale = o * (Vector2(1.28, 0.76) if agir else Vector2(1.15, 0.87))
	var tw := gorsel.create_tween()
	tw.tween_property(gorsel, "scale", o, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## Menzildeyse ve bekleme bittiyse hedefe vurur ya da hamleye hazırlanır; başladıysa true.
## aninda: kendi hazırlığı olan atılma ve hücumlar beklemeden vurur.
func temas_saldirisi(hedef: Node2D, taban: float, menzil: float = -1.0, aninda := false) -> bool:
	if hedef == null or taban <= 0.0 or _saldiri_kalan > 0.0:
		return false
	var m := temas_mesafesi if menzil < 0.0 else menzil
	if global_position.distance_to(hedef.global_position) > m:
		return false
	if saldiri_hazirligi > 0.0 and not aninda and not dost:
		_hamleye_basla(hedef, taban, m)
		return true
	_saldiri_kalan = saldiri_bekleme
	_saldiri_animasyonu(hedef)
	hasar_ver(hedef, taban)
	return true


## Seviyeye göre hasar çarpanı.
func hasar_carpani() -> float:
	var son := damage_multiplier_by_level.size()
	if son == 0:
		return minf(1.0 + (seviye - 1.0) * level_damage_scale, max_damage_multiplier)
	var s := maxf(seviye, 1.0)
	if s >= son:
		return minf(damage_multiplier_by_level[son - 1] + (s - son) * level_damage_scale, max_damage_multiplier)
	var i := int(s) - 1
	return lerpf(damage_multiplier_by_level[i], damage_multiplier_by_level[i + 1], s - floorf(s))


## Taban hasarın bu seviyedeki değeri (kesirli).
func hasar_hesapla(taban: float) -> float:
	return maxf(taban * hasar_carpani() * olay_hasar_carpani, min_damage) if taban > 0.0 else 0.0


## Düşmanların kama verdiği bütün hasar buradan geçer.
func hasar_ver(hedef: Node2D, taban: float) -> void:
	var miktar := hasar_hesapla(taban)
	if miktar <= 0.0:
		return
	if hedef.has_method("kesirli_hasar_al"):
		hedef.kesirli_hasar_al(miktar, global_position)
	elif hedef.has_method("hasar_al"):
		hedef.hasar_al(maxi(roundi(miktar), 1), global_position)


## İri düşman kalın, ufak düşman ince hırlar.
func hirla() -> void:
	Ses.cal("hirlama", clampf(1.3 - azami_can / 500.0, 0.6, 1.3))


## Saldırı anı: hedefe dön, attack oynat.
func _saldiri_animasyonu(hedef: Node2D) -> void:
	if animator == null or hedef == null:
		return
	animator.yone_bak(hedef.global_position - global_position)
	animator.oyna("attack")
	hirla()


## _yuz_sag (bakis_yonu) güncellenir; tek PNG görselde flip_h burada verilir.
## Animatörlü görselde yön ve flip yalnızca DusmanAnimatoru'nda yönetilir.
func _yonu_guncelle() -> void:
	if absf(velocity.x) < 2.0:
		return
	_yuz_sag = velocity.x > 0.0
	if gorsel == null or animator != null:
		return
	if gorsel is Sprite2D:
		(gorsel as Sprite2D).flip_h = not _yuz_sag
	elif gorsel is AnimatedSprite2D:
		(gorsel as AnimatedSprite2D).flip_h = not _yuz_sag


## Düşmanın baktığı yön (görsel çevrilmesine göre).
func bakis_yonu() -> Vector2:
	return Vector2.RIGHT if _yuz_sag else Vector2.LEFT


func _veri() -> Node:
	return get_node_or_null("/root/OyunVerisi")


func _yil_mi(yil: int) -> bool:
	var v := _veri()
	return v != null and v.has_method("yil_mi") and v.yil_mi(yil)


func _veri_sabiti(ad: String, varsayilan: int) -> int:
	var v := _veri()
	if v == null:
		return varsayilan
	var s: Variant = v.get_script().get_script_constant_map().get(ad, varsayilan) if v.get_script() else varsayilan
	return int(s)


func bars_yili_mi() -> bool:
	return _yil_mi(_veri_sabiti("YIL_BARS", -99))


func it_yili_mi() -> bool:
	return _yil_mi(_veri_sabiti("YIL_IT", -99))
