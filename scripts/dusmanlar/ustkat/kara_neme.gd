class_name KaraNeme
extends UstDusman
## Kara Neme (Ruh, Kat 2 ve yer altı): sessiz karartı. Karanlıkta durmadan çoğalır; kandiller
## yanarken bölünemez.

const KARELER := preload("res://assets/sprites/kat2/kara_neme.tres")
const COGALMA_SURESI := 6.0
## Odada bu kadar Kara Neme varken bölünmez.
const EN_COK := 7

var _bolunme := COGALMA_SURESI


func _init() -> void:
	_gorunum(KARELER, "Kara Neme")
	tur = Tur.RUH
	azami_can = 6
	base_damage = 1.0
	kut_miktari = 1
	hiz = 50.0
	saldiri_bekleme = 1.1
	zayifliklar = {Malzeme.ATES: 1.5, Malzeme.GUMUS: 1.5}


func _ready() -> void:
	super._ready()
	_bolunme = randf_range(0.6, 1.2) * COGALMA_SURESI


func _yapay(kam: Node2D, delta: float) -> void:
	super._yapay(kam, delta)
	if yonetici == null or not yonetici.karanlik_mi():
		return
	_bolunme -= delta
	if _bolunme > 0.0:
		return
	_bolunme = COGALMA_SURESI
	if yonetici.say("kara_neme") < EN_COK:
		animasyon_oyna("attack")
		yonetici.yanina_dogur("kara_neme", global_position)
		soz.emit("Kara Neme karanlıkta çoğalıyor! Kandilleri yak.")
