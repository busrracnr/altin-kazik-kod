class_name SavasEtkileri
extends Node2D
## Dövüşü değiştiren eşyaların (LISTE) ve yakılmış yıldızların (GokHaritasi) kama kattıkları.
## KamOyuncu savaş sahnesinde bunu çocuğu olarak kurar ve vuruş, atılma, darbe anlarında çağırır.

## Ad → açıklama. Simgeleri EsyaBilgisi.LISTE'de.
const LISTE := {
	"Yıldırım Taşı": "Üçüncü vuruşun düşmanın üstüne yıldırım düşürür",
	"Köz Kesesi": "Atılınca arkanda düşmanları yakan ateş kalır",
	"Kasırga Püskülü": "Üçüncü vuruşun çevrendeki herkese değer",
	"Küzgü Ayna": "Darbe yiyince yakınındaki düşmanlar 3 hasar alıp savrulur",
	"Davul Tokmağı": "Atılırken içinden geçtiğin düşmanlar sersemler",
	"Buz Saçağı": "Donan ya da sersemleyen düşmana %50 fazla vurursun",
	"Od Yılanı": "Yanan düşman ölünce ateşi yanındakilere sıçrar",
	"Yel Nalı": "Art arda iki kez atılabilirsin",
	"Uzun Sap": "Kargın daha uzağa erişir",
	"Ongun Boynuzu": "Ölen düşmanın ruhu en yakın düşmana çarpar, 3 hasar",
	"Kızıl Kuşak": "Canın %40'ın altındayken %50 fazla vurursun",
	"Yankı Çanı": "Her 5. isabetin kendini bir kez tekrarlar",
}

const EK_ATILMA_BEKLEME := 2.2
const KALKAN_KURMA := 1.0
const KALKAN_BEKLEME := 12.0
const GOLGE_SURESI := 2.0
const BAYRAK_YARICAPI := 72.0
const RUH_MENZILI := 170.0

var kam: KamOyuncu
var kalkan := false
var bayrak: Node2D
var _isabet := 0
var _ek_atilma_kalan := 0.0
var _durma := 0.0
var _kalkan_bekleme := 0.0
var _golge_hazir := true
var _iz_kalan := 0.0
var _sersemleyen: Array[Node] = []
var _zaman := 0.0


func _ready() -> void:
	kam = get_parent() as KamOyuncu


func _veri() -> Node:
	return get_node_or_null("/root/OyunVerisi")


func esya(ad: String) -> bool:
	var v := _veri()
	return v != null and v.esya_var_mi(ad)


func yildiz(id: String) -> bool:
	return GokHaritasi.var_mi(_veri(), id)


func _process(delta: float) -> void:
	_zaman += delta
	_ek_atilma_kalan = maxf(_ek_atilma_kalan - delta, 0.0)
	_atilirken(delta)
	_kalkani_isle(delta)


# ---------------------------------------------------------------- vuruş

## Bu düşmana vuruşun çarpanı.
func carpan(d: Dusman) -> float:
	var c := 1.0
	if d.yaniyor_mu() and yildiz("sahin_pencesi"):
		c *= 1.25
	if d is EnemyBase and (d as EnemyBase).sersem_mi() and esya("Buz Saçağı"):
		c *= 1.5
	if esya("Kızıl Kuşak"):
		var v := _veri()
		if v.can * 100 < v.azami_can * 40:
			c *= 1.5
	if bayrak_yaninda_mi():
		c *= 1.3
	return c


func erim_payi() -> float:
	return 15.0 if esya("Uzun Sap") else 0.0


## Bitiriş vuruşu olağan şeridin dışına da taşar mı? f: kamdan hedefe.
func genis_deger_mi(f: Vector2, yon: Vector2, erim: float) -> bool:
	if esya("Kasırga Püskülü"):
		return f.length() <= erim
	return yildiz("uc_ok") and f.length() <= erim and absf(yon.angle_to(f)) <= 1.15


## Vuruş izinin fazladan çizileceği yönler (açı farkı).
func ek_izler() -> Array[float]:
	if esya("Kasırga Püskülü"):
		return [1.05, 2.1, PI, -2.1, -1.05]
	if yildiz("uc_ok"):
		return [0.8, -0.8]
	return []


## Kargı değdi ve can aldı.
func vurdu(d: Dusman) -> void:
	if yildiz("gunes_sicakligi") and randf() < 0.2:
		d.yak(3, yanma_hasari())


func yanma_hasari() -> int:
	return maxi(roundi(kam.vurus_hasari * 0.34), 1)


## Vuruş bitti: düşman isabetleri.
func vurus_bitti(hedefler: Array[Dusman], agir: bool) -> void:
	if hedefler.is_empty():
		return
	_isabet += 1
	var yer := hedefler[0].global_position
	if agir and esya("Yıldırım Taşı"):
		GokVurusu.cikar(self, yer, GokVurusu.Tur.YILDIRIM, _guc(1.2))
	if _isabet % 6 == 0 and yildiz("atesli_ok"):
		GokVurusu.cikar(self, yer, GokVurusu.Tur.YILDIZ, _guc(1.5))
	if _isabet % 5 == 0 and esya("Yankı Çanı"):
		_yankila(hedefler)


## Kargı hasarına göre etki hasarı: oyun ilerledikçe güçsüz kalmasın.
func _guc(carpan_: float) -> int:
	var v := _veri()
	var taban := float(kam.vurus_hasari)
	if v != null:
		taban = (taban + v.hasar_bonusu) * v.hasar_carpani
	return maxi(roundi(taban * carpan_), 1)


## Vuruşun değdikleri bir kez daha hasar alır; kam bu arada ilerlemiş olsa da yankı onları bulur.
func _yankila(hedefler: Array[Dusman]) -> void:
	var sayilar: Array[int] = []
	for d in hedefler:
		sayilar.append(d.get_instance_id())
	await get_tree().create_timer(0.2, false).timeout
	if not is_inside_tree() or kam.olu:
		return
	for no in sayilar:
		var d := instance_from_id(no) as Dusman
		if d != null and not d.olu:
			etki_hasari(d, kam.hasar_hesapla(d), kam.global_position)
			KargiIzi.cikar(kam.get_parent(), d.position + Vector2(-14, -12), Vector2.RIGHT, 28.0, true)
	Ses.cal("esya", 1.6)


## Etkiden (yıldırım, yıldız, ruh, ayna) gelen hasar.
func etki_hasari(d: Dusman, hasar: int, kaynak: Vector2) -> void:
	if d == null or not is_instance_valid(d) or d.olu:
		return
	d._dokunulmaz_kalan = 0.0
	var once := d.can
	d.hasar_al(hasar, kaynak)
	if d.can < once and kam.get_parent() != null:
		HasarYazisi.cikar(kam.get_parent(), d.position + Vector2(0, -26), once - d.can, false, 0.0, Color(0.7, 0.9, 1.0))
	if d.olu:
		kam.dusman_oldurdu.emit(d)


func alan_hasari(yer: Vector2, yaricap: float, hasar: int) -> void:
	for d in get_tree().get_nodes_in_group("dusmanlar"):
		if d is Dusman and not d.olu and d.global_position.distance_to(yer) <= yaricap:
			etki_hasari(d, hasar, yer)


# ---------------------------------------------------------------- atılma

## Atılma beklerken ikinci atılma hakkı var mı? Varsa harcar.
func ek_atilma() -> bool:
	if _ek_atilma_kalan > 0.0 or not esya("Yel Nalı"):
		return false
	_ek_atilma_kalan = EK_ATILMA_BEKLEME
	return true


func atildi() -> void:
	_iz_kalan = 0.0
	_sersemleyen.clear()


func _atilirken(delta: float) -> void:
	if not kam.atiliyor_mu():
		return
	if esya("Davul Tokmağı"):
		for d in get_tree().get_nodes_in_group("dusmanlar"):
			if d is EnemyBase and not d.olu and not d in _sersemleyen and d.azami_can < Dusman.DEV_CANI and d.global_position.distance_to(kam.global_position) < 24.0:
				_sersemleyen.append(d)
				d.hamleyi_boz()
				d.sersemlet(1.1)
	if esya("Köz Kesesi"):
		_iz_kalan -= delta
		if _iz_kalan <= 0.0:
			_iz_kalan = 0.05
			AtesIzi.birak(kam.get_parent(), kam.position + Vector2(0, kam._ayak_noktasi().y), yanma_hasari())


# ---------------------------------------------------------------- darbe

## Altın Çadır darbeyi karşıladı mı?
func kalkan_tuttu_mu() -> bool:
	if not kalkan:
		return false
	kalkan = false
	_kalkan_bekleme = KALKAN_BEKLEME
	_durma = 0.0
	queue_redraw()
	return true


func _kalkani_isle(delta: float) -> void:
	_kalkan_bekleme = maxf(_kalkan_bekleme - delta, 0.0)
	if kalkan:
		queue_redraw()
	elif yildiz("altin_cadir") and _kalkan_bekleme <= 0.0:
		_durma = _durma + delta if kam.velocity.length() < 6.0 and not kam.atiliyor_mu() else 0.0
		if _durma >= KALKAN_KURMA:
			kalkan = true
			Ses.cal("esya", 1.4)


## Kam can kaybetti (yaşıyor).
func darbe_yedi() -> void:
	if esya("Küzgü Ayna"):
		for d in get_tree().get_nodes_in_group("dusmanlar"):
			if d is Dusman and not d.olu and d.global_position.distance_to(kam.global_position) <= 52.0:
				etki_hasari(d, 3, kam.global_position)
				d._geri_itilme *= 1.8
	if _golge_hazir and yildiz("ay_golgesi"):
		_golge_hazir = false
		kam._dokunulmaz_kalan = maxf(kam._dokunulmaz_kalan, GOLGE_SURESI)
		var t := kam.create_tween()
		t.tween_property(kam, "self_modulate:a", 0.35, 0.1)
		kam.modulate = Color(0.55, 0.6, 1.0, 0.55)
		t.tween_interval(GOLGE_SURESI - 0.3)
		t.tween_property(kam, "modulate", Color.WHITE, 0.2)
		t.parallel().tween_property(kam, "self_modulate:a", 1.0, 0.2)


## Ay-Koca: ölümcül darbede yolculukta bir kez kaldırır.
func ay_koca_kaldirdi_mi() -> bool:
	var v := _veri()
	if v == null or v.ay_koca_kullanildi or not yildiz("ay_koca"):
		return false
	v.ay_koca_kullanildi = true
	v.heal_kam(ceili(v.azami_can * 0.5), &"ay_koca")
	kam.dirilis_korumasi()
	kam.guclen()
	HasarYazisi.yazi(kam.get_parent(), kam.position + Vector2(0, -60), "Ay-Koca seni kaldırdı", Color(0.8, 0.9, 1.0))
	Ses.cal("esya", 0.7)
	return true


# ---------------------------------------------------------------- oda

## Savaşlı oda başladı. yonetici: bayrağı oda içeriğine ekler (oda değişince kendiliğinden silinir).
func savas_basladi(yonetici: OdaYoneticisi) -> void:
	_golge_hazir = true
	bayrak = null
	if yildiz("gunes_bayrak"):
		bayrak = GunesBayrak.new()
		bayrak.position = kam.position + Vector2(-30, kam._ayak_noktasi().y)
		yonetici.icerik_ekle(bayrak)


func bayrak_yaninda_mi() -> bool:
	return bayrak != null and is_instance_valid(bayrak) and not bayrak.is_queued_for_deletion() \
			and bayrak.global_position.distance_to(kam.global_position) <= BAYRAK_YARICAPI


## Herhangi bir düşman öldü (kat sahnesi bağlar).
func dusman_oldu(d: Dusman) -> void:
	if d.atesli_mi() and esya("Od Yılanı"):
		for e in get_tree().get_nodes_in_group("dusmanlar"):
			if e is Dusman and e != d and not e.olu and e.global_position.distance_to(d.global_position) <= 56.0:
				e.yak(3, yanma_hasari())
	if esya("Ongun Boynuzu"):
		RuhOku.gonder(self, d.global_position + Vector2(0, -12), d)


func _draw() -> void:
	if not kalkan:
		return
	var o := 0.55 + 0.2 * sin(_zaman * 5.0)
	draw_set_transform(Vector2(0, -20), 0.0, Vector2(0.8, 1.0))
	draw_circle(Vector2.ZERO, 32.0, Color(1.0, 0.85, 0.35, 0.10))
	draw_arc(Vector2.ZERO, 32.0, 0.0, TAU, 28, Color(1.0, 0.85, 0.4, o), 2.0)
