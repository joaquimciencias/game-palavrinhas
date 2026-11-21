extends Control

@onready var play_btn: Button = $CenterCard/VBoxContainer/PlayBtn
@onready var levels_btn: Button = $CenterCard/VBoxContainer/LevelsBtn
@onready var settings_btn: Button = $CenterCard/VBoxContainer/SettingsBtn

@onready var mute_btn: Button = $TopBar/MuteBtn
@onready var mode_btn: Button = $TopBar/ModeBtn
@onready var mode_label: Label = $TopBar/ModeLabel

@onready var level_select_modal: LevelSelectModal = $LevelSelectModal
@onready var settings_modal: SettingsModal = $SettingsModal

var tween_floating: Tween

func _ready() -> void:
	play_btn.pressed.connect(_on_play_pressed)
	levels_btn.pressed.connect(_on_levels_pressed)
	settings_btn.pressed.connect(_on_settings_pressed)
	mute_btn.pressed.connect(_on_mute_pressed)
	mode_btn.pressed.connect(_on_mode_pressed)
	
	level_select_modal.level_selected.connect(_on_level_selected)
	level_select_modal.visible = false
	settings_modal.visible = false
	
	_update_mute_ui()
	_update_mode_ui()
	
	SettingsManager.animations_toggled.connect(_on_animations_toggled)
	_start_gentle_floating()

func _start_gentle_floating() -> void:
	if not SettingsManager.animations_enabled:
		return
	if tween_floating and tween_floating.is_valid():
		tween_floating.kill()
	
	tween_floating = create_tween().set_loops()
	tween_floating.tween_property($CenterCard, "position:y", $CenterCard.position.y - 4.0, 1.8).set_trans(Tween.TRANS_SINE)
	tween_floating.tween_property($CenterCard, "position:y", $CenterCard.position.y + 4.0, 1.8).set_trans(Tween.TRANS_SINE)

func _on_animations_toggled(enabled: bool) -> void:
	if not enabled and tween_floating and tween_floating.is_valid():
		tween_floating.kill()
	elif enabled:
		_start_gentle_floating()

func _on_play_pressed() -> void:
	AudioManager.play_click()
	DataManager.start_session(SettingsManager.selected_level)
	get_tree().change_scene_to_file("res://scenes/gameplay/Gameplay.tscn")

func _on_levels_pressed() -> void:
	AudioManager.play_click()
	level_select_modal.visible = true

func _on_level_selected(level: int) -> void:
	DataManager.start_session(level)
	get_tree().change_scene_to_file("res://scenes/gameplay/Gameplay.tscn")

func _on_settings_pressed() -> void:
	AudioManager.play_click()
	settings_modal.visible = true

func _on_mute_pressed() -> void:
	AudioManager.toggle_mute()
	_update_mute_ui()

func _update_mute_ui() -> void:
	if SettingsManager.is_global_muted:
		mute_btn.modulate = Color(1, 0.4, 0.4, 0.7)
	else:
		mute_btn.modulate = Color(1, 1, 1, 1)

func _on_mode_pressed() -> void:
	AudioManager.play_click()
	if SettingsManager.game_mode == "WORD_TO_IMAGE":
		SettingsManager.game_mode = "IMAGE_TO_WORD"
	else:
		SettingsManager.game_mode = "WORD_TO_IMAGE"
	SettingsManager.save_settings()
	_update_mode_ui()

func _update_mode_ui() -> void:
	if SettingsManager.game_mode == "WORD_TO_IMAGE":
		mode_label.text = "Modo: Palavra ➔ 4 Imagens (BaBaDum)"
	else:
		mode_label.text = "Modo: Imagem ➔ Escolher Palavra"
