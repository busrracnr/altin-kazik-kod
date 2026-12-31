class_name KayinAgaci
extends StaticBody2D
## Savaş odalarındaki ağaç engeli. Kam arkasından geçerken saydamlaşır.
## Yıldırım olayında içinde düşman saklanır (gizli); yıldırım düşünce ortaya çıkarlar.

const DOKULAR := {
	"kayin": preload("res://assets/kat1/yeni/agac_kayin.png"),
	"cam": preload("res://assets/kat1/yeni/agac_cam.png"),
	"sogut": preload("res://assets/kat1/yeni/agac_sogut.png"),
}
const OLCEK := 1.0

@export var cins := "kayin"
@export var govde_yaricapi := 8.0

## İçinde saklanan düşman sayısı.
var gizli := 0
var _gorsel: Sprite2D
var _kipirti := 0.0


func _ready() -> void:
	add_to_group("agaclar")
	_gorsel = Sprite2D.new()
	_gorsel.name = "Gorsel"
	_gorsel.texture = DOKULAR.get(cins, DOKULAR["kayin"])
	_gorsel.scale = Vector2.ONE * OLCEK
	_gorsel.offset = Vector2(0, -_gorsel.texture.get_height() * 0.5 + 9.0)
	add_child(_gorsel)
	var sekil := CollisionShape2D.new()
	var daire := CircleShape2D.new()
	daire.radius = govde_yaricapi
	sekil.shape = daire
	add_child(sekil)


func _process(delta: float) -> void:
	var arkada := false
	var yari := _gorsel.texture.get_width() * OLCEK * 0.42
	var boy := _gorsel.texture.get_height() * OLCEK
	for o in get_tree().get_nodes_in_group("oyuncu"):
		var f: Vector2 = (o as Node2D).global_position - global_position
		if f.y < 0.0 and f.y > -boy and absf(f.x) < yari:
			arkada = true
	_gorsel.modulate.a = move_toward(_gorsel.modulate.a, 0.45 if arkada else 1.0, delta * 4.0)
	# Saklanan varsa dallar arada bir hışırdar: dikkatli oyuncu fark eder.
	_kipirti += delta
	_gorsel.rotation = 0.02 * sin(_kipirti * 22.0) if gizli > 0 and fmod(_kipirti, 3.0) < 0.35 else 0.0
