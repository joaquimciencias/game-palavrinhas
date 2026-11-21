extends Control

@onready var quadrants_container: Control = $GameArea/QuadrantsContainer
@onready var central_card: PanelContainer = $GameArea/CentralCard
@onready var central_word_label: Label = $GameArea/CentralCard/HBox/WordLabel
@onready var central_audio_btn: Button = $GameArea/CentralCard/HBox/SpeakerBtn

# Mode B (Image in center, word buttons below)
@onready var mode_b_area: VBoxContainer = $GameArea/ModeBArea
@onready var mode_b_image: TextureRect = $GameArea/ModeBArea/ImageCard/TextureRect
@onready var mode_b_speaker: Button = $GameArea/ModeBArea/ImageCard/SpeakerBtn
@onready var mode_b_buttons_container: HBoxContainer = $GameArea/ModeBArea/WordButtonsGrid

# Header UI
@onready var progress_label: Label = $Header/CenterHBox/ProgressLabel
@onready var progress_bar: ProgressBar = $Header/CenterHBox/ProgressBar
@onready var back_btn: Button = $Header/BackBtn
@onready var instruction_btn: Button = $Header/InstructionBtn
@onready var mute_btn: Button = $Header/MuteBtn

# Modals
@onready var confirm_modal: Control = $ConfirmModal
@onready var confirm_yes_btn: Button = $ConfirmModal/Panel/VBox/ButtonsRow/YesBtn
@onready var confirm_no_btn: Button = $ConfirmModal/Panel/VBox/ButtonsRow/NoBtn
@onready var reward_modal: RewardModal = $RewardModal

const QUADRANT_COLORS = [
	Color("fdf1b8"), # Top-Left: Pastel Mellow Yellow
	Color("c7e8d8"), # Top-Right: Pastel Mint Green
	Color("fad7cd"), # Bottom-Left: Pastel Blush Coral
	Color("d5d8b5")  # Bottom-Right: Pastel Sage Olive
]

var round_items: Array = []
var current_question_index: int = 0
var current_target_item: Dictionary = {}
var current_options: Array = []
var is_first_try_for_question: bool = true
var is_processing_answer: bool = false

var quadrant_cards: Array[QuadrantCard] = []

func _ready() -> void:
	back_btn.pressed.connect(_on_back_pressed)
	instruction_btn.pressed.connect(_on_instruction_pressed)
	mute_btn.pressed.connect(_on_mute_pressed)
	central_audio_btn.pressed.connect(_on_repeat_word_audio)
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
		mute_btn.modulate = Color(1, 0.4, 0.4, 0.7)
	else:
		mute_btn.modulate = Color(1, 1, 1, 1)

func _on_mute_pressed() -> void:
	AudioManager.toggle_mute()
	_update_mute_ui()

func _start_new_game() -> void:
	current_question_index = 0
	DataManager.start_session(SettingsManager.selected_level, 10)
	round_items = DataManager.get_round_items(10)
	if round_items.is_empty():
		push_error("Nenhum item carregado para a rodada.")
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
	
	# Update progress bar & label
	var q_num = index + 1
	var total = round_items.size()
	progress_label.text = "QUESTÃO %d DE %d" % [q_num, total]
	progress_bar.max_value = total
	progress_bar.value = q_num
	
	var is_baba_mode = (SettingsManager.game_mode == "WORD_TO_IMAGE")
	quadrants_container.visible = is_baba_mode
	central_card.visible = is_baba_mode
	mode_b_area.visible = not is_baba_mode
	
	var opt_count = 4
	match SettingsManager.selected_level:
		1: opt_count = 2
		2: opt_count = 3
		3: opt_count = 4
		_: opt_count = 4
	
	# Get question options from DataManager
	current_options = DataManager.get_question_options(
		current_target_item,
		SettingsManager.selected_level,
		opt_count
	)
	
	if is_baba_mode:
		_setup_babadum_view()
	else:
		_setup_mode_b_view()
	
	# Autoplay pronunciation if enabled in settings
	if SettingsManager.autoplay_voice:
		var audio_path = current_target_item.get("audio_path", "")
		if audio_path != "":
			AudioManager.play_voice(audio_path)

func _setup_babadum_view() -> void:
	# Central Word Display
	var word_text = current_target_item.get("word", "")
	central_word_label.text = SettingsManager.format_word(word_text)
	
	# Font size adjustment based on settings
	if SettingsManager.font_size_mode == "LARGE":
		central_word_label.add_theme_font_size_override("font_size", 44)
	else:
		central_word_label.add_theme_font_size_override("font_size", 34)
	
	_apply_quadrants_layout(SettingsManager.selected_level, current_options.size())
	
	if SettingsManager.animations_enabled:
		central_card.scale = Vector2(0.9, 0.9)
		var tween = create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tween.tween_property(central_card, "scale", Vector2.ONE, 0.25)
	else:
		central_card.scale = Vector2.ONE

func _apply_quadrants_layout(_level: int, option_count: int) -> void:
	for card in quadrant_cards:
		card.visible = false
	
	match option_count:
		2:
			# NÍVEL 1: 2 opções de escolha proporcionais (lado a lado, 50% de largura cada)
			_set_card_anchors(quadrant_cards[0], 0.0, 0.0, 0.5, 1.0)
			_set_card_anchors(quadrant_cards[1], 0.5, 0.0, 1.0, 1.0)
			
			quadrant_cards[0].visible = true
			quadrant_cards[1].visible = true
			
			quadrant_cards[0].setup_card(current_options[0], 0, QUADRANT_COLORS[0])
			quadrant_cards[1].setup_card(current_options[1], 1, QUADRANT_COLORS[1])
		3:
			# NÍVEL 2: 3 opções de escolha proporcionais (2 superiores de 50% cada + 1 inferior ocupando 100% da largura)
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
			# NÍVEL 3: 4 opções de escolha (grid 2x2 clássico com 4 quadrantes simétricos)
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
	# Image in center
	var img_path = current_target_item.get("image_path", "")
	if img_path != "" and ResourceLoader.exists(img_path):
		mode_b_image.texture = load(img_path)
	
	# Clear previous buttons
	for child in mode_b_buttons_container.get_children():
		child.queue_free()
	
	# Create word buttons
	for opt in current_options:
		var btn = Button.new()
		btn.custom_minimum_size = Vector2(240, 75)
		btn.focus_mode = Control.FOCUS_ALL
		btn.theme_override_font_sizes["font_size"] = 28 if SettingsManager.font_size_mode == "LARGE" else 22
		btn.text = SettingsManager.format_word(opt.get("word", ""))
		
		var style = StyleBoxFlat.new()
		style.bg_color = Color("3498db")
		style.set_corner_radius_all(18)
		btn.add_theme_stylebox_override("normal", style)
		
		var hover_style = StyleBoxFlat.new()
		hover_style.bg_color = Color("2980b9")
		hover_style.set_corner_radius_all(18)
		btn.add_theme_stylebox_override("hover", hover_style)
		
		btn.pressed.connect(func(): _on_mode_b_option_clicked(btn, opt))
		mode_b_buttons_container.add_child(btn)

func _on_quadrant_card_clicked(card: QuadrantCard) -> void:
	if is_processing_answer:
		return
	
	var is_correct = (card.item_data.get("id") == current_target_item.get("id"))
	if is_correct:
		_handle_correct_answer(card)
	else:
		_handle_wrong_answer(card)

func _on_mode_b_option_clicked(btn: Button, item: Dictionary) -> void:
	if is_processing_answer:
		return
	
	var is_correct = (item.get("id") == current_target_item.get("id"))
	if is_correct:
		is_processing_answer = true
		DataManager.record_answer(is_first_try_for_question, current_target_item)
		btn.modulate = Color("2ecc71")
		AudioManager.play_correct()
		_play_success_speech_and_advance()
	else:
		is_first_try_for_question = false
		btn.disabled = true
		btn.modulate.a = 0.4
		AudioManager.play_wrong()
		AudioManager.play_voice("res://assets/audio/words/tente_outra_vez.wav")

func _handle_correct_answer(card: QuadrantCard) -> void:
	is_processing_answer = true
	DataManager.record_answer(is_first_try_for_question, current_target_item)
	
	# Visual feedback on card
	card.play_correct_feedback()
	
	# Audio feedback
	AudioManager.play_correct()
	_play_success_speech_and_advance()

func _play_success_speech_and_advance() -> void:
	var word_audio = current_target_item.get("audio_path", "")
	if word_audio != "" and not SettingsManager.is_global_muted:
		AudioManager.play_voice(word_audio)
		await AudioManager.voice_finished
		
		# Short pedagogical praise: "Muito bem!"
		var praises = [
			"res://assets/audio/words/muito_bem.wav",
			"res://assets/audio/words/parabens.wav",
			"res://assets/audio/words/voce_acertou.wav"
		]
		praises.shuffle()
		AudioManager.play_voice(praises[0])
		await AudioManager.voice_finished
	
	# Cognitive assimilation pause (1.5s as mandated in manual)
	await get_tree().create_timer(1.2).timeout
	_load_question(current_question_index + 1)

func _handle_wrong_answer(card: QuadrantCard) -> void:
	is_first_try_for_question = false
	card.play_wrong_feedback()
	AudioManager.play_wrong()
	AudioManager.play_voice("res://assets/audio/words/tente_outra_vez.wav")

func _on_round_completed() -> void:
	var report = DataManager.finish_session()
	reward_modal.show_reward(report)

func _on_play_again() -> void:
	_start_new_game()

func _on_back_to_menu() -> void:
	get_tree().change_scene_to_file("res://scenes/main_menu/MainMenu.tscn")

func _on_repeat_word_audio() -> void:
	AudioManager.play_click()
	var audio_path = current_target_item.get("audio_path", "")
	if audio_path != "":
		AudioManager.play_voice(audio_path)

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
	get_tree().change_scene_to_file("res://scenes/main_menu/MainMenu.tscn")
