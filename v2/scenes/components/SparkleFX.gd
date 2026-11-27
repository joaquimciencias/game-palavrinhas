## SparkleFX — Efeito de partículas de estrelinhas e brilhos de jogos mobile
## Espalha estrelinhas douradas e partículas com física suave e desvanecimento elegante.
class_name SparkleFX
extends Control

const SPARKLE_TEXTURE = preload("res://assets/images/ui/icon_sparkle.svg")
const PARTICLE_COUNT = 28

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	z_index = 100 # Garante que fique acima de qualquer elemento de gameplay

## Dispara a explosão suave de sparkles ao redor de uma posição central
func emit_sparkles(center_pos: Vector2) -> void:
	if not SettingsManager.animations_enabled or SettingsManager.static_mode:
		return

	for i in range(PARTICLE_COUNT):
		var star := TextureRect.new()
		star.mouse_filter = Control.MOUSE_FILTER_IGNORE
		star.texture = SPARKLE_TEXTURE
		star.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		star.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		star.z_index = 100 # Camada superior absoluta

		var star_size := randf_range(24.0, 50.0)
		star.size = Vector2(star_size, star_size)
		star.pivot_offset = star.size * 0.5
		star.position = center_pos - star.pivot_offset

		# Cores douradas, brilhantes e pastéis
		var colors := [
			Color(1.0, 0.92, 0.40, 1.0), # Amarelo dourado vivo
			Color(0.55, 0.95, 0.80, 1.0), # Verde menta brilhante
			Color(1.0, 0.80, 0.90, 1.0), # Rosa pastel
			Color(0.60, 0.90, 1.0, 1.0),  # Azul bebê
			Color(1.0, 1.0, 1.0, 1.0)     # Branco cristal
		]
		star.modulate = colors[randi() % colors.size()]

		add_child(star)

		# Direção em 360 graus com distância variada
		var angle := randf_range(0.0, TAU)
		var distance := randf_range(110.0, 280.0)
		var target_pos := star.position + Vector2(cos(angle), sin(angle)) * distance

		var tween := create_tween().set_parallel(true)
		var duration := randf_range(0.9, 1.4)

		tween.tween_property(star, "position", target_pos, duration).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tween.tween_property(star, "rotation", randf_range(-PI * 1.5, PI * 1.5), duration).set_trans(Tween.TRANS_LINEAR)
		tween.tween_property(star, "scale", Vector2.ZERO, duration * 0.40).set_delay(duration * 0.60).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tween.tween_property(star, "modulate:a", 0.0, duration * 0.30).set_delay(duration * 0.70)

		tween.chain().tween_callback(star.queue_free)
