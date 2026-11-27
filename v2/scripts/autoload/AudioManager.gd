extends Node

signal voice_finished

## Tempo máximo (segundos) que se espera uma voz terminar antes de prosseguir.
## Segurança contra áudio ausente/corrompido ou driver sem suporte.
const MAX_VOICE_WAIT := 5.0

var sfx_hover: AudioStream
var sfx_click: AudioStream
var sfx_correct: AudioStream
var sfx_wrong: AudioStream
var sfx_win: AudioStream
var bgm_stream: AudioStream

var sfx_player: AudioStreamPlayer
var voice_player: AudioStreamPlayer
var bgm_player: AudioStreamPlayer

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	
	sfx_player = AudioStreamPlayer.new()
	sfx_player.bus = "Master"
	add_child(sfx_player)
	
	voice_player = AudioStreamPlayer.new()
	voice_player.bus = "Master"
	voice_player.finished.connect(_on_voice_finished)
	add_child(voice_player)
	
	bgm_player = AudioStreamPlayer.new()
	bgm_player.bus = "Master"
	add_child(bgm_player)
	
	_load_resources()
	_update_volumes()
	
	if SettingsManager:
		SettingsManager.settings_changed.connect(_update_volumes)

func _load_resources() -> void:
	if ResourceLoader.exists("res://assets/audio/sfx/hover.wav"):
		sfx_hover = load("res://assets/audio/sfx/hover.wav")
	if ResourceLoader.exists("res://assets/audio/sfx/click.wav"):
		sfx_click = load("res://assets/audio/sfx/click.wav")
	if ResourceLoader.exists("res://assets/audio/sfx/correct.wav"):
		sfx_correct = load("res://assets/audio/sfx/correct.wav")
	if ResourceLoader.exists("res://assets/audio/sfx/wrong.wav"):
		sfx_wrong = load("res://assets/audio/sfx/wrong.wav")
	if ResourceLoader.exists("res://assets/audio/sfx/win.wav"):
		sfx_win = load("res://assets/audio/sfx/win.wav")
	if ResourceLoader.exists("res://assets/audio/sfx/bgm.wav"):
		bgm_stream = load("res://assets/audio/sfx/bgm.wav")
		if bgm_stream:
			bgm_player.stream = bgm_stream

func _update_volumes() -> void:
	if SettingsManager.is_global_muted:
		sfx_player.volume_db = -80.0
		voice_player.volume_db = -80.0
		bgm_player.volume_db = -80.0
		bgm_player.stop()
		return

	sfx_player.volume_db = linear_to_db(SettingsManager.sfx_volume) if SettingsManager.sfx_volume > 0.01 else -80.0
	voice_player.volume_db = linear_to_db(SettingsManager.voice_volume) if SettingsManager.voice_volume > 0.01 else -80.0
	bgm_player.volume_db = linear_to_db(SettingsManager.music_volume) if SettingsManager.music_volume > 0.01 else -80.0

	# Start BGM only when volume is above threshold, stop otherwise.
	# Prevents a sound burst before settings are applied.
	if bgm_stream and SettingsManager.music_volume > 0.01 and not bgm_player.playing:
		bgm_player.play()
	elif not SettingsManager.is_global_muted and SettingsManager.music_volume <= 0.01 and bgm_player.playing:
		bgm_player.stop()

func play_hover() -> void:
	if sfx_hover and not SettingsManager.is_global_muted and SettingsManager.sfx_volume > 0.01:
		sfx_player.stop()
		sfx_player.stream = sfx_hover
		sfx_player.play()

func play_click() -> void:
	if sfx_click and not SettingsManager.is_global_muted and SettingsManager.sfx_volume > 0.01:
		sfx_player.stop()
		sfx_player.stream = sfx_click
		sfx_player.play()

func play_correct() -> void:
	if sfx_correct and not SettingsManager.is_global_muted and SettingsManager.sfx_volume > 0.01:
		sfx_player.stop()
		sfx_player.stream = sfx_correct
		sfx_player.play()

func play_wrong() -> void:
	if sfx_wrong and not SettingsManager.is_global_muted and SettingsManager.sfx_volume > 0.01:
		sfx_player.stop()
		sfx_player.stream = sfx_wrong
		sfx_player.play()

func play_win() -> void:
	if sfx_win and not SettingsManager.is_global_muted and SettingsManager.sfx_volume > 0.01:
		sfx_player.stop()
		sfx_player.stream = sfx_win
		sfx_player.play()

func play_voice(stream_or_path, speed_override: float = -1.0) -> bool:
	if SettingsManager.is_global_muted or SettingsManager.voice_volume <= 0.01:
		voice_finished.emit()
		return false

	var stream: AudioStream = null
	if stream_or_path is AudioStream:
		stream = stream_or_path
	elif stream_or_path is String and ResourceLoader.exists(stream_or_path):
		stream = load(stream_or_path)

	if stream:
		voice_player.stop()
		voice_player.stream = stream
		# Apply pitch scale: use explicit override if given, else SettingsManager.voice_speed
		voice_player.pitch_scale = speed_override if speed_override > 0.0 else SettingsManager.voice_speed
		voice_player.play()
		return true
	else:
		voice_finished.emit()
		return false

## Reproduz uma voz e aguarda o término de forma SEGURA.
## Retorna imediatamente se o áudio estiver mudo, com volume zerado, ou se o
## arquivo não existir. Só aguarda enquanto a reprodução estiver de fato ativa,
## com um limite máximo de espera — evitando ficar preso caso o sinal
## `voice_finished` nunca chegue (ex.: item sem WAV, driver de áudio ausente,
## arquivo corrompido). Isso garante que o jogo sempre avance para a próxima
## palavra após um acerto.
func play_voice_and_wait(path: String) -> void:
	if SettingsManager.is_global_muted or SettingsManager.voice_volume <= 0.01:
		return
	if path == "" or not ResourceLoader.exists(path):
		return
	var started: bool = play_voice(path)
	if not started:
		return
	var waited := 0.0
	while voice_player.playing and waited < MAX_VOICE_WAIT:
		await get_tree().create_timer(0.05).timeout
		waited += 0.05

func stop_voice() -> void:
	voice_player.stop()

func is_voice_playing() -> bool:
	return voice_player.playing

func _on_voice_finished() -> void:
	voice_finished.emit()

func toggle_mute() -> void:
	SettingsManager.is_global_muted = not SettingsManager.is_global_muted
	SettingsManager.save_settings()
	_update_volumes()
