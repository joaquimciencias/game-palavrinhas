## Design Tokens — Palavrinhas
## Centraliza todas as cores, espaçamentos e estilos do jogo.
## Use `class_name DesignTokens` para acessar como estática (NÃO é autoload).
class_name DesignTokens
extends RefCounted

# ── Paleta Base (Aqua-Blue) ──────────────────────────────────────────
const BG_AQUA         := Color(0.831, 0.945, 0.976, 1.0)   # #D4F1F9
const BG_AQUA_LIGHT   := Color(0.910, 0.973, 1.000, 1.0)   # #E8F8FF
const BG_GRADIENT_TOP := Color(0.870, 0.957, 0.988, 1.0)   # #DEF4FC
const BG_GRADIENT_BOT := Color(0.800, 0.925, 0.965, 1.0)   # #CCECF6

# ── Cores dos Quadrantes (Pastel Quente) ─────────────────────────────
const QUADRANT_YELLOW  := Color("FEF3C7")  # Pastel Mellow Cream
const QUADRANT_GREEN   := Color("D1FAE5")  # Pastel Mint
const QUADRANT_PINK    := Color("FFE4E6")  # Pastel Rose
const QUADRANT_BLUE    := Color("E0F2FE")  # Pastel Sky

const QUADRANT_COLORS := [QUADRANT_YELLOW, QUADRANT_GREEN, QUADRANT_PINK, QUADRANT_BLUE]

# ── Feedback ─────────────────────────────────────────────────────────
const CORRECT_GREEN    := Color("A7F3D0")  # Mint verde para acerto
const CORRECT_AURA     := Color("6EE7B7")  # Aura verde
const WRONG_AMBER      := Color("FBBF24")  # Âmbar (nunca vermelho)
const WRONG_AMBER_SOFT := Color("FDE68A")  # Âmbar claro

# ── Tipografia ───────────────────────────────────────────────────────
const TEXT_PRIMARY     := Color("1B4F72")  # Azul-marinho profundo
const TEXT_SECONDARY   := Color("2C3E50")  # Cinza-azulado
const TEXT_LIGHT       := Color("547A8F")  # Cinza-azul médio
const TEXT_WHITE       := Color(1, 1, 1, 1)

# ── Botões Frosted Glass ─────────────────────────────────────────────
const FROSTED_BG       := Color(1.0, 1.0, 1.0, 0.35)
const FROSTED_BORDER   := Color(1.0, 1.0, 1.0, 0.50)
const FROSTED_HOVER    := Color(1.0, 1.0, 1.0, 0.50)
const FROSTED_PRESSED  := Color(1.0, 1.0, 1.0, 0.25)

# ── Modal Overlay ────────────────────────────────────────────────────
const MODAL_DIM        := Color(0.831, 0.945, 0.976, 0.75)  # Aqua translúcido
const MODAL_PANEL_BG   := Color(1.0, 1.0, 1.0, 0.96)

# ── Espaçamento (Escala 8pt) ────────────────────────────────────────
const SPACE_XS := 4
const SPACE_SM := 8
const SPACE_MD := 16
const SPACE_LG := 24
const SPACE_XL := 32
const SPACE_2XL := 48

# ── Bordas ───────────────────────────────────────────────────────────
const RADIUS_SM  := 12
const RADIUS_MD  := 20
const RADIUS_LG  := 28
const RADIUS_PILL := 999

# ── Animação ─────────────────────────────────────────────────────────
const HOVER_SCALE       := Vector2(1.02, 1.02)
const PRESS_SCALE       := Vector2(0.97, 0.97)
const ANIM_DURATION_MS  := 120  # ms
const TRANSITION_IN     := 0.3  # seconds
const TRANSITION_OUT    := 0.3  # seconds
const COGNITIVE_PAUSE   := 1.5  # seconds

# ── Particles ────────────────────────────────────────────────────────
const PARTICLE_ALPHA   := 0.12
const PARTICLE_SPEED   := 28.0  # px/s
const PARTICLE_LETTERS := ["A", "B", "C", "D", "E", "F", "G", "H",
	"I", "J", "K", "L", "M", "N", "O", "P", "Q", "R", "S", "T",
	"U", "V", "W", "X", "Y", "Z"]
const PARTICLE_ICONS   := ["☆", "♡", "✿", "☀", "⚓", "✎", "♫", "⌂"]

# ═══ Helper Functions ═══════════════════════════════════════════════

## Cria um StyleBoxFlat estilo "vidro jateado" (frosted-glass pill).
static func frosted_pill(radius: int = RADIUS_PILL) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = FROSTED_BG
	sb.set_corner_radius_all(radius)
	sb.set_border_width_all(2)
	sb.border_color = FROSTED_BORDER
	sb.content_margin_left = SPACE_LG
	sb.content_margin_right = SPACE_LG
	sb.content_margin_top = SPACE_MD
	sb.content_margin_bottom = SPACE_MD
	sb.shadow_color = Color(0, 0, 0, 0.08)
	sb.shadow_size = 6
	return sb

## Cria um StyleBoxFlat de hover frosted (mais claro).
static func frosted_pill_hover(radius: int = RADIUS_PILL) -> StyleBoxFlat:
	var sb := frosted_pill(radius)
	sb.bg_color = FROSTED_HOVER
	return sb

## Cria um StyleBoxFlat de pressionado.
static func frosted_pill_pressed(radius: int = RADIUS_PILL) -> StyleBoxFlat:
	var sb := frosted_pill(radius)
	sb.bg_color = FROSTED_PRESSED
	return sb

## Cria um StyleBoxFlat para painéis de modal.
static func modal_panel(radius: int = RADIUS_LG) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = MODAL_PANEL_BG
	sb.set_corner_radius_all(radius)
	sb.shadow_color = Color(0, 0, 0, 0.12)
	sb.shadow_size = 16
	sb.content_margin_left = SPACE_LG
	sb.content_margin_right = SPACE_LG
	sb.content_margin_top = SPACE_LG
	sb.content_margin_bottom = SPACE_LG
	return sb

## Cria um StyleBoxFlat para quadrant cards.
static func card_bg(base_color: Color, radius: int = RADIUS_MD) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = base_color
	sb.set_corner_radius_all(radius)
	return sb
