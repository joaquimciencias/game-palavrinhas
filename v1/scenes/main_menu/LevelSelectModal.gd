extends Control
class_name LevelSelectModal

signal level_selected(level: int)
signal closed

@onready var lvl1_btn: Button = $PanelContainer/VBoxContainer/CardsContainer/Level1Card/VBox/SelectBtn
@onready var lvl2_btn: Button = $PanelContainer/VBoxContainer/CardsContainer/Level2Card/VBox/SelectBtn
@onready var lvl3_btn: Button = $PanelContainer/VBoxContainer/CardsContainer/Level3Card/VBox/SelectBtn
@onready var close_btn: Button = $PanelContainer/VBoxContainer/CloseBtn

func _ready() -> void:
	lvl1_btn.pressed.connect(func(): _on_select(1))
	lvl2_btn.pressed.connect(func(): _on_select(2))
	lvl3_btn.pressed.connect(func(): _on_select(3))
	close_btn.pressed.connect(_on_close)

func _on_select(level: int) -> void:
	AudioManager.play_click()
	SettingsManager.selected_level = level
	SettingsManager.save_settings()
	level_selected.emit(level)
	visible = false

func _on_close() -> void:
	AudioManager.play_click()
	visible = false
	closed.emit()
