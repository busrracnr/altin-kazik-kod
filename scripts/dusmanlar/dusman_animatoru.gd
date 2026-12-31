class_name DusmanAnimatoru
extends AnimatedSprite2D
## Düşman görselinin tek yöneticisi: durum (idle/walk/attack/hurt/special/death) + yön.
##
## SpriteFrames adlandırması: <durum>_<yön>, yön ∈ asagi · yukari · sag · sol.
## (scripts/araclar/kat1_kareleri_uret.gd üretir; meta: ayak_piksel, boy_piksel.)
##
## - idle ↔ walk geçişi hıza bağlı ve histerezisli: titreme yok.
## - Yön 4'lü; çapraz harekette eksen ancak belirgin bir farkla değişir.
## - Sağ/sol karesi olmayan sayfada (ör. Körmös) yön flip_h ile verilir. Ölçek (scale.x)
##   hiç çevrilmez: çarpışma şekli ve vuruş alanı etkilenmez.
## - Tek seferlik animasyonlar (attack, hurt, special) bitince (animation_finished ya da
##   güvenlik süresi) döngüye döner. tut() ile süresiz tutulur, birak() ile bırakılır.
## - Eksik animasyon: special → attack → walk → idle, death → hurt → idle zinciriyle
##   en yakın mevcut animasyon çalınır; hiçbir zaman olmayan bir ad oynatılmaz.

signal tek_seferlik_bitti(durum: String)

const YEDEKLER := {
	"special": "attack",
	"death": "hurt",
	"attack": "walk",
	"hurt": "idle",
	"crouch": "hurt",
	"walk": "idle",
	"idle": "walk",
}

## walk'a geçmek için gereken hız (px/sn) ve idle'a dönmek için altına inilmesi gereken hız.
@export var hareket_esigi := 14.0
@export var durma_esigi := 6.0
## Durma eşiğinin altında bu kadar kalınca idle'a geçilir (anlık duraksamalar yürüyüşü kesmez).
@export var durma_gecikmesi := 0.12
## Yön ekseni değişimi için baskın eksenin diğerinden ne kadar büyük olması gerektiği.
@export var eksen_histerezisi := 1.2
## walk animasyonunun normal hızda oynadığı yürüme hızı; daha hızlı koşu daha hızlı oynar.
@export var referans_hiz := 50.0

var yon := "asagi"
var yuruyor := false
## Çalan tek seferlik / tutulan durum ("" = döngü: idle/walk).
var kilit := ""
var _tutuluyor := false
var _kilit_kalan := 0.0
var _durma_sayac := 0.0
var _hiz_carpani := 1.0
var _cozulmus := {}


## kareler: üretilmiş SpriteFrames. yukseklik: ekranda ayaktan tepeye görünen boy (px).
func kur(kareler: SpriteFrames, yukseklik: float) -> void:
	sprite_frames = kareler
	_cozulmus.clear()
	centered = true
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var tuval := _tuval_boyu()
	var ayak: float = float(kareler.get_meta("ayak_piksel", tuval.y))
	var boy: float = maxf(float(kareler.get_meta("boy_piksel", tuval.y)), 1.0)
	var olcek := yukseklik / boy
	scale = Vector2(olcek, olcek)
	# Ayaklar düğümün orijininde dursun (y_sort ve gölge hizası).
	offset = Vector2(0.0, -(ayak - tuval.y * 0.5))
	if not animation_finished.is_connected(_on_animasyon_bitti):
		animation_finished.connect(_on_animasyon_bitti)
	kilit = ""
	_tutuluyor = false
	_oynat("walk" if yuruyor else "idle", true)


## Her fizik karesinde: hız vektörü ve (dururken) bakılacak yön.
func guncelle(hiz: Vector2, delta: float, bakis := Vector2.ZERO) -> void:
	var h := hiz.length()
	if yuruyor:
		if h < durma_esigi:
			_durma_sayac += delta
			if _durma_sayac >= durma_gecikmesi:
				yuruyor = false
		else:
			_durma_sayac = 0.0
	elif h > hareket_esigi:
		yuruyor = true
		_durma_sayac = 0.0
	var bakilan := hiz if h > durma_esigi else bakis
	if bakilan != Vector2.ZERO:
		yone_bak(bakilan)
	if kilit != "" and not _tutuluyor and _kilit_kalan > 0.0:
		_kilit_kalan -= delta
		if _kilit_kalan <= 0.0:
			_kilidi_ac()
	if kilit == "":
		var durum := "walk" if yuruyor else "idle"
		_oynat(durum)
		speed_scale = clampf(h / maxf(referans_hiz, 1.0), 0.7, 2.6) if yuruyor else 1.0
	else:
		_oynat(kilit)


## Yönü bir vektöre göre seçer (4 yön, eksen histerezisli).
func yone_bak(v: Vector2) -> void:
	if v == Vector2.ZERO:
		return
	var yatay := yon == "sag" or yon == "sol"
	var ax := absf(v.x)
	var ay := absf(v.y)
	if ax > ay * eksen_histerezisi:
		yatay = true
	elif ay > ax * eksen_histerezisi:
		yatay = false
	var yeni: String
	if yatay:
		yeni = "sag" if v.x > 0.0 else "sol"
		if is_zero_approx(v.x):
			yeni = yon if yon == "sag" or yon == "sol" else "sag"
	else:
		yeni = "asagi" if v.y > 0.0 else "yukari"
		if is_zero_approx(v.y):
			yeni = yon if yon == "asagi" or yon == "yukari" else "asagi"
	if yeni != yon:
		yon = yeni
		_oynat(kilit if kilit != "" else ("walk" if yuruyor else "idle"))


## Tek seferlik animasyon (attack / hurt / special). sure > 0: en az bu kadar kilitli kalır;
## sure <= 0: animasyon bitene kadar. Tutulan bir durum varsa (death dışında) yok sayılır.
func oyna(durum: String, sure := -1.0, hiz_carpani := 1.0) -> void:
	if _tutuluyor and durum != "death":
		return
	if kilit == "death":
		return
	kilit = durum
	_hiz_carpani = hiz_carpani
	_kilit_kalan = sure if sure > 0.0 else _animasyon_suresi(_coz(durum)) + 0.05
	_oynat(durum, true)


## Durumu süresiz tutar (sersemleme, saplanma, büyü hazırlığı, yere çökme). Tek seferlik
## animasyon sonunda son karede bekler.
func tut(durum: String, hiz_carpani := 1.0) -> void:
	if kilit == "death":
		return
	var yeniden := kilit != durum
	kilit = durum
	_tutuluyor = true
	_hiz_carpani = hiz_carpani
	_oynat(durum, yeniden)


func birak() -> void:
	if not _tutuluyor:
		return
	_tutuluyor = false
	_kilidi_ac()


func tutuluyor_mu() -> bool:
	return _tutuluyor


## O an çalan SpriteFrames animasyonunun durumu (ör. "walk_sag" → "walk").
func calan_durum() -> String:
	return String(animation).get_slice("_", 0)


func _kilidi_ac() -> void:
	if kilit == "death":
		return
	var eski := kilit
	kilit = ""
	_kilit_kalan = 0.0
	_hiz_carpani = 1.0
	_oynat("walk" if yuruyor else "idle", true)
	if eski != "":
		tek_seferlik_bitti.emit(eski)


func _on_animasyon_bitti() -> void:
	# Döngüsüz animasyon bitti: tutulmuyorsa döngüye dön; tutuluyorsa son karede kal.
	if kilit != "" and not _tutuluyor and kilit != "death":
		_kilidi_ac()


## Durum + yön için oynatılacak animasyon adını bulur, flip_h'ı ayarlar, gerekirse oynatır.
func _oynat(durum: String, bastan := false) -> void:
	if sprite_frames == null:
		return
	var cozum: Array = _coz(durum)
	var ad: String = cozum[0]
	if ad == "":
		return
	flip_h = cozum[1]
	if kilit != "":
		speed_scale = _hiz_carpani
	if bastan or animation != StringName(ad):
		var kare_ilerleme := frame_progress
		var eski_kare := frame
		var ayni_durum := String(animation).get_slice("_", 0) == ad.get_slice("_", 0)
		play(StringName(ad))
		# Yürürken yön değişiminde adım kaldığı yerden sürsün (kare atlaması olmasın).
		if not bastan and ayni_durum and eski_kare < sprite_frames.get_frame_count(StringName(ad)):
			set_frame_and_progress(eski_kare, kare_ilerleme)


## [ad, flip_h]. Önbellekli.
func _coz(durum: String) -> Array:
	var anahtar := durum + "|" + yon
	if _cozulmus.has(anahtar):
		return _cozulmus[anahtar]
	var sonuc := ["", false]
	var d := durum
	var gorulen := {}
	while d != "" and not gorulen.has(d):
		gorulen[d] = true
		var bulunan := _yonlu_ad(d)
		if bulunan[0] != "":
			sonuc = bulunan
			break
		d = YEDEKLER.get(d, "")
	if sonuc[0] == "":
		var adlar := sprite_frames.get_animation_names()
		for a in adlar:
			if sprite_frames.get_frame_count(a) > 0:
				sonuc = [String(a), false]
				break
	_cozulmus[anahtar] = sonuc
	return sonuc


func _yonlu_ad(durum: String) -> Array:
	var aday := "%s_%s" % [durum, yon]
	if _var_mi(aday):
		return [aday, false]
	if yon == "sag" or yon == "sol":
		var karsi := "%s_%s" % [durum, "sol" if yon == "sag" else "sag"]
		if _var_mi(karsi):
			return [karsi, true]
		# Yan karesi olmayan sayfa: ön yüzü yöne göre çevir (sol = ayna).
		if _var_mi(durum + "_asagi"):
			return [durum + "_asagi", yon == "sol"]
	if yon == "yukari" and _var_mi(durum + "_asagi"):
		return [durum + "_asagi", false]
	if _var_mi(durum):
		return [durum, yon == "sol"]
	return ["", false]


func _var_mi(ad: String) -> bool:
	return sprite_frames.has_animation(ad) and sprite_frames.get_frame_count(ad) > 0


func _animasyon_suresi(cozum: Array) -> float:
	var ad: String = cozum[0]
	if ad == "" or sprite_frames.get_animation_loop(ad):
		return 0.3
	var fps := maxf(sprite_frames.get_animation_speed(ad), 0.1)
	return sprite_frames.get_frame_count(ad) / (fps * maxf(_hiz_carpani, 0.05))


func _tuval_boyu() -> Vector2:
	for a in sprite_frames.get_animation_names():
		if sprite_frames.get_frame_count(a) > 0:
			var t := sprite_frames.get_frame_texture(a, 0)
			if t != null:
				return t.get_size()
	return Vector2(1, 1)
