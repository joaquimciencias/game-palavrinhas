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
	categories = data.get("categories", [])
	
	all_items.clear()
	items_by_id.clear()
	
	for cat in categories:
		var cat_name = cat.get("name", "")
		for item in cat.get("items", []):
			item["category_name"] = cat_name
			all_items.append(item)
			items_by_id[item["id"]] = item
	
	dataset_loaded.emit()

func get_item(id: String) -> Dictionary:
	return items_by_id.get(id, {})

func get_round_items(count: int = 10) -> Array:
	if all_items.is_empty():
		return []
	
	var pool = all_items.duplicate()
	pool.shuffle()
	
	# Prioritize items not in recent history
	var fresh_items = []
	var older_items = []
	for it in pool:
		if recent_items_history.has(it["id"]):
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
	
	# Update history
	for it in round_list:
		recent_items_history.append(it["id"])
		if recent_items_history.size() > 20:
			recent_items_history.pop_front()
	
	return round_list

func get_question_options(target_item: Dictionary, level: int, max_options: int = -1) -> Array:
	if max_options <= 0:
		match level:
			1: max_options = 2
			2: max_options = 3
			3: max_options = 4
			_: max_options = 4
	
	var options = [target_item]
	var target_id = target_item.get("id", "")
	
	var distractor_keys = []
	match level:
		1:
			# Nível 1: Distratores de categorias completamente diferentes
			distractor_keys = target_item.get("distractor_ids_level_1", [])
		2:
			# Nível 2: Distratores do mesmo grupo semântico
			distractor_keys = target_item.get("distractor_ids_level_2", [])
		3:
			# Nível 3: Distratores com sonoridade ou forma parecida
			distractor_keys = target_item.get("distractor_ids_level_3", [])
		_:
			distractor_keys = target_item.get("distractor_ids_level_1", [])
	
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
			if candidate.get("id") != target_id and not options.has(candidate):
				if level == 1 and candidate.get("category_name") == target_item.get("category_name"):
					continue
				if level == 2 and candidate.get("category_name") != target_item.get("category_name"):
					continue
				options.append(candidate)
	
	# Fallback if specific pool is exhausted
	if options.size() < max_options:
		var fallback_pool = all_items.duplicate()
		fallback_pool.shuffle()
		for candidate in fallback_pool:
			if options.size() >= max_options:
				break
			if candidate.get("id") != target_id and not options.has(candidate):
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
	
	var word = item.get("word", "")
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
