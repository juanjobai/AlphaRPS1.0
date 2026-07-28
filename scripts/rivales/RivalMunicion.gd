extends RivalBase
class_name RivalMunicion

# ============================================================
# RIVAL 1 - "Sistema de Munición"
#
# Empieza la mesa con 3 Piedras, 3 Papeles y 3 Tijeras. Cada vez
# que juega una opción se descuenta una unidad de esa munición.
# Solo puede elegir entre las opciones que todavía tiene.
#
# Cuando se agotan las tres, se recarga el inventario completo
# automáticamente (esto reemplaza al viejo límite de rondas: la
# partida sigue, el rival simplemente vuelve a tener munición).
# ============================================================

var municion: Dictionary = {}

func _init() -> void:
	nombre = "Rival de Munición"

func iniciar_mesa() -> void:
	municion = {
		Global.Opcion.PIEDRA: 3,
		Global.Opcion.PAPEL: 3,
		Global.Opcion.TIJERAS: 3
	}

func elegir_jugada(mano_rival: Array, contexto: Dictionary) -> Dictionary:
	# 1) Validar qué movimientos tiene disponibles (munición > 0).
	var disponibles: Array = []
	for movimiento in municion.keys():
		if municion[movimiento] > 0:
			disponibles.append(movimiento)

	# Se quedó sin munición de los tres tipos -> recarga y sigue jugando.
	if disponibles.is_empty():
		iniciar_mesa()
		disponibles = municion.keys()

	# 2) Mecánica base de la mesa: elegir al azar entre lo disponible.
	var movimiento: int = disponibles[randi() % disponibles.size()]

	# 3) Efecto especial del jugador (aturdimiento de Bastos): si el
	# rival se había comprometido a un movimiento en recibir_aturdimiento(),
	# se respeta ACÁ, validando de nuevo que siga disponible (por si su
	# munición cambió entre que se prometió y que se juega). Si ya no
	# está disponible, se ignora en silencio y queda la elección al azar
	# del paso anterior — nunca se fuerza un movimiento imposible.
	var forzado: int = contexto.get("movimiento_forzado", -1)
	if forzado != -1 and disponibles.has(forzado):
		movimiento = forzado

	municion[movimiento] -= 1
	var indice: int = randi() % mano_rival.size()
	return {"indice": indice, "movimiento": movimiento}

## Efecto de aturdimiento (Bastos): promete jugar un movimiento que
## SÍ tiene disponible ahora mismo. Nunca promete algo con 0 municion.
func recibir_aturdimiento(_mano_rival: Array) -> Dictionary:
	var disponibles: Array = []
	for movimiento in municion.keys():
		if municion[movimiento] > 0:
			disponibles.append(movimiento)

	if disponibles.is_empty():
		# No debería pasar (elegir_jugada recarga automáticamente antes
		# de que esto se llame), pero por las dudas no prometemos nada.
		return {
			"movimiento_forzado": -1,
			"pista": "El rival quedó aturdido, pero se quedó sin munición para reaccionar."
		}

	var elegido: int = disponibles[randi() % disponibles.size()]
	return {
		"movimiento_forzado": elegido,
		"pista": "El rival está aturdido: jugará %s en su próximo turno." % Global.NOMBRES_OPCION[elegido]
	}

func obtener_estado_ui() -> String:
	return "Munición rival — Piedra: %d/3   Papel: %d/3   Tijeras: %d/3" % [
		municion[Global.Opcion.PIEDRA],
		municion[Global.Opcion.PAPEL],
		municion[Global.Opcion.TIJERAS]
	]
