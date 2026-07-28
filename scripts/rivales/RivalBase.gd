extends RefCounted
class_name RivalBase

# ============================================================
# RIVALBASE.GD - Interfaz común para todos los rivales/jefes.
#
# Main.gd solo conoce esta interfaz (nunca las clases concretas
# directamente): así se pueden agregar rivales nuevos sin tocar
# la lógica de combate, solo agregando un archivo nuevo y una
# línea en _crear_rival_para_mesa() (en Main.gd).
#
# Cada rival concreto (RivalMunicion, RivalPatron, RivalAfinidad)
# hereda de esta clase y sobreescribe únicamente lo que necesite.
# ============================================================

var nombre: String = "Rival"

## Se llama una sola vez al empezar la mesa (equivalente a un "_ready"
## del rival). Usalo para resetear inventario, memoria, etc.
func iniciar_mesa() -> void:
	pass

## Se llama al comienzo de cada ronda, con la mano actual del rival
## (ya repuesta a 3 cartas). Puede devolver un texto de pista para
## mostrarle al jugador ANTES de que elija su jugada, o "" si el
## rival no da pistas. Los rivales que necesiten "reservar" una carta
## para usarla después en elegir_jugada() lo hacen acá.
func preparar_ronda(_mano_rival: Array) -> String:
	return ""

## Debe devolver un diccionario {"indice": int, "movimiento": int}:
## qué carta de la mano usa y qué movimiento juega (ver Global.Opcion).
## `contexto` trae información de la ronda anterior para los rivales
## con memoria/patrones:
##   contexto.mov_jugador_anterior        (int, -1 si no hubo ronda previa)
##   contexto.jugador_gano_ronda_anterior (bool)
func elegir_jugada(mano_rival: Array, _contexto: Dictionary) -> Dictionary:
	return {"indice": randi() % mano_rival.size(), "movimiento": randi() % 3}

## Se llama después de resolver cada ronda, por si el rival necesita
## recordar algo para decidir su próxima jugada (ver RivalPatron).
func registrar_resultado_ronda(_mov_jugador: int, _mov_rival: int, _jugador_gano: bool) -> void:
	pass

## Se llama cuando el jugador gana una ronda con una carta de Bastos
## (efecto de aturdimiento). Cada rival decide QUÉ significa "estar
## aturdido" para él: el Rival de Munición puede comprometerse a un
## movimiento exacto (siempre que tenga con qué cumplirlo), mientras
## que un rival con personalidad puede preferir no revelar nada exacto
## para no romper su propio patrón.
##
## Debe devolver {"movimiento_forzado": int, "pista": String}:
##   - movimiento_forzado: el movimiento que el rival JURA jugar la
##     próxima ronda, o -1 si no se compromete a nada puntual.
##   - pista: texto para mostrarle al jugador ni bien gana la ronda.
##
## Importante: devolver un movimiento_forzado != -1 es una PROMESA.
## elegir_jugada() es quien decide, en la ronda siguiente, si esa
## promesa sigue siendo válida (ver RivalMunicion) — así nunca se
## fuerza una jugada imposible.
func recibir_aturdimiento(_mano_rival: Array) -> Dictionary:
	return {
		"movimiento_forzado": -1,
		"pista": "El rival quedó aturdido y duda en su próxima jugada."
	}

## Texto corto y opcional para mostrar en la UI (ej: munición restante).
## Devolvé "" si el rival no necesita mostrar nada extra.
func obtener_estado_ui() -> String:
	return ""
