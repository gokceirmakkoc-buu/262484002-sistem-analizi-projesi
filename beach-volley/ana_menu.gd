# ***********************************************************
# Adı Soyadı: Gökçe Irmak Koç
# Öğrenci Numarası: 262484002
# ***********************************************************

extends Control

const NASIL_OYNANIR_SAHNESI := preload("res://nasiloynanir.tscn")

# Menüdeki ses ve buton düğümlerini sahneden alır.
@onready var menu_muzik: AudioStreamPlayer2D = $menu_muzik
@onready var oyuna_basla_butonu: Button = $VBoxContainer/Button2
@onready var nasil_oynanir_butonu: Button = $VBoxContainer/Button3
@onready var cikis_butonu: Button = $VBoxContainer/Button4

var nasil_oynanir_penceresi: Control


func _ready() -> void:
	# Butonlara basılınca çalışacak fonksiyonları bağla.
	oyuna_basla_butonu.pressed.connect(_oyuna_basla)
	nasil_oynanir_butonu.pressed.connect(_nasil_oynanir)
	cikis_butonu.pressed.connect(_cikis)

	# Menü müziği varsa çal ve bitince tekrar başlat.
	if menu_muzik.stream:
		menu_muzik.finished.connect(_menu_muzik_bitti)
		menu_muzik.play()


func _menu_muzik_bitti() -> void:
	menu_muzik.play()


func _oyuna_basla() -> void:
	# Ana oyun sahnesine geç.
	get_tree().change_scene_to_file("res://beach_volley.tscn")


func _nasil_oynanir() -> void:
	# Ana menüyü arkada tutup nasıl oynanır penceresini üstte aç.
	if is_instance_valid(nasil_oynanir_penceresi):
		return

	nasil_oynanir_penceresi = NASIL_OYNANIR_SAHNESI.instantiate()
	add_child(nasil_oynanir_penceresi)
	nasil_oynanir_penceresi.tree_exited.connect(_nasil_oynanir_kapandi)


func _nasil_oynanir_kapandi() -> void:
	nasil_oynanir_penceresi = null


func _cikis() -> void:
	# Oyunu kapat.
	get_tree().quit()
