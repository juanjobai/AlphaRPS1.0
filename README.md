# PPT: Baraja de Reyes

Prototipo jugable (MVP) desarrollado en **Godot 4.6** (`GL Compatibility`) que combina Piedra, Papel o Tijeras con una baraja española de 48 cartas, habilidades por palo, comodines pasivos, progresión por mesas y rivales con comportamientos diferenciados.

> **Alcance actual:** implementa el bucle central de combate, la tienda de comodines y tres tipos de rivales. La fase de apuestas (farol), la narrativa y los assets gráficos finales quedan para iteraciones posteriores (la interfaz actual utiliza nodos placeholder generados por código).

## Cómo ejecutarlo

1. Clonar el repositorio:
   ```bash
   git clone https://github.com/juanjobai/AlphaRPS1.0.git
   ```
2. Abrir **Godot 4.6**.
3. En el gestor de proyectos, seleccionar **Importar** y elegir el archivo `project.godot` dentro de la carpeta del repositorio.
4. Ejecutar el proyecto (`F5`). La escena inicial es `scenes/Escena_Menu.tscn`.

## Cómo se juega

1. **Seleccionar carta:** elegir una de las 3 cartas disponibles en la mano.
2. **Elegir movimiento:** asignar **Piedra**, **Papel** o **Tijeras** a esa carta.
3. **Confirmar y revelar:** resolver la ronda contra la jugada del rival. Si se posee **El Rey de Bastos**, puede activarse antes de confirmar para obligar al rival a cambiar su movimiento.
4. **Resolución y reposición:** se aplican los efectos del palo ganador, se descartan las cartas jugadas y ambos jugadores roban hasta volver a tener 3 cartas.
5. **Fin de mesa:** no hay límite de rondas; gana quien alcance primero la meta de puntos (`30 + mesa * 20`: 50, 70, 90...).
   - Si el jugador llega primero, suma sus puntos a la moneda acumulada y avanza a la **Tienda**.
   - Si el rival llega primero, la partida termina y se regresa al menú principal.

## Habilidades por palo

| Palo | Efecto al ganar la ronda |
| --- | --- |
| **Oros** | Duplica los puntos otorgados por la carta ganadora. |
| **Espadas** | Además de sumar puntos, resta `floor(valor / 2)` puntos al rival. |
| **Copas** | Otorga un escudo igual a `floor(valor / 2)` que absorbe puntos entrantes en rondas futuras. |
| **Bastos** | Aturde al rival para la ronda siguiente. El efecto concreto depende del rival actual. |

## Rivales por mesa

| Mesa | Rival | Script | Comportamiento | Efecto de Bastos |
| --- | --- | --- | --- | --- |
| 1 | **Rival de Munición** | `RivalMunicion.gd` | Inicia con 3 Piedras, 3 Papeles y 3 Tijeras; gasta una unidad por turno y recarga al agotarlas todas. | Revela y compromete un movimiento disponible para el siguiente turno. |
| 2 | **Rival Vengativo** | `RivalPatron.gd` | Si el jugador ganó la ronda anterior, juega la opción que habría vencido a ese movimiento; en caso contrario, elige al azar. | Muestra una pista ambigua sin romper su patrón. |
| 3+ | **Rival con Afinidad** | `RivalAfinidad.gd` | Prepara una carta antes de la ronda y revela su palo como pista. Probabilidades por palo: Oros (60 % Piedra), Copas (60 % Papel), Espadas (60 % Tijeras), Bastos (~33 % cada uno). | Muestra un aviso genérico de aturdimiento (`RivalBase`). |

## Comodines disponibles (Tienda)

Los comodines se centralizan en `scripts/Global.gd` y se compran entre mesas con los puntos acumulados:

| Comodín | Costo | Efecto |
| --- | --- | --- |
| **La Copa de Plata** | 15 pts | Las cartas con valor `7` pasan a valer 20 puntos. |
| **Tijeras Oxidadas** | 15 pts | Al ganar una ronda con el movimiento **Tijeras** (independiente del palo Espadas), resta 5 puntos extra al perdedor. |
| **El Rey de Bastos** | 20 pts | Una vez por mesa, antes de confirmar la ronda, fuerza al rival a re-elegir su movimiento (conserva su carta). |

## Estructura del proyecto

```text
AlphaRPS1.0/
├── project.godot
├── scenes/
│   ├── Escena_Menu.tscn          # Menú principal
│   ├── Escena_Juego.tscn         # Combate principal
│   └── Escena_Tienda.tscn        # Tienda de comodines entre mesas
└── scripts/
    ├── Global.gd                 # Autoload: estado entre escenas, meta y catálogo de comodines
    ├── Mazo.gd                   # Baraja española de 48 cartas (RefCounted)
    ├── Menu.gd                   # Construcción de UI y flujo del menú
    ├── Main.gd                   # Controlador de combate, efectos por palo y fin de mesa
    ├── Tienda.gd                 # UI y lógica de compra de comodines
    └── rivales/
        ├── RivalBase.gd          # Interfaz base para rivales (RefCounted)
        ├── RivalMunicion.gd      # Rival de Mesa 1
        ├── RivalPatron.gd        # Rival de Mesa 2
        └── RivalAfinidad.gd      # Rival de Mesa 3 en adelante
```

## Decisiones técnicas y extensibilidad

- **Escenas minimalistas con UI por código:** cada `.tscn` contiene un nodo `Control` raíz con su script adjunto; la interfaz se arma en `_ready()` usando `ColorRect`, `Label` y `Button` (coloreados por palo mediante `COLOR_PALO` en `Main.gd`). Esto facilita iterar la mecánica antes de integrar sprites o escenas de carta definitivas en `res://assets/`.
- **Objetos de dominio como `RefCounted`:** tanto `Mazo` como la jerarquía `RivalBase` heredan de `RefCounted` en lugar de `Node`, ya que no requieren presencia en el árbol de escena y liberan memoria automáticamente.
- **Cómo agregar rivales:** crear un script en `scripts/rivales/` que herede de `RivalBase` y registrarlo en `_crear_rival_para_mesa()` dentro de `scripts/Main.gd`.
- **Cómo agregar comodines:** sumar una entrada en `comodines_disponibles` dentro de `scripts/Global.gd` (la tienda la renderiza automáticamente) e implementar su efecto en `scripts/Main.gd`.

## Próximos pasos

- Balancear la curva de metas por mesa (`obtener_meta_actual()` en `Global.gd`) y los efectos de cada palo.
- Incorporar assets gráficos para cartas, manos y fondos reemplazando los controles placeholder.
- Sumar nuevos rivales para mesas avanzadas y ampliar el catálogo de comodines.
- Integrar la fase de apuestas (farol) entre la selección de jugada y la resolución de ronda, junto con la capa narrativa.
