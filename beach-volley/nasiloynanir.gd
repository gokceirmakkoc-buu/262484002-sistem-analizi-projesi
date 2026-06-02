# ***********************************************************
# Adı Soyadı: Gökçe Irmak Koç
# Öğrenci Numarası: 262484002
# ***********************************************************
extends Control

@onready var kapatma_butonu: Button = $Button


func _ready() -> void:
	kapatma_butonu.pressed.connect(_kapat)
	kapatma_butonu.grab_focus()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		_kapat()
		get_viewport().set_input_as_handled()


func _kapat() -> void:
	queue_free()
