extends RivalBase
class_name RivalPatron

# ============================================================
# RIVAL 2 - Personalidad "Vengativo"
#
# Si el jugador ganó la ronda anterior, este rival juega en la
# ronda siguiente la opción que le habría ganado a esa jugada del
# jugador (ej: jugador ganó con Piedra -> el rival juega Papel).
# Si no ganaste la ronda anterior (o es la primera ronda), juega
# al azar. Es un patrón que el jugador puede aprender y explotar
# cambiando de jugada después de ganar.
#
# SUGERENCIA: si más adelante quieren combinar esto con "Testarudo"
# (repetir la jugada tras perder), alcanza con agregar otra rama de
# memoria acá (ej. "última jugada propia" + "si perdió, repetir") y
# decidir con una prioridad simple cuál regla aplica primero.
# ============================================================

func _init() -> void:
	nombre = "Rival Vengativo"

func elegir_jugada(mano_rival: Array, contexto: Dictionary) -> Dictionary:
	var indice: int = randi() % mano_rival.size()
	var movimiento: int

	var mov_jugador_anterior: int = contexto.get("mov_jugador_anterior", -1)
	var jugador_gano_anterior: bool = contexto.get("jugador_gano_ronda_anterior", false)

	if jugador_gano_anterior and mov_jugador_anterior != -1:
		movimiento = _opcion_que_le_gana_a(mov_jugador_anterior)
	else:
		movimiento = randi() % 3

	# A propósito NO se lee contexto.movimiento_forzado acá: la
	# personalidad del Vengativo tiene prioridad sobre cualquier
	# predicción exacta del aturdimiento (ver recibir_aturdimiento()).
	return {"indice": indice, "movimiento": movimiento}

## Efecto de aturdimiento (Bastos): a diferencia del Rival de Munición,
## el Vengativo NO revela su próximo movimiento exacto — eso eliminaría
## el desafío de descubrir su patrón. Devuelve una pista ambigua y
## movimiento_forzado = -1, así elegir_jugada() sigue mandando siempre.
func recibir_aturdimiento(_mano_rival: Array) -> Dictionary:
	var pistas_posibles := [
		"El rival prepara una respuesta a tu última jugada.",
		"El rival parece estar planeando una contraofensiva.",
		"El rival observa atentamente tu movimiento anterior."
	]
	return {
		"movimiento_forzado": -1,
		"pista": pistas_posibles[randi() % pistas_posibles.size()]
	}

func _opcion_que_le_gana_a(movimiento: int) -> int:
	match movimiento:
		Global.Opcion.PIEDRA:
			return Global.Opcion.PAPEL
		Global.Opcion.PAPEL:
			return Global.Opcion.TIJERAS
		_:  # Global.Opcion.TIJERAS
			return Global.Opcion.PIEDRA
