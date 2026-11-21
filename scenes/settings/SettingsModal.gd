extends Control
class_name SettingsModal

signal closed

@onready var voice_slider: HSlider = $PanelContainer/VBoxContainer/AudioGroup/VoiceRow/VoiceSlider
@onready var voice_label_val: Label = $PanelContainer/VBoxContainer/AudioGroup/VoiceRow/ValLabel

@onready var sfx_slider: HSlider = $PanelContainer/VBoxContainer/AudioGroup/SfxRow/SfxSlider
@onready var sfx_label_val: Label = $PanelContainer/VBoxContainer/AudioGroup/SfxRow/ValLabel

@onready var bgm_slider: HSlider = $PanelContainer/VBoxContainer/AudioGroup/BgmRow/BgmSlider
@onready var bgm_label_val: Label = $PanelContainer/VBoxContainer/AudioGroup/BgmRow/ValLabel

@onready var autoplay_check: CheckButton = $PanelContainer/VBoxContainer/AudioGroup/AutoplayCheck
@onready var anim_check: CheckButton = $PanelContainer/VBoxContainer/VisualGroup/AnimCheck
@onready var text_case_btn: Button = $PanelContainer/VBoxContainer/VisualGroup/TextCaseRow/CaseBtn
@onready var font_size_btn: Button = $PanelContainer/VBoxContainer/VisualGroup/FontSizeRow/SizeBtn

@onready var test_sound_btn: Button = $PanelContainer/VBoxContainer/AudioGroup/TestAudioBtn
@onready var back_btn: Button = $Header/BackBtn
@onready var close_btn: Button = $PanelContainer/VBoxContainer/SaveBtn

func _ready() -> void:
	back_btn.pressed.connect(_on_close_pressed)
	close_btn.pressed.connect(_on_close_pressed)
	test_sound_btn.pressed.connect(_on_test_sound)
	
	voice_slider.value_changed.connect(_on_voice_slider_changed)
	sfx_slider.value_changed.connect(_on_sfx_slider_changed)
	bgm_slider.value_changed.connect(_on_bgm_slider_changed)
	
	autoplay_check.toggled.connect(_on_autoplay_toggled)
	anim_check.toggled.connect(_on_anim_toggled)
	text_case_btn.pressed.connect(_on_text_case_pressed)
	font_size_btn.pressed.connect(_on_font_size_pressed)
	
	_load_current_values()

func _load_current_values() -> void:
	voice_slider.value = int(SettingsManager.voice_volume * 100)
	voice_label_val.text = "%d%%" % int(voice_slider.value)
	
	sfx_slider.value = int(SettingsManager.sfx_volume * 100)
	sfx_label_val.text = "%d%%" % int(sfx_slider.value)
	
	bgm_slider.value = int(SettingsManager.music_volume * 100)
	bgm_label_val.text = "%d%%" % int(bgm_slider.value)
	
	autoplay_check.button_pressed = SettingsManager.autoplay_voice
	anim_check.button_pressed = SettingsManager.animations_enabled
	
	_update_case_btn_text()
	_update_size_btn_text()

func _on_voice_slider_changed(val: float) -> void:
	SettingsManager.voice_volume = val / 100.0
	voice_label_val.text = "%d%%" % int(val)
	SettingsManager.save_settings()

func _on_sfx_slider_changed(val: float) -> void:
	SettingsManager.sfx_volume = val / 100.0
	sfx_label_val.text = "%d%%" % int(val)
	SettingsManager.save_settings()

func _on_bgm_slider_changed(val: float) -> void:
	SettingsManager.music_volume = val / 100.0
	bgm_label_val.text = "%d%%" % int(val)
	SettingsManager.save_settings()

func _on_autoplay_toggled(pressed: bool) -> void:
	SettingsManager.autoplay_voice = pressed
	SettingsManager.save_settings()

func _on_anim_toggled(pressed: bool) -> void:
	SettingsManager.set_animations_enabled(pressed)

func _on_text_case_pressed() -> void:
	if SettingsManager.text_case == "UPPER":
		SettingsManager.text_case = "LOWER"
	else:
		SettingsManager.text_case = "UPPER"
	SettingsManager.save_settings()
	_update_case_btn_text()

func _update_case_btn_text() -> void:
	if SettingsManager.text_case == "UPPER":
		text_case_btn.text = "CAIXA ALTA (GATO)"
	else:
		text_case_btn.text = "caixa baixa (gato)"

func _on_font_size_pressed() -> void:
	if SettingsManager.font_size_mode == "LARGE":
		SettingsManager.font_size_mode = "MEDIUM"
	else:
		SettingsManager.font_size_mode = "LARGE"
	SettingsManager.save_settings()
	_update_size_btn_text()

func _update_size_btn_text() -> void:
	if SettingsManager.font_size_mode == "LARGE":
		font_size_btn.text = "TAMANHO: GRANDE"
	else:
		font_size_btn.text = "TAMANHO: NORMAL"

func _on_test_sound() -> void:
	AudioManager.play_correct()
	AudioManager.play_voice("res://assets/audio/words/muito_bem.wav")

func _on_close_pressed() -> void:
	AudioManager.play_click()
	visible = false
	closed.emit()
