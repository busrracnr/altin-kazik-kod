extends SceneTree
## Süs ve geçiş sayfalarından SpriteFrames (.tres) üretir; tek animasyon "oyna".
## Çalıştırma: godot --headless --path . -s res://scripts/araclar/sus_kareleri_uret.gd

## yol: [kare boyu, kare sayısı, fps, döngü]
const SAYFALAR := {
	"res://assets/susler/goz_sus": [Vector2(96, 108), 96, 20.0, true],
	"res://assets/susler/kelebek_sus": [Vector2(128, 88), 96, 20.0, true],
	"res://assets/susler/hayalet_sus": [Vector2(96, 100), 72, 18.0, true],
	"res://assets/susler/kurbaga_sus": [Vector2(112, 88), 78, 18.0, true],
	"res://assets/susler/kafa_sus": [Vector2(96, 132), 72, 20.0, true],
	"res://assets/efektler/gecis_efekt": [Vector2(320, 180), 47, 40.0, false],
}


func _initialize() -> void:
	var hata := 0
	for yol in SAYFALAR:
		var s: Array = SAYFALAR[yol]
		var doku := load(yol + ".png") as Texture2D
		if doku == null:
			push_error("Sayfa yok: " + yol)
			hata += 1
			continue
		var kare: Vector2 = s[0]
		var sutun := int(doku.get_width() / kare.x)
		var k := SpriteFrames.new()
		k.remove_animation("default")
		k.add_animation("oyna")
		k.set_animation_speed("oyna", s[2])
		k.set_animation_loop("oyna", s[3])
		for i in int(s[1]):
			var a := AtlasTexture.new()
			a.atlas = doku
			@warning_ignore("integer_division")
			a.region = Rect2(Vector2(i % sutun, i / sutun) * kare, kare)
			k.add_frame("oyna", a)
		if ResourceSaver.save(k, yol + ".tres") != OK:
			hata += 1
	print("SUS_URETIM hata=%d" % hata)
	quit(hata)
