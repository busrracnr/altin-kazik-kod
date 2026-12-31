extends CharacterBody2D
## SCRUM-25 test sahnesi için geçici oyuncu. Asıl oyuncu (SCRUM-23) hazır olunca silinecek.
##
## WASD / oklar: yürü · Sol tık: imlecin olduğu yere vur · 1/2/3: Demir / Bakır / Gümüş

const HIZ := 90.0
const TABAN_HASAR := 3
const VURUS_YARICAPI := 14.0

var kut := 0
var malzeme: Dusman.Malzeme = Dusman.Malzeme.DEMIR
var can := 20


func _ready() -> void:
	add_to_group("oyuncu")


func _physics_process(_delta: float) -> void:
	velocity = Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down") * HIZ
	if velocity == Vector2.ZERO:
		var v := Vector2(
			float(Input.is_physical_key_pressed(KEY_D)) - float(Input.is_physical_key_pressed(KEY_A)),
			float(Input.is_physical_key_pressed(KEY_S)) - float(Input.is_physical_key_pressed(KEY_W)))
		velocity = v.normalized() * HIZ
	move_and_slide()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed:
		match event.physical_keycode:
			KEY_1: malzeme = Dusman.Malzeme.DEMIR
			KEY_2: malzeme = Dusman.Malzeme.BAKIR
			KEY_3: malzeme = Dusman.Malzeme.GUMUS
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		vur(get_global_mouse_position())


## Hedef noktadaki düşmanlara silah çarpanıyla vurur. Asıl silahlar da aynı akışı izlemeli.
func vur(nokta: Vector2) -> void:
	for d in get_tree().get_nodes_in_group("dusmanlar"):
		if d is Dusman and d.global_position.distance_to(nokta) <= VURUS_YARICAPI:
			var miktar := roundi(TABAN_HASAR * d.silah_carpani(malzeme))
			d.hasar_al(miktar, global_position)


## Ortak hasar sözleşmesi: oyuncu da aynı imzayla hasar alır.
func hasar_al(miktar: int, _kaynak_konumu: Vector2) -> void:
	can = maxi(can - miktar, 0)


func kut_topla(miktar: int) -> void:
	kut += miktar


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(-5, -7, 10, 14), Color(0.9, 0.85, 0.7))
