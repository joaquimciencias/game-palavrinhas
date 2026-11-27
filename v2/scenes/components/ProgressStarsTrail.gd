## ProgressStarsTrail — Trilha motivacional de 10 estrelas/gemas que acendem
## Efeito de pulo comemorativo e brilho a cada acerto para engajar a criança.
class_name ProgressStarsTrail
extends HBoxContainer

const STAR_EMPTY_COLOR = Color(0.62, 0.88, 0.94, 0.35)
const STAR_ACTIVE_COLOR = Color(1.0, 0.85, 0.20, 1.0)
const STAR_BORDER_COLOR = Color(1.0, 1.0, 1.0, 0.75)

var star_nodes: Array[Panel] = []

func _ready() -> void:
	add_theme_constant_override("separation", 8)
	alignment = BoxContainer.ALIGNMENT_CENTER
	_build_stars(10)

func _build_stars(count: int) -> void:
	for child in get_children():
		child.queue_free()
	star_nodes.clear()

	for i in range(count):
		var star_panel := Panel.new()
		star_panel.custom_minimum_size = Vector2(24, 24)
		star_panel.pivot_offset = Vector2(12, 12)

		var sb := StyleBoxFlat.new()
		sb.set_corner_radius_all(12)
		sb.bg_color = STAR_EMPTY_COLOR
		sb.set_border_width_all(2)
		sb.border_color = STAR_BORDER_COLOR
		star_panel.add_theme_stylebox_override("panel", sb)

		# Label com a letrinha ou símbolo de estrela
		var icon_lbl := Label.new()
		icon_lbl.text = "★"
		icon_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		icon_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		icon_lbl.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		icon_lbl.add_theme_font_size_override("font_size", 14)
		icon_lbl.add_theme_color_override("font_color", Color(1, 1, 1, 0.5))
		star_panel.add_child(icon_lbl)

		add_child(star_panel)
		star_nodes.append(star_panel)

## Atualiza a quantidade de acertos com animação alegre de salto
func set_progress(current_question: int, total: int = 10, animate_new: bool = true) -> void:
	if star_nodes.size() != total:
		_build_stars(total)

	for i in range(total):
		var panel: Panel = star_nodes[i]
		var sb: StyleBoxFlat = panel.get_theme_stylebox("panel") as StyleBoxFlat
		var icon_lbl: Label = panel.get_child(0) as Label

		if i < current_question:
			# Estrela conquistada / dourada
			sb.bg_color = STAR_ACTIVE_COLOR
			sb.border_color = Color(1.0, 1.0, 1.0, 1.0)
			icon_lbl.add_theme_color_override("font_color", Color(0.85, 0.55, 0.05, 1.0))

			# Pulo comemorativo na estrela recém conquistada
			if i == current_question - 1 and animate_new and SettingsManager.animations_enabled and not SettingsManager.static_mode:
				panel.scale = Vector2(0.5, 0.5)
				var pop_tw := create_tween()
				pop_tw.tween_property(panel, "scale", Vector2(1.4, 1.4), 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
				pop_tw.tween_property(panel, "scale", Vector2.ONE, 0.15).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		else:
			sb.bg_color = STAR_EMPTY_COLOR
			sb.border_color = STAR_BORDER_COLOR
			icon_lbl.add_theme_color_override("font_color", Color(1, 1, 1, 0.4))
