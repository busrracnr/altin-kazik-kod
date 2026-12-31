class_name KamOyuncu
extends CharacterBody2D
## Erkek ve Kadın Kam'ın ortak oyuncu tarafı: "oyuncu" grubu, hasar alma,
## Kut toplama, Kargı vuruşu ve etkileşim. Hareket ve animasyon alt sınıflarda kalır;
## alt sınıflar yön girdisini _hareket_girdisi() ile okur (ters kontrol / yakalanma burada).
##
## Hasar sözleşmesi (SCRUM-23/25): oyuncu da düşman da hasarı hasar_al() ile alır.
## Can ve Kut OyunVerisi autoload'unda tutulur; sahne değişse de korunur.

signal hasar_aldi(miktar: int, kalan_can: int)
signal kut_toplandi(miktar: int, toplam: int)
signal oldu
## Kam bir düşmanı öldürdüğünde (Kafatası Kadeh gibi eşyalar için).
signal dusman_oldurdu(dusman: Node)
## Kara Albıs darbesi: sahne ekranı karartır.
signal kabus_basladi(sure: float)
## Can bitti; ölüm efekti başladı (oldu, efekt bitince gelir).
signal olum_basladi
## Gecikmeli vuruş hasar karesinde en az bir hedefe değdi.
signal vurus_isabet_etti(isabet: int)

## Kapalıyken (ör. Oba haritası) vuruş ve etkileşim girdisi dinlenmez.
@export var savas_acik := false
## Ana silah: Oğuz'un Demir Kargısı (tasarım dokümanı, Bölüm 4.2).
@export var silah_adi := "Oğuz'un Demir Kargısı"
@export var vurus_hasari := 3
@export var vurus_menzili := 30.0
@export var vurus_bekleme := 0.35
## Darbe sonrası yeni hasar almadığı süre (sn).
@export var dokunulmazlik_suresi := 0.8
## Can yanma_esigi'nin altına yeni düştüğünde verilen daha uzun süre (sn): ateş görülsün,
## kaçmaya vakit kalsın.
@export var kritik_dokunulmazlik_suresi := 1.4
## Öldüğü odaya dönünce hasar almadığı süre (sn).
@export var dirilis_dokunulmazligi := 2.0
@export var geri_itilme_mesafesi := 8.0
@export var silah_malzemesi: Dusman.Malzeme = Dusman.Malzeme.DEMIR
@export var etkilesim_menzili := 34.0

@export_group("Savaş görselleri")
## Vuruşun hasar verdiği ilk kare (kargı ileri uzanırken; 0'dan sayılır).
@export var vurus_aktif_kare := 3
## Can azami canın bu oranına ya da altına inince kamın üstünde ateş (burning) döner.
@export_range(0.0, 1.0) var yanma_esigi := 0.30
## Ölümde kısa ağır çekim: hız çarpanı ve gerçek süre (sn). 0 süre kapatır.
@export var olum_agir_cekim := 0.45
@export var olum_agir_cekim_suresi := 0.35
@export_group("")
## Deneme (SCRUM-32): PixelLab ile çizilen sekiz yönlü kam. Kapatınca eski görsele döner.
@export var sekiz_yonlu := true

## Açı sırası: sağdan başlar, saat yönünde 45 derece artar (ekranda y aşağı).
const YONLER: Array[String] = ["dogu", "guneydogu", "guney", "guneybati", "bati", "kuzeybati", "kuzey", "kuzeydogu"]
var _yon_adi := "guney"

var olu := false
## Koşu tozu (ayak tabanında).
var toz: KosuTozu
var _vurus_kalan := 0.0
var _dokunulmaz_kalan := 0.0
## Düşman vuruşlarının henüz 1 cana ulaşmamış kesri.
var _hasar_kesri := 0.0
var _vurus_efekti := 0.0
## Üçlü dizi: iki hafif vuruş, sonra ağır bir bitiriş. Ara uzarsa baştan başlar.
const KOMBO_HASARI: Array[float] = [1.0, 1.0, 1.8]
const KOMBO_ARASI := 0.45
const BITIRIS_BEKLEME := 1.9
## Kargı, vurus_menzili'nden bu kadar ileri uzanır (yalnız öne vurduğu için).
const KARGI_PAYI := 10.0
const ATILMA_SURESI := 0.16
const ATILMA_HIZI := 430.0
const ATILMA_BEKLEME := 0.9
const KACINMA_SURESI := 0.32
var _kombo := 0
var _kombo_kalan := 0.0
var _vurus_toplam := 0.35
var _kargi_yonu := Vector2.RIGHT
var _atilma_kalan := 0.0
var _atilma_bekleme := 0.0
var _kacinma_kalan := 0.0
var _atilma_yonu := Vector2.RIGHT
var _hayalet_kalan := 0.0
var _icinden_gecilen: Array[Node] = []
## İsabet anında kamın ve düşmanın kısacık donması (sn).
var _donma := 0.0
var _sarsinti := 0.0
## Yeni Ay: atıldıktan sonra ilk vuruşun iki kat vurduğu süre.
var _pusu_kalan := 0.0
## Eşya ve yıldızların dövüşe kattıkları; yalnız savaş sahnesinde.
var etkiler: SavasEtkileri
## Sarı Albıs büyüsü: kalan süre boyunca yön girdisi ters.
var _ters_kalan := 0.0
## Kızıl Albıs yakalaması: kalan süre boyunca kam yürüyemez.
var _yakali_kalan := 0.0
## Kara Albıs kâbusu: ekranın karanlık kaldığı süre.
var _kabus_kalan := 0.0
## Etkilerin verildiği andaki süreleri (ekrandaki sayaç için).
var _ters_toplam := 0.0
## Kan Yağmuru Ruhu'nun lekesi: kalan süre boyunca KANAMA_ARALIGI'nda bir 1 can gider.
const KANAMA_ARALIGI := 1.5
var _kanama_kalan := 0.0
var _kanama_toplam := 0.0
var _yakali_toplam := 0.0
var _kabus_toplam := 0.0
## Derenin içinde mi (Dere ayarlar)?
var suda := false
## Ateş suda söndü: can eşiğin üstüne çıkana dek yeniden yanmaz.
var _ates_sondu := false
var _sondu_yazisi := 0.0
## Vuruş başladı, hasar karesi gelene kadar kalan süre (< 0: bekleyen vuruş yok).
var _hasar_kalan := -1.0
var _vurus_gorseli: AnimatedSprite2D
var _yanma: SayfaEfekti
var _guclenme: SayfaEfekti
var _agir_cekimde := false
## Savaş sahnesinde efekt kareleri baştan yüklenip tutulur (ilk vuruşta takılma olmasın).
var _efekt_kareleri: Array[SpriteFrames] = []
## Kamın görünen boyu: (üst, alt) yerel y; ilk ihtiyaçta ölçülür.
var _gorsel_olcu := Vector2.ZERO


const ADIM_ARASI := 34.0
var _adim_yolu := 0.0


func _enter_tree() -> void:
	add_to_group("oyuncu")


func _ready() -> void:
	# Kuşbakışı oyunda zemin yoktur: değdiği gövde "hareketli zemin" sayılıp onu sürüklemesin.
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	wall_min_slide_angle = 0.0
	if sekiz_yonlu:
		_yeni_gorseli_kur()
	toz = KosuTozu.ekle(self, Vector2(0.0, -1.0))
	if savas_acik:
		add_child(DurumYazisi.new())
		etkiler = SavasEtkileri.new()
		etkiler.name = "Etkiler"
		add_child(etkiler)
		_carpisma_sekli_garantile()
		_savas_gorsellerini_hazirla.call_deferred()
	var veri := _oyun_verisi()
	if veri != null:
		if veri.has_signal("can_degisti"):
			veri.can_degisti.connect(_can_durumu)
		for sinyal in ["kut_harcandi", "yetenek_kazanildi", "esya_kazanildi"]:
			if veri.has_signal(sinyal):
				veri.connect(sinyal, _guclenme_sinyali)
	_can_durumu.call_deferred()


func _exit_tree() -> void:
	# Ağır çekimdeyken sahne değişirse oyun yavaş kalmasın.
	if _agir_cekimde:
		Engine.time_scale = 1.0
		_agir_cekimde = false


## Alt sınıflar kendi cinsiyetinin vuruş karelerini verir (attack_right / attack_left).
func _vurus_kareleri_yolu() -> String:
	return ""


## Sekiz yönlü kareler: hareket (dur_/yuru_<yön>) ve vuruş (vurus_<yön>). Boşsa eski görsel kalır.
func _yeni_hareket_yolu() -> String:
	return ""


func _yeni_vurus_yolu() -> String:
	return ""


## Yeni sprite 1:1 çizilir (ölçek 1). Ayak, eski sprite'ın ayağıyla aynı yere basar ki
## doğum noktaları, çarpışma ve efektler değişmesin.
func _yeni_gorseli_kur() -> void:
	var g := _hareket_gorseli()
	var kareler: SpriteFrames = null
	var vurus: SpriteFrames = null
	if ResourceLoader.exists(_yeni_hareket_yolu()) and ResourceLoader.exists(_yeni_vurus_yolu()):
		kareler = load(_yeni_hareket_yolu()) as SpriteFrames
		vurus = load(_yeni_vurus_yolu()) as SpriteFrames
	if g == null or kareler == null or vurus == null:
		sekiz_yonlu = false
		return
	var ayak_y := roundf(IyilesmeEfekti.gorsel_araligi(self).y)
	var ayak: Vector2 = vurus.get_meta("ayak")
	g.sprite_frames = kareler
	g.speed_scale = 1.0
	g.scale = Vector2.ONE
	g.flip_h = false
	g.offset = Vector2.ZERO
	var boyut := kareler.get_frame_texture("dur_guney", 0).get_size()
	g.position = Vector2(roundf(g.position.x), ayak_y + boyut.y * 0.5 - ayak.y)
	g.play("dur_guney")
	# Boy bir kez ölçülür: yön değişince vuruş sprite'ının ölçeği oynamasın.
	_gorsel_olcu = Vector2(ayak_y - float(vurus.get_meta("boy_piksel")), ayak_y)


## yon: izometrik ezilmeden önceki girdi. Yürürken yön değişirse adım baştan başlamaz.
func _sekiz_yonlu_oynat(yon: Vector2) -> void:
	var g := _hareket_gorseli()
	if yon != Vector2.ZERO:
		_yon_adi = YONLER[posmod(roundi(yon.angle() / (PI / 4.0)), 8)]
	var ad := ("yuru_" if velocity != Vector2.ZERO and yon != Vector2.ZERO else "dur_") + _yon_adi
	if g.animation != ad:
		var kare := g.frame if ad.begins_with("yuru_") and String(g.animation).begins_with("yuru_") else 0
		g.play(ad)
		g.frame = kare


## Alt sınıfın yürüme sprite'ı (sahnelerde adı AnimatedSprite2D).
func _hareket_gorseli() -> AnimatedSprite2D:
	return get_node_or_null("AnimatedSprite2D") as AnimatedSprite2D


## Kut ve düşmanlar kamı çarpışma şekliyle algılar. Sahnedeki CollisionShape2D'nin
## şekli boşsa (Kadın Kam'da öyle) savaş sahnesinde küçük bir daire verilir;
## Oba haritasındaki davranış değişmesin diye yalnızca savas_acik iken yapılır.
func _carpisma_sekli_garantile() -> void:
	for c in get_children():
		if c is CollisionShape2D and (c as CollisionShape2D).shape != null:
			return
	var sekil := get_node_or_null("CollisionShape2D") as CollisionShape2D
	if sekil == null:
		sekil = CollisionShape2D.new()
		sekil.name = "CollisionShape2D"
		add_child(sekil)
	var daire := CircleShape2D.new()
	daire.radius = 8.0
	sekil.shape = daire


## Ülker'in Soğuğu: 0'dan büyükse zemin kaygandır; hız bu ivmeyle (piksel/sn²) değişir.
var kaygan_ivme := 0.0
## Zeminin hız çarpanı (dere içinde < 1). Dere ayarlar.
var zemin_carpani := 1.0


## Alt sınıflar istedikleri hızı buradan geçirir.
func zemin_hizi(istenen: Vector2, delta: float) -> Vector2:
	if _atilma_kalan > 0.0:
		return _atilma_yonu * ATILMA_HIZI * maxf(zemin_carpani, 0.7)
	if _donma > 0.0:
		return Vector2.ZERO
	istenen *= zemin_carpani
	if savas_acik and GokGucleri.ay(_oyun_verisi()) == GokGucleri.Ay.HILAL:
		istenen *= GokGucleri.hilal_hizi(_oyun_verisi())
	if vuruyor_mu():
		istenen *= 0.45  # vururken ayağı yere basar
	return istenen if kaygan_ivme <= 0.0 else velocity.move_toward(istenen, kaygan_ivme * delta)


## Panel (Yazgı Kartı, seçim ekranı) açıkken ya da kapı efekti ekranı örterken kam yürümez ve
## vurmaz. Kilit saklanmaz, her seferinde bakılır: panel kapanınca ya da sahneden çıkınca kalkar.
func girdi_kilitli() -> bool:
	if olu or not is_inside_tree():
		return true
	if GecisEfekti.girdi_kapali_mi(get_tree()):
		return true
	for p in get_tree().get_nodes_in_group("girdi_kilidi"):
		if p.has_method("acik_mi") and p.acik_mi():
			return true
	return false


## Alt sınıfların hareket girdisi. Ters kontrol ve yakalanma etkilerini uygular.
func _hareket_girdisi() -> Vector2:
	if _yakali_kalan > 0.0 or girdi_kilitli():
		return Vector2.ZERO
	# W, A, S, D (move_*) ve ok tuşları / gamepad (ui_*) birlikte çalışır.
	var yon := (Input.get_vector("move_left", "move_right", "move_up", "move_down")
			+ Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")).limit_length(1.0)
	if _ters_kalan > 0.0:
		yon = -yon
	return yon


func _process(delta: float) -> void:
	_atilmayi_isle(delta)
	_sarsintiyi_isle(delta)
	if _donma > 0.0:
		_donma -= delta
	if _vurus_gorseli != null:
		_vurus_gorseli.speed_scale = 0.0 if _donma > 0.0 else 1.0
	if _hasar_kalan >= 0.0:
		_hasar_kalan -= delta
		if _hasar_kalan < 0.0:
			_vurusu_uygula()
	if _vurus_gorseli != null and _vurus_gorseli.visible:
		var g := _hareket_gorseli()
		if g != null:
			g.visible = false  # alt sınıf her karede oynatsa da vuruş görünsün
	var isaret_cizili := _vurus_efekti > 0.0 or _ters_kalan > 0.0 or _yakali_kalan > 0.0
	_vurus_kalan = maxf(_vurus_kalan - delta, 0.0)
	_dokunulmaz_kalan = maxf(_dokunulmaz_kalan - delta, 0.0)
	_ters_kalan = maxf(_ters_kalan - delta, 0.0)
	_yakali_kalan = maxf(_yakali_kalan - delta, 0.0)
	_kabus_kalan = maxf(_kabus_kalan - delta, 0.0)
	_kanamayi_isle(delta)
	_adim_sesi(delta)
	_sondu_yazisi = maxf(_sondu_yazisi - delta, 0.0)
	if _vurus_efekti > 0.0:
		_vurus_efekti = maxf(_vurus_efekti - delta, 0.0)
	if isaret_cizili:  # süre bittiği karede de: halka ekranda kalmasın
		queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	if not savas_acik or girdi_kilitli():
		return
	var vur_mu := false
	# Dokunmadan türeyen fare olayı vuruş sayılmaz: telefonda VUR düğmesi var.
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT and event.device != InputEvent.DEVICE_ID_EMULATION:
		vur_mu = true
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_RIGHT:
		atil()
		get_viewport().set_input_as_handled()
		return
	elif event is InputEventKey and event.pressed and not event.echo:
		if event.physical_keycode == KEY_SPACE:
			vur_mu = true
		elif event.physical_keycode == KEY_SHIFT:
			atil()
			get_viewport().set_input_as_handled()
			return
		elif event.physical_keycode == KEY_E:
			etkiles()
			get_viewport().set_input_as_handled()
			return
	if vur_mu:
		vur()
		get_viewport().set_input_as_handled()


## Kargının bu düşmana vereceği hasar (silah çarpanı + run bonusları).
func hasar_hesapla(hedef: Node) -> int:
	var taban := float(vurus_hasari)
	var veri := _oyun_verisi()
	if veri != null and "hasar_bonusu" in veri:
		taban = (taban + veri.hasar_bonusu) * veri.hasar_carpani
	if veri != null and veri.has_method("terazi_hasar_carpani"):
		taban *= veri.terazi_hasar_carpani()
	var carpan := 1.0
	if hedef.has_method("silah_carpani"):
		carpan = hedef.silah_carpani(silah_malzemesi)
	if etkiler != null and hedef is Dusman:
		carpan *= etkiler.carpan(hedef)
	return maxi(roundi(taban * carpan), 1)


## Kargı vuruşunu başlatır: baktığı yöne attack_left/right oynar, hasar kargının
## ileri uzandığı karede (vurus_aktif_kare) verilir. Vuruş kareleri yoksa hasar hemen
## verilir. Dönüş: hemen verilen hasarda isabet sayısı, gecikmeli vuruşta 0
## (isabet, hasar karesinde vurus_isabet_etti ile duyurulur).
func vur() -> int:
	if olu or _vurus_kalan > 0.0 or _atilma_kalan > 0.0:
		return 0
	_kargi_yonunu_sec()
	_kombo = _kombo % KOMBO_HASARI.size() + 1 if _kombo_kalan > 0.0 else 1
	_vurus_toplam = vurus_bekleme * (BITIRIS_BEKLEME if bitiris_mi() else 1.0)
	_vurus_kalan = _vurus_toplam
	_kombo_kalan = _vurus_toplam + KOMBO_ARASI
	_vurus_efekti = 0.15
	Ses.cal("savur", 0.8 if bitiris_mi() else 1.0 + 0.08 * (_kombo - 1))
	var gecikme := _vurus_gorselini_oynat()
	queue_redraw()
	if gecikme <= 0.0:
		return _vurusu_uygula()
	_hasar_kalan = gecikme
	return 0


## Üç vuruşluk dizinin sonuncusu mu: ağırdır, sersemletir, ardından kam bir an açık kalır.
func bitiris_mi() -> bool:
	return _kombo == KOMBO_HASARI.size()


## Hasar karesi: kargının önündeki düşmanlara ve tarafsız varlıklara vurur, temas noktasında
## vuruş efekti çıkar. Arkadakilere değmez. Kaç hedefe isabet ettiğini döndürür.
func _vurusu_uygula() -> int:
	_hasar_kalan = -1.0
	if olu:
		return 0
	var agir := bitiris_mi()
	var veri := _oyun_verisi()
	var pusu := _pusu_kalan > 0.0 and GokGucleri.ay(veri) == GokGucleri.Ay.YENI
	if get_parent() != null:
		KargiIzi.cikar(get_parent(), position + Vector2(0.0, _olcu().y - _boy() * 0.38), _kargi_yonu, _kargi_erimi(), agir)
		if agir and etkiler != null:
			for aci in etkiler.ek_izler():
				KargiIzi.cikar(get_parent(), position + Vector2(0.0, _olcu().y - _boy() * 0.38), _kargi_yonu.rotated(aci), _kargi_erimi() * 0.9, false)
	var isabet := 0
	var hedefler: Array[Dusman] = []
	for d in get_tree().get_nodes_in_group("dusmanlar"):
		if d is Dusman and not d.olu and kargi_deger_mi(d, d.vurulma_payi() if d is EnemyBase else 0.0):
			var once: int = d.can
			var kritik := pusu or randf() < GokGucleri.kritik_ihtimali(veri)
			d.hasar_al(maxi(roundi(hasar_hesapla(d) * KOMBO_HASARI[_kombo - 1] * (GokGucleri.pusu_carpani(veri) if pusu else GokGucleri.KRITIK_CARPANI if kritik else 1.0)), 1), global_position)
			if d.can < once:
				_yildiz_gucu(d, veri)
				hedefler.append(d)
				if etkiler != null:
					etkiler.vurdu(d)
			d.darbe_hissi(_kargi_yonu, agir)
			_vurus_efekti_cikar(d)
			if d.can < once and get_parent() != null:
				var boy: float = d.gorunen_boy() if d.has_method("gorunen_boy") else 30.0
				HasarYazisi.cikar(get_parent(), d.position + Vector2(0, -boy * 0.8), once - d.can, agir or kritik, signf(_kargi_yonu.x), Color(1.0, 0.45, 0.35) if kritik else Color.TRANSPARENT, "!" if kritik else "")
			isabet += 1
			if d.olu:
				if randf() < GokGucleri.pay(veri, "Üç Maral"):
					_atilma_bekleme = 0.0
				dusman_oldurdu.emit(d)
	for t in get_tree().get_nodes_in_group("tarafsizlar"):
		if t is Node2D and t.has_method("kamdan_darbe") and kargi_deger_mi(t, 4.0):
			t.kamdan_darbe(hasar_hesapla(t), silah_malzemesi, global_position)
			_vurus_efekti_cikar(t)
			isabet += 1
	for c in get_tree().get_nodes_in_group("kesilebilir"):
		if c is Cali and kargi_deger_mi(c, c.taban_yaricapi) and c.hasar_al(1, global_position):
			_vurus_efekti_cikar(c)
			isabet += 1
	if isabet > 0:
		_pusu_kalan = 0.0
		Ses.cal("isabet", 0.8 if agir else 1.0)
		_donma = 0.1 if agir else 0.05
		sarsil(5.0 if agir else 2.0)
		vurus_isabet_etti.emit(isabet)
	if etkiler != null:
		etkiler.vurus_bitti(hedefler, agir)
	return isabet


## Takımyıldızın vuruşa kattığı güç: Merküt yakar, Ülker dondurur (boss donmaz).
func _yildiz_gucu(d: Dusman, veri: Node) -> void:
	if randf() < GokGucleri.YAKMA_IHTIMALI * GokGucleri.pay(veri, "Merküt"):
		d.yak(GokGucleri.yanma_adedi(veri), maxi(roundi(vurus_hasari * 0.34), 1))
	if d is EnemyBase and not d.olu and d.azami_can < Dusman.DEV_CANI and randf() < GokGucleri.DONMA_IHTIMALI * GokGucleri.pay(veri, "Ülker"):
		d.sersemlet(GokGucleri.DONMA_SURESI)
		BuzKalibi.ekle(d, GokGucleri.DONMA_SURESI)


# ---------------------------------------------------------------- yön, atılma, vuruş hissi

func _kargi_erimi() -> float:
	return vurus_menzili + KARGI_PAYI + (8.0 if bitiris_mi() else 0.0) + (etkiler.erim_payi() if etkiler != null else 0.0)


## Kargının uzandığı şerit bu düğüme değiyor mu? pay: gövdesinin genişliği.
func kargi_deger_mi(n: Node2D, pay := 0.0) -> bool:
	var f := n.global_position - global_position
	var ileri := f.dot(_kargi_yonu)
	if bitiris_mi() and etkiler != null and etkiler.genis_deger_mi(f, _kargi_yonu, _kargi_erimi() + pay):
		return true
	return ileri > -2.0 and ileri <= _kargi_erimi() + pay and absf(f.cross(_kargi_yonu)) <= 12.0 + pay + maxf(ileri, 0.0) * 0.45


## Kamın baktığı yön (ekranda, birim vektör).
func bakis_vektoru() -> Vector2:
	if not sekiz_yonlu:
		return Vector2.LEFT if sola_bakiyor_mu() else Vector2.RIGHT
	var v := Vector2.from_angle(YONLER.find(_yon_adi) * PI / 4.0)
	return Vector2(v.x, v.y * 0.65).normalized()


## Kamı ekrandaki bu yöne çevirir.
func yone_bak(yon: Vector2) -> void:
	if yon == Vector2.ZERO:
		return
	if sekiz_yonlu:
		_yon_adi = YONLER[posmod(roundi(Vector2(yon.x, yon.y / 0.65).angle() / (PI / 4.0)), 8)]
	else:
		bak(yon.x < 0.0)
	_kargi_yonu = bakis_vektoru()


## Vuruş nereye gider? Yön basılıysa oraya, değilse baktığı yere. O yönün önündeki en yakın hedefe
## hafifçe döner; arkasındakine dönmez, oyuncu önce kamı çevirmelidir.
func _kargi_yonunu_sec() -> void:
	var girdi := _hareket_girdisi()
	var sinir := deg_to_rad(80.0)
	if girdi != Vector2.ZERO:
		yone_bak(Vector2(girdi.x, girdi.y * 0.65))
		sinir = deg_to_rad(50.0)
	elif _yakali_kalan > 0.0:
		sinir = PI  # tutulmuşken dönemez: kendisini tutana vurur
	_kargi_yonu = bakis_vektoru()
	var en_iyi := Vector2.ZERO
	var en_kisa := INF
	for g in ["dusmanlar", "tarafsizlar", "kesilebilir"]:
		for n in get_tree().get_nodes_in_group(g):
			if not n is Node2D or ("olu" in n and n.olu) or ("kesik" in n and n.kesik):
				continue
			var f: Vector2 = (n as Node2D).global_position - global_position
			var pay: float = n.vurulma_payi() if n is EnemyBase else 4.0
			if f.length() < minf(en_kisa, _kargi_erimi() + pay) and f != Vector2.ZERO and absf(_kargi_yonu.angle_to(f)) <= sinir:
				en_kisa = f.length()
				en_iyi = f.normalized()
		if en_iyi != Vector2.ZERO:
			break  # önce düşman, sonra tarafsız, en son çalı
	if en_iyi != Vector2.ZERO:
		yone_bak(en_iyi)
		_kargi_yonu = en_iyi


## Atılma: yürüdüğü (duruyorsa baktığı) yöne kısa, hızlı bir sıçrayış. Sürerken hasar almaz,
## tutulmaz, düşmanların arasından geçer.
func atil() -> bool:
	if olu or not savas_acik or _atilma_kalan > 0.0 or _yakali_kalan > 0.0 or girdi_kilitli():
		return false
	if _atilma_bekleme > 0.0 and (etkiler == null or not etkiler.ek_atilma()):
		return false
	var girdi := _hareket_girdisi()
	if girdi != Vector2.ZERO:
		yone_bak(Vector2(girdi.x, girdi.y * 0.65))
	_atilma_yonu = Vector2(girdi.x, girdi.y * 0.65).normalized() if girdi != Vector2.ZERO else bakis_vektoru()
	_atilma_kalan = ATILMA_SURESI
	_atilma_bekleme = ATILMA_BEKLEME
	_kacinma_kalan = KACINMA_SURESI
	_pusu_kalan = GokGucleri.PUSU_SURESI
	_dokunulmaz_kalan = maxf(_dokunulmaz_kalan, KACINMA_SURESI)
	_hayalet_kalan = 0.0
	# Başlamış vuruş yarıda kesilir.
	_hasar_kalan = -1.0
	_donma = 0.0
	_vurus_gorseli_bitti()
	for d in get_tree().get_nodes_in_group("dusmanlar"):
		if d is PhysicsBody2D and not d is Kiyand and not d in get_collision_exceptions():
			add_collision_exception_with(d)
			_icinden_gecilen.append(d)
	Ses.cal("savur", 1.5)
	if etkiler != null:
		etkiler.atildi()
	return true


func atiliyor_mu() -> bool:
	return _atilma_kalan > 0.0


## Atılmanın koruması sürüyor mu? Tutma, büyü ve kâbus bu sırada işlemez.
func kaciniyor_mu() -> bool:
	return _kacinma_kalan > 0.0


## 0: yeni atıldı, 1: hazır.
func atilma_hazirligi() -> float:
	return 1.0 - clampf(_atilma_bekleme / ATILMA_BEKLEME, 0.0, 1.0)


func _atilmayi_isle(delta: float) -> void:
	var hilal := GokGucleri.ay(_oyun_verisi()) == GokGucleri.Ay.HILAL
	_atilma_bekleme = maxf(_atilma_bekleme - (delta / GokGucleri.hilal_atilma(_oyun_verisi()) if hilal else delta), 0.0)
	_pusu_kalan = maxf(_pusu_kalan - delta, 0.0)
	_kacinma_kalan = maxf(_kacinma_kalan - delta, 0.0)
	_kombo_kalan = maxf(_kombo_kalan - delta, 0.0)
	if _atilma_kalan > 0.0:
		_atilma_kalan -= delta
		_hayalet_kalan -= delta
		if _hayalet_kalan <= 0.0:
			_hayalet_kalan = 0.04
			_hayalet_birak()
	elif not _icinden_gecilen.is_empty():
		for d in _icinden_gecilen:
			if is_instance_valid(d):
				remove_collision_exception_with(d)
		_icinden_gecilen.clear()


## Atılırken arkada kalan soluk siluet.
func _hayalet_birak() -> void:
	var g := _hareket_gorseli()
	if g == null or g.sprite_frames == null or get_parent() == null:
		return
	var h := Sprite2D.new()
	h.texture = g.sprite_frames.get_frame_texture(g.animation, g.frame)
	h.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	h.position = position + g.position
	h.offset = g.offset
	h.scale = g.scale
	h.flip_h = g.flip_h
	h.modulate = Color(0.55, 0.85, 1.3, 0.55)
	get_parent().add_child(h)
	var tw := h.create_tween()
	tw.tween_property(h, "modulate:a", 0.0, 0.25)
	tw.tween_callback(h.queue_free)


## Kamerayı sarsar (piksel).
func sarsil(guc: float) -> void:
	_sarsinti = maxf(_sarsinti, guc)


func _sarsintiyi_isle(delta: float) -> void:
	if _sarsinti <= 0.0:
		return
	_sarsinti = maxf(_sarsinti - delta * 28.0, 0.0)
	var k := get_viewport().get_camera_2d()
	if k != null:
		k.offset = Vector2(randf_range(-1, 1), randf_range(-1, 1)).round() * ceilf(_sarsinti) if _sarsinti > 0.0 else Vector2.ZERO


## E tuşu: menzildeki en yakın "etkilesimli" düğümün etkiles(kam) fonksiyonunu çağırır.
func etkiles() -> bool:
	var n := yakindaki_etkilesim()
	if n == null:
		return false
	n.etkiles(self)
	return true


## Menzildeki en yakın etkileşilebilir düğüm; yoksa null.
func yakindaki_etkilesim() -> Node2D:
	var en_yakin: Node2D = null
	var en_kisa := etkilesim_menzili
	for n in get_tree().get_nodes_in_group("etkilesimli"):
		if n is Node2D and n.has_method("etkiles"):
			if n.has_method("etkilesime_acik_mi") and not n.etkilesime_acik_mi():
				continue
			var d := (n as Node2D).global_position.distance_to(global_position)
			if d <= en_kisa:
				en_kisa = d
				en_yakin = n
	return en_yakin


## HUD'daki silah göstergesi: 0 yeni vurdu, 1 hazır. Kargının özel yeteneği (yere saplama)
## eklenince onun bekleme süresi buradan verilmeli.
func silah_hazirligi() -> float:
	return 1.0 - clampf(_vurus_kalan / maxf(_vurus_toplam, 0.01), 0.0, 1.0)


## Ortak hasar fonksiyonu. kaynak: düşmanın konumu (Vector2) ya da düğümü; isteğe bağlı.
func hasar_al(miktar: int, kaynak = null) -> void:
	if olu or miktar <= 0 or _dokunulmaz_kalan > 0.0:
		return
	_dokunulmaz_kalan = dokunulmazlik_suresi
	var veri := _oyun_verisi()
	if veri != null and veri.has_method("nazar_engelledi_mi") and veri.nazar_engelledi_mi():
		_yanip_son(Color(0.6, 0.9, 1.9))
		Ses.cal("esya", 1.3)  # nazar boncuğu darbeyi tuttu
		return
	if etkiler != null and etkiler.kalkan_tuttu_mu():
		_yanip_son(Color(1.9, 1.6, 0.7))
		Ses.cal("esya", 1.1)
		return
	var kritikti := kritik_mi()
	var kalan := 0
	if veri != null and veri.has_method("darbe_hesapla"):
		miktar = veri.darbe_hesapla(miktar)
	if veri != null and veri.has_method("can_azalt"):
		kalan = veri.can_azalt(miktar)
	if kalan > 0 and not kritikti and kritik_mi():
		_dokunulmaz_kalan = maxf(_dokunulmaz_kalan, kritik_dokunulmazlik_suresi)
	hasar_aldi.emit(miktar, kalan)
	Ses.cal("yara")
	sarsil(5.0)
	_yanip_son()
	_geri_it(kaynak)
	if etkiler != null and kalan <= 0 and etkiler.ay_koca_kaldirdi_mi():
		return
	if etkiler != null and kalan > 0:
		etkiler.darbe_yedi()
	if kalan <= 0:
		_ol()


## Düşmanların seviyeye göre ölçeklenen (kesirli) hasarı. Kesir birikir; 1 cana ulaşmayan vuruş
## sıyrıktır: can düşmez ama dokunulmazlık başlar, aynı anda gelen ikinci vuruş işlemez.
func kesirli_hasar_al(miktar: float, kaynak = null) -> void:
	if olu or miktar <= 0.0 or _dokunulmaz_kalan > 0.0:
		return
	if GokGucleri.ay(_oyun_verisi()) == GokGucleri.Ay.DORDUN:
		miktar *= GokGucleri.dordun_hasari(_oyun_verisi())
	var toplam := _hasar_kesri + miktar
	var tam := floori(toplam + 0.001)
	_hasar_kesri = maxf(toplam - tam, 0.0)
	if tam > 0:
		hasar_al(tam, kaynak)
		return
	_dokunulmaz_kalan = dokunulmazlik_suresi
	_yanip_son(Color(1.35, 1.35, 1.45))  # sıyrık: kırmızı değil, soluk parlama


## Sarı Albıs büyüsü: kontroller süre boyunca ters döner.
func kontrolleri_ters_cevir(sure: float) -> void:
	if kaciniyor_mu():
		return
	_ters_kalan = maxf(_ters_kalan, sure)
	_ters_toplam = _ters_kalan


func ters_mi() -> bool:
	return _ters_kalan > 0.0


## Kızıl Albıs yakalaması: kam süre boyunca yürüyemez (vurabilir).
func yakalan(sure: float) -> void:
	_yakali_kalan = maxf(_yakali_kalan, sure)
	_yakali_toplam = _yakali_kalan


func yakali_mi() -> bool:
	return _yakali_kalan > 0.0


func serbest_birak() -> void:
	_yakali_kalan = 0.0
	queue_redraw()


## Kara Albıs darbesi: kâbus (ekran kararması) sahneye bildirilir.
func kabus_gor(sure: float) -> void:
	if kaciniyor_mu():
		return
	_kabus_kalan = maxf(_kabus_kalan, sure)
	_kabus_toplam = _kabus_kalan
	kabus_basladi.emit(sure)


## Kanama başlar ya da tazelenir. Öldürmez: son canı bırakır.
func kana(sure: float) -> void:
	_kanama_kalan = maxf(_kanama_kalan, sure)
	_kanama_toplam = _kanama_kalan


func kaniyor_mu() -> bool:
	return _kanama_kalan > 0.0


func _kanamayi_isle(delta: float) -> void:
	if _kanama_kalan <= 0.0 or olu:
		return
	var once := ceili(_kanama_kalan / KANAMA_ARALIGI)
	_kanama_kalan = maxf(_kanama_kalan - delta, 0.0)
	var veri := _oyun_verisi()
	if ceili(_kanama_kalan / KANAMA_ARALIGI) < once and veri != null and veri.can > 1:
		veri.can_azalt(1)
		_yanip_son(Color(1.8, 0.5, 0.5))


## Yürürken alınan yola göre adım sesi.
func _adim_sesi(delta: float) -> void:
	if olu or not visible or velocity.length() < 20.0:
		_adim_yolu = ADIM_ARASI * 0.6  # durup kalkınca ilk adım gecikmesin
		return
	_adim_yolu += velocity.length() * delta
	if _adim_yolu >= ADIM_ARASI:
		_adim_yolu = 0.0
		Ses.cal("adim")


## Dere her fizik karesinde bildirir. Suya giren kamın ateşi söner.
func suda_ayarla(yeni: bool) -> void:
	if yeni == suda:
		return
	suda = yeni
	if suda and yaniyor_mu():
		_sondu_yazisi = 1.5
	_can_durumu()


## Kamın üstündeki etkiler, ekrana yazılacak sırayla: ad, renk, kalan ve toplam süre (0: süresiz).
func durumlar() -> Array[Dictionary]:
	var l: Array[Dictionary] = []
	if olu:
		return l
	if _yakali_kalan > 0.0:
		l.append({"ad": "YAKALANDIN!", "renk": Color(1.0, 0.42, 0.36), "kalan": _yakali_kalan, "toplam": _yakali_toplam})
	if _ters_kalan > 0.0:
		l.append({"ad": "KONTROLLER TERS!", "renk": Color(1.0, 0.85, 0.3), "kalan": _ters_kalan, "toplam": _ters_toplam})
	if _kabus_kalan > 0.0:
		l.append({"ad": "KÂBUS!", "renk": Color(0.8, 0.6, 1.0), "kalan": _kabus_kalan, "toplam": _kabus_toplam})
	if _kanama_kalan > 0.0:
		l.append({"ad": "KANIYORSUN!", "renk": Color(1.0, 0.25, 0.25), "kalan": _kanama_kalan, "toplam": _kanama_toplam})
	if suda:
		l.append({"ad": "YAVAŞLADIN", "renk": Color(0.55, 0.85, 1.0), "kalan": 0.0, "toplam": 0.0})
	if _sondu_yazisi > 0.0:
		l.append({"ad": "ATEŞ SÖNDÜ", "renk": Color(0.8, 0.95, 1.0), "kalan": 0.0, "toplam": 0.0})
	return l


## Kargı vuruşu bu an mı yapıldı (Kızıl Albıs demiri görünce kaçar)?
func kargi_savruluyor_mu() -> bool:
	return _vurus_efekti > 0.0


func kut_topla(miktar: int = 1) -> void:
	if miktar <= 0:
		return
	var toplam := miktar
	var veri := _oyun_verisi()
	if veri != null and veri.has_method("kut_ekle"):
		toplam = veri.kut_ekle(miktar)
	kut_toplandi.emit(miktar, toplam)
	Ses.cal("kut")


## Hasar kaynağından uzağa küçük bir itilme; duvarlara çarparsa durur.
func _geri_it(kaynak) -> void:
	var kaynak_konumu: Variant = null
	if kaynak is Vector2:
		kaynak_konumu = kaynak
	elif kaynak is Node2D:
		kaynak_konumu = (kaynak as Node2D).global_position
	if kaynak_konumu == null:
		return
	var yon := (kaynak_konumu as Vector2).direction_to(global_position)
	if yon != Vector2.ZERO:
		move_and_collide(yon * geri_itilme_mesafesi)


func _oyun_verisi() -> Node:
	return get_node_or_null("/root/OyunVerisi")


func _yanip_son(renk := Color(1.8, 0.6, 0.6)) -> void:
	modulate = renk
	var tw := create_tween()
	tw.tween_property(self, "modulate", Color.WHITE, 0.2)


func _draw() -> void:
	if _vurus_efekti > 0.0 and _vurus_gorseli == null:  # yalnız vuruş kareleri yoksa
		var oran := _vurus_efekti / 0.15
		draw_arc(Vector2.ZERO, vurus_menzili, 0.0, TAU, 32, Color(1.0, 0.9, 0.5, 0.7 * oran), 2.0)
	if _ters_kalan > 0.0:
		# Büyü işareti: başın üstünde dönen sarı halka.
		var a := Time.get_ticks_msec() / 200.0
		draw_arc(Vector2(0, -34), 6.0, a, a + PI * 1.5, 12, Color(1.0, 0.85, 0.2, 0.9), 1.5)
	if _yakali_kalan > 0.0:
		draw_arc(Vector2.ZERO, 12.0, 0.0, TAU, 16, Color(0.8, 0.1, 0.1, 0.8), 2.0)


# ---------------------------------------------------------------- savaş görselleri

## Kamın görünen (üst, alt) yerel y aralığı; vuruş/efekt boyları buna göre ayarlanır.
func _olcu() -> Vector2:
	if _gorsel_olcu == Vector2.ZERO:
		_gorsel_olcu = IyilesmeEfekti.gorsel_araligi(self)
		if _gorsel_olcu.y - _gorsel_olcu.x < 4.0:
			_gorsel_olcu = Vector2(-32.0, 0.0)
	return _gorsel_olcu


func _boy() -> float:
	var o := _olcu()
	return o.y - o.x


## Efektlerin yerleştiği ayak noktası (yerel).
func _ayak_noktasi() -> Vector2:
	var g := _hareket_gorseli()
	return Vector2(g.position.x if g != null else 0.0, _olcu().y)


func sola_bakiyor_mu() -> bool:
	if sekiz_yonlu:
		return _yon_adi.ends_with("bati")
	var g := _hareket_gorseli()
	return g != null and g.flip_h


## Kamı sağa / sola çevirir.
func bak(sola: bool) -> void:
	_kargi_yonu = Vector2.LEFT if sola else Vector2.RIGHT
	if sekiz_yonlu:
		_yon_adi = "bati" if sola else "dogu"
		return
	var g := _hareket_gorseli()
	if g != null:
		g.flip_h = sola


## Baktığı yöne göre oynatılacak vuruş animasyonunun adı.
func _vurus_animasyonu() -> String:
	if sekiz_yonlu:
		return "vurus_" + _yon_adi
	return "attack_left" if sola_bakiyor_mu() else "attack_right"


## Vuruş görselini ve efekt karelerini önceden yükler (savaş sahnesine girişte).
func _savas_gorsellerini_hazirla() -> void:
	if not is_inside_tree():
		return
	_vurus_gorselini_kur()
	if _efekt_kareleri.is_empty():
		for yol in [SayfaEfekti.VURUS, SayfaEfekti.YANMA, SayfaEfekti.OLUM, SayfaEfekti.GUCLENME]:
			var k := SayfaEfekti.kareler(yol)
			if k != null:
				_efekt_kareleri.append(k)


## Vuruş görseli düğümünü bir kez kurar; kareler yoksa false.
func _vurus_gorselini_kur() -> bool:
	if _vurus_gorseli == null:
		var yol := _vurus_kareleri_yolu()
		if yol == "" or not ResourceLoader.exists(yol):
			return false
		var kareler := load(yol) as SpriteFrames
		if kareler == null or not kareler.has_animation("attack_right") or not kareler.has_animation("attack_left"):
			return false
		var olcu := _olcu()  # vuruş görseli eklenmeden ölç
		var ayak: Vector2 = kareler.get_meta("ayak", Vector2.ZERO)
		var boy_px := float(kareler.get_meta("boy_piksel", 1))
		var ilk := kareler.get_frame_texture("attack_right", 0)
		var g := AnimatedSprite2D.new()
		g.name = "VurusGorseli"
		g.sprite_frames = kareler
		g.centered = true
		g.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		# Ayak noktası düğüm orijinine gelsin; düğüm kamın ayağına konur.
		if ilk != null:
			g.offset = ilk.get_size() * 0.5 - ayak
		var o := (olcu.y - olcu.x) / maxf(boy_px, 1.0)
		g.scale = Vector2(o, o)
		g.position = _ayak_noktasi()
		g.visible = false
		var hg := _hareket_gorseli()
		if hg != null:
			g.z_index = hg.z_index
		add_child(g)
		g.animation_finished.connect(_vurus_gorseli_bitti)
		_vurus_gorseli = g
	return true


## Vuruş görselini oynatır; hasar karesine kalan süreyi döndürür (görsel yoksa 0).
func _vurus_gorselini_oynat() -> float:
	if not _vurus_gorselini_kur():
		return 0.0
	var anim := _vurus_animasyonu()
	_vurus_gorseli.visible = true
	_vurus_gorseli.play(anim)
	_vurus_gorseli.frame = 0
	var hg2 := _hareket_gorseli()
	if hg2 != null:
		_vurus_gorseli.modulate = hg2.modulate
		hg2.visible = false
	var fps := maxf(_vurus_gorseli.sprite_frames.get_animation_speed(anim), 1.0)
	var aktif := clampi(vurus_aktif_kare, 0, _vurus_gorseli.sprite_frames.get_frame_count(anim) - 1)
	return aktif / fps


func _vurus_gorseli_bitti() -> void:
	if _vurus_gorseli == null:
		return
	_vurus_gorseli.visible = false
	_vurus_gorseli.stop()
	var g := _hareket_gorseli()
	if g != null and not olu:
		g.visible = true


func vuruyor_mu() -> bool:
	return _vurus_gorseli != null and _vurus_gorseli.visible


## Temas noktası: hedefin gövde ortası, kama doğru yatayda biraz çekilmiş (dikeyde
## hedefin gövdesinde kalır; kam sahnelerinin orijini ayakta değil). Efekt dünyaya
## (kamın ebeveynine) eklenir; ölen düşmanla birlikte silinmez, kendi kendini siler.
func _vurus_efekti_cikar(hedef: Node) -> void:
	var h := hedef as Node2D
	var dunya := get_parent()
	if h == null or dunya == null:
		return
	var boy := 24.0
	if h.has_method("gorunen_boy"):
		boy = h.gorunen_boy()
	elif "gorsel_yukseklik" in h:
		boy = float(h.gorsel_yukseklik)
	var govde := h.global_position + Vector2(0.0, -boy * 0.5)
	var temas := govde
	temas.x = lerpf(govde.x, global_position.x, 0.3)
	var yerel := temas
	if dunya is Node2D:
		yerel = (dunya as Node2D).to_local(temas)
	var e := SayfaEfekti.tek_sefer(dunya, SayfaEfekti.VURUS, yerel, clampf(boy * 0.9, 18.0, 40.0))
	if e != null:
		e.flip_h = h.global_position.x < global_position.x


## Can eşiğin altındaysa ateş döner; can artınca, suya girince, kam ölünce ya da savaş dışı
## (Oba, Kutsal Ağaç) sahnede söner. Hareketi ve vuruşu kilitlemez.
func _can_durumu(_can = null, _azami = null) -> void:
	if not is_inside_tree():
		return
	if not kritik_mi():
		_ates_sondu = false
	elif suda:
		_ates_sondu = true
	var yansin := savas_acik and not olu and kritik_mi() and not _ates_sondu
	if yansin and (_yanma == null or not is_instance_valid(_yanma) or _yanma.sonuyor_mu()):
		_yanma = SayfaEfekti.dongu(self, SayfaEfekti.YANMA, _ayak_noktasi() + Vector2(0, 1), _boy() * 0.85,
				SayfaEfekti.Hiza.AYAK, true, 1)
		if _yanma != null:
			_yanma.modulate = Color(1, 1, 1, 0.85)
	elif not yansin and _yanma != null and is_instance_valid(_yanma):
		_yanma.bitir()
		_yanma = null


## Can sıfırın üstünde ama yanma_esigi oranında ya da altında mı?
func kritik_mi() -> bool:
	var veri := _oyun_verisi()
	if veri == null or not ("can" in veri and "azami_can" in veri):
		return false
	return veri.can > 0 and veri.can <= maxi(int(veri.azami_can), 1) * yanma_esigi


func yaniyor_mu() -> bool:
	return _yanma != null and is_instance_valid(_yanma) and not _yanma.sonuyor_mu()


## Kut harcama, lütuf, güçlenme: kamın üstünde bir kez güçlenme efekti.
## Aynı anda gelen birden çok tetik (ör. lütuf + eşya) tek efekt oynatır.
func guclen() -> void:
	if olu or not is_inside_tree():
		return
	if _guclenme != null and is_instance_valid(_guclenme):
		return
	_guclenme = SayfaEfekti.tek_sefer(self, SayfaEfekti.GUCLENME, _ayak_noktasi() + Vector2(0, 2), _boy() * 1.15,
			SayfaEfekti.Hiza.AYAK, false, 60)


func _guclenme_sinyali(_a = null, _b = null) -> void:
	guclen()


## Can bitti: girdi kilitlenir, kısa ağır çekim, ölüm efekti; efekt bitince oldu
## (sahnenin Oba'ya dönüş akışı) yayınlanır.
func _ol() -> void:
	olu = true
	velocity = Vector2.ZERO
	set_physics_process(false)  # alt sınıfın hareketi durur
	_hasar_kalan = -1.0
	_ters_kalan = 0.0
	_yakali_kalan = 0.0
	_kabus_kalan = 0.0
	_vurus_gorseli_bitti()
	_can_durumu()
	if _guclenme != null and is_instance_valid(_guclenme):
		_guclenme.queue_free()
	olum_basladi.emit()
	Ses.cal("kam_olum")
	var e := SayfaEfekti.tek_sefer(self, SayfaEfekti.OLUM, _ayak_noktasi() + Vector2(0, 1), _boy(),
			SayfaEfekti.Hiza.AYAK, false, 60)
	if e == null:
		oldu.emit()
		return
	var g := _hareket_gorseli()
	if g != null:
		var t := create_tween()
		t.tween_property(g, "modulate", Color(1.6, 1.8, 2.0, 1.0), 0.12)
		t.tween_property(g, "modulate:a", 0.0, 0.35)
	if olum_agir_cekim_suresi > 0.0 and olum_agir_cekim < 1.0:
		_agir_cekimde = true
		Engine.time_scale = olum_agir_cekim
		get_tree().create_timer(olum_agir_cekim_suresi, true, false, true).timeout.connect(_agir_cekimi_bitir)
	e.tree_exiting.connect(_olum_efekti_bitti)


## Öldüğü odaya dönen kam kısa süre hasar almaz; bu sürede yanıp söner.
func dirilis_korumasi() -> void:
	_dokunulmaz_kalan = dirilis_dokunulmazligi
	var t := create_tween()
	for i in maxi(int(dirilis_dokunulmazligi / 0.25), 1):
		t.tween_property(self, "modulate:a", 0.45, 0.125)
		t.tween_property(self, "modulate:a", 1.0, 0.125)


func _agir_cekimi_bitir() -> void:
	if _agir_cekimde:
		Engine.time_scale = 1.0
		_agir_cekimde = false


func _olum_efekti_bitti() -> void:
	_agir_cekimi_bitir()
	if is_inside_tree() and not is_queued_for_deletion():
		oldu.emit.call_deferred()
