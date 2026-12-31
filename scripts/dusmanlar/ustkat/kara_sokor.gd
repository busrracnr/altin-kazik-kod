class_name KaraSokor
extends UstDusman
## Kara Sokor (Boss, yer altı): elindeki kafeste kamın ruhu durur. Önden vurulan darbe kafese gelir
## ve kamı acıtır. Önce arkasından, kafesi tutan elini kopar: kafes düşer, Sokor bir süre çöker,
## sonra elsiz ama öfkeli dövüşür.

signal el_koptu

const KARELER := preload("res://assets/sprites/yeralti/kara_sokor.tres")
const COKME := 5.0

## Eli koparmak için arkadan gereken vuruş sayısı.
@export var el_vurusu := 10
## Her saldırıdan sonra elindeki kafesin ağırlığıyla donakalır, dönemez: arkasına geçme zamanı.
@export var agirlik := 1.2
@export var gurz_agirligi := 2.2

var elli := true
var _tur := 0
var _uyari := 0.0
var _donuk := 0.0


func _init() -> void:
	_gorunum(KARELER, "Kara Sokor")
	azami_can = 330
	base_damage = 2.0
	kut_miktari = 25
	hiz = 50.0
	saldiri_bekleme = 1.5
	carpisma_yaricapi = 13.0
	geri_itilme_gucu = 0.0


func _yapay(kam: Node2D, delta: float) -> void:
	_uyari = maxf(_uyari - delta, 0.0)
	if _donuk > 0.0:
		_donuk -= delta
		velocity = Vector2.ZERO
		return
	yaklas(kam, 36.0, 1.0 if elli else 1.35)
	if _saldiri_kalan > 0.0:
		return
	if uzaklik(kam) < 78.0:
		_tur += 1
		if _tur % 3 == 0:
			hazirla("gurz", 1.15 if elli else 0.8, 96.0, 5.0, null, "special")
		else:
			hazirla("vur", 0.95 if elli else 0.75, 70.0, 3.7)
	elif not elli and uzaklik(kam) < 280.0 and gorur_mu(kam):
		hazirla("kok", 0.85, 42.0, 3.0, kam.global_position)


func _indi(ad: String, _merkez: Vector2) -> void:
	if elli:
		_donuk = gurz_agirligi if ad == "gurz" else agirlik
	elif ad == "gurz":
		_saldiri_kalan = 2.4


## Vururken ve donakalınca başını çeviremez.
func _animasyon_bakisi() -> Vector2:
	return Vector2.ZERO if elli and (_donuk > 0.0 or hazirlaniyor_mu()) else super._animasyon_bakisi()


## Kaynak, Sokor'un baktığı yanda mı?
func onden_mi(kaynak: Vector2) -> bool:
	var bakis: Vector2 = {"asagi": Vector2.DOWN, "yukari": Vector2.UP, "sag": Vector2.RIGHT, "sol": Vector2.LEFT}[animator.yon]
	return bakis.dot(global_position.direction_to(kaynak)) > 0.35


func hasar_al(miktar: int, kaynak: Vector2) -> void:
	if olu or miktar <= 0 or _dokunulmaz_kalan > 0.0:
		return
	if not elli:
		super.hasar_al(miktar, kaynak)
		return
	_dokunulmaz_kalan = dokunulmazlik_suresi
	if onden_mi(kaynak):
		var kam := hedef_oyuncu()
		if kam != null:
			kam.hasar_al(1, global_position)
		if _uyari <= 0.0:
			_uyari = 3.0
			soz.emit("Kafese vurdun, ruhun acıdı! Arkasına geç.")
		return
	el_vurusu -= 1
	_yanip_son()
	hasar_aldi.emit(0, can)
	if el_vurusu <= 0:
		_eli_kopar()


func _eli_kopar() -> void:
	elli = false
	_donuk = 0.0
	hazirligi_boz()
	sersemlet(COKME)
	soz.emit("Eli koptu, kafes yere düştü! Şimdi vur!")
	el_koptu.emit()
	Ses.cal("kafes")


func durum_yazisi() -> String:
	if elli:
		return "Kara Sokor  ·  Arkadan vur: ele %d darbe" % el_vurusu
	return "Kara Sokor  ·  Çöktü, vur!" if sersem_mi() else "Kara Sokor  ·  Elsiz ve öfkeli"
