extends Control

# ============================================================
# MAIN.GD - Controlador de combate (Escena_Juego)
#
# Implementa del GDD:
#   - 2.2 Habilidades por palo (Oros, Copas, Espadas, Bastos)
#   - 2.3 Gestión de mano (mano de 3 cartas, asignación manual)
#   - 2.4 Modificadores pasivos / comodines (los 3 de ejemplo del GDD)
#   - 3. Flujo de ronda (robo -> selección -> turno rival -> resolución)
#   - 4. Progresión por "Mesas" (meta de puntos creciente)
#
# NO implementa (según lo pedido):
#   - 2.1 Fase de apuestas (bluffing)
#   - Narrativa / lore
#
# La UI se arma 100% por código con ColorRect/Label/Button, sin
# assets, para poder probar la mecánica ya mismo.
# ============================================================

enum Opcion { PIEDRA, PAPEL, TIJERAS }
const NOMBRES_OPCION := ["Piedra", "Papel", "Tijeras"]

# SUGERENCIA: el GDD no fija un límite de rondas por mesa, solo dice
# "manteniendo el mismo límite de rondas". Puse 10 como valor de prueba;
# es fácil de ajustar acá o mover a Global para que varíe por mesa.
const RONDAS_POR_MESA := 10

var mazo: Mazo
var mano_jugador: Array = []
var mano_rival: Array = []

var puntos_jugador: int = 0
var puntos_rival: int = 0
var meta_puntos: int = 50
var rondas_restantes: int = RONDAS_POR_MESA

var escudo_jugador: int = 0   # Otorgado por Copas: absorbe puntos futuros del rival
var escudo_rival: int = 0
var movimiento_bot_predeterminado: int = -1  # Efecto de Bastos (aturdir)
var rey_bastos_usado_esta_partida: bool = false

var indice_carta_seleccionada: int = -1
var movimiento_bot_pendiente: Dictionary = {}
var esperando_confirmacion: bool = false

# --- Referencias UI ---
var lbl_mesa: Label
var lbl_meta: Label
var lbl_rondas: Label
var lbl_puntos_jugador: Label
var lbl_puntos_rival: Label
var lbl_resultado: Label
var lbl_rival_revelado: Label
var contenedor_mano: HBoxContainer
var contenedor_movimientos: HBoxContainer
var btn_rey_bastos: Button
var btn_confirmar: Button
var botones_carta: Array = []

const COLOR_PALO := {
	"Oros": Color(0.85, 0.65, 0.13),
	"Copas": Color(0.3, 0.6, 0.9),
	"Espadas": Color(0.75, 0.75, 0.78),
	"Bastos": Color(0.4, 0.7, 0.35)
}

func _ready() -> void:
	mazo = Mazo.new()
	meta_puntos = Global.obtener_meta_actual()
	mano_jugador = mazo.robar_mano(3)
	mano_rival = mazo.robar_mano(3)
	_construir_ui()
	_actualizar_labels()

# ------------------------------------------------------------
# CONSTRUCCIÓN DE UI
# ------------------------------------------------------------
func _construir_ui() -> void:
	var fondo := ColorRect.new()
	fondo.color = Color(0.09, 0.1, 0.13)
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
	raiz.add_theme_constant_override("separation", 12)
	margen.add_child(raiz)

	# --- Barra superior: mesa / meta / rondas / comodín activo ---
	var barra_superior := HBoxContainer.new()
	barra_superior.add_theme_constant_override("separation", 24)
	raiz.add_child(barra_superior)

	lbl_mesa = Label.new()
	barra_superior.add_child(lbl_mesa)
	lbl_meta = Label.new()
	barra_superior.add_child(lbl_meta)
	lbl_rondas = Label.new()
	barra_superior.add_child(lbl_rondas)

	var espaciador := Control.new()
	espaciador.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	barra_superior.add_child(espaciador)

	btn_rey_bastos = Button.new()
	btn_rey_bastos.text = "Rey de Bastos: forzar cambio del rival"
	btn_rey_bastos.disabled = true
	btn_rey_bastos.pressed.connect(_on_rey_bastos_pressed)
	barra_superior.add_child(btn_rey_bastos)

	# --- Puntajes ---
	var barra_puntos := HBoxContainer.new()
	barra_puntos.add_theme_constant_override("separation", 40)
	raiz.add_child(barra_puntos)

	lbl_puntos_jugador = Label.new()
	lbl_puntos_jugador.add_theme_font_size_override("font_size", 22)
	barra_puntos.add_child(lbl_puntos_jugador)

	lbl_puntos_rival = Label.new()
	lbl_puntos_rival.add_theme_font_size_override("font_size", 22)
	barra_puntos.add_child(lbl_puntos_rival)

	# --- Aviso de Bastos (revela movimiento rival) + resultado de ronda ---
	lbl_rival_revelado = Label.new()
	lbl_rival_revelado.add_theme_color_override("font_color", Color(0.9, 0.6, 0.2))
	raiz.add_child(lbl_rival_revelado)

	lbl_resultado = Label.new()
	lbl_resultado.autowrap_mode = TextServer.AUTOWRAP_WORD
	lbl_resultado.custom_minimum_size = Vector2(0, 70)
	raiz.add_child(lbl_resultado)

	var separador := Control.new()
	separador.size_flags_vertical = Control.SIZE_EXPAND_FILL
	raiz.add_child(separador)

	# --- Mano del jugador ---
	var titulo_mano := Label.new()
	titulo_mano.text = "Tu mano (elegí una carta):"
	raiz.add_child(titulo_mano)

	contenedor_mano = HBoxContainer.new()
	contenedor_mano.add_theme_constant_override("separation", 12)
	raiz.add_child(contenedor_mano)

	# --- Movimientos ---
	var titulo_mov := Label.new()
	titulo_mov.text = "Elegí tu movimiento:"
	raiz.add_child(titulo_mov)

	contenedor_movimientos = HBoxContainer.new()
	contenedor_movimientos.add_theme_constant_override("separation", 12)
	raiz.add_child(contenedor_movimientos)

	for i in range(3):
		var btn := Button.new()
		btn.text = NOMBRES_OPCION[i]
		btn.custom_minimum_size = Vector2(120, 44)
		btn.pressed.connect(_on_movimiento_pressed.bind(i))
		contenedor_movimientos.add_child(btn)

	btn_confirmar = Button.new()
	btn_confirmar.text = "Confirmar y revelar"
	btn_confirmar.custom_minimum_size = Vector2(0, 44)
	btn_confirmar.visible = false
	btn_confirmar.pressed.connect(_on_confirmar_pressed)
	raiz.add_child(btn_confirmar)

	_refrescar_mano_ui()

# ------------------------------------------------------------
# MANO DEL JUGADOR (2.3 Gestión de mano)
# ------------------------------------------------------------
func _refrescar_mano_ui() -> void:
	for c in botones_carta:
		c.queue_free()
	botones_carta.clear()

	for i in range(mano_jugador.size()):
		var carta = mano_jugador[i]
		var btn := Button.new()
		btn.custom_minimum_size = Vector2(90, 110)
		btn.text = "%s\n%s" % [str(carta["valor"]), carta["palo"]]
		btn.add_theme_color_override("font_color", COLOR_PALO.get(carta["palo"], Color.WHITE))
		btn.toggle_mode = true
		btn.button_pressed = (i == indice_carta_seleccionada)
		btn.disabled = esperando_confirmacion
		btn.pressed.connect(_on_carta_pressed.bind(i))
		contenedor_mano.add_child(btn)
		botones_carta.append(btn)

func _on_carta_pressed(indice: int) -> void:
	if esperando_confirmacion:
		return
	indice_carta_seleccionada = indice
	_refrescar_mano_ui()

# ------------------------------------------------------------
# SELECCIÓN DE MOVIMIENTO Y CONFIRMACIÓN
# ------------------------------------------------------------
func _on_movimiento_pressed(movimiento: int) -> void:
	if esperando_confirmacion:
		return
	if indice_carta_seleccionada == -1:
		lbl_resultado.text = "Primero elegí una carta de tu mano."
		return

	movimiento_bot_pendiente = _generar_movimiento_bot()
	movimiento_bot_pendiente["movimiento_jugador"] = movimiento

	esperando_confirmacion = true
	btn_confirmar.visible = true
	_refrescar_mano_ui()

	var carta_elegida = mano_jugador[indice_carta_seleccionada]
	lbl_resultado.text = "Jugaste %s con el %s de %s. Confirmá para revelar la jugada rival." % [
		NOMBRES_OPCION[movimiento], str(carta_elegida["valor"]), carta_elegida["palo"]
	]

	btn_rey_bastos.disabled = not (Global.tiene_comodin("rey_bastos") and not rey_bastos_usado_esta_partida)

func _generar_movimiento_bot() -> Dictionary:
	var indice: int = randi() % mano_rival.size()
	var movimiento: int
	if movimiento_bot_predeterminado != -1:
		# Efecto de Bastos de la ronda anterior: ya sabemos qué va a jugar
		movimiento = movimiento_bot_predeterminado
		movimiento_bot_predeterminado = -1
		lbl_rival_revelado.text = ""
	else:
		movimiento = randi() % 3
	return {"indice": indice, "movimiento": movimiento}

func _on_rey_bastos_pressed() -> void:
	if not esperando_confirmacion or rey_bastos_usado_esta_partida:
		return
	rey_bastos_usado_esta_partida = true
	btn_rey_bastos.disabled = true
	movimiento_bot_pendiente["movimiento"] = randi() % 3
	lbl_resultado.text += "\n(Usaste al Rey de Bastos: el rival tuvo que cambiar su elección.)"

func _on_confirmar_pressed() -> void:
	_resolver_ronda()

# ------------------------------------------------------------
# RESOLUCIÓN DE RONDA
# ------------------------------------------------------------
func _resolver_ronda() -> void:
	var mov_jugador: int = movimiento_bot_pendiente["movimiento_jugador"]
	var mov_rival: int = movimiento_bot_pendiente["movimiento"]
	var carta_jugador: Dictionary = mano_jugador[indice_carta_seleccionada]
	var carta_rival: Dictionary = mano_rival[movimiento_bot_pendiente["indice"]]

	var resultado_texto := "Vos: %s (%s de %s)  |  Rival: %s (%s de %s)\n" % [
		NOMBRES_OPCION[mov_jugador], str(carta_jugador["valor"]), carta_jugador["palo"],
		NOMBRES_OPCION[mov_rival], str(carta_rival["valor"]), carta_rival["palo"]
	]

	if mov_jugador == mov_rival:
		resultado_texto += "Empate. Ninguno suma puntos esta ronda."
	else:
		var jugador_gana: bool = _jugador_gana(mov_jugador, mov_rival)
		var carta_ganadora: Dictionary = carta_jugador if jugador_gana else carta_rival
		var puntos_ronda: int = _aplicar_efecto_palo(carta_ganadora, jugador_gana)

		# Comodín "Tijeras Oxidadas": se activa por el MOVIMIENTO ganador
		# (Tijeras), no por el palo "Espadas" -> por eso va aparte.
		if Global.tiene_comodin("tijeras_oxidadas"):
			var mov_ganador: int = mov_jugador if jugador_gana else mov_rival
			if mov_ganador == Opcion.TIJERAS:
				if jugador_gana:
					puntos_rival = max(0, puntos_rival - 5)
				else:
					puntos_jugador = max(0, puntos_jugador - 5)

		if jugador_gana:
			puntos_jugador += puntos_ronda
			resultado_texto += "¡Ganaste la ronda! +%d puntos." % puntos_ronda
		else:
			puntos_rival += puntos_ronda
			resultado_texto += "Perdiste la ronda. El rival suma %d puntos." % puntos_ronda

		if movimiento_bot_predeterminado != -1:
			lbl_rival_revelado.text = "Aturdiste al rival: su próximo movimiento será %s." % NOMBRES_OPCION[movimiento_bot_predeterminado]

	lbl_resultado.text = resultado_texto

	# Descartar cartas jugadas y reponer mano a 3 cartas
	mano_jugador.remove_at(indice_carta_seleccionada)
	mano_jugador.append(mazo.robar_carta())
	mano_rival.remove_at(movimiento_bot_pendiente["indice"])
	mano_rival.append(mazo.robar_carta())

	indice_carta_seleccionada = -1
	esperando_confirmacion = false
	btn_confirmar.visible = false
	btn_rey_bastos.disabled = true
	movimiento_bot_pendiente = {}
	rondas_restantes -= 1

	_refrescar_mano_ui()
	_actualizar_labels()
	_revisar_fin_mesa()

func _jugador_gana(mov_jugador: int, mov_rival: int) -> bool:
	return (mov_jugador == Opcion.PIEDRA and mov_rival == Opcion.TIJERAS) \
		or (mov_jugador == Opcion.PAPEL and mov_rival == Opcion.PIEDRA) \
		or (mov_jugador == Opcion.TIJERAS and mov_rival == Opcion.PAPEL)

# ------------------------------------------------------------
# EFECTOS POR PALO (2.2 del GDD)
#
# Decisiones de diseño / SUGERENCIAS (el GDD las deja abiertas,
# ajustalas a gusto):
#  - Oros: duplica los puntos que otorga la carta ganadora.
#  - Espadas: además de los puntos normales, resta mitad del valor
#    directo al puntaje del rival ("daño directo").
#  - Copas: en vez de elegir entre "curar" o "escudo", implementé
#    un escudo automático (mitad del valor) que absorbe puntos que
#    el rival te haría perder en rondas FUTURAS. Es fácil de cambiar
#    a "sumar puntos propios" si preferís ese enfoque de "cura".
#  - Bastos: revela el movimiento del rival en la ronda siguiente.
# ------------------------------------------------------------
func _aplicar_efecto_palo(carta_ganadora: Dictionary, jugador_gana: bool) -> int:
	var valor: int = carta_ganadora["valor"]

	# Comodín: La Copa de Plata (los "7" valen 20)
	if Global.tiene_comodin("copa_plata") and valor == 7:
		valor = 20

	var puntos: int = valor
	var palo: String = carta_ganadora["palo"]

	match palo:
		"Oros":
			puntos *= 2
		"Espadas":
			var danio: int = int(floor(valor / 2.0))
			if jugador_gana:
				puntos_rival = max(0, puntos_rival - danio)
			else:
				puntos_jugador = max(0, puntos_jugador - danio)
		"Copas":
			var proteccion: int = int(floor(valor / 2.0))
			if jugador_gana:
				escudo_jugador += proteccion
			else:
				escudo_rival += proteccion
		"Bastos":
			if jugador_gana:
				movimiento_bot_predeterminado = randi() % 3

	# Aplicar escudo defensivo (otorgado por Copas) sobre los puntos entrantes
	if jugador_gana and escudo_rival > 0:
		var absorbido: int = min(escudo_rival, puntos)
		escudo_rival -= absorbido
		puntos -= absorbido
	elif not jugador_gana and escudo_jugador > 0:
		var absorbido2: int = min(escudo_jugador, puntos)
		escudo_jugador -= absorbido2
		puntos -= absorbido2

	return puntos

# ------------------------------------------------------------
# LABELS / FIN DE MESA
# ------------------------------------------------------------
func _actualizar_labels() -> void:
	lbl_mesa.text = "Mesa %d" % Global.mesa_actual
	lbl_meta.text = "Meta: %d pts" % meta_puntos
	lbl_rondas.text = "Rondas restantes: %d" % rondas_restantes
	lbl_puntos_jugador.text = "Vos: %d" % puntos_jugador
	if escudo_jugador > 0:
		lbl_puntos_jugador.text += "  (escudo: %d)" % escudo_jugador
	lbl_puntos_rival.text = "Rival: %d" % puntos_rival
	if escudo_rival > 0:
		lbl_puntos_rival.text += "  (escudo: %d)" % escudo_rival

func _revisar_fin_mesa() -> void:
	if puntos_jugador >= meta_puntos:
		Global.registrar_victoria(puntos_jugador)
		get_tree().change_scene_to_file("res://scenes/Escena_Tienda.tscn")
	elif rondas_restantes <= 0:
		lbl_resultado.text += "\n\n¡Se acabaron las rondas! No alcanzaste la meta. Volviendo al menú..."
		_desactivar_controles()
		await get_tree().create_timer(2.5).timeout
		get_tree().change_scene_to_file("res://scenes/Escena_Menu.tscn")

func _desactivar_controles() -> void:
	for b in contenedor_movimientos.get_children():
		b.disabled = true
	for b in botones_carta:
		b.disabled = true
	btn_confirmar.disabled = true
	btn_rey_bastos.disabled = true
