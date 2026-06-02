# ***********************************************************
# Adı Soyadı: Gökçe Irmak Koç
# Öğrenci Numarası: 262484002
# ***********************************************************
extends Node2D

# Bulutların saniyede ne kadar sola kayacağını belirler.
@export var kayma_hizi: float = 24.0
## Bulut paterninin yatay tekrar genişliği; ArkaPlan genişliğiyle aynı tut (sorunsuz döngü)
@export var dongu_genisligi: float = 1148.0

func _ready() -> void:
	# Sahne içinde kaydırılacak bir bulut yoksa işlem yapma.
	if get_child_count() < 1:
		return
	# İçerik tek grupta: aynı seriyi sağa offset ile ekle = sonsuz şerit
	if get_child_count() == 1:
		var birinci := get_child(0) as Node2D
		if birinci == null:
			return
		# İlk bulut grubunu kopyalayıp yanına koyarak kesintisiz döngü hazırla.
		var kopya := birinci.duplicate() as Node2D
		kopya.name = str(birinci.name) + "_kopya"
		add_child(kopya)
		kopya.position = birinci.position + Vector2(dongu_genisligi, 0.0)


func _process(delta: float) -> void:
	# Her karede çalışır; delta sayesinde hız bilgisayardan bağımsız kalır.
	if get_child_count() < 1:
		return
	var adim: float = kayma_hizi * delta
	# Tüm bulut parçalarını sola doğru kaydır.
	for c in get_children():
		(c as Node2D).position.x -= adim
	# Ekranın solundan çıkan parçayı tekrar sağ tarafa taşı.
	for c in get_children():
		if (c as Node2D).position.x <= -dongu_genisligi:
			(c as Node2D).position.x += 2.0 * dongu_genisligi
