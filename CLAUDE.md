# PROYECTO: Demo Narrativa 2.5D (Estilo Until Then)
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
3. No edites archivos `.tscn` directamente salvo que se pida explícitamente; indica qué nodos crear en el editor.
4. Usa señales (`Signal`) y `@export` para desacoplar lógica y facilitar la asignación de música/recursos en el inspector.