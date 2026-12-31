extends SceneTree
## Ses efektleri: dosyalar yerinde mi, oyundaki olaylar doğru sesi çalıyor mu?
## Çalıştırma: godot --headless --fixed-fps 60 --path . -s res://scripts/test/ses_testi.gd
var hata := 0
var ses


func _dogru(k: bool, m: String) -> void:
	print(("  ✓ " if k else "  ✗ ") + m)
	if not k:
		hata += 1


## is yapılınca ad sesi çalmalı.
func _calar(ad: String, m: String, is_: Callable) -> void:
	await create_timer(0.5).timeout
	ses._son.erase(ad)
	is_.call()
	_dogru(ses._son.has(ad), "%s: %s sesi" % [m, ad])


func _initialize() -> void:
	await process_frame
	ses = root.get_node("SesEfektleri")
	for ad in ses.DUZEY:
		_dogru(ses._sesler[ad] is AudioStream and ses._sesler[ad].get_length() > 0.03, "%s dosyası yüklendi" % ad)
	var kod := ""
	for y in _betikler("res://scripts"):
		kod += FileAccess.get_file_as_string(y)
	for ad in ses.DUZEY:
		if ad != "dugme":
			_dogru(kod.contains('"%s"' % ad) and kod.count('"%s"' % ad) > 1, "%s bir yerde çalınıyor" % ad)

	var v = root.get_node("OyunVerisi")
	v.kayit_yolu = ""
	v.karakter_sec("kadin")
	v.run_baslat()
	change_scene_to_file("res://scenes/kat_1.tscn")
	await create_timer(1.0).timeout
	var kam = current_scene.kam
	await _calar("savur", "vuruş", kam.vur)
	await _calar("yara", "kama darbe", kam.hasar_al.bind(1))
	await _calar("kut", "Kut toplama", kam.kut_topla.bind(1))
	await _calar("can", "can yenileme", v.heal_kam.bind(1, &"cali"))
	await _calar("esya", "eşya", v.esya_ekle.bind("Nazar Boncuğu"))
	await _calar("boss_gel", "boss odası", current_scene._on_oda_basladi.bind(0, OdaYoneticisi.Tip.BOSS, "Boss"))
	await _calar("oda_temiz", "oda temizlenince", current_scene._on_oda_temizlendi.bind(0))
	var d := Dusman.new()
	d.azami_can = 3
	d.can = 3
	current_scene.add_child(d)
	await _calar("dusman_olum", "ufak düşman ölünce", d.hasar_al.bind(99, Vector2.ZERO))
	var b := Dusman.new()
	b.azami_can = 200
	b.can = 200
	current_scene.add_child(b)
	await _calar("boss_olum", "boss ölünce", b.hasar_al.bind(999, Vector2.ZERO))
	var dugme := Button.new()
	current_scene.add_child(dugme)
	await _calar("dugme", "düğmeye basınca", func() -> void: dugme.pressed.emit())
	ses._son.erase("dugme")
	var calan := 0
	for i in 40:
		calan += int(ses._cal("dugme", 1.0))
	_dogru(calan == 1, "aynı anda kırk istek tek ses çalar")
	for ad in ses.DUZEY:  # bütün kanallar dolsun
		ses._son.clear()
		ses._cal(ad, 1.0)
	ses._son.clear()
	_dogru(ses._cal("yara", 1.0), "kanallar doluyken de yeni ses çalar")
	print("HATA: %d" % hata)
	quit(1 if hata else 0)


func _betikler(yol: String) -> PackedStringArray:
	var r := PackedStringArray()
	for d in DirAccess.get_directories_at(yol):
		if d != "test":
			r.append_array(_betikler(yol + "/" + d))
	for f in DirAccess.get_files_at(yol):
		if f.ends_with(".gd"):
			r.append(yol + "/" + f)
	return r
