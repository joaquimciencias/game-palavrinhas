## ProgressionManager — Progressão por estrelas.
## Cada sessão concluída concede +1 estrela (teto 3), PORÉM só se o estudante
## atingir a taxa mínima de acerto de 1ª tentativa. Abaixo disso, 0★ naquela
## sessão (joga de novo). Desbloqueio do próximo nível: >= 2★ no anterior.
## Sobrevivência: desbloqueia com 3 estrelas em TODOS os níveis.
## Persistência em user://progression.json.
extends Node

signal progression_changed
signal tier_unlocked(tier: int)
signal survival_unlocked

const PROGRESSION_PATH := "user://progression.json"
const MAX_TIER := 3
const STAR_THRESHOLDS := [0.90, 0.70, 0.50]  # 3★, 2★, 1★
## Taxa mínima de acerto de 1ª tentativa para a sessão conceder estrela.
const MIN_RATE_FOR_STAR := 0.50

## Melhor número de estrelas por tier ("1".."3" -> 0..3).
var best_stars: Dictionary = { "1": 0, "2": 0, "3": 0 }
## Melhor taxa de acerto de 1ª tentativa por tier.
var best_rate: Dictionary = { "1": 0.0, "2": 0.0, "3": 0.0 }
## Sessões concluídas por tier.
var sessions_played: Dictionary = { "1": 0, "2": 0, "3": 0 }
## Total de sessões concluídas (revisão distribuída).
var total_sessions: int = 0
## Recorde da Sobrevivência (palavras acertadas).
var survival_best: int = 0
## Override do mediador: libera tudo.
var force_unlock_all: bool = false

func _ready() -> void:
	load_progress()

func _default_state() -> void:
	best_stars = { "1": 0, "2": 0, "3": 0 }
	best_rate = { "1": 0.0, "2": 0.0, "3": 0.0 }
	sessions_played = { "1": 0, "2": 0, "3": 0 }
	total_sessions = 0
	survival_best = 0
	force_unlock_all = false

func load_progress() -> void:
	var f = FileAccess.open(PROGRESSION_PATH, FileAccess.READ)
	if f == null:
		_default_state()
		return
	var txt := f.get_as_text()
	f.close()
	var j := JSON.new()
	if j.parse(txt) != OK:
		_default_state()
		return
	var d: Dictionary = j.data
	best_stars = d.get("best_stars", { "1": 0, "2": 0, "3": 0 })
	best_rate = d.get("best_rate", { "1": 0.0, "2": 0.0, "3": 0.0 })
	sessions_played = d.get("sessions_played", { "1": 0, "2": 0, "3": 0 })
	total_sessions = int(d.get("total_sessions", 0))
	survival_best = int(d.get("survival_best", 0))
	force_unlock_all = bool(d.get("force_unlock_all", false))
	_sanitize()

func _sanitize() -> void:
	for k in ["1", "2", "3"]:
		if not best_stars.has(k):
			best_stars[k] = 0
		best_stars[k] = clampi(int(best_stars[k]), 0, 3)
		if not best_rate.has(k):
			best_rate[k] = 0.0
		if not sessions_played.has(k):
			sessions_played[k] = 0

func save_progress() -> void:
	var d := {
		"best_stars": best_stars,
		"best_rate": best_rate,
		"sessions_played": sessions_played,
		"total_sessions": total_sessions,
		"survival_best": survival_best,
		"force_unlock_all": force_unlock_all,
	}
	var f = FileAccess.open(PROGRESSION_PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(d, "\t"))
		f.close()
	progression_changed.emit()

# ── Consultas ────────────────────────────────────────────────────────
## Retorna as estrelas do tier. No modo "liberar tudo" (mediador), todos os
## níveis exibem 3★ cheias, coerente com o desbloqueio total.
func stars_for(tier: int) -> int:
	if force_unlock_all:
		return 3
	return int(best_stars.get(str(tier), 0))

## Estrelas realmente armazenadas (ignora o override de exibição).
func _raw_stars(tier: int) -> int:
	return int(best_stars.get(str(tier), 0))

func best_rate_for(tier: int) -> float:
	return float(best_rate.get(str(tier), 0.0))

## Converte taxa de acerto (0..1) em estrelas (0..3).
func stars_from_rate(rate: float) -> int:
	if rate >= 0.90:
		return 3
	elif rate >= 0.70:
		return 2
	elif rate >= 0.50:
		return 1
	return 0

## Nível jogável? N1 sempre; N(k) exige >=2★ em N(k-1).
func is_tier_unlocked(tier: int) -> bool:
	if force_unlock_all:
		return true
	if tier <= 1:
		return true
	return stars_for(tier - 1) >= 2

## Quantas estrelas faltam no tier para atingir `target` (cap 3). Retorna 0 se já atingiu.
func stars_remaining(tier: int, target: int) -> int:
	return maxi(target - stars_for(tier), 0)

## Estrelas necessárias no tier anterior para desbloquear `tier`.
const STARS_TO_UNLOCK := 2

## Maior tier jogável (1..3).
func highest_unlocked_tier() -> int:
	var h := 1
	for t in range(2, MAX_TIER + 1):
		if is_tier_unlocked(t):
			h = t
	return h

## Ajusta o tier solicitado ao maior jogável.
func effective_tier(requested: int) -> int:
	if force_unlock_all:
		return clampi(requested, 1, MAX_TIER)
	return clampi(min(requested, highest_unlocked_tier()), 1, MAX_TIER)

## Sobrevivência liberada? 3★ em todos os níveis.
func is_survival_unlocked() -> bool:
	if force_unlock_all:
		return true
	return stars_for(1) >= 3 and stars_for(2) >= 3 and stars_for(3) >= 3

# ── Registro ─────────────────────────────────────────────────────────
## Processa o resultado de uma sessão de nível. Cada conclusão concede
## +1 estrela (acumulando até 3), PORÉM só se a taxa de acerto de 1ª tentativa
## atingir MIN_RATE_FOR_STAR. Abaixo disso, a sessão não gera estrela.
## Retorna relatório:
##   { tier, rate, earned_star, stars, best_stars, newly_unlocked_tier, unlocked_tier, survival_just_unlocked }
func record_session(tier: int, first_try: int, total: int) -> Dictionary:
	tier = clampi(tier, 1, MAX_TIER)
	var rate: float = 0.0
	if total > 0:
		rate = float(first_try) / float(total)

	# Snapshot ANTES de aplicar o resultado, para detectar desbloqueios.
	# Usa o valor REAL armazenado (ignora o override "liberar tudo") para não
	# corromper o progresso real quando o modo mediador estiver ligado.
	var prev_stars := _raw_stars(tier)
	var prev_survival := is_survival_unlocked()

	var key := str(tier)
	sessions_played[key] = int(sessions_played.get(key, 0)) + 1
	total_sessions += 1
	# Mantém a melhor taxa para logs/estatísticas.
	if rate > float(best_rate.get(key, 0.0)):
		best_rate[key] = rate
	# Concede +1 estrela apenas se atingiu a taxa mínima de acerto.
	var earned_star: bool = rate >= MIN_RATE_FOR_STAR
	var new_stars := prev_stars
	if earned_star:
		new_stars = mini(prev_stars + 1, 3)
	best_stars[key] = new_stars

	# Desbloqueio do próximo tier: passou de <2★ para >=2★ no tier atual.
	var newly_unlocked_tier := 0
	if tier < MAX_TIER and prev_stars < 2 and new_stars >= 2 and is_tier_unlocked(tier + 1):
		newly_unlocked_tier = tier + 1

	# Sobrevivência: passou a estar 3★ em todos os níveis agora.
	var survival_just := (not prev_survival) and is_survival_unlocked()

	save_progress()
	if newly_unlocked_tier > 0:
		tier_unlocked.emit(newly_unlocked_tier)
	if survival_just:
		survival_unlocked.emit()

	return {
		"tier": tier,
		"rate": rate,
		"earned_star": earned_star,
		"stars": new_stars,
		"best_stars": stars_for(tier),
		"newly_unlocked_tier": newly_unlocked_tier,
		"unlocked_tier": highest_unlocked_tier(),
		"survival_just_unlocked": survival_just,
	}

## Override do mediador.
func set_force_unlock_all(enabled: bool) -> void:
	force_unlock_all = enabled
	save_progress()

## Convidados: mostra prévia do próximo tier quando o atual ainda não tem 2★.
func should_include_guests(tier: int) -> bool:
	if force_unlock_all or tier >= MAX_TIER:
		return false
	return stars_for(tier) < 2

func is_review_session() -> bool:
	return total_sessions > 0 and (total_sessions % 3 == 0)

func guest_count() -> int:
	return 2

func review_count() -> int:
	return 2

## Registra resultado da Sobrevivência (palavras acertadas).
func record_survival(correct: int) -> Dictionary:
	if correct > survival_best:
		survival_best = correct
	save_progress()
	return { "correct": correct, "best": survival_best }

## Zera todo o progresso.
func reset_progress() -> void:
	_default_state()
	save_progress()