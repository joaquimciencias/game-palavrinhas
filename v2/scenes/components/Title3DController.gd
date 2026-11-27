## Title3DController — Cria e anima as letras volumosas 3D de "PALAVRINHAS"
## Letras em arco 3D com iluminação PBR, chanfro suave e adereços tridimensionais.
extends Node3D

# Cores pastéis acetinadas para cada letra de "PALAVRINHAS"
const LETTER_COLORS = [
	Color("FF7043"), # P: Coral Quente
	Color("FFCA28"), # A: Dourado Amarelo
	Color("DCE775"), # L: Lima Suave
	Color("A5D6A7"), # A: Menta Pastel
	Color("80CBC4"), # V: Turquesa
	Color("4DD0E1"), # R: Ciano Céu
	Color("64B5F6"), # I: Azul Bebê
	Color("9575CD"), # N: Lilás
	Color("BA68C8"), # H: Roxo Suave
	Color("F06292"), # A: Rosa Doce
	Color("AB47BC")  # S: Magenta
]

const LETTERS = ["P", "A", "L", "A", "V", "R", "I", "N", "H", "A", "S"]

var letter_nodes: Array[Node3D] = []
var base_positions: Array[Vector3] = []
var time: float = 0.0

@onready var letters_container: Node3D = $LettersContainer
@onready var star_mesh: Node3D = $Adornments/Star
@onready var sun_mesh: Node3D = $Adornments/Sun

func _ready() -> void:
	_build_3d_arc_letters()

func _build_3d_arc_letters() -> void:
	for child in letters_container.get_children():
		child.queue_free()
	letter_nodes.clear()
	base_positions.clear()

	var total := LETTERS.size()
	var arc_radius := 4.2
	var angle_span := 1.25 # Radianos do arco
	var font_bold = load("res://assets/fonts/font_bold.ttf")

	for i in range(total):
		var frac: float = (float(i) / float(total - 1)) - 0.5 # de -0.5 a +0.5
		var angle: float = frac * angle_span

		# Posição ao longo do arco 3D
		var px: float = sin(angle) * arc_radius * 1.55
		var py: float = cos(angle) * (arc_radius * 0.45) - 0.8
		var pz: float = -abs(frac) * 0.4 # Curvatura sutil de profundidade

		var letter_pivot := Node3D.new()
		letters_container.add_child(letter_pivot)
		letter_pivot.position = Vector3(px, py, pz)
		letter_pivot.rotation.z = -angle * 0.7 # Inclinação tangencial do arco

		# Camada frontal da letra 3D com relevo
		var l3d := Label3D.new()
		l3d.text = LETTERS[i]
		if font_bold:
			l3d.font = font_bold
		l3d.font_size = 96
		l3d.pixel_size = 0.016
		l3d.billboard = BaseMaterial3D.BILLBOARD_DISABLED
		l3d.shaded = true
		l3d.double_sided = true
		l3d.modulate = LETTER_COLORS[i]
		l3d.outline_modulate = LETTER_COLORS[i].darkened(0.35)
		l3d.outline_size = 20
		l3d.position.z = 0.08
		letter_pivot.add_child(l3d)

		# Camada de profundidade (Extrusão tridimensional da letra)
		var l3d_back := Label3D.new()
		l3d_back.text = LETTERS[i]
		if font_bold:
			l3d_back.font = font_bold
		l3d_back.font_size = 96
		l3d_back.pixel_size = 0.016
		l3d_back.billboard = BaseMaterial3D.BILLBOARD_DISABLED
		l3d_back.shaded = true
		l3d_back.double_sided = true
		l3d_back.modulate = LETTER_COLORS[i].darkened(0.2)
		l3d_back.outline_modulate = LETTER_COLORS[i].darkened(0.45)
		l3d_back.outline_size = 24
		l3d_back.position.z = -0.05
		letter_pivot.add_child(l3d_back)

		letter_nodes.append(letter_pivot)
		base_positions.append(Vector3(px, py, pz))

func _process(delta: float) -> void:
	if not SettingsManager.animations_enabled or SettingsManager.static_mode:
		return

	time += delta * 1.8

	# Respiração orgânica ondulante pelas letras (Onda senoidal 3D suave)
	for i in range(letter_nodes.size()):
		var node: Node3D = letter_nodes[i]
		var base_p: Vector3 = base_positions[i]
		var phase: float = float(i) * 0.35
		var float_y: float = sin(time + phase) * 0.06
		var float_rot_y: float = sin(time * 0.8 + phase) * 0.08
		
		node.position.y = base_p.y + float_y
		node.rotation.y = float_rot_y

	# Animação dos adereços 3D
	if star_mesh:
		star_mesh.rotation.y += delta * 1.2
		star_mesh.position.y = 0.45 + sin(time * 1.2) * 0.05
	if sun_mesh:
		sun_mesh.rotation.z += delta * 0.8
