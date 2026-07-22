extends Control

# ============================================================
# TIENDA.GD - Interfaz entre partidas (Escena_Tienda)
# Permite comprar los comodines definidos en Global.gd (2.4 del GDD).
# ============================================================

var lbl_puntos: Label
var contenedor_comodines: VBoxContainer

func _ready() -> void:
	_construir_ui()

func _construir_ui() -> void:
	var fondo := ColorRect.new()
	fondo.color = Color(0.12, 0.09, 0.14)
	fondo.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(fondo)

	var margen := MarginContainer.new()
	margen.set_anchors_preset(Control.PRESET_FULL_RECT)
	margen.add_theme_constant_override("margin_left", 24)
	margen.add_theme_constant_override("margin_right", 24)
	margen.add_theme_constant_override("margin_top", 16)
	margen.add_theme_constant_override("margin_bottom", 16)
	add_child(margen)

	var raiz := VBoxContainer.new()
	raiz.add_theme_constant_override("separation", 16)
	margen.add_child(raiz)

	var titulo := Label.new()
	titulo.text = "Tienda — Mesa %d superada" % max(1, Global.mesa_actual - 1)
	titulo.add_theme_font_size_override("font_size", 26)
	raiz.add_child(titulo)

	lbl_puntos = Label.new()
	raiz.add_child(lbl_puntos)

	contenedor_comodines = VBoxContainer.new()
	contenedor_comodines.add_theme_constant_override("separation", 8)
	raiz.add_child(contenedor_comodines)

	var btn_continuar := Button.new()
	btn_continuar.text = "Continuar a la siguiente mesa"
	btn_continuar.custom_minimum_size = Vector2(280, 44)
	btn_continuar.pressed.connect(_on_continuar_pressed)
	raiz.add_child(btn_continuar)

	_refrescar()

func _refrescar() -> void:
	lbl_puntos.text = "Puntos disponibles: %d" % Global.puntos_acumulados_totales

	for c in contenedor_comodines.get_children():
		c.queue_free()

	for id in Global.comodines_disponibles.keys():
		var datos = Global.comodines_disponibles[id]
		var fila := HBoxContainer.new()
		fila.add_theme_constant_override("separation", 12)

		var info := Label.new()
		if Global.tiene_comodin(id):
			info.text = "%s (ADQUIRIDO) — %s" % [datos["nombre"], datos["descripcion"]]
		else:
			info.text = "%s (%d pts) — %s" % [datos["nombre"], datos["costo"], datos["descripcion"]]
		info.custom_minimum_size = Vector2(600, 0)
		info.autowrap_mode = TextServer.AUTOWRAP_WORD
		fila.add_child(info)

		var btn := Button.new()
		if Global.tiene_comodin(id):
			btn.text = "Comprado"
			btn.disabled = true
		else:
			btn.text = "Comprar"
			btn.disabled = Global.puntos_acumulados_totales < int(datos["costo"])
			btn.pressed.connect(_on_comprar_pressed.bind(id))
		fila.add_child(btn)

		contenedor_comodines.add_child(fila)

func _on_comprar_pressed(id: String) -> void:
	Global.comprar_comodin(id)
	_refrescar()

func _on_continuar_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/Escena_Juego.tscn")
