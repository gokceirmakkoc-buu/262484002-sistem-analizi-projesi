# ***********************************************************
# Adı Soyadı: Gökçe Irmak Koç
# Öğrenci Numarası: 262484002
# ***********************************************************

extends Node2D

# Oyun kuralları ve faul kontrolleri için sabit değerler.
const KAZANMA_SKORU := 10
const DOKUNUS_SINIRI := 3
const AYNI_DOKUNUS_BEKLEME_MS := 350
const KAFA_USTU_FAUL_SURESI := 1.2
const KAFA_USTU_YATAY_MESAFE := 80.0
const KAFA_USTU_MIN_Y := -150.0
const KAFA_USTU_MAX_Y := -35.0
const KAFA_USTU_HIZ_SINIRI := 90.0

@onready var top_sahne: PackedScene = preload("res://top.tscn")
@onready var duraklatma_sahne: PackedScene = preload("res://duraklatma.tscn")
@onready var oyun_bitti_sahne: PackedScene = preload("res://oyunbitti.tscn")

@onready var arka_plan_muzik: AudioStreamPlayer = $ArkaPlanMuzik
@onready var skor1: Label = $UI/Skor1
@onready var skor2: Label = $UI/Skor2
@onready var erkek_oyuncu: CharacterBody2D = $erkek_oyuncu
@onready var kadin_oyuncu: CharacterBody2D = $"kadın_oyuncu"

# Oyun sırasında oluşturulan menü, top ve uyarı düğümleri burada tutulur.
var top: RigidBody2D
var duraklatma_katmani: CanvasLayer
var duraklatma_menu: Control
var oyun_bitti_katmani: CanvasLayer
var oyun_bitti_menu: Control
var foul_katmani: CanvasLayer
var foul_yazisi: Label
## Aynı gol olayı iki kez (sinyal + kare) çalışmasın
var _gol_aktif: bool = true
var _son_dokunan_taraf: String = ""
var _taraf_dokunus_sayisi: int = 0
var _son_dokunus_zamani_ms: int = 0
var _kafa_ustu_taraf: String = ""
var _kafa_ustu_sure: float = 0.0


func _ready() -> void:
	# Oyun açıldığında müziği, topu, skoru ve menüleri hazırla.
	if arka_plan_muzik.stream:
		arka_plan_muzik.finished.connect(_arka_plan_muzik_bitti)
		arka_plan_muzik.play()
	top = top_sahne.instantiate() as RigidBody2D
	top.position = $Spawn0.position
	add_child(top)
	skor1.text = "0"
	skor2.text = "0"
	# body_entered hızlı topda tünel atlayabiliyor; yedek: _physics_process
	$gol1.body_entered.connect(_gol1_girdi)
	$gol2.body_entered.connect(_gol2_girdi)
	_duraklatma_menusunu_hazirla()
	_oyun_bitti_menusunu_hazirla()
	_foul_yazisini_hazirla()


func _arka_plan_muzik_bitti() -> void:
	# Müzik bitince tekrar başlat.
	arka_plan_muzik.play()


func _unhandled_input(event: InputEvent) -> void:
	# ESC tuşu ile duraklatma menüsünü aç.
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		_duraklat()
		get_viewport().set_input_as_handled()


func _duraklatma_menusunu_hazirla() -> void:
	# Duraklatma menüsünü ayrı bir katmanda oluştur.
	duraklatma_katmani = CanvasLayer.new()
	duraklatma_katmani.layer = 100
	duraklatma_katmani.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(duraklatma_katmani)

	duraklatma_menu = duraklatma_sahne.instantiate() as Control
	duraklatma_menu.process_mode = Node.PROCESS_MODE_ALWAYS
	duraklatma_menu.z_index = 100
	duraklatma_menu.visible = false
	duraklatma_katmani.add_child(duraklatma_menu)

	var devam_et_butonu := duraklatma_menu.get_node("Camera2D/Panel/devamet") as Button
	var tekrar_baslat_butonu := duraklatma_menu.get_node("Camera2D/Panel/tekrarbaslat") as Button
	var ana_menu_butonu := duraklatma_menu.get_node("Camera2D/Panel/anamenu") as Button
	var cikis_butonu := duraklatma_menu.get_node("Camera2D/Panel/cıkis") as Button

	devam_et_butonu.pressed.connect(_devam_et)
	tekrar_baslat_butonu.pressed.connect(_tekrar_baslat)
	ana_menu_butonu.pressed.connect(_ana_menuye_don)
	cikis_butonu.pressed.connect(_cikis)


func _oyun_bitti_menusunu_hazirla() -> void:
	# Oyun bitince gösterilecek menüyü hazırla.
	oyun_bitti_katmani = CanvasLayer.new()
	oyun_bitti_katmani.layer = 101
	oyun_bitti_katmani.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(oyun_bitti_katmani)

	oyun_bitti_menu = oyun_bitti_sahne.instantiate() as Control
	oyun_bitti_menu.process_mode = Node.PROCESS_MODE_ALWAYS
	oyun_bitti_menu.z_index = 101
	oyun_bitti_menu.visible = false
	oyun_bitti_katmani.add_child(oyun_bitti_menu)

	var tekrar_baslat_butonu := oyun_bitti_menu.get_node("Camera2D/Panel/tekrarbaslat") as Button
	var ana_menu_butonu := oyun_bitti_menu.get_node("Camera2D/Panel/anamenu") as Button
	var cikis_butonu := oyun_bitti_menu.get_node("Camera2D/Panel/cıkis") as Button

	tekrar_baslat_butonu.pressed.connect(_tekrar_baslat)
	ana_menu_butonu.pressed.connect(_ana_menuye_don)
	cikis_butonu.pressed.connect(_cikis)


func _foul_yazisini_hazirla() -> void:
	# Faul olduğunda ekranda kısa süre görünecek yazıyı oluştur.
	foul_katmani = CanvasLayer.new()
	foul_katmani.layer = 99
	add_child(foul_katmani)

	foul_yazisi = Label.new()
	foul_yazisi.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	foul_yazisi.offset_top = 120.0
	foul_yazisi.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	foul_yazisi.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	foul_yazisi.add_theme_font_size_override("font_size", 38)
	foul_yazisi.add_theme_color_override("font_color", Color(1.0, 0.1, 0.05, 1.0))
	foul_yazisi.add_theme_color_override("font_shadow_color", Color.BLACK)
	foul_yazisi.add_theme_constant_override("shadow_offset_x", 2)
	foul_yazisi.add_theme_constant_override("shadow_offset_y", 2)
	foul_yazisi.text = "FOUL!"
	foul_yazisi.visible = false
	foul_katmani.add_child(foul_yazisi)


func _foul_yazisini_goster() -> void:
	# Faul yazısını gösterip kısa animasyonla kaybolmasını sağla.
	foul_yazisi.visible = true
	foul_yazisi.modulate = Color.WHITE

	var t := create_tween()
	t.tween_interval(0.6)
	t.tween_property(foul_yazisi, "modulate", Color(1, 1, 1, 0), 0.25)
	t.tween_callback(func() -> void: foul_yazisi.visible = false)


func _duraklat() -> void:
	# Oyunu durdur ve duraklatma menüsünü göster.
	duraklatma_menu.visible = true
	get_tree().paused = true


func _devam_et() -> void:
	# Duraklatma menüsünü kapatıp oyuna devam et.
	duraklatma_menu.visible = false
	get_tree().paused = false


func _tekrar_baslat() -> void:
	# Mevcut sahneyi baştan yükle.
	get_tree().paused = false
	get_tree().reload_current_scene()


func _ana_menuye_don() -> void:
	# Oyunu durdurmadan ana menü sahnesine geç.
	get_tree().paused = false
	get_tree().change_scene_to_file("res://ana_menu.tscn")


func _cikis() -> void:
	# Oyundan çık.
	get_tree().paused = false
	get_tree().quit()


func _oyun_bitti() -> void:
	# Skor hedefe ulaşınca oyun bitti menüsünü göster.
	_gol_aktif = false
	duraklatma_menu.visible = false
	oyun_bitti_menu.visible = true
	get_tree().paused = true


func _physics_process(delta: float) -> void:
	# Her fizik adımında faul ve gol bölgelerini kontrol et.
	if not is_instance_valid(top) or not _gol_aktif:
		return
	if not top is RigidBody2D or not top.is_in_group("ball"):
		return
	_kafa_ustu_faul_kontrol_et(delta)
	if not _gol_aktif:
		return
	if $gol1.overlaps_body(top):
		_gol1_girdi(top)
	elif $gol2.overlaps_body(top):
		_gol2_girdi(top)


func _skor_artir(etiket: Label) -> int:
	# Label içindeki skoru bir artırıp sayı olarak döndür.
	return etiket.text.strip_edges().to_int() + 1


func _skor_vurgula(etiket: Label) -> void:
	# Skor değiştiğinde kısa renk animasyonu yap.
	var t := create_tween()
	etiket.modulate = Color(1.25, 1.0, 0.35, 1.0)
	t.tween_property(etiket, "modulate", Color.WHITE, 0.4).set_ease(Tween.EASE_OUT)


func topu_sifirla(konum: Vector2) -> void:
	# Eski topu silip yeni topu verilen başlangıç konumuna koy.
	if top and is_instance_valid(top):
		top.queue_free()
	top = top_sahne.instantiate() as RigidBody2D
	top.position = konum
	add_child(top)
	_gol_aktif = true
	_dokunuslari_sifirla()


func _dokunuslari_sifirla() -> void:
	# Yeni sayıdan sonra dokunuş ve kafa üstü faul sayaçlarını temizle.
	_son_dokunan_taraf = ""
	_taraf_dokunus_sayisi = 0
	_son_dokunus_zamani_ms = 0
	_kafa_ustu_taraf = ""
	_kafa_ustu_sure = 0.0


func _kafa_ustu_faul_kontrol_et(delta: float) -> void:
	# Top oyuncunun üstünde çok uzun süre kalırsa faul ver.
	if top.linear_velocity.length() > KAFA_USTU_HIZ_SINIRI:
		_kafa_ustu_taraf = ""
		_kafa_ustu_sure = 0.0
		return

	var takilan_taraf := _top_hangi_oyuncunun_ustunde()
	if takilan_taraf == "":
		_kafa_ustu_taraf = ""
		_kafa_ustu_sure = 0.0
		return

	if takilan_taraf != _kafa_ustu_taraf:
		_kafa_ustu_taraf = takilan_taraf
		_kafa_ustu_sure = 0.0

	_kafa_ustu_sure += delta
	if _kafa_ustu_sure >= KAFA_USTU_FAUL_SURESI:
		_faul_sayisi_ver(takilan_taraf)


func _top_hangi_oyuncunun_ustunde() -> String:
	# Top hangi oyuncunun kafa bölgesindeyse o tarafı döndür.
	if _top_oyuncunun_kafasinda(erkek_oyuncu):
		return "player1"
	if _top_oyuncunun_kafasinda(kadin_oyuncu):
		return "player2"
	return ""


func _top_oyuncunun_kafasinda(oyuncu: CharacterBody2D) -> bool:
	# Topun oyuncunun kafa üstü alanında olup olmadığını kontrol et.
	var sekil := oyuncu.get_node("CollisionShape2D") as CollisionShape2D
	var fark := top.global_position - sekil.global_position
	return absf(fark.x) <= KAFA_USTU_YATAY_MESAFE and fark.y >= KAFA_USTU_MIN_Y and fark.y <= KAFA_USTU_MAX_Y


func topa_dokunuldu(taraf: String) -> void:
	# Aynı takımın arka arkaya kaç kez dokunduğunu takip et.
	if not _gol_aktif or get_tree().paused:
		return

	var simdi := Time.get_ticks_msec()
	if taraf == _son_dokunan_taraf and simdi - _son_dokunus_zamani_ms < AYNI_DOKUNUS_BEKLEME_MS:
		return

	_son_dokunus_zamani_ms = simdi
	if taraf != _son_dokunan_taraf:
		_son_dokunan_taraf = taraf
		_taraf_dokunus_sayisi = 1
	else:
		_taraf_dokunus_sayisi += 1

	if _taraf_dokunus_sayisi > DOKUNUS_SINIRI:
		_faul_sayisi_ver(taraf)


func _faul_sayisi_ver(faul_yapan_taraf: String) -> void:
	# Faul yapan tarafın rakibine sayı ver.
	_gol_aktif = false
	$GolMuzik.play()
	_foul_yazisini_goster()
	if faul_yapan_taraf == "player1":
		_sayi_ver(skor2, $Spawn2.position)
	else:
		_sayi_ver(skor1, $Spawn1.position)


func _sayi_ver(etiket: Label, sonraki_spawn: Vector2) -> void:
	# Skoru artır; kazanma skoruna ulaşılmadıysa topu yeniden başlat.
	var yeni_skor := _skor_artir(etiket)
	etiket.text = str(yeni_skor)
	_skor_vurgula(etiket)
	if yeni_skor >= KAZANMA_SKORU:
		_oyun_bitti()
	else:
		call_deferred("topu_sifirla", sonraki_spawn)


func _gol1_girdi(body: Node2D) -> void:
	# Top sol gol alanına girerse ikinci oyuncuya sayı yaz.
	if not _gol_aktif or not body.is_in_group("ball"):
		return
	_gol_aktif = false
	$GolMuzik.play()
	_sayi_ver(skor2, $Spawn2.position)


func _gol2_girdi(body: Node2D) -> void:
	# Top sağ gol alanına girerse birinci oyuncuya sayı yaz.
	if not _gol_aktif or not body.is_in_group("ball"):
		return
	_gol_aktif = false
	$GolMuzik.play()
	_sayi_ver(skor1, $Spawn1.position)
