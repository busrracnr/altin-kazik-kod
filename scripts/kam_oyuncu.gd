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
	if sekiz_yonlu:
		_yeni_gorseli_kur()
	toz = KosuTozu.ekle(self, Vector2(0.0, -1.0))
	if savas_acik:
		add_child(DurumYazisi.new())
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
	istenen *= zemin_carpani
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
	elif event is InputEventKey and event.pressed and not event.echo:
		if event.physical_keycode == KEY_SPACE:
			vur_mu = true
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
	return maxi(roundi(taban * carpan), 1)


## Kargı vuruşunu başlatır: baktığı yöne attack_left/right oynar, hasar kargının
## ileri uzandığı karede (vurus_aktif_kare) verilir. Vuruş kareleri yoksa hasar hemen
## verilir. Dönüş: hemen verilen hasarda isabet sayısı, gecikmeli vuruşta 0
## (isabet, hasar karesinde vurus_isabet_etti ile duyurulur).
func vur() -> int:
	if olu or _vurus_kalan > 0.0:
		return 0
	_vurus_kalan = vurus_bekleme
	_vurus_efekti = 0.15
	Ses.cal("savur")
	var gecikme := _vurus_gorselini_oynat()
	queue_redraw()
	if gecikme <= 0.0:
		return _vurusu_uygula()
	_hasar_kalan = gecikme
	return 0


## Hasar karesi: menzildeki düşmanlara ve tarafsız varlıklara vurur, temas noktasında
## vuruş efekti çıkar. Kaç hedefe isabet ettiğini döndürür.
func _vurusu_uygula() -> int:
	_hasar_kalan = -1.0
	if olu:
		return 0
	var isabet := 0
	for d in get_tree().get_nodes_in_group("dusmanlar"):
		if d is Dusman and not d.olu and d.global_position.distance_to(global_position) <= vurus_menzili + (d.vurulma_payi() if d is EnemyBase else 0.0):
			d.hasar_al(hasar_hesapla(d), global_position)
			_vurus_efekti_cikar(d)
			isabet += 1
			if d.olu:
				dusman_oldurdu.emit(d)
	for t in get_tree().get_nodes_in_group("tarafsizlar"):
		if t is Node2D and t.has_method("kamdan_darbe") and t.global_position.distance_to(global_position) <= vurus_menzili:
			t.kamdan_darbe(hasar_hesapla(t), silah_malzemesi, global_position)
			_vurus_efekti_cikar(t)
			isabet += 1
	for c in get_tree().get_nodes_in_group("kesilebilir"):
		if c is Cali and c.global_position.distance_to(global_position) <= vurus_menzili + c.taban_yaricapi and c.hasar_al(1, global_position):
			_vurus_efekti_cikar(c)
			isabet += 1
	if isabet > 0:
		Ses.cal("isabet")
		vurus_isabet_etti.emit(isabet)
	return isabet


## E tuşu: menzildeki en yakın "etkilesimli" düğümün etkiles(kam) fonksiyonunu çağırır.
func etkiles() -> bool:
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
	if en_yakin == null:
		return false
	en_yakin.etkiles(self)
	return true


## HUD'daki silah göstergesi: 0 yeni vurdu, 1 hazır. Kargının özel yeteneği (yere saplama)
## eklenince onun bekleme süresi buradan verilmeli.
func silah_hazirligi() -> float:
	return 1.0 - clampf(_vurus_kalan / maxf(vurus_bekleme, 0.01), 0.0, 1.0)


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
	_yanip_son()
	_geri_it(kaynak)
	if kalan <= 0:
		_ol()


## Düşmanların seviyeye göre ölçeklenen (kesirli) hasarı. Kesir birikir; 1 cana ulaşmayan vuruş
## sıyrıktır: can düşmez ama dokunulmazlık başlar, aynı anda gelen ikinci vuruş işlemez.
func kesirli_hasar_al(miktar: float, kaynak = null) -> void:
	if olu or miktar <= 0.0 or _dokunulmaz_kalan > 0.0:
		return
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
