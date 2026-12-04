extends Control

# Cutscene antes da luta contra o boss.
# O vídeo toca sozinho (Autoplay no Inspetor). Ao terminar, ou ao apertar "skip_cutscene",
# troca para o menu principal. O sinal finished do VideoStreamPlayer é ligado no cutscene.tscn.

@export_category('Cutscene')
# Cena carregada depois do vídeo (definida no Inspetor do cutscene.tscn).
@export_file("*.tscn") var NEXT_SCENE : String

# Evita trocar de cena duas vezes (ex.: pular no mesmo frame em que o vídeo termina).
var _changing_scene : bool = false

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("skip_cutscene"):
		get_viewport().set_input_as_handled()
		_go_to_next_scene()

func _on_video_stream_player_finished() -> void:
	_go_to_next_scene()

func _go_to_next_scene() -> void:
	if _changing_scene:
		return
	if NEXT_SCENE.is_empty():
		push_error("Cutscene: NEXT_SCENE não foi definido no Inspetor.")
		return
	_changing_scene = true
	get_tree().change_scene_to_file(NEXT_SCENE)
