class_name GokEtkisi
extends Node2D
## Odadaki gök olayının oyun etkisi (Tasarım Dokümanı, Bölüm 11). Oda içeriğidir: oda değişince silinir.
##
##   Yıldırım             işaretli yere düşer; ağaca düşerse içinde saklanan düşmanları açığa çıkarır
##   Ay Tutulması         ruhlar +%30 hasar verir, oda bitince ek Kut
##   Dolunay              kurt / köpek soyu hızlanır
##   Kayan Yıldız Yağmuru işaretli alanlara meteor: kama da düşmana da hasar
##   Ülker'in Soğuğu      zemin kaygan
##   Yedi Kurt Koşusu     gök kısrağını oda sonuna kadar koru; yakalanırsa kat boyunca düşmanlar +%15
##
## Yıldırım ve meteorlar yalnızca savaş sürerken düşer.

signal mesaj(metin: String)

const YILDIRIM_DOKU := preload("res://lightning-strike.png")
const YILDIRIM_KARE := Vector2i(240, 264)
const YILDIRIM_ILK := 22
const YILDIRIM_ADET := 22
const METEOR := preload("res://assets/gok/meteor.png")
const PATLAMA := preload("res://assets/gok/patlama.png")
const KRATER := preload("res://assets/gok/krater.png")
const YANIK := preload("res://assets/gok/yanik.png")
const BUZLAR: Array[Texture2D] = [preload("res://assets/gok/buz_zemin_1.png"), preload("res://assets/gok/buz_zemin_2.png")]
## Meteorun düşüşü (uyarının son bu kadar saniyesi) ve geldiği yer.
const METEOR_DUSUSU := 0.45
const METEOR_YOLU := Vector2(-250, -250)
const IZ_OMRU := 7.0

@export var uyari_suresi := 1.0
@export var yildirim_araligi := Vector2(1.8, 3.0)
@export var meteor_araligi := Vector2(1.8, 3.2)
@export var yaricap := 26.0
## Meteor yıldırımdan dar alana düşer, daha uzun uyarır ve düşmana daha az vurur.
@export var meteor_yaricapi := 21.0
@export var meteor_uyarisi := 1.3
@export var meteor_dusman_hasari := 5
@export var kam_hasari := 1
@export var dusman_hasari := 8
@export var ruh_hasar_carpani := 1.3
@export var dolunay_hiz_carpani := 1.25
@export var kaygan_ivme := 260.0
@export var tutulma_kutu := 5
@export var kisrak_cani := 30
@export var kisrak_kutu := 12

var ad := ""
var yonetici: OdaYoneticisi
var kisrak: TarafsizVarlik
## {konum, kalan, agac}
var _isaretler: Array[Dictionary] = []
var _parlamalar: Array[Dictionary] = []
var gorsel: GokGorseli
## Yere yapışık çizimler (buz, yanık, krater): y = 0, y-sıralı Dunya'da herkesin altında (Dere gibi).
var _zemin := Node2D.new()
var _sonraki := 1.5
var _sayac := 0
static var _yildirim_kareleri: SpriteFrames


func _ready() -> void:
	z_index = 1
	if ad == "Kayan Yıldız Yağmuru":
		yaricap = meteor_yaricapi
		uyari_suresi = meteor_uyarisi
		dusman_hasari = meteor_dusman_hasari
	_zemin.name = "GokZemini"
	yonetici.icerik_ekle.call_deferred(_zemin)
	gorsel = GokGorseli.new()
	gorsel.ad = ad
	add_child(gorsel)
	match ad:
		"Yıldırım":
			for a in get_tree().get_nodes_in_group("agaclar"):
				(a as KayinAgaci).gizli = randi_range(1, 2)
		"Ülker'in Soğuğu":
			if yonetici.kam != null:
				yonetici.kam.kaygan_ivme = kaygan_ivme
			_buzlari_ser()
		"Yedi Kurt Koşusu":
			kisrak = TarafsizVarlik.new()
			kisrak.name = "GokKisragi"
			kisrak.tur = TarafsizVarlik.Tur.KISRAK
			kisrak.azami_can = kisrak_cani
			kisrak.hiz = 14.0
			kisrak.position = yonetici.dunyaya(Vector2(270, 240))
			kisrak.oldu.connect(_kisrak_dustu)
			yonetici.icerik_ekle.call_deferred(kisrak)


func _exit_tree() -> void:
	# Yeni oda kendi olayını çoktan kurduysa ona dokunma.
	if ad == "Ülker'in Soğuğu" and is_instance_valid(yonetici) and yonetici.gok_etkisi == self and is_instance_valid(yonetici.kam):
		yonetici.kam.kaygan_ivme = 0.0


## Oda yöneticisi her yeni düşmanda çağırır.
func dusmani_etkile(d: EnemyBase) -> void:
	if ad == "Ay Tutulması" and d.tur == Dusman.Tur.RUH:
		d.olay_hasar_carpani *= ruh_hasar_carpani
	elif ad == "Dolunay" and (d is KaraTilki or d is GokKurdu or d.kurt_soyu):
		d.hiz *= dolunay_hiz_carpani
	if d is GokKurdu:
		(d as GokKurdu).kisrak = kisrak if is_instance_valid(kisrak) else null


## Oda temizlenince verilen ek Kut (0: yok).
func oda_sonu_kutu() -> int:
	if ad == "Ay Tutulması":
		return tutulma_kutu
	if kisrak != null and is_instance_valid(kisrak) and not kisrak.olu:
		return kisrak_kutu
	return 0


func _kisrak_dustu(_v: TarafsizVarlik) -> void:
	yonetici.kat_hasar_carpani *= 1.15
	mesaj.emit("Kurtlar kısrağı yakaladı! Bu katta öfkeleri dinmeyecek.")


func _process(delta: float) -> void:
	for p in _parlamalar:
		p["kalan"] -= delta
	_parlamalar = _parlamalar.filter(func(p: Dictionary) -> bool: return p["kalan"] > 0.0)
	if ad == "Yıldırım" or ad == "Kayan Yıldız Yağmuru":
		if yonetici.savas_suruyor_mu():
			_sonraki -= delta
			if _sonraki <= 0.0:
				var ara := yildirim_araligi if ad == "Yıldırım" else meteor_araligi
				_sonraki = randf_range(ara.x, ara.y)
				_isaretle()
		else:
			for h in _isaretler:
				if h.has("meteor") and is_instance_valid(h["meteor"]):
					h["meteor"].queue_free()
			_isaretler.clear()
		for i in range(_isaretler.size() - 1, -1, -1):
			_isaretler[i]["kalan"] -= delta
			if ad != "Yıldırım" and _isaretler[i]["kalan"] < METEOR_DUSUSU:
				_meteoru_indir(_isaretler[i])
			if _isaretler[i]["kalan"] <= 0.0:
				var h := _isaretler[i]
				if h.has("meteor"):
					h["meteor"].queue_free()
				_isaretler.remove_at(i)
				_dusur(h["konum"], h["agac"])
	queue_redraw()


func _isaretle() -> void:
	_sayac += 1
	var agac: KayinAgaci = null
	if ad == "Yıldırım" and _sayac % 2 == 0:
		for a in get_tree().get_nodes_in_group("agaclar"):
			if (a as KayinAgaci).gizli > 0:
				agac = a
	var konum: Vector2
	if agac != null:
		konum = agac.global_position
	else:
		# Yarısı kamın çevresine, yarısı düşmanların üstüne.
		var hedef: Node2D = yonetici.kam
		var dusmanlar := get_tree().get_nodes_in_group("dusmanlar")
		if not dusmanlar.is_empty() and (_sayac % 4 < 2 or hedef == null):
			hedef = dusmanlar.pick_random()
		if hedef == null:
			return
		konum = hedef.global_position + Vector2(randf_range(-34, 34), randf_range(-22, 22))
	_isaretler.append({"konum": konum, "kalan": uyari_suresi, "agac": agac})


func _dusur(konum: Vector2, agac: Variant) -> void:
	if ad == "Yıldırım":
		_yildirim_ciz(konum)
		Ses.cal("yildirim")
	else:
		Ses.cal("yere_vurus")
		var p := _serit(PATLAMA, 11, 20.0, false)
		p.position = to_local(konum) + Vector2(0, -26)
		p.z_index = 50
		p.animation_finished.connect(p.queue_free)
	_iz_birak(konum, YANIK if ad == "Yıldırım" else KRATER)
	gorsel.carpma(1.0 if ad == "Yıldırım" else 0.35)
	_parlamalar.append({"konum": konum, "kalan": 0.25})
	for o in get_tree().get_nodes_in_group("oyuncu"):
		if _icinde(o.global_position, konum) and o.has_method("hasar_al"):
			o.hasar_al(kam_hasari, konum)
	for d in get_tree().get_nodes_in_group("dusmanlar"):
		if d is Dusman and not d.olu:
			if d is KizilAlbis and ad == "Yıldırım" and d.global_position.distance_to(konum) < 130.0:
				(d as KizilAlbis).aciga_cik(1.6)
			if _icinde(d.global_position, konum):
				d.hasar_al(dusman_hasari, konum)
	if agac != null and is_instance_valid(agac) and agac.gizli > 0:
		var n: int = agac.gizli
		agac.gizli = 0
		yonetici.gizlileri_cikar(konum, n)
		mesaj.emit("Yıldırım, ağaçta saklananları açığa çıkardı!")


## Yatay şerit dokudan oynayan sprite (bu düğümün çocuğu).
func _serit(doku: Texture2D, adet: int, hiz: float, dongu: bool) -> AnimatedSprite2D:
	var s := AnimatedSprite2D.new()
	s.sprite_frames = GokGorseli.serit_kareleri(doku, adet, hiz, dongu)
	s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(s)
	s.play()
	return s


func _meteoru_indir(h: Dictionary) -> void:
	if not h.has("meteor"):
		var s := _serit(METEOR, 8, 16.0, true)
		s.offset = Vector2(-24, -24)  # taşın ortası karenin (72, 72) noktasında
		s.z_index = 50
		h["meteor"] = s
	h["meteor"].position = to_local(h["konum"]) + (METEOR_YOLU * maxf(h["kalan"], 0.0) / METEOR_DUSUSU).round()


## Yerde kalan yanık / krater: bir süre durur, sonra söner.
func _iz_birak(konum: Vector2, doku: Texture2D) -> void:
	var s := Sprite2D.new()
	s.texture = doku
	s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	s.position = to_local(konum).round()
	_zemin.add_child(s)
	if not s.is_inside_tree():
		return  # oda kapanıyor
	var t := s.create_tween()
	t.tween_interval(IZ_OMRU)
	t.tween_property(s, "modulate:a", 0.0, 1.5)
	t.tween_callback(s.queue_free)


## Ülker'in Soğuğu: zeminde donmuş yerler (yalnızca görüntü; kayganlık her yerdedir). Çizim, haritanın
## kendi zemininin donmuş hâlidir ve haritayla birebir örtüşür.
func _buzlari_ser() -> void:
	var s := Sprite2D.new()
	s.texture = BUZLAR.pick_random()
	s.centered = false
	s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	s.modulate.a = 0.0
	_zemin.add_child(s)
	create_tween().tween_property(s, "modulate:a", 1.0, 1.8)


func _icinde(p: Vector2, merkez: Vector2) -> bool:
	var f := p - merkez
	return Vector2(f.x, f.y / 0.6).length() <= yaricap


static func yildirim_kareleri() -> SpriteFrames:
	if _yildirim_kareleri == null:
		_yildirim_kareleri = SpriteFrames.new()
		_yildirim_kareleri.set_animation_loop("default", false)
		_yildirim_kareleri.set_animation_speed("default", 36.0)
		for i in range(YILDIRIM_ILK, YILDIRIM_ILK + YILDIRIM_ADET):
			var a := AtlasTexture.new()
			a.atlas = YILDIRIM_DOKU
			@warning_ignore("integer_division")
			a.region = Rect2(Vector2(i % 11, i / 11) * Vector2(YILDIRIM_KARE), YILDIRIM_KARE)
			_yildirim_kareleri.add_frame("default", a)
	return _yildirim_kareleri


func _yildirim_ciz(konum: Vector2) -> void:
	var e := AnimatedSprite2D.new()
	e.sprite_frames = yildirim_kareleri()
	e.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	e.offset = Vector2(8, -98)  # şimşeğin dibi karenin 230. satırında
	e.position = to_local(konum)
	e.z_index = 50
	add_child(e)
	e.animation_finished.connect(e.queue_free)
	e.play()


func _draw() -> void:
	var renk := Color(0.65, 0.8, 1.0) if ad == "Yıldırım" else Color(1.0, 0.55, 0.2)
	for h in _isaretler:
		var p := 1.0 - clampf(h["kalan"] / uyari_suresi, 0.0, 1.0)
		var m := to_local(h["konum"])
		draw_set_transform(m, 0.0, Vector2(1.0, 0.6))
		draw_circle(Vector2.ZERO, yaricap * p, Color(renk, 0.28))
		draw_arc(Vector2.ZERO, yaricap, 0.0, TAU, 28, Color(renk, 0.5 + 0.5 * p), 2.0)
		draw_set_transform(Vector2.ZERO)
	for h in _parlamalar:
		draw_circle(to_local(h["konum"]), yaricap * 1.4 * (1.0 - h["kalan"] * 2.0), Color(renk.lightened(0.4), h["kalan"] * 2.0))
