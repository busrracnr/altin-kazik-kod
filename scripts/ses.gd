class_name Ses
extends Node
## Kısa ses efektleri. Her yerden Ses.cal("isabet") ile çalınır; SesEfektleri autoload'u oynatır.
## Ses düzeyini menüdeki "Ana Ses Seviyesi" (Master) belirler. Bütün düğmeler kendiliğinden ses çıkarır.

## Kaynak dosyaların hepsi aynı tepe düzeyindedir; oyundaki denge buradaki dB değerleridir.
## Ayarlardaki efekt düzeyi (ayarlar.gd verir).
static var duzey_db := 0.0

const DUZEY := {
	"savur": -13.0, "isabet": -7.0, "yara": -4.0, "kam_olum": -4.0,
	"dusman_olum": -9.0, "hirlama": -15.0, "boss_gel": -9.0, "boss_olum": -8.0,
	"yere_vurus": -7.0, "yildirim": -9.0, "kafes": -7.0, "kus": -11.0,
	"kut": -14.0, "can": -11.0, "esya": -6.0, "isik_son": -9.0,
	"kapi": -15.0, "oda_temiz": -7.0, "dugme": -9.0, "adim": -20.0,
}
## Aynı ses bu süreden (ms) sık çalınmaz: kalabalık savaşta üst üste binip patlamasın.
const ARALIK := {"hirlama": 450, "kut": 60, "yildirim": 180, "adim": 200, "yere_vurus": 120, "oda_temiz": 1000}
const VARSAYILAN_ARALIK := 50
## Hep aynı tınlamasın diye sık duyulan seslerin perdesi az oynar.
const OYNAK := ["savur", "isabet", "yara", "dusman_olum", "hirlama", "kut", "adim", "yere_vurus", "yildirim"]
const OYNATICI_SAYISI := 14

static var _ornek: Ses

var _oynaticilar: Array[AudioStreamPlayer] = []
var _sesler := {}
var _son := {}
var _saat := 0.0  # ms; ağır çekimden etkilenmez


static func cal(ad: String, perde := 1.0) -> void:
	if is_instance_valid(_ornek):
		_ornek._cal(ad, perde)


func _enter_tree() -> void:
	_ornek = self
	process_mode = Node.PROCESS_MODE_ALWAYS  # seçim ekranı oyunu durdururken de çalsın
	get_tree().node_added.connect(_dugum_eklendi)


func _ready() -> void:
	for ad: String in DUZEY:
		_sesler[ad] = load("res://assets/sesler/%s.wav" % ad)
	for i in OYNATICI_SAYISI:
		var o := AudioStreamPlayer.new()
		o.bus = &"Master"
		add_child(o)
		_oynaticilar.append(o)


func _process(delta: float) -> void:
	_saat += delta * 1000.0 / maxf(Engine.time_scale, 0.01)


func _dugum_eklendi(n: Node) -> void:
	if n is BaseButton and not n.pressed.is_connected(_dugme_sesi):
		n.pressed.connect(_dugme_sesi)


func _dugme_sesi() -> void:
	_cal("dugme", 1.0)


## Çaldıysa true döner.
func _cal(ad: String, perde: float) -> bool:
	var ses: AudioStream = _sesler.get(ad)
	if ses == null:
		return false
	if _saat - float(_son.get(ad, -10000.0)) < float(ARALIK.get(ad, VARSAYILAN_ARALIK)):
		return false
	var o := _siradaki_oynatici()
	_son[ad] = _saat
	o.stream = ses
	o.volume_db = DUZEY[ad] + duzey_db
	o.pitch_scale = perde * (randf_range(0.92, 1.08) if ad in OYNAK else 1.0)
	o.play()
	return true


## Boş oynatıcı; hepsi doluysa en eski başlayan (dizinin başı) yerini verir.
func _siradaki_oynatici() -> AudioStreamPlayer:
	var secilen := _oynaticilar[0]
	for o in _oynaticilar:
		if not o.playing:
			secilen = o
			break
	_oynaticilar.erase(secilen)
	_oynaticilar.append(secilen)
	return secilen
