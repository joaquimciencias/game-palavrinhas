## PS3WavesBackground — Fundo com ondas fluidas aceleradas por shader na GPU
## Movimento sedoso e livre de flicker do PlayStation 3 com patinhas acolhedoras.
class_name PS3WavesBackground
extends ColorRect

var waves_material: ShaderMaterial
var is_active: bool = true
var internal_time: float = 0.0

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE

	# Cria o ShaderMaterial com o shader ps3_waves.gdshader
	var shader_res = load("res://shaders/ps3_waves.gdshader")
	if shader_res:
		waves_material = ShaderMaterial.new()
		waves_material.shader = shader_res
		material = waves_material

	if SettingsManager:
		SettingsManager.animations_toggled.connect(_on_animations_toggled)
		is_active = SettingsManager.animations_enabled and not SettingsManager.static_mode
		_apply_state()

func _process(delta: float) -> void:
	if is_active:
		internal_time += delta * 0.35
	else:
		if waves_material:
			waves_material.set_shader_parameter("custom_time", internal_time)

func _on_animations_toggled(enabled: bool) -> void:
	is_active = enabled and not SettingsManager.static_mode
	_apply_state()

func _apply_state() -> void:
	if waves_material:
		waves_material.set_shader_parameter("is_active", is_active)
		if not is_active:
			waves_material.set_shader_parameter("custom_time", internal_time)

func _draw() -> void:
	# Desenha a trilha de patinhas de bichinho pontilhada
	var w: float = size.x
	var h: float = size.y
	if w <= 0.0 or h <= 0.0:
		return

	var paw_count: int = 14
	var paw_color: Color = Color(0.106, 0.31, 0.447, 0.09)

	for i in range(paw_count):
		var frac: float = float(i) / float(paw_count)
		var px: float = frac * (w * 0.95) + w * 0.05
		var py: float = h * 0.68 + sin(frac * PI * 1.2) * (h * 0.16)
		
		var offset_y: float = 6.0 if (i % 2 == 0) else -6.0
		var pos: Vector2 = Vector2(px, py + offset_y)
		
		draw_circle(pos, 5.0, paw_color)
		draw_circle(pos + Vector2(-4.0, -6.0), 2.2, paw_color)
		draw_circle(pos + Vector2(0.0, -8.0), 2.4, paw_color)
		draw_circle(pos + Vector2(4.0, -6.0), 2.2, paw_color)
