## WorldTheme — Sistema de "Estações" abstratas do Mundo das Palavras.
## Cada nível linguístico tem um humor cromático coeso (manhã, tarde, noite) e a
## Sobrevivência tem a "aurora". É a espinha dorsal narrativa/ambiental: todos os
## sistemas (menu, seleção, gameplay, recompensa) consomem daqui para manter a
## sensação de um mundo único. Sem trama; foco AEE/TEA (pastel, baixo estímulo).
class_name WorldTheme
extends RefCounted

## Retorna o dicionário de paleta de uma estação.
## Chaves: name, subtitle, difficulty (1..3), bg_top, bg_bottom, accent, soft.
static func palette(tier: int) -> Dictionary:
	match tier:
		2:
			return {
				"name": "TARDE DOURADA",
				"subtitle": "Palavras de 3 a 4 sílabas",
				"difficulty": 2,
				"bg_top": Color("FDF2DC"),
				"bg_bottom": Color("FBE0C4"),
				"accent": Color("D98E2B"),
				"soft": Color("F7D9A8"),
			}
		3:
			return {
				"name": "NOITE ESTRELADA",
				"subtitle": "Palavras longas e frases",
				"difficulty": 3,
				"bg_top": Color("E7E6F7"),
				"bg_bottom": Color("CFD3F0"),
				"accent": Color("5B6BB5"),
				"soft": Color("C9CDF0"),
			}
		_:
			return {
				"name": "MANHÃ SERENA",
				"subtitle": "Palavras de 1 a 2 sílabas",
				"difficulty": 1,
				"bg_top": Color("E8F8FF"),
				"bg_bottom": Color("D4F1F9"),
				"accent": Color("2A9DB0"),
				"soft": Color("BFE8F2"),
			}

## Paleta da Sobrevivência (Aurora).
static func survival() -> Dictionary:
	return {
		"name": "AURORA",
		"subtitle": "Contra o relógio",
		"difficulty": 3,
		"bg_top": Color("FDE7F0"),
		"bg_bottom": Color("DCE9FB"),
		"accent": Color("E0718F"),
		"soft": Color("F6C9D8"),
	}

## Cor de acento de uma estação.
static func accent(tier: int) -> Color:
	return palette(tier)["accent"]

## Nome amigável da estação.
static func name(tier: int) -> String:
	return palette(tier)["name"]

## Fundo (gradiente) como [topo, base] para ColorRect/GradientTexture.
static func background(tier: int) -> Array:
	var p := palette(tier)
	return [p["bg_top"], p["bg_bottom"]]

## Estilo de card (Painel) no tom da estação, com fundo suave e borda clara.
static func card_style(tier: int, radius: int = DesignTokens.RADIUS_MD) -> StyleBoxFlat:
	var p := palette(tier)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(1, 1, 1, 0.92)
	sb.set_corner_radius_all(radius)
	sb.set_border_width_all(2)
	sb.border_color = Color(p["soft"], 0.9)
	sb.shadow_color = Color(0.08, 0.28, 0.38, 0.08)
	sb.shadow_size = 6
	return sb

## Estilo de acento (botões/realces) no tom da estação.
static func accent_style(tier: int, radius: int = DesignTokens.RADIUS_MD) -> StyleBoxFlat:
	var p := palette(tier)
	var sb := StyleBoxFlat.new()
	sb.bg_color = p["accent"]
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = DesignTokens.SPACE_LG
	sb.content_margin_right = DesignTokens.SPACE_LG
	return sb