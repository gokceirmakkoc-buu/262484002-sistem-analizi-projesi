# ***********************************************************
# Adı Soyadı: Gökçe Irmak Koç
# Öğrenci Numarası: 262484002
# ***********************************************************

extends RigidBody2D

# Topun aşırı hızlanmasını engelleyen sınırlar.
const HIZ_SINIR := 1750.0
const HIZ_HAVA_SURUKLE := 900.0

func _ready() -> void:
	# Top sahneye girince yerçekimini kısa sürede açarak yumuşak düşüş sağlar.
	var hedef := gravity_scale
	gravity_scale = 0.0
	var tw := get_tree().create_tween()
	tw.tween_property(self, "gravity_scale", hedef, 0.35)

func _integrate_forces(state: PhysicsDirectBodyState2D) -> void:
	# Fizik adımında topun hızını kontrol altında tut.
	var lv: Vector2 = state.linear_velocity
	var uzunluk: float = lv.length()
	if uzunluk > HIZ_SINIR:
		state.linear_velocity = lv * (HIZ_SINIR / uzunluk)
		lv = state.linear_velocity
		uzunluk = HIZ_SINIR
	# Uzun mesafe uçuş: çok yüksek hızda hafif sürükleme (lineer sönümle birlikte okunur)
	if uzunluk > HIZ_HAVA_SURUKLE:
		var s: float = (uzunluk - HIZ_HAVA_SURUKLE) * 0.00035
		state.linear_velocity = lv * (1.0 - minf(s, 0.12))
	if lock_rotation:
		# Dönüş kilitliyse fizik motorunun verdiği açısal hızı sıfırla.
		state.angular_velocity = 0.0
