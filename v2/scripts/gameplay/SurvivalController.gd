## SurvivalController — Modo Sobrevivência (desbloqueado com 3★ em todos os níveis).
## Timer regressivo (30s). Acerto: +3s (teto 60s) e conta 1 acerto. Erro: -5s (mín. 0).
## Fim: tempo zerou. Resultado = total de palavras acertadas + recorde.
extends Control

@onready var time_bar: ProgressBar = $Header/TimeBar
@onready var time_label: Label = $Header/TopRow/CenterHBox/TimeLabel
@onready var score_label: Label = $Header/TopRow/CenterHBox/ScoreLabel
@onready var central_card: PanelContainer = $GameArea/CentralCard
@onready var central_word_label: Label = $GameArea/CentralCard/HBox/WordLabel
@onready var quadrants_container: Control = $GameArea/QuadrantsContainer
@onready var sparkle_fx: SparkleFX = $SparkleFX
@onready var back_btn: Button = $Header/TopRow/BackBtn
@onready var result_panel: PanelContainer = $ResultOverlay/Panel
@onready var result_title: Label = $ResultOverlay/Panel/VBox/Title
@onready var result_stats: Label = $ResultOverlay/Panel/VBox/Stats
@onready var result_again_btn: Button = $ResultOverlay/Panel/VBox/Buttons/AgainBtn
@onready var result_menu_btn: Button = $ResultOverlay/Panel/VBox/Buttons/MenuBtn

const QUADRANT_COLORS := [
	Color("FEF3C7"),
	Color("D1FAE5"),
	Color("FFE4E6"),
	Color("E0F2FE"),
]

const START_TIME := 30.0
const MAX_TIME := 60.0
const BONUS_CORRECT := 3.0
const PENALTY_WRONG := 5.0
const FIXED_OPTIONS := 4

var _time_left: float = START_TIME
var _score: int = 0
var _running: bool = false
var _processing: bool = false
var _target_item: Dictionary = {}
var _options: Array = []
var _cards: Array[QuadrantCard] = []
var _pool: Array = []
var _time_tween: Tween

func _ready() -> void:
	back_btn.pressed.connect(_on_back)
	central_card.gui_input.connect(_on_central_card_gui_input)
	result_again_btn.pressed.connect(_restart)
	result_menu_btn.pressed.connect(_on_back)
	result_panel.get_parent().visible = false

	_build_cards()
	_build_pool()
	_start_round()

func _build_cards() -> void:
	var packed: PackedScene = load("res://scenes/components/QuadrantCard.tscn")
	for i in range(4):
		var c: QuadrantCard = packed.instantiate()
		c.name = "Quadrant%d" % i
		c.card_clicked.connect(_on_card_clicked)
		quadrants_container.add_child(c)
		_cards.append(c)

func _build_pool() -> void:
	# Sobrevivência sorteia TODAS as palavras/frases do banco, de qualquer tier.
	# Sem filtro de nível, de tipo (palavra/frase) ou de imagem — itens sem arte
	# ainda são jogáveis (card sem imagem, texto central como dica).
	_pool.clear()
	for it in DataManager.all_items:
		_pool.append(it)

func _start_round() -> void:
	_running = true
	_processing = false
	_time_left = START_TIME
	_score = 0
	_update_score()
	result_panel.get_parent().visible = false
	_load_question()

func _load_question() -> void:
	if _pool.is_empty():
		_end_round()
		return
	_target_item = _pool[randi() % _pool.size()]
	_options = DataManager.get_question_options(_target_item, 1, FIXED_OPTIONS)
	central_word_label.text = SettingsManager.display_text(_target_item)
	central_word_label.add_theme_font_size_override("font_size", 56)
	_apply_layout()
	if SettingsManager.autoplay_voice:
		var ap: String = str(_target_item.get("audio_file", ""))
		if ap != "":
			AudioManager.play_voice(ap)

func _apply_layout() -> void:
	for c in _cards:
		c.visible = false
		c.modulate = Color(1, 1, 1, 1)
		c.z_index = 0
	var n: int = mini(_options.size(), 4)
	var slots := [
		[Vector2(0, 0), Vector2(0.5, 0.5)],
		[Vector2(0.5, 0), Vector2(1, 0.5)],
		[Vector2(0, 0.5), Vector2(0.5, 1)],
		[Vector2(0.5, 0.5), Vector2(1, 1)],
	]
	for i in range(n):
		var a: Array = slots[i]
		_set_anchors(_cards[i], a[0].x, a[0].y, a[1].x, a[1].y)
		_cards[i].visible = true
		_cards[i].setup_card(_options[i], i, QUADRANT_COLORS[i])

func _set_anchors(card: Control, al: float, at: float, ar: float, ab: float) -> void:
	card.anchor_left = al
	card.anchor_top = at
	card.anchor_right = ar
	card.anchor_bottom = ab
	card.offset_left = 0.0
	card.offset_top = 0.0
	card.offset_right = 0.0
	card.offset_bottom = 0.0

func _on_card_clicked(card: QuadrantCard) -> void:
	if not _running or _processing:
		return
	var correct: bool = card.item_data.get("word_code") == _target_item.get("word_code")
	if correct:
		_on_correct(card)
	else:
		_on_wrong(card)

func _on_correct(card: QuadrantCard) -> void:
	_processing = true
	_score += 1
	_update_score()
	_time_left = min(_time_left + BONUS_CORRECT, MAX_TIME)
	_update_time_ui()
	AudioManager.play_correct()
	card.expand_to_full_area()
	var center := Vector2(size.x * 0.5, size.y * 0.52)
	sparkle_fx.emit_sparkles(center)
	await get_tree().create_timer(0.85).timeout
	if not _running:
		return
	_processing = false
	_load_question()

func _on_wrong(card: QuadrantCard) -> void:
	_processing = true
	_time_left = max(_time_left - PENALTY_WRONG, 0.0)
	_update_time_ui()
	card.play_wrong_feedback()
	AudioManager.play_wrong()
	await get_tree().create_timer(0.5).timeout
	if not _running:
		return
	_processing = false
	if _time_left <= 0.0:
		_end_round()

func _update_score() -> void:
	score_label.text = "ACERTOS: %d" % _score

func _update_time_ui() -> void:
	time_label.text = "%ds" % int(ceil(_time_left))
	time_bar.max_value = MAX_TIME
	time_bar.value = _time_left

func _process(delta: float) -> void:
	if not _running or _processing:
		return
	_time_left -= delta
	if _time_left <= 0.0:
		_time_left = 0.0
		_update_time_ui()
		_end_round()
		return
	_update_time_ui()

func _end_round() -> void:
	if not _running:
		return
	_running = false
	var report := ProgressionManager.record_survival(_score)
	var is_new_record: bool = _score >= int(report.get("best", _score)) and _score > 0
	result_stats.text = "Você acertou %d palavra(s)!\nRecorde: %d" % [_score, int(report.get("best", _score))]
	if is_new_record:
		result_title.text = "NOVO RECORDE!"
		result_title.add_theme_color_override("font_color", Color(0.95, 0.65, 0.10))
		AudioManager.play_win()
		sparkle_fx.emit_sparkles(Vector2(size.x * 0.5, size.y * 0.4))
	else:
		result_title.text = "TEMPO ESGOTADO!"
		result_title.add_theme_color_override("font_color", Color(0.106, 0.31, 0.447))
	result_panel.get_parent().visible = true
	if SettingsManager.animations_enabled and not SettingsManager.static_mode:
		result_panel.scale = Vector2(0.85, 0.85)
		result_panel.modulate.a = 0.0
		var tw := create_tween().set_parallel(true)
		tw.tween_property(result_panel, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_property(result_panel, "modulate:a", 1.0, 0.25)
	else:
		result_panel.scale = Vector2.ONE
		result_panel.modulate.a = 1.0

func _repeat_audio() -> void:
	AudioManager.play_click()
	var ap: String = str(_target_item.get("audio_file", ""))
	if ap != "":
		AudioManager.play_voice(ap)

func _on_central_card_gui_input(event: InputEvent) -> void:
	if _processing:
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		_repeat_audio()

func _restart() -> void:
	AudioManager.play_click()
	_start_round()

func _on_back() -> void:
	AudioManager.play_click()
	SceneTransition.change_scene("res://scenes/main_menu/LevelSelectScreen.tscn")