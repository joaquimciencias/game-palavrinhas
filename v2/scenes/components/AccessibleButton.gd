extends Button
class_name AccessibleButton

@export var custom_normal_color: Color = Color("3498db")
@export var custom_hover_color: Color = Color("2980b9")
@export var custom_pressed_color: Color = Color("1f618d")
@export var corner_radius: int = 16
@export var is_circular: bool = false

var original_scale: Vector2 = Vector2.ONE
var tween: Tween

func _ready() -> void:
	custom_minimum_size = Vector2(max(custom_minimum_size.x, 70.0), max(custom_minimum_size.y, 70.0))
	pivot_offset = size / 2.0
	resized.connect(_on_resized)
	
	mouse_entered.connect(_on_mouse_entered)
	mouse_exited.connect(_on_mouse_exited)
	button_down.connect(_on_button_down)
	button_up.connect(_on_button_up)
	
	_apply_styles()

func _on_resized() -> void:
	pivot_offset = size / 2.0

func set_button_color(normal_c: Color, hover_c: Color = Color.TRANSPARENT) -> void:
	custom_normal_color = normal_c
	if hover_c == Color.TRANSPARENT:
		custom_hover_color = normal_c.darkened(0.12)
	else:
		custom_hover_color = hover_c
	custom_pressed_color = custom_normal_color.darkened(0.25)
	_apply_styles()

func _apply_styles() -> void:
	var style_normal = StyleBoxFlat.new()
	style_normal.bg_color = custom_normal_color
	_set_corners(style_normal)
	
	var style_hover = StyleBoxFlat.new()
	style_hover.bg_color = custom_hover_color
	_set_corners(style_hover)
	style_hover.set_border_width_all(3)
	style_hover.border_color = Color("ffffff")
	
	var style_pressed = StyleBoxFlat.new()
	style_pressed.bg_color = custom_pressed_color
	_set_corners(style_pressed)
	
	var style_focus = StyleBoxFlat.new()
	style_focus.bg_color = custom_hover_color
	_set_corners(style_focus)
	style_focus.set_border_width_all(4)
	style_focus.border_color = Color("f1c40f")
	
	add_theme_stylebox_override("normal", style_normal)
	add_theme_stylebox_override("hover", style_hover)
	add_theme_stylebox_override("pressed", style_pressed)
	add_theme_stylebox_override("focus", style_focus)
	
	add_theme_color_override("font_color", Color("ffffff"))
	add_theme_color_override("font_hover_color", Color("ffffff"))
	add_theme_color_override("font_pressed_color", Color("ffffff"))

func _set_corners(box: StyleBoxFlat) -> void:
	if is_circular:
		var r = int(min(size.x, size.y) / 2.0)
		box.set_corner_radius_all(r)
	else:
		box.set_corner_radius_all(corner_radius)

func _on_mouse_entered() -> void:
	AudioManager.play_hover()
	if SettingsManager.animations_enabled and not SettingsManager.static_mode:
		_animate_scale(Vector2(1.04, 1.04), 0.12)

func _on_mouse_exited() -> void:
	if SettingsManager.animations_enabled and not SettingsManager.static_mode:
		_animate_scale(Vector2.ONE, 0.12)

func _on_button_down() -> void:
	AudioManager.play_click()
	if SettingsManager.animations_enabled and not SettingsManager.static_mode:
		_animate_scale(Vector2(0.96, 0.96), 0.08)

func _on_button_up() -> void:
	if SettingsManager.animations_enabled and not SettingsManager.static_mode:
		_animate_scale(Vector2(1.04, 1.04) if is_hovered() else Vector2.ONE, 0.1)

func _animate_scale(target_scale: Vector2, duration: float) -> void:
	if tween and tween.is_valid():
		tween.kill()
	tween = create_tween()
	tween.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(self, "scale", target_scale, duration)
