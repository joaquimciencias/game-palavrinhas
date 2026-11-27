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
var selected_level: int = 1 # Tier linguístico: 1 (1-2 sílabas), 2 (3-4), 3 (5+/frase)
var opt_count_mode: String = "AUTO" # "AUTO" (fixo por tier) ou "CUSTOM" (manual)
var custom_opt_count: int = 4 # Usado quando opt_count_mode == "CUSTOM" (2..4)
var is_global_muted: bool = false
var static_mode: bool = false # When true, disables all motion, transitions, pulses
var repeat_word_on_wrong: bool = true # When true, re-speaks the target word after an error
var voice_speed: float = 1.0 # Pitch scale multiplier for voice playback (0.8x to 1.2x)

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
		static_mode = config.get_value("visual", "static_mode", false)
		repeat_word_on_wrong = config.get_value("gameplay", "repeat_word_on_wrong", true)
		voice_speed = config.get_value("audio", "voice_speed", 1.0)
		
		game_mode = config.get_value("gameplay", "game_mode", "WORD_TO_IMAGE")
		selected_level = config.get_value("gameplay", "selected_level", 1)
		opt_count_mode = config.get_value("gameplay", "opt_count_mode", "AUTO")
		custom_opt_count = config.get_value("gameplay", "custom_opt_count", 4)
	else:
		save_settings()

func save_settings() -> void:
	var config = ConfigFile.new()
	config.set_value("audio", "voice_volume", voice_volume)
	config.set_value("audio", "sfx_volume", sfx_volume)
	config.set_value("audio", "music_volume", music_volume)
	config.set_value("audio", "autoplay_voice", autoplay_voice)
	config.set_value("audio", "is_global_muted", is_global_muted)
	config.set_value("audio", "voice_speed", voice_speed)
	
	config.set_value("visual", "animations_enabled", animations_enabled)
	config.set_value("visual", "text_case", text_case)
	config.set_value("visual", "font_size_mode", font_size_mode)
	config.set_value("visual", "static_mode", static_mode)
	
	config.set_value("gameplay", "game_mode", game_mode)
	config.set_value("gameplay", "selected_level", selected_level)
	config.set_value("gameplay", "repeat_word_on_wrong", repeat_word_on_wrong)
	config.set_value("gameplay", "opt_count_mode", opt_count_mode)
	config.set_value("gameplay", "custom_opt_count", custom_opt_count)
	
	config.save(SETTINGS_FILE_PATH)
	settings_changed.emit()

func set_animations_enabled(enabled: bool) -> void:
	if animations_enabled != enabled:
		animations_enabled = enabled
		save_settings()
		animations_toggled.emit(enabled)

func set_static_mode(enabled: bool) -> void:
	if static_mode != enabled:
		static_mode = enabled
		save_settings()

func set_repeat_word_on_wrong(enabled: bool) -> void:
	if repeat_word_on_wrong != enabled:
		repeat_word_on_wrong = enabled
		save_settings()

func set_voice_speed(speed: float) -> void:
	voice_speed = clamp(speed, 0.8, 1.2)
	save_settings()

## Número de opções por padrão (AUTO) para cada tier linguístico.
func auto_opt_count_for_tier(tier: int) -> int:
	match tier:
		1: return 2
		2: return 3
		_: return 4

## Resolve o número de opções a usar na rodada atual.
## AUTO = fixo por tier; CUSTOM = valor manual do professor.
func resolve_opt_count() -> int:
	if opt_count_mode == "CUSTOM":
		return clampi(custom_opt_count, 2, 4)
	return auto_opt_count_for_tier(selected_level)

func set_opt_count_mode(mode: String) -> void:
	if mode != "AUTO" and mode != "CUSTOM":
		return
	if opt_count_mode != mode:
		opt_count_mode = mode
		save_settings()

func set_custom_opt_count(count: int) -> void:
	custom_opt_count = clampi(count, 2, 4)
	save_settings()

func format_word(text: String) -> String:
	if text_case == "LOWER":
		return text.to_lower()
	return text.to_upper()

## Monta a palavra a partir das sílabas, sem hífens (ex: "ga-to" -> "gato").
## Retorna "" se o item não tiver sílabas definidas.
func format_syllables(item: Dictionary) -> String:
	var syllables: Array = item.get("syllable_list", [])
	if syllables.is_empty():
		return ""
	var joined := ""
	for s in syllables:
		joined += str(s)
	if text_case == "LOWER":
		return joined.to_lower()
	return joined.to_upper()

## Texto de exibição do item.
## - Frases (phrase_flag == true) são exibidas integralmente (caixa preservada).
## - Palavras usam a forma silabada quando disponível, senão a palavra crua.
func display_text(item: Dictionary) -> String:
	if item.get("phrase_flag", false):
		var phrase := str(item.get("word_text", ""))
		# Frase: aplica apenas caixa baixa se o professor escolheu, preservando pontuação.
		if text_case == "LOWER":
			return phrase.to_lower()
		return phrase
	var syl := format_syllables(item)
	if syl != "":
		return syl
	return format_word(item.get("word_text", ""))
