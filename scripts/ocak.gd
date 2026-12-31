extends Node2D
## Bozkır ocağı (ateş) — animasyonlu dekoratif öğe.
##
## Görsel: res://OCAK.PNG
##   Sprite sheet 256x256, 4 sütun x 3 satır = 12 kare, hücre 64x84.
##   Kareler res://ocak_animasyon.tres içinde 46x72'lik bölgeler hâlinde durur
##   ve içerik her karede hücrenin tabanına hizalıdır (yerel y = 71).
##
## Taban pivotu: "Alev" düğümünün offset'i, alevin tabanını (taş çemberin
## yere değdiği nokta) düğümün konumuna getirir. Böylece ocak, tıpkı diğer
## karo/sprite öğelerde olduğu gibi ayak noktasından hizalanır ve Y-sıralaması
## doğru çalışır — ne havada durur ne zeminin dışına taşar.
##
## Sahneye çok sayıda ocak konulduğunda hepsinin aynı karede ve aynı anda
## hareket etmemesi için her örnek kendi başlangıç karesini, kare-içi fazını
## ve oynatma hızını seçer.

@onready var alev: AnimatedSprite2D = $Alev

## Her örneğin oynatma hızı bu aralıkta seçilir (hepsi senkron yanmasın).
const HIZ_ALT := 0.90
const HIZ_UST := 1.14

## 0 = her açılışta rastgele faz. Sabit bir değer verilirse bu ocak hep
## aynı kareyle başlar (ekranda tekrar eden görüntü istenirse kullanılır).
@export var tohum: int = 0


func _ready() -> void:
	if alev == null or alev.sprite_frames == null:
		return
	var kare_sayisi := alev.sprite_frames.get_frame_count(alev.animation)
	if kare_sayisi <= 0:
		return
	var r := RandomNumberGenerator.new()
	r.seed = tohum if tohum != 0 else (int(Time.get_ticks_usec()) + get_instance_id() * 7919)
	alev.play()
	alev.speed_scale = r.randf_range(HIZ_ALT, HIZ_UST)
	alev.set_frame_and_progress(r.randi_range(0, kare_sayisi - 1), r.randf())
