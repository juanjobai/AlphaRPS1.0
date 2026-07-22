extends Control

# ============================================================
# MENU.GD - Pantalla de inicio (Escena_Menu)
# UI armada 100% por código con cuadros de color simples,
# como pediste, para poder probar sin assets todavía.
# ============================================================

func _ready() -> void:
	_construir_ui()

func _construir_ui() -> void:
	var fondo := ColorRect.new()
	fondo.color = Color(0.1, 0.12, 0.16)
	fondo.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(fondo)

	var centro := CenterContainer.new()
	centro.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(centro)

	var contenedor := VBoxContainer.new()
	contenedor.custom_minimum_size = Vector2(320, 220)
	contenedor.add_theme_constant_override("separation", 16)
	centro.add_child(contenedor)

	var titulo := Label.new()
	titulo.text = "PPT: Baraja de Reyes"
	titulo.add_theme_font_size_override("font_size", 30)
	titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	contenedor.add_child(titulo)

	var subtitulo := Label.new()
	subtitulo.text = "(build de prueba - arte placeholder)"
	subtitulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	contenedor.add_child(subtitulo)

	var btn_jugar := Button.new()
	btn_jugar.text = "Jugar"
	btn_jugar.custom_minimum_size = Vector2(220, 44)
	btn_jugar.pressed.connect(_on_jugar_pressed)
	contenedor.add_child(btn_jugar)

	var btn_creditos := Button.new()
	btn_creditos.text = "Créditos"
	btn_creditos.custom_minimum_size = Vector2(220, 44)
	btn_creditos.pressed.connect(_on_creditos_pressed)
	contenedor.add_child(btn_creditos)

	var btn_salir := Button.new()
	btn_salir.text = "Salir"
	btn_salir.custom_minimum_size = Vector2(220, 44)
	btn_salir.pressed.connect(_on_salir_pressed)
	contenedor.add_child(btn_salir)

func _on_jugar_pressed() -> void:
	Global.reiniciar_partida()
	get_tree().change_scene_to_file("res://scenes/Escena_Juego.tscn")

func _on_creditos_pressed() -> void:
	# SUGERENCIA: esto es un placeholder de texto. Cuando definan la
	# narrativa/lore pueden reemplazar esto por un popup o escena dedicada.
	print("Créditos: pendiente de contenido narrativo y de arte.")

func _on_salir_pressed() -> void:
	get_tree().quit()
