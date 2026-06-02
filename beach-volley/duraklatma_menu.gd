# ***********************************************************
# Adı Soyadı: Gökçe Irmak Koç
# Öğrenci Numarası: 262484002
# ***********************************************************
extends Control
 
func _unhandled_input(event: InputEvent) -> void:
	# Menü görünür değilse veya oyun duraklatılmadıysa tuşu yok say.
	if not visible or not get_tree().paused:
		return
	# ESC'ye tekrar basınca oyun sahnesindeki devam et fonksiyonunu çağır.
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		var oyun_sahnesi := get_tree().current_scene
		if oyun_sahnesi and oyun_sahnesi.has_method("_devam_et"):
			oyun_sahnesi._devam_et()
			get_viewport().set_input_as_handled()
