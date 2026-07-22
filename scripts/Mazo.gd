extends RefCounted
class_name Mazo

# ============================================================
# MAZO.GD - Lógica de la baraja española (48 cartas: 4 palos x 1-12)
# NOTA: en el GDD original esta clase heredaba de Node (para poder
# hacer add_child). No hace falta que esté en el árbol de escena,
# así que la cambié a RefCounted: es más liviana y se limpia sola
# de memoria cuando ya no se usa. Se instancia con Mazo.new().
# ============================================================

var cartas: Array = []
var palos: Array = ["Oros", "Copas", "Espadas", "Bastos"]

func _init() -> void:
	generar_mazo()

func generar_mazo() -> void:
	cartas.clear()
	for palo in palos:
		for valor in range(1, 13):  # 1 a 12 -> 48 cartas en total
			cartas.append({"valor": valor, "palo": palo})
	cartas.shuffle()

func robar_carta() -> Dictionary:
	if cartas.is_empty():
		generar_mazo()
	return cartas.pop_back()

func robar_mano(cantidad: int) -> Array:
	var mano: Array = []
	for i in range(cantidad):
		mano.append(robar_carta())
	return mano
