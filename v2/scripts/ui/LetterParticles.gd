## LetterParticles — Bolhas de sabão translúcidas com letrinhas e mini-ícones flutuantes
## Estilo lúdico e relaxante, com brilho de reflexo e movimento orgânico.
class_name LetterParticles
extends Control

const MAX_BUBBLES: int = 20
const DRIFT_SPEED: float = 24.0
const WAVE_AMP: float = 22.0
const WAVE_FREQ: float = 0.35

var _bubbles: Array[Dictionary] = []
var _active: bool = true

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = true

	if SettingsManager:
		SettingsManager.animations_toggled.connect(_on_animations_toggled)
		_active = SettingsManager.animations_enabled and not SettingsManager.static_mode

	_spawn_initial()

func _spawn_initial() -> void:
	for i in MAX_BUBBLES:
		_spawn_bubble(true)

func _spawn_bubble(random_x: bool = false) -> void:
	var container: Control = Control.new()
	container.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var bubble_size: float = randf_range(38.0, 68.0)
	container.custom_minimum_size = Vector2(bubble_size, bubble_size)
	container.size = Vector2(bubble_size, bubble_size)

	# Fundo da bolha translúcida (efeito bolha de sabão)
	var bubble_bg: Panel = Panel.new()
	bubble_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bubble_bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = Color(1.0, 1.0, 1.0, randf_range(0.20, 0.40))
	style.set_corner_radius_all(int(bubble_size * 0.5))
	style.set_border_width_all(2)
	style.border_color = Color(1.0, 1.0, 1.0, randf_range(0.40, 0.70))
	style.shadow_color = Color(0.1, 0.3, 0.45, 0.08)
	style.shadow_size = 4
	bubble_bg.add_theme_stylebox_override("panel", style)
	container.add_child(bubble_bg)

	# Reflexo de luz esférico no topo da bolha
	var shine: ColorRect = ColorRect.new()
	shine.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shine.color = Color(1.0, 1.0, 1.0, 0.65)
	shine.position = Vector2(bubble_size * 0.22, bubble_size * 0.16)
	shine.size = Vector2(bubble_size * 0.32, bubble_size * 0.18)
	container.add_child(shine)

	# Letra ou ícone dentro da bolha
	var label: Label = Label.new()
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var characters: Array[String] = ["A", "B", "C", "D", "E", "F", "G", "M", "P", "S", "T", "★", "♥", "✿", "☼", "⛵", "✎"]
	label.text = characters[randi() % characters.size()]
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	label.add_theme_font_size_override("font_size", int(bubble_size * 0.45))
	label.add_theme_color_override("font_color", Color(0.106, 0.31, 0.447, randf_range(0.35, 0.65)))
	container.add_child(label)

	add_child(container)

	var start_x: float = 0.0
	var screen_w: float = float(max(size.x, 1280.0))
	if random_x:
		start_x = randf_range(-40.0, screen_w + 40.0)
	else:
		start_x = -70.0

	var max_h: float = float(max(size.y, 720.0))
	var start_y: float = randf_range(60.0, max_h - 60.0)
	var speed: float = randf_range(DRIFT_SPEED * 0.7, DRIFT_SPEED * 1.3)
	var phase: float = randf_range(0.0, TAU)

	container.position = Vector2(start_x, start_y)

	_bubbles.append({
		"node": container,
		"base_y": start_y,
		"speed": speed,
		"phase": phase,
		"time": 0.0
	})

func _process(delta: float) -> void:
	if not _active:
		return

	var to_remove: Array[int] = []
	var limit_x: float = float(max(size.x, 1280.0)) + 80.0

	for i in _bubbles.size():
		var b: Dictionary = _bubbles[i]
		var node: Control = b["node"]
		if not is_instance_valid(node):
			to_remove.append(i)
			continue

		b["time"] = float(b["time"]) + delta
		var cur_time: float = float(b["time"])
		var spd: float = float(b["speed"])
		var base_y: float = float(b["base_y"])
		var phs: float = float(b["phase"])

		var new_x: float = node.position.x + spd * delta
		var wave_y: float = base_y + sin(cur_time * WAVE_FREQ * TAU + phs) * WAVE_AMP

		node.position = Vector2(new_x, wave_y)

		if new_x > limit_x:
			to_remove.append(i)

	to_remove.reverse()
	for idx in to_remove:
		var b: Dictionary = _bubbles[idx]
		var node: Control = b["node"]
		if is_instance_valid(node):
			node.queue_free()
		_bubbles.remove_at(idx)
		_spawn_bubble(false)

func _on_animations_toggled(enabled: bool) -> void:
	_active = enabled and not SettingsManager.static_mode
	set_process(_active)
