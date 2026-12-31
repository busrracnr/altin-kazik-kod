class_name Dere
extends Node2D
## Odadan geçen sığ dere: içinde yürüyen kam ve düşmanlar yavaşlar, taş geçitlerde
## yavaşlamaz. Yolu kapatmaz; oyuncu patika (geçit) ile kestirme (su) arasında seçer.
##
## Görsel: assets/kat1/yeni/dere_<ad>.png, 4 kare yan yana. araclar/kat1_dere_yeni_uret.py bu dosyadaki
## SEKILLER'i okuyup üretir; noktaları değiştirince onu yeniden çalıştır.

## yari: suyun yarı genişliği · gecit: taş geçitlerin orta noktaları (arka plan pikseli)
const SEKILLER := {
	"dogu": {"yari": 7, "noktalar": [Vector2(494, 196), Vector2(452, 212), Vector2(424, 232), Vector2(386, 244), Vector2(362, 262), Vector2(352, 281)], "gecit": [Vector2(438, 222), Vector2(372, 254)]},
	"guney": {"yari": 7, "noktalar": [Vector2(494, 214), Vector2(448, 240), Vector2(396, 250), Vector2(330, 246), Vector2(262, 252), Vector2(214, 262), Vector2(196, 278)], "gecit": [Vector2(410, 248), Vector2(290, 249)]},
	"nehir": {"yari": 10, "noktalar": [Vector2(496, 200), Vector2(456, 222), Vector2(404, 240), Vector2(340, 244), Vector2(280, 238), Vector2(238, 246), Vector2(208, 262), Vector2(196, 279)], "gecit": [Vector2(430, 231), Vector2(310, 241), Vector2(224, 254)]},
}
const KARE_SAYISI := 4
## Görsel, arka plan pikselinin kaç katı çözünürlükte çizildi.
const DOKU_KATI := 2.0
const GECIT_YARICAPI := 11.0

@export var yavaslik := 0.6
@export var kare_suresi := 0.22

var ad := "dogu"
var olcek := 2.0
var _gorsel: Sprite2D
var _zaman := 0.0


func _ready() -> void:
	# y = 0: y-sıralı Dunya'da herkesin altında çizilir.
	_gorsel = Sprite2D.new()
	_gorsel.texture = load("res://assets/kat1/yeni/dere_%s.png" % ad)
	_gorsel.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_gorsel.hframes = KARE_SAYISI
	_gorsel.centered = false
	_gorsel.scale = Vector2.ONE * olcek / DOKU_KATI
	add_child(_gorsel)


func _process(delta: float) -> void:
	_zaman += delta
	_gorsel.frame = int(_zaman / kare_suresi) % KARE_SAYISI


func _physics_process(_delta: float) -> void:
	for grup in ["oyuncu", "dusmanlar", "dostlar"]:
		for n in get_tree().get_nodes_in_group(grup):
			if "zemin_carpani" in n:
				var suda := suda_mi(n.global_position)
				n.zemin_carpani = yavaslik if suda else 1.0
				if n is KamOyuncu:
					(n as KamOyuncu).suda_ayarla(suda)


func _exit_tree() -> void:
	for grup in ["oyuncu", "dostlar"]:
		for n in get_tree().get_nodes_in_group(grup):
			if "zemin_carpani" in n:
				n.zemin_carpani = 1.0
				if n is KamOyuncu:
					(n as KamOyuncu).suda_ayarla(false)


## Dünya noktası suyun içinde mi (taş geçitler hariç)?
func suda_mi(p: Vector2) -> bool:
	var s: Dictionary = SEKILLER[ad]
	var q := p / olcek
	for g in s["gecit"]:
		if q.distance_to(g) <= GECIT_YARICAPI:
			return false
	var n: Array = s["noktalar"]
	for i in n.size() - 1:
		if Geometry2D.get_closest_point_to_segment(q, n[i], n[i + 1]).distance_to(q) <= float(s["yari"]):
			return true
	return false
