class_name Kut
extends Area2D
## Düşmanlardan düşen Kut parçası (Yayuçı ruhu: Kut taşıyan küçük ışıklı ruh).
##
## Önce saçılır, sonra oyuncu yakınsa ona doğru süzülür. Oyuncuya değince
## oyuncunun [code]kut_topla(miktar: int)[/code] fonksiyonunu çağırır.
## Oyuncu "oyuncu" grubunda olmalı. Kalıcı Kut sayacı oyuncu/kayıt tarafında tutulur.

signal toplandi(miktar: int)

const DOKU := preload("res://assets/kat1/yeni/kut.png")

@export var miktar: int = 1
## Oyuncu bu mesafeye girince Kut ona doğru süzülmeye başlar.
@export var cekim_menzili: float = 48.0
@export var cekim_hizi: float = 180.0
## Düşme anında saçılmadan önce bekleme; Kut düşer düşmez emilmesin.
@export var toplanma_gecikmesi: float = 0.35

var sacilma_hizi := Vector2.ZERO
var _sure := 0.0
var _toplandi := false


func _ready() -> void:
	body_entered.connect(_govde_girdi)


func _physics_process(delta: float) -> void:
	_sure += delta
	sacilma_hizi = sacilma_hizi.move_toward(Vector2.ZERO, 200.0 * delta)
	position += sacilma_hizi * delta
	if _sure < toplanma_gecikmesi:
		return
	var oyuncu := _en_yakin_oyuncu()
	if oyuncu:
		position = position.move_toward(oyuncu.global_position, cekim_hizi * delta)
		for govde in get_overlapping_bodies():
			_govde_girdi(govde)


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	var nabiz := 0.75 + 0.25 * sin(_sure * 6.0)
	draw_circle(Vector2.ZERO, 9.0 * nabiz, Color(1.0, 0.85, 0.3, 0.25))
	draw_texture(DOKU, -DOKU.get_size() * 0.5)


func _en_yakin_oyuncu() -> Node2D:
	var en_yakin: Node2D = null
	var en_kisa := cekim_menzili
	for o in get_tree().get_nodes_in_group("oyuncu"):
		if o is Node2D:
			var d := global_position.distance_to(o.global_position)
			if d <= en_kisa:
				en_kisa = d
				en_yakin = o
	return en_yakin


func _govde_girdi(govde: Node2D) -> void:
	if _toplandi or _sure < toplanma_gecikmesi:
		return
	if govde.is_in_group("oyuncu") and govde.has_method("kut_topla"):
		_toplandi = true
		govde.kut_topla(miktar)
		toplandi.emit(miktar)
		queue_free()
