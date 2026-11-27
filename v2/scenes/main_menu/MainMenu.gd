## MainMenu — Menu Principal do Palavrinhas
## Interface idêntica à imagem de referência com ondas PS3, bolhas com letras,
## título em arco 3D real, botões de vidro jateado e mascote Coala.
extends Control

# Top Bar
@onready var profile_btn: Button = $TopBar/ProfileBtn
@onready var anim_toggle_btn: Button = $TopBar/RightHBox/AnimToggleBtn
@onready var anim_toggle_label: Label = $TopBar/RightHBox/AnimToggleBtn/InnerHBox/Label
@onready var mic_btn: Button = $TopBar/RightHBox/MicBtn
@onready var settings_icon_btn: Button = $TopBar/RightHBox/SettingsIconBtn

# Mascote
@onready var mascot_rect: TextureRect = $MascotKoala

# Botões Pílula
@onready var play_btn: FrostedButton = $CenterArea/ButtonsVBox/PlayBtn

# Modais
@onready var level_select_modal: LevelSelectModal = $LevelSelectModal
@onready var settings_modal: SettingsModal = $SettingsModal
@onready var instructions_modal: InstructionsModal = $InstructionsModal

var _mascot_tween: Tween

func _ready() -> void:
	play_btn.pressed.connect(_on_play_pressed)
	settings_icon_btn.pressed.connect(_on_settings_pressed)
	anim_toggle_btn.pressed.connect(_on_anim_toggle_pressed)
	mic_btn.pressed.connect(_on_mic_pressed)
	profile_btn.pressed.connect(_on_profile_pressed)

	level_select_modal.level_selected.connect(_on_level_selected)
	level_select_modal.visible = false
	settings_modal.visible = false
	instructions_modal.visible = false

	instructions_modal.start_requested.connect(_on_instructions_start)

	_update_anim_toggle_ui()
	_update_mic_ui()

	SettingsManager.animations_toggled.connect(_on_animations_toggled)
	_start_gentle_idle()

func _start_gentle_idle() -> void:
	if not SettingsManager.animations_enabled or SettingsManager.static_mode:
		return

	# Respiração macia do Coala
	if _mascot_tween and _mascot_tween.is_valid():
		_mascot_tween.kill()
	mascot_rect.pivot_offset = Vector2(mascot_rect.size.x * 0.5, mascot_rect.size.y)
	_mascot_tween = create_tween().set_loops()
	_mascot_tween.tween_property(mascot_rect, "scale", Vector2(1.025, 0.98), 1.8).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_mascot_tween.tween_property(mascot_rect, "scale", Vector2(0.99, 1.015), 1.8).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

func _on_animations_toggled(enabled: bool) -> void:
	if not enabled:
		if _mascot_tween and _mascot_tween.is_valid():
			_mascot_tween.kill()
		mascot_rect.scale = Vector2.ONE
	else:
		_start_gentle_idle()
	_update_anim_toggle_ui()

func _on_anim_toggle_pressed() -> void:
	if AudioManager:
		AudioManager.play_click()
	SettingsManager.set_animations_enabled(not SettingsManager.animations_enabled)

func _update_anim_toggle_ui() -> void:
	if SettingsManager.animations_enabled:
		anim_toggle_label.text = "ANIMAÇÕES\n(LIGADO)"
		anim_toggle_btn.modulate = Color(1, 1, 1, 1)
	else:
		anim_toggle_label.text = "ANIMAÇÕES\n(DESLIGADO)"
		anim_toggle_btn.modulate = Color(1, 1, 1, 0.6)

func _on_mic_pressed() -> void:
	if AudioManager:
		AudioManager.play_click()
		AudioManager.toggle_mute()
	_update_mic_ui()

func _update_mic_ui() -> void:
	if SettingsManager.is_global_muted:
		mic_btn.modulate = Color(1, 0.5, 0.5, 0.7)
	else:
		mic_btn.modulate = Color(1, 1, 1, 1)

func _on_profile_pressed() -> void:
	if AudioManager:
		AudioManager.play_click()

func _on_play_pressed() -> void:
	if AudioManager:
		AudioManager.play_click()
	SceneTransition.change_scene("res://scenes/main_menu/LevelSelectScreen.tscn")

func _on_instructions_start() -> void:
	DataManager.start_session(SettingsManager.selected_level)
	SceneTransition.change_scene("res://scenes/gameplay/Gameplay.tscn")

func _on_level_selected(level: int) -> void:
	SettingsManager.selected_level = level
	DataManager.start_session(level)
	SceneTransition.change_scene("res://scenes/gameplay/Gameplay.tscn")

func _on_settings_pressed() -> void:
	if AudioManager:
		AudioManager.play_click()
	settings_modal.visible = true
