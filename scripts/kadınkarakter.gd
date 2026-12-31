extends KamOyuncu
## Hareket ve animasyon burada; "oyuncu" grubu, hasar_al, kut_topla ve vuruş KamOyuncu'da (scripts/kam_oyuncu.gd).

@export var hiz: float = 140.0
@export var izometrik_y_carpani: float = 0.65
@onready var anim: AnimatedSprite2D = get_node_or_null("AnimatedSprite2D")


func _vurus_kareleri_yolu() -> String:
	return _yeni_vurus_yolu() if sekiz_yonlu else "res://assets/sprites/kam/kam_vurus_kadin.tres"


func _yeni_hareket_yolu() -> String:
	return "res://assets/sprites/kam/yeni/kam_kadin_hareket.tres"


func _yeni_vurus_yolu() -> String:
	return "res://assets/sprites/kam/yeni/kam_kadin_vurus.tres"


func _physics_process(delta: float) -> void:
	var yon := _hareket_girdisi()  # WASD / ok tuşları; ters kontrol / yakalanma KamOyuncu'da
	var bakis := yon  # sekiz yön, izometrik ezilmeden önceki girdiden seçilir

	# İzometrik bozkır haritasında yukarı-aşağı gidişi daha doğal gösterir
	yon.y *= izometrik_y_carpani

	velocity = zemin_hizi(yon.normalized() * hiz, delta)

	move_and_slide()

	if anim == null:
		return
	if sekiz_yonlu:
		_sekiz_yonlu_oynat(bakis)
		return

	# Sağ-sol tuşlarına göre karakteri yatay çevir
	if yon.x < 0.0:
		anim.flip_h = true
	elif yon.x > 0.0:
		anim.flip_h = false

	# Hareket ediyorsa yürüme animasyonunu oynat, duruyorsa ilk karede beklet
	if velocity != Vector2.ZERO:
		if not anim.is_playing():
			anim.play()
	else:
		anim.stop()
		anim.frame = 0
