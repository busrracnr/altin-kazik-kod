extends Node

## Katlarda müzik geri çekilir ki savaş sesleri duyulsun; Oba'da ve menüde öne çıkar.
const KAT_SAHNELERI := ["kat_1.tscn", "ust_kat.tscn"]
const KAT_DUZEYI := -14.0
const OBA_DUZEYI := -4.0
const GECIS_HIZI := 14.0  # dB/sn

var oyuncu: AudioStreamPlayer

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS  # duraklatınca susmasın, kaydırıcı hemen duyulsun
	oyuncu = AudioStreamPlayer.new()
	oyuncu.stream = load("res://menu_arkaplan.ogg")
	oyuncu.bus = "Master"
	oyuncu.volume_db = OBA_DUZEYI
	add_child(oyuncu)
	oyuncu.finished.connect(_on_muzik_bitti)
	oyuncu.play()

func _process(delta: float) -> void:
	var sahne := get_tree().current_scene
	if sahne == null:  # sahne değişirken düzey olduğu gibi kalsın
		return
	var hedef := KAT_DUZEYI if sahne.scene_file_path.get_file() in KAT_SAHNELERI else OBA_DUZEYI
	hedef += Ayarlar.desibel(Ayarlar.muzik)
	oyuncu.volume_db = move_toward(oyuncu.volume_db, hedef, (GECIS_HIZI if not Duraklat.acik_mi() else 400.0) * delta)

func _on_muzik_bitti() -> void:
	oyuncu.play()
