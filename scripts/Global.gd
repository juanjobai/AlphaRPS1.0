extends Node

# ============================================================
# GLOBAL.GD - Autoload / Persistencia entre escenas
# Ya está registrado en project.godot -> sección [autoload]
# (equivalente a Proyecto -> Configuración -> Autoload)
# ============================================================

var mesa_actual: int = 1
var puntos_acumulados_totales: int = 0  # Moneda para la tienda
var mejoras_compradas: Array = []       # ids de comodines activos

# NOTA: este enum vivía antes solo en Main.gd. Lo movimos acá porque
# los scripts de rival (RivalBase y sus hijos) también lo necesitan,
# y no tiene sentido que dependan de Main.gd para conocerlo.
enum Opcion { PIEDRA, PAPEL, TIJERAS }
const NOMBRES_OPCION := ["Piedra", "Papel", "Tijeras"]

# --- Definición central de comodines disponibles ---
# SUGERENCIA: centralizar los comodines acá (en vez de hardcodearlos en
# Tienda.gd) permite agregar nuevos sin tocar la UI de la tienda.
var comodines_disponibles: Dictionary = {
	"copa_plata": {
		"nombre": "La Copa de Plata",
		"descripcion": "Los '7' pasan a valer 20 puntos.",
		"costo": 15
	},
	"tijeras_oxidadas": {
		"nombre": "Tijeras Oxidadas",
		"descripcion": "Ganar una ronda jugando Tijeras hace que el rival pierda 5 puntos extra.",
		"costo": 15
	},
	"rey_bastos": {
		"nombre": "El Rey de Bastos",
		"descripcion": "Te permite obligar al rival a cambiar su elección una vez por partida.",
		"costo": 20
	}
}

func tiene_comodin(id: String) -> bool:
	return mejoras_compradas.has(id)

func comprar_comodin(id: String) -> bool:
	if not comodines_disponibles.has(id):
		return false
	if tiene_comodin(id):
		return false
	var costo: int = comodines_disponibles[id]["costo"]
	if puntos_acumulados_totales < costo:
		return false
	puntos_acumulados_totales -= costo
	mejoras_compradas.append(id)
	return true

# NOTA / SUGERENCIA: el GDD original menciona Mesa1=50, Mesa2=70, Mesa3=100
# en el texto, pero la fórmula de ejemplo (30 + mesa*20) da 50, 70, 90.
# Dejé la fórmula del GDD tal cual porque es fácil de balancear después;
# si querés seguir el texto exacto, cambiá esto por una progresión no lineal
# (por ejemplo: 30 + mesa*20 + max(0, mesa-2)*10).
func obtener_meta_actual() -> int:
	return 30 + (mesa_actual * 20)

func registrar_victoria(puntos_ganados: int) -> void:
	puntos_acumulados_totales += puntos_ganados
	mesa_actual += 1

func reiniciar_partida() -> void:
	mesa_actual = 1
	puntos_acumulados_totales = 0
	mejoras_compradas.clear()
