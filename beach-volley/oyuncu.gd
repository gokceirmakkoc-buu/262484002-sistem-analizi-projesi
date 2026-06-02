# ***********************************************************
# Adı Soyadı: Gökçe Irmak Koç
# Öğrenci Numarası: 262484002
# ***********************************************************

extends CharacterBody2D

## Input: player1_* → A / D / W, player2_* → sol / sağ / yukarı ok
## Top: KinematicCollision2D.get_position() = temas; itme = (merkez - temas) + oyuncu hızı
## Animasyon adları = @export; SpriteFrames’te o isimler olmalı.

# Oyuncu hareketi ve topa vuruş için kullanılan temel değerler.
const SPEED := 240.0
const JUMP_VELOCITY := -360.0
const ITME_BASE := 78.0
const ITME_HIZ_CARPAN := 0.32
const ITME_UST_SIN := 215.0
const ITME_GORELI_EK_CARPAN := 0.24
## Yerde koşarken: topa ufak yatay ivme (pas hissi, impulse ile ayrı uygulanır)
const KOSU_YATAY_CARPAN := 0.11
## Sahne üzerinde vuruç gücünü çarp (denge için)
@export var vurus_carpani: float = 1.0
const ITME_AGIR_TEMAS := 0.75
const ITME_AGIR_HIZ := 0.25
const KOYOTE_SURE := 0.11

# Aynı scriptin iki oyuncuda farklı input ve animasyonlarla çalışmasını sağlar.
@export var input_prefix: String = "player2"
@export var anim_idle: String = "idle_kiz"
@export var anim_run: String = "kosma_kiz"
@export var anim_jump: String = "ziplama_kiz"

@onready var animated_sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var ziplama_sesi: AudioStreamPlayer = $ZiplamaSesi
var _koyote: float = 0.0


func _ready() -> void:
	# Sahne açılırken oyuncuyu bekleme animasyonuyla başlat.
	_bagla_animasyon(anim_idle)


func _physics_process(delta: float) -> void:
	# Koyote süresi, oyuncu zeminden ayrıldıktan hemen sonra da zıplayabilmesini sağlar.
	if is_on_floor():
		_koyote = KOYOTE_SURE
	else:
		_koyote = maxf(0.0, _koyote - delta)
	if not is_on_floor():
		velocity += get_gravity() * delta

	# Oyuncuya özel input isimlerini prefix ile oluştur.
	var sol := "%s_left" % input_prefix
	var sag := "%s_right" % input_prefix
	var yon := Input.get_axis(sol, sag)
	if yon:
		velocity.x = yon * SPEED
	else:
		velocity.x = move_toward(velocity.x, 0, SPEED)

	if Input.is_action_just_pressed("%s_jump" % input_prefix) and (is_on_floor() or _koyote > 0.0):
		velocity.y = JUMP_VELOCITY
		_koyote = 0.0
		ziplama_sesi.play()

	move_and_slide()
	# Hareket sonrası çarpışma varsa topa itme uygula ve animasyonu güncelle.
	_topa_itme_uygula()
	_guncelle_yon_ve_animasyon(yon)


func _topa_itme_uygula() -> void:
	# Oyuncunun hareket hızına göre topa uygulanacak itme gücünü hesapla.
	var v := get_real_velocity()
	var s := v.length()
	var hiz1 := v / maxf(s, 0.0001)
	var guc: float = minf(ITME_BASE + s * ITME_HIZ_CARPAN, ITME_UST_SIN)
	if v.y < -100.0:
		guc *= 1.1
	guc *= vurus_carpani
	guc = minf(guc, ITME_UST_SIN * maxf(1.0, vurus_carpani))
	var yapti := false
	for i in get_slide_collision_count():
		if yapti:
			break
		var c: KinematicCollision2D = get_slide_collision(i)
		var b := c.get_collider()
		if not (b is RigidBody2D) or not b.is_in_group("ball"):
			continue
		var topb := b as RigidBody2D
		var temas: Vector2 = c.get_position()
		var c_to_merkez: Vector2 = topb.global_position - temas
		if c_to_merkez.length_squared() < 0.25:
			continue
		# Baskı yönü: top yüzeyinde temas noktası -> merkez = oyuncu topu dışa iter (tutarlı)
		var d: Vector2 = c_to_merkez.normalized()
		if s > 5.0:
			d = (d * ITME_AGIR_TEMAS + hiz1 * ITME_AGIR_HIZ).normalized()
		# Aşağı sapan tek vuruş: zıplarken/üst hızda hız yönüne kaydır (y+ = aşağı, y- = yukarı)
		if d.y > 0.1 and s > 8.0 and hiz1.y < -0.12:
			d = (d * 0.45 + Vector2(hiz1.x, minf(hiz1.y, -0.2)) * 0.55).normalized()
		if d.length_squared() < 0.0001:
			continue
		var imp: float = guc
		var goreli: Vector2 = v - topb.linear_velocity
		if goreli.dot(d) > 0.0:
			imp += goreli.dot(d) * ITME_GORELI_EK_CARPAN
		imp = minf(imp, ITME_UST_SIN * 1.4 * maxf(1.0, vurus_carpani))
		topb.apply_impulse(d * imp, temas)
		if is_on_floor() and absf(v.x) > 20.0:
			topb.apply_central_impulse(Vector2(v.x * KOSU_YATAY_CARPAN, 0.0))
		if get_tree().current_scene.has_method("topa_dokunuldu"):
			# Ana sahneye dokunuş bilgisini göndererek faul sayacını güncelle.
			get_tree().current_scene.topa_dokunuldu(input_prefix)
		yapti = true


func _bagla_animasyon(isim: String) -> void:
	# Animasyon varsa ve zaten oynatılmıyorsa başlat.
	if not animated_sprite.sprite_frames or not animated_sprite.sprite_frames.has_animation(isim):
		return
	if animated_sprite.animation != isim:
		animated_sprite.play(isim)


func _guncelle_yon_ve_animasyon(input_yonu: float) -> void:
	# Zeminde, havada veya koşarken doğru animasyonu seç.
	if not is_on_floor():
		_bagla_animasyon(anim_jump)
	elif absf(input_yonu) > 0.0:
		_bagla_animasyon(anim_run)
	else:
		_bagla_animasyon(anim_idle)

	if not is_on_floor():
		if absf(input_yonu) > 0.0:
			animated_sprite.flip_h = input_yonu < 0.0
		elif absf(velocity.x) > 1.0:
			animated_sprite.flip_h = velocity.x < 0.0
	else:
		if absf(input_yonu) > 0.0:
			animated_sprite.flip_h = input_yonu < 0.0
		elif absf(velocity.x) > 1.0:
			animated_sprite.flip_h = velocity.x < 0.0
