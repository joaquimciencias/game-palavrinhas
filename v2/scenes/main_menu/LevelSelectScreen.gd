## LevelSelectScreen — Tela de seleção de fases (destino do "JOGAR").
## 3 cards de nível com 3 estrelas (melhor marca), cadeado se bloqueado,
## e um card especial de Sobrevivência que surge com fade ao ser desbloqueado.
extends Control

signal play_level_requested(level: int)
signal survival_requested

@onready var cards_row: HBoxContainer = $Margin/VBox/CardsRow
@onready var survival_card: Control = $Margin/VBox/SurvivalCard
@onready var survival_btn: Button = $Margin/VBox/SurvivalCard/VBox/SurvivalPlayBtn
@onready var survival_stars: HBoxContainer = $Margin/VBox/SurvivalCard/VBox/UnlockedRow/Stars
@onready var survival_lock_label: Label = $Margin/VBox/SurvivalCard/VBox/UnlockedRow/LockLabel
@onready var survival_unlocked_row: HBoxContainer = $Margin/VBox/SurvivalCard/VBox/UnlockedRow
@onready var back_btn: Button = $Margin/VBox/TopRow/BackBtn
@onready var help_btn: Button = $Margin/VBox/TopRow/HelpBtn
@onready var warning_label: Label = $Margin/VBox/WarningLabel

const LEVEL_COLORS := [
	Color("D1FAE5"),
	Color("FEF3C7"),
	Color("FFE4E6"),
]
const LEVEL_TITLES := ["NÍVEL 1 — FÁCIL", "NÍVEL 2 — MÉDIO", "NÍVEL 3 — AVANÇADO"]
const LEVEL_DESC := [
	"1 a 2 sílabas",
	"3 a 4 sílabas",
	"Palavras longas e frases",
]

var _level_cards: Array[Control] = []
var _level_stars: Array = []
var _level_btns: Array[Button] = []
var _newly_unlocked_tier: int = 0

func _ready() -> void:
	back_btn.pressed.connect(_on_back)
	help_btn.pressed.connect(_on_help)
	survival_btn.pressed.connect(_on_survival)
	_build_level_cards()
	_refresh()
	_animate_survival_in()

func set_newly_unlocked(tier: int) -> void:
	_newly_unlocked_tier = tier

func _build_level_cards() -> void:
	var packed := preload("res://scenes/components/AccessibleButton.tscn")
	for i in range(3):
		var tier: int = i + 1
		var card := PanelContainer.new()
		# Altura mínima flexível para que os cards possam comprimir quando a
		# Sobrevivência surgir, sem sobreposição nem corte de conteúdo.
		card.custom_minimum_size = Vector2(240, 220)
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.size_flags_vertical = Control.SIZE_EXPAND_FILL
		card.add_theme_stylebox_override("panel", _card_style(LEVEL_COLORS[i]))
		cards_row.add_child(card)

		var vb := VBoxContainer.new()
		vb.add_theme_constant_override("separation", 10)
		vb.alignment = BoxContainer.ALIGNMENT_CENTER
		card.add_child(vb)

		var title := Label.new()
		title.text = LEVEL_TITLES[i]
		title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		title.add_theme_font_override("font", _bold_font())
		title.add_theme_font_size_override("font_size", 20)
		title.add_theme_color_override("font_color", DesignTokens.TEXT_PRIMARY)
		vb.add_child(title)

		var desc := Label.new()
		desc.text = LEVEL_DESC[i]
		desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		desc.add_theme_font_override("font", _bold_font())
		desc.add_theme_font_size_override("font_size", 15)
		desc.add_theme_color_override("font_color", DesignTokens.TEXT_LIGHT)
		vb.add_child(desc)

		# Estrelas (3).
		var stars := HBoxContainer.new()
		stars.alignment = BoxContainer.ALIGNMENT_CENTER
		stars.add_theme_constant_override("separation", 6)
		vb.add_child(stars)
		var star_labels: Array = []
		for s in range(3):
			var sl := Label.new()
			sl.text = "★"
			sl.add_theme_font_override("font", _bold_font())
			sl.add_theme_font_size_override("font_size", 40)
			sl.add_theme_color_override("font_color", Color(0.80, 0.80, 0.82, 1.0))
			stars.add_child(sl)
			star_labels.append(sl)

		var spacer := Control.new()
		spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
		vb.add_child(spacer)

		var btn := Button.new()
		btn.custom_minimum_size = Vector2(0, 56)
		btn.text = "JOGAR"
		btn.add_theme_font_override("font", _bold_font())
		btn.add_theme_font_size_override("font_size", 20)
		btn.add_theme_color_override("font_color", DesignTokens.TEXT_PRIMARY)
		btn.add_theme_stylebox_override("normal", DesignTokens.frosted_pill(18))
		btn.add_theme_stylebox_override("hover", DesignTokens.frosted_pill_hover(18))
		btn.pressed.connect(func(): _on_level(tier))
		vb.add_child(btn)

		_level_cards.append(card)
		_level_stars.append(star_labels)
		_level_btns.append(btn)

func _refresh() -> void:
	for i in range(3):
		var tier: int = i + 1
		var unlocked: bool = ProgressionManager.is_tier_unlocked(tier)
		var card: Control = _level_cards[i]
		var btn: Button = _level_btns[i]
		var stars: Array = _level_stars[i]
		var best: int = ProgressionManager.stars_for(tier)
		for s in range(3):
			var sl: Label = stars[s]
			if s < best:
				sl.add_theme_color_override("font_color", Color(1.0, 0.82, 0.20, 1.0))
			else:
				sl.add_theme_color_override("font_color", Color(0.80, 0.80, 0.82, 1.0))
		if unlocked:
			btn.disabled = false
			btn.text = "JOGAR"
			btn.add_theme_color_override("font_color", DesignTokens.TEXT_PRIMARY)
			card.modulate = Color(1, 1, 1, 1)
			card.mouse_filter = Control.MOUSE_FILTER_STOP
		else:
			# Bloqueado: botão ainda clicável para exibir o aviso de estrelas faltantes.
			btn.disabled = false
			btn.text = "🔒 BLOQUEADO"
			btn.add_theme_color_override("font_color", Color(0.60, 0.40, 0.05, 1.0))
			card.modulate = Color(1, 1, 1, 0.55)
			card.mouse_filter = Control.MOUSE_FILTER_STOP

	# Destaque animado no nível recém-desbloqueado.
	if _newly_unlocked_tier >= 1 and _newly_unlocked_tier <= 3:
		var idx: int = _newly_unlocked_tier - 1
		_pulse_card(_level_cards[idx])

	# Sobrevivência: oculta totalmente até desbloquear (3★ em todos os níveis).
	var surv_unlocked: bool = ProgressionManager.is_survival_unlocked()
	survival_card.visible = surv_unlocked
	if surv_unlocked:
		survival_btn.disabled = false
		survival_lock_label.visible = false
		survival_unlocked_row.visible = true
		survival_btn.text = "JOGAR SOBREVIVÊNCIA"

func _remaining_for_survival() -> int:
	var n := 0
	for t in range(1, 4):
		if ProgressionManager.stars_for(t) < 3:
			n += 1
	return n

func _pulse_card(card: Control) -> void:
	card.pivot_offset = card.size * 0.5
	if SettingsManager.animations_enabled and not SettingsManager.static_mode:
		var tw := create_tween().set_loops()
		tw.tween_property(card, "scale", Vector2(1.045, 1.045), 0.7).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		tw.tween_property(card, "scale", Vector2.ONE, 0.7).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

## Anima a Sobrevivência surgindo: o card cresce de 0→170px de altura enquanto
## os cards de nível (que compartilham o espaço com EXPAND_FILL) se comprimem
## automaticamente, sem sobreposição nem corte. Layout responsivo preenchendo a tela.
func _animate_survival_in() -> void:
	if not ProgressionManager.is_survival_unlocked():
		survival_card.visible = false
		survival_card.custom_minimum_size.y = 170.0
		survival_card.modulate.a = 1.0
		return

	survival_card.visible = true
	var target_h: float = 170.0
	if SettingsManager.animations_enabled and not SettingsManager.static_mode:
		# Começa colapsado (altura 0) e transparente; o VBox remaneja o espaço,
		# comprimindo os cards de nível de forma suave.
		survival_card.custom_minimum_size.y = 0.0
		survival_card.modulate.a = 0.0
		survival_card.pivot_offset = Vector2(survival_card.size.x * 0.5, 0.0)
		var tw := create_tween().set_parallel(true)
		tw.tween_property(survival_card, "custom_minimum_size:y", target_h, 0.65).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		tw.tween_property(survival_card, "modulate:a", 1.0, 0.5).set_delay(0.15)
	else:
		survival_card.custom_minimum_size.y = target_h
		survival_card.modulate.a = 1.0

func _on_level(tier: int) -> void:
	if not ProgressionManager.is_tier_unlocked(tier):
		_show_lock_warning(tier)
		return
	AudioManager.play_click()
	SettingsManager.selected_level = tier
	SettingsManager.save_settings()
	DataManager.start_session(tier)
	SceneTransition.change_scene("res://scenes/gameplay/Gameplay.tscn")
	play_level_requested.emit(tier)

## Exibe aviso informando quantas estrelas faltam no nível anterior.
func _show_lock_warning(tier: int) -> void:
	AudioManager.play_wrong()
	if warning_label == null:
		return
	var prev: int = tier - 1
	var have: int = ProgressionManager.stars_for(prev)
	var need: int = ProgressionManager.STARS_TO_UNLOCK
	var missing: int = maxi(need - have, 0)
	if missing <= 0:
		# Requisito já cumprido, mas o desbloqueio não propagou (ex: override). Reabre.
		warning_label.visible = false
		return
	warning_label.text = "Conquiste %d estrela(s) no Nível %d para liberar o Nível %d. Você tem %d de %d." % [
		need, prev, tier, have, need
	]
	warning_label.visible = true
	warning_label.modulate.a = 0.0
	if SettingsManager.animations_enabled and not SettingsManager.static_mode:
		var tw := create_tween()
		tw.tween_property(warning_label, "modulate:a", 1.0, 0.2)

func _on_survival() -> void:
	if not ProgressionManager.is_survival_unlocked():
		return
	AudioManager.play_click()
	SceneTransition.change_scene("res://scenes/gameplay/Survival.tscn")
	survival_requested.emit()

func _on_back() -> void:
	AudioManager.play_click()
	SceneTransition.change_scene("res://scenes/main_menu/MainMenu.tscn")

func _on_help() -> void:
	AudioManager.play_click()
	AudioManager.play_voice("res://assets/audio/words/instrucao_jogo.wav")

func _bold_font() -> Font:
	return load("res://assets/fonts/font_bold.ttf")

func _card_style(base: Color) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = base
	sb.set_corner_radius_all( DesignTokens.RADIUS_MD)
	sb.border_width_left = 3
	sb.border_width_top = 3
	sb.border_width_right = 3
	sb.border_width_bottom = 3
	sb.border_color = Color(1, 1, 1, 0.8)
	sb.shadow_color = Color(0.08, 0.28, 0.38, 0.12)
	sb.shadow_size = 12
	return sb