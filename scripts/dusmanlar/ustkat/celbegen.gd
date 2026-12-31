class_name Celbegen
extends UstDusman
## Celbegen (Boss, Kat 2): ayı yiyen dev.
##
##   Dolunay       Celbegen ağırlaşır, bütün darbeleri tam yer. Yalnızca dolunayda düşer.
##   Küçülen Ay    hızlanır, darbelerin çoğunu savuşturur; ay ışığı meydanda bir halkaya çekilir,
##                 dışındaki kamı ayaz ısırır. Karanlıktan Kara Nemeler çıkar.

signal evre_degisti(dolunay: bool)

const KARELER := preload("res://assets/sprites/kat2/celbegen.tres")
## Küçülen ayda darbenin geçen payı.
const KARANLIK_PAYI := 0.3

@export var dolunay_suresi := 11.0
@export var karanlik_suresi := 10.0

var dolunay := true
var _evre_kalan := 0.0
var _tur := 0


func _init() -> void:
	_gorunum(KARELER, "Celbegen")
	azami_can = 442
	base_damage = 2.0
	kut_miktari = 25
	hiz = 46.0
	saldiri_bekleme = 1.7
	carpisma_yaricapi = 13.0
	geri_itilme_gucu = 0.0


func _ready() -> void:
	super._ready()
	_evre_kalan = dolunay_suresi


func _ai(delta: float) -> void:
	_evre_kalan -= delta
	if _evre_kalan <= 0.0:
		_evreyi_degistir()
	super._ai(delta)


func _yapay(kam: Node2D, _delta: float) -> void:
	yaklas(kam, 34.0, 1.0 if dolunay else 1.75)
	if _saldiri_kalan > 0.0:
		return
	var d := uzaklik(kam)
	if d < 74.0:
		_tur += 1
		if _tur % 3 == 0:
			hazirla("sicra", 1.0 if dolunay else 0.75, 92.0, 6.0, null, "special")
		else:
			hazirla("vur", 0.8 if dolunay else 0.5, 66.0, 4.5)
	elif not dolunay and d < 260.0 and gorur_mu(kam):
		hazirla("firlat", 0.9, 44.0, 4.0, kam.global_position)


func _evreyi_degistir() -> void:
	dolunay = not dolunay
	_evre_kalan = dolunay_suresi if dolunay else karanlik_suresi
	saldiri_bekleme = 1.7 if dolunay else 1.0
	gorsel.modulate = Color.WHITE if dolunay else Color(0.62, 0.62, 0.85)
	evre_degisti.emit(dolunay)
	if dolunay:
		soz.emit("Dolunay! Celbegen ağırlaştı, şimdi vur!")
	else:
		soz.emit("Ay küçülüyor: ışık halkasından çıkma!")
		if yonetici != null:
			for i in 2:
				yonetici.yanina_dogur("kara_neme", global_position)


func hasar_al(miktar: int, kaynak: Vector2) -> void:
	if not dolunay:
		miktar = mini(maxi(roundi(miktar * KARANLIK_PAYI), 1), can - 1)  # yalnızca dolunayda düşer
	super.hasar_al(miktar, kaynak)


func durum_yazisi() -> String:
	return "Celbegen  ·  %s %d" % ["Dolunay: vur!" if dolunay else "Küçülen Ay: ışıkta kal", ceili(maxf(_evre_kalan, 0.0))]
