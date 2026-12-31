extends Node

var oyuncu: AudioStreamPlayer

func _ready() -> void:
	if not ResourceLoader.exists("res://menu_arkaplan.ogg"):
		return  # müzik bu depoda yok
	oyuncu = AudioStreamPlayer.new()
	oyuncu.stream = load("res://menu_arkaplan.ogg")
	oyuncu.bus = "Master"
	add_child(oyuncu)
	oyuncu.finished.connect(_on_muzik_bitti)
	oyuncu.play()

func _on_muzik_bitti() -> void:
	oyuncu.play()
