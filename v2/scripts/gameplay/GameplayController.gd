extends Control

@onready var quadrants_container: Control = $GameArea/QuadrantsContainer
@onready var central_card: PanelContainer = $GameArea/CentralCard
@onready var central_word_label: Label = $GameArea/CentralCard/HBox/WordLabel

# Mode B (Imagem no centro, botões de palavras embaixo)
@onready var mode_b_area: VBoxContainer = $GameArea/ModeBArea
@onready var mode_b_image: TextureRect = $GameArea/ModeBArea/ImageCard/TextureRect
@onready var mode_b_speaker: Button = $GameArea/ModeBArea/ImageCard/SpeakerBtn
@onready var mode_b_buttons_container: HBoxContainer = $GameArea/ModeBArea/WordButtonsGrid

# Header UI Motivacional
@onready var progress_label: Label = $Header/CenterHBox/BadgeContainer/ProgressLabel
@onready var stars_trail: Node = $Header/CenterHBox/StarsTrail
@onready var back_btn: Button = $Header/BackBtn
@onready var instruction_btn: Button = $Header/InstructionBtn
@onready var mute_btn: Button = $Header/MuteBtn

# Modais e Efeitos
@onready var confirm_modal: Control = $ConfirmModal
@onready var confirm_yes_btn: Button = $ConfirmModal/Panel/VBox/ButtonsRow/YesBtn
@onready var confirm_no_btn: Button = $ConfirmModal/Panel/VBox/ButtonsRow/NoBtn
@onready var reward_modal: RewardModal = $RewardModal
@onready var sparkle_fx: SparkleFX = $SparkleFX
@onready var bonus_badge: Label = $GameArea/BonusBadge

const QUADRANT_COLORS = [
	Color("FEF3C7"), # Pastel Mellow Cream
	Color("D1FAE5"), # Pastel Mint
	Color("FFE4E6"), # Pastel Rose
	Color("E0F2FE")  # Pastel Sky
]

var round_items: Array = []
var current_question_index: int = 0
var current_target_item: Dictionary = {}
var current_options: Array = []
var is_first_try_for_question: bool = true
var is_processing_answer: bool = false

var quadrant_cards: Array[QuadrantCard] = []
var _bonus_pulse_tween: Tween

func _ready() -> void:
	back_btn.pressed.connect(_on_back_pressed)
	instruction_btn.pressed.connect(_on_instruction_pressed)
	mute_btn.pressed.connect(_on_mute_pressed)
	central_card.gui_input.connect(_on_central_card_gui_input)
	mode_b_speaker.pressed.connect(_on_repeat_word_audio)

	confirm_yes_btn.pressed.connect(_on_confirm_quit)
	confirm_no_btn.pressed.connect(func(): confirm_modal.visible = false)
	confirm_modal.visible = false

	reward_modal.play_again_requested.connect(_on_play_again)
	reward_modal.back_to_menu_requested.connect(_on_back_to_menu)
	reward_modal.visible = false

	_setup_quadrant_references()
	_update_mute_ui()
	_start_new_game()

func _setup_quadrant_references() -> void:
	quadrant_cards.clear()
	for child in quadrants_container.get_children():
		if child is QuadrantCard:
			quadrant_cards.append(child)
			child.card_clicked.connect(_on_quadrant_card_clicked)

func _update_mute_ui() -> void:
	if SettingsManager.is_global_muted:
		mute_btn.modulate = Color(1, 0.5, 0.5, 0.7)
	else:
		mute_btn.modulate = Color(1, 1, 1, 1)

func _on_mute_pressed() -> void:
	AudioManager.toggle_mute()
	_update_mute_ui()

func _start_new_game() -> void:
	current_question_index = 0
	# Ajusta ao tier realmente jogável (respeita cadeado da progressão).
	var tier: int = ProgressionManager.effective_tier(SettingsManager.selected_level)
	SettingsManager.selected_level = tier
	DataManager.start_session(tier, 10)
	# Convidados (prévia do próximo nível) e revisão distribuída.
	var guests: bool = ProgressionManager.should_include_guests(tier)
	var review: bool = ProgressionManager.is_review_session()
	# Filtra a rodada pelo tier linguístico selecionado (N1/N2/N3).
	round_items = DataManager.get_round_items(
		10, tier,
		guests, ProgressionManager.guest_count(),
		review, ProgressionManager.review_count()
	)
	if round_items.is_empty():
		push_error("Nenhum item carregado para a rodada (tier %d)." % tier)
		return
	_load_question(current_question_index)

func _load_question(index: int) -> void:
	if index >= round_items.size():
		_on_round_completed()
		return

	current_question_index = index
	current_target_item = round_items[index]
	is_first_try_for_question = true
	is_processing_answer = false

	var q_num = index + 1
	var total = round_items.size()
	progress_label.text = "QUESTÃO %d DE %d" % [q_num, total]
	stars_trail.set_progress(index, total, false)

	var is_baba_mode = (SettingsManager.game_mode == "WORD_TO_IMAGE")
	quadrants_container.visible = is_baba_mode
	central_card.visible = is_baba_mode
	mode_b_area.visible = not is_baba_mode

	# Destaque de "prévia do próximo nível" para itens convidados.
	_update_bonus_badge()

	# Número de opções: AUTO (fixo por tier) ou CUSTOM (ajuste do professor).
	var opt_count: int = SettingsManager.resolve_opt_count()

	current_options = DataManager.get_question_options(
		current_target_item,
		SettingsManager.selected_level,
		opt_count
	)

	if is_baba_mode:
		_setup_babadum_view()
	else:
		_setup_mode_b_view()

	# Pronúncia no início da questão (respeitando o toggle)
	if SettingsManager.autoplay_voice:
		var audio_path = current_target_item.get("audio_file", "")
		if audio_path != "":
			AudioManager.play_voice(audio_path)

func _setup_babadum_view() -> void:
	# A palavra (silabada) ou frase é o elemento central de atenção.
	# Fonte dinâmica: frases e palavras longas reduzem para caber com legibilidade.
	var shown_text := SettingsManager.display_text(current_target_item)
	central_word_label.text = shown_text
	var is_phrase: bool = current_target_item.get("phrase_flag", false)
	var base_size := 72 if SettingsManager.font_size_mode == "LARGE" else 56
	var final_size := base_size
	if is_phrase:
		# Frases: fonte menor para caber em múltiplas linhas.
		final_size = 44 if SettingsManager.font_size_mode == "LARGE" else 36
	elif shown_text.length() > 14:
		final_size = 52 if SettingsManager.font_size_mode == "LARGE" else 42
	elif shown_text.length() > 9:
		final_size = 64 if SettingsManager.font_size_mode == "LARGE" else 50
	central_word_label.add_theme_font_size_override("font_size", final_size)

	_apply_quadrants_layout(SettingsManager.selected_level, current_options.size())

	central_card.modulate.a = 1.0
	if SettingsManager.animations_enabled and not SettingsManager.static_mode:
		central_card.scale = Vector2(0.85, 0.85)
		var tween = create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tween.tween_property(central_card, "scale", Vector2.ONE, 0.28)
	else:
		central_card.scale = Vector2.ONE

## Mostra/oculta o selo de "prévia do próximo nível" para itens convidados.
## Cria antecipação: badge pulsante + chuva de sparkles dourados.
func _update_bonus_badge() -> void:
	if bonus_badge == null:
		return
	# Interrompe qualquer pulso anterior.
	if _bonus_pulse_tween and _bonus_pulse_tween.is_valid():
		_bonus_pulse_tween.kill()
	var is_guest: bool = current_target_item.get("is_guest", false)
	var is_review: bool = current_target_item.get("is_review", false)
	if is_guest:
		bonus_badge.text = "✨ PRÉVIA DO PRÓXIMO NÍVEL ✨"
		bonus_badge.add_theme_color_override("font_color", Color(0.90, 0.48, 0.10, 1.0))
		bonus_badge.visible = true
		_animate_bonus_badge()
		# Chuva de antecipação no topo da área de jogo.
		var top_center := Vector2(size.x * 0.5, 70.0)
		sparkle_fx.emit_sparkles(top_center)
	elif is_review:
		bonus_badge.text = "🔁 REVISÃO — É SEMPRE BOM PRATICAR!"
		bonus_badge.add_theme_color_override("font_color", Color(0.20, 0.50, 0.70, 1.0))
		bonus_badge.visible = true
		bonus_badge.scale = Vector2.ONE
		bonus_badge.modulate.a = 1.0
	else:
		bonus_badge.visible = false

func _animate_bonus_badge() -> void:
	if SettingsManager.animations_enabled and not SettingsManager.static_mode:
		bonus_badge.pivot_offset = bonus_badge.size * 0.5
		bonus_badge.scale = Vector2(0.9, 0.9)
		bonus_badge.modulate.a = 0.0
		var tw := create_tween().set_parallel(true)
		tw.tween_property(bonus_badge, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_property(bonus_badge, "modulate:a", 1.0, 0.25)
		# Pulso suave contínuo enquanto o convidado está em tela.
		var pulse := create_tween().set_loops()
		_bonus_pulse_tween = pulse
		pulse.tween_property(bonus_badge, "scale", Vector2(1.06, 1.06), 0.7).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		pulse.tween_property(bonus_badge, "scale", Vector2.ONE, 0.7).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	else:
		bonus_badge.scale = Vector2.ONE
		bonus_badge.modulate.a = 1.0

func _apply_quadrants_layout(_level: int, option_count: int) -> void:
	for card in quadrant_cards:
		card.visible = false
		card.z_index = 0
		card.modulate = Color(1, 1, 1, 1)

	match option_count:
		2:
			_set_card_anchors(quadrant_cards[0], 0.0, 0.0, 0.5, 1.0)
			_set_card_anchors(quadrant_cards[1], 0.5, 0.0, 1.0, 1.0)
			quadrant_cards[0].visible = true
			quadrant_cards[1].visible = true
			quadrant_cards[0].setup_card(current_options[0], 0, QUADRANT_COLORS[0])
			quadrant_cards[1].setup_card(current_options[1], 1, QUADRANT_COLORS[1])
		3:
			_set_card_anchors(quadrant_cards[0], 0.0, 0.0, 0.5, 0.5)
			_set_card_anchors(quadrant_cards[1], 0.5, 0.0, 1.0, 0.5)
			_set_card_anchors(quadrant_cards[2], 0.0, 0.5, 1.0, 1.0)
			quadrant_cards[0].visible = true
			quadrant_cards[1].visible = true
			quadrant_cards[2].visible = true
			quadrant_cards[0].setup_card(current_options[0], 0, QUADRANT_COLORS[0])
			quadrant_cards[1].setup_card(current_options[1], 1, QUADRANT_COLORS[1])
			quadrant_cards[2].setup_card(current_options[2], 2, QUADRANT_COLORS[2])
		4, _:
			_set_card_anchors(quadrant_cards[0], 0.0, 0.0, 0.5, 0.5)
			_set_card_anchors(quadrant_cards[1], 0.5, 0.0, 1.0, 0.5)
			_set_card_anchors(quadrant_cards[2], 0.0, 0.5, 0.5, 1.0)
			_set_card_anchors(quadrant_cards[3], 0.5, 0.5, 1.0, 1.0)
			for i in range(4):
				if i < current_options.size():
					quadrant_cards[i].visible = true
					quadrant_cards[i].setup_card(current_options[i], i, QUADRANT_COLORS[i])

func _set_card_anchors(card: Control, a_left: float, a_top: float, a_right: float, a_bottom: float) -> void:
	card.anchor_left = a_left
	card.anchor_top = a_top
	card.anchor_right = a_right
	card.anchor_bottom = a_bottom
	card.offset_left = 0.0
	card.offset_top = 0.0
	card.offset_right = 0.0
	card.offset_bottom = 0.0

func _setup_mode_b_view() -> void:
	var img_path = current_target_item.get("image_file", "")
	if img_path != "" and ResourceLoader.exists(img_path):
		mode_b_image.texture = load(img_path)
	else:
		# Item sem imagem ainda (ex: novos itens aguardando SVG/foto): fica em branco.
		mode_b_image.texture = null

	for child in mode_b_buttons_container.get_children():
		child.queue_free()

	for opt in current_options:
		var btn = Button.new()
		btn.custom_minimum_size = Vector2(240, 75)
		btn.focus_mode = Control.FOCUS_ALL
		btn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		btn.theme_override_font_sizes["font_size"] = 28 if SettingsManager.font_size_mode == "LARGE" else 22
		btn.text = SettingsManager.display_text(opt)

		btn.add_theme_stylebox_override("normal", DesignTokens.frosted_pill(20))
		btn.add_theme_stylebox_override("hover", DesignTokens.frosted_pill_hover(20))
		btn.add_theme_color_override("font_color", DesignTokens.TEXT_PRIMARY)
		btn.add_theme_color_override("font_hover_color", DesignTokens.TEXT_PRIMARY)

		btn.pressed.connect(func(): _on_mode_b_option_clicked(btn, opt))
		mode_b_buttons_container.add_child(btn)

func _on_quadrant_card_clicked(card: QuadrantCard) -> void:
	if is_processing_answer:
		return

	var is_correct = (card.item_data.get("word_code") == current_target_item.get("word_code"))
	if is_correct:
		_handle_correct_answer(card)
	else:
		_handle_wrong_answer(card)

func _on_mode_b_option_clicked(btn: Button, item: Dictionary) -> void:
	if is_processing_answer:
		return

	var is_correct = (item.get("word_code") == current_target_item.get("word_code"))
	if is_correct:
		is_processing_answer = true
		DataManager.record_answer(is_first_try_for_question, current_target_item)

		var correct_style := StyleBoxFlat.new()
		correct_style.bg_color = DesignTokens.CORRECT_GREEN
		correct_style.set_corner_radius_all(20)
		btn.add_theme_stylebox_override("normal", correct_style)
		btn.add_theme_color_override("font_color", DesignTokens.TEXT_PRIMARY)

		for child in mode_b_buttons_container.get_children():
			if child is Button and child != btn:
				var tw := create_tween()
				tw.tween_property(child, "modulate:a", 0.0, 0.35).set_trans(Tween.TRANS_SINE)

		AudioManager.play_correct()
		stars_trail.set_progress(current_question_index + 1, round_items.size(), true)
		sparkle_fx.emit_sparkles(btn.global_position + btn.size * 0.5)
		_play_success_speech_and_advance()
	else:
		is_first_try_for_question = false
		btn.disabled = true
		btn.modulate.a = 0.45
		AudioManager.play_wrong()
		
		# Recurso pedagógico TEA: repetir a palavra alvo ao errar
		if SettingsManager.repeat_word_on_wrong:
			var target_audio = current_target_item.get("audio_file", "")
			if target_audio != "":
				AudioManager.play_voice(target_audio)
		else:
			AudioManager.play_voice("res://assets/audio/words/tente_outra_vez.wav")

func _handle_correct_answer(card: QuadrantCard) -> void:
	is_processing_answer = true
	DataManager.record_answer(is_first_try_for_question, current_target_item)

	var correct_index := quadrant_cards.find(card)

	# 1. As opções erradas são empurradas para fora da tela
	for i in quadrant_cards.size():
		var other_card := quadrant_cards[i]
		if other_card.visible and i != correct_index:
			var push_dir: Vector2 = Vector2.ZERO
			match i:
				0: push_dir = Vector2(-1.0, -0.8).normalized()
				1: push_dir = Vector2(1.0, -0.8).normalized()
				2: push_dir = Vector2(-1.0, 0.8).normalized()
				3: push_dir = Vector2(1.0, 0.8).normalized()
				_: push_dir = Vector2(0.0, 1.0)
			other_card.push_out_of_screen(push_dir)

	# 2. O cartão da palavra central faz fade out suave
	var card_fade := create_tween()
	card_fade.tween_property(central_card, "modulate:a", 0.0, 0.25)
	card_fade.parallel().tween_property(central_card, "scale", Vector2(0.8, 0.8), 0.25)

	# 3. O quadrante vencedor expande para preencher 100% da GameArea
	card.expand_to_full_area()

	# 4. Trilha motivacional acende a estrela e pula alegremente
	stars_trail.set_progress(current_question_index + 1, round_items.size(), true)

	# 5. Dispara a chuva de sparkles mobile no centro da tela
	var center_pos := Vector2(size.x * 0.5, size.y * 0.52)
	sparkle_fx.emit_sparkles(center_pos)

	AudioManager.play_correct()
	_play_success_speech_and_advance()

func _play_success_speech_and_advance() -> void:
	var word_audio = current_target_item.get("audio_file", "")
	if word_audio != "" and not SettingsManager.is_global_muted and ResourceLoader.exists(word_audio):
		await AudioManager.play_voice_and_wait(word_audio)

		var praises = [
			"res://assets/audio/words/muito_bem.wav",
			"res://assets/audio/words/parabens.wav",
			"res://assets/audio/words/voce_acertou.wav"
		]
		praises.shuffle()
		await AudioManager.play_voice_and_wait(praises[0])

	await get_tree().create_timer(DesignTokens.COGNITIVE_PAUSE).timeout
	_load_question(current_question_index + 1)

func _handle_wrong_answer(card: QuadrantCard) -> void:
	is_first_try_for_question = false
	card.play_wrong_feedback()
	AudioManager.play_wrong()

	# Recurso pedagógico TEA: repete a palavra com carinho ao errar
	if SettingsManager.repeat_word_on_wrong:
		var target_audio = current_target_item.get("audio_file", "")
		if target_audio != "":
			AudioManager.play_voice(target_audio)
	else:
		AudioManager.play_voice("res://assets/audio/words/tente_outra_vez.wav")

func _on_round_completed() -> void:
	var report = DataManager.finish_session()
	# Registra a sessão na progressão pedagógica (desbloqueio de tiers).
	var prog := ProgressionManager.record_session(
		int(report.get("level_played", SettingsManager.selected_level)),
		int(report.get("first_try_correct", 0)),
		int(report.get("total_items", round_items.size()))
	)
	reward_modal.show_reward(report, prog)

func _on_play_again() -> void:
	_start_new_game()

func _on_back_to_menu() -> void:
	SceneTransition.change_scene("res://scenes/main_menu/MainMenu.tscn")

func _on_repeat_word_audio() -> void:
	AudioManager.play_click()
	var audio_path = current_target_item.get("audio_file", "")
	if audio_path != "":
		AudioManager.play_voice(audio_path)

func _on_central_card_gui_input(event: InputEvent) -> void:
	if is_processing_answer:
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		_on_repeat_word_audio()

func _on_instruction_pressed() -> void:
	AudioManager.play_click()
	if SettingsManager.game_mode == "WORD_TO_IMAGE":
		AudioManager.play_voice("res://assets/audio/words/instrucao_jogo.wav")
	else:
		AudioManager.play_voice("res://assets/audio/words/instrucao_modo_palavra.wav")

func _on_back_pressed() -> void:
	AudioManager.play_click()
	confirm_modal.visible = true

func _on_confirm_quit() -> void:
	AudioManager.play_click()
	SceneTransition.change_scene("res://scenes/main_menu/MainMenu.tscn")
