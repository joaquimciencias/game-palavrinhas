extends Control
class_name QuadrantCard

signal card_clicked(card: QuadrantCard)

@export var quadrant_index: int = 0
@export var base_color: Color = Color("f9e79f")

var item_data: Dictionary = {}
var is_active: bool = true
var is_locked: bool = false
var original_texture_pos: Vector2 = Vector2.ZERO

@onready var bg_rect: ColorRect = $BgRect
@onready var texture_rect: TextureRect = $TextureRect
@onready var aura_circle: TextureRect = $AuraCircle
@onready var click_button: Button = $ClickButton
@onready var check_badge: TextureRect = $CheckBadge

var current_tween: Tween
var idle_tween: Tween
var aura_tween: Tween

func _ready() -> void:
	set_process_input(true)
	click_button.pressed.connect(_on_pressed)
	click_button.mouse_entered.connect(_on_mouse_entered)
	click_button.mouse_exited.connect(_on_mouse_exited)
	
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

func setup_card(data: Dictionary, quadrant_idx: int, bg_c: Color) -> void:
	item_data = data
	quadrant_index = quadrant_idx
	base_color = bg_c
	is_active = true
	is_locked = false
	modulate = Color(1, 1, 1, 1)
	scale = Vector2.ONE
	check_badge.visible = false
	aura_circle.visible = false
	
	_stop_all_tweens()
	
	apply_base_color(base_color)
	
	var img_path = data.get("image_path", "")
	if img_path != "" and ResourceLoader.exists(img_path):
		texture_rect.texture = load(img_path)
	else:
		texture_rect.texture = null
	
	click_button.disabled = false
	texture_rect.scale = Vector2.ONE
	
	_start_gentle_idle_animation()

func apply_base_color(color: Color) -> void:
	base_color = color
	if bg_rect:
		bg_rect.color = base_color

func _start_gentle_idle_animation() -> void:
	if not SettingsManager.animations_enabled:
		if texture_rect:
			texture_rect.scale = Vector2.ONE
		return
	
	if idle_tween and idle_tween.is_valid():
		idle_tween.kill()
	
	texture_rect.pivot_offset = texture_rect.size / 2.0
	
	# Gentle staggered period per quadrant for natural organic motion
	var duration = 2.2 + (quadrant_index * 0.3)
	idle_tween = create_tween().set_loops()
	
	# Very gentle breathing (1.0 to 1.035) with sinusoidal ease
	idle_tween.tween_property(texture_rect, "scale", Vector2(1.035, 1.035), duration * 0.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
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

func _on_animations_toggled(enabled: bool) -> void:
	if not enabled:
		_stop_all_tweens()
		texture_rect.scale = Vector2.ONE
		scale = Vector2.ONE
		if aura_circle.visible:
			aura_circle.scale = Vector2.ONE
			aura_circle.modulate.a = 1.0
	else:
		if is_active and not is_locked:
			_start_gentle_idle_animation()

func _on_mouse_entered() -> void:
	if not is_active or is_locked:
		return
	AudioManager.play_hover()
	if SettingsManager.animations_enabled:
		_animate_scale(Vector2(1.025, 1.025), 0.12)

func _on_mouse_exited() -> void:
	if not is_active or is_locked:
		return
	if SettingsManager.animations_enabled:
		_animate_scale(Vector2.ONE, 0.12)

func _on_pressed() -> void:
	if not is_active or is_locked:
		return
	AudioManager.play_click()
	card_clicked.emit(self)

func play_correct_feedback() -> void:
	is_locked = true
	_stop_idle_animation()
	
	check_badge.visible = true
	check_badge.modulate = Color(1, 1, 1, 0)
	bg_rect.color = Color("a9dfbf") # Pastel Mint Green
	
	# Circular green aura activation
	aura_circle.visible = true
	aura_circle.pivot_offset = aura_circle.size / 2.0
	
	if SettingsManager.animations_enabled:
		aura_circle.scale = Vector2(0.75, 0.75)
		aura_circle.modulate = Color(1, 1, 1, 0.0)
		
		if current_tween and current_tween.is_valid():
			current_tween.kill()
		current_tween = create_tween()
		current_tween.set_parallel(true)
		
		# Card pulse
		current_tween.tween_property(self, "scale", Vector2(1.06, 1.06), 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		current_tween.tween_property(check_badge, "modulate:a", 1.0, 0.2)
		
		# Aura burst and settle
		current_tween.tween_property(aura_circle, "scale", Vector2(1.18, 1.18), 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		current_tween.tween_property(aura_circle, "modulate:a", 1.0, 0.2)
		
		# Continuous gentle radiant glow loop on aura
		if aura_tween and aura_tween.is_valid():
			aura_tween.kill()
		aura_tween = create_tween().set_loops()
		aura_tween.tween_property(aura_circle, "scale", Vector2(1.24, 1.24), 0.7).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		aura_tween.tween_property(aura_circle, "scale", Vector2(1.10, 1.10), 0.7).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	else:
		scale = Vector2.ONE
		check_badge.modulate.a = 1.0
		aura_circle.scale = Vector2(1.12, 1.12)
		aura_circle.modulate.a = 1.0

func play_wrong_feedback() -> void:
	is_active = false
	click_button.disabled = true
	_stop_idle_animation()
	
	if SettingsManager.animations_enabled:
		if current_tween and current_tween.is_valid():
			current_tween.kill()
		current_tween = create_tween()
		var start_pos_x = position.x
		# Soft lateral shake (5px amplitude, 0.25s)
		current_tween.tween_property(self, "position:x", start_pos_x + 6, 0.05)
		current_tween.tween_property(self, "position:x", start_pos_x - 6, 0.05)
		current_tween.tween_property(self, "position:x", start_pos_x + 4, 0.05)
		current_tween.tween_property(self, "position:x", start_pos_x, 0.05)
		current_tween.tween_property(self, "modulate:a", 0.40, 0.15)
	else:
		modulate.a = 0.40

func _animate_scale(target_scale: Vector2, duration: float) -> void:
	if current_tween and current_tween.is_valid():
		current_tween.kill()
	current_tween = create_tween()
	current_tween.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	current_tween.tween_property(self, "scale", target_scale, duration)
