extends Node

signal dataset_loaded

const DATASET_PATH = "res://data/dataset.json"
const PROGRESS_LOG_PATH = "user://progresslog.json"

var categories: Array = []
var all_items: Array = []
var items_by_id: Dictionary = {}
var recent_items_history: Array = []

# Current session statistics
var current_session_level: int = 1
var current_session_total_items: int = 10
var current_session_first_try: int = 0
var current_session_second_try: int = 0
var current_session_words: Array = []

func _ready() -> void:
	load_dataset()

func load_dataset() -> void:
	if not FileAccess.file_exists(DATASET_PATH):
		push_error("dataset.json não encontrado em " + DATASET_PATH)
		return
	
	var file = FileAccess.open(DATASET_PATH, FileAccess.READ)
	var content = file.get_as_text()
	file.close()
	
	var json = JSON.new()
	var err = json.parse(content)
	if err != OK:
		push_error("Erro ao analisar dataset.json: " + json.get_error_message())
		return
	
	var data = json.get_data()
	categories = data.get("word_groups", [])
	
	all_items.clear()
	items_by_id.clear()
	
	for cat in categories:
		var cat_name = cat.get("group_label", "")
		for item in cat.get("words", []):
			item["group_label"] = cat_name
			all_items.append(item)
			items_by_id[item["word_code"]] = item
	
	dataset_loaded.emit()

func get_item(id: String) -> Dictionary:
	return items_by_id.get(id, {})

func get_round_items(count: int = 10, tier: int = 0, include_guests: bool = false, guest_count: int = 2, include_review: bool = false, review_count: int = 2) -> Array:
	if all_items.is_empty():
		return []

	# Filtra por tier linguístico quando informado (0 = todos).
	var base_pool: Array = all_items
	if tier > 0:
		base_pool = []
		for it in all_items:
			if int(it.get("syllable_group", 1)) == tier:
				base_pool.append(it)

	if base_pool.is_empty():
		return []

	var pool = base_pool.duplicate()
	pool.shuffle()

	# Prioritize items not in recent history
	var fresh_items = []
	var older_items = []
	for it in pool:
		if recent_items_history.has(it["word_code"]):
			older_items.append(it)
		else:
			fresh_items.append(it)

	var round_list = []
	for it in fresh_items:
		round_list.append(it)
		if round_list.size() >= count:
			break

	if round_list.size() < count:
		for it in older_items:
			round_list.append(it)
			if round_list.size() >= count:
				break

	# Revisão distribuída: troca itens do início por revisões de tiers anteriores.
	if include_review and tier > 1 and review_count > 0:
		var review := _pick_items(tier - 1, review_count, _round_ids(round_list))
		if not review.is_empty():
			# Remove as vagas do início primeiro, depois insere as revisões.
			for i in range(review.size()):
				if not round_list.is_empty():
					round_list.pop_front()
			for r in review:
				var dup: Dictionary = r.duplicate(true)
				dup["is_review"] = true
				round_list.push_front(dup)

	# Convidados: troca itens do fim por prévias do próximo tier.
	if include_guests and tier > 0 and tier < 3 and guest_count > 0:
		var guests := _pick_items(tier + 1, guest_count, _round_ids(round_list))
		if not guests.is_empty():
			# Remove as vagas do fim primeiro, depois insere os convidados.
			for i in range(guests.size()):
				if not round_list.is_empty():
					round_list.pop_back()
			for g in guests:
				var dup2: Dictionary = g.duplicate(true)
				dup2["is_guest"] = true
				round_list.push_back(dup2)

	# Update history
	for it in round_list:
		recent_items_history.append(it["word_code"])
		if recent_items_history.size() > 20:
			recent_items_history.pop_front()

	return round_list

## Retorna até n itens de um dado tier que não estejam em exclude (por id).
func _pick_items(source_tier: int, n: int, exclude: Array) -> Array:
	var cand: Array = []
	for it in all_items:
		if int(it.get("syllable_group", 1)) == source_tier and not exclude.has(it.get("word_code", "")):
			cand.append(it)
	cand.shuffle()
	var out: Array = []
	for it in cand:
		if out.size() >= n:
			break
		out.append(it)
	return out

func _round_ids(list: Array) -> Array:
	var ids: Array = []
	for it in list:
		ids.append(it.get("word_code", ""))
	return ids

func get_question_options(target_item: Dictionary, level: int, max_options: int = -1) -> Array:
	if max_options <= 0:
		match level:
			1: max_options = 2
			2: max_options = 3
			3: max_options = 4
			_: max_options = 4
	
	var options = [target_item]
	var target_id = target_item.get("word_code", "")
	
	var distractor_keys = []
	match level:
		1:
			# Nível 1: Distratores de categorias completamente diferentes
			distractor_keys = target_item.get("option_words_group_1", [])
		2:
			# Nível 2: Distratores do mesmo grupo semântico
			distractor_keys = target_item.get("option_words_group_2", [])
		3:
			# Nível 3: Distratores com sonoridade ou forma parecida
			distractor_keys = target_item.get("option_words_group_3", [])
		_:
			distractor_keys = target_item.get("option_words_group_1", [])
	
	# Try to add distractors from the pre-defined level list
	var candidate_ids = distractor_keys.duplicate()
	candidate_ids.shuffle()
	
	for d_id in candidate_ids:
		if options.size() >= max_options:
			break
		if items_by_id.has(d_id) and d_id != target_id:
			var d_item = items_by_id[d_id]
			if not options.has(d_item):
				options.append(d_item)
	
	# If we still need more options, fill from general items pool respecting pedagogical filters
	if options.size() < max_options:
		var fill_pool = all_items.duplicate()
		fill_pool.shuffle()
		for candidate in fill_pool:
			if options.size() >= max_options:
				break
			if candidate.get("word_code") != target_id and not options.has(candidate):
				if level == 1 and candidate.get("group_label") == target_item.get("group_label"):
					continue
				if level == 2 and candidate.get("group_label") != target_item.get("group_label"):
					continue
				options.append(candidate)
	
	# Fallback if specific pool is exhausted
	if options.size() < max_options:
		var fallback_pool = all_items.duplicate()
		fallback_pool.shuffle()
		for candidate in fallback_pool:
			if options.size() >= max_options:
				break
			if candidate.get("word_code") != target_id and not options.has(candidate):
				options.append(candidate)
	
	options.shuffle()
	return options

# Session logging
func start_session(level: int, total_items: int = 10) -> void:
	current_session_level = level
	current_session_total_items = total_items
	current_session_first_try = 0
	current_session_second_try = 0
	current_session_words.clear()

func record_answer(is_first_try: bool, item: Dictionary) -> void:
	if is_first_try:
		current_session_first_try += 1
	else:
		current_session_second_try += 1
	
	var word = item.get("word_text", "")
	if not current_session_words.has(word):
		current_session_words.append(word)

func finish_session() -> Dictionary:
	var date_dict = Time.get_datetime_dict_from_system()
	var date_str = "%04d-%02d-%02d %02d:%02d" % [
		date_dict["year"], date_dict["month"], date_dict["day"],
		date_dict["hour"], date_dict["minute"]
	]
	
	var report = {
		"last_session": date_str,
		"level_played": current_session_level,
		"total_items": current_session_total_items,
		"first_try_correct": current_session_first_try,
		"needed_second_try": current_session_second_try,
		"words_practiced": current_session_words
	}
	
	_save_progress_log(report)
	return report

func _save_progress_log(report: Dictionary) -> void:
	var file = FileAccess.open(PROGRESS_LOG_PATH, FileAccess.WRITE)
	if file:
		file.store_string(JSON.stringify(report, "\t"))
		file.close()
