class_name OdaKapisi
extends Area2D
## Odalar arası geçit (assets/kat1/yeni/kapi.png). Kat 1'de dört tane durur: sağ ve sol
## taş kemer, sağ sahanlıktaki yan patika ve sol ön köşedeki geri kapısı (son ikisi küçüktür,
## yalnızca açıkken görünür).
##
## Durumlar:
##   KAPALI  : oda bitmedi, geçit sönük
##   KILITLI : bu odadan o yöne yol yok, geçit karanlık
##   ACIK    : ışır, etiketinde sonraki oda yazar, kam girince gecildi sinyali gider
## Kökün konumu kapının tabanıdır (y-sıralama için). Tetik bölgesi yalnızca ACIK iken
## dinler ve bir açılışta bir kez tetiklenir.

signal gecildi(kapi: OdaKapisi)

enum Durum { KAPALI, KILITLI, ACIK }

const RENK_KAPALI := Color(0.36, 0.4, 0.52, 0.85)
const RENK_KILITLI := Color(0.2, 0.2, 0.28, 0.75)

const KUCUK_DOKU := preload("res://assets/kat1/yeni/kapi_kucuk.png")
const TETIK_MENZILI := 48.0

## Haritada bu kapının açıldığı dal (0: sağ kemer, 1: sol kemer, 2: yan patika, 3: geri).
@export var dal := 0

var durum: Durum = Durum.KAPALI
var _zaman := 0.0
var _gecildi_mi := false

@onready var _gorsel: Sprite2D = $Gorsel
@onready var _etiket: Label = $Etiket


func _ready() -> void:
	if dal >= 2:
		_gorsel.texture = KUCUK_DOKU
		_gorsel.position = Vector2(0, -25)
		_etiket.position.y = -66.0
	body_entered.connect(_govde_girdi)
	kapat()


func kapat() -> void:
	_duruma_gec(Durum.KAPALI)
	_etiket.visible = false


func kilitle() -> void:
	_duruma_gec(Durum.KILITLI)
	_etiket.text = "Kilitli"
	_etiket.modulate = Color(0.65, 0.65, 0.72)
	_etiket.visible = true


func ac(etiket: String) -> void:
	_gecildi_mi = false
	_etiket.text = etiket
	_etiket.modulate = Color.WHITE
	_etiket.visible = true
	_duruma_gec(Durum.ACIK)


func acik_mi() -> bool:
	return durum == Durum.ACIK


func _duruma_gec(yeni: Durum) -> void:
	durum = yeni
	# Fizik geri çağrısı içinden de çağrılabildiği için ertelenir.
	set_deferred("monitoring", yeni == Durum.ACIK)
	set_process(yeni == Durum.ACIK)
	visible = dal < 2 or yeni == Durum.ACIK
	match yeni:
		Durum.KAPALI:
			_gorsel.modulate = RENK_KAPALI
		Durum.KILITLI:
			_gorsel.modulate = RENK_KILITLI


func _process(delta: float) -> void:
	_zaman += delta
	var p := 1.08 + 0.14 * sin(_zaman * 3.5)
	_gorsel.modulate = Color(p, p, p)
	_gorsel.frame = int(_zaman * 10.0) % _gorsel.hframes


func _govde_girdi(govde: Node) -> void:
	if durum != Durum.ACIK or _gecildi_mi or not govde.is_in_group("oyuncu"):
		return
	if "olu" in govde and govde.olu:
		return
	# Oda değişiminde kam ışınlanır; fizik onu bir adım daha eski yerinde (belki bu kapının
	# üstünde) görür. Gerçek yeri tetikten uzaksa sayma.
	if govde is Node2D and (govde as Node2D).global_position.distance_to($Tetik.global_position) > TETIK_MENZILI:
		return
	_gecildi_mi = true
	gecildi.emit(self)
