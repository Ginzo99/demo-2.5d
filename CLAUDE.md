# PROYECTO: SAMEDAY (Demo Narrativa 2.5D) (Estilo Until Then)
- **Motor:** Godot 4.x (Forward+, GDScript con tipado estático obligatorio).
- **Alcance Demo:** 1 escenario 3D, 1 Player 2.5D, 1 NPC con diálogo, 1 objeto interactuable, UI (Inicio, Pausa, Ajustes, Guardado/Carga, Créditos).

## ESTRUCTURA DE CARPETAS
- `res://autoload/` -> `SettingsManager.gd`, `SaveManager.gd`, `AudioManager.gd`
- `res://scripts/` -> Scripts de personaje, cámara, interacción y diálogos.
- `res://scenes/` -> Escenas `.tscn` organizadas por `ui/`, `levels/`, `characters/`.
- `res://assets/` -> `audio/`, `models/`, `sprites/`, `ui/`.

## REGLAS ESTRICTAS PARA CLAUDE
1. Responde solo con código GDScript limpio y la lista exacta de nodos necesarios. Sin introducciones ni explicaciones largas.
2. Usa tipado estático en todas las variables y funciones (`var speed: float = 4.0`, `func _ready() -> void:`).
3. Usa señales (`Signal`) y `@export` para desacoplar lógica y facilitar la asignación de música/recursos en el inspector.
4. **Preparado para traducción (i18n):** Nunca escribas textos visibles para el jugador directamente en el código. Usa siempre claves de localización con `tr("CLAVE_TEXTO")` (ej. `tr("OBJ_PC_01")`) y mantén un archivo `res://docs/textos.csv` (columnas: `keys,es,en`) actualizado con cada clave nueva que crees.

## ESTILO VISUAL Y SONORO
- **Estética:** 2.5D Pixel-Art sobre entornos 3D texturizados en baja resolución (referencia: *Until Then*). Iluminación cálida direccional entrando por ventanas (efecto atardecer/hora dorada) con sombras suaves proyectadas.
- **Shader / Post-procesado:** Mantener el efecto de pixelación global (viewport de baja resolución o shader de pixelado en pantalla) y bordes marcados en los modelos 3D para que los objetos del escenario (pupitres, taquillas, puertas) encajen con los sprites 2D.
- **Texturas y Sprites:** Todos los sprites 2D (`Sprite3D`, `AnimatedSprite3D`) y texturas 3D deben usar filtrado `Nearest` sin suavizado. Los personajes deben proyectar sombra en el suelo.
- **UI (Interfaz):** Estilo limpio, minimalista y pixel-art/analógico en tonos cálidos o crema/oscuros suaves que no rompan la inmersión del instituto; prohibido usar estética neón o futurista.
- **Feedback:** Toda interacción debe disparar señales hacia `AudioManager` o incluir una animación/tween corto; evitar interacciones en seco.

## NARRATIVA Y CONCORDANCIA
- **Referencia obligatoria:** Antes de escribir diálogos, textos de objetos o eventos narrativos, lee siempre `@docs/historia.md` para respetar la historia, los personajes y la concordancia entre capítulos.
- **Tono y registro:** Español de España natural, juvenil y cotidiano (frases cortas, máximo 2-3 líneas por cuadro de diálogo). Evitar lenguaje formal o de doblaje neutro.
  - **Equilibrio adolescente / madurez:** Usa un rollo adolescente creíble, con coñas o vaciles puntuales y alguna palabra malsonante suelta cuando encaje con la situación o la confianza entre personajes, **pero sin abusar** (que no parezca una parodia ni todo el rato igual).
  - **Dirección seria:** Combina ese desparpajo con un tono maduro, introspectivo o serio cuando la escena, el conflicto o el rumbo narrativo lo pidan. Que el juego tenga peso y dirección, no solo chistes.
- **Estado del mundo:** Cualquier diálogo o texto de objeto interactuable debe consultar el estado actual en `SaveManager` (o variables de progreso) para que las reacciones cambien según lo que ya ha ocurrido.