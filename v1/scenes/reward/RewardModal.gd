extends Control
class_name RewardModal

signal play_again_requested
signal back_to_menu_requested

@onready var title_label: Label = $PanelContainer/VBoxContainer/TitleLabel
@onready var subtitle_label: Label = $PanelContainer/VBoxContainer/SubtitleLabel
@onready var stats_label: Label = $PanelContainer/VBoxContainer/StatsLabel
@onready var play_again_btn: Button = $PanelContainer/VBoxContainer/ButtonsRow/PlayAgainBtn
@onready var menu_btn: Button = $PanelContainer/VBoxContainer/ButtonsRow/MenuBtn

func _ready() -> void:
	play_again_btn.pressed.connect(_on_play_again)
	menu_btn.pressed.connect(_on_menu)

func show_reward(report: Dictionary) -> void:
	visible = true
	var first_try = report.get("first_try_correct", 0)
	var total = report.get("total_items", 10)
	var words = report.get("words_practiced", [])
	
	title_label.text = "PARABÉNS! VOCÊ CONSEGUIU!"
	subtitle_label.text = "VOCÊ COMPLETOU AS %d ATIVIDADES!" % total
	stats_label.text = "Acertos de primeira: %d de %d\nPalavras praticadas: %s" % [
		first_try, total, ", ".join(words.slice(0, 5))
	]
	
	AudioManager.play_win()
	AudioManager.play_voice("res://assets/audio/words/conclusao.wav")
	
	if SettingsManager.animations_enabled:
		$PanelContainer.scale = Vector2(0.85, 0.85)
		$PanelContainer.modulate.a = 0.0
		var tween = create_tween().set_parallel(true)
		tween.tween_property($PanelContainer, "scale", Vector2.ONE, 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tween.tween_property($PanelContainer, "modulate:a", 1.0, 0.3)
	else:
		$PanelContainer.scale = Vector2.ONE
		$PanelContainer.modulate.a = 1.0

func _on_play_again() -> void:
	AudioManager.play_click()
	visible = false
	play_again_requested.emit()

func _on_menu() -> void:
	AudioManager.play_click()
	visible = false
	back_to_menu_requested.emit()
