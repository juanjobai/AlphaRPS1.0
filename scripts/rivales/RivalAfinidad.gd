extends RivalBase
class_name RivalAfinidad

# ============================================================
# RIVAL 3 - "Afinidad por palo"
#
# Antes de cada ronda, el rival "prepara" una carta de su mano
# (preparar_ronda) y el juego le muestra al jugador de qué palo es
# -> esa es la pista. El movimiento que termina jugando depende de
# probabilidades distintas según el palo de esa carta preparada
# (ver PROBABILIDADES_POR_PALO), no es 100% deducible pero da una
# ventaja estadística real si el jugador presta atención.
# ============================================================

# Organizado como: palo -> {Opcion: probabilidad}. Los 3 valores de
# cada palo deben sumar 1.0. Fácil de ajustar/balancear acá.
const PROBABILIDADES_POR_PALO := {
	"Oros": {
		Global.Opcion.PIEDRA: 0.6,
		Global.Opcion.PAPEL: 0.2,
		Global.Opcion.TIJERAS: 0.2
	},
	"Copas": {
		Global.Opcion.PIEDRA: 0.2,
		Global.Opcion.PAPEL: 0.6,
		Global.Opcion.TIJERAS: 0.2
	},
	"Espadas": {
		Global.Opcion.PIEDRA: 0.2,
		Global.Opcion.PAPEL: 0.2,
		Global.Opcion.TIJERAS: 0.6
	},
	"Bastos": {
		Global.Opcion.PIEDRA: 0.34,
		Global.Opcion.PAPEL: 0.33,
		Global.Opcion.TIJERAS: 0.33
	}
}

var indice_preparado: int = -1

func _init() -> void:
	nombre = "Rival con Afinidad"

func preparar_ronda(mano_rival: Array) -> String:
	indice_preparado = randi() % mano_rival.size()
	var palo: String = mano_rival[indice_preparado]["palo"]
	return "El rival prepara una carta de %s." % palo

func elegir_jugada(mano_rival: Array, _contexto: Dictionary) -> Dictionary:
	# Salvaguarda por si algo llama a elegir_jugada() sin haber pasado
	# antes por preparar_ronda() en esta ronda.
	if indice_preparado == -1 or indice_preparado >= mano_rival.size():
		indice_preparado = randi() % mano_rival.size()

	var palo: String = mano_rival[indice_preparado]["palo"]
	var tabla: Dictionary = PROBABILIDADES_POR_PALO.get(palo, {0: 0.34, 1: 0.33, 2: 0.33})
	var movimiento: int = _elegir_por_probabilidad(tabla)

	var indice: int = indice_preparado
	indice_preparado = -1
	return {"indice": indice, "movimiento": movimiento}

func _elegir_por_probabilidad(tabla: Dictionary) -> int:
	var tirada: float = randf()
	var acumulado: float = 0.0
	for movimiento in tabla.keys():
		acumulado += tabla[movimiento]
		if tirada <= acumulado:
			return movimiento
	return 0  # fallback de seguridad por redondeo de floats
