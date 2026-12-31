extends Node
## Oyuncunun ayarları (autoload: Ayarlar): ses, müzik, efekt ve dokunmatik kontrol boyutu.
## Menüden ya da oyun içindeki duraklatma ekranından değişir, diske yazılır.

signal degisti

const YOL := "user://ayarlar.cfg"
const KONTROL_EN_AZ := 0.8
const KONTROL_EN_COK := 2.0

## Yüzde (0–100).
var ses := 80.0
var muzik := 100.0
var efekt := 100.0
## Telefondaki yürüme kolu ve düğmelerin büyütmesi.
var kontrol_boyu := 1.35
var _diske := true


func _ready() -> void:
	# Test betikleri (-s) oyuncunun ayarına dokunmaz.
	_diske = get_tree().get_script() == null
	if _diske:
		var c := ConfigFile.new()
		if c.load(YOL) == OK:
			ses = clampf(float(c.get_value("ses", "ana", ses)), 0.0, 100.0)
			muzik = clampf(float(c.get_value("ses", "muzik", muzik)), 0.0, 100.0)
			efekt = clampf(float(c.get_value("ses", "efekt", efekt)), 0.0, 100.0)
			kontrol_boyu = clampf(float(c.get_value("kontrol", "boy", kontrol_boyu)), KONTROL_EN_AZ, KONTROL_EN_COK)
	_uygula()


func ayarla(ad: StringName, deger: float) -> void:
	if is_equal_approx(get(ad), deger):
		return
	set(ad, deger)
	_uygula()
	degisti.emit()


func kaydet() -> void:
	if not _diske:
		return
	var c := ConfigFile.new()
	c.set_value("ses", "ana", ses)
	c.set_value("ses", "muzik", muzik)
	c.set_value("ses", "efekt", efekt)
	c.set_value("kontrol", "boy", kontrol_boyu)
	c.save(YOL)


static func desibel(yuzde: float) -> float:
	return linear_to_db(maxf(yuzde, 0.01) / 100.0)


func _uygula() -> void:
	var i := AudioServer.get_bus_index("Master")
	AudioServer.set_bus_mute(i, ses <= 0.0)
	AudioServer.set_bus_volume_db(i, desibel(ses))
	Ses.duzey_db = desibel(efekt)
