# PPT: Baraja de Reyes — Build de prueba (MVP)

Proyecto para **Godot 4.6.2**, generado a partir del GDD. Implementa el bucle
mecánico completo (Piedra/Papel/Tijeras + baraja española + habilidades por
palo + gestión de mano + comodines + progresión por mesas) **sin** la fase de
apuestas (2.1) ni narrativa, tal como pediste.

## Cómo abrirlo
1. Abrí Godot 4.6.2.
2. "Importar" → seleccioná la carpeta `PPT_BarajaDeReyes` (la que contiene
   `project.godot`).
3. Ejecutá el proyecto (F5). Arranca en `Escena_Menu.tscn`.

No hay assets de arte todavía: todo son `ColorRect`, `Label` y `Button` con
colores por palo, tal como pediste "mientras tanto para ir probando".

## Estructura de archivos
```
PPT_BarajaDeReyes/
├── project.godot
├── scripts/
│   ├── Global.gd     -> autoload, persistencia entre escenas, comodines
│   ├── Mazo.gd        -> baraja española de 48 cartas
│   ├── Menu.gd        -> pantalla de inicio
│   ├── Main.gd        -> combate (el script más grande, toda la mecánica)
│   └── Tienda.gd      -> compra de comodines entre mesas
└── scenes/
    ├── Escena_Menu.tscn
    ├── Escena_Juego.tscn
    └── Escena_Tienda.tscn
```
Las escenas son intencionalmente mínimas (un `Control` con su script
adjunto): toda la interfaz se arma por código en `_ready()`. Esto evita
tener que retocar `.tscn` a mano cada vez que cambien un número o texto —
en cuanto tengan assets, se reemplazan los `ColorRect`/`Button` por
`TextureRect`/`NinePatchRect`, etc.

## Cómo se juega (loop actual)
1. Tocás una carta de tu mano (se resalta).
2. Tocás Piedra / Papel / Tijeras para asignarle esa carta.
3. Tocás "Confirmar y revelar" para que el bot juegue y se resuelva la ronda.
4. Se aplican los efectos del palo ganador, se descartan las cartas jugadas
   y se reponen (la mano siempre vuelve a tener 3 cartas).
5. Al llegar a la meta de puntos de la mesa, pasás a la Tienda. Si se
   acaban las rondas sin llegar a la meta, volvés al menú.

## ⭐ Sugerencias y decisiones de diseño (léelas)
El GDD deja varias cosas abiertas a propósito; para que el MVP sea
jugable tuve que tomar decisiones puntuales. Las dejé comentadas en el
código (buscá "SUGERENCIA" o "NOTA" en los `.gd`), y acá están todas
juntas:

1. **Límite de rondas por mesa**: el GDD lo menciona pero no lo fija.
   Puse `RONDAS_POR_MESA = 10` en `Main.gd`. Es una sola constante,
   fácil de mover a `Global.gd` si querés que varíe por mesa.
2. **Reposición de mano**: el GDD no aclara si la mano se repone cada
   ronda o es un recurso finito por mesa. Implementé reposición
   automática (siempre 3 cartas) para que el flujo sea continuo; si
   preferís mano finita (más tensión, hay que administrar mejor), es un
   cambio de una línea en `_resolver_ronda()`.
3. **Copas ("cura" vs "escudo")**: el GDD ofrece dos interpretaciones.
   Implementé un **escudo automático** (mitad del valor de la carta) que
   absorbe puntos que ganaría el rival en rondas futuras. Si preferís
   "curar" (sumar puntos propios directamente), es un cambio simple en
   `_aplicar_efecto_palo()`.
4. **Fórmula de meta de puntos**: el texto del GDD dice Mesa1=50,
   Mesa2=70, Mesa3=100, pero la fórmula de ejemplo (`30 + mesa*20`) da
   50, 70, 90. Dejé la fórmula tal cual (es la que aparece en el código
   del propio GDD) — si querés que coincida exactamente con el texto,
   cambiá `obtener_meta_actual()` en `Global.gd`.
5. **"Tijeras Oxidadas" vs "Espadas"**: el comodín se activa al ganar
   una ronda jugando el **movimiento** Tijeras (Piedra/Papel/Tijeras),
   no al ganar con el **palo** Espadas — son cosas distintas y el GDD
   las nombra parecido, así que lo aclaro para evitar confusión futura.
6. **Rey de Bastos**: lo implementé como un botón disponible una vez que
   ya jugaste tu carta/movimiento pero antes de confirmar, y fuerza al
   bot a re-elegir su movimiento (conserva la misma carta). Es la
   interpretación más simple posible del efecto; se puede sofisticar
   más adelante (por ejemplo, mostrar qué había elegido antes de forzar
   el cambio).
7. **Condición de derrota**: el GDD no la define explícitamente para el
   MVP. Usé "si se acaban las rondas sin llegar a la meta, volvés al
   menú". Cuando tengan más claro el diseño de progresión (¿vidas?,
   ¿reintentos?, ¿el rival también tiene una meta?), esto se ajusta
   fácil en `_revisar_fin_mesa()`.
8. **`Mazo` como `RefCounted` en vez de `Node`**: en el GDD original
   heredaba de `Node` (para poder hacer `add_child`). Como no necesita
   estar en el árbol de escena, lo dejé como `RefCounted` — se limpia
   solo de memoria y evita tener que manejar su ciclo de vida a mano.
9. **Sistema de apuestas y farol (2.1)**: no está implementado, tal
   como pediste. Cuando lo quieran retomar, el punto de enganche natural
   es entre `_on_movimiento_pressed()` (cuando ya se conoce tu carta) y
   `_resolver_ronda()` (antes de revelar al rival) — ahí es donde
   entraría la fase de apuesta.
10. **Narrativa/lore**: no está integrada. La estructura de escenas ya
    deja lugar para eso (por ejemplo, agregar diálogos antes de cada
    mesa en `Escena_Juego.tscn`, o una escena de historia entre mesas).

## Sobre assets / templates
No hace falta ningún template especial para arrancar: como pediste, todo
usa `ColorRect` + `Label` + `Button` con colores por palo (ver el
diccionario `COLOR_PALO` en `Main.gd`). Cuando tengan las fotos de mano
reales, lo más simple va a ser:
- Reemplazar los `Button` de carta por una escena `Carta.tscn` con un
  `TextureRect` (frente de carta) + `Label` superpuesto.
- Godot no necesita una carpeta de assets específica: cualquier
  `.png`/`.jpg`/`.svg` que arrastren a `res://assets/` (carpeta que
  pueden crear ustedes) queda disponible para usar en las escenas.

## Próximos pasos sugeridos
- Probar el balance de puntos/daño de cada palo jugando unas mesas.
- Reemplazar los placeholders de texto por las fotos de mano + guantes.
- Sumar más comodines a `Global.gd` (ya está preparado para escalar).
- Cuando estén listos, retomar la fase de apuestas (2.1) y la narrativa.
