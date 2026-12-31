class_name YediKardes
extends UstDusman
## Yedi Kardeş (son boss, Kat 3): Yedi Kurt yıldızının insan kılığı. İkişer gelirler; her birinin
## bir gücü vardır.
##   1 Büyük Ağız  meydanı suya boğar            2 Uzun Kol   uzaktan uzanır
##   3 Büyücü      şifayı kardeşine çevirir      4 Duyucu     kamın yerini duyar, oraya vurur
##   5 Koşucu      atlara koşar                  6 Yiğit      Nazar'ı ve kalkanı kırar, üstüne atılır
##   7 Büyük Göz   ışın salar

const YOL := "res://assets/sprites/kat3/yedi_kardes_%d_%s.tres"
const KARDESLER := {
	1: ["buyuk_agiz", "Büyük Ağız", 48.0], 2: ["uzun_kol", "Uzun Kol", 52.0], 3: ["buyucu", "Büyücü", 54.0],
	4: ["duyucu", "Duyucu", 54.0], 5: ["kosucu", "Koşucu", 92.0], 6: ["yigit", "Yiğit", 60.0], 7: ["buyuk_goz", "Büyük Göz", 46.0],
}
const ISIN_BOYU := 330.0

var no := 1
var _guc_bekle := 3.0
var _isin_yonu := Vector2.RIGHT
var _isin_kalan := 0.0
var _hucum := 0.0


static func olustur(no_: int) -> YediKardes:
	var k := YediKardes.new()
	k.no = no_
	var b: Array = KARDESLER[no_]
	k._gorunum(load(YOL % [no_, b[0]]), b[1])
	k.hiz = b[2]
	return k


func _init() -> void:
	azami_can = 62
	base_damage = 1.8
	kut_miktari = 5
	saldiri_bekleme = 1.4
	geri_itilme_gucu = 60.0


func _yapay(kam: Node2D, delta: float) -> void:
	_guc_bekle -= delta
	if _isin_kalan > 0.0:
		_isin_kalan -= delta
		velocity = Vector2.ZERO
		queue_redraw()
		return
	if _hucum > 0.0:
		_hucum -= delta
		velocity = _isin_yonu * 340.0
		if uzaklik(kam) < temas_mesafesi + 8.0:
			_hucum = 0.0
			var v := _veri()
			if v != null:
				v.nazar_hazir = false
			hasar_ver(kam, 4.6)
		return
	yol_hedefi = null
	if no == 5 and _atlara_kos():
		return
	var d := uzaklik(kam)
	yaklas(kam, 74.0 if no == 2 else 150.0 if no in [3, 4, 7] and gorur_mu(kam) else 28.0)
	if _guc_bekle <= 0.0 and _gucu_kullan(kam, d):
		return
	if _saldiri_kalan > 0.0:
		return
	if no == 2 and d < 98.0:
		hazirla("uzan", 0.6, 34.0, 3.4, kam.global_position)
	elif d < 46.0:
		hazirla("vur", 0.55, 54.0, 3.2)


func _atlara_kos() -> bool:
	var at: AtCifti = yonetici.atlar if yonetici != null else null
	if at == null or not at.ayakta_mi():
		return false
	yol_hedefi = at
	var yer := at.en_yakin_yer(global_position)
	velocity = global_position.direction_to(yer) * hiz if global_position.distance_to(yer) > 28.0 else Vector2.ZERO
	if velocity == Vector2.ZERO and _saldiri_kalan <= 0.0:
		_saldiri_kalan = 1.1
		_saldiri_animasyonu(at)
		at.hasar_al(2)
	return true


func _gucu_kullan(kam: Node2D, d: float) -> bool:
	match no:
		1:
			_guc_bekle = 13.0
			hazirla("sel", 1.0, 60.0, 0.0)
			return true
		3:
			_guc_bekle = 8.0
			if yonetici == null or yonetici.yarali_kardes() == null:
				return false
			hazirla("sifa", 1.8, 40.0, 0.0)
			soz.emit("Büyücü kardeşini iyileştiriyor: vur, büyüyü boz!")
			return true
		4:
			_guc_bekle = 2.6
			hazirla("duy", 0.75, 40.0, 3.2, kam.global_position)
			return true
		6:
			if d > 190.0 or not gorur_mu(kam):
				return false
			_guc_bekle = 5.0
			_isin_yonu = global_position.direction_to(kam.global_position)
			hazirla("hucum", 0.7, 30.0, 0.0)
			return true
		7:
			if d > ISIN_BOYU:
				return false
			_guc_bekle = 4.5
			_isin_yonu = global_position.direction_to(kam.global_position)
			hazirla("isin", 1.0, 22.0, 0.0)
			return true
	return false


func _indi(ad: String, _merkez: Vector2) -> void:
	match ad:
		"sel":
			yonetici.sel_bas(6.0)
			soz.emit("Büyük Ağız denizi boşalttı! Yukarı katlara çık.")
		"sifa":
			var k := yonetici.yarali_kardes()
			if k != null:
				k.can = mini(k.can + roundi(k.azami_can * 0.3), k.azami_can)
				k.modulate = Color(1.2, 2.2, 1.3)
				k.create_tween().tween_property(k, "modulate", Color.WHITE, 0.5)
		"hucum":
			_hucum = 0.5
		"isin":
			_isin_kalan = 0.35
			var kam := hedef_oyuncu()
			var goz := global_position
			var son := goz + _isin_yonu * ISIN_BOYU
			if kam != null and Geometry2D.get_closest_point_to_segment(kam.global_position, goz, son).distance_to(kam.global_position) < 17.0:
				hasar_ver(kam, 5.0)


func _hasar_alindiginda(miktar: int, kaynak: Vector2) -> void:
	super._hasar_alindiginda(miktar, kaynak)
	if no == 3 and _haz.get("ad", "") == "sifa":
		hazirligi_boz()
		soz.emit("Büyü bozuldu!")


func _draw() -> void:
	super._draw()
	var hazir: bool = _haz.get("ad", "") in ["isin", "hucum"]
	if not hazir and _isin_kalan <= 0.0:
		return
	var goz := Vector2(0, -8)
	var son := goz + _isin_yonu * (ISIN_BOYU if no == 7 else 170.0)
	if hazir:
		draw_line(goz, son, Color(0.95, 0.2, 0.2, 0.25 + 0.4 * (1.0 - _haz["kalan"] / _haz["toplam"])), 30.0 if no == 7 else 22.0)
	else:
		goz = Vector2(0, -gorunen_boy() * 0.75)
		draw_line(goz, son, Color(0.45, 0.75, 1.0, 0.55), 26.0)
		draw_line(goz, son, Color(0.8, 0.95, 1.0, 0.9), 12.0)
		draw_line(goz, son, Color.WHITE, 4.0)
