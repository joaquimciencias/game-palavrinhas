extends Control
class_name RewardModal

signal play_again_requested
signal back_to_menu_requested

@onready var title_label: Label = $PanelContainer/MarginContainer/VBoxContainer/TitleLabel
@onready var subtitle_label: Label = $PanelContainer/MarginContainer/VBoxContainer/SubtitleLabel
@onready var stats_label: Label = $PanelContainer/MarginContainer/VBoxContainer/StatsLabel
@onready var unlock_label: Label = $PanelContainer/MarginContainer/VBoxContainer/UnlockLabel
@onready var play_again_btn: Button = $PanelContainer/MarginContainer/VBoxContainer/ButtonsRow/PlayAgainBtn
@onready var menu_btn: Button = $PanelContainer/MarginContainer/VBoxContainer/ButtonsRow/MenuBtn

func _ready() -> void:
	play_again_btn.pressed.connect(_on_play_again)
	menu_btn.pressed.connect(_on_menu)

func show_reward(report: Dictionary, progression: Dictionary = {}) -> void:
	visible = true
	var first_try = report.get("first_try_correct", 0)
	var total = report.get("total_items", 10)
	var words = report.get("words_practiced", [])
	var tier = int(report.get("level_played", 1))

	# Título conforme estrelas acumuladas.
	var stars := int(progression.get("stars", 0))
	var best_stars := int(progression.get("best_stars", stars))
	match stars:
		3:
			title_label.text = "NÍVEL COMPLETO! 3 ESTRELAS!"
		2:
			title_label.text = "MUITO BEM! 2 ESTRELAS!"
		1:
			title_label.text = "PRIMEIRO PASSO! 1 ESTRELA!"
		_:
			title_label.text = "PARABÉNS! VOCÊ CONSEGUIU!"

	var star_str := _star_row(stars)
	subtitle_label.text = "%s\nMelhor marca: %s" % [star_str, _star_row(best_stars)]

	# Selo de desbloqueio / progresso.
	unlock_label.visible = false
	var rate_pct := int(round(float(progression.get("rate", 0.0)) * 100.0))
	if not progression.is_empty():
		var newly := int(progression.get("newly_unlocked_tier", 0))
		var survival_just := bool(progression.get("survival_just_unlocked", false))
		var earned_star: bool = bool(progression.get("earned_star", true))
		if survival_just:
			unlock_label.visible = true
			unlock_label.text = "🏆 MODO SOBREVIVÊNCIA DESBLOQUEADO!"
			unlock_label.add_theme_color_override("font_color", Color(0.80, 0.35, 0.10, 1.0))
			title_label.text = "AVANÇOU DE NÍVEL!"
		elif newly > 0:
			unlock_label.visible = true
			unlock_label.text = "🏆 NÍVEL %d LIBERADO! O NÍVEL %d ESTÁ ABERTO!" % [tier, newly]
			unlock_label.add_theme_color_override("font_color", Color(0.10, 0.60, 0.30, 1.0))
			title_label.text = "AVANÇOU DE NÍVEL!"
		elif not earned_star:
			# Não atingiu a taxa mínima: sem estrela nesta sessão.
			var min_pct := int(round(ProgressionManager.MIN_RATE_FOR_STAR * 100.0))
			unlock_label.visible = true
			unlock_label.text = "Você acertou %d%% (mínimo %d%% para ganhar estrela). Tente novamente para progredir!" % [rate_pct, min_pct]
			unlock_label.add_theme_color_override("font_color", Color(0.55, 0.40, 0.05, 1.0))
			title_label.text = "QUASE LÁ! TENTE DE NOVO"
		elif tier < ProgressionManager.MAX_TIER:
			# Próximo nível exige 2★ no atual.
			var need := ProgressionManager.STARS_TO_UNLOCK
			var missing: int = maxi(need - best_stars, 0)
			if missing > 0:
				unlock_label.visible = true
				unlock_label.text = "Faltam %d estrela(s) neste nível para liberar o Nível %d. Jogue novamente!" % [missing, tier + 1]
				unlock_label.add_theme_color_override("font_color", Color(0.55, 0.40, 0.05, 1.0))
			else:
				unlock_label.visible = true
				unlock_label.text = "2 estrelas! O próximo nível já está disponível."
				unlock_label.add_theme_color_override("font_color", Color(0.10, 0.60, 0.30, 1.0))

	var stats_text := "Acertos de primeira: %d de %d  (%d%%)" % [first_try, total, rate_pct]
	stats_text += "\nPalavras praticadas: %s" % ", ".join(words.slice(0, 5))
	stats_label.text = stats_text

	AudioManager.play_win()
	AudioManager.play_voice("res://assets/audio/words/conclusao.wav")

	if SettingsManager.animations_enabled and not SettingsManager.static_mode:
		$PanelContainer.scale = Vector2(0.85, 0.85)
		$PanelContainer.modulate.a = 0.0
		var tween = create_tween().set_parallel(true)
		tween.tween_property($PanelContainer, "scale", Vector2.ONE, 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tween.tween_property($PanelContainer, "modulate:a", 1.0, 0.3)
	else:
		$PanelContainer.scale = Vector2.ONE
		$PanelContainer.modulate.a = 1.0

func _star_row(stars: int) -> String:
	var s := ""
	for i in range(3):
		if i < stars:
			s += "★"
		else:
			s += "☆"
		if i < 2:
			s += " "
	return s

func _on_play_again() -> void:
	AudioManager.play_click()
	visible = false
	play_again_requested.emit()

func _on_menu() -> void:
	AudioManager.play_click()
	visible = false
	back_to_menu_requested.emit()
