## SettingsModal — Tela de Configurações redesenhada.
## Interface dinâmica com navegação lateral por categorias, linhas de ajuste
## reutilizáveis (toggles, sliders, segmentos) e feedback visual imediato
## (toast/snackbar) a cada alteração salva automaticamente.
extends Control
class_name SettingsModal

signal closed

const FONT_BOLD := preload("res://assets/fonts/font_bold.ttf")
const FONT_REG := preload("res://assets/fonts/font_regular.ttf")
const ICON_MIC := preload("res://assets/images/ui/icon_mic.svg")
const ICON_BACK := preload("res://assets/images/ui/back.svg")

# Paleta
const C_PRIMARY := Color("1B4F72")
const C_ACCENT := Color("2A7DB0")
const C_ACCENT_SOFT := Color("9FD4E8")
const C_TEXT := Color("2C3E50")
const C_TEXT_LIGHT := Color("547A8F")
const C_BG := Color("F2FAFC")
const C_CARD := Color("FFFFFF")
const C_ON := Color("34C77B")
const C_OFF := Color("C9D6DE")
const C_WARN := Color("E0A800")

# Estado de navegação
var _pages: Dictionary = {}        # key -> VBox de conteúdo
var _nav_buttons: Dictionary = {}  # key -> Button
var _current_page: String = ""

# Referências de widgets (para atualização de UI)
var _voice_slider: HSlider
var _voice_val: Label
var _sfx_slider: HSlider
var _sfx_val: Label
var _speed_slider: HSlider
var _speed_val: Label
var _autoplay_toggle: Button
var _repeat_toggle: Button
var _anim_toggle: Button
var _static_toggle: Button
var _case_toggle: Button
var _size_toggle: Button
var _mode_toggle: Button
var _count_seg: HBoxContainer
var _unlock_toggle: Button
var _reset_btn: Button

# Toast
var _toast_panel: PanelContainer
var _toast_label: Label
var _toast_tween: Tween
var _content_host: Control
var _sidebar: VBoxContainer
var _page_title_label: Label

func _ready() -> void:
	_build_ui()
	_load_current_values()
	_navigate_to("audio")

# ══════════════════════════════════════════════════════════════════════
# Construção da UI
# ══════════════════════════════════════════════════════════════════════
func _build_ui() -> void:
	# Fundo escurecido clicável fecha.
	var dim := ColorRect.new()
	dim.color = Color(0.11, 0.31, 0.45, 0.55)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	dim.gui_input.connect(_on_dim_input)
	add_child(dim)

	# Painel principal centralizado.
	# PRESET_CENTER ancora o retângulo no ponto central (0.5, 0.5) com offsets 0,
	# o que faria o painel crescer para baixo/direita a partir do centro (desalinhado).
	# Definimos offsets simétricos (±metade do tamanho) para centralizar de fato.
	var panel := PanelContainer.new()
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.custom_minimum_size = Vector2(920, 600)
	panel.offset_left = -460.0
	panel.offset_top = -300.0
	panel.offset_right = 460.0
	panel.offset_bottom = 300.0
	panel.add_theme_stylebox_override("panel", _panel_style())
	add_child(panel)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 0)
	margin.add_theme_constant_override("margin_top", 0)
	margin.add_theme_constant_override("margin_right", 0)
	margin.add_theme_constant_override("margin_bottom", 0)
	panel.add_child(margin)

	var root_h := HBoxContainer.new()
	root_h.add_theme_constant_override("separation", 0)
	margin.add_child(root_h)

	# Sidebar
	var sb_panel := PanelContainer.new()
	sb_panel.custom_minimum_size = Vector2(240, 0)
	sb_panel.add_theme_stylebox_override("panel", _sidebar_style())
	root_h.add_child(sb_panel)
	var inner := MarginContainer.new()
	inner.add_theme_constant_override("margin_left", 16)
	inner.add_theme_constant_override("margin_top", 20)
	inner.add_theme_constant_override("margin_right", 12)
	inner.add_theme_constant_override("margin_bottom", 20)
	sb_panel.add_child(inner)
	_sidebar = VBoxContainer.new()
	_sidebar.add_theme_constant_override("separation", 6)
	inner.add_child(_sidebar)

	var title := Label.new()
	title.text = "CONFIGURAÇÕES"
	title.add_theme_font_override("font", FONT_BOLD)
	title.add_theme_font_size_override("font_size", 20)
	title.add_theme_color_override("font_color", Color(1, 1, 1, 1))
	_sidebar.add_child(title)
	var spacer0 := Control.new()
	spacer0.custom_minimum_size = Vector2(0, 8)
	_sidebar.add_child(spacer0)

	_add_nav(_sidebar, "audio", "🔊", "Som e Locução")
	_add_nav(_sidebar, "sensory", "🧩", "Acessibilidade")
	_add_nav(_sidebar, "text", "🔤", "Texto")
	_add_nav(_sidebar, "game", "🎮", "Jogo e Mediação")

	# Área de conteúdo (direita).
	var right := VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.add_theme_constant_override("separation", 12)
	root_h.add_child(right)

	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 12)
	right.add_child(header)
	var back := Button.new()
	back.custom_minimum_size = Vector2(44, 44)
	back.icon = ICON_BACK
	back.flat = true
	back.expand_icon = true
	back.pressed.connect(_on_close_pressed)
	header.add_child(back)
	var page_title := Label.new()
	page_title.name = "PageTitle"
	page_title.text = "Som e Locução"
	page_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	page_title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	page_title.add_theme_font_override("font", FONT_BOLD)
	page_title.add_theme_font_size_override("font_size", 24)
	page_title.add_theme_color_override("font_color", C_PRIMARY)
	header.add_child(page_title)
	_page_title_label = page_title
	var close_lbl := Button.new()
	close_lbl.text = "PRONTO ✓"
	close_lbl.custom_minimum_size = Vector2(140, 44)
	close_lbl.add_theme_font_override("font", FONT_BOLD)
	close_lbl.add_theme_font_size_override("font_size", 16)
	close_lbl.add_theme_color_override("font_color", C_PRIMARY)
	close_lbl.add_theme_stylebox_override("normal", _save_btn_style())
	close_lbl.add_theme_stylebox_override("hover", _save_btn_style(true))
	close_lbl.pressed.connect(_on_close_pressed)
	header.add_child(close_lbl)

	# Scroll com o conteúdo da página ativa.
	var scroll := ScrollContainer.new()
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	right.add_child(scroll)
	_content_host = VBoxContainer.new()
	_content_host.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_content_host.add_theme_constant_override("separation", 14)
	scroll.add_child(_content_host)

	# Constrói as páginas dentro do host.
	_build_audio_page()
	_build_sensory_page()
	_build_text_page()
	_build_game_page()

	# Toast (overlay no canto inferior do painel).
	_build_toast(panel)

func _add_nav(parent: VBoxContainer, key: String, icon: String, label: String) -> void:
	var b := Button.new()
	b.text = "%s  %s" % [icon, label]
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.toggle_mode = true
	b.custom_minimum_size = Vector2(0, 48)
	b.add_theme_font_override("font", FONT_BOLD)
	b.add_theme_font_size_override("font_size", 15)
	b.add_theme_stylebox_override("normal", _nav_style(false))
	b.add_theme_stylebox_override("hover", _nav_style(false, true))
	b.add_theme_stylebox_override("pressed", _nav_style(true))
	b.add_theme_color_override("font_color", Color(1, 1, 1, 0.9))
	b.add_theme_color_override("font_hover_color", Color(1, 1, 1, 1))
	b.add_theme_color_override("font_pressed_color", Color(1, 1, 1, 1))
	b.pressed.connect(func(): _navigate_to(key))
	parent.add_child(b)
	_nav_buttons[key] = b

# ── Páginas ───────────────────────────────────────────────────────────
func _new_page(key: String, title: String) -> VBoxContainer:
	var page := VBoxContainer.new()
	page.name = "Page_" + key
	page.add_theme_constant_override("separation", 14)
	page.visible = false
	_content_host.add_child(page)
	_pages[key] = page
	return page

func _build_audio_page() -> void:
	var p := _new_page("audio", "Som e Locução")
	p.add_child(_section_header("Volume e Velocidade"))

	_voice_slider = _slider_row(p, "Volume da locução", 0, 100, 1, "%d%%", _on_voice_changed)
	_sfx_slider = _slider_row(p, "Efeitos sonoros", 0, 100, 1, "%d%%", _on_sfx_changed)
	_speed_slider = _slider_row(p, "Velocidade da voz", 0.8, 1.2, 0.05, "%.2fx", _on_speed_changed)

	p.add_child(_section_header("Comportamento da fala"))
	_autoplay_toggle = _toggle_row(p, "Falar a palavra ao iniciar a questão",
		"Lê automaticamente ao abrir cada atividade.",
		_on_autoplay_pressed)
	_repeat_toggle = _toggle_row(p, "Repetir a palavra-alvo ao errar",
		"Reforça a pronúncia correta em vez de dizer 'tente outra vez'.",
		_on_repeat_pressed)

	var test := Button.new()
	test.text = "🔊  Ouvir som de teste"
	test.custom_minimum_size = Vector2(0, 46)
	test.add_theme_font_override("font", FONT_BOLD)
	test.add_theme_font_size_override("font_size", 16)
	test.add_theme_color_override("font_color", C_PRIMARY)
	test.add_theme_stylebox_override("normal", _ghost_btn_style())
	test.add_theme_stylebox_override("hover", _ghost_btn_style(true))
	test.pressed.connect(_on_test_sound)
	p.add_child(test)

func _build_sensory_page() -> void:
	var p := _new_page("sensory", "Acessibilidade Sensorial")
	p.add_child(_section_header("Conforto sensorial (TEA)"))

	_anim_toggle = _toggle_row(p, "Animações e movimento",
		"Animações suaves, partículas e transições.",
		_on_anim_pressed)
	_static_toggle = _toggle_row(p, "Modo calmo (estático total)",
		"Desliga todo movimento e efeitos — ideal para sobrecarga sensorial.",
		_on_static_pressed)

	var tip := _info_card("Dica: o Modo Calmo desativa automaticamente as animações. Reative-as depois se desejar.")
	p.add_child(tip)

func _build_text_page() -> void:
	var p := _new_page("text", "Texto e Alfabetização")
	p.add_child(_section_header("Aparência do texto"))

	_case_toggle = _toggle_row(p, "Caixa alta (GATO)",
		"Alterna entre MAIÚSCULAS e minúsculas. Ligado = CAIXA ALTA.",
		_on_case_pressed)
	_size_toggle = _toggle_row(p, "Fonte grande",
		"Aumenta o tamanho do texto para melhor leitura.",
		_on_size_pressed)

	var preview := _preview_card()
	p.add_child(preview)
	_refresh_text_preview()

func _build_game_page() -> void:
	var p := _new_page("game", "Jogo e Mediação")
	p.add_child(_section_header("Alternativas por questão"))
	_mode_toggle = _toggle_row(p, "Quantidade manual de opções",
		"Ligado = professor define manualmente. Desligado = automático por nível.",
		_on_mode_pressed)

	_count_seg = HBoxContainer.new()
	_count_seg.add_theme_constant_override("separation", 8)
	p.add_child(_count_seg)
	for n in [2, 3, 4]:
		var b := Button.new()
		b.text = "%d opções" % n
		b.toggle_mode = true
		b.custom_minimum_size = Vector2(0, 42)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.add_theme_font_override("font", FONT_BOLD)
		b.add_theme_font_size_override("font_size", 15)
		b.add_theme_color_override("font_color", C_PRIMARY)
		b.add_theme_stylebox_override("normal", _ghost_btn_style())
		b.add_theme_stylebox_override("hover", _ghost_btn_style(true))
		b.add_theme_stylebox_override("pressed", _seg_selected_style())
		b.pressed.connect(func(): _on_count_selected(n))
		_count_seg.add_child(b)

	p.add_child(_section_header("Mediação (progressão)"))
	_unlock_toggle = _toggle_row(p, "Liberar todos os níveis",
		"Modo mediador: libera os 3 níveis e a Sobrevivência, exibe 3★ em todos.",
		_on_unlock_all_pressed)

	p.add_child(_section_header("Zona de risco"))
	_reset_btn = Button.new()
	_reset_btn.text = "⚠  Zerar progresso (voltar ao Nível 1)"
	_reset_btn.custom_minimum_size = Vector2(0, 48)
	_reset_btn.add_theme_font_override("font", FONT_BOLD)
	_reset_btn.add_theme_font_size_override("font_size", 16)
	_reset_btn.add_theme_color_override("font_color", Color("B23A2E"))
	_reset_btn.add_theme_stylebox_override("normal", _danger_btn_style())
	_reset_btn.add_theme_stylebox_override("hover", _danger_btn_style(true))
	_reset_btn.pressed.connect(_on_reset_progress_pressed)
	p.add_child(_reset_btn)

# ── Widgets de linha ──────────────────────────────────────────────────
func _section_header(text: String) -> Label:
	var l := Label.new()
	l.text = text.to_upper()
	l.add_theme_font_override("font", FONT_BOLD)
	l.add_theme_font_size_override("font_size", 13)
	l.add_theme_color_override("font_color", C_TEXT_LIGHT)
	return l

func _slider_row(parent: VBoxContainer, label: String, min_v: float, max_v: float, step: float, fmt: String, cb: Callable) -> HSlider:
	# Linha única: [rótulo] ...... [slider] [valor]
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", _card_style())
	parent.add_child(card)
	var m := MarginContainer.new()
	m.add_theme_constant_override("margin_left", 22)
	m.add_theme_constant_override("margin_top", 14)
	m.add_theme_constant_override("margin_right", 22)
	m.add_theme_constant_override("margin_bottom", 14)
	card.add_child(m)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 16)
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	m.add_child(h)

	var lab := Label.new()
	lab.text = label
	lab.custom_minimum_size = Vector2(190, 0)
	lab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lab.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lab.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lab.add_theme_font_override("font", FONT_BOLD)
	lab.add_theme_font_size_override("font_size", 17)
	lab.add_theme_color_override("font_color", C_TEXT)
	h.add_child(lab)

	var slider := HSlider.new()
	slider.min_value = min_v
	slider.max_value = max_v
	slider.step = step
	slider.custom_minimum_size = Vector2(220, 28)
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(slider)

	var val := Label.new()
	val.text = fmt % min_v
	val.custom_minimum_size = Vector2(64, 0)
	val.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	val.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	val.add_theme_font_override("font", FONT_BOLD)
	val.add_theme_font_size_override("font_size", 17)
	val.add_theme_color_override("font_color", C_ACCENT)
	h.add_child(val)

	match label:
		"Volume da locução":
			_voice_slider = slider
			_voice_val = val
		"Efeitos sonoros":
			_sfx_slider = slider
			_sfx_val = val
		"Velocidade da voz":
			_speed_slider = slider
			_speed_val = val
	slider.value_changed.connect(func(x): cb.call(x))
	return slider

func _toggle_row(parent: VBoxContainer, title: String, desc: String, cb: Callable) -> Button:
	# Linha única: [título] ............ [switch]
	# A descrição vira tooltip (aparece ao passar o mouse), evitando segunda linha.
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", _card_style())
	card.tooltip_text = desc
	parent.add_child(card)
	var m := MarginContainer.new()
	m.add_theme_constant_override("margin_left", 22)
	m.add_theme_constant_override("margin_top", 14)
	m.add_theme_constant_override("margin_right", 22)
	m.add_theme_constant_override("margin_bottom", 14)
	card.add_child(m)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 16)
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	m.add_child(h)

	var t := Label.new()
	t.text = title
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	t.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	t.add_theme_font_override("font", FONT_BOLD)
	t.add_theme_font_size_override("font_size", 17)
	t.add_theme_color_override("font_color", C_TEXT)
	h.add_child(t)

	# Botão de alternância: a COR é o único indicador de estado (sem texto).
	# Verde = ativo, cinza = inativo. Hover/pressed dão feedback tátil.
	var sw := Button.new()
	sw.toggle_mode = false
	sw.custom_minimum_size = Vector2(76, 44)
	sw.focus_mode = Control.FOCUS_NONE
	sw.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	sw.text = ""
	sw.tooltip_text = desc
	sw.add_theme_stylebox_override("normal", _state_btn_style(false))
	sw.add_theme_stylebox_override("hover", _state_btn_style(false, true))
	sw.add_theme_stylebox_override("pressed", _state_btn_style(true))
	sw.add_theme_stylebox_override("hover_pressed", _state_btn_style(true, true))
	sw.pressed.connect(func(): cb.call())
	h.add_child(sw)
	return sw

func _info_card(text: String) -> PanelContainer:
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", _info_style())
	var m := MarginContainer.new()
	m.add_theme_constant_override("margin_left", 22)
	m.add_theme_constant_override("margin_top", 16)
	m.add_theme_constant_override("margin_right", 22)
	m.add_theme_constant_override("margin_bottom", 16)
	card.add_child(m)
	var l := Label.new()
	l.text = text
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_override("font", FONT_REG)
	l.add_theme_font_size_override("font_size", 14)
	l.add_theme_color_override("font_color", C_TEXT)
	m.add_child(l)
	return card

func _preview_card() -> PanelContainer:
	var card := PanelContainer.new()
	card.name = "TextPreview"
	card.add_theme_stylebox_override("panel", _info_style())
	var m := MarginContainer.new()
	m.add_theme_constant_override("margin_left", 16)
	m.add_theme_constant_override("margin_top", 16)
	m.add_theme_constant_override("margin_right", 16)
	m.add_theme_constant_override("margin_bottom", 16)
	card.add_child(m)
	var l := Label.new()
	l.name = "PreviewLabel"
	l.text = "GATO"
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_override("font", FONT_BOLD)
	l.add_theme_color_override("font_color", C_PRIMARY)
	m.add_child(l)
	return card

# ── Estilos ───────────────────────────────────────────────────────────
func _panel_style() -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = C_BG
	sb.set_corner_radius_all(26)
	sb.set_border_width_all(1)
	sb.border_color = Color(1, 1, 1, 0.9)
	sb.shadow_color = Color(0.08, 0.28, 0.38, 0.22)
	sb.shadow_size = 28
	return sb

func _sidebar_style() -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color("1F6E93")
	sb.corner_radius_top_left = 26
	sb.corner_radius_bottom_left = 26
	sb.corner_radius_top_right = 0
	sb.corner_radius_bottom_right = 0
	return sb

func _card_style() -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = C_CARD
	sb.set_corner_radius_all(16)
	sb.set_border_width_all(1)
	sb.border_color = Color(0.85, 0.93, 0.96, 0.9)
	sb.shadow_color = Color(0.08, 0.28, 0.38, 0.06)
	sb.shadow_size = 4
	sb.content_margin_left = 0
	return sb

func _info_style() -> StyleBoxFlat:
	var sb := _card_style()
	sb.bg_color = Color("EAF6FB")
	sb.border_color = Color("9FD4E8")
	return sb

func _nav_style(active: bool, hover: bool = false) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	if active:
		sb.bg_color = Color(1, 1, 1, 0.22)
	elif hover:
		sb.bg_color = Color(1, 1, 1, 0.12)
	else:
		sb.bg_color = Color(0, 0, 0, 0)
	sb.set_corner_radius_all(12)
	sb.content_margin_left = 14
	sb.content_margin_right = 10
	return sb

func _state_btn_style(on: bool, hover: bool = false) -> StyleBoxFlat:
	# Botão de estado: verde = LIGADO, neutro = DESLIGADO.
	# hover/pressed dão feedback tátil imediato (clareia no hover, escurece no clique).
	var sb := StyleBoxFlat.new()
	if on:
		sb.bg_color = Color("2E9E5B") if not hover else Color("36B36A")
	else:
		sb.bg_color = Color("C9D6DE") if not hover else Color("B4C4CF")
	sb.set_corner_radius_all(14)
	sb.content_margin_left = 16
	sb.content_margin_right = 16
	return sb

func _save_btn_style(hover: bool = false) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color("CFF3E6") if not hover else Color("B7ECD9")
	sb.set_corner_radius_all(14)
	sb.content_margin_left = 20
	sb.content_margin_right = 20
	return sb

func _ghost_btn_style(hover: bool = false) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color("EAF6FB") if not hover else Color("D8EEF7")
	sb.set_corner_radius_all(14)
	sb.content_margin_left = 16
	sb.content_margin_right = 16
	return sb

func _seg_selected_style() -> StyleBoxFlat:
	var sb := _ghost_btn_style(false)
	sb.bg_color = Color("2A7DB0")
	return sb

func _danger_btn_style(hover: bool = false) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color("FBEAE7") if not hover else Color("F6D7D1")
	sb.set_corner_radius_all(14)
	sb.content_margin_left = 16
	sb.content_margin_right = 16
	return sb

# ══════════════════════════════════════════════════════════════════════
# Navegação
# ══════════════════════════════════════════════════════════════════════
func _navigate_to(key: String) -> void:
	_current_page = key
	for k in _pages.keys():
		_pages[k].visible = (k == key)
	for k in _nav_buttons.keys():
		_nav_buttons[k].set_pressed_no_signal(k == key)
		_nav_buttons[k].add_theme_color_override("font_color",
			Color(1, 1, 1, 1) if k == key else Color(1, 1, 1, 0.75))
	_update_header_title(key)
	AudioManager.play_click()

func _update_header_title(key: String) -> void:
	if _page_title_label == null:
		return
	var titles := {
		"audio": "Som e Locução",
		"sensory": "Acessibilidade Sensorial",
		"text": "Texto e Alfabetização",
		"game": "Jogo e Mediação",
	}
	_page_title_label.text = titles.get(key, "Configurações")

# ══════════════════════════════════════════════════════════════════════
# Carregar / aplicar valores
# ══════════════════════════════════════════════════════════════════════
func _load_current_values() -> void:
	_voice_slider.set_value_no_signal(SettingsManager.voice_volume * 100.0)
	_voice_val.text = "%d%%" % int(SettingsManager.voice_volume * 100.0)
	_sfx_slider.set_value_no_signal(SettingsManager.sfx_volume * 100.0)
	_sfx_val.text = "%d%%" % int(SettingsManager.sfx_volume * 100.0)
	_speed_slider.set_value_no_signal(SettingsManager.voice_speed)
	_speed_val.text = "%.2fx" % SettingsManager.voice_speed

	_set_toggle(_autoplay_toggle, SettingsManager.autoplay_voice)
	_set_toggle(_repeat_toggle, SettingsManager.repeat_word_on_wrong)
	_set_toggle(_anim_toggle, SettingsManager.animations_enabled)
	_set_toggle(_static_toggle, SettingsManager.static_mode)
	_set_toggle(_case_toggle, SettingsManager.text_case == "UPPER")
	_set_toggle(_size_toggle, SettingsManager.font_size_mode == "LARGE")
	_set_toggle(_mode_toggle, SettingsManager.opt_count_mode == "CUSTOM")
	_set_toggle(_unlock_toggle, ProgressionManager.force_unlock_all)
	_refresh_count_segment()
	_refresh_text_preview()

func _set_toggle(btn: Button, on: bool) -> void:
	if btn == null:
		return
	# Sem texto: a cor (verde=ativo / cinza=inativo) é o único indicador.
	btn.text = ""
	btn.add_theme_stylebox_override("normal", _state_btn_style(on))
	btn.add_theme_stylebox_override("hover", _state_btn_style(on, true))

# ══════════════════════════════════════════════════════════════════════
# Callbacks de alteração (com feedback)
# ══════════════════════════════════════════════════════════════════════
func _on_voice_changed(v: float) -> void:
	SettingsManager.voice_volume = v / 100.0
	_voice_val.text = "%d%%" % int(v)
	SettingsManager.save_settings()
	_toast("Volume da locução: %d%%" % int(v))

func _on_sfx_changed(v: float) -> void:
	SettingsManager.sfx_volume = v / 100.0
	_sfx_val.text = "%d%%" % int(v)
	SettingsManager.save_settings()
	_toast("Efeitos sonoros: %d%%" % int(v))

func _on_speed_changed(v: float) -> void:
	SettingsManager.set_voice_speed(v)
	_speed_val.text = "%.2fx" % v
	_toast("Velocidade da voz: %.2fx" % v)

func _on_autoplay_pressed() -> void:
	AudioManager.play_click()
	SettingsManager.autoplay_voice = not SettingsManager.autoplay_voice
	SettingsManager.save_settings()
	_set_toggle(_autoplay_toggle, SettingsManager.autoplay_voice)
	_toast("Fala automática: %s" % ("ligada" if SettingsManager.autoplay_voice else "desligada"))

func _on_repeat_pressed() -> void:
	AudioManager.play_click()
	SettingsManager.set_repeat_word_on_wrong(not SettingsManager.repeat_word_on_wrong)
	_set_toggle(_repeat_toggle, SettingsManager.repeat_word_on_wrong)
	_toast("Ao errar: %s" % ("repete a palavra" if SettingsManager.repeat_word_on_wrong else "'tente outra vez'"))

func _on_anim_pressed() -> void:
	AudioManager.play_click()
	var new_state := not SettingsManager.animations_enabled
	if SettingsManager.static_mode and new_state:
		SettingsManager.set_static_mode(false)
		_set_toggle(_static_toggle, false)
	SettingsManager.set_animations_enabled(new_state)
	_set_toggle(_anim_toggle, SettingsManager.animations_enabled)
	_toast("Animações: %s" % ("ativadas" if SettingsManager.animations_enabled else "pausadas"))

func _on_static_pressed() -> void:
	AudioManager.play_click()
	var new_mode := not SettingsManager.static_mode
	SettingsManager.set_static_mode(new_mode)
	if new_mode:
		SettingsManager.set_animations_enabled(false)
	_set_toggle(_static_toggle, SettingsManager.static_mode)
	_set_toggle(_anim_toggle, SettingsManager.animations_enabled)
	_toast("Modo calmo: %s" % ("ativado" if SettingsManager.static_mode else "desativado"))

func _on_case_pressed() -> void:
	AudioManager.play_click()
	SettingsManager.text_case = "LOWER" if SettingsManager.text_case == "UPPER" else "UPPER"
	SettingsManager.save_settings()
	_set_toggle(_case_toggle, SettingsManager.text_case == "UPPER")
	_refresh_text_preview()
	_toast("Caixa: %s" % ("ALTA (GATO)" if SettingsManager.text_case == "UPPER" else "baixa (gato)"))

func _on_size_pressed() -> void:
	AudioManager.play_click()
	SettingsManager.font_size_mode = "MEDIUM" if SettingsManager.font_size_mode == "LARGE" else "LARGE"
	SettingsManager.save_settings()
	_set_toggle(_size_toggle, SettingsManager.font_size_mode == "LARGE")
	_refresh_text_preview()
	_toast("Fonte: %s" % ("grande" if SettingsManager.font_size_mode == "LARGE" else "normal"))

func _on_mode_pressed() -> void:
	AudioManager.play_click()
	if SettingsManager.opt_count_mode == "AUTO":
		SettingsManager.set_opt_count_mode("CUSTOM")
	else:
		SettingsManager.set_opt_count_mode("AUTO")
	_set_toggle(_mode_toggle, SettingsManager.opt_count_mode == "CUSTOM")
	_refresh_count_segment()
	_toast("Quantidade de opções: %s" % ("manual" if SettingsManager.opt_count_mode == "CUSTOM" else "automática"))

func _on_count_selected(n: int) -> void:
	AudioManager.play_click()
	SettingsManager.set_custom_opt_count(n)
	_refresh_count_segment()
	_toast("Alternativas por questão: %d" % n)

func _refresh_count_segment() -> void:
	if _count_seg == null:
		return
	var custom := SettingsManager.opt_count_mode == "CUSTOM"
	for i in _count_seg.get_child_count():
		var b := _count_seg.get_child(i) as Button
		var n: int = [2, 3, 4][i]
		var selected := custom and n == SettingsManager.custom_opt_count
		b.set_pressed_no_signal(selected)
		b.disabled = not custom
		b.modulate = Color(1, 1, 1, 1) if custom else Color(1, 1, 1, 0.45)
		if selected:
			b.add_theme_color_override("font_color", Color(1, 1, 1, 1))
		else:
			b.add_theme_color_override("font_color", C_PRIMARY)

func _on_unlock_all_pressed() -> void:
	AudioManager.play_click()
	ProgressionManager.set_force_unlock_all(not ProgressionManager.force_unlock_all)
	_set_toggle(_unlock_toggle, ProgressionManager.force_unlock_all)
	_toast("Níveis: %s" % ("TODOS liberados" if ProgressionManager.force_unlock_all else "progressão normal"))

func _on_reset_progress_pressed() -> void:
	AudioManager.play_click()
	ProgressionManager.reset_progress()
	SettingsManager.selected_level = 1
	SettingsManager.save_settings()
	_set_toggle(_unlock_toggle, false)
	_toast("Progresso zerado — pronto para recomeçar do Nível 1", true)

func _on_test_sound() -> void:
	AudioManager.play_correct()
	AudioManager.play_voice("res://assets/audio/words/muito_bem.wav")

# ══════════════════════════════════════════════════════════════════════
# Preview de texto
# ══════════════════════════════════════════════════════════════════════
func _refresh_text_preview() -> void:
	var host := _content_host.get_node_or_null("Page_text")
	if host == null:
		return
	var l := _find_label(host, "PreviewLabel")
	if l:
		var word := "GATO"
		if SettingsManager.text_case == "UPPER":
			word = word.to_upper()
		else:
			word = word.to_lower()
		l.text = word
		l.add_theme_font_size_override("font_size", 44 if SettingsManager.font_size_mode == "LARGE" else 30)

func _find_label(node: Node, lname: String) -> Label:
	if node is Label and node.name == lname:
		return node
	for c in node.get_children():
		var r := _find_label(c, lname)
		if r:
			return r
	return null

# ══════════════════════════════════════════════════════════════════════
# Toast / Snackbar
# ══════════════════════════════════════════════════════════════════════
func _build_toast(panel: PanelContainer) -> void:
	_toast_panel = PanelContainer.new()
	_toast_panel.add_theme_stylebox_override("panel", _toast_style())
	_toast_panel.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_toast_panel.offset_left = 24
	_toast_panel.offset_right = -24
	_toast_panel.offset_top = -70
	_toast_panel.offset_bottom = -16
	_toast_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_toast_panel.modulate.a = 0.0
	_toast_panel.visible = false
	panel.add_child(_toast_panel)
	_toast_label = Label.new()
	_toast_label.text = ""
	_toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_toast_label.add_theme_font_override("font", FONT_BOLD)
	_toast_label.add_theme_font_size_override("font_size", 16)
	_toast_label.add_theme_color_override("font_color", Color(1, 1, 1, 1))
	_toast_panel.add_child(_toast_label)

func _toast_style() -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.11, 0.31, 0.45, 0.96)
	sb.set_corner_radius_all(16)
	sb.shadow_color = Color(0, 0, 0, 0.25)
	sb.shadow_size = 12
	sb.content_margin_left = 20
	sb.content_margin_right = 20
	sb.content_margin_top = 12
	sb.content_margin_bottom = 12
	return sb

func _toast(message: String, is_warning: bool = false) -> void:
	if _toast_panel == null:
		return
	AudioManager.play_click()
	_toast_label.text = message
	_toast_panel.visible = true
	_toast_panel.modulate.a = 0.0
	if _toast_tween and _toast_tween.is_valid():
		_toast_tween.kill()
	if SettingsManager.animations_enabled and not SettingsManager.static_mode:
		_toast_tween = create_tween()
		_toast_tween.tween_property(_toast_panel, "modulate:a", 1.0, 0.18)
		_toast_tween.tween_interval(1.6)
		_toast_tween.tween_property(_toast_panel, "modulate:a", 0.0, 0.3)
		_toast_tween.tween_callback(func(): _toast_panel.visible = false)
	else:
		_toast_panel.modulate.a = 1.0
		await get_tree().create_timer(1.6).timeout
		_toast_panel.visible = false

# ══════════════════════════════════════════════════════════════════════
# Fechar
# ══════════════════════════════════════════════════════════════════════
func _on_dim_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_on_close_pressed()

func _on_close_pressed() -> void:
	AudioManager.play_click()
	visible = false
	closed.emit()