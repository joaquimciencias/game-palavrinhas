## SceneTransition — Autoload para transições suaves entre cenas.
## Fade-to-white (nunca preto) com duração configurável.
extends Node

var _canvas_layer: CanvasLayer
var _fade_rect: ColorRect
var _is_transitioning: bool = false

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	
	_canvas_layer = CanvasLayer.new()
	_canvas_layer.layer = 100  # Acima de tudo
	add_child(_canvas_layer)
	
	_fade_rect = ColorRect.new()
	_fade_rect.color = Color(1, 1, 1, 0)  # Branco transparente
	_fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fade_rect.anchors_preset = Control.PRESET_FULL_RECT
	_fade_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_canvas_layer.add_child(_fade_rect)

## Troca de cena com fade branco suave.
func change_scene(path: String, fade_in_time: float = 0.3, fade_out_time: float = 0.3) -> void:
	if _is_transitioning:
		return
	_is_transitioning = true
	
	# Fase 1: Fade IN (tela fica branca)
	_fade_rect.mouse_filter = Control.MOUSE_FILTER_STOP  # Bloqueia input
	var tween_in := create_tween()
	tween_in.tween_property(_fade_rect, "color:a", 1.0, fade_in_time).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	await tween_in.finished
	
	# Troca a cena
	get_tree().change_scene_to_file(path)
	
	# Espera 1 frame para a nova cena estar pronta
	await get_tree().process_frame
	
	# Fase 2: Fade OUT (tela volta a ser visível)
	var tween_out := create_tween()
	tween_out.tween_property(_fade_rect, "color:a", 0.0, fade_out_time).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	await tween_out.finished
	
	_fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_is_transitioning = false
