extends Node

signal settings_changed
signal animations_toggled(enabled: bool)

const SETTINGS_FILE_PATH = "user://settings.cfg"

var voice_volume: float = 0.8
var sfx_volume: float = 0.5
var music_volume: float = 0.0
var autoplay_voice: bool = true
var animations_enabled: bool = true
var text_case: String = "UPPER" # "UPPER" or "LOWER"
var font_size_mode: String = "LARGE" # "LARGE" or "MEDIUM"
var game_mode: String = "WORD_TO_IMAGE" # "WORD_TO_IMAGE" (BaBaDum) or "IMAGE_TO_WORD"
var selected_level: int = 1 # 1 (Fácil), 2 (Médio), 3 (Difícil)
var is_global_muted: bool = false

func _ready() -> void:
	load_settings()

func load_settings() -> void:
	var config = ConfigFile.new()
	var err = config.load(SETTINGS_FILE_PATH)
	if err == OK:
		voice_volume = config.get_value("audio", "voice_volume", 0.8)
		sfx_volume = config.get_value("audio", "sfx_volume", 0.5)
		music_volume = config.get_value("audio", "music_volume", 0.0)
		autoplay_voice = config.get_value("audio", "autoplay_voice", true)
		is_global_muted = config.get_value("audio", "is_global_muted", false)
		
		animations_enabled = config.get_value("visual", "animations_enabled", true)
		text_case = config.get_value("visual", "text_case", "UPPER")
		font_size_mode = config.get_value("visual", "font_size_mode", "LARGE")
		
		game_mode = config.get_value("gameplay", "game_mode", "WORD_TO_IMAGE")
		selected_level = config.get_value("gameplay", "selected_level", 1)
	else:
		save_settings()

func save_settings() -> void:
	var config = ConfigFile.new()
	config.set_value("audio", "voice_volume", voice_volume)
	config.set_value("audio", "sfx_volume", sfx_volume)
	config.set_value("audio", "music_volume", music_volume)
	config.set_value("audio", "autoplay_voice", autoplay_voice)
	config.set_value("audio", "is_global_muted", is_global_muted)
	
	config.set_value("visual", "animations_enabled", animations_enabled)
	config.set_value("visual", "text_case", text_case)
	config.set_value("visual", "font_size_mode", font_size_mode)
	
	config.set_value("gameplay", "game_mode", game_mode)
	config.set_value("gameplay", "selected_level", selected_level)
	
	config.save(SETTINGS_FILE_PATH)
	settings_changed.emit()

func set_animations_enabled(enabled: bool) -> void:
	if animations_enabled != enabled:
		animations_enabled = enabled
		save_settings()
		animations_toggled.emit(enabled)

func format_word(text: String) -> String:
	if text_case == "LOWER":
		return text.to_lower()
	return text.to_upper()
