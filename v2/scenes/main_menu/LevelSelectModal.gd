extends Control
class_name LevelSelectModal

signal level_selected(level: int)
signal closed

@onready var lvl1_btn: Button = $PanelContainer/MarginContainer/VBoxContainer/CardsContainer/Level1Card/VBox/SelectBtn
@onready var lvl2_btn: Button = $PanelContainer/MarginContainer/VBoxContainer/CardsContainer/Level2Card/VBox/SelectBtn
@onready var lvl3_btn: Button = $PanelContainer/MarginContainer/VBoxContainer/CardsContainer/Level3Card/VBox/SelectBtn
@onready var close_btn: Button = $PanelContainer/MarginContainer/VBoxContainer/CloseBtn

@onready var card1: Control = $PanelContainer/MarginContainer/VBoxContainer/CardsContainer/Level1Card
@onready var card2: Control = $PanelContainer/MarginContainer/VBoxContainer/CardsContainer/Level2Card
@onready var card3: Control = $PanelContainer/MarginContainer/VBoxContainer/CardsContainer/Level3Card

@onready var title1: Label = $PanelContainer/MarginContainer/VBoxContainer/CardsContainer/Level1Card/VBox/LvlTitle
@onready var title2: Label = $PanelContainer/MarginContainer/VBoxContainer/CardsContainer/Level2Card/VBox/LvlTitle
@onready var title3: Label = $PanelContainer/MarginContainer/VBoxContainer/CardsContainer/Level3Card/VBox/LvlTitle

var _base_titles := ["NÍVEL 1: FÁCIL", "NÍVEL 2: MÉDIO", "NÍVEL 3: AVANÇADO"]

func _ready() -> void:
	lvl1_btn.pressed.connect(func(): _on_select(1))
	lvl2_btn.pressed.connect(func(): _on_select(2))
	lvl3_btn.pressed.connect(func(): _on_select(3))
	close_btn.pressed.connect(_on_close)
	# Atualiza cadeados sempre que o modal fica visível.
	visibility_changed.connect(_refresh_locks)

func _refresh_locks() -> void:
	if not visible:
		return
	var cards := [card1, card2, card3]
	var btns := [lvl1_btn, lvl2_btn, lvl3_btn]
	var titles := [title1, title2, title3]
	for i in range(3):
		var tier: int = i + 1
		var unlocked: bool = ProgressionManager.is_tier_unlocked(tier)
		var card: Control = cards[i]
		var btn: Button = btns[i]
		var title: Label = titles[i]
		btn.disabled = not unlocked
		if unlocked:
			title.text = _base_titles[i]
			card.modulate = Color(1, 1, 1, 1)
			card.mouse_filter = Control.MOUSE_FILTER_STOP
		else:
			title.text = "🔒 " + _base_titles[i]
			card.modulate = Color(1, 1, 1, 0.55)
			card.mouse_filter = Control.MOUSE_FILTER_IGNORE

func _on_select(level: int) -> void:
	if not ProgressionManager.is_tier_unlocked(level):
		return
	AudioManager.play_click()
	SettingsManager.selected_level = level
	SettingsManager.save_settings()
	level_selected.emit(level)
	visible = false

func _on_close() -> void:
	AudioManager.play_click()
	visible = false
	closed.emit()
