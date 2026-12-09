@tool
extends EditorScript
## Crea en el editor los nodos de PostExamSequence en la escena abierta (school.tscn).
## Uso: abre scenes/levels/school.tscn, abre este script en el editor de scripts y pulsa
## Archivo → Ejecutar (Ctrl+Mayús+X). Después guarda la escena (Ctrl+S). Es idempotente.
## La lógica vive en post_exam_builder.gd (también se puede lanzar sin editor).


func _run() -> void:
	PostExamBuilder.new().build(get_scene())
