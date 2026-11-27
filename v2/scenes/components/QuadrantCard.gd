## QuadrantCard — Cartão interativo com inclinação tátil 3D (Tilt Parallax)
## Efeito holográfico suave, respiração orgânica e expansão cinemática de vitória.
extends Control
class_name QuadrantCard

signal card_clicked(card: QuadrantCard)

## Pequena folga interna para a imagem expandida não encostar nas bordas.
const IMAGE_INSET := 4.0

@export var quadrant_index: int = 0
@export var base_color: Color = Color("FEF3C7")

var item_data: Dictionary = {}
var is_active: bool = true
var is_locked: bool = false
var original_z_index: int = 0

@onready var bg_rect: ColorRect = $BgRect
@onready var image_backdrop: TextureRect = $ImageBackdrop
@onready var texture_rect: TextureRect = $TextureRect
@onready var aura_circle: TextureRect = $AuraCircle
@onready var click_button: Button = $ClickButton
@onready var check_badge: TextureRect = $CheckBadge

var current_tween: Tween
var idle_tween: Tween
var aura_tween: Tween
var tilt_tween: Tween

func _ready() -> void:
	click_button.pressed.connect(_on_pressed)
	click_button.mouse_entered.connect(_on_mouse_entered)
	click_button.mouse_exited.connect(_on_mouse_exited)
	click_button.button_down.connect(_on_button_down)
	click_button.button_up.connect(_on_button_up)
	click_button.gui_input.connect(_on_button_gui_input)

	pivot_offset = size / 2.0
	resized.connect(_on_resized)
	check_badge.visible = false
	aura_circle.visible = false
	apply_base_color(base_color)

	if SettingsManager:
		SettingsManager.animations_toggled.connect(_on_animations_toggled)

func _on_resized() -> void:
	pivot_offset = size / 2.0
	if texture_rect:
		texture_rect.pivot_offset = texture_rect.size / 2.0
	if aura_circle:
		aura_circle.pivot_offset = aura_circle.size / 2.0

func _on_button_gui_input(event: InputEvent) -> void:
	# Efeito Tilt 3D Parallax interativo com o mouse / toque
	if not is_active or is_locked:
		return
	if not SettingsManager.animations_enabled or SettingsManager.static_mode:
		return

	if event is InputEventMouseMotion:
		var local_pos: Vector2 = event.position
		var norm_x: float = clamp((local_pos.x / size.x) - 0.5, -0.5, 0.5)
		var norm_y: float = clamp((local_pos.y / size.y) - 0.5, -0.5, 0.5)

		# Inclinação 3D evidente (até 5.5 graus) e deslocamento de profundidade da ilustração
		var target_rot: float = norm_x * deg_to_rad(5.5)
		var target_offset_tex: Vector2 = Vector2(-norm_x * 18.0, -norm_y * 18.0)

		if tilt_tween and tilt_tween.is_valid():
			tilt_tween.kill()
		tilt_tween = create_tween().set_parallel(true)
		tilt_tween.tween_property(self, "rotation", target_rot, 0.08).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		if texture_rect:
			tilt_tween.tween_property(texture_rect, "position", (size * 0.5 - texture_rect.size * 0.5) + target_offset_tex, 0.08)

func setup_card(data: Dictionary, quadrant_idx: int, bg_c: Color) -> void:
	item_data = data
	quadrant_index = quadrant_idx
	base_color = bg_c
	is_active = true
	is_locked = false
	modulate = Color(1, 1, 1, 1)
	rotation = 0.0
	scale = Vector2.ONE
	z_index = original_z_index
	check_badge.visible = false
	aura_circle.visible = false
	image_backdrop.visible = false

	if image_backdrop:
		image_backdrop.anchor_left = 0.5
		image_backdrop.anchor_top = 0.5
		image_backdrop.anchor_right = 0.5
		image_backdrop.anchor_bottom = 0.5
		image_backdrop.offset_left = -110.0
		image_backdrop.offset_top = -110.0
		image_backdrop.offset_right = 110.0
		image_backdrop.offset_bottom = 110.0

	if texture_rect:
		texture_rect.custom_minimum_size = Vector2.ZERO
		texture_rect.scale = Vector2.ONE
		texture_rect.anchor_left = 0.5
		texture_rect.anchor_top = 0.5
		texture_rect.anchor_right = 0.5
		texture_rect.anchor_bottom = 0.5
		texture_rect.offset_left = -110.0
		texture_rect.offset_top = -110.0
		texture_rect.offset_right = 110.0
		texture_rect.offset_bottom = 110.0

	if aura_circle:
		aura_circle.anchor_left = 0.5
		aura_circle.anchor_top = 0.5
		aura_circle.anchor_right = 0.5
		aura_circle.anchor_bottom = 0.5
		aura_circle.offset_left = -145.0
		aura_circle.offset_top = -145.0
		aura_circle.offset_right = 145.0
		aura_circle.offset_bottom = 145.0

	_stop_all_tweens()
	apply_base_color(base_color)

	var img_path = data.get("image_file", "")
	if img_path != "" and ResourceLoader.exists(img_path):
		var loaded_tex: Texture2D = load(img_path)
		texture_rect.texture = loaded_tex
		image_backdrop.texture = loaded_tex
	else:
		texture_rect.texture = null
		image_backdrop.texture = null

	click_button.disabled = false

	# Entrada escalonada macia (Staggered Intro)
	if SettingsManager.animations_enabled and not SettingsManager.static_mode:
		scale = Vector2(0.85, 0.85)
		modulate.a = 0.0
		var delay := quadrant_idx * 0.07
		var enter_tween := create_tween()
		enter_tween.tween_property(self, "scale", Vector2.ONE, 0.35).set_delay(delay).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		var fade_tween := create_tween()
		fade_tween.tween_property(self, "modulate:a", 1.0, 0.25).set_delay(delay)
		enter_tween.tween_callback(_start_gentle_idle_animation)
	else:
		scale = Vector2.ONE
		modulate.a = 1.0

func apply_base_color(color: Color) -> void:
	base_color = color
	if bg_rect:
		bg_rect.color = base_color

func _start_gentle_idle_animation() -> void:
	if not SettingsManager.animations_enabled or SettingsManager.static_mode:
		if texture_rect:
			texture_rect.scale = Vector2.ONE
		return

	if idle_tween and idle_tween.is_valid():
		idle_tween.kill()

	texture_rect.pivot_offset = texture_rect.size / 2.0
	var duration := 2.4 + (quadrant_index * 0.25)
	idle_tween = create_tween().set_loops()

	idle_tween.tween_property(texture_rect, "scale", Vector2(1.03, 1.03), duration * 0.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	idle_tween.tween_property(texture_rect, "scale", Vector2.ONE, duration * 0.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

func _stop_idle_animation() -> void:
	if idle_tween and idle_tween.is_valid():
		idle_tween.kill()

func _stop_all_tweens() -> void:
	if current_tween and current_tween.is_valid():
		current_tween.kill()
	if idle_tween and idle_tween.is_valid():
		idle_tween.kill()
	if aura_tween and aura_tween.is_valid():
		aura_tween.kill()
	if tilt_tween and tilt_tween.is_valid():
		tilt_tween.kill()

func _on_animations_toggled(enabled: bool) -> void:
	if not enabled:
		_stop_all_tweens()
		texture_rect.scale = Vector2.ONE
		scale = Vector2.ONE
		rotation = 0.0
		if aura_circle.visible:
			aura_circle.scale = Vector2.ONE
			aura_circle.modulate.a = 1.0
	else:
		if is_active and not is_locked:
			_start_gentle_idle_animation()

func _on_mouse_entered() -> void:
	if not is_active or is_locked:
		return
	if AudioManager:
		AudioManager.play_hover()
	if SettingsManager.animations_enabled and not SettingsManager.static_mode:
		_animate_scale(Vector2(1.045, 1.045), 0.14)

func _on_mouse_exited() -> void:
	if not is_active or is_locked:
		return
	if SettingsManager.animations_enabled and not SettingsManager.static_mode:
		_animate_scale(Vector2.ONE, 0.15)
		if tilt_tween and tilt_tween.is_valid():
			tilt_tween.kill()
		tilt_tween = create_tween().set_parallel(true)
		tilt_tween.tween_property(self, "rotation", 0.0, 0.18)
		if texture_rect:
			tilt_tween.tween_property(texture_rect, "position", size * 0.5 - texture_rect.size * 0.5, 0.18)

func _on_button_down() -> void:
	if not is_active or is_locked:
		return
	if SettingsManager.animations_enabled and not SettingsManager.static_mode:
		_animate_scale(Vector2(0.94, 0.94), 0.06)

func _on_button_up() -> void:
	if not is_active or is_locked:
		return
	if SettingsManager.animations_enabled and not SettingsManager.static_mode:
		var target := Vector2(1.045, 1.045) if click_button.is_hovered() else Vector2.ONE
		_animate_scale(target, 0.10)

func _on_pressed() -> void:
	if not is_active or is_locked:
		return
	if AudioManager:
		AudioManager.play_click()
	card_clicked.emit(self)

func push_out_of_screen(direction: Vector2) -> void:
	is_active = false
	click_button.disabled = true
	_stop_all_tweens()

	if SettingsManager.animations_enabled and not SettingsManager.static_mode:
		var push_tween := create_tween().set_parallel(true)
		var target_pos := position + direction * 700.0
		push_tween.tween_property(self, "position", target_pos, 0.40).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		push_tween.tween_property(self, "modulate:a", 0.0, 0.35)
		push_tween.tween_property(self, "scale", Vector2(0.7, 0.7), 0.40)
	else:
		visible = false

func expand_to_full_area() -> void:
	is_locked = true
	_stop_all_tweens()
	z_index = 50

	check_badge.visible = true
	check_badge.modulate = Color(1, 1, 1, 0)
	bg_rect.color = Color("A7F3D0")

	aura_circle.visible = true
	aura_circle.modulate.a = 0.0
	aura_circle.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	texture_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED

	# Fundo estendido (glow de imagem) para cobrir o cartão inteiro ao expandir.
	image_backdrop.visible = true
	image_backdrop.modulate.a = 0.0
	image_backdrop.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED

	if SettingsManager.animations_enabled and not SettingsManager.static_mode:
		var expand_tween := create_tween().set_parallel(true)

		# Salto 3D para frente (Pop-Forward)
		expand_tween.tween_property(self, "scale", Vector2(1.08, 1.08), 0.15).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		expand_tween.chain().tween_property(self, "scale", Vector2.ONE, 0.25)

		expand_tween.tween_property(self, "rotation", 0.0, 0.2)
		expand_tween.tween_property(self, "anchor_left", 0.0, 0.42).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		expand_tween.tween_property(self, "anchor_top", 0.0, 0.42).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		expand_tween.tween_property(self, "anchor_right", 1.0, 0.42).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		expand_tween.tween_property(self, "anchor_bottom", 1.0, 0.42).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		expand_tween.tween_property(self, "offset_left", 0.0, 0.42)
		expand_tween.tween_property(self, "offset_top", 0.0, 0.42)
		expand_tween.tween_property(self, "offset_right", 0.0, 0.42)
		expand_tween.tween_property(self, "offset_bottom", 0.0, 0.42)

		# A imagem e a aura crescem junto com o cartão, preservando o aspecto.
		var image_tween := create_tween().set_parallel(true)
		_expand_texture_rect(texture_rect, image_tween, 0.45, IMAGE_INSET)
		_expand_texture_rect(image_backdrop, image_tween, 0.45)
		_expand_texture_rect(aura_circle, image_tween, 0.45)

		expand_tween.tween_property(aura_circle, "modulate:a", 0.65, 0.25)
		expand_tween.tween_property(image_backdrop, "modulate:a", 0.5, 0.35)
		expand_tween.tween_property(check_badge, "modulate:a", 1.0, 0.25)

		if aura_tween and aura_tween.is_valid():
			aura_tween.kill()
		aura_tween = create_tween().set_loops()
		aura_tween.tween_interval(0.45)
		aura_tween.tween_property(aura_circle, "modulate:a", 0.45, 0.8).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		aura_tween.tween_property(aura_circle, "modulate:a", 0.65, 0.8).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	else:
		anchor_left = 0.0
		anchor_top = 0.0
		anchor_right = 1.0
		anchor_bottom = 1.0
		offset_left = 0.0
		offset_top = 0.0
		offset_right = 0.0
		offset_bottom = 0.0

		texture_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		texture_rect.offset_left = IMAGE_INSET
		texture_rect.offset_top = IMAGE_INSET
		texture_rect.offset_right = -IMAGE_INSET
		texture_rect.offset_bottom = -IMAGE_INSET
		texture_rect.scale = Vector2.ONE
		aura_circle.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		aura_circle.scale = Vector2.ONE
		aura_circle.modulate.a = 0.65
		image_backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		image_backdrop.scale = Vector2.ONE
		image_backdrop.modulate.a = 0.5
		check_badge.modulate.a = 1.0

func _expand_texture_rect(tex_rect: TextureRect, tween: Tween, duration: float, inset: float = 0.0) -> void:
	tween.tween_property(tex_rect, "anchor_left", 0.0, duration).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tween.tween_property(tex_rect, "anchor_top", 0.0, duration).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tween.tween_property(tex_rect, "anchor_right", 1.0, duration).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tween.tween_property(tex_rect, "anchor_bottom", 1.0, duration).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tween.tween_property(tex_rect, "offset_left", inset, duration).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tween.tween_property(tex_rect, "offset_top", inset, duration).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tween.tween_property(tex_rect, "offset_right", -inset, duration).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tween.tween_property(tex_rect, "offset_bottom", -inset, duration).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

func play_wrong_feedback() -> void:
	is_active = false
	click_button.disabled = true
	_stop_idle_animation()

	if SettingsManager.animations_enabled and not SettingsManager.static_mode:
		if current_tween and current_tween.is_valid():
			current_tween.kill()
		current_tween = create_tween()
		current_tween.tween_property(self, "rotation", deg_to_rad(2.5), 0.06).set_trans(Tween.TRANS_SINE)
		current_tween.tween_property(self, "rotation", deg_to_rad(-2.5), 0.06).set_trans(Tween.TRANS_SINE)
		current_tween.tween_property(self, "rotation", deg_to_rad(1.2), 0.05).set_trans(Tween.TRANS_SINE)
		current_tween.tween_property(self, "rotation", 0.0, 0.05).set_trans(Tween.TRANS_SINE)
		current_tween.tween_property(self, "modulate:a", 0.45, 0.20)
	else:
		modulate.a = 0.45

func _animate_scale(target_scale: Vector2, duration: float) -> void:
	if current_tween and current_tween.is_valid():
		current_tween.kill()
	current_tween = create_tween()
	current_tween.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	current_tween.tween_property(self, "scale", target_scale, duration)
