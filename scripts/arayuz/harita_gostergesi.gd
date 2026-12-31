class_name HaritaGostergesi
extends Control
## Sağ üst: dallı kat haritası. Odalar Kat1Haritasi'ndaki "yer" (sütun, satır) ile dizilir.
## Düz çizgi kemer yolu, kesikli çizgi yan patika, altın çizgi yürünen yol.
## Tipi bilinmeyen odalar "?" görünür (OdaYoneticisi.oda_bilinir_mi).

const ARALIK := Vector2(15, 13)
const KUTU := 11.0
const KENAR := Vector2(6, 16)

const SIMGELER := {
	OdaYoneticisi.Tip.SAVAS: ["x.....x", ".x...x.", "..x.x..", "...x...", "..x.x..", "xx...xx", "xx...xx"],
	OdaYoneticisi.Tip.ELIT: [".xxxxx.", "xxxxxxx", "x..x..x", "x..x..x", "xxx.xxx", ".xxxxx.", ".x.x.x."],
	OdaYoneticisi.Tip.SUNAK: ["...x...", "..xxx..", "...x...", ".xxxxx.", "..xxx..", "..xxx..", "xxxxxxx"],
	OdaYoneticisi.Tip.OCAK: ["...x...", "..xx...", "..xxx..", ".xxxxx.", ".xx.xx.", ".xx.xx.", "..xxx.."],
	OdaYoneticisi.Tip.KIYRA: ["..xxx..", ".xxxxx.", "xxxxxxx", ".xxxxx.", "...x...", "...x...", "..xxx.."],
	OdaYoneticisi.Tip.BOSS: ["......x", ".....x.", "xx..x..", "xxxxx..", "xx.xxx.", "xxxxxxx", ".xxxxx."],
	OdaYoneticisi.Tip.KERVAN: ["...x...", "..xxx..", ".xxxxx.", "xxxxxxx", "xx...xx", "xx...xx", "xx...xx"],
	OdaYoneticisi.Tip.LUU: ["..xxx..", ".xxxxx.", "xxx.xxx", "xx...xx", "xxx.xxx", ".xxxxx.", "..xxx.."],
}
const BILINMEYEN := ["..xxx..", ".x...x.", ".....x.", "....x..", "...x...", ".......", "...x..."]

var yonetici: OdaYoneticisi
var _zaman := 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	boyutla(Kat1Haritasi.SUTUN_SAYISI, Kat1Haritasi.SATIR_SAYISI)


func boyutla(sutun: int, satir: int) -> void:
	custom_minimum_size = Vector2(maxf(KENAR.x * 2 + ARALIK.x * (sutun - 1) + KUTU, 128.0), KENAR.y + ARALIK.y * (satir - 1) + KUTU + 6)
	size = custom_minimum_size


func _process(delta: float) -> void:
	_zaman += delta
	queue_redraw()


func _merkez(id: String) -> Vector2:
	return Vector2((size.x - ARALIK.x * (yonetici.sutun_sayisi - 1) - KUTU) * 0.5, KENAR.y) + Vector2.ONE * KUTU * 0.5 + Vector2(yonetici.harita[id]["yer"]) * ARALIK


func _draw() -> void:
	if yonetici == null or yonetici.harita.is_empty():
		return
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.05, 0.05, 0.08, 0.62))
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.78, 0.62, 0.3, 0.7), false, 1.0)
	draw_string_outline(get_theme_default_font(), Vector2(0, 11), _baslik(), HORIZONTAL_ALIGNMENT_CENTER, size.x, 8, 3, Color(0.02, 0.03, 0.07))
	draw_string(get_theme_default_font(), Vector2(0, 11), _baslik(), HORIZONTAL_ALIGNMENT_CENTER, size.x, 8, Color(1.0, 0.97, 0.88))

	for id in yonetici.harita:
		var yollar: Array = yonetici.harita[id]["yollar"]
		for i in yollar.size():
			if yollar[i] == "":
				continue
			var renk := Color(0.55, 0.55, 0.62, 0.45)
			if yonetici.yurunen.has(id + ">" + yollar[i]):
				renk = Color(1.0, 0.86, 0.42, 0.9)
			elif id == yonetici.konum:
				renk = Color(0.8, 0.8, 0.86, 0.85)  # buradan çıkan yollar
			if i == OdaYoneticisi.DAL_PATIKA:
				_patika_ciz(id, yollar[i], renk)
			else:
				draw_line(_merkez(id), _merkez(yollar[i]), renk, 1.0)
	for id in yonetici.harita:
		_odayi_ciz(id)


## Yan patika. Aynı sütundaki sapak kutuların arasında kısa bir bağ, dolu bir odanın
## üstünden atlayan kısayol kutuların üstünden dolanan kesikli çizgidir.
func _patika_ciz(a: String, b: String, renk: Color) -> void:
	var p := _merkez(a)
	var q := _merkez(b)
	var fark: Vector2i = yonetici.harita[b]["yer"] - yonetici.harita[a]["yer"]
	if fark.x == 0:
		draw_line(p, q, Color(renk, minf(renk.a + 0.35, 1.0)), 3.0)
		return
	var orta: Vector2i = yonetici.harita[a]["yer"] + Vector2i(1, 0)
	if fark == Vector2i(2, 0) and yonetici.harita.values().any(func(o: Dictionary) -> bool: return o["yer"] == orta):
		var ust := p.y - KUTU * 0.5 - 2.0
		draw_line(p, Vector2(p.x, ust), renk, 1.0)
		draw_dashed_line(Vector2(p.x, ust), Vector2(q.x, ust), renk, 1.0, 2.0)
		draw_line(Vector2(q.x, ust), q, renk, 1.0)
		return
	draw_dashed_line(p, q, renk, 1.0, 2.0)


func _baslik() -> String:
	return "%s  ·  %d/%d" % [yonetici.kat_adi, yonetici.sira + 1, yonetici.sutun_sayisi]


func _odayi_ciz(id: String) -> void:
	var m := _merkez(id)
	var kutu := Rect2(m - Vector2.ONE * KUTU * 0.5, Vector2.ONE * KUTU)
	var burada := id == yonetici.konum
	var gecildi := yonetici.ziyaret.has(id)
	var kacirildi: bool = not gecildi and yonetici.harita[id]["yer"].x <= yonetici.sira
	var bilinir := yonetici.oda_bilinir_mi(id)
	var tip := int(yonetici.harita[id].get("tip", 0))
	var zemin := Color(0.16, 0.15, 0.2)
	var renk := Color(0.92, 0.88, 0.78)
	if burada:
		zemin = Color(0.75, 0.55, 0.2)
		renk = Color(0.1, 0.06, 0.04)
	elif gecildi:
		zemin = Color(0.34, 0.27, 0.15)
	elif kacirildi:
		renk.a = 0.3
	elif tip == OdaYoneticisi.Tip.BOSS:
		renk = Color(1.0, 0.45, 0.38)
	elif not bilinir:
		renk = Color(0.6, 0.62, 0.7)
	draw_rect(kutu, zemin)
	if burada:
		draw_rect(kutu.grow(1.0), Color(1.0, 0.92, 0.6, 0.55 + 0.45 * sin(_zaman * 4.0)), false, 1.0)
	var desen: Array = SIMGELER.get(tip, BILINMEYEN) if bilinir else BILINMEYEN
	var kose := (m - Vector2(3.5, 3.5)).floor()
	for y in 7:
		for x in 7:
			if str(desen[y])[x] == "x":
				draw_rect(Rect2(kose + Vector2(x, y), Vector2.ONE), renk)
