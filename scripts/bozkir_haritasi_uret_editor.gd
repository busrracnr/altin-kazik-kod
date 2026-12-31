@tool
extends EditorScript
## Bozkır haritası üreticisini editörden çalıştırır.
##
## Kullanım: bu betiği Godot editöründe açıp "Run" (Ctrl+Shift+X) tuşlayın.
## Üretilen dosyalar:
##   res://bozkir_haritasi_tileset.tres
##   res://scenes/bozkir_haritasi.tscn

const URETICI := "res://scripts/bozkir_haritasi_uret.gd"


func _run() -> void:
	var betik: GDScript = load(URETICI) as GDScript
	if betik == null:
		push_error("Üretici betiği yüklenemedi: " + URETICI)
		return
	var uretici: Object = betik.new()
	if uretici == null or not uretici.has_method("uret"):
		push_error("Üretici betiğinde uret() bulunamadı.")
		return
	uretici.call("uret")
