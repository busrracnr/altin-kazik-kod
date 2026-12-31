extends KamOyuncu
## Hareket ve animasyon burada; "oyuncu" grubu, hasar_al, kut_topla ve vuruş KamOyuncu'da (scripts/kam_oyuncu.gd).

@export var hiz: float = 140.0
@export var izometrik_y_carpani: float = 0.65
@onready var anim: AnimatedSprite2D = get_node_or_null("AnimatedSprite2D")


func _vurus_kareleri_yolu() -> String:
	return _yeni_vurus_yolu() if sekiz_yonlu else "res://assets/sprites/kam/kam_vurus_erkek.tres"


func _yeni_hareket_yolu() -> String:
	return "res://assets/sprites/kam/yeni/kam_erkek_hareket.tres"


func _yeni_vurus_yolu() -> String:
	return "res://assets/sprites/kam/yeni/kam_erkek_vurus.tres"


var son_yon: String = "sag"


func _physics_process(delta: float) -> void:
	var yon := _hareket_girdisi()  # WASD / ok tuşları; ters kontrol / yakalanma KamOyuncu'da
	var bakis := yon  # sekiz yön, izometrik ezilmeden önceki girdiden seçilir
	yon.y *= izometrik_y_carpani

	velocity = zemin_hizi(yon.normalized() * hiz, delta)

	move_and_slide()

	if yon.x > 0.0:
		son_yon = "sag"
	elif yon.x < 0.0:
		son_yon = "sol"

	if anim == null:
		return
	if sekiz_yonlu:
		_sekiz_yonlu_oynat(bakis)
		return

	if velocity != Vector2.ZERO:
		_yurume_animasyonu_oynat()
	else:
		_durma_animasyonu_oynat()


func _yurume_animasyonu_oynat() -> void:
	var frames := anim.sprite_frames
	if frames == null:
		return

	var aday_isimler: Array[String] = []
	if son_yon == "sag":
		anim.flip_h = false
		aday_isimler = ["sag_yuru", "yuru", "walk_right", "walk"]
	else:
		if frames.has_animation("sol_yuru"):
			anim.flip_h = false
			aday_isimler = ["sol_yuru"]
		else:
			anim.flip_h = true
			aday_isimler = ["sag_yuru", "yuru", "walk_right", "walk"]

	var secilen := _ilk_mevcut_animasyon(frames, aday_isimler)
	if secilen != "":
		if anim.animation != secilen or not anim.is_playing():
			anim.play(secilen)
	elif not anim.is_playing():
		anim.play()


func _durma_animasyonu_oynat() -> void:
	var frames := anim.sprite_frames
	if frames == null:
		anim.stop()
		return

	var aday_isimler: Array[String] = []
	if son_yon == "sag":
		anim.flip_h = false
		aday_isimler = ["sag_dur", "dur", "idle_right", "idle"]
	else:
		if frames.has_animation("sol_dur"):
			anim.flip_h = false
			aday_isimler = ["sol_dur"]
		else:
			anim.flip_h = true
			aday_isimler = ["sag_dur", "dur", "idle_right", "idle"]

	var secilen := _ilk_mevcut_animasyon(frames, aday_isimler)
	if secilen != "":
		if anim.animation != secilen or not anim.is_playing():
			anim.play(secilen)
	else:
		anim.stop()
		anim.frame = 0


func _ilk_mevcut_animasyon(frames: SpriteFrames, isimler: Array[String]) -> String:
	for isim in isimler:
		if frames.has_animation(isim):
			return isim
	return ""
