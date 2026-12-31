class_name Cali
extends StaticBody2D
## Kesilince can küresi düşüren renkli çalı (kat_1.tscn: Dunya/Calilar). Kökü ayak tabanındadır.
## Düşman ya da tarafsız varlık sayılmaz: dalgayı bekletmez, kesmek teraziyi değiştirmez.
## Her odada yeniden biter; o odada can küresi alınmışsa kesik kalır (OdaYoneticisi.toplanan_calilar).

signal kesildi(cali: Cali)

@export var doku: Texture2D:
	set(v):
		doku = v
		if is_node_ready():
			_gorseli_kur()
## Kesilince saçılan yaprakların rengi.
@export var yaprak_rengi := Color(0.75, 0.3, 0.32)
@export var taban_yaricapi := 8.0

var kesik := false

@onready var _gorsel: Sprite2D = $Gorsel
@onready var _taban: CollisionShape2D = $Taban
@onready var _yapraklar: CPUParticles2D = $Yapraklar


func _ready() -> void:
	add_to_group("kesilebilir")
	_gorseli_kur()


func _gorseli_kur() -> void:
	_gorsel.texture = doku
	if doku != null:
		_gorsel.offset = Vector2(0, -doku.get_height() * 0.5 + 4.0)
	_yapraklar.color = yaprak_rengi


## Oda kurulurken: ayakta ya da bu odada zaten toplanmış.
func hazirla(ayakta: bool) -> void:
	kesik = not ayakta
	_gorsel.visible = ayakta
	_taban.set_deferred("disabled", not ayakta)
	_yapraklar.emitting = false


## Kamın silahı değdi: tek vuruşta kesilir. Kesildiyse true.
func hasar_al(miktar: int, _kaynak := Vector2.ZERO) -> bool:
	if kesik or miktar <= 0:
		return false
	hazirla(false)
	_yapraklar.restart()
	kesildi.emit(self)
	return true
