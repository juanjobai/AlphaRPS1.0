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
# CAMBIO IMPORTANTE: ya no hay límite de rondas. Cada mesa termina
# cuando alguno de los dos (jugador o rival) llega primero a la
# meta de puntos. La lógica del rival ahora vive en clases separadas
# (carpeta scripts/rivales/) que heredan de RivalBase, para poder
# tener varios "jefes" distintos sin duplicar código de combate.
#
# La UI se arma 100% por código con ColorRect/Label/Button, sin
# assets, para poder probar la mecánica ya mismo.
# ============================================================

var mazo: Mazo
var mano_jugador: Array = []
var mano_rival: Array = []

var puntos_jugador: int = 0
var puntos_rival: int = 0
var meta_puntos: int = 50

var escudo_jugador: int = 0   # Otorgado por Copas: absorbe puntos futuros del rival
var escudo_rival: int = 0
# Efecto de Bastos (aturdir). Guarda lo que devolvió
# rival_actual.recibir_aturdimiento(): {"movimiento_forzado": int, "pista": String}.
# Vacío ({}) significa "no hay aturdimiento pendiente". El rival actual
# es quien decide qué tan literal es la promesa (ver RivalMunicion vs
# RivalPatron) — Main.gd solo la transporta de una ronda a la siguiente.
var aturdimiento_pendiente: Dictionary = {}
var rey_bastos_usado_esta_partida: bool = false

var indice_carta_seleccionada: int = -1
var movimiento_bot_pendiente: Dictionary = {}
var esperando_confirmacion: bool = false

# --- Rival actual (Rival 1, 2 o 3 según la mesa) ---
var rival_actual: RivalBase
var mov_jugador_anterior: int = -1
var jugador_gano_ronda_anterior: bool = false

# --- Referencias UI ---
var lbl_mesa: Label
var lbl_meta: Label
var lbl_rival_nombre: Label
var lbl_puntos_jugador: Label
var lbl_puntos_rival: Label
var lbl_resultado: Label
var lbl_rival_revelado: Label
var lbl_pista: Label
var lbl_estado_rival: Label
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

	rival_actual = _crear_rival_para_mesa(Global.mesa_actual)
	rival_actual.iniciar_mesa()

	_construir_ui()
	_iniciar_ronda_actual()
	_actualizar_labels()

# ------------------------------------------------------------
# SELECCIÓN DE RIVAL SEGÚN LA MESA
#
# SUGERENCIA: es el único lugar que conoce las clases concretas de
# rival. Para agregar un "Rival 4" en el futuro, solo hace falta
# crear su script en scripts/rivales/ y sumar un caso acá.
# Por ahora, a partir de la mesa 3 se repite el Rival de Afinidad
# (todavía no hay más "jefes" definidos); ajustalo cuando agreguen
# más mesas según el roadmap del GDD.
# ------------------------------------------------------------
func _crear_rival_para_mesa(mesa: int) -> RivalBase:
	match mesa:
		1:
			return RivalMunicion.new()
		2:
			return RivalPatron.new()
		_:
			return RivalAfinidad.new()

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

	# --- Barra superior: mesa / rival / meta / comodín activo ---
	var barra_superior := HBoxContainer.new()
	barra_superior.add_theme_constant_override("separation", 24)
	raiz.add_child(barra_superior)

	lbl_mesa = Label.new()
	barra_superior.add_child(lbl_mesa)
	lbl_rival_nombre = Label.new()
	barra_superior.add_child(lbl_rival_nombre)
	lbl_meta = Label.new()
	barra_superior.add_child(lbl_meta)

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

	# --- Estado propio del rival (ej: munición restante) ---
	lbl_estado_rival = Label.new()
	lbl_estado_rival.add_theme_color_override("font_color", Color(0.7, 0.75, 0.8))
	raiz.add_child(lbl_estado_rival)

	# --- Pista del rival (ej: "El rival prepara una carta de Oros") ---
	lbl_pista = Label.new()
	lbl_pista.add_theme_color_override("font_color", Color(0.6, 0.8, 0.95))
	raiz.add_child(lbl_pista)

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
		btn.text = Global.NOMBRES_OPCION[i]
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
# INICIO DE RONDA (pista del rival + estado, antes de que el
# jugador elija carta/movimiento)
# ------------------------------------------------------------
func _iniciar_ronda_actual() -> void:
	var pista: String = rival_actual.preparar_ronda(mano_rival)
	lbl_pista.text = pista

	# Si en la ronda anterior el jugador aturdió al rival, mostramos acá
	# la pista de ESE efecto (viene de rival_actual.recibir_aturdimiento(),
	# ya sea exacta como en Munición o ambigua como en el Vengativo).
	if not aturdimiento_pendiente.is_empty():
		lbl_rival_revelado.text = aturdimiento_pendiente.get("pista", "")
	else:
		lbl_rival_revelado.text = ""

	lbl_estado_rival.text = rival_actual.obtener_estado_ui()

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
		Global.NOMBRES_OPCION[movimiento], str(carta_elegida["valor"]), carta_elegida["palo"]
	]

	btn_rey_bastos.disabled = not (Global.tiene_comodin("rey_bastos") and not rey_bastos_usado_esta_partida)

# Delega SIEMPRE en el rival actual (RivalBase) la elección de carta +
# movimiento. El efecto de Bastos ya no fuerza nada por fuera: solo viaja
# como un dato más dentro de "contexto" (movimiento_forzado), y es cada
# rival quien decide en su propio elegir_jugada() si lo respeta y en qué
# condiciones (ver RivalMunicion, que lo valida contra su munición, y
# RivalPatron, que lo ignora a propósito para no romper su patrón).
func _generar_movimiento_bot() -> Dictionary:
	var contexto := {
		"mov_jugador_anterior": mov_jugador_anterior,
		"jugador_gano_ronda_anterior": jugador_gano_ronda_anterior,
		"movimiento_forzado": aturdimiento_pendiente.get("movimiento_forzado", -1)
	}
	aturdimiento_pendiente = {}
	lbl_rival_revelado.text = ""
	return rival_actual.elegir_jugada(mano_rival, contexto)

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
		Global.NOMBRES_OPCION[mov_jugador], str(carta_jugador["valor"]), carta_jugador["palo"],
		Global.NOMBRES_OPCION[mov_rival], str(carta_rival["valor"]), carta_rival["palo"]
	]

	var jugador_gana: bool = false
	var hubo_empate: bool = (mov_jugador == mov_rival)

	if hubo_empate:
		resultado_texto += "Empate. Ninguno suma puntos esta ronda."
	else:
		jugador_gana = _jugador_gana(mov_jugador, mov_rival)
		var carta_ganadora: Dictionary = carta_jugador if jugador_gana else carta_rival
		var puntos_ronda: int = _aplicar_efecto_palo(carta_ganadora, jugador_gana)

		# Comodín "Tijeras Oxidadas": se activa por el MOVIMIENTO ganador
		# (Tijeras), no por el palo "Espadas" -> por eso va aparte.
		if Global.tiene_comodin("tijeras_oxidadas"):
			var mov_ganador: int = mov_jugador if jugador_gana else mov_rival
			if mov_ganador == Global.Opcion.TIJERAS:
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

	lbl_resultado.text = resultado_texto

	# Le avisamos al rival cómo terminó, para que los que tienen
	# memoria (ej. RivalPatron) puedan reaccionar la próxima ronda.
	rival_actual.registrar_resultado_ronda(mov_jugador, mov_rival, jugador_gana)
	mov_jugador_anterior = mov_jugador
	jugador_gano_ronda_anterior = (not hubo_empate) and jugador_gana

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

	_refrescar_mano_ui()
	_actualizar_labels()

	# Si la mesa no terminó, preparamos la pista/estado de la ronda
	# que sigue antes de que el jugador vuelva a elegir.
	if not _revisar_fin_mesa():
		_iniciar_ronda_actual()

func _jugador_gana(mov_jugador: int, mov_rival: int) -> bool:
	return (mov_jugador == Global.Opcion.PIEDRA and mov_rival == Global.Opcion.TIJERAS) \
		or (mov_jugador == Global.Opcion.PAPEL and mov_rival == Global.Opcion.PIEDRA) \
		or (mov_jugador == Global.Opcion.TIJERAS and mov_rival == Global.Opcion.PAPEL)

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
				# Ya no se decide acá "a lo bruto" qué va a jugar el
				# rival: se le pregunta a él. Cada rival responde según
				# su propia mecánica (ver recibir_aturdimiento() en
				# RivalBase y sus hijos). El resultado se muestra recién
				# al empezar la ronda siguiente, en _iniciar_ronda_actual().
				aturdimiento_pendiente = rival_actual.recibir_aturdimiento(mano_rival)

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
	lbl_rival_nombre.text = "Rival: %s" % rival_actual.nombre
	lbl_meta.text = "Meta: %d pts" % meta_puntos
	lbl_puntos_jugador.text = "Vos: %d" % puntos_jugador
	if escudo_jugador > 0:
		lbl_puntos_jugador.text += "  (escudo: %d)" % escudo_jugador
	lbl_puntos_rival.text = "Rival: %d" % puntos_rival
	if escudo_rival > 0:
		lbl_puntos_rival.text += "  (escudo: %d)" % escudo_rival
	lbl_estado_rival.text = rival_actual.obtener_estado_ui()

# Devuelve true si la mesa terminó (victoria o derrota), para que
# _resolver_ronda() sepa si tiene que preparar la ronda siguiente.
func _revisar_fin_mesa() -> bool:
	if puntos_jugador >= meta_puntos:
		Global.registrar_victoria(puntos_jugador)
		get_tree().change_scene_to_file("res://scenes/Escena_Tienda.tscn")
		return true
	elif puntos_rival >= meta_puntos:
		lbl_resultado.text += "\n\n¡%s alcanzó la meta antes que vos! Partida terminada. Volviendo al menú..." % rival_actual.nombre
		_desactivar_controles()
		_terminar_por_derrota()
		return true
	return false

func _terminar_por_derrota() -> void:
	await get_tree().create_timer(2.5).timeout
	get_tree().change_scene_to_file("res://scenes/Escena_Menu.tscn")

func _desactivar_controles() -> void:
	for b in contenedor_movimientos.get_children():
		b.disabled = true
	for b in botones_carta:
		b.disabled = true
	btn_confirmar.disabled = true
	btn_rey_bastos.disabled = true
