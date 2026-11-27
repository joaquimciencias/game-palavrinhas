## FrostedButton — Botão estilo pílula de vidro jateado autêntico
## Visual translúcido aqua, borda iluminada, sombra suave difusa e micro-interação macia.
class_name FrostedButton
extends Button

@export var icon_texture: Texture2D

var _tween: Tween

func _ready() -> void:
	flat = true
	alignment = HORIZONTAL_ALIGNMENT_CENTER
	pivot_offset = size / 2.0
	resized.connect(func(): pivot_offset = size / 2.0)

	mouse_entered.connect(_on_hover_enter)
	mouse_exited.connect(_on_hover_exit)
	button_down.connect(_on_press_down)
	button_up.connect(_on_press_up)

	if icon_texture:
		icon = icon_texture
		expand_icon = true

	_apply_frosted_style()

func _apply_frosted_style() -> void:
	var r := int(min(size.x, size.y) * 0.5) if size.y > 0 else 36

	# Normal: Vidro jateado translúcido aqua com borda branca iluminada
	var sb_normal := StyleBoxFlat.new()
	sb_normal.bg_color = Color(0.62, 0.88, 0.94, 0.42)
	sb_normal.set_corner_radius_all(r)
	sb_normal.set_border_width_all(2)
	sb_normal.border_color = Color(1.0, 1.0, 1.0, 0.70)
	sb_normal.content_margin_left = 32
	sb_normal.content_margin_right = 32
	sb_normal.content_margin_top = 16
	sb_normal.content_margin_bottom = 16
	sb_normal.shadow_color = Color(0.08, 0.28, 0.38, 0.12)
	sb_normal.shadow_size = 8
	sb_normal.shadow_offset = Vector2(0, 4)
	add_theme_stylebox_override("normal", sb_normal)

	# Hover: Mais iluminado e cristalino
	var sb_hover := sb_normal.duplicate() as StyleBoxFlat
	sb_hover.bg_color = Color(0.72, 0.93, 0.98, 0.62)
	sb_hover.border_color = Color(1.0, 1.0, 1.0, 0.95)
	sb_hover.shadow_size = 12
	sb_hover.shadow_color = Color(0.08, 0.28, 0.38, 0.18)
	add_theme_stylebox_override("hover", sb_hover)

	# Pressed: Levemente recolhido e translúcido
	var sb_pressed := sb_normal.duplicate() as StyleBoxFlat
	sb_pressed.bg_color = Color(0.55, 0.82, 0.90, 0.50)
	sb_pressed.border_color = Color(1.0, 1.0, 1.0, 0.50)
	sb_pressed.shadow_size = 4
	sb_pressed.shadow_offset = Vector2(0, 2)
	add_theme_stylebox_override("pressed", sb_pressed)

	# Focus para acessibilidade via teclado / controle
	var sb_focus := sb_normal.duplicate() as StyleBoxFlat
	sb_focus.border_color = Color(0.106, 0.31, 0.447, 0.85)
	sb_focus.set_border_width_all(3)
	add_theme_stylebox_override("focus", sb_focus)

	# Cores de tipografia em azul marinho profundo idêntico à imagem de referência
	var text_col := Color(0.106, 0.31, 0.447, 1.0) # #1B4F72
	add_theme_color_override("font_color", text_col)
	add_theme_color_override("font_hover_color", text_col)
	add_theme_color_override("font_pressed_color", text_col)
	add_theme_color_override("font_focus_color", text_col)

func _on_hover_enter() -> void:
	if AudioManager:
		AudioManager.play_hover()
	if SettingsManager and SettingsManager.animations_enabled and not SettingsManager.static_mode:
		_animate_scale(Vector2(1.025, 1.025), 0.15)

func _on_hover_exit() -> void:
	if SettingsManager and SettingsManager.animations_enabled and not SettingsManager.static_mode:
		_animate_scale(Vector2.ONE, 0.15)

func _on_press_down() -> void:
	if AudioManager:
		AudioManager.play_click()
	if SettingsManager and SettingsManager.animations_enabled and not SettingsManager.static_mode:
		_animate_scale(Vector2(0.97, 0.97), 0.08)

func _on_press_up() -> void:
	if SettingsManager and SettingsManager.animations_enabled and not SettingsManager.static_mode:
		var target := Vector2(1.025, 1.025) if is_hovered() else Vector2.ONE
		_animate_scale(target, 0.12)

func _animate_scale(target: Vector2, duration: float) -> void:
	if _tween and _tween.is_valid():
		_tween.kill()
	_tween = create_tween()
	_tween.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_tween.tween_property(self, "scale", target, duration)
