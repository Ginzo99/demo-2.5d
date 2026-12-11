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

## CHECKLIST PARA ESCENAS, PERSONAJES Y SPRITES NUEVOS
Todo lo nuevo debe integrarse con los sistemas ya hechos (no reinventarlos):
- **Raíz del nivel:** `LevelRoot` con `footstep_surface` (`wood` casa/aula, `tile` baño/insti/tiendas, `asphalt` calle/bus) y `contact_shadows = true` (sombra pixelada bajo sprites, `ContactShadows.gd`; excluir un sprite con meta `no_contact_shadow`).
- **Cámara:** `Camera25D` (con `target` y `dialogue_box`, límites `limit_x/limit_z`). Salas laterales → `CameraLimitZone`; acercar el plano en puntos de interés → `CameraZone` (zoom ~0.85, Tween). Golpes/puertas pesadas → `Camera25D.shake_current(get_tree(), 0.05–0.12, 0.15–0.35)`.
- **Ambiente visual:** nodo `EnvironmentTuning` (SSAO ligero; `distance_fog` en exteriores; `warm_amount` en sitios acogedores). No sobrescribir el `WorldEnvironment`. Partículas decorativas con `AmbientParticles` (DUST en luz de ventanas, STEAM en comida/hornos, LEAVES en exteriores con `follow_camera`).
- **Personajes/NPC:** `AnimatedSprite3D`/`Sprite3D` con `shaded = true`, `alpha_cut = 1`, filtro Nearest, pies en el origen del nodo raíz y sprite dentro de un `Visual`. El Player ya lleva `PlayerGameFeel` (squash, inclinación, polvo) y `Footsteps`. Los NPC que andan (`NPCWalker`, `SpriteWalker`) llevan `Footsteps` más bajos que Evan (`Footsteps.attach_to(body, -7)`); sentarse/levantarse siempre con sonido (más flojo y grave en NPC) y squash corto.
- **Audio:** todo SFX/ambiente de uso libre (CC0: Kenney, Freesound CC0 comprobado) en `res://assets/audio/sfx|ambience/`, normalizado (mono, pico −1/−3 dBFS, OGG q5) y anotado en `assets/audio/sfx/CREDITS_SFX.txt`. Exports de sonido con `preload` por defecto. Bucles de ambiente → `AmbientLoop` (import `loop=true`). Puertas → `SceneDoor.open_sfx/close_sfx`; interactuables suenan solos (`Interactable`); UI suena sola (`UISfx`; meta `ui_sfx` para cambiar/silenciar). Acciones de mantener pulsado → `HoldInteractable.hold_loop_sfx` (suena mientras se llena la barra).
- **Inventario:** toda miniatura de objeto o coleccionable nuevo pasa por `python tools/art_pipeline.py icon <src> <out>`: 128 px, rejilla de 2 px, contorno en tinta y sombra, igual que las demás.
- **Luces:** para cambiar la intensidad de una luz desde un script, usar `LightMix.set_factor(luz, clave, factor)`, nunca `light_energy` a mano; así se combina con cortinas, `FlagLighting` y `DynamicLight`. El `Environment` solo se toca sobre una copia.
- **Verificar** cada escena nueva: lanzarla (0 errores en consola), captura antes/después y FPS estables.
