extends Node2D
## SCRUM-25 elle test sahnesi: res://scenes/test/dusman_test.tscn (F6 ile çalıştır).

@onready var oyuncu := $GeciciOyuncu
@onready var bilgi: Label = $Bilgi

const MALZEME_ADI := ["Demir (Kargı)", "Bakır (Yay)", "Gümüş (Davul)"]


func _process(_delta: float) -> void:
	bilgi.text = "Silah: %s   Kut: %d   Kalan düşman: %d\nSol tık: vur · 1/2/3: silah · WASD: yürü · R: yeniden" % [
		MALZEME_ADI[oyuncu.malzeme], oyuncu.kut, get_tree().get_nodes_in_group("dusmanlar").size()]


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and event.physical_keycode == KEY_R:
		get_tree().reload_current_scene()
