extends Control
class_name InstructionsModal

signal start_requested
signal closed

@onready var title_label: Label = $PanelContainer/MarginContainer/VBoxContainer/TitleLabel
@onready var step1_label: Label = $PanelContainer/MarginContainer/VBoxContainer/StepsVBox/Step1
@onready var step2_label: Label = $PanelContainer/MarginContainer/VBoxContainer/StepsVBox/Step2
@onready var step3_label: Label = $PanelContainer/MarginContainer/VBoxContainer/StepsVBox/Step3
@onready var start_btn: Button = $PanelContainer/MarginContainer/VBoxContainer/ButtonsRow/StartBtn
@onready var back_btn: Button = $PanelContainer/MarginContainer/VBoxContainer/ButtonsRow/BackBtn2

func _ready() -> void:
	start_btn.pressed.connect(_on_start)
	back_btn.pressed.connect(_on_back)
	_load_text()

func _load_text() -> void:
	title_label.text = "COMO JOGAR"
	step1_label.text = "1. OUÇA a palavra que aparece com carinho."
	step2_label.text = "2. TOQUE na imagem correspondente com calma."
	step3_label.text = "3. Ao acertar, a imagem brilha em tela cheia!"

func _on_start() -> void:
	AudioManager.play_click()
	visible = false
	start_requested.emit()

func _on_back() -> void:
	AudioManager.play_click()
	visible = false
	closed.emit()
